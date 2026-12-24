extends RefCounted
## 3D 四动作姿态库（Hao 2026-12-24 ok 后接入 battle_group）
## 横斩/重劈(命中·落空·被招架三种收招)/招架/侧闪为正式动作；
## 其余战斗动作(刺/反击/格挡/移动/调息/受击/倒地/起身)用同一骨骼姿态系统补齐，
## 不再使用 2D 逐帧贴图。姿态源自 p3_demo 验收样片，归一化到动作时长，
## 命中帧与 battle_group ACT strike 时刻对齐（斬 0.54 / 重斬 0.59）。
## 主角大幅扭转深余势，清道夫低重心短步幅小扭转，非换色复用。

const Char3D := preload("res://scripts/char3d.gd")

static func P(root := Vector3.ZERO, py := 0.94, pitch := 0.14, yaw := 0.0,
		fl := Vector3(0.27, 0, 0.11), fr := Vector3(-0.30, 0, -0.09),
		grip := Vector3(0.38, 1.16, 0.04), blade := Vector3(0.55, 0.82, 0.0),
		coat := Vector3(-0.3, -1, 0), lie := 0.0) -> Dictionary:
	return {"root": root, "pelvis_y": py, "chest_pitch": pitch, "chest_yaw": yaw,
		"foot_l": fl, "foot_r": fr, "grip": grip, "blade": blade, "coat": coat,
		"lie": lie}

static func idle_pose(enemy: bool, t: float, seed_id: int) -> Dictionary:
	var sway := sin(t * 1.7 + float(seed_id) * 1.9)
	if enemy:
		return P(Vector3(0, 0, sway * 0.012), 0.875 + sway * 0.006, 0.18, sway * 0.03,
			Vector3(0.30, 0, 0.15), Vector3(-0.34, 0, -0.13),
			Vector3(0.36, 1.10 + sway * 0.008, 0.03), Vector3(0.62, 0.72, 0.0),
			Vector3(-0.2, -1, 0))
	return P(Vector3(0, 0, sway * 0.015), 0.935 + sway * 0.008, 0.14, sway * 0.04,
		Vector3(0.27, 0, 0.11), Vector3(-0.30, 0, -0.09),
		Vector3(0.38, 1.16 + sway * 0.010, 0.04), Vector3(0.55, 0.82, 0.0),
		Vector3(-0.3, -1, sway * 0.05))

# ① 横斩：待机→转体预备→蹬地驱动→刀刃掠过(strike)→余势过转→恢复
static func slash_keys(enemy: bool) -> Array:
	if enemy:
		var idle := idle_pose(true, 0.0, 0)
		return [
			[0.0, idle, 1],
			[0.30, P(Vector3(-0.04, 0, -0.02), 0.82, 0.24, -0.45,
				Vector3(0.30, 0, 0.18), Vector3(-0.38, 0, -0.14),
				Vector3(0.06, 1.18, -0.20), Vector3(-0.62, 0.55, -0.25),
				Vector3(0.15, -1, -0.2)), 1],
			[0.46, P(Vector3(0.10, 0, 0.01), 0.84, 0.30, 0.08,
				Vector3(0.40, 0, 0.15), Vector3(-0.34, 0, -0.11),
				Vector3(0.44, 1.14, 0.12), Vector3(0.95, 0.10, 0.20),
				Vector3(-0.55, -1, 0.2)), 0],
			[0.58, P(Vector3(0.20, 0, 0.03), 0.80, 0.36, 0.48,
				Vector3(0.46, 0, 0.14), Vector3(-0.30, 0, -0.09),
				Vector3(0.50, 1.00, 0.26), Vector3(0.62, -0.12, 0.70),
				Vector3(-0.7, -1, -0.4)), 2],
			[0.78, P(Vector3(0.23, 0, 0.04), 0.79, 0.38, 0.62,
				Vector3(0.44, 0, 0.15), Vector3(-0.27, 0, -0.07),
				Vector3(0.34, 0.86, 0.36), Vector3(0.05, -0.32, 0.90),
				Vector3(-0.6, -1, -0.5)), 3],
			[1.0, idle, 3],
		]
	var idle := idle_pose(false, 0.0, 0)
	return [
		[0.0, idle, 1],
		[0.30, P(Vector3(-0.06, 0, -0.04), 0.87, 0.20, -0.78,
			Vector3(0.30, 0, 0.16), Vector3(-0.38, 0, -0.14),
			Vector3(-0.02, 1.28, -0.30), Vector3(-0.82, 0.42, -0.35),
			Vector3(0.25, -1, -0.3)), 1],
		[0.46, P(Vector3(0.16, 0, 0.02), 0.90, 0.26, 0.10,
			Vector3(0.42, 0, 0.13), Vector3(-0.34, 0, -0.10),
			Vector3(0.46, 1.22, 0.16), Vector3(0.96, 0.08, 0.28),
			Vector3(-0.7, -1, 0.3)), 0],
		[0.58, P(Vector3(0.30, 0, 0.05), 0.84, 0.34, 0.78,
			Vector3(0.48, 0, 0.12), Vector3(-0.30, 0, -0.08),
			Vector3(0.54, 1.04, 0.34), Vector3(0.55, -0.18, 0.82),
			Vector3(-0.9, -1, -0.5)), 2],
		[0.78, P(Vector3(0.34, 0, 0.06), 0.82, 0.38, 1.02,
			Vector3(0.46, 0, 0.14), Vector3(-0.26, 0, -0.05),
			Vector3(0.34, 0.84, 0.46), Vector3(-0.15, -0.38, 0.92),
			Vector3(-0.8, -1, -0.7)), 3],
		[1.0, idle, 3],
	]

# ② 重劈：沉重预备→蹬伸举刀→下劈接触(strike 0.59)→三种收招
static func heavy_keys(enemy: bool, outcome: String) -> Array:
	var idle := idle_pose(enemy, 0.0, 0)
	var crouch: Dictionary
	var raise: Dictionary
	var contact: Dictionary
	if enemy:
		crouch = P(Vector3(-0.06, 0, 0), 0.74, 0.36, -0.18,
			Vector3(0.32, 0, 0.17), Vector3(-0.42, 0, -0.14),
			Vector3(0.06, 1.00, -0.06), Vector3(-0.40, 0.88, -0.08),
			Vector3(0.15, -1, 0))
		raise = P(Vector3(-0.08, 0, 0), 0.92, -0.08, -0.10,
			Vector3(0.28, 0, 0.15), Vector3(-0.40, 0, -0.13),
			Vector3(0.12, 1.64, -0.02), Vector3(-0.60, 0.78, -0.04),
			Vector3(-0.1, -1, 0))
		contact = P(Vector3(0.16, 0, 0.01), 0.78, 0.52, 0.05,
			Vector3(0.50, 0, 0.14), Vector3(-0.30, 0, -0.10),
			Vector3(0.52, 1.20, 0.0), Vector3(0.90, -0.42, 0.02),
			Vector3(-0.8, -1, 0.05))
	else:
		crouch = P(Vector3(-0.04, 0, 0.01), 0.80, 0.30, -0.25,
			Vector3(0.34, 0, 0.15), Vector3(-0.40, 0, -0.12),
			Vector3(0.10, 1.05, -0.12), Vector3(-0.35, 0.92, -0.15),
			Vector3(0.2, -1, 0))
		raise = P(Vector3(-0.06, 0, 0.01), 0.99, -0.12, -0.15,
			Vector3(0.30, 0, 0.13), Vector3(-0.38, 0, -0.11),
			Vector3(0.16, 1.72, -0.05), Vector3(-0.55, 0.82, -0.08),
			Vector3(-0.15, -1, 0))
		contact = P(Vector3(0.20, 0, 0.02), 0.86, 0.48, 0.05,
			Vector3(0.52, 0, 0.12), Vector3(-0.28, 0, -0.09),
			Vector3(0.52, 1.28, 0.02), Vector3(0.88, -0.42, 0.05),
			Vector3(-0.85, -1, 0.1))
	var keys: Array = [[0.0, idle, 1], [0.24, crouch, 1], [0.44, raise, 1],
		[0.60, contact, 0]]
	match outcome:
		"parried":
			# 被招架：刀弹开上扬、躯干后仰、退步卸力
			keys.append([0.76, P(Vector3(0.02, 0, 0.02), 0.88, 0.10, -0.32,
				Vector3(0.36, 0, 0.15), Vector3(-0.44, 0, -0.12),
				Vector3(0.28, 1.50, -0.20), Vector3(0.22, 0.96, -0.32),
				Vector3(0.45, -1, 0.3)), 2])
			keys.append([0.90, P(Vector3(-0.10, 0, 0.01), 0.90, 0.08, -0.12,
				Vector3(0.28, 0, 0.14), Vector3(-0.46, 0, -0.11),
				Vector3(0.34, 1.24, -0.06), Vector3(0.45, 0.88, -0.10),
				Vector3(0.2, -1, 0)), 3])
		"hit":
			# 命中：停刀卸力、身体下沉、抽刀回收
			keys.append([0.76, P(Vector3(0.24, 0, 0.02), 0.80, 0.52, 0.10,
				Vector3(0.52, 0, 0.13), Vector3(-0.27, 0, -0.09),
				Vector3(0.50, 1.08, 0.04), Vector3(0.82, -0.55, 0.06),
				Vector3(-0.7, -1, 0.1)), 2])
			keys.append([0.90, P(Vector3(0.14, 0, 0.01), 0.88, 0.30, 0.02,
				Vector3(0.40, 0, 0.13), Vector3(-0.34, 0, -0.10),
				Vector3(0.38, 1.02, 0.02), Vector3(0.70, 0.35, 0.04),
				Vector3(-0.4, -1, 0)), 3])
		_:
			# 落空：劈地深蹲拖刀、长后摇起身
			keys.append([0.74, P(Vector3(0.30, 0, 0.03), 0.66, 0.74, 0.08,
				Vector3(0.56, 0, 0.13), Vector3(-0.22, 0, -0.08),
				Vector3(0.62, 0.60, 0.03), Vector3(0.72, -0.70, 0.05),
				Vector3(-0.95, -1, 0.15)), 2])
			keys.append([0.90, P(Vector3(0.24, 0, 0.02), 0.74, 0.58, 0.05,
				Vector3(0.50, 0, 0.14), Vector3(-0.28, 0, -0.09),
				Vector3(0.54, 0.72, 0.04), Vector3(0.80, -0.42, 0.05),
				Vector3(-0.6, -1, 0)), 3])
	keys.append([1.0, idle, 3])
	return keys

# ③ 招架：迎刀上提→刃口接触(0.48)→受力沉降→拨开→分开对峙
static func parry_keys(enemy: bool) -> Array:
	var idle := idle_pose(enemy, 0.0, 0)
	if enemy:
		return [
			[0.0, idle, 1],
			[0.32, P(Vector3(0.0, 0, 0), 0.82, 0.26, -0.15,
				Vector3(0.32, 0, 0.17), Vector3(-0.38, 0, -0.14),
				Vector3(0.38, 1.28, -0.04), Vector3(0.38, 0.90, -0.22),
				Vector3(-0.25, -1, 0.2)), 1],
			[0.48, P(Vector3(-0.14, 0, 0), 0.72, 0.38, 0.20,
				Vector3(0.28, 0, 0.18), Vector3(-0.50, 0, -0.13),
				Vector3(0.36, 1.32, -0.04), Vector3(0.66, 0.68, -0.34),
				Vector3(0.4, -1, 0.3)), 2],
			[0.72, P(Vector3(-0.08, 0, -0.04), 0.80, 0.32, 0.48,
				Vector3(0.30, 0, 0.14), Vector3(-0.44, 0, -0.16),
				Vector3(0.46, 1.08, -0.26), Vector3(0.88, 0.18, -0.48),
				Vector3(-0.5, -1, 0.5)), 3],
			[1.0, idle, 3],
		]
	return [
		[0.0, idle, 1],
		[0.32, P(Vector3(0.0, 0, 0), 0.90, 0.18, -0.20,
			Vector3(0.32, 0, 0.14), Vector3(-0.34, 0, -0.10),
			Vector3(0.40, 1.30, 0.10), Vector3(0.35, 0.92, 0.25),
			Vector3(-0.3, -1, 0)), 1],
		[0.48, P(Vector3(-0.10, 0, 0.01), 0.80, 0.30, 0.25,
			Vector3(0.30, 0, 0.16), Vector3(-0.44, 0, -0.13),
			Vector3(0.42, 1.34, 0.16), Vector3(0.62, 0.72, 0.38),
			Vector3(0.35, -1, -0.3)), 2],
		[0.72, P(Vector3(-0.02, 0, 0.08), 0.86, 0.34, 0.65,
			Vector3(0.34, 0, 0.22), Vector3(-0.36, 0, -0.04),
			Vector3(0.48, 1.10, 0.36), Vector3(0.85, 0.15, 0.55),
			Vector3(-0.6, -1, -0.5)), 3],
		[1.0, idle, 3],
	]

# ④ 侧闪：降重心→侧身让位→交叉步横移→落地转正面对敌人（lat=横移方向）
static func sidestep_keys(enemy: bool, lat: float) -> Array:
	var idle := idle_pose(enemy, 0.0, 0)
	var deep := 0.74 if enemy else 0.78
	var yaw_k := 0.42 if enemy else 0.58
	return [
		[0.0, idle, 1],
		[0.26, P(Vector3(-0.05, 0, lat * 0.08), deep, 0.36, lat * yaw_k * 0.7,
			Vector3(0.28, 0, 0.11 + lat * 0.10), Vector3(-0.30, 0, -0.09 + lat * 0.08),
			Vector3(0.34, 1.00, lat * 0.14), Vector3(0.72, 0.58, lat * 0.32),
			Vector3(-0.45, -1, -lat * 0.45)), 0],
		[0.52, P(Vector3(-0.10, 0, lat * 0.30), deep + 0.02, 0.40, lat * yaw_k,
			Vector3(0.08, 0, 0.11 + lat * 0.38), Vector3(-0.16, 0, -0.09 + lat * 0.24),
			Vector3(0.30, 0.98, lat * 0.30), Vector3(0.78, 0.48, lat * 0.38),
			Vector3(-0.6, -1, -lat * 0.65)), 2],
		[0.78, P(Vector3(-0.08, 0, lat * 0.36), deep + 0.08, 0.28, lat * yaw_k * 0.35,
			Vector3(0.30, 0, 0.11 + lat * 0.42), Vector3(-0.32, 0, -0.09 + lat * 0.28),
			Vector3(0.36, 1.08, lat * 0.20), Vector3(0.64, 0.70, lat * 0.16),
			Vector3(-0.35, -1, -lat * 0.25)), 3],
		[1.0, idle, 3],
	]

static func thrust_keys(enemy: bool) -> Array:
	var idle := idle_pose(enemy, 0.0, 0)
	return [
		[0.0, idle, 1],
		[0.34, P(Vector3(-0.08, 0, -0.02), 0.84, 0.22, -0.42,
			Vector3(0.30, 0, 0.14), Vector3(-0.40, 0, -0.11),
			Vector3(0.12, 1.12, -0.14), Vector3(0.88, 0.18, -0.18),
			Vector3(0.2, -1, -0.15)), 1],
		[0.58, P(Vector3(0.34, 0, 0.01), 0.82, 0.40, 0.12,
			Vector3(0.56, 0, 0.12), Vector3(-0.42, 0, -0.09),
			Vector3(0.62, 1.24, 0.02), Vector3(0.98, 0.02, 0.03),
			Vector3(-0.9, -1, 0.1)), 2],
		[0.80, P(Vector3(0.28, 0, 0.01), 0.84, 0.34, 0.20,
			Vector3(0.52, 0, 0.13), Vector3(-0.36, 0, -0.09),
			Vector3(0.52, 1.14, 0.06), Vector3(0.90, 0.22, 0.10),
			Vector3(-0.7, -1, 0)), 3],
		[1.0, idle, 3],
	]

static func guard_pose(enemy: bool, t: float, impact: float) -> Dictionary:
	var tremble := sin(t * 26.0) * 0.006 * clampf(impact * 4.0, 0.0, 1.0)
	var back := clampf(impact * 2.2, 0.0, 0.16)
	if enemy:
		return P(Vector3(-back, 0, 0), 0.78, 0.30, -0.12,
			Vector3(0.32, 0, 0.18), Vector3(-0.42, 0, -0.15),
			Vector3(0.36 + tremble, 1.16, 0.08), Vector3(0.30, 0.94, 0.34),
			Vector3(-0.25, -1, 0.15))
	return P(Vector3(-back, 0, 0), 0.83, 0.26, -0.16,
		Vector3(0.30, 0, 0.15), Vector3(-0.38, 0, -0.12),
		Vector3(0.36 + tremble, 1.20, 0.10), Vector3(0.26, 0.95, 0.36),
		Vector3(-0.3, -1, 0.15))

static func rest_pose(enemy: bool, t: float, seed_id: int) -> Dictionary:
	var br := sin(t * 2.4 + float(seed_id))
	return P(Vector3.ZERO, (0.86 if enemy else 0.90) + br * 0.012, 0.24, br * 0.03,
		Vector3(0.28, 0, 0.13), Vector3(-0.30, 0, -0.10),
		Vector3(0.30, 0.94 + br * 0.02, 0.05), Vector3(0.48, 0.52, 0.02),
		Vector3(-0.25, -1, 0))

# 移动步态：相位由实际位移距离驱动，支撑脚贴地、摆动脚画弧，不滑步
static func walk_pose(enemy: bool, phase: float, dir: float, lat: float) -> Dictionary:
	var s := sin(phase * TAU)
	var c := cos(phase * TAU)
	var stride := 0.30 if enemy else 0.34
	var py := (0.86 if enemy else 0.90) + absf(c) * 0.025
	var fl := Vector3(dir * s * stride, 0, 0.12 + lat * c * 0.10)
	var fr := Vector3(-dir * s * stride, 0, -0.10 - lat * c * 0.10)
	var pose := P(Vector3(0, 0, lat * s * 0.03), py,
		0.20 if dir > 0.0 else 0.06, s * 0.10 + lat * 0.35,
		fl, fr,
		Vector3(0.36, 1.12 + absf(c) * 0.02, 0.05), Vector3(0.60, 0.74, 0.04),
		Vector3(-0.45 * dir, -1, -lat * 0.3))
	pose["lift_l"] = maxf(0.0, c) * 0.10 if dir != 0.0 or lat != 0.0 else 0.0
	pose["lift_r"] = maxf(0.0, -c) * 0.10 if dir != 0.0 or lat != 0.0 else 0.0
	return pose

static func hit_keys(enemy: bool, kind: String) -> Array:
	var idle := idle_pose(enemy, 0.0, 0)
	if kind == "parried":
		# 刀被拨开：上扬后仰、踉跄退步
		return [
			[0.0, P(Vector3(0.10, 0, 0), 0.88, 0.06, -0.34,
				Vector3(0.36, 0, 0.14), Vector3(-0.36, 0, -0.11),
				Vector3(0.30, 1.52, -0.22), Vector3(0.20, 0.96, -0.34),
				Vector3(0.5, -1, 0.35)), 2],
			[0.45, P(Vector3(-0.16, 0, 0.02), 0.84, 0.10, -0.18,
				Vector3(0.26, 0, 0.15), Vector3(-0.50, 0, -0.12),
				Vector3(0.34, 1.28, -0.10), Vector3(0.46, 0.86, -0.14),
				Vector3(0.35, -1, 0.2)), 3],
			[1.0, idle, 3],
		]
	var big := kind == "heavy"
	return [
		[0.0, P(Vector3(-0.16 if big else -0.10, 0, 0.03), 0.82 if big else 0.86,
			-0.06 if big else 0.02, 0.42 if big else 0.30,
			Vector3(0.24, 0, 0.17), Vector3(-0.44, 0, -0.12),
			Vector3(0.30, 1.30, 0.30), Vector3(0.42, 0.72, 0.55),
			Vector3(0.55, -1, -0.45)), 2],
		[0.50, P(Vector3(-0.26 if big else -0.18, 0, 0.02), 0.80 if big else 0.85,
			0.16, 0.22,
			Vector3(0.22, 0, 0.16), Vector3(-0.52, 0, -0.11),
			Vector3(0.32, 1.08, 0.18), Vector3(0.58, 0.62, 0.30),
			Vector3(0.4, -1, -0.3)), 3],
		[1.0, idle, 3],
	]

static func down_pose(enemy: bool, lie: float, t: float) -> Dictionary:
	var br := sin(t * 1.4) * 0.006 * lie
	return P(Vector3(-0.10, 0, 0.02), lerpf(0.88 if enemy else 0.92, 0.60, lie) + br,
		lerpf(0.20, 0.55, lie), lerpf(0.1, 0.35, lie),
		Vector3(0.34, 0, 0.20), Vector3(-0.20, 0, -0.16),
		Vector3(0.42, lerpf(1.05, 0.55, lie), 0.30),
		Vector3(0.75, lerpf(0.5, -0.25, lie), 0.45),
		Vector3(-0.4, -1, -0.4), lie)

static func pose_for(u: Dictionary, t: float) -> Dictionary:
	var enemy: bool = int(u["side"]) == 1
	var state: String = u["state"]
	var ph: float = clampf(float(u["act_t"]) / maxf(float(u["act_dur"]), 0.01), 0.0, 1.0)
	match state:
		"down":
			return down_pose(enemy, 1.0, t)
		"downfall":
			var e := ph * ph * (3.0 - 2.0 * ph)
			return down_pose(enemy, e, t)
		"getup":
			# 撑地起身：躺→侧撑蹲→站起对峙
			if ph < 0.55:
				return down_pose(enemy, lerpf(1.0, 0.38, ph / 0.55), t)
			var crouch := P(Vector3(-0.06, 0, 0.02), 0.68, 0.52, 0.18,
				Vector3(0.40, 0, 0.17), Vector3(-0.30, 0, -0.12),
				Vector3(0.40, 0.86, 0.14), Vector3(0.72, 0.40, 0.20),
				Vector3(-0.5, -1, -0.2))
			return Char3D.lerp_pose(crouch, idle_pose(enemy, t, int(u["id"])),
				(ph - 0.55) / 0.45)
		"hit":
			return Char3D.eval_keys(hit_keys(enemy, String(u.get("hit_kind", "light"))), ph)
		"act":
			match String(u["act"]):
				"slash":
					return Char3D.eval_keys(slash_keys(enemy), ph)
				"counter":
					# 反击：从拨开位直接横斩，压缩预备
					var keys := slash_keys(enemy)
					return Char3D.eval_keys(keys, lerpf(0.30, 1.0, ph))
				"heavy":
					return Char3D.eval_keys(
						heavy_keys(enemy, String(u.get("anim_outcome", "miss"))), ph)
				"parry":
					return Char3D.eval_keys(parry_keys(enemy), ph)
				"dodge":
					return Char3D.eval_keys(
						sidestep_keys(enemy, float(u.get("dodge_lat", 1.0))), ph)
				"thrust":
					return Char3D.eval_keys(thrust_keys(enemy), ph)
				"guard":
					return guard_pose(enemy, t, float(u.get("impact_t", 0.0)))
				"rest":
					return rest_pose(enemy, t, int(u["id"]))
				"advance":
					return walk_pose(enemy, float(u.get("move_phase", 0.0)), 1.0, 0.0)
				"retreat":
					return walk_pose(enemy, float(u.get("move_phase", 0.0)), -1.0, 0.0)
				"lane_up":
					return walk_pose(enemy, float(u.get("move_phase", 0.0)), 0.0, -1.0)
				"lane_dn":
					return walk_pose(enemy, float(u.get("move_phase", 0.0)), 0.0, 1.0)
	return idle_pose(enemy, t, int(u["id"]))
