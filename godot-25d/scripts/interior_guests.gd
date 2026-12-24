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
	guests.erase(g)

func populate_instant() -> void:
	# 进店/跳时后按当前时段直接就座, 不出现空店再慢慢进人
	var want := target_count()
	while active_count() < want:
		var free := _free_seats()
		if free.is_empty():
			break
		_spawn(int(free[rng.randi() % free.size()]), true)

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
	g["blob"].position = Vector3(spr.position.x, 0.02, spr.position.z + 0.05)

func update_guests(dt: float, t: float, hero_local: Vector2, hero_here: bool) -> void:
	if host == null:
		return
	# 人数向时段目标收敛: 缺人从门进, 多人低频离场(不瞬移消失)
	spawn_acc += dt
	var want := target_count()
	if spawn_acc > 4.0:
		spawn_acc = 0.0
		if active_count() < want:
			var free := _free_seats()
			if not free.is_empty():
				_spawn(int(free[rng.randi() % free.size()]), false)
		elif active_count() > want:
			for g in guests:
				if g["state"] == "seated":
					g["state"] = "leaving"
					g["path"] = _path_to(cfg["seats"][int(g["seat"])]["pos"], true)
					g["seat"] = -1
					break
	var origin := float(cfg["origin_x"])
	for g in guests.duplicate():
		var spr: Sprite3D = g["spr"]
		var local := Vector2(spr.position.x - origin, -spr.position.z)
		if g["state"] in ["entering", "leaving"]:
			if not g["path"].is_empty():
				var tgt: Vector2 = g["path"][0]
				var d := tgt - local
				# 不挡玩家: 靠近玩家先停步让行
				var blocked := hero_here and local.distance_to(hero_local) < 0.55 \
					and tgt.distance_to(hero_local) < local.distance_to(hero_local)
				if d.length() < 0.05:
					g["path"].pop_front()
				elif not blocked:
					var step := minf(d.length(), dt * 0.72)
					local += d.normalized() * step
					g["phase"] = float(g["phase"]) + step / 0.40
					if absf(d.x) > 0.04:
						spr.flip_h = d.x < 0.0
					spr.position.x = origin + local.x
					spr.position.z = -local.y
					host._anim_smooth(spr, float(g["phase"]))
			if g["path"].is_empty():
				if g["state"] == "leaving":
					_despawn(g)
					continue
				g["state"] = "seated"
				var seat: Dictionary = cfg["seats"][int(g["seat"])]
				spr.flip_h = int(seat.get("face", 1)) < 0
		else:
			g["act_t"] = float(g["act_t"]) + dt
			g["stay"] = float(g["stay"]) - dt
			if float(g["act_t"]) > rng.randf_range(7.0, 14.0):
				g["act_t"] = 0.0
				g["act"] = ["drink", "phone", "talk", "idle"][rng.randi() % 4]
			if float(g["stay"]) <= 0.0:
				# 低频换位或离场
				var free := _free_seats()
				if not free.is_empty() and rng.randf() < 0.45 \
						and active_count() <= want:
					var old_seat := int(g["seat"])
					g["seat"] = int(free[rng.randi() % free.size()])
					g["state"] = "entering"
					var via := _path_to(cfg["seats"][old_seat]["pos"], true)
					via.pop_back()  # 去掉门, 经通道换座
					via.append_array(_path_to(cfg["seats"][int(g["seat"])]["pos"]))
					g["path"] = via
				else:
					g["state"] = "leaving"
					g["path"] = _path_to(cfg["seats"][int(g["seat"])]["pos"], true)
					g["seat"] = -1
				g["stay"] = rng.randf_range(90.0, 300.0)
		_apply_pose(g, t)
