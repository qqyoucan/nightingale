extends Node3D
## 公共室内客人通用系统（Hao 2026-12-24 18:05 定）:
## 所有公共室内场所随时间段有不同数量客人; 客人是氛围群演剪影
## (暗色低细节融入光影, 高矮胖瘦/坐站变化, 不抢主体, 非剧情人物,
## 与新人物专有外形规矩不冲突)。先落地 BAR, 诊所/ALIMENTARI/修理
## 等后续场所只需新增一份 cfg(曲线/座位/门/通道)即可复用。
## 行为: 按时段曲线进出门走动、坐卡座/散桌/吧台、喝东西/看手机/
## 交谈小动作、低频换位离场; 不挡玩家路径与白点、不进员工区、
## 剧情见面时避让指定座位。雨天增减由 cfg.rain_factor 定(正=躲雨增客)。

var host: Node  # main.gd: 提供 sprite/blob/load_tex/_register_char_lighting 与时钟天气
var cfg: Dictionary = {}
var guests: Array = []  # {spr,blob,kind,state,path,seat,act,act_t,stay,phase,scale_y,base_y}
var spawn_acc := 0.0
var bubble_t := 6.0  # 低频发言计时
var bubble_guest: Dictionary = {}
var bubble_left := 0.0
const BUBBLE_LINES := ["这雨下得没完。", "东街口今晚查证件，少往那边走。",
	"听说办公楼夜里有灯。", "吃点热的再走吧。", "最近夜里总有动静。",
	"账先记着，命先留着。", "外面冷，坐会儿。"]
var rng := RandomNumberGenerator.new()
const KINDS := ["amb_man", "amb_woman", "amb_old", "amb_teen",
	"amb_man", "amb_woman", "amb_man", "amb_teen"]

func setup(p_host: Node, p_cfg: Dictionary) -> void:
	host = p_host
	cfg = p_cfg
	rng.seed = int(cfg.get("seed", 20261224))

func target_count() -> int:
	# 时段曲线线性插值(小时->人数), 雨天按场所系数增减
	var hour := fmod(float(host.p14_clock) / 60.0, 24.0)
	var curve: Array = cfg["curve"]
	var n := float(curve[curve.size() - 1][1])
	for i in curve.size() - 1:
		var h0 := float(curve[i][0])
		var h1 := float(curve[i + 1][0])
		if hour >= h0 and hour < h1:
			n = lerpf(float(curve[i][1]), float(curve[i + 1][1]),
				(hour - h0) / maxf(h1 - h0, 0.01))
			break
	n *= 1.0 + float(cfg.get("rain_factor", 0.0)) * float(host.wx_rain_f)
	# P4-A 作息: 关门/备货/清洁时段无客人, 雨天系数由 schedule 统一
	if cfg.has("shop_id") and host.sched_node:
		var gf: float = host.sched_node.guest_factor(String(cfg["shop_id"]))
		if gf <= 0.0:
			return 0
		n *= gf / (1.0 + float(cfg.get("rain_factor", 0.0)) * float(host.wx_rain_f))
	return clampi(int(round(n)), 0, int(cfg.get("max_guests", 8)))

func active_count() -> int:
	var c := 0
	for g in guests:
		if g["state"] != "leaving":
			c += 1
	return c

func _free_seats() -> Array:
	var taken := {}
	for g in guests:
		if int(g["seat"]) >= 0:
			taken[int(g["seat"])] = true
	var out: Array = []
	var seats: Array = cfg["seats"]
	for i in seats.size():
		if taken.has(i):
			continue
		if bool(seats[i].get("avoid_meeting", false)) and _meeting():
			continue  # 剧情见面时段避让(如阿May B01)
		out.append(i)
	return out

func _meeting() -> bool:
	var m := String(cfg.get("meeting_method", ""))
	return bool(host.call(m)) if m != "" and host.has_method(m) else false

func _path_to(seat_pos: Vector2, reverse := false) -> Array:
	# 门 -> 主通道 -> 纵向通道 -> 座位前方 -> 座位; 不穿家具/员工区
	var door: Vector2 = cfg["door"]
	var cz := float(cfg.get("corridor_z", 0.95))
	var lane := float(cfg.get("lane_x", 3.25))
	var pts: Array = [door, Vector2(door.x, cz)]
	if seat_pos.y > cz + 0.6 or seat_pos.x > lane:
		pts.append(Vector2(lane, cz))
	if seat_pos.y > cz + 0.6:
		pts.append(Vector2(lane, seat_pos.y - 0.55))
		pts.append(Vector2(seat_pos.x, seat_pos.y - 0.55))
	else:
		pts.append(Vector2(seat_pos.x, cz))
	pts.append(seat_pos)
	if reverse:
		pts.reverse()
	return pts

func _spawn(seat_i: int, instant: bool) -> void:
	var seats: Array = cfg["seats"]
	var seat: Dictionary = seats[seat_i]
	var kind: String = KINDS[rng.randi() % KINDS.size()]
	var h_scale := rng.randf_range(0.90, 1.04)  # 高矮
	var w_scale := rng.randf_range(0.92, 1.38)  # 胖瘦
	var warm := rng.randf_range(0.42, 0.60)     # 暗色剪影, 不抢主体
	var base := Color(warm, warm * rng.randf_range(0.82, 0.95),
		warm * rng.randf_range(0.72, 0.95))
	var origin := float(cfg["origin_x"])
	var door: Vector2 = cfg["door"]
	var start := Vector2(seat["pos"]) if instant else door
	var spr: Sprite3D = host.sprite(self, host._frames(kind),
		Vector3(origin + start.x, 0.95, -start.y), 0.045 * h_scale, base)  # 与主角等高(主角室内约1.75m)
	spr.scale.x = w_scale
	spr.render_priority = -2  # 不遮主角/关键NPC(透明层序靠后)
	spr.flip_h = int(seat.get("face", 1)) < 0
	var bl: MeshInstance3D = host.blob(self,
		Vector3(origin + start.x, 0.02, -start.y + 0.05), 0.85)
	host._register_char_lighting(spr, base, 0.55, bl)  # 单边轮廓光同主角类型, 强度收
	var g := {"spr": spr, "blob": bl, "kind": kind, "seat": seat_i,
		"state": "seated" if instant else "entering",
		"path": [] if instant else _path_to(seat["pos"]),
		"act": ["drink", "phone", "talk", "idle"][rng.randi() % 4],
		"act_t": rng.randf_range(0.0, 6.0),
		"stay": rng.randf_range(90.0, 300.0),  # 低频换位/离场(真实秒)
		"phase": rng.randf_range(0.0, 8.0), "h": h_scale}
	var blab := Label3D.new()
	blab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	blab.no_depth_test = true
	blab.render_priority = 15
	blab.pixel_size = 0.0046
	blab.font_size = 44
	blab.modulate = Color(0.96, 0.93, 0.86, 0.0)
	blab.outline_size = 0  # 无外框/轮廓(Hao 2026-12-25), 暖白小字
	blab.width = 0.0
	blab.autowrap_mode = TextServer.AUTOWRAP_OFF
	blab.visible = false
	add_child(blab)
	g["bubble"] = blab
	guests.append(g)
	_apply_pose(g, 0.0)

func _despawn(g: Dictionary) -> void:
	# 注销光影条目后释放, 不留悬空引用
	for i in range(host.char_light_entries.size() - 1, -1, -1):
		if host.char_light_entries[i]["spr"] == g["spr"]:
			var e: Dictionary = host.char_light_entries[i]
			for side in ["l", "r"]:
				if e.has("rim_" + side) and is_instance_valid(e["rim_" + side]):
					e["rim_" + side].queue_free()
			host.char_light_entries.remove_at(i)
	g["spr"].queue_free()
	g["blob"].queue_free()
	if g.has("bubble") and is_instance_valid(g["bubble"]):
		g["bubble"].queue_free()
	guests.erase(g)

func populate_instant() -> void:
	# 进店/跳时后按当前时段直接就座, 不出现空店再慢慢进人
	var want := target_count()
	while active_count() < want:
		var free := _free_seats()
		if free.is_empty():
			break
		# 优先靠墙卡座/后排座, 吧台凳最后, 少遮关键NPC与主角
		free.sort_custom(func(a, b):
			var ka := String(cfg["seats"][int(a)].get("kind", "stand"))
			var kb := String(cfg["seats"][int(b)].get("kind", "stand"))
			var ra := 0 if ka == "sit" else (1 if ka == "stand" else 2)
			var rb := 0 if kb == "sit" else (1 if kb == "stand" else 2)
			return ra < rb)
		var pool := free.slice(0, maxi(1, free.size() - 2)) if free.size() > 3 else free
		_spawn(int(pool[rng.randi() % pool.size()]), true)

func _apply_pose(g: Dictionary, t: float) -> void:
	var spr: Sprite3D = g["spr"]
	var kind := "stand"
	if int(g["seat"]) >= 0:
		kind = String(cfg["seats"][int(g["seat"])].get("kind", "stand"))
	var bob := sin(t * 1.7 + float(g["phase"])) * 0.008
	if g["state"] == "seated" and kind in ["sit", "stool"]:
		# 坐姿: 压低身高坐上椅/凳, 腿部由桌/柜台遮挡, 小动作倾身
		spr.scale.y = 0.82 if kind == "sit" else 0.90  # 坐姿按座高: 头高约1.35/1.5m, 不再小一截
		spr.texture = host.load_tex(String(g["kind"]) + "-0")  # 坐姿定格, 不露跨步帧
		var lean := 0.0
		match String(g["act"]):
			"drink":
				lean = maxf(sin(t * 0.55 + float(g["phase"])), 0.0) * 0.07
			"phone":
				lean = 0.10 + sin(t * 2.3 + float(g["phase"])) * 0.012
			"talk":
				lean = sin(t * 1.9 + float(g["phase"])) * 0.045
		spr.rotation.z = lean * (1.0 if spr.flip_h else -1.0)
		spr.position.y = (0.72 if kind == "sit" else 0.82) * float(g["h"]) + bob
	else:
		spr.scale.y = 1.0
		spr.rotation.z = sin(t * 0.9 + float(g["phase"])) * 0.015 \
			if g["state"] == "seated" else 0.0
		spr.position.y = 0.95 * float(g["h"]) + bob
	g["blob"].position = Vector3(spr.position.x, 0.02, spr.position.z + 0.02)

func force_bubble(g: Dictionary, text: String, dur := 4.0) -> void:
	bubble_guest = g
	bubble_left = dur
	if g.has("bubble"):
		g["bubble_text"] = text

func update_guests(dt: float, t: float, hero_local: Vector2, hero_here: bool) -> void:
	if host == null:
		return
	# Hao 2026-12-25: 顾客固定位置, 不进出走动/不换座/不挡通道与关键NPC;
	# 人数只在进店 populate_instant 时按时段定, 店内不再增减
	for g in guests:
		g["state"] = "seated"
		var spr: Sprite3D = g["spr"]
		var seat: Dictionary = cfg["seats"][int(g["seat"])]
		var sp: Vector2 = seat["pos"]
		spr.position.x = float(cfg["origin_x"]) + sp.x
		spr.position.z = -sp.y
		spr.flip_h = int(seat.get("face", 1)) < 0
		g["act_t"] = float(g["act_t"]) + dt
		if float(g["act_t"]) > 9.0:
			g["act_t"] = 0.0
			g["act"] = ["drink", "phone", "talk", "idle"][rng.randi() % 4]
		_apply_pose(g, t)
		if g.has("bubble"):
			var blab: Label3D = g["bubble"]
			var target_a := 0.82 if bubble_guest == g and bubble_left > 0.0 and hero_here else 0.0
			blab.modulate.a = lerpf(blab.modulate.a, target_a, clampf(dt * 5.0, 0.0, 1.0))
	layout_bubbles()
	# 低频头顶透明气泡发言, 不需点击, 一次一人
	if bubble_left > 0.0:
		bubble_left -= dt
		if bubble_left <= 0.0:
			bubble_guest = {}
			bubble_t = rng.randf_range(14.0, 26.0)
	else:
		bubble_t -= dt
		if bubble_t <= 0.0 and not guests.is_empty() and host._bubble_ambient_allowed() and host.chatter_groups.is_empty():
			var g2: Dictionary = guests[rng.randi() % guests.size()]
			var lines: Array = cfg.get("bubble_lines", BUBBLE_LINES)
			force_bubble(g2, String(lines[rng.randi() % lines.size()]), 3.6)

# Re-layout again after final camera/pose update. Invisible parent/actor or
# formal dialogue should hide ambient guest text immediately.
func layout_bubbles() -> void:
	for g in guests:
		if not g.has("bubble"): continue
		var lab: Label3D = g["bubble"]
		var spr: Sprite3D = g["spr"]
		if not is_visible_in_tree() or not host._bubble_ambient_allowed() or not host.chatter_groups.is_empty() \
				or lab.modulate.a <= 0.02 or bubble_guest != g or bubble_left <= 0.0:
			lab.visible = false
			continue
		var extent: Vector2 = host._bubble_text_extent(lab, String(g.get("bubble_text", "")), 340.0, Vector2(0.04, 0.06))
		lab.visible = host._bubble_world_layout(spr, lab, extent)

func clear_guests() -> void:
	# P4-A 打烊清洁: 客人整组撤下(固定座位规矩, 不走动穿模)
	while not guests.is_empty():
		_despawn(guests[0])
	bubble_guest = {}
	bubble_left = 0.0
