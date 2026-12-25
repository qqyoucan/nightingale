extends Node3D
## P4-A 作息: 店铺营业/备货/清洁/关门 + 居民目的性行程。
## 纯状态机以 host.p14_clock(绝对游戏分钟)为唯一时间源, 天气 host.wx_state/wx_rain_f。
## 离屏低开销: 每帧只比对分钟变化; 时钟跳变(睡觉/打工)按边界事件解析推进,
## 不逐分钟模拟、不生成离屏实体。状态经 serialize() 进正式存档。

const PREP_MIN := 45   # 开门前备货/补货
const CLEAN_MIN := 45  # 关门后清洁/收尾
# close 可 >1440(跨夜 BAR 至次日02:00)
const SHOPS := {
	"bar": {"name": "BAR", "door_x": -13.6, "level": 5,
		"open": 600, "close": 1560, "clerk": "阿May"},
	"clinic": {"name": "诊所", "door_x": 1.9, "level": 6,
		"open": 360, "close": 1440, "clerk": "沈医生"},
	"ali": {"name": "杂货店", "door_x": 12.9, "level": 8,
		"open": 450, "close": 1290, "clerk": "林姨"},
	"rep": {"name": "维修铺", "door_x": -23.8, "level": 9,
		"open": 510, "close": 1170, "clerk": "老周"},
}
const BUS_X := -31.5    # 街西公交站(居民上班等车, 近居民楼)
const HOME_X := -28.6   # 居民楼入口(回家)

var host: Node
var state := {}         # shop -> {phase, stock_day, clean_day, open_day}
var last_clock := -1
var signs := {}         # shop -> {board_mat, label, light}
var tick_count := 0     # 验收: 离屏推进次数(应远小于分钟数)

func setup(p_host: Node) -> void:
	host = p_host
	for id in SHOPS:
		state[id] = {"phase": "", "stock_day": -1, "clean_day": -1,
			"open_day": -1}
	_build_signs()
	_build_bus_stop()
	last_clock = int(host.p14_clock)
	_refresh_all(true)

# ---------- 纯函数: 时段判定 ----------
static func phase_at(shop: String, clock_min: int) -> String:
	var d: Dictionary = SHOPS[shop]
	var m := ((clock_min % 1440) + 1440) % 1440
	# 把分钟映射到以 open 为原点的轴, 跨夜 close 自然成立
	var rel := ((m - int(d["open"])) % 1440 + 1440) % 1440
	var span := int(d["close"]) - int(d["open"])
	if rel < span:
		return "open"
	if rel < span + CLEAN_MIN:
		return "clean"
	if rel >= 1440 - PREP_MIN:
		return "prep"
	return "closed"

static func hours_text(shop: String) -> String:
	var d: Dictionary = SHOPS[shop]
	return "%02d:%02d–%02d:%02d" % [int(d["open"]) / 60, int(d["open"]) % 60,
		(int(d["close"]) / 60) % 24, int(d["close"]) % 60]

func story_override(shop: String) -> bool:
	# 剧情防软锁: 第一夜主线未完/BAR约定/诊所夜诊支线/C3义肢链期间
	# 相关店铺视为营业(店员等门/急诊), 不因作息卡死主线。
	if not host.story_dead:
		return true
	match shop:
		"bar":
			return host.p14_stage < 5 or host._bar_meeting_active()
		"clinic":
			return host.p14_stage < 5 or host.clinic_quest_stage == 3 \
				or (host.arm_state == "missing_wrapped")
		"ali", "rep":
			return host.p14_stage < 4  # 含stage3备战买刀, 防第一夜软锁
	return false

func phase(shop: String) -> String:
	if story_override(shop):
		return "open"
	return phase_at(shop, int(host.p14_clock))

func is_open(shop: String) -> bool:
	return phase(shop) == "open"

func light_factor(shop: String) -> float:
	match phase(shop):
		"open": return 1.0
		"prep": return 0.75
		"clean": return 0.55
		_: return 0.12

func factor_at_x(x: float) -> float:
	# 街道店面光/招牌按最近店铺阶段缩放(关门熄灯), 非店铺区域=1
	var best := 1.0
	var best_d := 2.0
	for id in SHOPS:
		var dd := absf(x - float(SHOPS[id]["door_x"]))
		if dd < best_d:
			best_d = dd
			best = light_factor(id)
	return best

func guest_factor(shop: String) -> float:
	# 客人只在营业时段; 雨天 BAR 躲雨增客、杂货/维修减客(与 guests cfg 叠加)
	if phase(shop) != "open":
		return 0.0
	var rain := float(host.wx_rain_f)
	match shop:
		"bar": return 1.0 + 0.25 * rain
		"clinic": return 1.0 - 0.15 * rain
		_: return 1.0 - 0.30 * rain

# ---------- 居民行程(供 life_agents 选目标) ----------
func resident_plan(idx: int, clock_min: int) -> Dictionary:
	# 返回 {role, tx, pause}: 上班等车/购物/下班回家/夜归。
	# 天气: 雨天购物行程减半改为回家, 等车在棚下久候。
	var m := ((clock_min % 1440) + 1440) % 1440
	var rain := float(host.wx_rain_f) > 0.5
	var slot := idx % 4
	if m >= 390 and m < 570:  # 6:30–9:30 上班
		if slot == 3:
			return {"role": "shopper", "tx": 12.9, "pause": 6.0}
		return {"role": "commuter", "tx": BUS_X + float(idx % 3) * 0.55,
			"pause": 14.0 if rain else 9.0}
	if m >= 570 and m < 1020:  # 白天购物/办事, 只去营业中的店
		var open_doors: Array = []
		for id in SHOPS:
			if is_open(id):
				open_doors.append(float(SHOPS[id]["door_x"]))
		if open_doors.is_empty() or (rain and slot >= 2):
			return {"role": "home", "tx": HOME_X, "pause": 5.0}
		return {"role": "shopper",
			"tx": float(open_doors[idx % open_doors.size()]),
			"pause": 4.0 if rain else 7.0}
	if m >= 1020 and m < 1260:  # 17:00–21:00 下班: 买菜/喝一杯/回家
		if slot == 0:
			return {"role": "shopper", "tx": 12.9 if is_open("ali") else HOME_X,
				"pause": 6.0}
		if slot == 1:
			return {"role": "shopper", "tx": -13.6, "pause": 8.0}
		return {"role": "home", "tx": HOME_X, "pause": 5.0}
	# 夜里: 多数回家, 少数去 BAR
	if slot == 1 and is_open("bar"):
		return {"role": "shopper", "tx": -13.6, "pause": 8.0}
	return {"role": "home", "tx": HOME_X, "pause": 4.0}

# ---------- 离屏推进 ----------
func tick() -> void:
	var now := int(host.p14_clock)
	if now == last_clock:
		return
	var from := last_clock
	last_clock = now
	tick_count += 1
	if now > from:
		_advance(from, now)
	_refresh_all(false)

func _advance(from_min: int, to_min: int) -> void:
	# 解析式跨越边界: 每店每日 prep/open/clean/closed 四个时刻,
	# 跳多少天都只处理事件, 不逐分钟跑。补货/清洁按日幂等。
	for id in SHOPS:
		var d: Dictionary = SHOPS[id]
		var day0 := int(floor(float(from_min) / 1440.0)) - 1
		var day1 := int(floor(float(to_min) / 1440.0)) + 1
		for day in range(day0, day1 + 1):
			var base := day * 1440
			var prep_t := base + int(d["open"]) - PREP_MIN
			var clean_t := base + int(d["close"])
			if prep_t > from_min and prep_t <= to_min:
				_on_prep(id, day)
			if clean_t > from_min and clean_t <= to_min:
				_on_clean(id, day)

func _on_prep(id: String, day: int) -> void:
	var s: Dictionary = state[id]
	if int(s["stock_day"]) == day:
		return
	s["stock_day"] = day
	if id == "ali":
		# 林姨开门前补货: 库存回满(与既有 ali_stock_day 口径一致)
		host.ali_stock = {"snack": 12, "drink": 10, "redbull": 6,
			"raw_food": 8}
		host.ali_stock_day = day

func _on_clean(id: String, day: int) -> void:
	var s: Dictionary = state[id]
	if int(s["clean_day"]) == day:
		return
	s["clean_day"] = day
	# 关门清洁开始: 店内客人离场(固定座位客人整组撤下, 不在玩家面前走动穿模)
	var guests: Node = host.get(id + "_guests") if id != "ali" else host.ali_guests
	if guests and guests.has_method("clear_guests"):
		guests.clear_guests()
	if host.shop_panel and host.shop_panel.visible \
			and String(host.cur_shop) == str(SHOPS[id]["door_x"]):
		host.shop_panel.visible = false

func _refresh_all(_force: bool) -> void:
	for id in SHOPS:
		var ph := phase(id)
		var s: Dictionary = state[id]
		if String(s["phase"]) != ph:
			s["phase"] = ph
			if ph == "open":
				s["open_day"] = int(host.p14_clock) / 1440
		_refresh_sign(id, ph)
		_apply_clerk_routine(id, ph)

func _apply_clerk_routine(id: String, ph: String) -> void:
	# 只调既有 routine 索引/巡走目标, 不重写店员动画系统。
	# prep=备货补货动作, clean=清洁收尾动作, closed=休息待机。
	match id:
		"bar":
			if ph == "prep":
				host.may_patrol_x = 6.2
			elif ph == "clean":
				host.may_patrol_x = 7.9
		"clinic":
			# doctor_routine: 0写账 2洗手 4电话 5待机
			if ph == "prep":
				host.doctor_routine = 2
			elif ph == "clean":
				host.doctor_routine = 0
			elif ph == "closed":
				host.doctor_routine = 5
		"ali":
			# lin_routine: 0记账 1整理货架 2称重 3电话 4休息 5待机
			if ph == "prep":
				host.lin_routine = 1
			elif ph == "clean":
				host.lin_routine = 1
			elif ph == "closed":
				host.lin_routine = 4
		"rep":
			# zhou_routine: 0拆修 1焊接 2检查零件 3待机 4抽烟
			if ph == "prep":
				host.zhou_routine = 2
			elif ph == "clean":
				host.zhou_routine = 2
			elif ph == "closed":
				host.zhou_routine = 3

# ---------- 门牌与公交站 ----------
func _build_signs() -> void:
	for id in SHOPS:
		var dx := float(SHOPS[id]["door_x"])
		var root := Node3D.new()
		root.position = Vector3(dx + 0.98, 2.18, -3.88)
		add_child(root)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.08, 0.09, 0.08)
		mat.emission_enabled = true
		mat.emission = Color(0.2, 0.9, 0.45)
		mat.emission_energy_multiplier = 0.9
		host.box(root, Vector3.ZERO, Vector3(0.88, 0.48, 0.04), mat)
		var lab := Label3D.new()
		lab.text = "APERTO"
		lab.font_size = 64
		lab.pixel_size = 0.0030
		lab.modulate = Color(0.75, 1.0, 0.82)
		lab.outline_size = 6
		lab.outline_modulate = Color(0, 0, 0, 0.85)
		lab.position = Vector3(0, 0.08, 0.035)
		root.add_child(lab)
		var sub := Label3D.new()
		sub.text = hours_text(id)
		sub.font_size = 40
		sub.pixel_size = 0.0028
		sub.modulate = Color(0.92, 0.90, 0.82)
		sub.outline_size = 6
		sub.outline_modulate = Color(0, 0, 0, 0.85)
		sub.position = Vector3(0, -0.13, 0.035)
		root.add_child(sub)
		var li := OmniLight3D.new()
		li.position = Vector3(0, 0, 0.35)
		li.light_color = Color(0.35, 0.95, 0.55)
		li.light_energy = 0.55
		li.omni_range = 2.6
		root.add_child(li)
		signs[id] = {"mat": mat, "label": lab, "light": li, "root": root}

func _refresh_sign(id: String, ph: String) -> void:
	if not signs.has(id):
		return
	var s: Dictionary = signs[id]
	var mat := s["mat"] as StandardMaterial3D
	var lab := s["label"] as Label3D
	var li := s["light"] as OmniLight3D
	match ph:
		"open":
			lab.text = "APERTO"
			lab.modulate = Color(0.75, 1.0, 0.82)
			mat.emission = Color(0.15, 0.85, 0.40)
			mat.emission_energy_multiplier = 0.9
			li.light_color = Color(0.35, 0.95, 0.55)
			li.light_energy = 0.55
		"prep":
			lab.text = "PREPARAZIONE"
			lab.modulate = Color(1.0, 0.85, 0.55)
			mat.emission = Color(0.95, 0.62, 0.15)
			mat.emission_energy_multiplier = 0.7
			li.light_color = Color(1.0, 0.70, 0.30)
			li.light_energy = 0.4
		"clean":
			lab.text = "PULIZIA"
			lab.modulate = Color(1.0, 0.80, 0.50)
			mat.emission = Color(0.90, 0.55, 0.15)
			mat.emission_energy_multiplier = 0.55
			li.light_color = Color(1.0, 0.65, 0.30)
			li.light_energy = 0.32
		_:
			lab.text = "CHIUSO"
			lab.modulate = Color(0.85, 0.45, 0.40)
			mat.emission = Color(0.55, 0.10, 0.08)
			mat.emission_energy_multiplier = 0.28
			li.light_color = Color(0.80, 0.25, 0.20)
			li.light_energy = 0.12

func _build_bus_stop() -> void:
	# 街东公交站: 立柱+FERMATA牌+长凳+小雨棚, 居民上班等车锚点
	var root := Node3D.new()
	root.position = Vector3(BUS_X, 0, -1.85)
	add_child(root)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.30, 0.33, 0.38)
	metal.roughness = 0.45
	metal.metallic = 0.6
	host.cyl(root, Vector3(1.75, 1.35, 0), 0.045, 2.7, metal)
	var sign_m := StandardMaterial3D.new()
	sign_m.albedo_color = Color(0.10, 0.16, 0.28)
	sign_m.emission_enabled = true
	sign_m.emission = Color(0.25, 0.45, 0.85)
	sign_m.emission_energy_multiplier = 0.5
	host.box(root, Vector3(1.75, 2.45, 0), Vector3(1.25, 0.52, 0.05), sign_m)
	var lab := Label3D.new()
	lab.text = "FERMATA"
	lab.font_size = 72
	lab.pixel_size = 0.0032
	lab.modulate = Color(0.92, 0.95, 1.0)
	lab.outline_size = 6
	lab.outline_modulate = Color(0, 0, 0, 0.85)
	lab.position = Vector3(1.75, 2.45, 0.04)
	root.add_child(lab)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.34, 0.26, 0.18)
	wood.roughness = 0.85
	host.box(root, Vector3(0.35, 0.46, -0.25), Vector3(2.4, 0.07, 0.42), wood)
	host.box(root, Vector3(0.35, 0.78, -0.48), Vector3(2.4, 0.34, 0.05), wood)
	for sx in [-0.65, 1.35]:
		host.box(root, Vector3(sx, 0.22, -0.25), Vector3(0.08, 0.44, 0.38), metal)
	var roof: MeshInstance3D = host.box(root, Vector3(0.1, 2.62, -0.15),
		Vector3(3.1, 0.05, 1.05), metal)
	roof.rotation.x = deg_to_rad(7)
	for sx in [-1.35, 1.55]:
		host.cyl(root, Vector3(sx, 1.3, -0.55), 0.04, 2.6, metal)

# ---------- 存档 ----------
func serialize() -> Dictionary:
	return {"state": state.duplicate(true), "last_clock": last_clock}

func deserialize(d: Dictionary) -> void:
	if d.is_empty():
		return
	var saved: Dictionary = d.get("state", {})
	for id in SHOPS:
		if saved.has(id):
			state[id] = (saved[id] as Dictionary).duplicate(true)
	last_clock = int(d.get("last_clock", int(host.p14_clock)))
	# 读档后按当前时钟解析推进(离线期间的补货/清洁幂等补齐)
	if int(host.p14_clock) > last_clock:
		_advance(last_clock, int(host.p14_clock))
		last_clock = int(host.p14_clock)
	_refresh_all(true)

func closed_line(shop: String) -> String:
	var d: Dictionary = SHOPS[shop]
	match phase(shop):
		"prep":
			return "%s还在备货，%s开门。门牌上写着营业时间。" % [
				String(d["name"]), hours_text(shop).split("–")[0]]
		"clean":
			return "%s已经打烊，%s在里面收尾清洁。明天%s再来。" % [
				String(d["name"]), String(d["clerk"]),
				hours_text(shop).split("–")[0]]
		_:
			return "%s关门了。营业时间%s，门牌灯都熄了。" % [
				String(d["name"]), hours_text(shop)]
