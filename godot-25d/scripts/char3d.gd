extends Node3D
## 真实 3D 分节骨骼人物（Hao 2026-12-24 纠正：禁用 2D 纸片/逐帧贴图/黑描边）
## 体积网格部件 + 双骨 IK（手臂锁握柄、腿锁脚底落点）+ 实时光照/阴影，
## 在原夜市场景正式战斗镜头下接受霓虹侧光与地面真实反射。
## 姿态以关键帧字典定义（骨盆/胸腔/头/脚落点/握柄/刀向），插值+缓动驱动。

var facing := 1.0
var bulk := 1.0
var is_enemy := false
var origin := Vector3.ZERO
var parts := {}
var coat_tail: MeshInstance3D
var scarf_tail: MeshInstance3D

var _mats: Array = []  # [mat, base_albedo] 受击闪红用

func _mat(c: Color, rough := 0.85, metal := 0.0, emis := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	# 全角色统一光影: Fresnel 单边轮廓光(受场景真实光源方位/色温驱动,
	# 同精灵角色的边缘掩模轮廓光类型, 不是描边)
	m.rim_enabled = true
	m.rim = 0.45
	m.rim_tint = 0.65
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emis
	_mats.append([m, c])
	return m

func set_flash(f: float) -> void:
	# 受击瞬间材质闪红（真实材质变色，不加描边/贴图）
	for e in _mats:
		(e[0] as StandardMaterial3D).albedo_color = \
			(e[1] as Color).lerp(Color(1.0, 0.28, 0.20), clampf(f, 0.0, 1.0) * 0.62)

func _seg(name: String, r_top: float, r_bot: float, mat: Material) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = 1.0
	cm.radial_segments = 10
	cm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.layers = 1
	add_child(mi)
	parts[name] = mi
	return mi

func _ball(name: String, mat: Material) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 14
	sm.rings = 8
	sm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.layers = 1
	add_child(mi)
	parts[name] = mi
	return mi

func _box(name: String, mat: Material) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	bm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.layers = 1
	add_child(mi)
	parts[name] = mi
	return mi

func setup(p_origin: Vector3, p_facing: float, enemy: bool) -> void:
	origin = p_origin
	facing = p_facing
	is_enemy = enemy
	bulk = 1.22 if enemy else 1.0
	var coat := _mat(Color(0.23, 0.27, 0.38) if not enemy else Color(0.30, 0.28, 0.25), 0.9)
	var cloth := _mat(Color(0.28, 0.30, 0.36) if not enemy else Color(0.34, 0.32, 0.29), 0.95)
	var pants := _mat(Color(0.20, 0.22, 0.28) if not enemy else Color(0.26, 0.24, 0.21), 0.95)
	var skin := _mat(Color(0.80, 0.60, 0.45) if not enemy else Color(0.62, 0.50, 0.39), 0.65)
	var hair := _mat(Color(0.05, 0.045, 0.05), 0.9)
	var boot := _mat(Color(0.06, 0.055, 0.06), 0.7)
	var armor := _mat(Color(0.42, 0.44, 0.48), 0.45, 0.65)
	var accent := _mat(Color(0.10, 0.28, 0.62), 0.8) if not enemy else _mat(Color(0.45, 0.10, 0.09), 0.8)
	var blade_m := _mat(Color(0.75, 0.82, 0.90), 0.22, 0.92)
	var grip_m := _mat(Color(0.08, 0.07, 0.09), 0.9)
	# 躯干 / 骨盆 / 头
	_seg("torso", 0.85, 0.62, coat if not enemy else armor)
	_ball("pelvis", pants)
	_ball("chest", coat if not enemy else armor)
	_ball("head", skin)
	_ball("hair", hair)
	_ball("jaw", skin)
	if enemy:
		_ball("mask", armor)
		_ball("visor", _mat(Color(1.0, 0.16, 0.12), 0.4, 0.0, 1.8))
		_ball("pad_l", armor)
		_ball("pad_r", armor)
	else:
		_seg("scarf", 1.0, 1.0, accent)
		scarf_tail = _seg("scarf_tail", 0.55, 0.8, accent)
		_ball("eye", _mat(Color(0.25, 1.0, 0.55), 0.4, 0.0, 1.6))
	coat_tail = _seg("coat_tail", 0.62, 1.25, accent if enemy else coat)
	# 四肢
	for s in ["l", "r"]:
		_seg("upperarm_" + s, 0.95, 0.72, coat if not enemy else cloth)
		_seg("forearm_" + s, 0.78, 0.55, cloth)
		_ball("hand_" + s, skin)
		_seg("thigh_" + s, 1.0, 0.68, pants)
		_seg("shin_" + s, 0.66, 0.45, pants)
		_box("foot_" + s, boot)
		_ball("knee_" + s, pants)
		_ball("ankle_" + s, boot)
		_ball("elbow_" + s, cloth)
	# 太刀：刀身/护手/柄，跟随双手握柄
	_box("blade", blade_m)
	_seg("guard", 1.0, 1.0, grip_m)
	_seg("handle", 1.0, 1.0, grip_m)
	_seg("pommel", 1.0, 1.0, armor)

func _w(local: Vector3) -> Vector3:
	return origin + Vector3(facing * local.x, local.y, local.z)

func _place(mi: MeshInstance3D, a: Vector3, b: Vector3, r: float) -> void:
	var d := b - a
	var len := maxf(d.length(), 0.001)
	mi.position = (a + b) * 0.5
	mi.scale = Vector3(r, len, r)
	var dir := d / len
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.98:
		up = Vector3(0, 0, 1)
	mi.transform.basis = Basis.looking_at(dir, up).orthonormalized() * Basis(Vector3.RIGHT, PI / 2.0)
	mi.position = (a + b) * 0.5
	mi.scale = Vector3(r, len, r)

func _ball_at(name: String, pos: Vector3, scl: Vector3) -> void:
	var mi: MeshInstance3D = parts[name]
	mi.position = pos
	mi.scale = scl

func _ik_mid(a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var d := clampf(a.distance_to(b), 0.05, l1 + l2 - 0.01)
	var dir := (b - a).normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var perp := (pole - dir * pole.dot(dir))
	if perp.length() < 0.01:
		perp = Vector3(0, 0, 1)
	perp = perp.normalized()
	return a + dir * x + perp * h

## pose 键：root(Vector3) pelvis_y chest_pitch chest_yaw head_yaw
## foot_l/foot_r(Vector3) grip(Vector3) blade(Vector3 方向) lift_l/lift_r coat(Vector3 摆向)
func apply_pose(p: Dictionary) -> void:
	var root: Vector3 = p.get("root", Vector3.ZERO)
	var py: float = p.get("pelvis_y", 0.94) * (1.03 if is_enemy else 1.0)
	var pitch: float = p.get("chest_pitch", 0.12)
	var yaw: float = p.get("chest_yaw", 0.0)
	var pelvis := _w(root + Vector3(0, py, 0))
	# 胸腔方向：前倾 + 扭转（局部系）
	var fwd := Vector3(cos(yaw), 0, -sin(yaw))
	var side := Vector3(sin(yaw), 0, cos(yaw))
	var chest_dir := (fwd * sin(pitch) + Vector3.UP * cos(pitch)).normalized()
	var shoulder_c_local := root + Vector3(0, py, 0) + chest_dir * 0.50
	var shoulder_c := _w(shoulder_c_local)
	var hip_c := pelvis
	_place(parts["torso"], hip_c + Vector3(0, -0.04, 0), shoulder_c, 0.165 * bulk)
	_ball_at("pelvis", hip_c, Vector3(0.155, 0.125, 0.185) * bulk)
	_ball_at("chest", shoulder_c - chest_dir * 0.08, Vector3(0.175, 0.20, 0.225) * bulk)
	# 头：跟随胸腔 + 独立转向（始终尽量面对敌人）
	var hyaw: float = p.get("head_yaw", -yaw * 0.65)
	var hfwd := Vector3(cos(yaw + hyaw), 0, -sin(yaw + hyaw))
	var head_c_local := shoulder_c_local + chest_dir * 0.24 + hfwd * 0.03
	var head_c := _w(head_c_local)
	_ball_at("head", head_c, Vector3(0.105, 0.13, 0.10))
	_ball_at("hair", head_c + Vector3(-facing * hfwd.x * 0.035, 0.045, -hfwd.z * 0.035),
		Vector3(0.112, 0.125, 0.107))
	_ball_at("jaw", head_c + Vector3(facing * hfwd.x * 0.055, -0.075, hfwd.z * 0.055),
		Vector3(0.075, 0.07, 0.08))
	if is_enemy:
		_ball_at("mask", head_c + Vector3(facing * hfwd.x * 0.075, -0.01, hfwd.z * 0.075),
			Vector3(0.055, 0.105, 0.095))
		_ball_at("visor", head_c + Vector3(facing * hfwd.x * 0.118, 0.02, hfwd.z * 0.118),
			Vector3(0.020, 0.018, 0.072))
	else:
		_place(parts["scarf"], shoulder_c + chest_dir * 0.10 - Vector3(0, 0.035, 0),
			shoulder_c + chest_dir * 0.17 - Vector3(0, 0.035, 0), 0.105)
		var lag: Vector3 = p.get("coat", Vector3(-0.25, -1, 0))
		var st0 := shoulder_c - Vector3(facing * 0.10, 0.02, -0.06)
		_place(scarf_tail, st0, st0 + Vector3(facing * lag.x * 0.35, -0.34, lag.z * 0.35), 0.045)
		_ball_at("eye", head_c + Vector3(facing * hfwd.x * 0.095, 0.015, hfwd.z * 0.095 + 0.045),
			Vector3(0.016, 0.016, 0.016))
	# 外套下摆：自骨盆垂落，带滞后摆向
	var coat_lag: Vector3 = p.get("coat", Vector3(-0.3, -1, 0))
	var coat_top := hip_c + Vector3(-facing * 0.05, 0.02, 0)
	var coat_bot := coat_top + Vector3(facing * coat_lag.x * 0.38, -0.44, coat_lag.z * 0.38)
	_place(coat_tail, coat_top, coat_bot, 0.135 * bulk)
	# 双腿：脚落点固定（迈步段 lift 抬脚），膝 IK 向前
	for s in ["l", "r"]:
		var sgn := 1.0 if s == "l" else -1.0
		var hip := _w(root + Vector3(0, py - 0.03, sgn * 0.105 * bulk))
		var foot_local: Vector3 = p.get("foot_" + s, Vector3(0.25 if s == "l" else -0.28, 0, sgn * 0.10))
		foot_local.y += float(p.get("lift_" + s, 0.0))
		var ankle := _w(foot_local + Vector3(0, 0.09, 0))
		var knee := _ik_mid(hip, ankle, 0.46, 0.46, Vector3(facing, -0.15, sgn * 0.25))
		_place(parts["thigh_" + s], hip, knee, 0.088 * bulk)
		_place(parts["shin_" + s], knee, ankle, 0.062 * bulk)
		_ball_at("knee_" + s, knee, Vector3.ONE * 0.07 * bulk)
		_ball_at("ankle_" + s, ankle, Vector3(0.055, 0.05, 0.055))
		var foot_mi: MeshInstance3D = parts["foot_" + s]
		foot_mi.position = _w(foot_local + Vector3(0.055, 0.035, 0))
		foot_mi.scale = Vector3(0.24, 0.07, 0.095)
		foot_mi.rotation = Vector3(0, 0 if facing > 0 else PI, 0)
	# 双臂：双手锁握柄两端（右手靠护手、左手靠柄尾），肘 IK 向下后
	var grip_local: Vector3 = p.get("grip", Vector3(0.38, 1.15, 0.05))
	var blade_dir_local: Vector3 = (p.get("blade", Vector3(0.55, 0.8, 0)) as Vector3).normalized()
	var grip := _w(root + grip_local)
	var bdir := Vector3(facing * blade_dir_local.x, blade_dir_local.y, blade_dir_local.z).normalized()
	var hand_r := grip
	var hand_l := grip - bdir * 0.15
	for s in ["l", "r"]:
		var sgn := 1.0 if s == "l" else -1.0
		var sh_local := shoulder_c_local + side * (sgn * 0.21 * bulk) - chest_dir * 0.03
		var sh := _w(sh_local)
		if is_enemy:
			_ball_at("pad_" + s, sh + Vector3(0, 0.045, 0), Vector3(0.115, 0.09, 0.115) * bulk)
		var hand := hand_l if s == "l" else hand_r
		var elbow := _ik_mid(sh, hand, 0.32, 0.30, Vector3(-facing * 0.7, -1.0, sgn * 0.55))
		_place(parts["upperarm_" + s], sh, elbow, 0.068 * bulk)
		_place(parts["forearm_" + s], elbow, hand, 0.052 * bulk)
		_ball_at("elbow_" + s, elbow, Vector3.ONE * 0.055 * bulk)
		_ball_at("hand_" + s, hand, Vector3(0.05, 0.045, 0.05))
	# 太刀跟随握柄
	var blade_len := 0.80 if not is_enemy else 0.72
	var guard_p := grip + bdir * 0.045
	var tip := guard_p + bdir * blade_len
	var blade_mi: MeshInstance3D = parts["blade"]
	blade_mi.position = (guard_p + tip) * 0.5
	blade_mi.scale = Vector3(blade_len, 0.038, 0.008)
	var up := Vector3.UP if absf(bdir.dot(Vector3.UP)) < 0.95 else Vector3(0, 0, 1)
	blade_mi.transform.basis = Basis.looking_at(bdir, up).orthonormalized() * Basis(Vector3.UP, -PI / 2.0)
	blade_mi.position = (guard_p + tip) * 0.5
	blade_mi.scale = Vector3(blade_len, 0.038, 0.008)
	_place(parts["guard"], guard_p - bdir * 0.012, guard_p + bdir * 0.012, 0.045)
	_place(parts["handle"], grip - bdir * 0.20, guard_p, 0.021)
	_place(parts["pommel"], grip - bdir * 0.235, grip - bdir * 0.20, 0.026)
	# 倒地：整身绕脚底支点向后倒（真实体积旋转，非贴图翻转）
	var lie: float = clampf(float(p.get("lie", 0.0)), 0.0, 1.0)
	if lie > 0.001:
		var pivot := _w(root + Vector3(0, 0.04, 0))
		var ang := facing * lie * 1.32
		var rot := Basis(Vector3(0, 0, 1), ang)
		for k in parts:
			var mi: MeshInstance3D = parts[k]
			mi.transform = Transform3D(rot * mi.transform.basis,
				pivot + rot * (mi.position - pivot))

static func lerp_pose(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	var out := {}
	var keys := ["root", "foot_l", "foot_r", "grip", "blade", "coat"]
	for k in keys:
		var va: Vector3 = a.get(k, Vector3.ZERO)
		var vb: Vector3 = b.get(k, va)
		out[k] = va.lerp(vb, u)
	for k in ["pelvis_y", "chest_pitch", "chest_yaw", "head_yaw", "lie"]:
		out[k] = lerpf(float(a.get(k, 0.0)), float(b.get(k, a.get(k, 0.0))), u)
	# 迈步抬脚：脚落点移动时画弧离地，落点不变时严格接地
	for s in ["l", "r"]:
		var fa: Vector3 = a.get("foot_" + s, Vector3.ZERO)
		var fb: Vector3 = b.get("foot_" + s, fa)
		var dist := Vector2(fa.x - fb.x, fa.z - fb.z).length()
		out["lift_" + s] = sin(PI * u) * clampf(dist * 0.35, 0.0, 0.11) if dist > 0.04 else 0.0
	return out

## 关键帧序列求值：keys=[[t, pose, ease_to_next], ...] ease: 0线性 1缓入 2缓出 3缓入出
static func eval_keys(keys: Array, t: float) -> Dictionary:
	if t <= float(keys[0][0]):
		return keys[0][1]
	for i in keys.size() - 1:
		var t0 := float(keys[i][0])
		var t1 := float(keys[i + 1][0])
		if t <= t1:
			var u := clampf((t - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0)
			match int(keys[i][2]) if keys[i].size() > 2 else 3:
				1: u = u * u
				2: u = 1.0 - (1.0 - u) * (1.0 - u)
				3: u = u * u * (3.0 - 2.0 * u)
			return lerp_pose(keys[i][1], keys[i + 1][1], u)
	return keys[keys.size() - 1][1]
