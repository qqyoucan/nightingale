extends Node3D
## P3 四动作验收演示：真实 3D 骨骼人物在原夜市场景正式战斗镜头下交锋。
## 13.5 秒：正常速度 横斩→侧闪 / 重劈→招架 / 反招架 / 重劈落空，后段慢动作重放。
## 无刀光/粒子/伤害数字/游戏 UI，仅左上小字标段落。

const Char3D := preload("res://scripts/char3d.gd")
var main: Node3D
var hero: Node3D
var enemy: Node3D
var t := 0.0
var label: Label
var done := false

func _pose(root := Vector3.ZERO, py := 0.94, pitch := 0.14, yaw := 0.0,
		fl := Vector3(0.27, 0, 0.11), fr := Vector3(-0.30, 0, -0.09),
		grip := Vector3(0.38, 1.16, 0.04), blade := Vector3(0.55, 0.82, 0.0),
		coat := Vector3(-0.3, -1, 0)) -> Dictionary:
	return {"root": root, "pelvis_y": py, "chest_pitch": pitch, "chest_yaw": yaw,
		"foot_l": fl, "foot_r": fr, "grip": grip, "blade": blade, "coat": coat}

# ---- 主角（灵活：大扭转、深余势）----
func hero_keys() -> Array:
	var idle := _pose()
	var idle2 := _pose(Vector3(0.22, 0, 0.05))
	return [
		# 横斩 1.0-2.7：待机→转体预备→蹬地驱动→掠过→余势过转→恢复
		[0.0, idle, 3], [1.0, idle, 1],
		[1.45, _pose(Vector3(-0.06, 0, -0.04), 0.87, 0.20, -0.78,
			Vector3(0.30, 0, 0.16), Vector3(-0.38, 0, -0.14),
			Vector3(-0.02, 1.28, -0.30), Vector3(-0.82, 0.42, -0.35), Vector3(0.25, -1, -0.3)), 1],
		[1.72, _pose(Vector3(0.16, 0, 0.02), 0.90, 0.26, 0.10,
			Vector3(0.42, 0, 0.13), Vector3(-0.34, 0, -0.10),
			Vector3(0.46, 1.22, 0.16), Vector3(0.96, 0.08, 0.28), Vector3(-0.7, -1, 0.3)), 0],
		[1.92, _pose(Vector3(0.30, 0, 0.05), 0.84, 0.34, 0.78,
			Vector3(0.48, 0, 0.12), Vector3(-0.30, 0, -0.08),
			Vector3(0.54, 1.04, 0.34), Vector3(0.55, -0.18, 0.82), Vector3(-0.9, -1, -0.5)), 2],
		[2.30, _pose(Vector3(0.34, 0, 0.06), 0.82, 0.38, 1.02,
			Vector3(0.46, 0, 0.14), Vector3(-0.26, 0, -0.05),
			Vector3(0.34, 0.84, 0.46), Vector3(-0.15, -0.38, 0.92), Vector3(-0.8, -1, -0.7)), 3],
		[2.75, idle2, 3],
		# 重劈被招架 3.0-5.0：沉重预备→蹬伸举刀→下劈接触→刀弹开后仰退步→恢复
		[3.05, _pose(Vector3(0.16, 0, 0.03), 0.80, 0.30, -0.25,
			Vector3(0.34, 0, 0.15), Vector3(-0.40, 0, -0.12),
			Vector3(0.10, 1.05, -0.12), Vector3(-0.35, 0.92, -0.15), Vector3(0.2, -1, 0)), 1],
		[3.55, _pose(Vector3(0.12, 0, 0.03), 0.99, -0.12, -0.15,
			Vector3(0.30, 0, 0.13), Vector3(-0.38, 0, -0.11),
			Vector3(0.16, 1.72, -0.05), Vector3(-0.55, 0.82, -0.08), Vector3(-0.15, -1, 0)), 1],
		[3.95, _pose(Vector3(0.38, 0, 0.04), 0.86, 0.48, 0.05,
			Vector3(0.52, 0, 0.12), Vector3(-0.28, 0, -0.09),
			Vector3(0.52, 1.28, 0.02), Vector3(0.88, -0.42, 0.05), Vector3(-0.85, -1, 0.1)), 0],
		[4.15, _pose(Vector3(0.30, 0, 0.04), 0.88, 0.18, -0.30,
			Vector3(0.40, 0, 0.14), Vector3(-0.38, 0, -0.12),
			Vector3(0.30, 1.48, -0.18), Vector3(0.25, 0.95, -0.30), Vector3(0.45, -1, 0.3)), 2],
		[4.55, _pose(Vector3(0.10, 0, 0.02), 0.90, 0.10, -0.10,
			Vector3(0.28, 0, 0.13), Vector3(-0.42, 0, -0.10),
			Vector3(0.34, 1.22, -0.05), Vector3(0.45, 0.88, -0.1), Vector3(0.2, -1, 0)), 3],
		[5.0, _pose(Vector3(0.05, 0, 0.02)), 3],
		# 招架清道夫重劈 5.3-7.1：迎刀上提→接触受力沉降→拨开→分开对峙
		[5.55, _pose(Vector3(0.05, 0, 0.02), 0.90, 0.18, -0.2,
			Vector3(0.32, 0, 0.14), Vector3(-0.34, 0, -0.10),
			Vector3(0.40, 1.30, 0.10), Vector3(0.35, 0.92, 0.25), Vector3(-0.3, -1, 0)), 1],
		[5.95, _pose(Vector3(-0.04, 0, 0.03), 0.80, 0.30, 0.25,
			Vector3(0.30, 0, 0.16), Vector3(-0.42, 0, -0.13),
			Vector3(0.42, 1.34, 0.16), Vector3(0.62, 0.72, 0.38), Vector3(0.35, -1, -0.3)), 2],
		[6.35, _pose(Vector3(0.02, 0, 0.10), 0.86, 0.34, 0.65,
			Vector3(0.34, 0, 0.20), Vector3(-0.36, 0, -0.06),
			Vector3(0.48, 1.10, 0.34), Vector3(0.85, 0.15, 0.55), Vector3(-0.6, -1, -0.5)), 3],
		[7.1, _pose(Vector3(0.0, 0, 0.06)), 3],
		# 重劈落空 7.4-9.3：举刀→劈地深蹲拖刀→长后摇起身
		[7.65, _pose(Vector3(-0.02, 0, 0.04), 0.82, 0.28, -0.22,
			Vector3(0.32, 0, 0.15), Vector3(-0.40, 0, -0.12),
			Vector3(0.08, 1.02, -0.10), Vector3(-0.38, 0.90, -0.12), Vector3(0.2, -1, 0)), 1],
		[8.05, _pose(Vector3(-0.04, 0, 0.04), 1.0, -0.14, -0.12,
			Vector3(0.28, 0, 0.13), Vector3(-0.38, 0, -0.11),
			Vector3(0.14, 1.74, -0.04), Vector3(-0.58, 0.80, -0.06), Vector3(-0.15, -1, 0)), 1],
		[8.38, _pose(Vector3(0.34, 0, 0.05), 0.68, 0.72, 0.08,
			Vector3(0.55, 0, 0.13), Vector3(-0.24, 0, -0.08),
			Vector3(0.62, 0.62, 0.03), Vector3(0.72, -0.68, 0.05), Vector3(-0.95, -1, 0.15)), 2],
		[8.85, _pose(Vector3(0.30, 0, 0.05), 0.74, 0.60, 0.05,
			Vector3(0.50, 0, 0.14), Vector3(-0.28, 0, -0.09),
			Vector3(0.55, 0.70, 0.04), Vector3(0.80, -0.45, 0.05), Vector3(-0.6, -1, 0)), 3],
		[9.35, _pose(Vector3(0.18, 0, 0.04), 0.92, 0.16, 0.0), 3],
	]

# ---- 清道夫（沉重克制：低重心、短步幅、小扭转、收势早）----
func enemy_keys() -> Array:
	var idle := _pose(Vector3.ZERO, 0.88, 0.18, 0.0,
		Vector3(0.30, 0, 0.15), Vector3(-0.34, 0, -0.13),
		Vector3(0.36, 1.10, 0.03), Vector3(0.62, 0.72, 0.0), Vector3(-0.2, -1, 0))
	return [
		[0.0, idle, 3], [1.55, idle, 1],
		# 侧闪横斩 1.55-2.7：降重心→侧身让位→交叉步横移→转正面对
		[1.80, _pose(Vector3(-0.05, 0, 0.10), 0.76, 0.34, 0.35,
			Vector3(0.28, 0, 0.20), Vector3(-0.30, 0, -0.02),
			Vector3(0.34, 1.02, 0.12), Vector3(0.70, 0.62, 0.30), Vector3(-0.4, -1, -0.4)), 0],
		[2.05, _pose(Vector3(-0.10, 0, 0.48), 0.78, 0.38, 0.55,
			Vector3(0.10, 0, 0.55), Vector3(-0.18, 0, 0.30),
			Vector3(0.30, 1.00, 0.30), Vector3(0.78, 0.50, 0.35), Vector3(-0.55, -1, -0.6)), 2],
		[2.40, _pose(Vector3(-0.08, 0, 0.52), 0.84, 0.26, 0.18,
			Vector3(0.30, 0, 0.62), Vector3(-0.32, 0, 0.38),
			Vector3(0.36, 1.08, 0.20), Vector3(0.65, 0.70, 0.15), Vector3(-0.3, -1, -0.2)), 3],
		[2.85, _pose(Vector3(-0.05, 0, 0.50), 0.88, 0.18, 0.0,
			Vector3(0.30, 0, 0.65), Vector3(-0.34, 0, 0.37),
			Vector3(0.36, 1.10, 0.10), Vector3(0.62, 0.72, 0.05), Vector3(-0.2, -1, 0)), 3],
		# 招架主角重劈 3.55-5.0：上提迎刀→接触沉降后退→拨开对峙
		[3.80, _pose(Vector3(-0.02, 0, 0.48), 0.84, 0.24, -0.15,
			Vector3(0.32, 0, 0.62), Vector3(-0.36, 0, 0.36),
			Vector3(0.38, 1.26, 0.02), Vector3(0.40, 0.88, -0.20), Vector3(-0.25, -1, 0.2)), 1],
		[4.02, _pose(Vector3(-0.16, 0, 0.48), 0.74, 0.36, 0.20,
			Vector3(0.28, 0, 0.64), Vector3(-0.48, 0, 0.34),
			Vector3(0.36, 1.30, -0.02), Vector3(0.66, 0.68, -0.32), Vector3(0.4, -1, 0.3)), 2],
		[4.45, _pose(Vector3(-0.10, 0, 0.44), 0.82, 0.30, 0.45,
			Vector3(0.30, 0, 0.60), Vector3(-0.42, 0, 0.32),
			Vector3(0.44, 1.08, -0.22), Vector3(0.88, 0.20, -0.45), Vector3(-0.5, -1, 0.5)), 3],
		[5.0, _pose(Vector3(-0.06, 0, 0.42), 0.88, 0.18, 0.0,
			Vector3(0.30, 0, 0.57), Vector3(-0.34, 0, 0.30),
			Vector3(0.36, 1.10, 0.06), Vector3(0.62, 0.72, 0.0), Vector3(-0.2, -1, 0)), 3],
		# 重劈主角（被招架）5.3-7.1
		[5.60, _pose(Vector3(-0.10, 0, 0.40), 0.76, 0.32, -0.18,
			Vector3(0.32, 0, 0.55), Vector3(-0.42, 0, 0.28),
			Vector3(0.06, 1.00, 0.0), Vector3(-0.40, 0.88, 0.05), Vector3(0.15, -1, 0)), 1],
		[5.95, _pose(Vector3(-0.12, 0, 0.40), 0.94, -0.08, -0.10,
			Vector3(0.28, 0, 0.53), Vector3(-0.40, 0, 0.27),
			Vector3(0.12, 1.64, 0.02), Vector3(-0.60, 0.78, 0.03), Vector3(-0.1, -1, 0)), 1],
		[6.28, _pose(Vector3(0.14, 0, 0.40), 0.80, 0.50, 0.05,
			Vector3(0.48, 0, 0.52), Vector3(-0.30, 0, 0.28),
			Vector3(0.50, 1.22, 0.0), Vector3(0.90, -0.40, -0.02), Vector3(-0.8, -1, 0)), 0],
		[6.50, _pose(Vector3(0.02, 0, 0.40), 0.82, 0.24, -0.28,
			Vector3(0.36, 0, 0.54), Vector3(-0.42, 0, 0.27),
			Vector3(0.28, 1.42, 0.16), Vector3(0.30, 0.92, 0.28), Vector3(0.4, -1, -0.3)), 2],
		[7.1, _pose(Vector3(-0.08, 0, 0.40), 0.88, 0.18, 0.0,
			Vector3(0.30, 0, 0.55), Vector3(-0.34, 0, 0.28),
			Vector3(0.36, 1.10, 0.05), Vector3(0.62, 0.72, 0.0), Vector3(-0.2, -1, 0)), 3],
		# 侧闪重劈落空 7.9-9.35
		[8.15, _pose(Vector3(-0.12, 0, 0.62), 0.76, 0.36, 0.40,
			Vector3(0.12, 0, 0.78), Vector3(-0.20, 0, 0.48),
			Vector3(0.30, 1.00, 0.22), Vector3(0.75, 0.55, 0.30), Vector3(-0.5, -1, -0.5)), 2],
		[8.60, _pose(Vector3(-0.10, 0, 0.70), 0.85, 0.24, 0.12,
			Vector3(0.30, 0, 0.85), Vector3(-0.34, 0, 0.56),
			Vector3(0.36, 1.08, 0.14), Vector3(0.64, 0.70, 0.10), Vector3(-0.3, -1, -0.2)), 3],
		[9.35, _pose(Vector3(-0.08, 0, 0.68), 0.88, 0.18, 0.0,
			Vector3(0.30, 0, 0.83), Vector3(-0.34, 0, 0.55),
			Vector3(0.36, 1.10, 0.08), Vector3(0.62, 0.72, 0.0), Vector3(-0.2, -1, 0)), 3],
	]

func setup(m: Node3D) -> void:
	main = m
	main.hero_level = 0
	main.hero_x = 18.6
	main.hero_floor = 0.0
	main.cam_floor = 0.0
	main.battle_active = true
	main.battle_cam_x = 18.6
	main.battle_cam_z = 12.6
	main.opening = false
	main.story_dead = true
	main.p14_stage = 5
	main.indoor_factor = 0.0
	main.hero_custom = ""
	main._apply_level_visibility()
	for n in ["status_label","objective_label","caption_label","clue_hint_label","dlg_panel","bag_panel","shop_panel","auto_btn","skip_btn","bag_btn","load_btn","version_btn","dlg_hint","zone_label","bt_ui"]:
		var node = main.get(n)
		if node: node.visible = false
	if main.bt_light: main.bt_light.light_energy = 0.0
	if main.hero: main.hero.visible = false
	if main.hero_blob: main.hero_blob.visible = false
	if main.hero_rim_l: main.hero_rim_l.visible = false
	if main.hero_rim_r: main.hero_rim_r.visible = false
	if main.hero_eye_spr: main.hero_eye_spr.visible = false
	if main.bt_enemy: main.bt_enemy.visible = false
	if main.bt_street_enemy: main.bt_street_enemy.visible = false
	if main.woman: main.woman.visible = false
	hero = Char3D.new()
	add_child(hero)
	hero.setup(Vector3(17.85, 0, 0.0), 1.0, false)
	enemy = Char3D.new()
	add_child(enemy)
	enemy.setup(Vector3(19.35, 0, 0.0), -1.0, true)
	var layer := CanvasLayer.new()
	add_child(layer)
	label = Label.new()
	label.position = Vector2(18, 12)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84, 0.92))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(label)
	DirAccess.make_dir_recursive_absolute("res://capture")

func _segment_name(tt: float) -> String:
	if tt < 1.0: return "3D骨骼 · 对峙"
	if tt < 2.85: return "① 横斩 / ④ 侧闪"
	if tt < 5.1: return "② 重劈 → ③ 招架"
	if tt < 7.2: return "③ 招架（反）"
	if tt < 9.45: return "② 重劈落空卸力"
	return "慢动作重放 · 招架+横斩"

func process_demo(delta: float) -> void:
	if done:
		return
	delta = 1.0 / 24.0  # 固定步长，逐帧可核对
	var prev_t := t
	t += delta
	# 9.45s 后慢动作重放 3.55-5.0（招架）与 1.0-2.75（横斩/侧闪）拼接
	var ct := t
	if t >= 9.45:
		var st := (t - 9.45) * 0.42
		ct = 3.45 + st if st < 1.65 else 0.95 + (st - 1.65)
	ct = minf(ct, 9.35)
	hero.apply_pose(Char3D.eval_keys(hero_keys(), ct))
	enemy.apply_pose(Char3D.eval_keys(enemy_keys(), ct))
	label.text = _segment_name(t)
	if main.hero: main.hero.visible = false
	if main.hero_rim_l: main.hero_rim_l.visible = false
	if main.hero_rim_r: main.hero_rim_r.visible = false
	if main.hero_eye_spr: main.hero_eye_spr.visible = false
	if main.bt_enemy: main.bt_enemy.visible = false
	if main.bt_street_enemy: main.bt_street_enemy.visible = false
	if main.woman: main.woman.visible = false
	if main.dlg_panel: main.dlg_panel.visible = false
	if main.zone_label: main.zone_label.visible = false
	main.battle_cam = 1.0
	main.battle_cam_x = 18.6
	main.battle_cam_z = 9.7
	main._set_state(6.0 + t)
	for cd in main.click_dots:
		if cd.get("node"): cd["node"].visible = false
	if main.hero: main.hero.visible = false
	if main.woman: main.woman.visible = false
	if main.bt_enemy: main.bt_enemy.visible = false
	if main.bt_street_enemy: main.bt_street_enemy.visible = false
	if int(t * 12.0) != int((t - delta) * 12.0) and t <= 13.55:
		get_viewport().get_texture().get_image().save_png(
			"res://capture/p3_%03d.png" % int(t * 12.0))
	# 分镜关键姿势截图（正式镜头原图，后期拼图加序号）
	var shots := [[1.45, "p3-shot-slash1"], [1.82, "p3-shot-slash2"], [2.30, "p3-shot-slash3"],
		[3.55, "p3-shot-heavy1"], [3.95, "p3-shot-parry1"], [4.15, "p3-shot-parry2"],
		[5.95, "p3-shot-heavy2"], [6.28, "p3-shot-parry3"], [8.38, "p3-shot-miss"],
		[2.05, "p3-shot-side1"], [8.15, "p3-shot-side2"]]
	for s in shots:
		if prev_t < float(s[0]) and t >= float(s[0]):
			get_viewport().get_texture().get_image().save_png("res://%s.png" % String(s[1]))
	if t >= 13.55:
		done = true
		print("P3DEMO DONE")
		get_tree().quit()
