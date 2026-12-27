extends Node3D

# ---------- P2-1D 海报风绘制控件（斜切/剪影破框/胶片格，拒绝圆角描边钮） ----------
class Poster:
	extends Button
	var kind := "card"        # card/chip/execute/react/timeline/status/subtitle/situation
	var title := ""
	var sub := ""
	var accent := Color(0.72, 0.16, 0.12)
	var tex: Texture2D
	var card_tex: Texture2D  # 事件卡新卡面(43张之一)
	var hot := false          # hover/选中放大倾斜
	var dim := false
	var cells: Array = []     # timeline: [{glyph,tex,accent}] / status: unit dicts
	var prog := 0.0           # timeline 执行进度
	var phase := ""
	var on_wheel: Callable  # battlelog 展开后滚轮回滚
	var touch_id := -1
	var touch_start := Vector2.ZERO
	func _gui_input(event: InputEvent) -> void:
		# Project disables touch-to-mouse emulation; accept genuine tap once.
		if event is InputEventScreenTouch and not disabled:
			if event.pressed:
				if touch_id < 0:
					touch_id = event.index; touch_start = event.position
			elif event.index == touch_id:
				touch_id = -1
				if Rect2(Vector2.ZERO, size).has_point(event.position) and event.position.distance_to(touch_start) < 24.0:
					pressed.emit()
			accept_event()
			return
		if event is InputEventScreenDrag and event.index == touch_id:
			if event.position.distance_to(touch_start) >= 24.0: touch_id = -1
			accept_event()
			return
		if kind == "battlelog" and event is InputEventMouseButton and event.pressed \
				and on_wheel.is_valid():
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				on_wheel.call(1); accept_event()
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				on_wheel.call(-1); accept_event()
	func _ready() -> void:
		focus_mode = Control.FOCUS_NONE
		clip_contents = false
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for n in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(n, StyleBoxEmpty.new())
	# 战斗显示字体(Hao 2026-12-24): 粗黑斜体大字报感, 学P5排版不复制界面/字体;
	# 中文大字=得意黑 Smiley Sans Oblique(OFL), 西文/数字=Anton(OFL),
	# 小字保留现行易读字体; 授权见 assets/fonts/LICENSE-*.txt, 子集零缺字
	static var _display_font: Font
	# 43张新卡面(Hao 2026-12-26实施): 简洁漫画海报风真实图标, game-icons CC BY 3.0
	# 授权见 assets/cards/LICENSE-game-icons.txt; 文件名加ng-前缀避开导出排除表card-*/dodge-*
	static var _card_tex_cache: Dictionary = {}
	static func card_texture_by_key(key: String) -> Texture2D:
		if key == "": return null
		if not _card_tex_cache.has(key):
			var path := "res://assets/cards/ng-%s.png" % key
			_card_tex_cache[key] = load(path) if ResourceLoader.exists(path) else null
		return _card_tex_cache[key]
	static func card_texture(act: String, num: int) -> Texture2D:
		match act:
			"quick": return card_texture_by_key("sword-%d" % num) if num >= 1 and num <= 9 else null
			"heavy": return card_texture_by_key("heavy-%d" % num) if num >= 1 and num <= 9 else null
			"defend": return card_texture_by_key("shield-%d" % num) if num >= 1 and num <= 9 else null
			"dodge": return card_texture_by_key("dodge-%d" % num) if num >= 1 and num <= 9 else null
			"wild": return card_texture_by_key("special-nightingale")
			"blood": return card_texture_by_key("special-bloodpact")
			"void": return card_texture_by_key("special-phantom")
		return null
	static func all_card_textures_ok() -> int:
		var n := 0
		for act in ["quick", "heavy", "defend", "dodge"]:
			for num in range(1, 10):
				if card_texture(act, num): n += 1
		for act in ["wild", "blood", "void"]:
			if card_texture(act, 0): n += 1
		for ev in ["adrenaline", "opening", "jam", "surge"]:
			if card_texture_by_key("event-" + ev): n += 1
		return n
	static var _latin_font: Font
	func _font() -> Font:
		return ThemeDB.fallback_font
	func _disp() -> Font:
		if _display_font == null:
			_display_font = load("res://assets/fonts/smiley_display_subset.ttf")
		return _display_font if _display_font else _font()
	func _latin() -> Font:
		if _latin_font == null:
			_latin_font = load("res://assets/fonts/anton_display_subset.ttf")
		return _latin_font if _latin_font else _font()
	func _txt(t: String, pos: Vector2, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
		# 大字(>=12)走粗黑显示体, 小字走易读体, 不全糊成海报
		draw_string(_disp() if sz >= 12 else _font(), pos, t, align, w, sz, col)
	func _txt_latin(t: String, pos: Vector2, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
		draw_string(_latin(), pos, t, align, w, sz, col)
	# 杂志风粗体(Hao 2026-12-24 22:55): 字填满按钮, 随按钮斜切倾斜, 粗黑大字报
	func _txt_mag(t: String, center: Vector2, max_w: float, max_h: float, col: Color, latin := false) -> void:
		var f := _latin() if latin else _disp()
		var sz := int(max_h)
		while sz > 8 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w:
			sz -= 1
		var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_set_transform(center, deg_to_rad(-4.0), Vector2(1.0, 1.12))
		draw_string(f, Vector2(-tw * 0.5 + 1.5, sz * 0.36 + 1.5), t,
			HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, 0.65 * col.a))
		draw_string(f, Vector2(-tw * 0.5, sz * 0.36), t,
			HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	func _txt_poster(t: String, anchor: Vector2, sz: int, col: Color,
			right := false, latin := false) -> void:
		# 海报粗体吸附血条(Hao 2026-12-25): -4度斜贴+硬阴影+纵向拉伸,
		# anchor为基线左端(right=true时为右端), 中文得意黑/数字Anton
		var f := _latin() if latin else _disp()
		var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var x0 := -tw if right else 0.0
		draw_set_transform(anchor, deg_to_rad(-4.0), Vector2(1.0, 1.12))
		draw_string(f, Vector2(x0 + 1.5, 1.5), t,
			HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, 0.7 * col.a))
		draw_string(f, Vector2(x0, 0), t,
			HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 粗斜大字报字体(Hao 2026-12-25): 只换字体形态, 不做剪贴字块/黑白撞色;
	# 原界面配色(骨白/青绿/琥珀), -4度斜贴+纵向拉伸+硬投影, 无底块无描边框
	func _poster_segs(segs: Array, anchor: Vector2, col: Color, right := false) -> void:
		var f := _disp()
		var tw := 0.0
		for sg in segs:
			tw += f.get_string_size(String(sg[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(sg[1])).x
		var x0 := -tw if right else 0.0
		draw_set_transform(anchor, deg_to_rad(-4.0), Vector2(1.0, 1.12))
		for pass_i in 2:
			var cx := x0 + (1.5 if pass_i == 0 else 0.0)
			var cy := 1.5 if pass_i == 0 else 0.0
			var c := Color(0, 0, 0, 0.7 * col.a) if pass_i == 0 else col
			for sg in segs:
				var t := String(sg[0]); var sz := int(sg[1])
				# 同色描边加粗字重(Hao: 只是字体更粗), 非黑白字块
				draw_string_outline(f, Vector2(cx, cy), t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, maxi(2, sz / 6), c)
				draw_string(f, Vector2(cx, cy), t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
				cx += f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	func _poly(pts: PackedVector2Array, col: Color) -> void:
		draw_colored_polygon(pts, col)
	func _slant(inset := 10.0) -> PackedVector2Array:
		return PackedVector2Array([Vector2(inset, 0), Vector2(size.x, inset * 0.55),
			Vector2(size.x - inset, size.y), Vector2(0, size.y - inset * 0.55)])

	func _icon(act: String, c: Vector2, r: float, col: Color) -> void:
		# 生死牌局四类原创图标: 剑/粗剑/盾/人形(无扑克花色)
		match act:
			"quick":  # 剑: 斜刃+护手+柄
				draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.75, -r), c + Vector2(r * 0.15, r * 0.35), c + Vector2(-r * 0.05, r * 0.15)]), col)
				draw_line(c + Vector2(-r * 0.35, r * 0.05), c + Vector2(r * 0.25, r * 0.65), col, r * 0.22)
				draw_line(c + Vector2(-r * 0.05, r * 0.35), c + Vector2(-r * 0.7, r * 0.95), col, r * 0.30)
			"heavy":  # 粗剑(Hao 2026-12-25确认样图): 剑模型剑身加宽, 同色
				draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.82, -r), c + Vector2(r * 0.18, r * 0.38), c + Vector2(-r * 0.48, r * 0.02), c + Vector2(r * 0.24, -r * 0.78)]), col)
				draw_line(c + Vector2(-r * 0.52, r * 0.08), c + Vector2(r * 0.28, r * 0.62), col, r * 0.24)
				draw_line(c + Vector2(-r * 0.12, r * 0.36), c + Vector2(-r * 0.72, r * 0.98), col, r * 0.34)
			"defend":  # 盾
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, -r * 0.9), c + Vector2(r * 0.7, -r * 0.9), c + Vector2(r * 0.7, r * 0.1), c + Vector2(0, r), c + Vector2(-r * 0.7, r * 0.1)]), col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.42, -r * 0.62), c + Vector2(r * 0.42, -r * 0.62), c + Vector2(r * 0.42, r * 0.02), c + Vector2(0, r * 0.66), c + Vector2(-r * 0.42, r * 0.02)]), Color(0.02, 0.03, 0.05, 0.85))
			"dodge":  # 人形侧身移动: 头+躯干倾斜+迈步
				draw_circle(c + Vector2(r * 0.35, -r * 0.72), r * 0.30, col)
				draw_line(c + Vector2(r * 0.25, -r * 0.42), c + Vector2(-r * 0.15, r * 0.25), col, r * 0.36)
				draw_line(c + Vector2(-r * 0.15, r * 0.25), c + Vector2(r * 0.55, r * 0.95), col, r * 0.30)
				draw_line(c + Vector2(-r * 0.15, r * 0.25), c + Vector2(-r * 0.75, r * 0.80), col, r * 0.30)
				draw_line(c + Vector2(r * 0.10, -r * 0.20), c + Vector2(r * 0.80, r * 0.10), col, r * 0.26)
				for i in 3:  # 移动残线
					draw_line(c + Vector2(-r * (0.55 + i * 0.28), -r * 0.35 + i * r * 0.3), c + Vector2(-r * (0.95 + i * 0.28), -r * 0.35 + i * r * 0.3), Color(col.r, col.g, col.b, 0.45), r * 0.14)
	# 生死牌局牌面极简版(Hao 2026-12-24 22:17「卡太丑了,哪怕不要那么复杂」):
	# 深底+一条斜切主色带+中央一个大而清晰的cel平涂图形(粗黑描边/少细节/多留白),
	# 左上角大数字, 无碎片无杂纹无小装饰; 四色霓虹红/电蓝/橙黄/青绿撞色
	func _cp(o: Vector2, u: float, pts: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for q in pts:
			out.append(o + (q as Vector2) * u)
		return out
	func _outline(o: Vector2, u: float, pts: Array, col: Color, wd: float) -> void:
		var pp := _cp(o, u, pts); pp.append(pp[0])
		draw_polyline(pp, col, wd * u)
	func _card_face(o: Vector2, w: float, act: String, num: int, hot2: bool, a: float) -> void:
		# 新卡面优先: 220x308成品图整张绘制(数字/图标/牌名已在图内), 选中只加光晕白边
		var ctex := card_texture(act, num)
		if ctex:
			var ch := w * 308.0 / 220.0
			if hot2:
				draw_rect(Rect2(o - Vector2(3, 3), Vector2(w + 6, ch + 6)), Color(1, 1, 1, 0.35 * a))
			draw_rect(Rect2(o + Vector2(2, 3), Vector2(w, ch)), Color(0, 0, 0, 0.55 * a))
			draw_texture_rect(ctex, Rect2(o, Vector2(w, ch)), false, Color(1, 1, 1, a))
			if hot2:
				draw_rect(Rect2(o, Vector2(w, ch)), Color(1, 1, 1, 0.95 * a), false, 2.0)
			return
		if num == 0 and act == "defend":
			# 空槽: 不冒充真牌, 只画暗色空位
			var eh := w * 308.0 / 220.0
			draw_rect(Rect2(o, Vector2(w, eh)), Color(0.03, 0.035, 0.045, 0.85 * a))
			draw_rect(Rect2(o, Vector2(w, eh)), Color(0.45, 0.47, 0.50, 0.7 * a), false, 1.2)
			return
		var u := w / 72.0
		var main := Color(0.55, 0.25, 0.27)  # 回退牌面同降饱和明度(Hao 2026-12-26)
		match act:
			"defend": main = Color(0.29, 0.45, 0.53)
			"heavy": main = Color(0.64, 0.42, 0.32)
			"dodge": main = Color(0.68, 0.58, 0.38)
			"wild": main = Color(0.41, 0.33, 0.50)  # P5-C 夜莺万能: 紫
			"blood": main = Color(0.49, 0.25, 0.27)  # P5-C 血契: 深红
			"void": main = Color(0.32, 0.34, 0.35)  # P5-C 虚影: 灰
		var ink := Color(0.02, 0.02, 0.04, a)
		var mc := Color(main.r, main.g, main.b, a)
		var frame := [Vector2(3, 0), Vector2(72, 0), Vector2(69, 96), Vector2(0, 96)]
		if hot2:  # 选中: 一圈主色光晕即可, 不叠多层
			_outline(o - Vector2(2.5, 2.5) * u, u * 1.07, frame,
				Color(main.r, main.g, main.b, 0.55 * a), 5.0)
		_poly(_cp(o, u, frame), Color(0.035, 0.045, 0.07, a))  # 深底
		# 一条斜切主色带(下半部), 其余留白
		_poly(_cp(o, u, [Vector2(1, 74), Vector2(71, 52), Vector2(70, 72), Vector2(0, 94)]), mc)
		match act:
			"wild":  # 夜莺: 月+鸟剪影(原创图标, 无扑克花色)
				draw_circle(o + Vector2(50, 20) * u, 9.0 * u, Color(0.97, 0.95, 0.85, a))
				draw_circle(o + Vector2(45, 17) * u, 8.0 * u, Color(0.035, 0.045, 0.07, a))
				var bird := [Vector2(10, 70), Vector2(24, 52), Vector2(40, 40), Vector2(52, 36), Vector2(62, 42), Vector2(52, 48), Vector2(48, 62), Vector2(30, 66), Vector2(16, 78)]
				_poly(_cp(o, u, bird), mc); _outline(o, u, bird, ink, 3.0)
				_poly(_cp(o, u, [Vector2(28, 54), Vector2(44, 44), Vector2(42, 60)]), Color(1, 1, 1, a))
				draw_circle(o + Vector2(54, 41) * u, 2.4 * u, Color(1, 1, 1, a))
				_poly(_cp(o, u, [Vector2(60, 40), Vector2(68, 44), Vector2(59, 47)]), Color(0.98, 0.80, 0.42, a))
				draw_line(o + Vector2(18, 78) * u, o + Vector2(56, 78) * u, ink, 3.0 * u)  # 枝
			"blood":  # 血契: 粗剑+血滴
				var blade_b := [Vector2(61, 9), Vector2(40, 63), Vector2(19, 49), Vector2(43, 13)]
				_poly(_cp(o, u, blade_b), mc); _outline(o, u, blade_b, ink, 3.5)
				draw_line(o + Vector2(20, 54) * u, o + Vector2(38, 64) * u, ink, 6.0 * u)
				draw_line(o + Vector2(28, 61) * u, o + Vector2(15, 84) * u, ink, 8.0 * u)
				draw_circle(o + Vector2(22, 26) * u, 6.0 * u, mc)
				_poly(_cp(o, u, [Vector2(22, 12), Vector2(28, 26), Vector2(16, 26)]), mc)
			"void":  # 虚影: 人形虚线残影
				draw_arc(o + Vector2(36, 34) * u, 11.0 * u, 0, TAU, 24, mc, 3.0 * u)
				for k in 4:
					draw_line(o + Vector2(20 + k * 3, 52 + k * 8) * u, o + Vector2(52 - k * 3, 52 + k * 8) * u, Color(mc.r, mc.g, mc.b, (0.85 - k * 0.18) * a), 3.5 * u)
			"quick":  # 大太刀: 白刃+红刃口+黑柄, 一道斩弧
				draw_arc(o + Vector2(36, 52) * u, 30.0 * u, deg_to_rad(105), deg_to_rad(255), 24, mc, 5.0 * u)
				var blade := [Vector2(58, 10), Vector2(36, 60), Vector2(25, 53), Vector2(46, 14)]
				_poly(_cp(o, u, blade), Color(0.97, 0.98, 1.0, a))
				_outline(o, u, blade, ink, 3.0)
				draw_line(o + Vector2(58, 10) * u, o + Vector2(36, 60) * u, mc, 3.0 * u)
				draw_line(o + Vector2(24, 56) * u, o + Vector2(35, 62) * u, ink, 5.0 * u)  # 护手
				draw_line(o + Vector2(29, 60) * u, o + Vector2(17, 82) * u, ink, 7.0 * u)  # 柄
			"defend":  # 大盾徽: 蓝盾+白内芯
				var shield := [Vector2(16, 18), Vector2(56, 18), Vector2(56, 50), Vector2(36, 80), Vector2(16, 50)]
				_poly(_cp(o, u, shield), mc)
				_outline(o, u, shield, ink, 4.0)
				_poly(_cp(o, u, [Vector2(25, 27), Vector2(47, 27), Vector2(47, 48), Vector2(36, 67), Vector2(25, 48)]),
					Color(0.97, 0.98, 1.0, a))
			"heavy":  # 大粗剑(Hao 2026-12-25确认样图): 剑模型剑身加宽+橙黄剑身+白刃口+黑柄, 一道斩弧
				draw_arc(o + Vector2(36, 52) * u, 30.0 * u, deg_to_rad(105), deg_to_rad(255), 24, mc, 5.0 * u)
				var blade_h := [Vector2(61, 9), Vector2(40, 63), Vector2(19, 49), Vector2(43, 13)]
				_poly(_cp(o, u, blade_h), mc)
				_outline(o, u, blade_h, ink, 3.5)
				draw_line(o + Vector2(58, 14) * u, o + Vector2(39, 60) * u,
					Color(0.97, 0.98, 1.0, a), 4.0 * u)  # 白刃口
				draw_line(o + Vector2(20, 54) * u, o + Vector2(38, 64) * u, ink, 6.0 * u)  # 护手
				draw_line(o + Vector2(28, 61) * u, o + Vector2(15, 84) * u, ink, 8.0 * u)  # 柄
			"dodge":  # 侧身剪影: 青绿大形+一道残影弧
				draw_arc(o + Vector2(38, 50) * u, 29.0 * u, deg_to_rad(100), deg_to_rad(260), 24,
					Color(main.r, main.g, main.b, 0.45 * a), 6.0 * u)
				draw_circle(o + Vector2(47, 21) * u, 7.0 * u, mc)  # 头
				var coat := [Vector2(38, 30), Vector2(50, 34), Vector2(58, 62), Vector2(34, 66), Vector2(16, 54)]
				_poly(_cp(o, u, coat), mc)  # 长外套躯干
				_outline(o, u, coat, ink, 3.5)
				draw_line(o + Vector2(36, 62) * u, o + Vector2(52, 84) * u, ink, 9.0 * u)
				draw_line(o + Vector2(36, 62) * u, o + Vector2(52, 84) * u, mc, 6.0 * u)  # 前腿
				draw_line(o + Vector2(30, 62) * u, o + Vector2(12, 80) * u, ink, 9.0 * u)
				draw_line(o + Vector2(30, 62) * u, o + Vector2(12, 80) * u, mc, 6.0 * u)  # 后腿
		# 粗黑边+主色内边(选中白边)
		_outline(o, u, frame, ink, 4.5)
		_outline(o, u, frame, Color(1, 1, 1, a) if hot2 else mc, 2.0)
		if act in ["wild", "blood", "void"]:  # 特殊牌底部两字小签(图标优先, 只此例外)
			var sp_name: String = {"wild": "夜莺", "blood": "血契", "void": "虚影"}[act]
			_txt(sp_name, o + Vector2(0, 93) * u, int(13.0 * u), Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, w)
		if num > 0:  # 左上角大数字, 牌面无其他文字
			_txt_latin(str(num), o + Vector2(8, 32) * u, int(32.0 * u), ink)
			_txt_latin(str(num), o + Vector2(6, 30) * u, int(32.0 * u), Color(1, 1, 1, a))
	func _draw() -> void:
		var bone := Color(0.94, 0.91, 0.83)
		var acid := Color(0.42, 0.98, 0.72)
		var a := 0.45 if dim else 1.0
		match kind:
			"card", "react":
				_poly(_slant(8.0), Color(0.015, 0.015, 0.02, 0.96 * a))
				# 剪影只在牌面内（裁中心区放大），不破框遮字、不被邻牌裁切
				_poly(PackedVector2Array([Vector2(3, size.y * 0.58), Vector2(size.x - 3, size.y * 0.34),
					Vector2(size.x - 3, size.y * 0.52), Vector2(3, size.y * 0.76)]),
					Color(accent.r, accent.g, accent.b, 0.50 * a))
				if tex:
					var tw := size.x - 10.0
					draw_texture_rect_region(tex, Rect2(5, 9, tw, size.y - 50),
						Rect2(28, 0, 104, 112), Color(1, 1, 1, 0.95 * a))
				# 底部实心名牌：名字与槽位/体力永远可读，不与剪影重叠
				draw_rect(Rect2(2, size.y - 38, size.x - 4, 36), Color(0.01, 0.01, 0.015, 0.97 * a))
				draw_rect(Rect2(2, size.y - 38, size.x - 4, 2), Color(accent.r, accent.g, accent.b, a))
				var pts := _slant(8.0)
				pts.append(pts[0])
				draw_polyline(pts, Color(accent.r, accent.g, accent.b, (1.0 if hot else 0.8) * a), 2.5 if hot else 1.6)
				# 时间槽刻度（左上小格：重斩2格，其余1格）
				for i in int(phase):
					draw_rect(Rect2(5 + i * 11, 4, 8, 4), Color(0.42, 0.98, 0.72, a))
				var gs := 21 if title.length() > 1 else 24
				_txt(title, Vector2(2, size.y - 17), gs, Color(bone.r, bone.g, bone.b, a),
					HORIZONTAL_ALIGNMENT_CENTER, size.x - 4)
				if sub != "":
					var ss := 9
					while ss > 7 and _font().get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss).x > size.x - 6:
						ss -= 1
					_txt(sub, Vector2(3, size.y - 5), ss, Color(acid.r, acid.g, acid.b, 0.97 * a),
						HORIZONTAL_ALIGNMENT_CENTER, size.x - 6)
			"handcard":
				_card_face(Vector2.ZERO, size.x, sub, int(phase), hot, a)
			"info":
				pass  # x倍率显示已取消(Hao 2026-12-26), 结算机制不变
			"weather":
				# 天气: 原斜切小牌布局(深底+青绿边), 只换粗斜字体, 骨白字
				_poly(_slant(6.0), Color(0.02, 0.025, 0.03, 0.92))
				var ptsw := _slant(6.0); ptsw.append(ptsw[0])
				draw_polyline(ptsw, Color(accent.r, accent.g, accent.b, 0.9), 1.6)
				var wname := title.trim_prefix("天气：")
				_poster_segs([["天气：", 15], [wname, 22]], Vector2(14, 22), bone)
			"chip":
				_poly(_slant(6.0), Color(0.02, 0.02, 0.025, 0.90 * a))
				var pts2 := _slant(6.0); pts2.append(pts2[0])
				draw_polyline(pts2, Color(accent.r, accent.g, accent.b, 0.8 * a), 1.4)
				if title != "":
					_txt_mag(title, size * 0.5, size.x - 10, size.y * 0.88,
						Color(bone.r, bone.g, bone.b, a))
			"execute":
				_poly(_slant(14.0), Color(0.23, 0.04, 0.04, 0.96 * a))
				_poly(PackedVector2Array([Vector2(0, size.y - 10), Vector2(size.x, size.y - 22),
					Vector2(size.x - 8, size.y), Vector2(8, size.y)]), Color(0, 0, 0, 0.55 * a))
				var pts3 := _slant(14.0); pts3.append(pts3[0])
				draw_polyline(pts3, Color(bone.r, bone.g, bone.b, 0.62 * a), 1.6)
				_txt_mag("交锋", Vector2(size.x * 0.5, size.y * 0.40), size.x - 16,
					size.y * 0.60, Color(bone.r, bone.g, bone.b, a))
				# 英文绿克制(Hao 2026-12-26): 酸性亮绿 -> 暗鼠尾草绿, 字号收小
				_txt_mag("EXECUTE", Vector2(size.x * 0.5, size.y * 0.82), size.x - 18,
					13, Color(0.36, 0.50, 0.43, a), true)
			"timeline":
				draw_rect(Rect2(0, 0, size.x, size.y), Color(0.01, 0.01, 0.015, 0.94))
				for i in int(size.x / 14.0):
					draw_rect(Rect2(4 + i * 14, 3, 7, 4), Color(0.85, 0.83, 0.76, 0.75))
					draw_rect(Rect2(4 + i * 14, size.y - 7, 7, 4), Color(0.85, 0.83, 0.76, 0.75))
				# 牌型英文标记横幅(PAIR/STRAIGHT/TRIPLE/SAME/SINGLE, 标杆V2)
				if title != "":
					var bw2 := maxf(76.0, _latin().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 16.0)
					_poly(PackedVector2Array([Vector2(2, 1), Vector2(bw2, 1), Vector2(bw2 - 7, 16), Vector2(2, 16)]),
						Color(accent.r, accent.g, accent.b, 0.95))
					_txt_mag(title, Vector2(bw2 * 0.5, 8.5), bw2 - 10, 15, Color(0.92, 0.90, 0.86), true)
				if sub != "":  # 体力链56→53→51: 得意黑画(Anton子集无空格曾成豆腐块)
					_txt(sub, Vector2(82, 13), 11, Color(0.72, 0.58, 0.36),
						HORIZONTAL_ALIGNMENT_RIGHT, size.x - 90.0)
				# 已选牌收拢(Hao 2026-12-26): 固定50px槽距居中成组,
				# 不再按面板宽度三等分摊开; 小卡40宽, 槽间只留10px
				var slot_pitch := 50.0
				var slot_x0 := (size.x - (slot_pitch * 2.0 + 40.0)) * 0.5
				var slot := 0
				for c in cells:
					_card_face(Vector2(slot_x0 + slot * slot_pitch, 20), 40.0,
						String(c.get("act", "quick")), int(c.get("num", 0)), false, 1.0)
					slot += 1
				while slot < 3:
					var cx2 := slot_x0 + slot * slot_pitch
					_card_face(Vector2(cx2, 20), 40.0, "defend", 0, false, 0.38)
					_txt("—", Vector2(cx2, size.y - 3), 8, Color(0.55, 0.57, 0.55),
						HORIZONTAL_ALIGNMENT_CENTER, 40.0)
					slot += 1
				if prog > 0.0:
					draw_rect(Rect2(0, size.y - 2, size.x * clampf(prog, 0.0, 1.0), 2), Color(0.36, 0.50, 0.43))
			"status":
				# 格斗游戏式血条: 玩家左上/敌人右上镜像, 只生命+体力两条;
				# 更细克制暗色(Hao 2026-12-26): 血13->7/体力6->4, 降饱和明度,
				# 去白高光, x倍率显示取消(结算机制不变)
				var foe_blk := title == "enemy"
				_poly(_slant(8.0), Color(0.01, 0.01, 0.015, 0.72))
				if cells.is_empty():
					_txt("—", Vector2(12, 20), 12, bone)
				else:
					var u: Dictionary = cells[0]
					var hp_f := clampf(float(u["hp"]) / maxf(float(u["maxhp"]), 1.0), 0.0, 1.0)
					var st_f := clampf(float(u["stam"]) / maxf(float(u.get("maxstam", 100.0)), 1.0), 0.0, 1.0)
					var bx := 10.0
					var bw := size.x - 20.0
					var hp_col := Color(0.30, 0.52, 0.42) if hp_f > 0.5 else (Color(0.62, 0.50, 0.24) if hp_f > 0.2 else Color(0.60, 0.23, 0.20))  # 双方一致: >50%暗绿/<=50%暗黄/<=20%暗红
					var hp_num := "%d/%d" % [int(round(float(u["hp"]))), int(round(float(u["maxhp"])))]
					if foe_blk:
						_poster_segs([[String(u["name"]), 15]], Vector2(bx + bw, 13), bone, true)
						_poster_segs([[hp_num, 17]], Vector2(bx, 14), bone)  # 只显数字, 无"生命"二字
					else:
						_poster_segs([[String(u["name"]), 15]], Vector2(bx, 13), bone)
						_poster_segs([[hp_num, 17]], Vector2(bx + bw, 14), bone, true)
					draw_rect(Rect2(bx, 17, bw, 7), Color(0.10, 0.10, 0.11, 0.95))
					var hp_w := bw * hp_f
					var hp_x := bx + bw - hp_w if foe_blk else bx
					draw_rect(Rect2(hp_x, 17, hp_w, 7), hp_col)
					draw_rect(Rect2(bx, 17, bw, 7), Color(0.55, 0.54, 0.50, 0.45), false, 1.0)
					draw_rect(Rect2(bx, 27, bw, 4), Color(0.10, 0.10, 0.11, 0.95))
					var st_w := bw * st_f
					var st_x := bx + bw - st_w if foe_blk else bx
					draw_rect(Rect2(st_x, 27, st_w, 4), Color(0.62, 0.42, 0.25))
					draw_rect(Rect2(bx, 27, bw, 4), Color(0.45, 0.44, 0.41, 0.40), false, 1.0)
					var st_num := "%d/%d" % [int(round(float(u["stam"]))), int(round(float(u.get("maxstam", 100.0))))]
					if foe_blk:
						_poster_segs([["体力 ", 11], [st_num, 14]], Vector2(bx + bw, 43), bone, true)
					else:
						_poster_segs([["体力 ", 11], [st_num, 14]], Vector2(bx, 43), bone)
			"envhint":
				# 环境卡常驻提示(Hao 2026-12-25): 不藏感叹号, 顶部居中一强一弱明示
				_poly(_slant(6.0), Color(0.01, 0.01, 0.015, 0.85))
				var ptse := _slant(6.0); ptse.append(ptse[0])
				draw_polyline(ptse, Color(0.95, 0.72, 0.12, 0.85), 1.4)
				draw_rect(Rect2(0, 0, 5, size.y), Color(0.95, 0.72, 0.12))
				var tx0 := 10.0
				if card_tex:  # 事件卡常驻条带新卡面缩略图
					draw_texture_rect(card_tex, Rect2(8, 1, 23, 32), false)
					tx0 = 38.0
				_txt(title, Vector2(tx0, 15), 12, Color(0.98, 0.80, 0.42))
				var fs2 := 10
				while fs2 > 8 and _font().get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x > size.x - tx0 - 6:
					fs2 -= 1
				_txt(sub, Vector2(tx0, 29), fs2, Color(0.90, 0.89, 0.84))
			"battlelog":
				# 战斗记录: 收起=小号浅灰圆形感叹号(Hao 2026-12-26: 整体做小
				# 浅灰不抢眼, 30->22), 点击展开回滚+说明, 再点收起
				var grey := Color(0.78, 0.79, 0.80)
				if phase != "open":
					var c := size * 0.5
					draw_circle(c + Vector2(0.8, 1.2), size.x * 0.5 - 1, Color(0, 0, 0, 0.5))
					draw_circle(c, size.x * 0.5 - 1, Color(0.05, 0.05, 0.055, 0.88))
					draw_arc(c, size.x * 0.5 - 1.5, 0, TAU, 40, Color(grey.r, grey.g, grey.b, 0.85), 1.4)
					draw_line(c + Vector2(0, -5.5), c + Vector2(0, 2), grey, 2.8)
					draw_circle(c + Vector2(0, 5.8), 1.7, grey)
					if sub != "":
						var fw := mini(342, int(_font().get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) + 18)
						draw_rect(Rect2(26, 0, fw, 22), Color(0.015, 0.018, 0.024, 0.88))
						_txt(sub, Vector2(34, 15), 11, bone, HORIZONTAL_ALIGNMENT_LEFT, fw - 12)
				else:
					_poly(_slant(6.0), Color(0.01, 0.01, 0.015, 0.92))
					var ptsl := _slant(6.0); ptsl.append(ptsl[0])
					draw_polyline(ptsl, Color(grey.r, grey.g, grey.b, 0.45), 1.2)
					draw_line(Vector2(16, 5), Vector2(16, 16), grey, 3.0)
					draw_circle(Vector2(16, 21), 2.0, grey)
					var ly := 31.0
					for ln in cells:
						var fs1 := 10
						while fs1 > 8 and _font().get_string_size(String(ln), HORIZONTAL_ALIGNMENT_LEFT, -1, fs1).x > size.x - 16:
							fs1 -= 1
						_txt(String(ln), Vector2(8, ly), fs1, Color(0.88, 0.87, 0.82))
						ly += 14.0
			"subtitle":
				_poly(_slant(10.0), Color(0.01, 0.012, 0.018, 0.94))
				draw_rect(Rect2(5, 3, 3, size.y - 6), accent)
				_txt(title, Vector2(14, 14), 12, bone)
				var fs := 11
				for i in cells.size():
					_txt(String(cells[i]), Vector2(14, 27 + i * 12), fs, bone, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28)
			"situation":
				_poly(_slant(9.0), Color(0.012, 0.012, 0.016, 0.96))
				# 黑白新闻照片区: 灰阶剪影 + 斜雨条
				draw_rect(Rect2(8, 8, size.x - 16, 52), Color(0.20, 0.21, 0.22))
				if card_tex:  # 事件卡滑入: 右侧整张新卡面
					draw_texture_rect(card_tex, Rect2(size.x - 86, 6, 78, 109), false)
				elif tex:
					draw_texture_rect_region(tex, Rect2(size.x * 0.42, 8, size.x * 0.48, 52),
						Rect2(28, 0, 104, 112), Color(1, 1, 1, 0.95))
				for i in 6:
					draw_line(Vector2(16 + i * 28, 14 + (i % 3) * 12), Vector2(4 + i * 28, 34 + (i % 3) * 12),
						Color(0.85, 0.86, 0.86, 0.5), 2.0)
				_txt(sub, Vector2(12, 24), 10, Color(0.92, 0.92, 0.90))
				draw_rect(Rect2(0, 64, size.x, 7), accent)  # 黄/暗红警示条
				_txt(title, Vector2(12, 100), 17 if card_tex else 29, bone)
				var words := phase  # body 复用 phase 字段
				var line := ""; var ly := 116.0
				for ch in words:
					if _font().get_string_size(line + ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x > (size.x - 104 if card_tex else size.x - 38):
						_txt(line, Vector2(12, ly), 10, Color(0.80, 0.82, 0.80)); line = ch; ly += 13.0
					else:
						line += ch
				if line != "":
					_txt(line, Vector2(12, ly), 10, Color(0.80, 0.82, 0.80))
## P2 单对单/单对多（Hao 2026-12-24：暂停多对多，队友参战不做）
## 动作参考武士零节奏姿态：极快出刀、翻滚旋转闪避、命中顿帧血雾、干脆收刀；
## 保留重量速度反差。太刀(主角长刀) vs 单手刀(清道夫短刀快而短)。
## 共享连续行动时间轴：决策窗口下指令，动作前后摇占用真实时间，
## 可覆盖/打断/衔接；四指令快攻/重攻/防御/闪避，只生命+体力两数值，
## 空槽应急防御或回合末回体力（Hao 2026-12-24 定版，覆盖七牌/架势/平衡/调息）。
## 去蓄势：重击靠更长前后摇付代价。2-3 条深度带，选目标/站位/包夹。
## 人物为探索同款像素人物（Hao 2026-12-24 否决 3D 分节模型，定保持像素风格
## 与探索一致）：btp-* 帧来自 Hao 人物帧大包 I-ACT-01（17类动作/290帧位+580掩模，
## 旧 gen_battle_pixel.py 已加护栏禁止覆盖，见 docs/10_人物帧接入.md），
## 主角蓝围巾长外套、清道夫灰甲面罩，pixel_size 与探索同为 0.024，
## 脚踝接小腿末端、鞋底接地。
## P2-1D 正式界面：地下拳场海报风（黑底/骨白/暗红/酸性青绿、斜切牌、
## 扇形招式牌、胶片时间轴、局势牌侧滑、决策张扬/交锋菜单退场）。

const FRAME_N := {"idle": 2, "stance": 12, "slash": 12, "heavy": 12, "heavyhit": 12, "heavymiss": 12,
	"heavyparried": 12, "parry": 12, "sidestep": 12, "thrust": 6, "counter": 8,
	"guard": 5, "break": 8, "walk": 8, "hit": 4, "down": 4, "getup": 4}
# V3(Hao 2026-12-25供包, assets/c2-v3-legacy_slots.json): 只替换
# contractguard/reclaimworker 六项动作显示 slash/heavy/guard/hit/break/
# sidestep(=dodge)。数组为 legacy 帧位->V3关键帧序号(重复=停留,非新帧);
# 160x112/根X80/足底Y104/pixel_size0.024 与现行一致, 不缩放不旋转不叠武器
# (棍/机械臂已烘入帧内, V3帧名无刀影锚点故不生成漂浮轨迹)。
# thrust/counter/parry/idle/stance/walk/down/getup/death 保留原实现(V2倒地起身)。
const V3_SLOTS := {
	"contractguard": {
		"slash": [0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5],
		"heavy": [0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5],
		"guard": [0, 1, 2, 2, 3], "hit": [0, 1, 1, 2],
		"break": [0, 0, 1, 1, 2, 2, 3, 3],
		"dodge": [0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3]},
	"reclaimworker": {
		"slash": [0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5],
		"heavy": [0, 0, 1, 1, 1, 2, 2, 3, 3, 3, 4, 4],
		"guard": [0, 1, 2, 2, 3], "hit": [0, 1, 1, 2],
		"break": [0, 0, 1, 1, 2, 2, 3, 3],
		"dodge": [0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3]}}
var npc6_slots: Dictionary = {}
var npc6_loaded := false  # 只尝试加载一次: 文件缺失/损坏时不再每帧重读和刷错误日志
func _npc6_frame(who: String, act: String, idx: int) -> String:
	if not npc6_loaded:
		npc6_loaded = true
		var raw = JSON.parse_string(FileAccess.get_file_as_string("res://assets/npc6_legacy_slot_map.json"))
		npc6_slots = raw.get("actors", {}) if raw is Dictionary else {}
	if who not in npc6_slots:
		return ""
	var a := act
	if a in ["thrust", "counter"]:
		a = "slash"
	elif a == "parry":
		a = "guard"
	elif a in ["heavyhit", "heavymiss", "heavyparried"]:
		a = "heavy"; idx = clampi(8 + idx / 3, 8, 11)
	if a not in npc6_slots[who]:
		a = "idle"; idx = 0
	var slots: Array = npc6_slots[who][a]
	if slots.is_empty():
		return ""
	return String(slots[clampi(idx, 0, slots.size() - 1)]).trim_suffix(".png")
var tex_cache := {}
const RimSync = preload("res://scripts/rim_sync.gd")
var _rim_texture_cache: Dictionary = {}
var asset_blade_anchors: Dictionary = {}  # 人物帧大包逐帧刀根/刀尖(像素坐标)
func _load_asset_blade_anchors() -> void:
	if not asset_blade_anchors.is_empty():
		return
	var raw = JSON.parse_string(FileAccess.get_file_as_string(
		"res://assets/nightingale_blade_anchors.json"))
	asset_blade_anchors = raw.get("anchors", {}) if raw is Dictionary else {}
	for extra in ["boss_blade_anchors.json", "scav_blade_anchors.json", "c2_enemy_motion_anchors.json"]:
		var raw2 = JSON.parse_string(FileAccess.get_file_as_string(
			"res://assets/" + extra))
		if raw2 is Dictionary:
			for k in raw2.get("anchors", {}):
				asset_blade_anchors[k] = raw2["anchors"][k]
const ARENA_X := 18.6  # 街道默认竞技场
var arena_x := ARENA_X  # P2-2: 办公楼内原地开打, 由 main 设置
var arena_y := 0.0
var arena_indoor := false
const ENGAGE_DIST := 1.52  # 交锋距离(中心距): 以内正常出招, 以外选攻击自动接近占时
const WINDOW_LEN := 3.6  # 一次执行段时长，之后开新决策窗口
const SLOWMO := 0.10     # 决策窗口时间流速（世界不完全停止）
const REACH := 1.25
const STANDOFF := 1.52  # 对峙间距(中心距): 刀尖前伸约1.1m+身体半径, 未攻击不相碰
const BODY_MIN := 1.52  # 同带碰撞最小中心距(非攻击状态)

# 四指令(Hao 2026-12-24 定版, 覆盖七牌): 快攻/重攻/防御/闪避;
# counter 为防御精准招架自动衔接的反击, 不是指令牌。只生命+体力两数值,
# 无架势/平衡累积系统: 破防/失衡/滑倒/倒地由具体事件直接触发短暂状态。
# dur=总时长 strike=命中时刻 cost=体力 dmg=伤害 slots=时间槽(每轮4槽)
const ACT := {  # heavy strike0.62=接触帧heavy-8, 旧0.70落heavy-10血火晚两帧
	"quick":   {"name": "快攻", "dur": 0.46, "strike": 0.24, "cost": 8.0, "slots": 1, "dmg": 13.0, "lunge": 0.65},
	"heavy":   {"name": "重攻", "dur": 1.18, "strike": 0.62, "cost": 18.0, "slots": 1, "dmg": 30.0, "lunge": 0.45},
	"counter": {"name": "反击", "dur": 0.42, "strike": 0.20, "cost": 4.0, "slots": 1, "dmg": 16.0, "lunge": 0.60},
	"defend":  {"name": "防御", "dur": 0.82, "strike": -1.0, "cost": 4.0, "slots": 1},
	"dodge":   {"name": "闪避", "dur": 0.58, "strike": -1.0, "cost": 6.0, "slots": 1},
}
const CARD_ACTS := ["quick", "heavy", "defend", "dodge"]
# V1.1(Hao 2026-12-24 21:31-21:47): 体力=攻击力(命中瞬间体力%为伤害倍率),
# 击中/招架/闪避成功回气, 无回合末自动恢复; 应急防御取消;
# 近中远距离系统取消(Hao 2026-12-24 23:05): 克制环只看牌, 动画接近拉开纯演出;
# 敌人意图不显示; 环境卡只作用于牌局(抽牌/手牌/牌型/体力)。
const HIT_REGEN := {"quick": 6.0, "heavy": 10.0, "counter": 6.0}
const PARRY_REGEN := 8.0
const DODGE_REGEN := 6.0
const GUARD_REGEN := 4.0  # 格挡成功回气(旧伤复发双倍)
const STAND_SPACING := 1.90  # 对峙间距(纯演出, 无距离档规则)
# 武器数据(只太刀+清道夫单手刀两套, 留结构扩展): 快攻动画变体轮换,
# 玩家只下"快攻"指令, 具体挥斩由武器/熟练度决定, 不逐招点牌
const WEAPONS := {
	# 玩家武器三档(成长曲线 docs/12): 廉价直刀开局 -> 像样太刀 -> 公司制式刃
	# P5-1 装备差异化: 横向取舍, 无全面最优. act_mult=分招伤害, cost_acts=分招体力
	"cheapblade": {"name": "廉价直刀", "quick_variants": ["slash", "slash", "thrust"],
		"cost_mult": 0.95, "dmg_mult": 0.62, "dur_mult": 1.08, "wear_mult": 1.6,
		"act_mult": {"heavy": 0.80}, "trait": "desperate"},  # 亡命: 血<35%伤害+40%; 磨损快但维修最便宜
	"streetknife": {"name": "街头短刀", "quick_variants": ["slash", "thrust", "slash"],
		"cost_mult": 1.0, "dmg_mult": 0.78, "dur_mult": 0.85, "wear_mult": 1.3,
		"act_mult": {"heavy": 0.55, "counter": 1.25},
		"cost_acts": {"quick": 0.65, "dodge": 0.70, "heavy": 1.30},
		"reach_bonus": -0.25, "trait": "nimble"},  # 快攻/闪避省体力, 重击几乎没用, 射程短
	"katana": {"name": "像样太刀", "quick_variants": ["slash", "slash", "thrust"],
		"cost_mult": 1.0, "dmg_mult": 1.0, "dur_mult": 1.0, "wear_mult": 1.0,
		"act_mult": {"counter": 1.30}, "trait": "parry"},  # 均衡; 招架回气+4, 反击+30%
	"heavycleaver": {"name": "重型砍刀", "quick_variants": ["slash", "slash", "thrust"],
		"cost_mult": 1.25, "dmg_mult": 1.05, "dur_mult": 1.25, "wear_mult": 0.8,
		"act_mult": {"quick": 0.75, "heavy": 1.45, "counter": 0.80},
		"cost_acts": {"dodge": 1.30}, "trait": "crush"},  # 重击破防耗体力翻倍; 笨重费体力
	"companyblade": {"name": "公司制式刃", "quick_variants": ["slash", "thrust", "slash"],
		"cost_mult": 0.92, "dmg_mult": 1.18, "dur_mult": 0.94, "wear_mult": 0.55,
		"cost_acts": {"heavy": 1.25, "dodge": 1.15}, "trait": "pierce"},  # 破甲: 无视一半防具减伤; 维修最贵
	"tanto": {"name": "单手刀", "quick_variants": ["slash", "thrust", "slash"],
		"cost_mult": 0.92, "dmg_mult": 0.85, "dur_mult": 0.88, "wear_mult": 1.1},
	# 办公楼BOSS六臂六刃(Hao 2026-12-24): 快攻六臂连斩/三刃突刺轮换,
	# 伤害高于清道夫单手刀, 动作更沉; 初版数值待 Hao 实玩裁决
	"sixblades": {"name": "六刃", "quick_variants": ["slash", "slash", "thrust"],
		"cost_mult": 1.05, "dmg_mult": 1.42, "dur_mult": 1.12, "wear_mult": 0.7},
	# 清道夫三型(Hao 2026-12-24 直接接入, 公司势力, 数值初版待实玩裁决)
	"shieldbaton": {"name": "盾+警棍", "quick_variants": ["slash", "slash", "thrust"],
		"cost_mult": 1.10, "dmg_mult": 0.90, "dur_mult": 1.18, "wear_mult": 0.8, "guard_mult": 0.42},
	"pulsegun": {"name": "脉冲步枪", "quick_variants": ["slash", "slash", "slash"],
		"cost_mult": 0.85, "dmg_mult": 0.72, "dur_mult": 0.92, "wear_mult": 0.6, "ranged": true, "trait": "pulse"},  # 脉冲牌面特性: 快攻命中额外回气
	# C2勤务员短警棍 / R-09机械手: 逐帧动作锚点驱动短轨迹, 不冒充刀光
	"contractbaton": {"name": "短警棍", "quick_variants": ["slash", "slash", "thrust"],
		"cost_mult": 1.08, "dmg_mult": 0.72, "dur_mult": 1.05, "wear_mult": 1.1},
	"reclaimarm": {"name": "机械手", "quick_variants": ["thrust", "slash", "thrust"],
		"cost_mult": 1.20, "dmg_mult": 1.15, "dur_mult": 1.15, "wear_mult": 0.0},
	"arcspear": {"name": "电弧长枪", "quick_variants": ["thrust", "slash", "thrust"],
		"cost_mult": 0.95, "dmg_mult": 1.05, "dur_mult": 0.95, "wear_mult": 0.9, "reach_bonus": 0.60, "trait": "arc"},  # 电弧牌面特性: 快攻命中附加麻痹硬直
}
const MAX_SLOTS := 3  # 生死牌局: 3行动槽
var main: Node3D
var active := false
var scenario := "1v1"
var units: Array = []          # Array[Dictionary]
var time := 0.0
var window_open := true        # 决策窗口（慢动作）
var exec_t := 0.0              # 执行段已走时间
var player_target := -1
var gauntlet_current := 1  # 车轮战: 当前唯一交战敌人id, 其余画外等待
var gauntlet_entering := false  # 下一位正从街上走入, 进场前不攻击
var ally_mode := "focus"       # focus/protect/pin/retreat
var result := ""               # win/lose/escape
var no_escape := false         # BOSS战无法撤离
var intro_t := -1.0
var intro_cue := 0            # BOSS变身开场剩余时间(>=0播放中, 决策未开)
const INTRO_DUR := 3.4         # 常服转身->膨胀->爆衣->抓刀->架势
var battle_log: Array = []  # 每回合经过一行, 点击小框展开回滚(Hao 2026-12-24)
var log_expanded := false
var log_scroll := 0  # 从最新往上滚的行数
var battle_log_ui: Poster
var _last_blog := ""
var _last_blog_t := -9.0
var result_explanation := ""
var result_explanation_t := -99.0
var hover_card := -1
var help_card := -1
var log_line := "":
	set(v):
		log_line = v
		if v != "" and (v != _last_blog or time - _last_blog_t > 0.35):
			_last_blog = v; _last_blog_t = time
			battle_log.append(v)
			while battle_log.size() > 80:
				battle_log.pop_front()
			if battle_log_ui:
				_refresh_battle_log()
var rng := RandomNumberGenerator.new()
var demo_mode := false

var ui: Control
var ui_top: Label
var ui_log: Label
var ui_timeline: Label
var btn_execute: Button
var cards: Array = []        # P2-1D 扇形招式牌 {node,act,base_pos,base_rot,idx}
var timeline_ui: Poster
var status_ui: Poster
var enemy_status_ui: Poster
var subtitle_ui: Poster
var situation_ui: Poster
var hover_act := ""
var last_queued_act := ""
var prep_act := ""           # 选牌时人物同步准备姿态
var prep_t := 0.0
var fx_labels: Array = []      # {node,t}
var menu_root: Control       # 决策菜单（交锋时收起退场）
var react_root: Control      # 交锋中仅留极小临时防御
var menu_t := 0.0
var burst_pool: Array = []   # 血/火花粒子（只在攻击瞬间）
var hitstop := 0.0           # 命中顿帧（武士零式短暂停顿）
var sfx_alt := false
var fx_enabled := true  # 关闭特效版验收开关（刀影/残影/粒子全关，动作不变）
var ghost_pool: Array = []  # 闪避极短残影
var blood_pool_decals: Array = []  # 地面血泊(渐扩/反光/久留淡出)
var fx_light_pool: Array = []  # 接触点短促光照（火花/剑气轻微光渲染）
var spark_core_pool: Array = []  # 拼刀接触光核: additive辉光面片, 只在金属接触瞬间
var swing_light: OmniLight3D   # 挥砍剑气跟随刀尖的微光
var swing_light_t := 0.0
var stats := {"hits": 0, "parries": 0, "rolls": 0, "downs": 0, "getups": 0, "contacts": 0, "guards": 0, "breaks": 0, "slips": 0, "counters": 0, "interrupts": 0, "actions": 0, "enemy_actions": 0, "regen": 0, "gusts": 0, "lightning": 0, "cards": 0, "sparks": 0}
var battle_rim_light: OmniLight3D  # 入战侧逆光: 场景侧后方店铺/霓虹方向的真实光源
var rim_light_t := 0.0
var rembrandt_lights: Array = []  # BOSS战伦勃朗光: 主角/BOSS各一盏上半身侧上小聚光(Hao 2026-12-25)
var rembrandt_t := 0.0
# P2-1C 天气与局势牌：晴夜/雨夜，湿滑/视线/失衡敌我同规则
var weather := "rain"          # clear=晴 cloudy=阴 rain=雨 (与昼夜正交, 入战继承世界天气)
var wetness := 1.0             # 地面湿润度(入战继承探索): 干=无积水无湿滑, 雨后未干仍滑
var gust_t := 0.0              # 阵风剩余时间（视线进一步受阻）
var lightning_t := 0.0         # 雷电照亮剩余时间（短暂恢复视线）
var next_gust := 7.0
var next_lightning := 11.0
var puddles: Array = []        # {x,z,r,node,ripple,mat,phase}
var card_root: Control
var card_queue: Array = []
var card_t := 0.0
var card_shown := {}
var weather_btn: Button

# ---- 生死牌局 V1(Hao 2026-12-24 20:25, docs/11) ----
const ACT_META := {
	"quick": {"icon": "剑", "name": "快攻", "col": Color(0.92, 0.22, 0.18)},
	"heavy": {"icon": "粗剑", "name": "重击", "col": Color(0.98, 0.55, 0.14)},
	"defend": {"icon": "盾", "name": "防御", "col": Color(0.25, 0.55, 0.98)},
	"dodge": {"icon": "人形", "name": "闪避", "col": Color(0.20, 0.95, 0.75)},
	# P5-C 特殊牌(各1张混入牌库, 总39张): 夜莺万能/血契诅咒重击/虚影免费闪避
	"wild": {"icon": "夜莺", "name": "夜莺", "col": Color(0.62, 0.30, 0.95)},
	"blood": {"icon": "血契", "name": "血契", "col": Color(0.78, 0.04, 0.10)},
	"void": {"icon": "虚影", "name": "虚影", "col": Color(0.55, 0.58, 0.62)},
}
const SPECIAL_ACTS := ["wild", "blood", "void"]
# P5-C 事件卡: 条件/随机触发, 与环境卡不同轮, 冷却>=3轮, 本轮结算
const EVENT_CARDS := {
	"adrenaline": {"name": "肾上腺素", "desc": "残血者体力+12 本轮伤害+15%"},
	"opening": {"name": "敌人破绽", "desc": "敌体力-10 你首击伤害+20%"},
	"jam": {"name": "武器卡壳", "desc": "磨损过重 首击伤害-15% 敌人趁势进攻"},
	"surge": {"name": "霓虹浪涌", "desc": "本轮多换1张牌 敌体力+8"},
}
var deck: Array = []        # 牌库36张 {act,num}
var discard: Array = []     # 弃牌堆
var hand: Array = []        # 本轮5张手牌
var selected: Array = []    # 已选牌在hand中的下标, 顺序=槽位顺序(<=3)
var swap_used := false      # 每轮免费换牌一次
var swap_armed := false
var swap_marks: Array = []
var round_no := 0
var situation := {}         # 本轮环境卡 {id,name,desc}
var env_ui: Poster          # 环境卡常驻提示(顶部居中)
var info_ui: Poster         # 已废弃不创建(x倍率显示取消 Hao 2026-12-26), 保留字段供测试断言
var swap_btn: Poster
var hand_flash_t := 0.0     # 牌型成立短暂视觉提示
var player_level := 1
var valid_actions := 0  # C1 有效动作: 命中/格挡/闪避/招架均算, 被格挡的攻击也有交锋同样计(审阅确认保持)
var _straight_begun := 0
var _triple_bonus_used := false
var chain_active := false   # 顺子真衔接: 敌人攻击不能插入/不被击退
var hand_flash_name := ""
var flash_rect: ColorRect
var event_card := {}  # P5-C 本轮事件卡 {id,name,desc,side}
var event_ui: Poster
var _last_event_round := -99
var _enemy_broken_pending := false  # 敌上轮破防 -> 本轮破绽事件候选
var _event_first_bonus := 1.0  # 首击倍率(opening1.2/jam0.85), 结算一次清零
var _event_dmg_mult := 1.0  # adrenaline 本轮伤害倍率(受益方)
var _event_side := -1

func setup(m: Node3D) -> void:
	main = m
	rng.seed = 20261224
	_build_fx_pools()
	# 入战侧逆光: 位于参战者侧后方(店铺招牌一侧, z 为建筑侧), 入战渐亮,
	# 轮廓光由此光单面形成(朝光一侧亮/背光一侧不亮), 来源可读非描边
	battle_rim_light = OmniLight3D.new()
	battle_rim_light.position = Vector3(arena_x + 2.6, arena_y + 3.1, -2.4)  # 右上角侧逆光(Hao 22:51)
	battle_rim_light.light_color = Color(1.0, 0.62, 0.34)
	battle_rim_light.light_energy = 0.0
	battle_rim_light.omni_range = 7.0
	battle_rim_light.shadow_enabled = false
	battle_rim_light.layers = 1
	add_child(battle_rim_light)
	# BOSS战人物过暗(3F实测双剪影): 两盏窄角聚光只打上半身, 侧上45度入射
	# 形成伦勃朗三角光斑, 下半身沉回暗部, 不整人提亮不过曝; 非BOSS战恒灭
	for cfg in [[Color(1.0, 0.78, 0.55), 23.0], [Color(0.82, 0.89, 1.0), 29.0]]:
		var sp := SpotLight3D.new()
		sp.light_color = cfg[0]
		sp.light_energy = 0.0
		sp.spot_range = 5.0
		sp.spot_angle = cfg[1]
		sp.spot_attenuation = 1.15
		sp.shadow_enabled = false
		sp.layers = 1
		add_child(sp)
		rembrandt_lights.append(sp)
	# 轻微光渲染: 接触闪光池 + 挥砍微光, 只在交锋瞬间亮, 不常驻不打白光
	for i in 3:
		var fl := OmniLight3D.new()
		fl.light_energy = 0.0
		fl.omni_range = 3.0
		fl.shadow_enabled = false
		fl.layers = 1
		fl.set_meta("life", 0.0)
		fl.set_meta("max", 0.2)
		fl.set_meta("energy", 0.0)
		add_child(fl)
		fx_light_pool.append(fl)
	swing_light = OmniLight3D.new()
	swing_light.light_energy = 0.0
	swing_light.omni_range = 2.4
	swing_light.shadow_enabled = false
	swing_light.layers = 1
	add_child(swing_light)
	_build_puddles()
	_build_ui()
	visible = false

func _build_fx_pools() -> void:
	# 接触光核池: glowdot additive + 高emission, HDR辉光的发光源头(非贴图冒充)
	for i in 6:
		var qm := QuadMesh.new()
		qm.size = Vector2(0.55, 0.55)
		var cm := StandardMaterial3D.new()
		cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cm.albedo_texture = load("res://assets/glowdot.png")
		cm.albedo_color = Color(1.0, 0.72, 0.34, 0.0)
		cm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		cm.no_depth_test = false
		qm.material = cm
		var core := MeshInstance3D.new()
		core.mesh = qm
		core.layers = 1
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		core.visible = false
		core.set_meta("life", 0.0)
		core.set_meta("mat", cm)
		add_child(core)
		spark_core_pool.append(core)
	# 血/火花：小球粒子（只在攻击瞬间）
	for i in 280:  # 大量喷血池
		var sm := SphereMesh.new()
		sm.radius = 0.016
		sm.height = 0.032
		sm.radial_segments = 10
		sm.rings = 6
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.88, 0.10, 0.13)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # 血滴/细雾半透明, 不再实心凝块
		mat.emission_enabled = true
		mat.emission = Color(0.88, 0.10, 0.13)
		mat.emission_energy_multiplier = 0.7
		sm.material = mat
		var b := MeshInstance3D.new()
		b.mesh = sm
		b.layers = 1
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visible = false
		b.set_meta("life", 0.0)
		b.set_meta("vel", Vector3.ZERO)
		b.set_meta("grav", 5.5)
		b.set_meta("drag", 0.0)
		b.set_meta("mat", mat)
		b.set_meta("kind", "spark")
		b.set_meta("maxlife", 1.0)
		b.set_meta("base_alpha", 1.0)
		add_child(b)
		burst_pool.append(b)
	for i in 24:
		var gs := Sprite3D.new()
		gs.pixel_size = 0.024
		gs.shaded = true  # 残影同经场景光照
		gs.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED  # 残影必须半透明, discard会成实心剪影像旧模型
		gs.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		gs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gs.layers = 1
		gs.visible = false
		gs.set_meta("life", 0.0)
		add_child(gs)
		ghost_pool.append(gs)
	# 地面血泊池: 羽化贴图+低粗糙度湿润反光, 命中后渐扩不结块
	for i in 10:
		var pq := MeshInstance3D.new()
		var pm2 := PlaneMesh.new()
		pm2.size = Vector2(1.0, 0.55)
		var pmat := StandardMaterial3D.new()
		pmat.albedo_texture = load("res://assets/blood-pool.png")
		pmat.albedo_color = Color(1, 1, 1, 0.0)
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.roughness = 0.12  # 湿润镜面, 吃场景光反光
		pmat.metallic = 0.05
		pmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pm2.material = pmat
		pq.mesh = pm2
		pq.layers = 1
		pq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pq.visible = false
		pq.set_meta("life", 0.0)
		pq.set_meta("grow", 1.0)
		pq.set_meta("mat", pmat)
		add_child(pq)
		blood_pool_decals.append(pq)

# ---------- 单位 ----------
func _mk_unit(id: int, name: String, side: int, is_player: bool,
		x: float, zoff: float, hp: float, stam: float, _tint: Color) -> Dictionary:
	# 探索同款像素人物：Sprite3D 粗像素帧，shaded 受霓虹侧光，尺度同探索
	var ch := Sprite3D.new()
	ch.pixel_size = 0.024
	ch.shaded = true  # 常驻规矩: shaded+环境光; 挥砍光已降强度封顶防整人纯色
	ch.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	ch.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	ch.layers = 1
	ch.flip_h = side == 1
	ch.modulate = Color(1.42, 1.38, 1.34) if side == 0 else Color(1.50, 1.46, 1.42)  # shaded ambient补偿, 净效果仍偏暗融入环境
	add_child(ch)
	# 侧面轮廓光：左右边缘白色掩模（gen_battle_rim.py 生成），运行时按场景
	# 真实光源方位/颜色/距离染色（见 _rim_sample），光色随场景走非固定白光
	var rims := {}
	for sd in ["l", "r"]:
		var rs := Sprite3D.new()
		rs.pixel_size = 0.024
		rs.shaded = true  # 轮廓层同经场景光照
		rs.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		rs.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		rs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rs.layers = 1
		rs.flip_h = side == 1
		add_child(rs)
		rims[sd] = rs
	# 刀影轨迹带：沿刀尖真实行程的半透明弧带，置于人物身后不盖人物
	var trail := MeshInstance3D.new()
	var tmat := StandardMaterial3D.new()
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.vertex_color_use_as_albedo = true
	tmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD  # 剑气轻微发光, 暗背景上读轨迹
	tmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	trail.material_override = tmat
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.layers = 1
	add_child(trail)
	# 身上血迹: 暗红浸染+流淌细痕贴图, 受击累积显现(不再凝块)
	var stain := Sprite3D.new()
	stain.texture = load("res://assets/blood-splash.png")
	stain.pixel_size = 0.0042
	stain.shaded = true
	stain.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	stain.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	stain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stain.layers = 1
	stain.modulate = Color(1, 1, 1, 0)
	stain.visible = false
	add_child(stain)
	var blob := MeshInstance3D.new()
	var bpm := PlaneMesh.new()
	bpm.size = Vector2(1.05, 0.44)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_texture = load("res://assets/blob.png")
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED  # 同探索blob: 透明层序固定防排序闪烁
	bmat.render_priority = 3  # 光池(1)<接触影(3)<血迹贴花(4)
	bpm.material = bmat
	blob.mesh = bpm
	blob.layers = 1
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(blob)
	# 目标标记：敌人头顶红色向下三角形箭头（无箭杆），慢速跳动（唯一保留的标记，无头顶文字）
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(1.0, 0.16, 0.14)
	mm.emission_enabled = true
	mm.emission = Color(1.0, 0.16, 0.14)
	mm.emission_energy_multiplier = 1.6
	mm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var av := PackedVector3Array([
		# 纯三角形箭头（尖朝下，无箭杆）
		Vector3(-0.11, -0.02, 0), Vector3(0.11, -0.02, 0), Vector3(0.0, -0.17, 0),
	])
	var aarr := []
	aarr.resize(Mesh.ARRAY_MAX)
	aarr[Mesh.ARRAY_VERTEX] = av
	var amesh := ArrayMesh.new()
	amesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, aarr)
	amesh.surface_set_material(0, mm)
	var marker := MeshInstance3D.new()
	marker.mesh = amesh
	marker.layers = 1
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.visible = false
	add_child(marker)
	return {
		"id": id, "name": name, "side": side, "is_player": is_player,
		"x": x, "z": zoff, "home_z": zoff, "facing": 1 if side == 0 else -1,
		"hp": hp, "maxhp": 100.0 if is_player else hp, "stam": stam, "maxstam": stam, "reserve": 0,  # maxstam=体力上限(玩家=探索体力); reserve已废弃恒0
		"weapon": "cheapblade" if side == 0 else "tanto", "prof": 28.0 if is_player else 42.0,
		"weapon_dur": 100.0,  # 武器耐久0-100: 低了攻击阶梯下降, 修理店维修(docs/12)
		"armor_mult": 1.0,  # 防具减伤: 无1.0/防刺夹克0.82/公司防暴甲0.66 (main 按装备档注入)
		"frame_who": "hero" if side == 0 else "enemy",  # btp-<who>-<act>-<i>; BOSS=boss
		"canvas_cx": 80.0, "canvas_cy": 56.0, "ground_px": 104.0, "marker_y": 2.22,
		"inj_leg": 0.0, "inj_arm": 0.0, "variant_i": 0, "anim": "slash",
		"state": "idle", "act": "", "act_t": 0.0, "act_dur": 0.0, "struck": false,
		"target": -1, "queue": [], "ai_t": rng.randf_range(0.1, 0.5),
		"hit_flash": 0.0, "down": false,
		"char": ch, "blob": blob, "marker": marker, "stain": stain, "stain_amt": 0.0,
		"rim_l": rims["l"], "rim_r": rims["r"],
		"rim_col": Color(0.35, 0.45, 0.65), "rim_wl": 0.0, "rim_wr": 0.0,
		"trail": trail, "trail_pts": [], "ghost_t": 0.0,
		"move_tx": x, "move_phase": 0.0,
		"anim_outcome": "miss", "hit_kind": "light", "impact_t": 0.0,
		"dodge_lat": 1.0, "prev_x": x, "prev_z": zoff,
		"defend_start": -9.0, "defend_emerg": false, "dodge_until": -9.0, "immune_until": -9.0,
		"dead": false, "waiting": false, "entering": false, "delay": 0.0, "pending_slip": false,
		"downed_once": false, "last_regen": 0.0,
		"splash_t": 0.0, "stance_t": float(id) * 1.37, "render_dx": 0.0,
		"approach_t": 0.0, "base_dur": 0.0, "strike_at": -1.0,
	}

const ENEMY_PROFILES := {
	"contractguard": ["夜班勤务员", "contractguard", "contractbaton", 72.0, 88.0, 20.0],
	"enemy": ["清道夫", "enemy", "tanto", 130.0, 115.0, 42.0],
	"scavshield": ["公司白甲盾", "scavshield", "shieldbaton", 185.0, 125.0, 44.0],
	"scavpulse": ["公司脉冲手", "scavpulse", "pulsegun", 105.0, 110.0, 46.0],
	"reclaimworker": ["R-09义肢回收员", "reclaimworker", "reclaimarm", 158.0, 118.0, 42.0],
	"scavarc": ["公司电弧枪", "scavarc", "arcspear", 100.0, 125.0, 50.0],
	"boss": ["六臂职员", "boss", "sixblades", 320.0, 145.0, 55.0],
	# 六NPC批次: 巡警只治安/剧情事件, 掠夺者/精英进废楼每日池; 数值借现有档位
	"citypatrol": ["市政巡警", "citypatrol", "contractbaton", 95.0, 100.0, 38.0],
	"ruinraider": ["废楼掠夺者", "ruinraider", "tanto", 115.0, 110.0, 40.0],
	"ruinforeman": ["废楼精英拾荒工头", "ruinforeman", "tanto", 175.0, 125.0, 48.0]}

func start(sc: String, player_hp: float, player_stam: float, w := "rain", boss := false, wet := -1.0, player_maxhp := 100.0, player_prof := 28.0, player_dmg_mult := 1.0, p_level := 1, members: Array = []) -> void:
	if wet >= 0.0:
		wetness = clampf(wet, 0.0, 1.0)
	no_escape = boss
	_load_asset_blade_anchors()
	stop()
	scenario = sc
	active = true
	visible = true
	time = 0.0
	result = ""
	ally_mode = "focus"
	# 错落站位：不同深度带形成层次，间距收拢让摄影机推得近
	# P2-FIX: 入战严格继承探索真实血量/体力, 不强制补到40
	player_level = p_level; valid_actions = 0
	units.append(_mk_unit(0, "Hao", 0, true, -1.85, 0.0, clampf(player_hp, 0.0, player_maxhp),
		clampf(player_stam, 0.0, 125.0), Color(2.70, 2.60, 2.45)))
	if sc == "2v2":
		sc = "1v2"  # 多对多暂停：旧入口自动降为单对多，队友不参战
		scenario = sc
	intro_t = -1.0; intro_cue = 0
	if not members.is_empty():
		# C2固定遭遇: members=敌人ID数组, 1V1/车轮依次上(画外等待)
		for n in members.size():
			var mid := String(members[n])
			if not ENEMY_PROFILES.has(mid):
				push_error("battle_group: 未知敌人ID '%s', 已跳过" % mid)
				continue
			var sp: Array = ENEMY_PROFILES[mid]
			var eu := _mk_unit(1 + n, String(sp[0]), 1, false,
				1.55 if n == 0 else 9.5 + n * 1.5, 0.0,
				float(sp[3]), float(sp[4]), Color(2.58, 2.48, 2.38))
			eu["weapon"] = String(sp[2]); eu["prof"] = float(sp[5])
			eu["armor_key"] = String(ENEMY_ARMOR.get(String(sp[1]), ""))
			eu["frame_who"] = String(sp[1])
			if String(sp[1]) == "boss":
				eu["canvas_cx"] = 96.0; eu["canvas_cy"] = 64.0
				eu["ground_px"] = 118.0; eu["marker_y"] = 2.62
				no_escape = true; intro_t = INTRO_DUR
			units.append(eu)
	match sc if members.is_empty() else "":
		"boss":  # 办公楼BOSS: 常服变身开场->六臂战斗, 不可撤退
			no_escape = true
			var bu := _mk_unit(1, "六臂职员", 1, false, 1.75, 0.0, 320.0, 145.0, Color(2.58, 2.48, 2.38))
			bu["weapon"] = "sixblades"
			bu["armor_key"] = "enemy_boss"
			bu["prof"] = 55.0
			bu["frame_who"] = "boss"
			bu["canvas_cx"] = 96.0
			bu["canvas_cy"] = 64.0
			bu["ground_px"] = 118.0
			bu["marker_y"] = 2.62
			units.append(bu)
			intro_t = INTRO_DUR
		"1v1":
			units.append(_mk_unit(1, "清道夫", 1, false, 1.55, 0.0, 130.0, 115.0, Color(2.58, 2.48, 2.38)))
		"scavshield", "scavpulse", "scavarc", "scav3":
			# 三型单场或车轮战依次(白甲盾->脉冲步枪->电弧长枪)
			var specs := [["公司白甲盾", "scavshield", "shieldbaton", 185.0, 125.0, 44.0, 1.55],
				["公司脉冲手", "scavpulse", "pulsegun", 105.0, 110.0, 46.0, 2.35],
				["公司电弧枪", "scavarc", "arcspear", 100.0, 125.0, 50.0, 1.95]]
			var idxs := [0, 1, 2] if sc == "scav3" else [["scavshield", "scavpulse", "scavarc"].find(sc)]
			for n in idxs.size():
				var sp: Array = specs[idxs[n]]
				var su := _mk_unit(1 + n, String(sp[0]), 1, false,
					float(sp[6]) if n == 0 else 9.5 + n * 1.5, 0.0,
					float(sp[3]), float(sp[4]), Color(2.58, 2.48, 2.38))
				su["weapon"] = String(sp[2]); su["prof"] = float(sp[5])
				su["armor_key"] = String(ENEMY_ARMOR.get(String(sp[1]), ""))
				su["frame_who"] = String(sp[1])
				units.append(su)
		"1v2":  # 车轮战: 画面仅1V1, 后续画外等待, 前敌死亡后下一位进场
			units.append(_mk_unit(1, "清道夫甲", 1, false, 1.55, 0.0, 115.0, 110.0, Color(2.58, 2.48, 2.38)))
			units.append(_mk_unit(2, "清道夫乙", 1, false, 9.5, 0.0, 115.0, 110.0, Color(2.42, 2.36, 2.50)))
		"1v3":
			units.append(_mk_unit(1, "清道夫甲", 1, false, 1.55, 0.0, 110.0, 110.0, Color(2.58, 2.48, 2.38)))
			units.append(_mk_unit(2, "清道夫乙", 1, false, 9.5, 0.0, 110.0, 110.0, Color(2.42, 2.36, 2.50)))
			units.append(_mk_unit(3, "清道夫丙", 1, false, 11.0, 0.0, 110.0, 110.0, Color(2.50, 2.42, 2.30)))
	units[0]["maxhp"] = player_maxhp; units[0]["prof"] = player_prof; units[0]["level_dmg_mult"] = player_dmg_mult
	gauntlet_current = 1
	gauntlet_entering = false
	chain_active = false
	event_card = {}; _last_event_round = -99; _enemy_broken_pending = false
	_event_first_bonus = 1.0; _event_dmg_mult = 1.0; _event_side = -1
	round_no = 0
	battle_log.clear(); log_expanded = false; log_scroll = 0
	_last_blog = ""; _last_blog_t = -9.0
	result_explanation = ""; result_explanation_t = -99.0
	hover_card = -1; help_card = -1
	_new_deck()
	hand.clear(); selected.clear()
	for u in units:
		if u["side"] == 1 and int(u["id"]) != gauntlet_current:
			u["waiting"] = true  # 画外: 不显示/不攻击/不被选/无标记血条
	player_target = _first_enemy()
	_open_window()
	log_line = "生死牌局: 抽5选2-3排入3槽, 体力即攻击力"
	if intro_t >= 0.0:
		window_open = false  # 变身播完才开决策(tick 内推进)
		for u in units:
			u["queue"] = []  # 开场 AI 不预排, 变身期间不交锋
		log_line = "他转过身来——西装下的东西在动"
	stats = {"hits": 0, "parries": 0, "rolls": 0, "downs": 0, "getups": 0, "contacts": 0, "guards": 0, "breaks": 0, "slips": 0, "counters": 0, "interrupts": 0, "actions": 0, "enemy_actions": 0, "regen": 0,
		"gusts": 0, "lightning": 0, "cards": 0, "sparks": 0}
	rim_light_t = 0.0
	hitstop = 0.0
	gust_t = 0.0
	lightning_t = 0.0
	next_gust = rng.randf_range(6.0, 9.0)
	next_lightning = rng.randf_range(9.0, 14.0)
	card_queue.clear()
	card_shown.clear()
	card_t = 0.0
	for pd in puddles:  # 积水跟随竞技场原点(室内隐藏)
		(pd["node"] as MeshInstance3D).position = Vector3(arena_x + float(pd["x"]), arena_y + 0.018, float(pd["z"]))
		pd["base"] = (pd["node"] as MeshInstance3D).position
		(pd["ripple"] as MeshInstance3D).position = (pd["node"] as MeshInstance3D).position + Vector3(0, 0.012, 0)
	set_weather(w, true)
	main._combat_sfx("weapon_handling", -10.0)  # 入战拔刀/握刀
	ui.visible = true
	_refresh_ui()
	_sync_units(0.0)

func stop() -> void:
	for u in units:
		for k in ["char", "blob", "marker", "rim_l", "rim_r", "trail"]:
			(u[k] as Node).queue_free()
	units.clear()
	for f in fx_labels:
		(f["node"] as Node).queue_free()
	fx_labels.clear()
	active = false
	for pd in puddles:
		(pd["node"] as MeshInstance3D).visible = false
		(pd["ripple"] as MeshInstance3D).visible = false
	if card_root:
		card_root.visible = false
	if flash_rect:
		flash_rect.visible = false
	if battle_rim_light:
		battle_rim_light.light_energy = 0.0
	rembrandt_t = 0.0
	for sp in rembrandt_lights:
		(sp as SpotLight3D).light_energy = 0.0
	if ui:
		ui.visible = false
	visible = false


# ---------- P2-1C 天气 / 局势牌 ----------
func weather_name() -> String:
	return "雨" if weather == "rain" else ("阴" if weather == "cloudy" else "晴")

func set_weather(w: String, announce := false, wet := -1.0) -> void:
	weather = w if w in ["clear", "cloudy", "rain"] else "clear"
	if wet >= 0.0:
		wetness = clampf(wet, 0.0, 1.0)
	if weather != "rain":
		gust_t = 0.0
	for pd in puddles:
		# 积水显隐/大小随湿润度: 干路面完全消失, 雨后未干保留缩小
		var node := pd["node"] as MeshInstance3D
		node.visible = active and not arena_indoor and wetness > 0.12
		var sc := 0.55 + 0.45 * wetness
		node.scale = Vector3(sc, 1.0, 0.55 * sc)
		var m := pd["mat"] as StandardMaterial3D
		m.albedo_color.a = (0.55 if weather == "rain" else 0.24) \
			* clampf(wetness * 1.15, 0.0, 1.0)
	if weather_btn:
		weather_btn.title = "天气：" + weather_name()
		weather_btn.queue_redraw()
	if main and "battle_weather" in main:
		main.battle_weather = weather
	if announce and active:
		if weather == "rain":
			show_card("雨天", "雨夜牌局：环境卡可能出现「雨夜」「积水反光」，作用于手牌与体力。", "环境 · 决策提示", Color(0.95, 0.72, 0.12))
		elif weather == "cloudy":
			show_card("阴天", "漫射灰光。环境卡每3轮一张，提前明示一强一弱。", "环境 · 决策提示", Color(0.62, 0.68, 0.78))
		else:
			show_card("晴天", "无雨。环境卡每3轮一张，提前明示一强一弱。", "环境 · 决策提示", Color(0.35, 0.85, 0.72))

func toggle_weather() -> void:
	# 开发验收切换: 晴->阴->雨 循环; 切雨地面迅速湿透, 切晴保留湿润度(雨后未干)
	var nxt := "cloudy" if weather == "clear" else ("rain" if weather == "cloudy" else "clear")
	set_weather(nxt, true, maxf(wetness, 0.92) if nxt == "rain" else -1.0)
	log_line = "天气切换：" + weather_name()
	_refresh_ui()

func _build_puddles() -> void:
	# 固定积水区：站位本身有意義，踩入更滑、濺水；积水上闪避/重攻落空確定滑倒
	var defs := [[-1.15, -0.08, 0.78], [0.85, -0.42, 0.68], [1.95, 0.38, 0.82], [-2.45, 0.28, 0.58]]
	for i in defs.size():
		var d: Array = defs[i]
		var cm := CylinderMesh.new()
		cm.top_radius = float(d[2])
		cm.bottom_radius = float(d[2])
		cm.height = 0.012
		cm.radial_segments = 28
		var mat := StandardMaterial3D.new()
		# 暗蓝水面：平色暗蓝不发光（金属/自发光在暗地面上不是发蓝盘就是全黑）
		mat.albedo_color = Color(0.10, 0.19, 0.28, 0.55)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
		cm.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.position = Vector3(arena_x + float(d[0]), arena_y + 0.018, float(d[1]))
		mi.scale = Vector3(1.0, 1.0, 0.55)
		mi.layers = 1
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		# 微弱小涟漪：细环平贴水面（TorusMesh 默认即 XZ 平面，切勿旋转成竖拱）
		var tm := TorusMesh.new()
		tm.inner_radius = 0.11
		tm.outer_radius = 0.125
		tm.rings = 28
		tm.ring_segments = 6
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.38, 0.55, 0.72, 0.12)
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
		tm.material = rmat
		var rip := MeshInstance3D.new()
		rip.mesh = tm
		rip.position = mi.position + Vector3(0, 0.012, 0)
		rip.scale = Vector3(1.0, 1.0, 0.55)
		rip.layers = 1
		rip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rip.visible = false
		add_child(rip)
		puddles.append({"x": float(d[0]), "z": float(d[1]), "r": float(d[2]),
			"node": mi, "ripple": rip, "mat": mat, "rmat": rmat, "phase": float(i) * 0.37,
			"base": mi.position})

func _in_puddle(u: Dictionary) -> bool:
	if arena_indoor or wetness <= 0.15:
		return false  # 室内无积水; 干路面无积水湿滑
	for pd in puddles:
		if absf(float(u["z"]) - float(pd["z"])) <= 0.52 and absf(float(u["x"]) - float(pd["x"])) <= float(pd["r"]):
			return true
	return false

func move_speed_mult(u: Dictionary) -> float:
	# 湿滑：雨夜整體變慢，积水区再慢一檔；敵我同一函數
	var m := 0.84 if weather == "rain" else 1.0
	if _in_puddle(u):
		m *= lerpf(1.0, 0.78 if weather == "rain" else 0.90,
			clampf(wetness * 1.2, 0.0, 1.0))
	return m

func sight_mult() -> float:
	# 視線：雨幕縮短有效攻擊距離；阵风更差；雷电一瞬照亮恢復
	if lightning_t > 0.0:
		return 1.0
	if weather != "rain":
		return 1.0
	return 0.82 if gust_t > 0.0 else 0.90

func poker_hand(u: Dictionary) -> Dictionary:
	# 扑克牌型(Hao 2026-12-24): 四槽手牌组牌型, 排牌实时显示, 交锋亮牌型。
	# 对子强化该指令/三条大幅/四条爆发/两对均衡/顺子完美节奏; 空槽=留牌。
	var counts := {}
	for q in u["queue"]:
		var a := String(q["act"])
		if a in CARD_ACTS:
			counts[a] = int(counts.get(a, 0)) + 1
	var pairs: Array = []
	var mult := {}
	var name := "散牌"
	var desc := "无牌型加成"
	var cost_mult := 1.0
	var sure_parry := false
	var guard_mult := 1.0
	for a in counts:
		if int(counts[a]) >= 2:
			pairs.append(a)
	if counts.size() == 4:
		name = "顺子 · 完美节奏"; desc = "体力-25% 防御必招架"
		cost_mult = 0.75; sure_parry = true
	elif pairs.size() == 1 and int(counts[pairs[0]]) == 4:
		name = "四条 · 极端爆发"; desc = "%s伤害+120%%" % ACT[pairs[0]]["name"]
		mult[pairs[0]] = 2.20; guard_mult = 0.30
	elif pairs.size() == 1 and int(counts[pairs[0]]) == 3:
		name = "三条"; desc = "%s大幅强化+60%%" % ACT[pairs[0]]["name"]
		mult[pairs[0]] = 1.60; guard_mult = 0.45
	elif pairs.size() == 2:
		name = "两对 · 均衡"; desc = "两组指令各+20%，体力-10%"
		for a in pairs: mult[a] = 1.20
		cost_mult = 0.90; guard_mult = 0.70
	elif pairs.size() == 1:
		name = "对子"; desc = "%s强化+25%%" % ACT[pairs[0]]["name"]
		mult[pairs[0]] = 1.25; guard_mult = 0.62
	return {"name": name, "desc": desc, "mult": mult, "cost_mult": cost_mult,
		"sure_parry": sure_parry, "guard_mult": guard_mult, "counts": counts}


# ---------- 生死牌局 V1: 牌库/手牌/牌型 ----------
func _new_deck() -> void:
	deck.clear(); discard.clear()
	for act in CARD_ACTS:
		for n in range(1, 10):
			deck.append({"act": act, "num": n})
	# P5-C 特殊牌各1: 夜莺(万能 num0)/血契(重击9)/虚影(闪避 num0)
	deck.append({"act": "wild", "num": 0})
	deck.append({"act": "blood", "num": 9})
	deck.append({"act": "void", "num": 0})
	deck.shuffle()  # rng种子固定于setup, 洗牌可复现性由全局rng决定
	# 用战斗rng洗牌保证演示可复现
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = deck[i]; deck[i] = deck[j]; deck[j] = tmp

func _draw_cards(n: int) -> Array:
	var out: Array = []
	for i in n:
		if deck.is_empty():
			deck = discard.duplicate(); discard.clear()
			for k in range(deck.size() - 1, 0, -1):
				var j := rng.randi_range(0, k)
				var tmp = deck[k]; deck[k] = deck[j]; deck[j] = tmp
			log_line = "牌库洗牌——弃牌堆洗回"
		if not deck.is_empty():
			out.append(deck.pop_back())
	return out

func debug_set_hand(cards_spec: Array) -> void:
	# 验收/演示钩子: 直接设定手牌 [[act,num],...], 其余牌回牌库
	hand.clear(); selected.clear(); swap_marks.clear(); swap_armed = false
	for c in cards_spec:
		hand.append({"act": String(c[0]), "num": int(c[1])})
	_refresh_ui()

func selected_cards() -> Array:
	var out: Array = []
	for i in selected:
		if int(i) >= 0 and int(i) < hand.size():
			out.append(hand[int(i)])
	return out

# ---------- V1.1 体力=攻击力 / 环境卡(距离系统已取消) ----------
func atk_mult(u: Dictionary) -> float:
	# 命中瞬间体力百分比即伤害倍率: 100体力=1.00倍, 60=0.60倍(红牛抬上限可超1)
	return clampf(float(u.get("stam", 0.0)) / 100.0, 0.0, 1.25)

func dur_mult(u: Dictionary) -> float:
	# 耐久阶梯衰减(Hao 2026-12-24 22:57): >=50满攻, 越钝越弱, 0不断但大打折
	var d := float(u.get("weapon_dur", 100.0))
	if d >= 50.0: return 1.0
	if d >= 35.0: return 0.88
	if d >= 20.0: return 0.75
	if d > 0.0: return 0.58
	return 0.40

func _wear(u: Dictionary, act: String, factor: float) -> void:
	# 磨损: 命中磨损, 被格挡/招架磨得更狠(factor>1), 格挡方武器也磨;
	# 廉价直刀wear_mult1.6磨得快, 公司制式刃0.55耐磨
	var base = {"quick": 1.2, "heavy": 2.5, "counter": 1.0}.get(act, 1.0)
	var wm := float(WEAPONS[String(u.get("weapon", "katana"))].get("wear_mult", 1.0))
	u["weapon_dur"] = clampf(float(u.get("weapon_dur", 100.0)) - float(base) * wm * factor, 0.0, 100.0)

func _gain_stam(u: Dictionary, amt: float, sync := false) -> float:
	amt *= float(armor_profile(u).get("regen_mult", 1.0))  # P5-1 无甲回气快/防暴甲闷热回气慢
	var pp := pros_profile(u)
	if not pp.is_empty():  # P5-2 义肢回气: 轻量快/力臂慢, 机况差再打折
		amt *= float(pp.get("regen_mult", 1.0)) * float([1.0, 0.95, 0.85, 0.70][pros_cond_tier(u)])
		if sync:  # 招架/闪避回气吃校准
			var cal := float(u.get("pros_cal", 85.0))
			amt *= 1.0 if cal >= 80.0 else (0.85 if cal >= 50.0 else 0.65)
	var cap := float(u.get("maxstam", 100.0))
	var before := float(u["stam"])
	if before < cap:
		u["stam"] = minf(cap, before + amt)
	return float(u["stam"]) - before

func swap_limit() -> int:
	var base := 3 if String(situation.get("id", "")) == "neon" else 2
	if String(event_card.get("id", "")) == "surge": base += 1  # P5-C 霓虹浪涌多换1
	return base

func event_id() -> String:
	return String(event_card.get("id", ""))

func debug_set_event(id: String) -> void:
	# 验收/演示钩子: 直接设定本轮事件卡并结算即时效果
	event_card = {}
	_event_first_bonus = 1.0; _event_dmg_mult = 1.0; _event_side = -1
	if id != "":
		_apply_event(id)
	_refresh_ui()

func _apply_event(id: String) -> void:
	var pl := player(); var foe := unit(gauntlet_current)
	_event_first_bonus = 1.0; _event_dmg_mult = 1.0; _event_side = -1
	match id:
		"adrenaline":
			# 残血一方受益(敌我同规则): 玩家优先判, 否则敌人
			var who: Dictionary = pl
			if float(pl.get("hp", 100.0)) > float(pl.get("maxhp", 100.0)) * 0.35 and not foe.is_empty():
				who = foe
			_event_side = int(who.get("side", 0)); _event_dmg_mult = 1.15
			_gain_stam(who, 12.0)
		"opening":
			_event_side = 0; _event_first_bonus = 1.20
			if not foe.is_empty():
				foe["stam"] = maxf(0.0, float(foe["stam"]) - 10.0)
		"jam":
			_event_side = 0; _event_first_bonus = 0.85
		"surge":
			_event_side = 0
			if not foe.is_empty(): _gain_stam(foe, 8.0)
	event_card = {"id": id, "name": EVENT_CARDS[id]["name"], "desc": EVENT_CARDS[id]["desc"], "side": _event_side}
	_last_event_round = round_no
	show_card("事件卡 · " + String(event_card["name"]), String(event_card["desc"]),
		"事件卡 · 本轮", Color(0.85, 0.25, 0.45), "event-" + id)
	log_line = "事件卡【%s】%s" % [event_card["name"], event_card["desc"]]

func _roll_event() -> void:
	# P5-C 事件卡: 环境卡轮不叠加; 冷却>=3轮; 条件优先, 否则22%随机
	event_card = {}; _event_first_bonus = 1.0; _event_dmg_mult = 1.0; _event_side = -1
	if round_no < 2 or not situation.is_empty():
		_enemy_broken_pending = false
		return
	if round_no - _last_event_round < 3:
		return
	var pl := player(); var foe := unit(gauntlet_current)
	if pl.is_empty():
		return
	if _enemy_broken_pending and not foe.is_empty() and not foe.get("down", false):
		_enemy_broken_pending = false
		_apply_event("opening"); return
	_enemy_broken_pending = false
	var pl_low := float(pl["hp"]) <= float(pl["maxhp"]) * 0.35
	var foe_low := not foe.is_empty() and float(foe["hp"]) <= float(foe["maxhp"]) * 0.35
	if (pl_low or foe_low) and rng.randf() < 0.65:
		_apply_event("adrenaline"); return
	var worn := float(pl.get("weapon_dur", 100.0)) < 35.0 \
		or (pros_profile(pl).size() > 0 and float(pl.get("pros_condition", 100.0)) < 40.0)
	if worn and rng.randf() < 0.45:
		_apply_event("jam"); return
	if rng.randf() < 0.22:
		_apply_event("surge")

func env_id() -> String:
	return String(situation.get("id", ""))

func preview_selection() -> Array:
	# 排牌预估: 每张牌消耗后体力与下一张攻击倍率(攻击按击中回气预估)
	var p := player()
	var out: Array = []
	if p.is_empty():
		return out
	var cards_sel := selected_cards()
	var ht := hand_type(cards_sel)
	var stam := float(p["stam"])
	for i in cards_sel.size():
		var act := card_exec_act(cards_sel[i], cards_sel, i, ht)
		var c := 0.0 if String(cards_sel[i]["act"]) == "void" else act_cost(p, act) * float(ht["cost_mult"])
		if String(cards_sel[i]["act"]) == "wild": c += 2.0
		if int(ht["pair_second"]) == i:
			c *= 0.5
		stam = maxf(0.0, stam - c)
		var mult_at_hit := clampf(stam / 100.0, 0.0, 1.25)
		if act in HIT_REGEN:
			stam = minf(float(p.get("maxstam", 100.0)), stam + float(HIT_REGEN[act]))
		out.append({"act": act, "cost": c, "stam_after": stam,
			"mult_at_hit": mult_at_hit, "next_mult": clampf(stam / 100.0, 0.0, 1.25)})
	return out

func card_exec_act(c: Dictionary, sel: Array, idx: int, ht: Dictionary) -> String:
	# 特殊牌实际执行动作: 血契=重击 虚影=闪避 夜莺=万能替代(无牌型时抄邻牌/防御)
	var a := String(c.get("act", "quick"))
	if a == "blood": return "heavy"
	if a == "void": return "dodge"
	if a != "wild": return a
	var wa := String(ht.get("wild_act", ""))
	if wa != "": return wa
	for j in [idx - 1, idx + 1]:
		if j >= 0 and j < sel.size():
			var na := String(sel[j].get("act", ""))
			if na in CARD_ACTS: return na
			if na == "blood": return "heavy"
			if na == "void": return "dodge"
	return "defend"

func hand_type(cards_sel: Array) -> Dictionary:
	# P5-C 夜莺万能: 枚举替代类别/数字取最高牌型(真实判定, 非文案)
	var wi := -1
	for i in cards_sel.size():
		if String(cards_sel[i].get("act", "")) == "wild": wi = i
	if wi < 0:
		return _hand_type_core(cards_sel)
	var rank := {"triple": 6, "flushstraight": 5, "same": 4, "straight": 3, "ladder": 2, "pair": 1, "none": 0}
	var best := _hand_type_core(cards_sel)
	var best_rank := -1
	for a in CARD_ACTS:
		for n in range(1, 10):
			var trial: Array = cards_sel.duplicate()
			trial[wi] = {"act": a, "num": n}
			var ht := _hand_type_core(trial)
			var r := int(rank.get(String(ht.get("kind", "none")), 0))
			if r > best_rank:
				best_rank = r; best = ht
				best["wild_act"] = a; best["wild_num"] = n
	if best_rank <= 0:
		best["wild_act"] = ""; best["wild_num"] = 0
	else:
		best["desc"] = String(best["desc"]) + " 夜莺代牌伤害-15%耗体+2"
	return best

func _hand_type_core(cards_sel: Array) -> Dictionary:
	# 四牌型不叠加, 优先级 三条>同类>顺子>对子; 按已选真实卡判定
	var res := {"name": "散牌", "desc": "无牌型加成", "mult": {}, "cost_mult": 1.0,
		"sure_parry": false, "guard_mult": 1.0, "dur_mult": 1.0, "pair_second": -1,
		"kind": "none", "same_act": ""}
	if cards_sel.size() < 2:
		return res
	var nums: Array = []
	var acts: Array = []
	for c in cards_sel:
		var ca := String(c["act"])
		if ca == "void":
			res["desc"] = "虚影免费闪避 不组牌型 不回气"
			return res  # 虚影断牌型: 免费的代价
		if ca == "wild":
			return res  # 未替代的夜莺(单张/两张无型)不组型
		var n := int(c["num"])
		var ea := "heavy" if ca == "blood" else ca  # 血契按粗剑9计
		if env_id() == "rain" and ea == "defend":
			n += 2  # 环境卡雨夜: 盾数字+2凑牌型
		nums.append(n); acts.append(ea)
	var num_counts := {}
	for n in nums: num_counts[n] = int(num_counts.get(n, 0)) + 1
	var act_counts := {}
	for a in acts: act_counts[a] = int(act_counts.get(a, 0)) + 1
	# 牌型效果重做(Hao 2026-12-24 21:55 批准, 覆盖旧数值)
	if cards_sel.size() == 3 and num_counts.size() == 1:
		res["name"] = "三条 · 专属强力"
		res["desc"] = "攻击按满体力倍率结算 防御必招架 闪避必反击"
		res["kind"] = "triple"
		res["sure_parry"] = true; res["guard_mult"] = 0.40
		return res
	# P5-C 同类顺(同类+顺子): 优先级 三条>同类顺>同类>顺子>阶梯>对子
	if cards_sel.size() == 3 and act_counts.size() == 1:
		var sf := nums.duplicate(); sf.sort()
		if int(sf[1]) == int(sf[0]) + 1 and int(sf[2]) == int(sf[1]) + 1:
			res["name"] = "同类顺 · %s连环" % ACT_META[acts[0]]["icon"]
			res["desc"] = "真衔接不被插入 消耗-15% 每张伤害递增+15%"
			res["kind"] = "flushstraight"; res["same_act"] = acts[0]
			res["cost_mult"] = 0.85; res["dur_mult"] = 0.90; res["guard_mult"] = 0.42
			return res
	if cards_sel.size() == 3 and act_counts.size() == 1:
		var a0: String = acts[0]
		res["name"] = "同类 · %s连段" % ACT_META[a0]["icon"]
		res["kind"] = "same"; res["same_act"] = a0
		match a0:
			"quick": res["desc"] = "三剑连段: 每剑伤害递增+20%"
			"heavy": res["desc"] = "三张粗剑连段: 每剑破防加深"
			"defend": res["desc"] = "三盾连段: 格挡回体力翻倍"
			"dodge": res["desc"] = "三人形连段: 闪避后自动反击"
		res["guard_mult"] = 0.45
		return res
	if cards_sel.size() == 3:
		var sn := nums.duplicate(); sn.sort()
		if int(sn[1]) == int(sn[0]) + 1 and int(sn[2]) == int(sn[1]) + 1:
			res["name"] = "顺子 · 真衔接"
			res["desc"] = "三动作连贯 敌人不能插入 不被击退 消耗-25%"
			res["kind"] = "straight"
			res["cost_mult"] = 0.75; res["dur_mult"] = 0.85
			return res
	# P5-C 阶梯(等差>=2, 如2-5-8): 首张-10%蓄步, 后两张+10%/+30%; 优先级顺子之下对子之上
	if cards_sel.size() == 3:
		var sl := nums.duplicate(); sl.sort()
		var d1 := int(sl[1]) - int(sl[0]); var d2 := int(sl[2]) - int(sl[1])
		if d1 == d2 and d1 >= 2:
			res["name"] = "阶梯 · 等差"
			res["desc"] = "三张伤害-10%/+10%/+30% 末张最重"
			res["kind"] = "ladder"
			return res
	if env_id() == "neon":
		return res  # 环境卡霓虹闪烁: 对子失效(可多换一张牌)
	for n in num_counts:
		if int(num_counts[n]) >= 2:
			var seen := 0
			for i in nums.size():
				if int(nums[i]) == int(n):
					seen += 1
					if seen == 2: res["pair_second"] = i
			res["name"] = "对子"
			res["kind"] = "pair"
			res["desc"] = "第二张匹配牌消耗-50% 保攻击倍率"
			return res
	return res

func _sel_cost() -> float:
	var p := player()
	var cards_sel := selected_cards()
	var ht := hand_type(cards_sel)
	var total := 0.0
	for i in cards_sel.size():
		var c := 0.0 if String(cards_sel[i]["act"]) == "void" else act_cost(p, card_exec_act(cards_sel[i], cards_sel, i, ht)) * float(ht["cost_mult"])
		if String(cards_sel[i]["act"]) == "wild": c += 2.0
		if int(ht["pair_second"]) == i: c *= 0.5
		total += c
	return total

func toggle_card(i: int) -> void:
	if not window_open or result != "" or i < 0 or i >= hand.size():
		return
	help_card = i
	if swap_armed:
		if i in swap_marks: swap_marks.erase(i)
		elif swap_marks.size() < swap_limit(): swap_marks.append(i)
		else: log_line = "最多换%d张" % swap_limit()
		_refresh_ui(); return
	if i in selected:
		selected.erase(i)
	else:
		if selected.size() >= 3:
			_explain_result("行动槽已满(3)，请点已选牌收回"); _refresh_ui(); return
		selected.append(i)
		# 体力预估(含牌型减免): 超支拒绝
		if _sel_cost() > float(player()["stam"]) + 0.001:
			selected.erase(i)
			_explain_result("体力不足：换低消耗牌或少选牌")
			_refresh_ui(); return
		prep_act = card_exec_act(hand[i], selected_cards(), selected.size() - 1, hand_type(selected_cards())); prep_t = 0.85
		main._combat_sfx("card_contact", -14.0)
	var ht := hand_type(selected_cards())
	if ht["name"] != "散牌":
		hand_flash_name = String(ht["name"]); hand_flash_t = 1.1
	log_line = "已选%d/3 · %s %s" % [selected.size(), ht["name"], ht["desc"]]
	_refresh_ui()

func toggle_swap() -> void:
	if not window_open or result != "":
		return
	if swap_used:
		log_line = "本轮换牌已用过"; _refresh_ui(); return
	if not swap_armed:
		swap_armed = true; swap_marks.clear()
		log_line = "换牌: 点选最多%d张手牌, 再点换牌确认" % swap_limit()
	else:
		swap_armed = false
		main._combat_sfx("card_shuffle", -13.0)
		if swap_marks.is_empty():
			log_line = "未选换牌, 取消"
		else:
			for i in swap_marks:
				discard.append(hand[int(i)])
				hand[int(i)] = _draw_cards(1)[0]
			selected.clear()
			swap_used = true
			log_line = "换牌完成(%d张进弃牌堆)" % swap_marks.size()
			swap_marks.clear()
		main._combat_sfx("weapon_handling", -11.0)
	_refresh_ui()

const ENV_CARDS := {
	"rain": {"name": "雨夜", "desc": "盾牌数字+2更容易凑牌型；人形牌消耗翻倍"},
	"lights": {"name": "灯光熄灭", "desc": "顺子额外回10体力；粗剑牌35%打空"},
	"wound": {"name": "旧伤复发", "desc": "粗剑牌消耗翻倍；盾格挡回气双倍"},
	"imbalance": {"name": "敌人失衡", "desc": "剑击中额外回6体力；敌人首行动延迟0.5秒"},
	"neon": {"name": "霓虹闪烁", "desc": "本轮可换3张牌；对子失效"},
	"puddle": {"name": "积水反光", "desc": "剑/粗剑伤害+25%；盾格挡耗体力翻倍"},
}
func _roll_situation() -> void:
	# 环境卡(V1.1): 每3轮一张, 只作用于抽牌/手牌/牌型/体力, 一强一弱提前明示
	situation = {}
	if round_no % 3 != 0:
		return
	var pool := ["lights", "wound", "imbalance", "neon"]
	if weather == "rain":
		pool.append("rain")
	if wetness > 0.30:
		pool.append("puddle")
	var id: String = pool[rng.randi_range(0, pool.size() - 1)]
	situation = {"id": id, "name": ENV_CARDS[id]["name"], "desc": ENV_CARDS[id]["desc"]}
	show_card("环境卡 · " + String(situation["name"]), String(situation["desc"]),
		"环境卡 · 本轮", Color(0.95, 0.72, 0.12))

func debug_set_env(id: String) -> void:
	# 验收/演示钩子: 直接设定本轮环境卡
	situation = {} if id == "" else {"id": id, "name": ENV_CARDS[id]["name"],
		"desc": ENV_CARDS[id]["desc"]}
	_refresh_ui()

func _is_defending(u: Dictionary) -> bool:
	return u["state"] == "act" and String(u["act"]) == "defend" \
		and time - float(u["defend_start"]) <= float(u["act_dur"]) + 0.08

func _slip(u: Dictionary, why: String) -> bool:
	# 滑倒失衡(确定性条件, 无隐藏平衡条): 湿滑地面闪避落点在积水/
	# 重攻落空且身处积水时直接触发踉跄约0.9秒, 动作表现, 不倒地不起
	if u["down"] or u["state"] in ["guardbreak", "downfall", "getup", "down"]:
		return false
	stats["slips"] += 1
	u["state"] = "guardbreak"
	u["act"] = "break"
	u["act_t"] = 0.0
	u["act_dur"] = 0.9  # 滑倒后剩余槽继续, 不清空
	u["defend_start"] = -9.0
	_spawn_burst_at(Vector3(arena_x + float(u["x"]), arena_y + 0.12, float(u["z"]) + 0.15),
		Color(0.55, 0.68, 0.85), 12, 1.3, Vector3(-float(u["facing"]) * 0.7, 0.8, 0.2))
	main._combat_sfx("cloth", -12.0)
	main._combat_sfx("footstep_wet" if _in_puddle(u) else "footstep_stone", -16.0)
	show_card("湿滑路面", "%s 在积水上滑倒踉跄（%s）。避開积水区再闪避/重攻。" % [u["name"], why],
		"环境 · 交锋", Color(0.95, 0.72, 0.12))
	log_line = "%s 滑倒踉跄！" % u["name"]
	_refresh_ui()
	return true

func show_card(title: String, body: String, tag: String, stripe: Color, card_key := "") -> void:
	card_queue.append({"title": title, "body": body, "tag": tag, "stripe": stripe, "card_key": card_key})
	stats["cards"] = int(stats.get("cards", 0)) + 1

func _tick_weather(delta: float, dt: float) -> void:
	# 积水漣漪：雨滴落点小環平貼水面微弱擴散（半徑≤0.31m），每圈換落点
	for pd in puddles:
		var rip := pd["ripple"] as MeshInstance3D
		rip.visible = active and weather == "rain"
		if rip.visible:
			var cyc := time * 0.55 + float(pd["phase"])
			var ph := fmod(cyc, 1.0)
			var seed := floorf(cyc) * 12.9898 + float(pd["phase"]) * 78.233
			var ox := (fmod(absf(sin(seed)) * 43758.5453, 1.0) - 0.5) * float(pd["r"]) * 0.9
			var oz := (fmod(absf(sin(seed + 4.7)) * 28001.8384, 1.0) - 0.5) * 0.16
			rip.position = (pd["base"] as Vector3) + Vector3(ox, 0.012, oz)
			var sc := 0.55 + ph * 1.9
			rip.scale = Vector3(sc, 1.0, 0.55 * sc)
			(pd["rmat"] as StandardMaterial3D).albedo_color.a = 0.22 * sin(PI * ph)
	if weather == "rain" and result == "" and not window_open:
		next_gust -= dt
		next_lightning -= dt
		if next_gust <= 0.0:
			next_gust = rng.randf_range(8.0, 13.0)
			gust_t = 2.6
			stats["gusts"] = int(stats.get("gusts", 0)) + 1
			show_card("阵风", "雨幕横卷，街灯摇晃。牌局规则不变，看牌型与体力。", "环境 · 交锋", Color(0.72, 0.16, 0.12))
		if next_lightning <= 0.0:
			next_lightning = rng.randf_range(10.0, 16.0)
			lightning_t = 0.9
			stats["lightning"] = int(stats.get("lightning", 0)) + 1
			show_card("雷电照亮", "闪电照亮街道一瞬。牌局规则不变。", "环境 · 交锋", Color(0.92, 0.92, 0.88))
	gust_t = maxf(0.0, gust_t - delta)
	lightning_t = maxf(0.0, lightning_t - delta)
	if flash_rect:
		# 闪电平滑包络: 0.25s渐入+衰减, 峰值0.16, 不再整屏瞬时跳亮=频闪
		var lk := clampf(lightning_t / 0.9, 0.0, 1.0)
		flash_rect.color.a = 0.12 * sin(PI * (1.0 - lk))
		flash_rect.visible = lightning_t > 0.0
	# 局勢牌滑入/停留/滑出（右側，不擋人物；正式海報風歸 P2-1D）
	if card_root:
		if card_t <= 0.0 and not card_queue.is_empty():
			var c: Dictionary = card_queue.pop_front()
			situation_ui.title = String(c["title"])
			situation_ui.phase = String(c["body"])
			situation_ui.sub = String(c["tag"])
			situation_ui.accent = c["stripe"]
			situation_ui.tex = _tex("ui-sil-stance-3")
			situation_ui.card_tex = Poster.card_texture_by_key(String(c.get("card_key", "")))
			situation_ui.queue_redraw()
			card_t = 3.0
		if card_t > 0.0:
			card_t -= delta
			var slide := clampf(minf((3.0 - card_t) * 4.0, card_t * 3.0), 0.0, 1.0)
			card_root.position.x = lerpf(790.0, 566.0, slide)
			card_root.rotation = lerpf(0.06, -0.03, slide)
			card_root.visible = true
		else:
			card_root.visible = false

func _first_enemy() -> int:
	# 车轮战目标永远是当前交战敌人(暂时倒地也不换目标)
	var cur := unit(gauntlet_current)
	if not cur.is_empty() and not cur.get("dead", false):
		return gauntlet_current
	return -1

func _gauntlet_next() -> Dictionary:
	for u in units:
		if u["side"] == 1 and u.get("waiting", false) and not u.get("dead", false):
			return u
	return {}

func _gauntlet_advance() -> bool:
	# 当前敌人真正死亡后: 下一位从街上画外走入; 玩家血量/体力不重置
	var nxt := _gauntlet_next()
	if nxt.is_empty():
		return false
	for u in units:  # 清上一轮未执行指令, 不残留伤害
		u["queue"].clear()
		u["reserve"] = 0
		u["strike_at"] = -1.0
		if u["is_player"]:
			u["struck"] = true
	nxt["waiting"] = false
	nxt["entering"] = true
	nxt["x"] = 7.8  # 街上画外入场点, 走入对峙位
	nxt["z"] = 0.0
	nxt["home_z"] = 0.0
	nxt["facing"] = -1
	nxt["state"] = "idle"
	gauntlet_current = int(nxt["id"])
	gauntlet_entering = true
	player_target = gauntlet_current
	window_open = false
	exec_t = 0.0
	log_line = "%s 从街上进场——" % nxt["name"]
	_refresh_ui()
	return true

func unit(id: int) -> Dictionary:
	for u in units:
		if u["id"] == id:
			return u
	return {}

func player() -> Dictionary:
	return unit(0)

func bounds() -> Dictionary:
	# 参战者包围盒（摄影机推近/拉远依据）：中心/横向跨度/人数
	var lo := 1e9
	var hi := -1e9
	var n := 0
	for u in units:
		if u.get("waiting", false):
			continue  # 画外等待不抢镜头
		if u.get("dead", false) and int(u["id"]) != gauntlet_current:
			continue  # 已换下的尸体不计入(当前倒下未换人时仍计, 防镜头泵动)
		lo = minf(lo, u["x"])
		hi = maxf(hi, u["x"])
		if not u.get("dead", false):
			n += 1
	if n == 0:
		return {"cx": 0.0, "span": 3.0, "n": 0}
	return {"cx": (lo + hi) * 0.5, "span": hi - lo, "n": n}

# ---------- 决策窗口 / 指令 ----------
func _open_window() -> void:
	window_open = true
	exec_t = 0.0
	player_target = _first_enemy()  # 车轮战只锁当前敌人, 暂时倒地不换
	round_no += 1
	# 生死牌局: 每轮抽5张, 换牌重置, 环境卡每3轮一张; 敌人行动隐藏不显示
	hand = _draw_cards(5)
	hover_card = -1; help_card = -1
	selected.clear(); swap_marks.clear(); swap_armed = false; swap_used = false
	player()["queue"] = []
	_roll_situation()
	_roll_event()  # P5-C 事件卡(环境轮不叠加), AI 决策前定, 敌人能应对
	for u in units:
		if not u["is_player"] and not u["down"] and not u.get("waiting", false) \
				and not u.get("entering", false) and int(u["id"]) == gauntlet_current:
			_ai_decide(u)
			u["delay"] = 0.0

func execute_window() -> void:
	if not active or not window_open or result != "":
		return
	window_open = false
	exec_t = 0.0
	var p := player()
	var cards_sel := selected_cards()
	var ht := hand_type(cards_sel)
	p["poker"] = ht
	p["queue"] = []
	_straight_begun = 0; _triple_bonus_used = false
	var triple_last := -1
	for i in cards_sel.size():
		if card_exec_act(cards_sel[i], cards_sel, i, ht) in ["quick", "heavy"]: triple_last = i
	# P5-C 血契未选: 诅咒咬人(体力-3); 选了则自伤换伤害(见队列 self_dmg)
	for i in hand.size():
		if String(hand[i]["act"]) == "blood" and not (i in selected):
			p["stam"] = maxf(0.0, float(p["stam"]) - 3.0)
			log_line = "血契未打出——诅咒咬住体力-3"
	for i in cards_sel.size():
		var cm := float(ht["cost_mult"])
		if int(ht["pair_second"]) == i: cm *= 0.5
		var sp := String(cards_sel[i]["act"])
		var ea := card_exec_act(cards_sel[i], cards_sel, i, ht)
		var dm := 1.0
		if String(ht["kind"]) == "same" and ea == "quick": dm = 1.0 + 0.20 * i  # 同类三剑递增
		elif String(ht["kind"]) == "flushstraight": dm = 1.0 + 0.15 * i  # P5-C 同类顺递增
		elif String(ht["kind"]) == "ladder": dm = [0.90, 1.10, 1.30][i]  # P5-C 阶梯末张最重
		if sp == "blood": dm *= 1.35
		if sp == "wild": dm *= 0.85
		p["queue"].append({"act": ea, "target": player_target,
			"num": int(cards_sel[i]["num"]), "cost_mult": 0.0 if sp == "void" else cm,
			"cost_add": 2.0 if sp == "wild" else 0.0, "special": sp,
			"self_dmg": 4.0 if sp == "blood" else 0.0, "no_regen": sp == "void",
			"dur_mult": float(ht["dur_mult"]), "ht_kind": String(ht["kind"]),
			"ht_seq": i, "pair_second": int(ht["pair_second"]) == i, "triple_last": i == triple_last, "dmg_mult": dm})
	while p["queue"].size() < 3:  # 只选2张/无好牌: 剩余槽基础防御, 不参与牌型, 仍耗体力
		p["queue"].append({"act": "defend", "target": player_target, "basic": true,
			"cost_mult": 1.0, "dur_mult": 1.0, "dmg_mult": 1.0})
	var foe := unit(gauntlet_current)
	if not foe.is_empty() and not foe["down"]:
		_ensure_enemy_attack(foe)
	for c in hand:  # 用过+未选全部进弃牌堆
		discard.append(c)
	hand.clear(); selected.clear(); swap_marks.clear(); swap_armed = false
	for u in units:
		u["reserve"] = 0  # 应急防御已取消(Hao 2026-12-24)
		if int(u["id"]) == gauntlet_current and env_id() == "imbalance":
			u["delay"] = 0.5
	if String(ht["kind"]) in ["straight", "flushstraight"]:
		chain_active = true  # 真衔接: 敌人不能插入/不被击退
	# P5-C 敌人应对新牌型: 看穿连环/阶梯时40%把首张重攻改闪避(基础逻辑, 非全知)
	if String(ht["kind"]) in ["flushstraight", "ladder"] and not foe.is_empty() \
			and not foe["queue"].is_empty() and String(foe["queue"][0]["act"]) == "heavy" \
			and rng.randf() < 0.40:
		foe["queue"][0] = {"act": "dodge", "target": 0}
		log_line = "敌人看穿连段——改换步法"
	if env_id() == "lights" and String(ht["kind"]) in ["straight", "flushstraight"]:
		_gain_stam(p, 10.0)  # 环境卡灯光熄灭: 顺子额外回10体力
	log_line = "交锋! 你【%s】%s" % [ht["name"], ht["desc"]]
	if ht["name"] != "散牌":
		hand_flash_name = String(ht["name"]); hand_flash_t = 1.2
	_refresh_ui()

func slots_used(u: Dictionary) -> int:
	var n := 0
	for q in u["queue"]:
		n += int(ACT[q["act"]].get("slots", 1))
	return n

# P5-1 防具档案: 按来袭招式分档减伤(防刺怕重击/工装怕快攻/防暴笨重), 非单一倍率
const ARMOR_PROFILES := {
	"none": {"quick": 1.0, "heavy": 1.0, "counter": 1.0, "dodge_cost": 0.75, "guard_cost": 1.0, "regen_mult": 1.25},
	"workcoat": {"quick": 0.92, "heavy": 0.75, "counter": 0.92, "dodge_cost": 0.95, "guard_cost": 0.70, "regen_mult": 1.0},
	"stabvest": {"quick": 0.62, "heavy": 1.05, "counter": 0.62, "dodge_cost": 1.0, "guard_cost": 1.0, "regen_mult": 1.0},
	"riotarmor": {"quick": 0.78, "heavy": 0.58, "counter": 0.78, "dodge_cost": 1.45, "guard_cost": 0.85, "regen_mult": 0.80},
	# 敌人甲档(P5-1核查补): 无甲敌人破甲无从生效=假特性, 装甲型敌人给温和减伤档,
	# 成本/回气中性不改敌人行为; 清道夫/掠夺者保持无甲, 早期数值不变
	"enemy_light": {"quick": 0.90, "heavy": 0.95, "counter": 0.90, "dodge_cost": 1.0, "guard_cost": 1.0, "regen_mult": 1.0},
	"enemy_heavy": {"quick": 0.82, "heavy": 0.78, "counter": 0.82, "dodge_cost": 1.0, "guard_cost": 1.0, "regen_mult": 1.0},
	"enemy_boss": {"quick": 0.85, "heavy": 0.82, "counter": 0.85, "dodge_cost": 1.0, "guard_cost": 1.0, "regen_mult": 1.0},
}
const ENEMY_ARMOR := {"contractguard": "enemy_light", "citypatrol": "enemy_light",
	"scavpulse": "enemy_light", "scavarc": "enemy_light", "ruinforeman": "enemy_light",
	"scavshield": "enemy_heavy", "reclaimworker": "enemy_heavy", "boss": "enemy_boss"}
func armor_profile(u: Dictionary) -> Dictionary:
	return ARMOR_PROFILES.get(String(u.get("armor_key", "")), {})
func armor_mult_for(u: Dictionary, act: String, attacker: Dictionary = {}) -> float:
	var prof := armor_profile(u)
	var mult := float(prof.get(act, u.get("armor_mult", 1.0))) if not prof.is_empty() \
		else float(u.get("armor_mult", 1.0))
	if not attacker.is_empty() and String(WEAPONS[String(attacker.get("weapon", "katana"))].get("trait", "")) == "pierce":
		mult = 1.0 - (1.0 - mult) * 0.5  # 制式刃破甲: 只吃一半减伤
	return mult
# P5-2 义肢档案: 左前臂义肢独立状态(机况/校准), 三条互斥改装横向取舍, 无全面最优
# 只有玩家单位带 pros_key; 敌人/肉臂期无此字段走中性, 不改敌人行为
const PROS_PROFILES := {
	"basic": {"act_mult": {}, "cost_acts": {}, "guard_cost": 1.0, "regen_mult": 1.0,
		"parry_bonus": 0.0, "dodge_bonus": 0.0, "wear_mult": 1.0, "cal_mult": 1.0},
	"servo": {"act_mult": {"heavy": 1.18, "quick": 0.92}, "cost_acts": {"dodge": 1.20},
		"guard_cost": 0.65, "regen_mult": 0.90, "parry_bonus": 0.0, "dodge_bonus": 0.0,
		"wear_mult": 1.25, "cal_mult": 1.0},  # 力臂: 重击/格挡强, 笨重回气慢
	"reflex": {"act_mult": {"counter": 1.20, "heavy": 0.90},
		"cost_acts": {"quick": 0.90, "counter": 0.85},
		"guard_cost": 1.15, "regen_mult": 1.0, "parry_bonus": 4.0, "dodge_bonus": 3.0,
		"wear_mult": 1.10, "cal_mult": 1.60},  # 神经反馈: 招架闪避反击强, 校准掉得快
	"light": {"act_mult": {"heavy": 0.82}, "cost_acts": {"quick": 0.92, "dodge": 0.80},
		"guard_cost": 1.25, "regen_mult": 1.15, "parry_bonus": 0.0, "dodge_bonus": 0.0,
		"wear_mult": 0.75, "cal_mult": 0.85},  # 轻量: 灵活回气快, 重击/格挡弱
}
func pros_profile(u: Dictionary) -> Dictionary:
	return PROS_PROFILES.get(String(u.get("pros_key", "")), {})
func pros_cond_tier(u: Dictionary) -> int:
	# 机况阶梯: 0良好>=70 / 1磨损40-69 / 2故障风险15-39 / 3严重<15
	if pros_profile(u).is_empty(): return 0
	var c := float(u.get("pros_condition", 100.0))
	return 0 if c >= 70.0 else (1 if c >= 40.0 else (2 if c >= 15.0 else 3))
func pros_dmg_mult(u: Dictionary, act: String) -> float:
	var prof := pros_profile(u)
	if prof.is_empty(): return 1.0
	var m := float((prof.get("act_mult", {}) as Dictionary).get(act, 1.0))
	m *= float([1.0, 0.96, 0.88, 0.78][pros_cond_tier(u)])  # 机况差真掉伤害, 不锁死
	if act == "counter":  # 校准失准: 反击先迟滞
		var cal := float(u.get("pros_cal", 85.0))
		m *= 1.0 if cal >= 80.0 else (0.92 if cal >= 50.0 else 0.82)
	return m
func pros_cost_mult(u: Dictionary, act: String) -> float:
	var prof := pros_profile(u)
	if prof.is_empty(): return 1.0
	var m := float((prof.get("cost_acts", {}) as Dictionary).get(act, 1.0))
	m *= float([1.0, 1.08, 1.18, 1.30][pros_cond_tier(u)])
	if act in ["quick", "heavy", "counter"] and float(u.get("pros_cal", 85.0)) < 50.0:
		m *= 1.10  # 神经失准: 出手更费体力
	return m
func _wear_pros(u: Dictionary, cond_amt: float, cal_amt := 0.0) -> void:
	var prof := pros_profile(u)
	if prof.is_empty(): return
	u["pros_condition"] = clampf(float(u.get("pros_condition", 100.0))
		- cond_amt * float(prof.get("wear_mult", 1.0)), 0.0, 100.0)
	u["pros_cal"] = clampf(float(u.get("pros_cal", 85.0))
		- cal_amt * float(prof.get("cal_mult", 1.0)), 0.0, 100.0)
func weapon_act_mult(u: Dictionary, act: String) -> float:
	var wpn: Dictionary = WEAPONS[String(u.get("weapon", "katana"))]
	var mult := float((wpn.get("act_mult", {}) as Dictionary).get(act, 1.0))
	if String(wpn.get("trait", "")) == "desperate" and float(u.get("hp", 100.0)) < float(u.get("maxhp", 100.0)) * 0.35:
		mult *= 1.40  # 廉价直刀亡命: 残血拼命
	return mult

func act_cost(u: Dictionary, act: String, _emerg := false) -> float:
	# 消耗剑8/锤18/盾4/人形6; 武器/熟练/伤势修正; 环境卡只动玩家手牌
	var base := float(ACT[act]["cost"])
	var wpn: Dictionary = WEAPONS[String(u.get("weapon", "katana"))]
	var c := base * float(wpn["cost_mult"]) * (1.0 - float(u.get("prof", 0.0)) * 0.0015)
	c *= float((wpn.get("cost_acts", {}) as Dictionary).get(act, 1.0))  # P5-1 分招体力取舍
	c *= pros_cost_mult(u, act)  # P5-2 义肢改装/机况/校准真耗体力
	if act == "dodge":
		c *= float(armor_profile(u).get("dodge_cost", 1.0))  # 无甲灵活/防暴甲笨重
	if act in ["quick", "heavy", "counter"]:
		c *= 1.0 + 0.20 * float(u.get("inj_arm", 0.0))
	if u.get("is_player", false):
		if env_id() == "rain" and act == "dodge":
			c *= 2.0  # 雨夜: 人形消耗翻倍
		if env_id() == "wound" and act == "heavy":
			c *= 2.0  # 旧伤复发: 锤消耗翻倍
	return c

func queue_stam_cost(u: Dictionary) -> float:
	var c := 0.0
	for q in u["queue"]:
		c += act_cost(u, String(q["act"]))
	return c

func _set_result(r: String) -> void:
	# P2-FIX: 胜负/撤退判定后立即停未执行指令与伤害, 只留收尾动画
	if result != "" or r == "":
		return
	result = r
	for u in units:
		u["queue"].clear()
		u["reserve"] = 0
		u["struck"] = true  # 当前动作只播收尾, 不再结算命中
		u["strike_at"] = -1.0
		u["defend_start"] = -9.0
		u["dodge_until"] = -9.0
	log_line = {"win": "胜利——点击任意处离开", "lose": "倒下——点击任意处离开，养好再战",
		"escape": "撤退脱离——点击任意处离开"}[r]
	if r in ["win", "lose"]:
		main._bt_play_sfx("bt_victory" if r == "win" else "bt_defeat", -8.0)
	_refresh_ui()

func dist_to(u: Dictionary, tgt: Dictionary) -> float:
	return absf(float(tgt["x"]) - float(u["x"])) if not tgt.is_empty() else 99.0

func approach_time(u: Dictionary, tgt: Dictionary) -> float:
	# 动画接近: 选攻击自动走近到交锋距离, 接近占用真实时间(纯演出)
	var wpn2: Dictionary = WEAPONS[String(u.get("weapon", "katana"))]
	var engage := ENGAGE_DIST + float(wpn2.get("reach_bonus", 0.0))
	if wpn2.get("ranged", false):
		engage = 5.5  # 远程保持距离射击, 不自动贴身
	var excess := maxf(0.0, dist_to(u, tgt) - engage)
	return minf(0.85, excess / (4.0 * move_speed_mult(u))) if excess > 0.02 else 0.0

func try_escape() -> void:
	# 主动脱离: 结束战斗(非每轮后退); BOSS战无法撤离
	if not active or result != "":
		return
	if no_escape:
		log_line = "无法撤离——这场战斗必须打完"
		_refresh_ui()
		return
	if not window_open:
		log_line = "交锋中无法脱离——等下个决策窗口撤退"
		_refresh_ui()
		return
	main._combat_sfx("cloth", -10.0)
	_set_result("escape")

func queue_player(act: String) -> void:
	# 兼容入口(演示/自测): 选一张对应类别手牌; 手牌无此类别时以演示牌替换
	if not active or result != "" or not window_open:
		return
	for i in hand.size():
		if String(hand[i]["act"]) == act and not (i in selected):
			toggle_card(i); return
	for i in hand.size():
		if not (i in selected):
			hand[i] = {"act": act, "num": 5}
			toggle_card(i); return

func undo_queue() -> void:
	if not window_open or selected.is_empty():
		return
	selected.pop_back()
	main._combat_sfx("card_contact", -15.0)
	log_line = "收回一张牌 · 已选%d/3" % selected.size()
	_refresh_ui()

func _reaction(_u: Dictionary, _act: String) -> void:
	# 应急防御已取消(Hao 2026-12-24): 无弃牌应急/空槽应急, 只选2张空槽基础防御保留
	log_line = "应急防御已取消——靠排牌博弈"
	_refresh_ui()

func cycle_target() -> void:
	# 车轮战画面仅1V1, 无可切换目标
	log_line = "车轮战——目标锁定当前敌人"
	_refresh_ui()

func set_ally_mode(_m: String) -> void:
	# 多对多暂停：队友参战不做，此入口保留兼容旧调用但不生效
	log_line = "多对多暂停——当前只单对单/车轮战"
	_refresh_ui()

func _target_name(id: int) -> String:
	var u := unit(id)
	return u["name"] if not u.is_empty() else "—"

# ---------- AI ----------
func _ai_decide(u: Dictionary) -> void:
	# 敌人四指令决策: 按体力/玩家已排意图选快攻/重攻/防御/闪避/留空槽(只看牌);
	# 体力低留空回体力或防御, 不无脑连重攻; 同受4槽+体力预估约束
	if u["down"] or result != "" or u["side"] == 0 or u.get("waiting", false) \
			or u.get("entering", false) or int(u["id"]) != gauntlet_current:
		return
	var tgt := player()
	if tgt.is_empty() or tgt["down"]:
		return
	u["target"] = tgt["id"]
	var stam := float(u["stam"])
	var dist := dist_to(u, tgt)
	var q: Array = []
	var r := rng.randf()
	# 玩家意图: 决策窗口已排指令可见(重攻前摇长, 防御/闪避应对; 快攻多则防御)
	var p_heavy := false
	var p_quick := 0
	for pq in tgt["queue"]:
		if String(pq["act"]) == "heavy":
			p_heavy = true
		elif String(pq["act"]) == "quick":
			p_quick += 1
	var wpn_ai := String(u.get("weapon", ""))
	# P5-C 事件卡应对: 破绽/肾上腺素(玩家受益)先守, 卡壳趁势压重攻
	if event_id() == "opening" and r < 0.70:
		q = [{"act": "defend", "target": tgt["id"]}, {"act": "quick", "target": tgt["id"]}]
	elif event_id() == "adrenaline" and _event_side == 0 and r < 0.60:
		q = [{"act": "dodge", "target": tgt["id"]}, {"act": "quick", "target": tgt["id"]}]
	elif event_id() == "jam" and stam >= 34.0 and r < 0.65:
		q = [{"act": "heavy", "target": tgt["id"]}, {"act": "quick", "target": tgt["id"]}]
	elif wpn_ai == "reclaimarm" and bool(u.get("after_heavy", false)):
		u["after_heavy"] = false  # R-09重攻后下一决策低耗防御/闪避, 不连重攻
		q = [{"act": "defend" if r < 0.6 else "dodge", "target": tgt["id"]}]
	elif wpn_ai == "contractbaton" and stam < 45.0:
		q = [{"act": "defend", "target": tgt["id"]},
			{"act": "quick", "target": tgt["id"]}] if r < 0.5 else \
			[{"act": "quick", "target": tgt["id"]}]  # 勤务员快攻为主, 低体力防御, 少重攻
	elif wpn_ai == "pulsegun" and r < 0.35:
		q = [{"act": "dodge", "target": tgt["id"]}, {"act": "quick", "target": tgt["id"]}]  # 脉冲手闪避点射(牌面特性)
	elif wpn_ai == "shieldbaton" and r < 0.45:
		q = [{"act": "defend", "target": tgt["id"]}, {"act": "quick", "target": tgt["id"]}]  # 盾墙推进
	elif wpn_ai == "arcspear" and r < 0.40:
		q = [{"act": "quick", "target": tgt["id"]}, {"act": "dodge", "target": tgt["id"]}]  # 电弧突刺后闪避
	elif stam < 30.0:
		# 保体力: 低体力不贪攻, 防御/闪避回气为主, 偶尔一刀试探
		q = [{"act": "defend" if r < 0.55 else "dodge", "target": tgt["id"]}]
		if r > 0.85:
			q.append({"act": "quick", "target": tgt["id"]})
	elif float(tgt["stam"]) < 35.0 and r < 0.75:
		# 趁虚而入: 玩家体力低=攻击力低, 压上重攻+快攻不给回气机会
		q = [{"act": "heavy", "target": tgt["id"]}, {"act": "quick", "target": tgt["id"]}] \
			if stam >= 40.0 else [{"act": "quick", "target": tgt["id"]}, {"act": "quick", "target": tgt["id"]}]
	elif float(tgt["hp"]) < 30.0 and stam >= 34.0 and r < 0.65:
		q = [{"act": "heavy", "target": tgt["id"]}, {"act": "quick", "target": tgt["id"]}]  # 残血收尾
	elif p_heavy and r < 0.75:
		q = [{"act": "dodge", "target": tgt["id"]}, {"act": "quick", "target": tgt["id"]}]
	elif p_quick >= 2 and r < 0.7:
		q = [{"act": "defend", "target": tgt["id"]}, {"act": "quick", "target": tgt["id"]}]
	elif r < 0.42:
		q.append({"act": "quick", "target": tgt["id"]})
		if rng.randf() < 0.55:
			q.append({"act": "quick", "target": tgt["id"]})
	elif r < 0.66 and stam >= 34.0 and not (wetness > 0.55 and _in_puddle(u)):
		q = [{"act": "heavy", "target": tgt["id"]}, {"act": "defend", "target": tgt["id"]}]
	elif r < 0.74:
		q = [{"act": "defend", "target": tgt["id"]}, {"act": "quick", "target": tgt["id"]}]
	elif r < 0.86:
		q = [{"act": "dodge", "target": tgt["id"]}, {"act": "quick", "target": tgt["id"]}]
	else:
		q = [{"act": "quick", "target": tgt["id"]}]  # 留3空槽: 应急/回体力
	var used := 0
	var proj_cost := 0.0
	u["queue"] = []
	for item in q:
		var need := int(ACT[item["act"]].get("slots", 1))
		if used + need > MAX_SLOTS:
			continue
		if proj_cost + act_cost(u, String(item["act"])) > stam + 0.001:
			continue
		used += need
		proj_cost += act_cost(u, String(item["act"]))
		u["queue"].append(item)
	while u["queue"].size() < 3:  # 意图三槽: 不足以基础防御补齐(仍耗体力)
		u["queue"].append({"act": "defend", "target": tgt["id"], "basic": true})
	_ensure_enemy_attack(u)

func _ensure_enemy_attack(u: Dictionary) -> void:
	# Hao 2026-12-24: 玩家不出牌/没体力时敌人也必须行动, 绝不双方静止。
	# 敌人每轮至少一槽真攻击; 体力不足标 desperate, 耗尽剩余体力也要打出来
	# (伤害按体力倍率自然低, 但动作与格挡/招架结算真实发生)。
	if u.get("is_player", false) or u["down"] or u.get("dead", false):
		return
	for q in u["queue"]:
		if String(q["act"]) in ["quick", "heavy", "counter"]:
			return
	var entry := {"act": "quick", "target": 0, "desperate": true}
	if u["queue"].is_empty():
		u["queue"].append(entry)
	else:
		u["queue"][0] = entry

# ---------- 动作执行（共享时间轴） ----------
func _begin_action(u: Dictionary, act: String, target_id: int, emerg := false) -> bool:
	if result != "":
		return false  # 战斗已结束: 不再执行任何指令
	if u.get("waiting", false) or u.get("entering", false) or u.get("dead", false):
		return false  # 车轮战画外/进场中敌人不攻击
	var tgt0 := unit(target_id)
	if not tgt0.is_empty() and (tgt0.get("waiting", false) or tgt0.get("entering", false)):
		return false  # 不能打画外/进场中敌人
	var def: Dictionary = ACT[act]
	var entry: Dictionary = u.get("cur_entry", {})
	var cost := act_cost(u, act, emerg) * float(entry.get("cost_mult", 1.0)) + float(entry.get("cost_add", 0.0))
	if u.get("is_player", false) and bool(entry.get("pair_second", false)) and player_level >= 3:
		cost = maxf(1.0, cost - 1.0)  # Lv3 对子第二张再减1(最低1)
	# P2-FIX 执行前查实际剩余体力: 不足取消该动作并提示(禁止零体力重攻)
	# 保底行动(Hao 2026-12-24): 基础防御与敌人保底攻击体力不足也执行,
	# 耗尽剩余体力为止——玩家0体力不出牌时双方不静止, 格挡结算真实发生。
	# 玩家主动牌仍严格查体力(禁止零体力重斩, P2-FIX不变)。
	if bool(entry.get("basic", false)) or bool(entry.get("desperate", false)):
		cost = minf(cost, float(u["stam"]))
	if float(u["stam"]) < cost:
		u["act"] = ""
		u["act_t"] = 0.0
		log_line = "%s 体力不足，「%s」取消（需%d/剩%d）" % [u["name"],
			def["name"], int(round(cost)), int(u["stam"])]
		_refresh_ui()
		return false
	u["state"] = "act"
	u["act"] = act
	if act == "heavy" and String(u.get("weapon", "")) == "reclaimarm":
		u["after_heavy"] = true
	u["act_t"] = 0.0
	# 武器/熟练度/伤势决定速度: 单手刀更快, 熟练每点-0.1%时长,
	# 臂伤快攻/重攻变慢, 腿伤闪避变慢, 体力<15动作变慢25%
	var wpn: Dictionary = WEAPONS[String(u.get("weapon", "katana"))]
	var dur_mult := float(wpn["dur_mult"]) * (1.0 - float(u.get("prof", 0.0)) * 0.001)
	if act in ["quick", "heavy", "counter"]:
		dur_mult *= 1.0 + 0.25 * float(u.get("inj_arm", 0.0))
	if act == "dodge":
		dur_mult *= 1.0 + 0.35 * float(u.get("inj_leg", 0.0))
	u["base_dur"] = float(def["dur"]) * dur_mult * float(entry.get("dur_mult", 1.0)) * (1.25 if u["stam"] < 15.0 else 1.0)
	if bool(entry.get("basic", false)):
		u["base_dur"] *= 0.70  # 基础防御短收势, 空槽轮次不拖沓
	u["approach_t"] = 0.0
	u["strike_at"] = -1.0
	u["act_dur"] = u["base_dur"]
	u["struck"] = false
	u["anim_outcome"] = "miss"  # 重攻收招分支，strike 时定命中/落空/被招架
	u["hit_kind"] = "light"
	u["target"] = target_id
	u["stam"] = maxf(0.0, u["stam"] - cost)
	if float(entry.get("self_dmg", 0.0)) > 0.0 and u.get("is_player", false):
		u["hp"] = maxf(1.0, float(u["hp"]) - float(entry["self_dmg"]))  # P5-C 血契自伤(不自杀)
		log_line = "血契反噬——自伤%d换重击+35%%" % int(entry["self_dmg"])
	if u.get("is_player", false) and String(entry.get("ht_kind", "")) in ["straight", "flushstraight"] and not bool(entry.get("basic", false)):
		_straight_begun += 1
		if _straight_begun == 3 and player_level >= 5:
			_gain_stam(u, 3.0)  # Lv5 顺子三动作完整执行+3体力
	stats["actions"] = int(stats.get("actions", 0)) + 1
	if not u.get("is_player", false):
		stats["enemy_actions"] = int(stats.get("enemy_actions", 0)) + 1
	log_line = "%s · %s%s" % [u["name"], def["name"],
		"（基础防御）" if bool(entry.get("basic", false)) else ""]
	# 快攻动画变体: 武器变体表轮换(横斩/袈裟/突刺帧), 熟练>=60解锁突刺变体权重
	if act == "quick":
		var variants: Array = wpn["quick_variants"]
		var vi := int(u.get("variant_i", 0)) % variants.size()
		u["anim"] = String(variants[vi])
		u["variant_i"] = int(u.get("variant_i", 0)) + 1
	elif act == "counter":
		u["anim"] = "counter"
	var tgt := unit(target_id)
	if not tgt.is_empty():
		u["facing"] = 1 if tgt["x"] >= u["x"] else -1
	if act in ["quick", "heavy", "counter"] and not tgt.is_empty():
		# 自动走位: 先接近到交锋距离(占时, 走路帧, 纯演出), 再出招
		u["approach_t"] = approach_time(u, tgt)
		u["act_dur"] = float(u["base_dur"]) + float(u["approach_t"])
		u["strike_at"] = float(u["approach_t"]) + float(def["strike"]) * (float(u["base_dur"]) / float(def["dur"]))
	match act:
		"defend":
			u["defend_start"] = time
			u["defend_emerg"] = false  # 应急已取消
		"dodge":
			stats["rolls"] += 1
			u["dodge_regen_done"] = false
			u["dodge_until"] = time + u["act_dur"] * 0.88
			u["dodge_lat"] = 1.0
			# 闪避拉开距离: 腿伤/湿滑距离变短
			var dist := 1.30 * (1.30 if float(entry.get("dmg_mult", 1.0)) > 1.4 else 1.0) * (1.0 - 0.30 * float(u.get("inj_leg", 0.0))) * move_speed_mult(u)
			u["move_tx"] = clampf(u["x"] - u["facing"] * dist, -3.3, 3.3)
			main._combat_sfx("dodge_whoosh", -8.0)
			main._combat_sfx("cloth", -14.0)
			# 蹬地起闪: 脚下雨水/尘土飞溅(湿地水花/干地尘土)
			_spawn_burst_at(Vector3(arena_x + u["x"], arena_y + 0.08, u["z"] + 0.15),
				Color(0.55, 0.66, 0.80) if wetness > 0.3 else Color(0.58, 0.50, 0.40),
				14 if wetness > 0.3 else 10, 1.25,
				Vector3(u["facing"] * 0.9, 0.75, 0.2), "splash")
	u["swing_sfx_done"] = float(u["approach_t"]) <= 0.0
	if act in ["quick", "heavy", "counter"] and float(u["approach_t"]) <= 0.0:
		_swing_sfx(u, act)
	return true

func _swing_sfx(u: Dictionary, act: String) -> void:
	var who := String(u.get("frame_who", ""))
	if who == "contractguard":
		main._combat_sfx("metal_contact", -9.0); main._combat_sfx("cloth", -15.0)
	elif who == "reclaimworker":
		main._combat_sfx("servo_motion", -8.0); main._combat_sfx("physical_impact", -12.0)
	elif who == "scavarc":
		main._combat_sfx("electric_crackle", -9.0)
	elif who == "scavpulse":
		main._combat_sfx("electric_charge_start", -11.0)
	elif act == "heavy":
		main._combat_sfx("blade_heavy", -3.0); main._combat_sfx("heavy_whoosh", -11.0)
	else:
		main._combat_sfx("blade_light", -5.0)

func _contact(u: Dictionary, tgt: Dictionary) -> Vector3:
	# 武器实际接触点：攻方刀尖行程与守方胸口之间，火花/血都从这里出
	# 预对齐接触点: 守方身前刀刃处, 双方同一交锋事件共用此点出火花
	var cx: float = tgt["x"] - u["facing"] * 0.58
	return Vector3(arena_x + cx, arena_y + 1.34, (u["z"] + tgt["z"]) * 0.5 + 0.22)

func _strike(u: Dictionary) -> void:
	if result != "":
		return  # 结束判定后无额外伤害
	var act: String = u["act"]
	var def: Dictionary = ACT[act]
	if u.get("waiting", false) or u.get("entering", false):
		return
	var tgt := unit(u["target"])
	if tgt.is_empty() or tgt["down"] or tgt.get("waiting", false) or tgt.get("entering", false):
		u["anim_outcome"] = "miss"
		return
	var dx: float = tgt["x"] - u["x"]
	var wpn3: Dictionary = WEAPONS[String(u.get("weapon", "katana"))]
	var reach := ((1.42 if u["side"] == 0 else 1.16) + float(def.get("lunge", 0.0)) * 0.55
		+ float(wpn3.get("reach_bonus", 0.0))) * sight_mult()
	if wpn3.get("ranged", false):
		reach = 6.0  # 脉冲点射/蓄力脉冲远程命中
	var in_range := (absf(dx) <= reach and signf(dx) == float(u["facing"])) or absf(dx) < 0.35
	if not in_range:
		u["anim_outcome"] = "miss"  # 落空收招：劈地深蹲拖刀
		if act == "heavy" and wetness > 0.55 and _in_puddle(u):
			u["pending_slip"] = true  # 积水上重攻落空: 收招时滑倒踉跄
		_explain_result("%s 的%s落空：距离或朝向未达命中范围" % [u["name"], def["name"]])
		return
	var cp := _contact(u, tgt)
	if act == "heavy" and u.get("is_player", false) and env_id() == "lights" \
			and rng.randf() < 0.35:
		u["anim_outcome"] = "miss"  # 环境卡灯光熄灭: 锤35%打空(明示概率)
		_explain_result("灯光熄灭：%s 重击触发35%%落空" % u["name"])
		return
	if time <= float(tgt["dodge_until"]):
		# 人形克锤: 完全避开重击; 剑克人形: 快攻追击蹭伤25%真实结算
		if not tgt.get("dodge_regen_done", false):
			tgt["dodge_regen_done"] = true
			if not bool((tgt.get("cur_entry", {}) as Dictionary).get("no_regen", false)):
				_gain_stam(tgt, DODGE_REGEN + float(pros_profile(tgt).get("dodge_bonus", 0.0)), true)  # 闪避回气+6, 神经反馈+3
			_wear_pros(tgt, 0.10, 0.25)
			if tgt.get("is_player", false): valid_actions += 1
		if act == "quick":
			var chip_mult := atk_mult(u)
			if String((u.get("cur_entry", {}) as Dictionary).get("ht_kind", "")) == "triple":
				chip_mult = clampf(float(u.get("maxstam", 100.0)) / 100.0, 0.0, 1.25)
			var chip := float(def["dmg"]) * float(wpn3["dmg_mult"]) * chip_mult \
				* dur_mult(u) * 0.25 * weapon_act_mult(u, act) * pros_dmg_mult(u, act) * armor_mult_for(tgt, act, u)
			tgt["hp"] = maxf(0.0, float(tgt["hp"]) - chip)
			tgt["hit_flash"] = 0.16
			_spawn_burst_at(cp, Color(0.85, 0.08, 0.10), 12, 2.0,
				Vector3(u["facing"] * 1.2, 0.7, 0.3), "blood")  # 蹭伤只小喷血, 无火星
			_wear(u, act, 0.5)
			_gain_stam(u, 3.0)  # 蹭中回气减半
			stats["hits"] += 1
			_explain_result("%s闪避，%s快攻追击蹭伤%d（25%%系数）" % [tgt["name"], u["name"], maxi(1, int(round(chip)))])
			if float(tgt["hp"]) <= 0.0:
				tgt["dead"] = true; tgt["down"] = true
				tgt["state"] = "downfall"; tgt["act"] = ""
				tgt["act_t"] = 0.0; tgt["act_dur"] = 0.85
				tgt["queue"].clear(); stats["downs"] += 1
				_check_end()
		if act != "quick":
			_explain_result("%s处于闪避窗口，%s的%s完全落空" % [tgt["name"], u["name"], def["name"]])
		var thand2: Dictionary = tgt.get("poker", {})
		if tgt.get("is_player", false) and (String(thand2.get("kind", "")) == "triple" \
				or (String(thand2.get("kind", "")) in ["same", "flushstraight"] \
				and String(thand2.get("same_act", "")) == "dodge")):
			tgt["queue"].push_front({"act": "counter", "target": u["id"],
				"ht_kind": "none", "cost_mult": 1.0, "dur_mult": 1.0, "dmg_mult": 1.0})
			_explain_result("%s闪避触发%s牌型：自动反击" % [tgt["name"], thand2.get("name", "")])
		# 刀刃擦身而过: 极短慢镜+刀风线贴身掠过, 惊险感(判定/数值不变)
		hitstop = maxf(hitstop, 0.05)
		_spawn_burst_at(Vector3(arena_x + tgt["x"] + u["facing"] * 0.35,
			arena_y + 1.25, tgt["z"] + 0.18), Color(0.82, 0.90, 1.0), 7, 3.2,
			Vector3(u["facing"], -0.12, 0), "wind")
		main._combat_sfx("dodge_whoosh", -5.0)
		u["anim_outcome"] = "miss"
		if act == "heavy" and wetness > 0.55 and _in_puddle(u):
			u["pending_slip"] = true
		return  # 闪避躲开：刀从身侧过，攻方落空收招
	# 克制环: 盾克剑(挡快攻招架反击), 锤克盾(挡重击破防), 三条防御必招架
	var defending := _is_defending(tgt)
	var precise := false
	if defending:
		var thand: Dictionary = tgt.get("poker", {})
		precise = act == "quick" or act == "counter" \
			or bool(thand.get("sure_parry", false))
	if precise:
		_wear(u, act, 1.6)  # 被招架: 刃口磕碰磨损最狠
		_wear(tgt, "counter", 0.8)
		_gain_stam(tgt, PARRY_REGEN + (4.0 if String(WEAPONS[String(tgt.get("weapon", "katana"))].get("trait", "")) == "parry" else 0.0) + float(pros_profile(tgt).get("parry_bonus", 0.0)), true)  # 太刀/神经反馈招架回气+4
		_wear_pros(tgt, 0.45, 0.35)  # 招架震义肢关节
		stats["parries"] += 1
		stats["contacts"] += 1
		stats["counters"] += 1
		_spawn_burst_at(cp, Color(1.0, 0.55, 0.18), 38, 2.7, Vector3(-u["facing"] * 1.5, 1.7, 0.3))
		_spawn_burst_at(cp, Color(1.0, 0.92, 0.72), 16, 1.3, Vector3(-u["facing"] * 0.5, 1.0, 0.2))
		_flash_light(cp, Color(1.0, 0.62, 0.28), 2.3, 3.6)
		main._combat_sfx("parry", -2.0)
		hitstop = maxf(hitstop, 0.040 if act == "heavy" else 0.030)
		if act == "heavy":
			main.cam_shake = maxf(main.cam_shake, 0.14)
		u["anim_outcome"] = "parried"
		# 攻方失衡硬直后剩余槽继续执行(不清空队列造成双方空转, Hao 2026-12-24)
		if act == "heavy":
			u["state"] = "guardbreak"
			u["act"] = "break"
			u["act_t"] = 0.0
			u["act_dur"] = 1.0
		else:
			_interrupt(u, 0.80, "parried")
		# 守方拨开后自动反击(不占槽, 耗体力4; 体力不足反击伤害减半)
		tgt["act_t"] = float(tgt["act_dur"]) * 0.78  # 招架后反击紧接, 不拖半秒
		tgt["queue"].push_front({"act": "counter", "target": u["id"]})
		_explain_result("%s正在防御，%s：招架%s，无伤并反击" % [tgt["name"], "三条强化" if act == "heavy" else "防御克快攻", u["name"]])
		return
	var wpn: Dictionary = WEAPONS[String(u.get("weapon", "katana"))]
	# 体力=攻击力: 命中瞬间体力%倍率(真实结算, 无距离倍率)
	var eff_mult := atk_mult(u)
	if String((u.get("cur_entry", {}) as Dictionary).get("ht_kind", "")) == "triple":
		eff_mult = clampf(float(u.get("maxstam", 100.0)) / 100.0, 0.0, 1.25)  # 三条满体力倍率
	var dmg := float(def["dmg"]) * float(wpn["dmg_mult"]) * weapon_act_mult(u, act) \
		* pros_dmg_mult(u, act) * eff_mult * dur_mult(u) * armor_mult_for(tgt, act, u)  # P5-1装备/P5-2义肢
	if u.get("is_player", false) and env_id() == "puddle" and act in ["quick", "heavy"]:
		dmg *= 1.25  # 环境卡积水反光: 剑/粗剑伤害+25%
	var uhand: Dictionary = u.get("poker", {})
	dmg *= float((u.get("cur_entry", {}) as Dictionary).get("dmg_mult", 1.0))
	if _event_dmg_mult != 1.0 and int(u.get("side", -1)) == _event_side:
		dmg *= _event_dmg_mult  # P5-C 肾上腺素本轮+15%
	if u.get("is_player", false) and _event_first_bonus != 1.0 and act in ["quick", "heavy", "counter"]:
		dmg *= _event_first_bonus  # P5-C 破绽首击+20%/卡壳首击-15%
		_event_first_bonus = 1.0  # 只结算首击一次
	var _triple_bonus_pending := false
	if u.get("is_player", false):
		dmg *= float(u.get("level_dmg_mult", 1.0))  # C1 等级攻击系数
		var _ce: Dictionary = u.get("cur_entry", {})
		# Lv7 三条末次+5%: 只标记待结算, 真正命中(未被格挡)才消耗(审阅修复)
		_triple_bonus_pending = player_level >= 7 and String(_ce.get("ht_kind", "")) == "triple" and bool(_ce.get("triple_last", false)) and not _triple_bonus_used
	if act == "counter" and float(u["stam"]) < 1.0:
		dmg *= 0.5
	u["anim_outcome"] = "hit"
	if u.get("is_player", false): valid_actions += 1
	var will_break := false
	if defending:
		# 普通格挡: 大幅减伤耗体力; 重攻命中防御者直接破防踉跄(事件触发)
		tgt["impact_t"] = 0.20
		stats["contacts"] += 1
		stats["guards"] += 1
		if tgt.get("is_player", false): valid_actions += 1
		var guard_cost: float = (12.0 if act == "heavy" else 6.0) \
			* float(armor_profile(tgt).get("guard_cost", 1.0)) \
			* float(pros_profile(tgt).get("guard_cost", 1.0)) \
			* float([1.0, 1.05, 1.15, 1.30][pros_cond_tier(tgt)]) \
			* (2.0 if act == "heavy" and String(wpn.get("trait", "")) == "crush" else 1.0) \
			* (1.25 if wetness > 0.55 and _in_puddle(tgt) else 1.0) \
			* (2.0 if tgt.get("is_player", false) and env_id() == "puddle" else 1.0)  # 积水反光: 格挡耗体力翻倍
		tgt["stam"] = maxf(0.0, tgt["stam"] - guard_cost)
		var guard_regen := GUARD_REGEN
		if tgt.get("is_player", false) and env_id() == "wound":
			guard_regen *= 2.0  # 旧伤复发双倍
		var thand3: Dictionary = tgt.get("poker", {})
		if tgt.get("is_player", false) and String(thand3.get("kind", "")) in ["same", "flushstraight"] \
				and String(thand3.get("same_act", "")) == "defend":
			guard_regen *= 2.0  # 同类三盾格挡回气翻倍
		_gain_stam(tgt, guard_regen)
		dmg *= 0.20 if act == "heavy" else 0.15
		var twpn: Dictionary = WEAPONS[String(tgt.get("weapon", "katana"))]
		dmg *= float(twpn.get("guard_mult", 1.0))  # 白甲盾墙格挡减伤最高
		dmg *= float((tgt.get("poker", {}) as Dictionary).get("guard_mult", 1.0))
		will_break = act == "heavy"
		_spawn_burst_at(cp, Color(1.0, 0.78, 0.40), 22, 1.9, Vector3(-u["facing"] * 0.9, 1.0, 0.3))
		_flash_light(cp, Color(1.0, 0.72, 0.40), 1.0, 2.8)
		main._combat_sfx("block", -2.0)
		main._combat_sfx("cloth", -13.0)
		hitstop = maxf(hitstop, 0.025)
	else:
		stats["hits"] += 1
		_spawn_burst_at(cp, Color(0.92, 0.06, 0.10), 78 if act == "heavy" else 36, 3.4 if act == "heavy" else 2.6,
			Vector3(u["facing"] * 1.6, 0.9, 0.4), "blood")
		_spawn_burst_at(cp, Color(0.55, 0.02, 0.05), 30 if act == "heavy" else 14, 1.7,
			Vector3(u["facing"] * 0.7, 0.35, 0.5), "blood")
		_spawn_burst_at(cp, Color(0.45, 0.03, 0.05), 7 if act == "heavy" else 4, 0.9,
			Vector3(u["facing"] * 0.55, 0.25, 0.35), "bloodmist")  # 喷溅细雾
		tgt["stain_amt"] = clampf(float(tgt.get("stain_amt", 0.0)) + (0.42 if act == "heavy" else 0.24), 0.0, 1.0)
		_spawn_blood_pool(Vector3(arena_x + float(tgt["x"]) + float(u["facing"]) * 0.25,
			arena_y + 0.025, float(tgt["z"]) + 0.18), 1.15 if act == "heavy" else 0.7)
		# 砍中肉体只喷血(Hao 2026-12-25): 删旧甲胄橙火星混喷, 只留暗红闪光
		_flash_light(cp, Color(0.85, 0.18, 0.14), 0.7, 2.6)
		if act == "heavy":
			main._combat_sfx("hit_heavy", -2.0)
		elif int(tgt["side"]) == 1:
			main._combat_sfx("hit_armor", -3.0)
			main._combat_sfx("hit_flesh", -7.0)
		else:
			main._combat_sfx("hit_flesh", -3.0)
		hitstop = maxf(hitstop, 0.09 if act == "heavy" else 0.035)
		if act == "heavy":
			main.cam_shake = maxf(main.cam_shake, 0.20)
	_wear(u, act, 1.6 if defending else 1.0)  # 命中磨损; 被格挡磨得更狠
	_wear_pros(u, {"heavy": 0.90, "quick": 0.35, "counter": 0.30}.get(act, 0.2),
		0.30 if act == "counter" else 0.08)  # P5-2 出手震义肢, 反击吃校准
	if defending:
		_wear(tgt, "counter", 0.8)  # 格挡方武器也磨
		_wear_pros(tgt, 0.70 if act == "heavy" else 0.35, 0.15)
	else:
		_wear_pros(tgt, 1.20 if act == "heavy" else 0.55, 0.10)  # 挨打也伤义肢
	if _triple_bonus_pending and not defending:
		dmg *= 1.05
		_triple_bonus_used = true  # 伤害结算后: 命中才消耗, 被格挡保留
	tgt["hp"] -= dmg
	_explain_result("%s对%s造成%d伤害%s（%s）" % [u["name"], tgt["name"],
		maxi(1, int(round(dmg))), "（防御减伤）" if defending else "", def["name"]])
	if not defending and act in HIT_REGEN:
		_gain_stam(u, float(HIT_REGEN[act]))  # 击中回气: 剑+6/锤+10, 打空不回
		if act == "quick" and String(wpn.get("trait", "")) == "pulse":
			_gain_stam(u, 6.0)  # 脉冲牌面特性: 点射命中额外回气
		if act == "quick" and u.get("is_player", false) and env_id() == "imbalance":
			_gain_stam(u, 6.0)  # 环境卡敌人失衡: 剑击中额外回6体力
	tgt["hit_kind"] = "heavy" if act == "heavy" else "light"
	if not defending:
		tgt["hit_flash"] = 0.16  # 格挡接触只火星: 不红闪(旧版格挡也红闪读成喷血)
	if not chain_active:  # 顺子衔接中不被击退
		tgt["x"] = clampf(tgt["x"] + u["facing"] * (0.42 if act == "heavy" else 0.18), -3.4, 3.4)
	if act == "quick" and not defending and String(wpn.get("trait", "")) == "arc" \
			and float(tgt["hp"]) > 0.0 and String(tgt["state"]) == "act":
		_interrupt(tgt, 0.30, "arc")  # 电弧牌面特性: 命中附加麻痹硬直
	if tgt["hp"] <= 0.0:
		tgt["hp"] = 0.0
		tgt["dead"] = true
		tgt["down"] = true
		tgt["state"] = "downfall"
		tgt["act"] = ""
		tgt["act_t"] = 0.0
		tgt["act_dur"] = 0.85
		tgt["queue"].clear()
		stats["downs"] += 1
		hitstop = maxf(hitstop, 0.08)
		log_line = "%s 倒下" % tgt["name"]
		_check_end()
	elif will_break:
		# 破防两段(Hao 2026-12-25): 先播guard格挡接触0.30s, 再break踉跄;
		# 旧版格挡瞬间直跳break受击样, 读成"格挡播受击"
		stats["breaks"] += 1
		if not tgt.get("is_player", false): _enemy_broken_pending = true  # P5-C 下轮破绽事件候选
		tgt["state"] = "clash"
		tgt["act"] = "defend"
		tgt["act_t"] = 0.0
		var break_dur := 1.15
		if String((u.get("cur_entry", {}) as Dictionary).get("ht_kind", "")) in ["same", "flushstraight"]:
			break_dur += 0.40 * float(int((u.get("cur_entry", {}) as Dictionary).get("ht_seq", 0)) + 1)
		tgt["pending_break_dur"] = break_dur  # 同类三锤每锤破防加深; 剩余槽踉跄后继续
		tgt["act_dur"] = 0.30
		tgt["defend_start"] = -9.0
		tgt["immune_until"] = time + break_dur + 0.20
		_clash_attacker_stop(u)
		_spawn_burst_at(cp, Color(1.0, 0.66, 0.26), 30, 2.6, Vector3(u["facing"] * 0.8, 1.5, 0.3))
		_flash_light(cp, Color(1.0, 0.66, 0.30), 1.3, 3.2)
		main._combat_sfx("block", -7.0)  # 接触瞬间只格挡声; 破防声随break帧在tick响
		hitstop = maxf(hitstop, 0.05)
		_explain_result("%s重击克制%s普通防御：减伤后%d，破防" % [u["name"], tgt["name"], maxi(1, int(round(dmg)))])
	elif defending:
		tgt["state"] = "clash"
		tgt["act"] = "defend"
		tgt["act_t"] = 0.0
		tgt["act_dur"] = 0.52
		tgt["defend_start"] = -9.0
		_clash_attacker_stop(u)
		_explain_result("%s防御格挡%s，减伤后受到%d伤害" % [tgt["name"], u["name"], maxi(1, int(round(dmg)))])
	elif act == "heavy" and float(tgt["hp"]) <= float(tgt["maxhp"]) * 0.25 \
			and not tgt.get("downed_once", false):
		# 重伤倒地(事件触发, 每场一次): 重攻把生命打到25%以下暂时倒地起身
		tgt["downed_once"] = true
		tgt["down"] = true
		tgt["state"] = "downfall"
		tgt["act"] = ""
		tgt["act_t"] = 0.0
		tgt["act_dur"] = 0.80
		tgt["queue"].clear()
		tgt["immune_until"] = time + 2.2
		stats["downs"] += 1
		main._combat_sfx("guard_break", -3.0)
		log_line = "%s 重伤倒地" % tgt["name"]
	else:
		# 受击必播hit帧(Hao 2026-12-25格挡受击反了根修): 旧dmg>=8门槛使
		# 低体力轻命中不进hit状态, 停在guard架势读成"受击播格挡"
		var was_windup: bool = tgt["state"] == "act" and String(tgt["act"]) in ["quick", "heavy"] \
			and not tgt.get("struck", false)
		if was_windup:
			stats["interrupts"] += 1  # 当前出招被打断, 剩余槽硬直后继续不空转
			_explain_result("%s命中%d伤害，打断%s未完成的出招" % [u["name"], maxi(1, int(round(dmg))), tgt["name"]])
		_interrupt(tgt, 0.65 if act == "heavy" else (0.45 if act == "counter"
			else (0.35 if dmg >= 4.0 else 0.24)), String(tgt["hit_kind"]))

func _clash_attacker_stop(u: Dictionary) -> void:
	# 攻方在接触点停挥并分离收招; 其他单位不受影响继续各自行动
	u["state"] = "clash"
	u["act_t"] = 0.0
	u["act_dur"] = 0.38
	u["x"] = clampf(u["x"] - u["facing"] * 0.16, -3.4, 3.4)

func _interrupt(u: Dictionary, stun: float, kind := "light") -> void:
	u["hit_kind"] = kind
	if u["down"] or time < float(u["immune_until"]):
		return
	u["immune_until"] = time + stun + 0.55  # 防群殴无限硬直
	u["state"] = "hit"
	u["act"] = ""
	u["act_t"] = 0.0
	u["act_dur"] = stun
	u["defend_start"] = -9.0

func _check_end() -> void:
	# P2-FIX: 暂时倒地(破势, hp>0可起身) != 死亡; 全部敌人失去战斗能力才胜利
	if result != "":
		return
	var foes_able := false
	for u in units:
		if u["side"] == 1 and not u.get("dead", false) and float(u["hp"]) > 0.0:
			foes_able = true
	var p := player()
	var cur := unit(gauntlet_current)
	if not cur.is_empty() and cur.get("dead", false) and result == "" \
			and not (not p.is_empty() and (p.get("dead", false) or float(p["hp"]) <= 0.0)):
		if _gauntlet_advance():
			return  # 下一位进场, 未胜利; 玩家状态跨轮继承
	if not foes_able:
		_set_result("win")
	elif not p.is_empty() and (p.get("dead", false) or float(p["hp"]) <= 0.0):
		_set_result("lose")

func _update_rembrandt(delta: float) -> void:
	# 仅BOSS在场时渐亮; 光位随人物走(交锋位移不脱光), 朝向侧上前方入射
	var boss_u := {}
	var hero_u := {}
	for u in units:
		if String(u.get("frame_who", "")) == "boss" and not u.get("waiting", false):
			boss_u = u
		if int(u.get("side", -1)) == 0:
			hero_u = u
	var want := 1.0 if not boss_u.is_empty() and not hero_u.is_empty() else 0.0
	rembrandt_t = move_toward(rembrandt_t, want, delta / 0.9)
	for i in rembrandt_lights.size():
		var sp := rembrandt_lights[i] as SpotLight3D
		var u: Dictionary = hero_u if i == 0 else boss_u
		if u.is_empty() or rembrandt_t <= 0.001:
			sp.light_energy = 0.0
			continue
		var spr := u["char"] as Sprite3D
		var feet := Vector3(spr.global_position.x, arena_y, spr.global_position.z)
		var facing := float(u.get("facing", 1 if i == 0 else -1))
		var head_y := 1.42 if i == 0 else 1.68  # BOSS更高, 光心对上半身/头部
		sp.global_position = feet + Vector3(facing * 1.25, head_y + 1.15, 1.65)
		sp.look_at(feet + Vector3(0, head_y, 0), Vector3.UP)
		sp.light_energy = (2.35 if i == 0 else 2.75) * rembrandt_t

func tick(delta: float) -> void:
	_chain_check()
	if not active:
		return
	var scale := SLOWMO if window_open else 1.0
	if hitstop > 0.0:
		hitstop -= delta
		scale *= 0.22  # 短暂慢镜(非冻结): 只压见血/接触那一刻, 到时立刻恢复全速
	var dt := delta * scale
	time += dt
	# 入战侧逆光渐亮(约0.8秒), 位置跟随参战者中心偏店铺侧后方
	rim_light_t = minf(1.0, rim_light_t + delta / 0.8)
	if battle_rim_light:
		battle_rim_light.light_energy = 3.0 * rim_light_t * (0.5 if String(situation.get("id", "")) == "lights" else 1.0)
		var bb := bounds()
		# 右上角轮廓光: 光源在参战者右上后方,主角敌人统一右缘单边轮廓;
		# 光色随场景真实光源加权(招牌/店铺色),不打白光不整圈描边
		battle_rim_light.position = Vector3(arena_x + bb["cx"] + 2.6, arena_y + 3.1, -2.4)
		if main and "light_registry" in main:
			var acc := Color(0, 0, 0); var wsum := 0.0
			for l in main.light_registry:
				var li := l as Light3D
				if not li or not li.visible or li.light_energy < 0.05:
					continue
				var d := li.global_position.distance_to(Vector3(arena_x + bb["cx"], arena_y + 1.2, 0))
				if d > 12.0:
					continue
				var lc := li.light_color
				var sat := maxf(lc.r, maxf(lc.g, lc.b)) - minf(lc.r, minf(lc.g, lc.b))
				var w := li.light_energy / (1.0 + d * d * 0.08) * (1.0 + sat * 2.0)
				acc += lc * w; wsum += w
			if wsum > 0.01:
				battle_rim_light.light_color = battle_rim_light.light_color.lerp(acc / wsum, 0.08)
	_update_rembrandt(delta)
	if intro_t >= 0.0 and result == "":
		var ip0 := clampf(1.0 - intro_t / INTRO_DUR, 0.0, 1.0)
		var cue := int(ip0 * 4.0)
		if cue > intro_cue:
			intro_cue = cue
			main._combat_sfx(["servo_motion", "cloth", "metal_contact", "physical_impact"][mini(cue - 1, 3)], -8.0)
		intro_t -= delta
		if intro_t < 0.0:
			_open_window()
			log_line = "决策 · 排牌或直接交锋"
			_refresh_ui()
	elif gauntlet_entering and result == "":
		var cur := unit(gauntlet_current)
		var p0 := player()
		if not cur.is_empty() and not p0.is_empty():
			var want_x := clampf(float(p0["x"]) + ENGAGE_DIST + 0.35, -3.3, 3.3)
			cur["x"] = move_toward(float(cur["x"]), want_x, delta * 2.6)
			cur["facing"] = -1
			if absf(float(cur["x"]) - want_x) < 0.05:
				cur["entering"] = false
				gauntlet_entering = false
				_open_window()  # 到对峙位才开始新一轮决策
				log_line = "决策 · 排牌或直接交锋"
				_refresh_ui()
	elif not window_open and result == "":
		exec_t += delta
		# 动态回合结束(Hao 2026-12-24): 双方队列打完且动作收尾即开新决策,
		# 不再固定3.6秒等空转; 上限防长连段卡死
		var both_done := exec_t >= 1.0
		if both_done:
			for u2 in units:
				if u2.get("waiting", false) or u2.get("dead", false):
					continue
				if not u2["queue"].is_empty() or String(u2["state"]) in ["act", "hit", "clash", "guardbreak", "downfall", "getup"]:
					both_done = false
		if both_done or exec_t >= WINDOW_LEN + 1.2:
			# 回合结束不自动回体力(V1.1): 只靠击中/招架/闪避/格挡回气
			for u in units:
				u["last_regen"] = 0.0
				u["reserve"] = 0
			_open_window()
			log_line = "决策 · 排牌或直接交锋"
			_refresh_ui()
	_tick_weather(delta, dt)
	if intro_t < 0.0:  # 变身开场: 只播序列帧, 单位不行动
		for u in units:
			_tick_unit(u, dt)
	_separation(maxf(dt, delta * 0.6))  # 决策慢动作里也缓慢拉开对峙间距
	_sync_units(delta)
	_tick_fx(dt)  # 特效与世界同流速: 慢镜里血/火花/剑气同步跟随, 不抢跑消失
	# 菜单节奏：决策时滑入，交锋时收起退场；临时防御小钮交锋中保留
	prep_t = maxf(0.0, prep_t - delta)
	hand_flash_t = maxf(0.0, hand_flash_t - delta)
	menu_t = move_toward(menu_t, 1.0 if window_open or result != "" else 0.0, delta * 4.5)
	if menu_root:
		# 决策张扬滑入 / 交锋整菜单退场把屏幕还给动作
		menu_root.position.y = (1.0 - menu_t) * 120.0
		menu_root.visible = menu_t > 0.02
		menu_root.modulate.a = clampf(menu_t * 1.6, 0.0, 1.0)
	# 扇形牌: 逐张错峰弹入 + hover/刚选放大倾斜
	for c in cards:
		var node := c["node"] as Poster
		var stag := clampf(menu_t * 1.5 - float(c["idx"]) * 0.07, 0.0, 1.0)
		var ease := 1.0 - pow(1.0 - stag, 3.0)
		var hot: bool = int(c["idx"]) in selected or int(c["idx"]) in swap_marks
		node.hot = hot
		var bp: Vector2 = c["base_pos"]
		node.position = bp + Vector2(0, (1.0 - ease) * 60.0 - (12.0 if int(c["idx"]) in selected else (6.0 if hot else 0.0)))
		node.rotation = lerpf(0.35, float(c["base_rot"]) * (0.35 if hot else 1.0), ease)
		var sc := lerpf(node.scale.x, 1.07 if hot else 1.0, clampf(delta * 14.0, 0.0, 1.0))
		node.scale = Vector2(sc, sc)
		node.queue_redraw()
	if react_root:
		react_root.visible = false  # 应急防御已取消, 无交锋中按钮
	if int(time * 10.0) != int((time - dt) * 10.0):
		_refresh_ui()

func _chain_check() -> void:
	if not chain_active:
		return
	var p := player()
	if p.is_empty() or (p["queue"].is_empty() and String(p["state"]) != "act"):
		chain_active = false  # 衔接结束

func _tick_unit(u: Dictionary, dt: float) -> void:
	if u.get("waiting", false):
		return  # 画外等待: 不行动/不恢复/不排指令
	# 体力不自动恢复(V1.1)
	u["impact_t"] = maxf(0.0, float(u.get("impact_t", 0.0)) - dt)
	# 步态相位由实际位移驱动（支撑脚贴地）
	var moved := Vector2(u["x"] - float(u["prev_x"]), u["z"] - float(u["prev_z"])).length()
	var phase_before := float(u["move_phase"])
	u["move_phase"] = phase_before + moved / 0.66
	# 脚步着地: 步态相位跨整数触发, 雨夜湿地少量叠加; 永远弱于碰撞
	if int(u["move_phase"]) != int(phase_before) and moved > 0.001 and not u["down"]:
		main._combat_sfx("footstep_stone", -15.0)
		if _in_puddle(u) and rng.randf() < 0.45:
			main._combat_sfx("footstep_wet", -18.0)
	u["prev_x"] = u["x"]
	u["prev_z"] = u["z"]
	if u["state"] in ["clash", "guardbreak"]:
		u["act_t"] += dt
		if u["act_t"] >= u["act_dur"]:
			if u["state"] == "clash" and float(u.get("pending_break_dur", 0.0)) > 0.0:
				u["state"] = "guardbreak"
				u["act"] = "break"
				u["act_t"] = 0.0
				u["act_dur"] = float(u["pending_break_dur"])
				u["pending_break_dur"] = 0.0
				main._combat_sfx("guard_break", -2.0)
			else:
				u["state"] = "idle"
				u["act"] = ""
				u["act_t"] = 0.0
		return
	if u["state"] in ["downfall", "getup"]:
		u["act_t"] += dt
		if u["act_t"] >= u["act_dur"]:
			if u["state"] == "downfall" and not u["dead"]:
				main._combat_sfx("fall", -6.0)  # 触地才响
				u["state"] = "getup"
				u["act_t"] = 0.0
				u["act_dur"] = 0.85
				stats["getups"] += 1
			elif u["state"] == "getup":
				u["state"] = "idle"
				u["down"] = false
				u["act_t"] = 0.0
				if not u["is_player"]:
					_ai_decide(u)
			else:
				u["state"] = "down"
		return
	if u["down"]:
		return
	if u["state"] == "idle":
		if result != "":
			return  # 收尾: 不再排指令/AI/恢复结算
		# 无每秒/回合恢复: 体力只靠击中/招架/闪避/格挡回气(V1.1)
		# 朝目标保持对峙距离（不站桩挨打：空闲也小步调整）
		var tgt := unit(u["target"])
		if not tgt.is_empty() and not tgt["down"]:
			u["facing"] = 1 if tgt["x"] >= u["x"] else -1
		if float(u.get("delay", 0.0)) > 0.0 and not window_open:
			u["delay"] = float(u["delay"]) - dt
			return
		if not u["queue"].is_empty() and not window_open:
			if chain_active and not u["is_player"] \
					and String(u["queue"][0]["act"]) in ["quick", "heavy", "counter"]:
				return  # 顺子真衔接: 敌人攻击不能插入玩家动作之间
			var q: Dictionary = u["queue"].pop_front()
			u["cur_entry"] = q
			_begin_action(u, q["act"], q["target"])
		elif u["queue"].is_empty() and not u["is_player"] and not window_open and not u.get("entering", false):
			pass  # 生死牌局: 敌人行动隐藏, 只执行本轮已排三槽, 执行中不追加
		return
	# act / hit
	u["act_t"] += dt
	var act: String = u["act"]
	if u["state"] == "act":
		var def: Dictionary = ACT[act]
		# 位移：攻击突进 / 移动类走向目标点 / 换带
		if act in ["quick", "heavy", "counter"]:
			var tgt2 := unit(u["target"])
			if not tgt2.is_empty():
				u["facing"] = 1 if tgt2["x"] >= u["x"] else -1
				if float(u["act_t"]) < float(u.get("approach_t", 0.0)):
					# 自动接近段: 走到交锋距离, 占用行动时间(湿滑更慢)
					var want0 := clampf(tgt2["x"] - signf(tgt2["x"] - u["x"]) * ENGAGE_DIST, -3.3, 3.3)
					u["x"] = move_toward(u["x"], want0, dt * 4.0 * move_speed_mult(u))
				else:
					if not u.get("swing_sfx_done", true):
						u["swing_sfx_done"] = true
						_swing_sfx(u, act)
					var stand := 1.18 if u["side"] == 0 else 1.04  # 出招突进才贴近到刀刃及体
					var want := clampf(tgt2["x"] - signf(tgt2["x"] - u["x"]) * stand, -3.3, 3.3)
					var local_t := float(u["act_t"]) - float(u.get("approach_t", 0.0))
					var spd := 3.0 if local_t < float(def["strike"]) * 0.7 else 10.0
					var k := clampf(dt * spd, 0.0, 1.0)
					if absf(want - u["x"]) > 0.02 and signf(want - u["x"]) == float(u["facing"]):
						u["x"] = lerpf(u["x"], want, k)
		elif act == "dodge":
			u["x"] = move_toward(u["x"], u["move_tx"], dt * 3.6 * move_speed_mult(u))
		u["z"] = move_toward(u["z"], float(u.get("home_z", 0.0)), dt * 1.2)
		var strike_at := float(u.get("strike_at", -1.0))
		if strike_at >= 0.0 and not u["struck"] and u["act_t"] >= strike_at:
			u["struck"] = true
			_strike(u)
	if u["state"] == "act" and _in_puddle(u):  # 雨后未干踩水同样溅起
		u["splash_t"] = float(u["splash_t"]) - dt
		if float(u["splash_t"]) <= 0.0:
			u["splash_t"] = 0.22
			_spawn_burst_at(Vector3(arena_x + float(u["x"]), arena_y + 0.08, float(u["z"]) + 0.12),
				Color(0.60, 0.72, 0.88), 4, 0.7, Vector3(0, 0.7, 0.15))
	if u["act_t"] >= u["act_dur"]:
		var finished_act := String(u["act"])
		u["state"] = "idle"
		u["act"] = ""
		u["act_t"] = 0.0
		# 滑倒确定性条件: 积水上闪避落点仍在积水 / 重攻落空(pending_slip)
		if finished_act == "dodge":
			# 落地滑步刹停: 脚跟铲起水花/尘土, 随即回架势(idle guard循环)
			_spawn_burst_at(Vector3(arena_x + u["x"] - u["facing"] * 0.25,
				arena_y + 0.07, u["z"] + 0.15),
				Color(0.58, 0.68, 0.82) if wetness > 0.3 else Color(0.60, 0.52, 0.42),
				12 if wetness > 0.3 else 8, 1.05,
				Vector3(-u["facing"] * 1.1, 0.55, 0.2), "splash")
			main._combat_sfx("footstep_wet" if wetness > 0.3 else "footstep_stone", -17.0)
		if finished_act == "dodge" and wetness > 0.55 and _in_puddle(u):
			_slip(u, "闪避落点在积水")
		elif u.get("pending_slip", false):
			u["pending_slip"] = false
			_slip(u, "重攻落空")

func _separation(dt: float) -> void:
	# 对峙间距固定(纯演出); 出招突进允许贴近到刃及体, 闪避自然拉开
	for i in units.size():
		for j in range(i + 1, units.size()):
			var a: Dictionary = units[i]
			var b: Dictionary = units[j]
			if a["down"] or b["down"] or a.get("waiting", false) or b.get("waiting", false):
				continue
			var attacking := false
			for u in [a, b]:
				if u["state"] == "act" and String(u["act"]) in ["quick", "heavy", "counter"]:
					attacking = true
			var dx: float = b["x"] - a["x"]
			var s := signf(dx) if dx != 0.0 else 1.0
			if attacking:
				if absf(dx) < 1.00:
					var push := (1.00 - absf(dx)) * 0.5 * clampf(dt * 6.0, 0.0, 0.25)
					a["x"] = clampf(a["x"] - s * push, -3.4, 3.4)
					b["x"] = clampf(b["x"] + s * push, -3.4, 3.4)
			elif a["state"] == "clash" or b["state"] == "clash" \
					or a["state"] == "act" or b["state"] == "act":
				pass  # 动作中不拉扯间距(防跳变/滑步), 只对峙期校准间距
			else:
				var want_dx := STAND_SPACING
				var err := want_dx - absf(dx)
				if absf(err) > 0.03:
					var push2 := err * 0.5 * clampf(dt * 3.0, 0.0, 0.20)
					a["x"] = clampf(a["x"] - s * push2, -3.4, 3.4)
					b["x"] = clampf(b["x"] + s * push2, -3.4, 3.4)

# ---------- 渲染同步（探索同款像素人物） ----------
# 老主角/老敌人模型冻结禁用(Hao 2026-12-24定版): 资产已移出工程至
# frozen-old-hero/, 任何路径引用直接报错拦截, 不静默回退老帧。
const FROZEN_OLD_PREFIXES := ["bt-hero-", "bt2-hero-", "bt-enemy-", "bt2-enemy-", "hero2-eye-"]
static func is_frozen_old(n: String) -> bool:
	for pre in FROZEN_OLD_PREFIXES:
		if n.begins_with(pre):
			return true
	# hero-0..7 为旧走路帧(新走路 hero2-*, 生活帧 hero-<动作>-*)
	if n.begins_with("hero-") and n.length() > 5 and n[5].is_valid_int():
		return true
	return false

func _tex(n: String) -> Texture2D:
	if is_frozen_old(n):
		push_error("FROZEN_OLD_MODEL_BLOCKED battle_group _tex: " + n)
		return null
	if not tex_cache.has(n):
		tex_cache[n] = load("res://assets/" + n + ".png")
	return tex_cache[n]

func frame_name(u: Dictionary) -> String:
	# 状态/动作进度 -> btp 帧名（四动作全身关键姿态帧序）
	var who := String(u.get("frame_who", "hero" if int(u["side"]) == 0 else "enemy"))
	if intro_t >= 0.0 and who == "boss":
		var ip := clampf(1.0 - intro_t / INTRO_DUR, 0.0, 1.0)
		return "btp-boss-transform-%d" % clampi(int(ip * 16.0), 0, 15)
	if u.get("dead", false) and (who == "boss" or who.begins_with("scav") or who in ["contractguard", "reclaimworker"]) \
			and String(u["state"]) in ["downfall", "down"]:
		var dp := clampf(float(u["act_t"]) / maxf(float(u["act_dur"]), 0.01), 0.0, 1.0) \
			if String(u["state"]) == "downfall" else 1.0
		return "btp-%s-death-%d" % [who, clampi(int(dp * 4.0), 0, 3)]
	if u.get("entering", false):
		var nwe: int = FRAME_N["walk"]
		var wi := clampi(int(fmod(float(u["move_phase"]), 1.0) * float(nwe)), 0, nwe - 1)
		var nf := _npc6_frame(who, "walk", wi)
		return nf if nf != "" else "btp-%s-walk-%d" % [who, wi]
	var act := "idle"
	var prog := 0.0
	match String(u["state"]):
		"act":
			if float(u.get("approach_t", 0.0)) > 0.0 and float(u["act_t"]) < float(u["approach_t"]):
				act = "walk"; prog = fmod(float(u["move_phase"]), 1.0)
				var nw: int = FRAME_N[act]
				return "btp-%s-%s-%d" % [who, act, clampi(int(prog * float(nw)), 0, nw - 1)]
			prog = clampf((float(u["act_t"]) - float(u.get("approach_t", 0.0))) / maxf(float(u.get("base_dur", u["act_dur"])), 0.01), 0.0, 1.0)
			match String(u["act"]):
				"quick": act = String(u.get("anim", "slash"))  # 变体帧: 横斩/突刺
				"counter": act = "counter"
				"defend": act = "guard"  # 格挡只播guard序列(提刃->沉降); parry帧与guard同源且脉冲parry为瞄准姿, 混播读反(Hao 2026-12-25)
				"dodge": act = "sidestep"
				"heavy":
					# 主干 0..0.62, 之后按命中/落空/被招架分三种收招
					if prog < 0.62:
						act = "heavy"; prog = prog / 0.62 * 0.88
					else:
						act = "heavy" + String(u.get("anim_outcome", "miss"))
						prog = (prog - 0.62) / 0.38
				_: act = "guard"; prog = 0.5
		"clash":
			prog = clampf(float(u["act_t"]) / maxf(float(u["act_dur"]), 0.01), 0.0, 1.0)
			match String(u["act"]):
				"defend": act = "guard"; prog = 0.4 + 0.6 * prog  # 接触帧->下沉->恢复
				"heavy": act = "heavyhit"; prog = prog
				"counter": act = "counter"; prog = 0.45 + 0.55 * prog
				_: act = "slash"; prog = 0.45 + 0.55 * prog  # 停挥分离收招
		"guardbreak":
			act = "break"
			prog = clampf(float(u["act_t"]) / maxf(float(u["act_dur"]), 0.01), 0.0, 1.0)
		"hit":
			act = "hit"
			prog = clampf(float(u["act_t"]) / maxf(float(u["act_dur"]), 0.01), 0.0, 1.0)
		"downfall":
			act = "down"
			prog = clampf(float(u["act_t"]) / maxf(float(u["act_dur"]), 0.01), 0.0, 1.0)
		"getup":
			act = "getup"
			prog = clampf(float(u["act_t"]) / maxf(float(u["act_dur"]), 0.01), 0.0, 1.0)
		"down":
			act = "down"; prog = 1.0
		_:
			# 对峙架势(Hao 2026-12-24 判模型错误根修): 素材包 stance 帧与
			# idle 同图(垂手站立/刀垂身侧), 决策对峙读成日常待机。改用
			# guard 架势帧 1-2-3-2 呼吸循环: 屈膝沉身/太刀上提双手握持
			# 可见, 仍是素材包原帧不改图。idle/stance 帧只留街道站桩。
			var cyc := fmod(float(u["stance_t"]) / 2.6, 1.0)
			var seq := [1, 2, 3, 2]
			var gi: int = seq[clampi(int(cyc * 4.0), 0, 3)]
			if u.get("is_player", false) and window_open and prep_t > 0.0:
				# P2-1D 选牌准备姿态: 决策窗口选攻击/防御牌时同步摆出起手式
				match prep_act:
					"quick": act = "slash"; prog = 0.16
					"heavy": act = "heavy"; prog = 0.14
					"defend": act = "guard"; prog = 0.35
					"dodge": act = "sidestep"; prog = 0.16
			if act == "idle":
				# 朝向修(Hao 2026-12-25): 勤务员/R-09 的 guard1/2 是正面朝镜头
				# 架势, 对峙期读成没面对主角。对峙改用同组侧面帧重心交替:
				# guard-4(key guard3 侧面站位) <-> slash-9(key slash5 侧面回位),
				# 两帧脸/胸/脚尖/武器(义肢)全朝主角一侧; 格挡动作本身仍播
				# guard 序列(正面架势是素材本身, 翻转改不了, 待侧面格挡帧)。
				var nf6 := _npc6_frame(who, "stance", clampi(int(cyc * 12.0), 0, 11))
				if nf6 != "":
					return nf6
				if who in ["contractguard", "reclaimworker"]:
					# V3对峙: guard-3(回位) <-> slash-5(回位) 侧面重心交替
					return "btp-%s-v3-%s" % [who, "guard-3" if cyc < 0.5 else "slash-5"]
				return "btp-%s-guard-%d" % [who, gi]
	var n: int = FRAME_N[act]
	var idx := clampi(int(prog * float(n)), 0, n - 1)
	var nf6b := _npc6_frame(who, act, idx)
	if nf6b != "":
		return nf6b
	if who in V3_SLOTS:
		# 六项动作走V3; heavy三种收招共用V3 heavy基础动作末段(不称专属收招),
		# 现有命中/落空/被招架分支与判定不变
		var v3act := act
		if act == "sidestep":
			v3act = "dodge"
		elif act in ["heavyhit", "heavymiss", "heavyparried"]:
			v3act = "heavy"
			idx = clampi(8 + int(prog * 4.0), 8, 11)
		if v3act in V3_SLOTS[who]:
			var slots: Array = V3_SLOTS[who][v3act]
			return "btp-%s-v3-%s-%d" % [who, v3act, int(slots[clampi(idx, 0, slots.size() - 1)])]
	return "btp-%s-%s-%d" % [who, act, idx]

func _rim_sample(pos: Vector3) -> Array:
	# 按场景真实光源算侧面轮廓光（同探索 _sample_char_light 口径）：
	# 光在左亮左缘、光在右亮右缘，身后光成轮廓最强，颜色按光源色加权
	# （高饱和霓虹权重更高不被暖光洗白），不同场景自动不同光色。
	var col_acc := Color(0, 0, 0)
	var col_l := Color(0, 0, 0)  # 左侧光源颜色(轮廓在左时取此, 不与右侧冷暖平均成粉灰)
	var col_r := Color(0, 0, 0)
	var wsum_l := 0.0
	var wsum_r := 0.0
	var w_l := 0.0
	var w_r := 0.0
	var w_sum := 0.0
	if main and "light_registry" in main:
		for l in main.light_registry:
			var li := l as Light3D
			if not li or not li.visible or not li.is_inside_tree():
				continue
			var lp: Vector3 = li.global_position
			var d := pos.distance_to(lp)
			var rng_m := 8.0
			if li is OmniLight3D:
				rng_m = (li as OmniLight3D).omni_range
			elif li is SpotLight3D:
				rng_m = (li as SpotLight3D).spot_range
			if d > rng_m * 1.6:
				continue
			var att := li.light_energy / (1.0 + pow(d / maxf(rng_m * 0.55, 0.1), 2.0))
			if att < 0.02:
				continue
			var behind := clampf((pos.z - lp.z) / 3.0, -1.0, 1.0)
			var rim_f := 0.30 + 0.70 * maxf(behind, 0.0)
			var side := clampf((lp.x - pos.x) / 2.2, -1.0, 1.0)
			var w := att * rim_f
			w_l += w * pow(maxf(-side, 0.0), 0.7)
			w_r += w * pow(maxf(side, 0.0), 0.7)
			var lc := li.light_color
			var sat := maxf(lc.r, maxf(lc.g, lc.b)) - minf(lc.r, minf(lc.g, lc.b))
			col_acc += lc * w * (1.0 + sat * 2.2)
			w_sum += w * (1.0 + sat * 2.2)
			if side < -0.05:
				col_l += lc * w * (1.0 + sat * 2.2); wsum_l += w * (1.0 + sat * 2.2)
			elif side > 0.05:
				col_r += lc * w * (1.0 + sat * 2.2); wsum_r += w * (1.0 + sat * 2.2)
	# 入战侧逆光同入取样: 它是轮廓的主光源, 位置在侧后方店铺侧
	if battle_rim_light and battle_rim_light.light_energy > 0.01:
		var lp2: Vector3 = battle_rim_light.global_position
		var d2 := pos.distance_to(lp2)
		var att2 := battle_rim_light.light_energy / (1.0 + pow(d2 / 3.8, 2.0))
		var side2 := clampf((lp2.x - pos.x) / 2.2, -1.0, 1.0)
		w_l += att2 * maxf(-side2, 0.0)
		w_r += att2 * maxf(side2, 0.0)
		col_acc += battle_rim_light.light_color * att2 * 2.4
		w_sum += att2 * 2.4
		if side2 < -0.05:
			col_l += battle_rim_light.light_color * att2 * 2.4; wsum_l += att2 * 2.4
		elif side2 > 0.05:
			col_r += battle_rim_light.light_color * att2 * 2.4; wsum_r += att2 * 2.4
	var wl0 := clampf(w_l * 0.42, 0.0, 0.62)
	var wr0 := clampf(w_r * 0.42, 0.0, 0.62)
	var env_col := Color(0.35, 0.45, 0.65)
	if w_sum > 0.001:
		env_col = col_acc / w_sum
	# 轮廓色只取朝光侧光源(同探索), 不与另一侧冷暖平均成粉灰
	var col := env_col
	if wl0 >= wr0 and wsum_l > 0.001:
		col = col_l / wsum_l
	elif wr0 > wl0 and wsum_r > 0.001:
		col = col_r / wsum_r
	if w_sum > 0.001:
		# 推饱和：多盏光混合易洗成白，轮廓光要读得出场景光色（暖/青/粉）
		var mx := maxf(col.r, maxf(col.g, col.b))
		var mn := minf(col.r, minf(col.g, col.b))
		var mid := (mx + mn) * 0.5
		col = Color(clampf(mid + (col.r - mid) * 1.9, 0.0, 1.2),
			clampf(mid + (col.g - mid) * 1.9, 0.0, 1.2),
			clampf(mid + (col.b - mid) * 1.9, 0.0, 1.2))
		# 单面轮廓光: 只亮朝向环境光源的一侧边缘, 另一侧完全不亮(非整圈描边)
	var wl := clampf(w_l * 0.42, 0.0, 0.62)
	var wr := clampf(w_r * 0.42, 0.0, 0.62)
	# 战斗统一右上角轮廓光(Hao 22:51): 只亮右缘,左缘不亮(非整圈描边);
	# 保底强度保证主角敌人都有右轮廓,颜色仍取场景光源色
	wl = 0.0
	if battle_rim_light and battle_rim_light.light_energy > 0.01:
		wr = clampf(maxf(wr, 0.55 * rim_light_t), 0.0, 0.80)
	return [col, wl, wr, clampf(w_sum * 0.30, 0.0, 1.0), env_col]  # +环境权重/环境色


func _pixel_blade_sample(u: Dictionary, width: float, life: float) -> Array:
	# 人物帧大包刀影定位: 逐帧人工标记刀根/刀尖, 无标记的收招帧停加新轨迹点
	_load_asset_blade_anchors()
	var mark: Dictionary = asset_blade_anchors.get(frame_name(u), {})
	if mark.is_empty():
		return []
	var ch := u["char"] as Sprite3D
	var sz := ch.pixel_size  # 0.024 m/px, 画布160x112原点(80,56)
	var facing := -1.0 if ch.flip_h else 1.0
	var tip_px: Array = mark["tip_px"]
	var base_px: Array = mark["base_px"]
	var ccx := float(u.get("canvas_cx", 80.0))
	var ccy := float(u.get("canvas_cy", 56.0))
	var tip := ch.position + Vector3((float(tip_px[0]) - ccx) * sz * facing,
		(ccy - float(tip_px[1])) * sz, -0.04)
	var base := ch.position + Vector3((float(base_px[0]) - ccx) * sz * facing,
		(ccy - float(base_px[1])) * sz, -0.04)
	return [tip, base, width, life]

func _blade_tip(u: Dictionary) -> Array:
	# 刀影只在原攻击时间窗内按逐帧锚点采样(宽度/寿命沿用旧口径),
	# 不改任何判定/伤害/时间; 无锚点帧不补假轨迹
	if u["state"] != "act" or not fx_enabled:
		return []
	var act: String = u["act"]
	if act not in ["quick", "heavy", "counter"]:
		return []
	if act == "quick":
		act = String(u.get("anim", "slash"))  # 变体: 横斩/突刺
	var prog := clampf((float(u["act_t"]) - float(u.get("approach_t", 0.0))) / maxf(float(u.get("base_dur", u["act_dur"])), 0.01), 0.0, 1.0)
	match act:
		"slash", "counter":
			if prog < 0.30 or prog > 0.90:  # 跟随收招余势, 慢镜后不脱刀
				return []
			return _pixel_blade_sample(u, 0.15, 0.24)
		"heavy":
			if prog < 0.38 or prog > 0.92:  # 重斩剑气跟随到收招
				return []
			return _pixel_blade_sample(u, 0.30, 0.44)
		"thrust":
			if prog < 0.35 or prog > 0.80:
				return []
			return _pixel_blade_sample(u, 0.06, 0.24)
	return []

func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	# Catmull-Rom 样条: 剑气带过采样点时曲率连续, 不再折线台阶
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((p1 * 2.0) + (p2 - p0) * t
		+ (p0 * 2.0 - p1 * 5.0 + p2 * 4.0 - p3) * t2
		+ (p3 - p0 + (p1 - p2) * 3.0) * t3)

func _update_trail(u: Dictionary, delta: float) -> void:
	var pts: Array = u["trail_pts"]
	var bt := _blade_tip(u)
	if not bt.is_empty():
		# 亚像素采样(不再量化到0.024网格成台阶); 快挥时在上一点与新刀尖间
		# 按距离补插中间点, 轨迹不断裂不跳格
		var tip: Vector3 = bt[0]
		var base: Vector3 = bt[1]
		if not pts.is_empty():
			var last: Array = pts[pts.size() - 1]
			var gap: float = (last[0] as Vector3).distance_to(tip)
			var sub := clampi(int(gap / 0.045), 0, 6)
			for k in range(1, sub + 1):
				var f := float(k) / float(sub + 1)
				pts.append([(last[0] as Vector3).lerp(tip, f),
					(last[1] as Vector3).lerp(base, f), 0.0, bt[2], bt[3]])
		pts.append([tip, base, 0.0, bt[2], bt[3]])
		if pts.size() > 72:
			pts = pts.slice(pts.size() - 72)
			u["trail_pts"] = pts
		# 挥砍微光跟随刀尖: 剑气轻微照亮人物侧面与湿地面, 非白光常驻
		if swing_light:
			var accent0 := Color(0.45, 0.82, 0.95) if int(u["side"]) == 0 else Color(1.0, 0.58, 0.32)
			swing_light.position = tip + Vector3(0, 0, 0.35)
			swing_light.light_color = (u["rim_col"] as Color).lerp(accent0, 0.55)
			swing_light.light_energy = 0.85 if u["act"] == "heavy" else 0.5
			swing_light_t = 0.10
	# 慢镜瞬间剑气近乎停住随刀, 恢复全速后正常衰减(不提前消失)
	var age_dt := delta * (0.22 if hitstop > 0.0 else (SLOWMO if window_open else 1.0))  # 与世界同流速
	for i in range(pts.size() - 1, -1, -1):
		pts[i][2] = float(pts[i][2]) + age_dt
		if float(pts[i][2]) > float(pts[i][4]):
			pts.remove_at(i)
	var mi := u["trail"] as MeshInstance3D
	if pts.size() < 2 or not fx_enabled:
		mi.mesh = null
		return
	# 剑气三层: 外晕(宽淡) + 主轨迹带 + 刃口亮芯, 沿刀刃真实行程,
	# 颜色=场景轮廓光色混武器色(主角青/清道夫暖橙), 置人物身后不盖人物,
	# 加色混合轻微发光但不做魔法大光圈。样条细分后曲率/透明度都连续渐变。
	var accent := Color(0.45, 0.82, 0.95) if int(u["side"]) == 0 else Color(1.0, 0.58, 0.32)
	var col: Color = (u["rim_col"] as Color).lerp(accent, 0.55)
	col = Color(col.r * 1.35, col.g * 1.35, col.b * 1.35)  # 加色混合下提亮但不糊成白扇面
	var core := col.lerp(Color(1.0, 1.0, 1.0), 0.55)
	# 先把采样点样条细分成平滑脊线: [tip, base, alpha, width]
	var spine: Array = []
	var n := pts.size()
	for i in n - 1:
		var p0: Array = pts[maxi(i - 1, 0)]
		var p1: Array = pts[i]
		var p2: Array = pts[i + 1]
		var p3: Array = pts[mini(i + 2, n - 1)]
		var steps := 3
		for k in steps:
			var f := float(k) / float(steps)
			var tip_s := _catmull(p0[0], p1[0], p2[0], p3[0], f)
			var base_s := _catmull(p0[1], p1[1], p2[1], p3[1], f)
			# 钳回本段包围盒附近: 样条只平滑不甩出尖角白片
			tip_s.x = clampf(tip_s.x, minf((p1[0] as Vector3).x, (p2[0] as Vector3).x) - 0.04, maxf((p1[0] as Vector3).x, (p2[0] as Vector3).x) + 0.04)
			tip_s.y = clampf(tip_s.y, minf((p1[0] as Vector3).y, (p2[0] as Vector3).y) - 0.04, maxf((p1[0] as Vector3).y, (p2[0] as Vector3).y) + 0.04)
			base_s.x = clampf(base_s.x, minf((p1[1] as Vector3).x, (p2[1] as Vector3).x) - 0.04, maxf((p1[1] as Vector3).x, (p2[1] as Vector3).x) + 0.04)
			base_s.y = clampf(base_s.y, minf((p1[1] as Vector3).y, (p2[1] as Vector3).y) - 0.04, maxf((p1[1] as Vector3).y, (p2[1] as Vector3).y) + 0.04)
			var age := lerpf(float(p1[2]) / float(p1[4]), float(p2[2]) / float(p2[4]), f)
			var fade := 1.0 - clampf(age, 0.0, 1.0)
			var alpha := 0.62 * fade * fade * (3.0 - 2.0 * fade)  # smoothstep衰减无硬边
			spine.append([tip_s, base_s, alpha, lerpf(float(p1[3]), float(p2[3]), f)])
	var lastp: Array = pts[n - 1]
	var lfade := 1.0 - clampf(float(lastp[2]) / float(lastp[4]), 0.0, 1.0)
	spine.append([lastp[0], lastp[1], 0.62 * lfade * lfade * (3.0 - 2.0 * lfade), float(lastp[3])])
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for i in spine.size() - 1:
		var a: Array = spine[i]
		var b: Array = spine[i + 1]
		for layer in [[0.05, 2.2, col, 0.16], [0.18, 1.0, col, 0.52], [0.78, 0.6, core, 0.85]]:
			var pa0: Vector3 = (a[1] as Vector3).lerp(a[0], float(layer[0]))
			var pb0: Vector3 = (b[1] as Vector3).lerp(b[0], float(layer[0]))
			var da: Vector3 = ((a[0] as Vector3) - (a[1] as Vector3)).normalized()
			var db: Vector3 = ((b[0] as Vector3) - (b[1] as Vector3)).normalized()
			var pa1: Vector3 = (a[0] as Vector3) + da * float(a[3]) * float(layer[1])
			var pb1: Vector3 = (b[0] as Vector3) + db * float(b[3]) * float(layer[1])
			var lc: Color = layer[2]
			var la := float(a[2]) * float(layer[3])
			var lb := float(b[2]) * float(layer[3])
			var quad := [pa0, pa1, pb1, pa0, pb1, pb0]
			var qcol := [la * 0.15, la, lb, la * 0.15, lb, lb * 0.15]
			for j in 6:
				verts.append(quad[j])
				cols.append(Color(lc.r, lc.g, lc.b, qcol[j]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.mesh = mesh

func _spawn_ghost(u: Dictionary) -> void:
	for g in ghost_pool:
		if float(g.get_meta("life")) > 0.0:
			continue
		var gs := g as Sprite3D
		var spr := u["char"] as Sprite3D
		gs.texture = spr.texture
		gs.position = spr.position + Vector3(0, 0, -0.03)
		gs.flip_h = spr.flip_h
		var rc: Color = u["rim_col"]
		gs.modulate = Color(rc.r, rc.g, rc.b, 0.22)
		gs.visible = true
		gs.set_meta("life", 0.20)
		return

func _sync_units(delta: float) -> void:
	for u in units:
		var spr := u["char"] as Sprite3D
		var hidden := bool(u.get("waiting", false))
		spr.visible = not hidden
		(u["blob"] as MeshInstance3D).visible = not hidden
		(u["rim_l"] as Sprite3D).visible = not hidden
		(u["rim_r"] as Sprite3D).visible = not hidden
		(u["trail"] as MeshInstance3D).visible = not hidden
		if hidden:
			(u["marker"] as MeshInstance3D).visible = false
			continue
		# 帧画布 160x112, 地面 y=104: 中心高=(104-56)*0.024=1.152, 鞋底落地面
		# 对峙小碎步相位用真实时间推进(决策慢动作里也不冻住): 主角2.6s四小步,
		# 清道夫更慢更沉; 不做整身渲染位移, 支撑脚落点固定避免滑步
		if u["state"] == "idle":
			u["stance_t"] = float(u["stance_t"]) + delta * (1.0 if int(u["side"]) == 0 else 0.74)
		var stance_prog := fmod(float(u["stance_t"]) / 2.6, 1.0)
		var in_stance: bool = u["state"] == "idle"
		var want_dx := 0.0  # 小碎步靠帧内交替抬脚, 整身平移会让支撑脚滑行
		u["render_dx"] = lerpf(float(u["render_dx"]), want_dx, clampf(delta * 6.0, 0.0, 1.0) if delta > 0.0 else 1.0)
		# BOSS倒地/死亡帧主体底边约114行(118仅碎片), 下沉0.05尸堆实落地面贴影
		var boss_down_sink := 0.05 if String(u.get("frame_who", "")) == "boss" \
			and (String(u["state"]) in ["down", "downfall"] or u.get("dead", false)) else 0.0
		spr.position = Vector3(arena_x + u["x"] + float(u["render_dx"]),
			arena_y + (float(u.get("ground_px", 104.0)) - float(u.get("canvas_cy", 56.0))) * 0.024
			- boss_down_sink, u["z"])
		# 闪避衣摆/围巾随动: 身体顺势倾斜, 落地回正(帧内衣摆+倾斜双随动)
		if u["state"] == "act" and u["act"] == "dodge" \
				and String(u.get("frame_who", "")) not in ["contractguard", "reclaimworker", "citypatrol", "ruinraider", "ruinforeman"]:
			# V3两人禁止图片整体旋转, 闪避只播帧内动作+现有位移
			var dp := clampf(float(u["act_t"]) / maxf(float(u["act_dur"]), 0.01), 0.0, 1.0)
			spr.rotation.z = float(u["facing"]) * 0.075 * sin(PI * dp)
		else:
			spr.rotation.z = move_toward(spr.rotation.z, 0.0, delta * 0.9)
		spr.flip_h = int(u["facing"]) < 0
		var fname := frame_name(u)
		spr.texture = _tex(fname)
		# 侧面轮廓光掩模跟随同帧/朝向，颜色强度按所在位置场景光源平滑取样
		var sample := _rim_sample(spr.position + Vector3(0, 0, 0))
		var k := 1.0 if delta <= 0.0 else 1.0 - exp(-delta * 5.0)  # 指数平滑, 帧率变化不跳
		u["rim_col"] = (u["rim_col"] as Color).lerp(sample[0], k)
		u["rim_wl"] = lerpf(float(u["rim_wl"]), float(sample[1]), k)
		u["rim_wr"] = lerpf(float(u["rim_wr"]), float(sample[2]), k)
		var rc: Color = u["rim_col"]
		# flip_h 时左右掩模互换：光在世界左侧应亮画面左侧边缘
		var wl := float(u["rim_wr"]) if spr.flip_h else float(u["rim_wl"])
		var wr := float(u["rim_wl"]) if spr.flip_h else float(u["rim_wr"])
		var masks := RimSync.mask_pair(spr.texture, _rim_texture_cache)
		for pair in [[u["rim_l"], masks[0], wl], [u["rim_r"], masks[1], wr]]:
			var rs := pair[0] as Sprite3D
			rs.texture = pair[1]
			RimSync.copy_geometry(spr, rs)  # 闪避倾斜与实际帧尺度同时同步
			rs.visible = rs.texture != null and float(pair[2]) > 0.01
			rs.modulate = Color(rc.r, rc.g, rc.b, 1.0) * float(pair[2])  # 背光侧 0, 不描边
		u["hit_flash"] = maxf(0.0, u["hit_flash"] - delta)
		var base := Color(0.94, 0.91, 0.88) if int(u["side"]) == 0 else Color(1.00, 0.97, 0.94)
		if String(u.get("frame_who", "")) == "boss":
			base = Color(0.98, 0.95, 0.92)  # 黑西装常服需可读职员轮廓, 仍融入暗部
		# 环境明暗/色温调制(同探索全角色): 近光提亮染光色, 远光压暗, 不洗白
		# Hao 2026-12-24 19:59: 战斗人物再暗一档融入环境, 环境色温影响更强
		var env_w := float(sample[3])
		var tint := Color.WHITE.lerp(sample[4], 0.62 * env_w)
		var bright := 1.66 + 0.55 * env_w  # 背景压暗后人物保持,突出主体  # shaded ambient补偿, 净偏暗融入环境, 近光抬/远光沉
		base = Color(base.r * tint.r * bright, base.g * tint.g * bright,
			base.b * tint.b * bright)
		var f := clampf(u["hit_flash"] / 0.16, 0.0, 1.0)
		spr.modulate = base.lerp(Color(1.95, 0.52, 0.44), f)  # 受击只在新帧上短暂红偏, 不换图不整人纯色
		if u.get("dead", false) and int(u["id"]) != gauntlet_current:
			# 已换下的尸体淡出, 画面回到仅1V1
			u["corpse_a"] = maxf(0.0, float(u.get("corpse_a", 1.0)) - delta * 0.8)
			spr.modulate.a = float(u["corpse_a"])
			spr.visible = float(u["corpse_a"]) > 0.01
			(u["blob"] as MeshInstance3D).visible = spr.visible
		# 已下场尸体的轮廓同步隐藏/淡出，不能只剩发亮的像素边。
		for side in ["rim_l", "rim_r"]:
			var rs := u[side] as Sprite3D
			rs.visible = rs.visible and spr.visible
			rs.modulate.a *= spr.modulate.a
		var stain := u["stain"] as Sprite3D
		var samt := float(u.get("stain_amt", 0.0))
		stain.visible = samt > 0.03 and spr.visible
		if stain.visible:
			stain.position = spr.position + Vector3(float(u["facing"]) * 0.06, 0.18, 0.06)
			stain.flip_h = spr.flip_h
			var ss := 0.75 + samt * 0.65
			stain.scale = Vector3(ss, ss, 1.0)
			stain.modulate.a = clampf(samt, 0.0, 1.0) * 0.88
		_update_trail(u, delta)
		if fx_enabled and u["state"] == "act" and u["act"] == "dodge":
			u["ghost_t"] = float(u["ghost_t"]) - delta
			if float(u["ghost_t"]) <= 0.0:
				u["ghost_t"] = 0.030  # 多重残影加密
				_spawn_ghost(u)
		var blob := u["blob"] as MeshInstance3D
		# BOSS影子接地(Hao 2026-12-25核查): 旧y=+0.02埋在3F地毯顶面0.022下,
		# 变身/战斗脚下无影似飘; 抬到+0.045(同办公室boss_blob)贴地毯面。
		# 站立影心对脚心(帧脚底x~87/画布心96, flip后偏移), 倒地/死亡影拉长
		# 覆盖横躺身体(bbox x32-136心84), 不再小椭圆悬在尸体一端。
		var blob_dx := 0.0
		var blob_scale := Vector3.ONE
		if String(u.get("frame_who", "")) == "boss":
			if String(u["state"]) in ["down", "downfall"] or u.get("dead", false):
				blob_dx = -float(u["facing"]) * (96.0 - 84.0) * 0.024
				blob_scale = Vector3(2.3, 1.0, 1.5)
			elif intro_t >= 0.0:
				blob_scale = Vector3(1.3, 1.0, 1.15)
			else:
				blob_dx = -float(u["facing"]) * (96.0 - 87.0) * 0.024
				blob_scale = Vector3(1.35, 1.0, 1.15)
		blob.scale = blob_scale
		blob.position = Vector3(arena_x + u["x"] + float(u["render_dx"]) + blob_dx,
			arena_y + 0.045, u["z"] + 0.02)
		# 接触阴影随环境光强弱(同探索)
		var bpm2 := blob.mesh as PlaneMesh
		if bpm2 and bpm2.material is StandardMaterial3D:
			(bpm2.material as StandardMaterial3D).albedo_color.a = \
				clampf(0.62 + 0.38 * env_w, 0.0, 1.0)
		var marker: MeshInstance3D = u["marker"]
		marker.visible = u["id"] == player_target and not u["down"] and not u.get("entering", false)
		# 红色向下三角形箭头慢速跳动（约2.9秒一周期），不旋转
		marker.position = Vector3(arena_x + u["x"] + float(u["render_dx"]),
			arena_y + float(u.get("marker_y", 2.22)) + sin(time * 2.2) * 0.06, u["z"] + 0.1)
		marker.rotation = Vector3.ZERO
		marker.scale = Vector3(1.3, 1.3, 1.0)

func _flash_light(cp: Vector3, col: Color, energy: float, rng_m: float) -> void:
	# 接触瞬间短促光照: 照亮双方侧面/地面反射, 约0.18秒衰减, 不常驻
	if not fx_enabled:
		return
	for fl in fx_light_pool:
		if float(fl.get_meta("life")) > 0.0:
			continue
		var li := fl as OmniLight3D
		li.position = cp + Vector3(0, 0.05, 0.45)
		li.light_color = col
		li.omni_range = rng_m
		li.light_energy = energy * 0.95  # 接触点光照亮双人刃面/侧脸, 短命衰减不过曝
		fl.set_meta("life", 0.26)
		fl.set_meta("max", 0.26)
		fl.set_meta("energy", energy * 0.95)
		break
	# 同步点亮接触光核(additive辉光面片)
	for core in spark_core_pool:
		if float(core.get_meta("life")) > 0.0:
			continue
		var cmi := core as MeshInstance3D
		cmi.position = cp + Vector3(0, 0.02, 0.30)
		var cmat: StandardMaterial3D = core.get_meta("mat")
		cmat.albedo_color = Color(col.r, col.g, col.b, 0.85)
		cmi.scale = Vector3(0.55, 0.55, 1.0)
		cmi.visible = true
		core.set_meta("life", 0.20)
		break

func _spawn_blood_pool(pos: Vector3, grow: float) -> void:
	if not fx_enabled:
		return
	for pq in blood_pool_decals:
		if float(pq.get_meta("life")) > 0.0:
			continue
		var mi := pq as MeshInstance3D
		mi.position = pos
		mi.rotation.y = rng.randf_range(-0.4, 0.4)
		mi.scale = Vector3(0.25, 1.0, 0.25)
		mi.visible = true
		pq.set_meta("life", 9.0)
		pq.set_meta("grow", grow * rng.randf_range(0.85, 1.2))
		return

func _spawn_burst_at(cp: Vector3, col: Color, n: int, speed: float, dir := Vector3.ZERO, kind := "spark") -> void:
	if not fx_enabled:
		return
	var spawned := 0
	var dirn := dir.normalized() if dir.length() > 0.01 else Vector3.UP
	for b in burst_pool:
		if spawned >= n:
			break
		if b.get_meta("life") > 0.0:
			continue
		var mi := b as MeshInstance3D
		mi.position = cp + Vector3(rng.randf_range(-0.05, 0.05),
			rng.randf_range(-0.08, 0.10), rng.randf_range(-0.03, 0.03))
		var mat: StandardMaterial3D = b.get_meta("mat")
		if kind == "blood" or kind == "bloodmist":
			col = col.lerp(Color(0.26, 0.012, 0.025), 0.72)  # 湿血暗红, 不发亮凝块
		mat.albedo_color = col
		mat.emission = col
		b.set_meta("kind", kind)
		if kind == "wind":
			# 刀风线: 水平拉长细线贴身掠过, 无重力极短命
			b.set_meta("vel", dirn * speed * rng.randf_range(0.8, 1.3)
				+ Vector3(0, rng.randf_range(-0.25, 0.25), 0))
			b.set_meta("grav", 0.0)
			b.set_meta("drag", 2.2)
			b.set_meta("life", rng.randf_range(0.14, 0.24))
			mat.emission_energy_multiplier = 1.6
			mi.scale = Vector3(rng.randf_range(3.2, 5.0), 0.45, 0.45)
			mi.rotation = Vector3.ZERO
		elif kind == "spark":
			# 火星: 密集迸出后向外分散, 速度/方向大幅随机, 拉长成短线, 余烬慢落
			var vel := dirn * speed * rng.randf_range(0.25, 1.6) + Vector3(
				rng.randf_range(-1.0, 1.0), rng.randf_range(-0.55, 1.0),
				rng.randf_range(-0.45, 0.45)) * speed * 0.78
			b.set_meta("vel", vel)
			b.set_meta("grav", rng.randf_range(2.4, 4.2))
			b.set_meta("drag", rng.randf_range(0.7, 1.6))
			b.set_meta("life", rng.randf_range(0.30, 0.78))
			# 真发光体: 白热芯色+HDR emission(>1进辉光), 细长拖尾非圆球凝块
			mat.emission = col.lerp(Color(1.0, 0.97, 0.90), rng.randf_range(0.35, 0.75))
			mat.emission_energy_multiplier = rng.randf_range(5.5, 9.0)
			b.set_meta("emit0", mat.emission_energy_multiplier)
			var sc := rng.randf_range(0.55, 1.15)
			mi.scale = Vector3(sc, sc, sc * rng.randf_range(3.5, 6.0))
			if vel.length() > 0.1:
				mi.look_at(mi.position + vel, Vector3.UP)
		elif kind == "bloodmist":
			# 细雾: 大而极淡的暗红雾团, 慢飘快散, 无重力感
			b.set_meta("vel", dir * rng.randf_range(0.5, 1.2) + Vector3(
				rng.randf_range(-0.5, 0.5), rng.randf_range(-0.1, 0.55), rng.randf_range(-0.2, 0.2)))
			b.set_meta("grav", 0.55)
			b.set_meta("drag", 1.7)
			b.set_meta("life", rng.randf_range(0.30, 0.55))
			mat.emission_energy_multiplier = 0.0
			mi.rotation = Vector3.ZERO
			var ms := rng.randf_range(2.8, 5.2)
			mi.scale = Vector3(ms, ms * rng.randf_range(0.55, 0.8), ms * 0.4)
			mat.albedo_color.a = rng.randf_range(0.035, 0.075)
		else:
			# 血滴: 大小不一(多细小/少大滴), 沿速度拉长, 半透明暗红
			var vel2 := dir * rng.randf_range(0.8, 1.9) + Vector3(
				rng.randf_range(-speed, speed) * 0.55,
				rng.randf_range(0.2, 2.4), rng.randf_range(-0.6, 0.6))
			b.set_meta("vel", vel2)
			b.set_meta("grav", 7.5)
			b.set_meta("drag", 0.12)
			b.set_meta("life", rng.randf_range(0.35, 0.85))
			mat.emission_energy_multiplier = 0.0
			var roll := rng.randf()
			var ds := rng.randf_range(0.20, 0.55) if roll < 0.68 else \
				(rng.randf_range(0.55, 1.05) if roll < 0.94 else rng.randf_range(1.05, 1.6))
			mi.scale = Vector3(ds, ds, ds * rng.randf_range(1.5, 2.6))
			if vel2.length() > 0.1:
				mi.look_at(mi.position + vel2, Vector3.UP)
			mat.albedo_color.a = rng.randf_range(0.50, 0.88)
		if kind == "spark" or kind == "wind":
			mat.albedo_color.a = 1.0
		b.set_meta("maxlife", float(b.get_meta("life")))
		b.set_meta("base_alpha", mat.albedo_color.a)
		mi.visible = true
		spawned += 1
	if kind == "spark":
		stats["sparks"] = int(stats.get("sparks", 0)) + spawned

func _fx_text(u: Dictionary, txt: String, col: Color) -> void:
	return  # 去头顶文字：反馈靠动作/血/火花，不靠字
	var l := Label3D.new()
	l.text = txt
	l.font_size = 56
	l.pixel_size = 0.004
	l.modulate = col
	l.outline_size = 10
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.layers = 1
	l.position = Vector3(arena_x + u["x"], arena_y + 2.0, u["z"] + 0.2)
	add_child(l)
	fx_labels.append({"node": l, "t": 0.85})

func _tick_fx(delta: float) -> void:
	for g in ghost_pool:
		var gl: float = g.get_meta("life")
		if gl > 0.0:
			gl -= delta
			g.set_meta("life", gl)
			var gs := g as Sprite3D
			gs.modulate.a = 0.34 * clampf(gl / 0.26, 0.0, 1.0)
			gs.visible = gl > 0.0 and fx_enabled
	for b in burst_pool:
		var bl: float = b.get_meta("life")
		if bl > 0.0:
			bl -= delta
			b.set_meta("life", bl)
			var vel: Vector3 = b.get_meta("vel")
			vel.y -= float(b.get_meta("grav")) * delta
			vel *= clampf(1.0 - float(b.get_meta("drag")) * delta, 0.0, 1.0)
			b.set_meta("vel", vel)
			var mi := b as MeshInstance3D
			mi.position += vel * delta
			var bkind := String(b.get_meta("kind"))
			if bkind == "blood" or bkind == "bloodmist":
				var bmat: StandardMaterial3D = b.get_meta("mat")
				var frac := clampf(bl / maxf(float(b.get_meta("maxlife")), 0.01), 0.0, 1.0)
				bmat.albedo_color.a = float(b.get_meta("base_alpha")) * clampf(frac * 1.6, 0.0, 1.0)
				if bkind == "blood" and mi.position.y <= arena_y + 0.03 and vel.y < 0.0:
					mi.position.y = arena_y + 0.03  # 落地溅开压平, 随即淡去
					mi.scale = Vector3(mi.scale.x * 1.7, mi.scale.y * 0.18, mi.scale.z * 0.5)
					mi.rotation = Vector3.ZERO
					b.set_meta("vel", Vector3.ZERO)
					b.set_meta("grav", 0.0)
					b.set_meta("life", minf(bl, 0.16))
				mi.scale = mi.scale * clampf(1.0 - delta * 0.55, 0.0, 1.0)
			elif bkind == "spark":
				# 拖尾: 沿速度朝向, 长度随速度; emission与alpha随寿命衰减(白热->橙->熄)
				var smat: StandardMaterial3D = b.get_meta("mat")
				var sfrac := clampf(bl / maxf(float(b.get_meta("maxlife")), 0.01), 0.0, 1.0)
				smat.emission_energy_multiplier = float(b.get_meta("emit0", 6.0)) * sfrac * sfrac
				smat.albedo_color.a = clampf(sfrac * 1.8, 0.0, 1.0)
				if vel.length() > 0.25:
					mi.look_at(mi.position + vel, Vector3.UP)
					var base_sc := mi.scale.x
					mi.scale = Vector3(base_sc, base_sc, base_sc * clampf(vel.length() * 1.5, 2.0, 6.0))
			else:
				mi.scale = mi.scale * clampf(1.0 - delta * 2.2, 0.0, 1.0)
			mi.visible = bl > 0.0
	for pq in blood_pool_decals:
		var pl: float = pq.get_meta("life")
		if pl > 0.0:
			pl -= delta
			pq.set_meta("life", pl)
			var pmi := pq as MeshInstance3D
			var grow := float(pq.get_meta("grow"))
			var cur := pmi.scale.x
			var nxt := lerpf(cur, grow, clampf(delta * 0.85, 0.0, 1.0))  # 血泊渐扩
			pmi.scale = Vector3(nxt, 1.0, nxt)
			var pmat2: StandardMaterial3D = pq.get_meta("mat")
			pmat2.albedo_color.a = 0.66 * clampf(pl / 2.2, 0.0, 1.0) * clampf((9.0 - pl) * 3.0, 0.0, 1.0)
			pmi.visible = pl > 0.0 and fx_enabled
	for fl in fx_light_pool:
		var fll: float = fl.get_meta("life")
		if fll > 0.0:
			fll -= delta
			fl.set_meta("life", fll)
			(fl as OmniLight3D).light_energy = float(fl.get_meta("energy")) * clampf(fll / float(fl.get_meta("max")), 0.0, 1.0) if fx_enabled else 0.0
	for core in spark_core_pool:
		var cl: float = core.get_meta("life")
		if cl > 0.0:
			cl -= delta
			core.set_meta("life", cl)
			var cmi := core as MeshInstance3D
			var cmat: StandardMaterial3D = core.get_meta("mat")
			var cfrac := clampf(cl / 0.20, 0.0, 1.0)
			cmat.albedo_color.a = 0.85 * cfrac * cfrac if fx_enabled else 0.0
			var cs := lerpf(1.7, 0.55, cfrac)  # 光核先胀后缩, 不常驻盖人
			cmi.scale = Vector3(cs, cs, 1.0)
			cmi.visible = cl > 0.0
	if swing_light:
		swing_light_t -= delta
		if swing_light_t <= 0.0 or not fx_enabled:
			swing_light.light_energy = maxf(0.0, swing_light.light_energy - delta * 6.0)
	for i in range(fx_labels.size() - 1, -1, -1):
		var f: Dictionary = fx_labels[i]
		f["t"] -= delta
		(f["node"] as Label3D).position.y += delta * 0.8
		if f["t"] <= 0.0:
			(f["node"] as Node).queue_free()
			fx_labels.remove_at(i)

# ---------- P2-1D 正式战斗界面（海报风） ----------
const CARD_DEFS := [
	# act, 全名, 小字(槽位/体力), 强调色, 剪影帧 —— 主界面只此四张指令牌
	["quick", "快攻", "1槽 · 体力8", Color(0.72, 0.16, 0.12), "ui-sil-slash-6"],
	["heavy", "重攻", "1槽 · 体力18", Color(0.85, 0.22, 0.14), "ui-sil-heavy-6"],
	["defend", "防御", "1槽 · 体力4", Color(0.30, 0.85, 0.95), "ui-sil-guard-2"],
	["dodge", "闪避", "1槽 · 体力6", Color(0.42, 0.98, 0.72), "ui-sil-sidestep-5"],
]

func _mk_poster(kind: String, pos: Vector2, sz: Vector2, parent: Control) -> Poster:
	var b := Poster.new()
	b.kind = kind
	b.position = pos
	b.size = sz
	b.pivot_offset = Vector2(sz.x * 0.5, sz.y)
	parent.add_child(b)
	return b

func _build_ui() -> void:
	# 左下扇形招式牌 / 中下胶片时间轴 / 右下交锋确认 / 上方清爽
	var layer := CanvasLayer.new()
	layer.layer = 21
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.visible = false
	layer.add_child(ui)
	ui_top = _mk_label(Vector2(10, 6), 12)
	ui_timeline = _mk_label(Vector2(10, 268), 12)
	ui_log = _mk_label(Vector2(10, 286), 13)
	for l in [ui_top, ui_timeline, ui_log]:
		l.visible = false  # 状态改海报条/字幕行呈现
	# 格斗游戏式血条: 玩家左上/当前敌人右上镜像, 只生命+体力, 不挡招牌主体
	status_ui = _mk_poster("status", Vector2(8, 8), Vector2(300, 46), ui)
	status_ui.title = "player"
	status_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_status_ui = _mk_poster("status", Vector2(460, 8), Vector2(300, 46), ui)
	enemy_status_ui.title = "enemy"
	enemy_status_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 天气小牌(两血条中间): 不可点击切换, 只点击查看当前环境卡效果(Hao 2026-12-25)
	var wb := _mk_poster("weather", Vector2(334, 6), Vector2(100, 30), ui)
	wb.title = "天气：雨"
	wb.accent = Color(0.42, 0.98, 0.72)
	wb.pressed.connect(func() -> void:
		if not situation.is_empty():
			show_card("环境卡 · " + String(situation["name"]), String(situation["desc"]),
				"环境卡 · 本轮", Color(0.95, 0.72, 0.12))
		else:
			show_card("天气：" + weather_name(), "本轮无环境卡。环境卡每3轮一张，提前明示一强一弱。",
				"环境 · 查看", Color(0.42, 0.98, 0.72)))
	weather_btn = wb
	menu_root = Control.new()
	menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(menu_root)
	# 底部黑带（海报下沿，斜切上缘）
	var band := Poster.new()
	band.kind = "chip"; band.title = ""
	band.position = Vector2(-20, 214); band.size = Vector2(808, 130)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(band)
	# 生死牌局底部: 五手牌 + 三行动槽 + 牌型提示 + 换牌 + 交锋(无旧技能菜单)
	cards.clear()
	for i in 5:
		# 五张扇形手牌(标杆V2左下, 无手套手): 弧线排布+逐张倾角, 选中浮起发光
		# 左牌组整体再小(Hao 2026-12-26): 74x99/74距 -> 62x87/61距, 底边对齐
		var pos := Vector2(12.0 + i * 61.0, 235.0 - sin(float(i) / 4.0 * PI) * 5.0)
		var card := _mk_poster("handcard", pos, Vector2(62, 87), menu_root)
		card.z_index = i
		var idx := i
		card.pressed.connect(func() -> void: toggle_card(idx))
		card.mouse_entered.connect(func() -> void: hover_card = idx; _refresh_card_help())
		card.mouse_exited.connect(func() -> void:
			if hover_card == idx: hover_card = -1
			_refresh_card_help())
		cards.append({"node": card, "act": "", "base_pos": pos,
			"base_rot": deg_to_rad(-7.0 + i * 3.5), "idx": i})
	# 换牌/撤退小牌
	swap_btn = _mk_poster("chip", Vector2(436, 212), Vector2(80, 32), menu_root)
	swap_btn.rotation = deg_to_rad(-2.0)
	swap_btn.title = "换牌"
	swap_btn.accent = Color(0.42, 0.98, 0.72)
	swap_btn.pressed.connect(toggle_swap)
	var esc := _mk_poster("chip", Vector2(524, 212), Vector2(68, 32), menu_root)
	esc.rotation = deg_to_rad(-2.0)
	esc.title = "撤退"
	esc.accent = Color(0.85, 0.30, 0.22)
	esc.pressed.connect(try_escape)
	# 三行动槽 + 牌型提示(一处)
	timeline_ui = _mk_poster("timeline", Vector2(456, 246), Vector2(184, 78), menu_root)
	timeline_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 环境/事件卡常驻条(敌人意图不显示/无距离档)
	env_ui = _mk_poster("envhint", Vector2(44, 96), Vector2(248, 34), ui)
	env_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	env_ui.visible = false
	event_ui = _mk_poster("envhint", Vector2(44, 134), Vector2(248, 34), ui)  # P5-C 事件卡常驻(环境卡下方)
	event_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	event_ui.visible = false
	# x倍率显示全取消(Hao 2026-12-26: 血条旁/CLASH横幅/记录), 结算不变
	# 战斗日志小框(Hao 2026-12-24): ui层常驻, 决策/交锋都可见不随菜单退场;
	# 收起一行最新经过, 点击展开回滚(滚轮), 再点收起; 左侧不挡人物主体
	battle_log_ui = _mk_poster("battlelog", Vector2(10, 58), Vector2(22, 22), ui)
	battle_log_ui.pressed.connect(_toggle_battle_log)
	battle_log_ui.on_wheel = func(d: int) -> void:
		log_scroll = clampi(log_scroll + d, 0, maxi(0, battle_log.size() - 8))
		_refresh_battle_log()
	# 字幕行在牌上方, 不压牌面
	subtitle_ui = _mk_poster("subtitle", Vector2(398, 153), Vector2(366, 53), menu_root)
	subtitle_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle_ui.visible = false  # 清爽化: 说明不常驻, 进感叹号记录
	# 右下交锋确认（暗红牌, Hao 2026-12-26再小: 112x98 -> 96x84, 右下角对齐）
	var ex := _mk_poster("execute", Vector2(652, 232), Vector2(96, 84), menu_root)
	ex.rotation = deg_to_rad(-2.0)
	ex.pressed.connect(execute_window)
	btn_execute = ex
	# 雷电闪光层
	flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.color = Color(0.92, 0.95, 1.0, 0.0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.visible = false
	ui.add_child(flash_rect)
	# 局势牌：黑白新闻照片+警示条，事件时右侧滑入
	card_root = Control.new()
	card_root.position = Vector2(790, 60)  # 避让右上敌人血条
	card_root.size = Vector2(188, 142)
	card_root.pivot_offset = Vector2(94, 71)
	card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_root.visible = false
	ui.add_child(card_root)
	situation_ui = _mk_poster("situation", Vector2.ZERO, Vector2(188, 142), card_root)
	situation_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
func _mk_label(pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.93, 0.91, 0.85))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	ui.add_child(l)
	return l

func _mk_btn(txt: String, pos: Vector2, sz: Vector2) -> Button:
	var b := Button.new()
	b.text = txt
	b.position = pos
	b.size = sz
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color(0.93, 0.90, 0.82))
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.03, 0.04, 0.88)
	st.border_color = Color(0.30, 0.95, 0.78, 0.55)
	st.set_border_width_all(1)
	st.set_corner_radius_all(0)
	b.add_theme_stylebox_override("normal", st)
	var st2 := st.duplicate() as StyleBoxFlat
	st2.bg_color = Color(0.10, 0.16, 0.14, 0.95)
	b.add_theme_stylebox_override("hover", st2)
	b.add_theme_stylebox_override("pressed", st2)
	b.add_theme_stylebox_override("disabled", st)
	# 按钮挂到当前菜单根（menu/react），_build_ui 外调用时挂 ui
	if menu_root and react_root == null:
		menu_root.add_child(b)
	elif react_root:
		react_root.add_child(b)
	else:
		ui.add_child(b)
	return b

func _toggle_battle_log() -> void:
	log_expanded = not log_expanded
	if log_expanded:
		log_scroll = 0
	_refresh_battle_log()

func _refresh_battle_log() -> void:
	if not battle_log_ui:
		return
	if log_expanded:
		battle_log_ui.position = Vector2(8, 58)
		battle_log_ui.size = Vector2(372, 152)
		battle_log_ui.phase = "open"
		var end := battle_log.size() - log_scroll
		var begin := maxi(0, end - 8)
		var rows: Array = []
		if log_scroll == 0:  # 牌型说明在展开里; 环境卡常驻顶部不藏感叹号
			var ht := hand_type(selected_cards())
			rows.append("牌型【%s】%s" % [ht["name"], ht["desc"]])
		rows.append_array(battle_log.slice(begin, end))
		battle_log_ui.cells = rows.slice(maxi(0, rows.size() - 9), rows.size())
	else:
		battle_log_ui.position = Vector2(10, 58)
		battle_log_ui.size = Vector2(22, 22)
		battle_log_ui.phase = ""
		battle_log_ui.title = "!"
		battle_log_ui.sub = result_explanation if not result_explanation.is_empty() and time - result_explanation_t < 4.0 else ""
	battle_log_ui.queue_redraw()

# One existing subtitle strip; no extra menu or permanent text on cards.
# Compute the actual selected execution cost from the same multipliers as _begin_action.
func _card_help_data(i: int) -> Dictionary:
	if i < 0 or i >= hand.size() or player().is_empty(): return {}
	var c: Dictionary = hand[i]
	var a := String(c["act"])
	var sel := selected_cards()
	var slot := selected.find(i)
	var ht := hand_type(sel)
	var exec_act := card_exec_act(c, sel, slot, ht) if slot >= 0 else ("heavy" if a == "blood" else ("dodge" if a == "void" else ("defend" if a == "wild" else a)))
	var cost := act_cost(player(), exec_act)
	if slot >= 0:
		var cm := float(ht["cost_mult"])
		if int(ht["pair_second"]) == slot: cm *= 0.5
		cost *= cm
		if a == "wild": cost += 2.0
		if int(ht["pair_second"]) == slot and player_level >= 3: cost = maxf(1.0, cost - 1.0)
	elif a == "wild": cost += 2.0
	if a == "void": cost = 0.0
	var heading := "%s%s · %s体力 %.1f" % [ACT_META[a]["name"], " %d" % int(c["num"]) if int(c["num"]) > 0 else "", "本槽" if slot >= 0 else "基础", cost]
	var body: Array = []
	match a:
		"quick":
			body = ["快速出刀；命中回%d体力，追闪25%%蹭伤。" % int(HIT_REGEN["quick"]), "防御中的敌人会自动招架并反击。"]
		"heavy":
			body = ["重击破普通防御（伤害系数20%%）；命中回%d体力。" % int(HIT_REGEN["heavy"]), "闪避可躲开；三条强化防御可招架重击。"]
		"defend":
			body = ["防御克快攻/反击；自动招架反击，基础回%d体力。" % int(PARRY_REGEN), "重击通常破防；普通格挡减伤但消耗体力。"]
		"dodge":
			body = ["闪避窗口内躲重击；快攻仍造成25%追击蹭伤。", "成功回%d体力；三条/同类闪避可自动反击。" % int(DODGE_REGEN)]
		"wild":
			heading = "夜莺 · 万能牌" if slot < 0 else "夜莺 → %s · 本槽体力 %.1f" % [ACT[exec_act]["name"], cost]
			body = ["自动选最优牌型；无牌型则抄邻牌/防御。", "实际动作额外耗2体力，伤害-15%。"]
			if slot >= 0 and int(ht.get("wild_num", 0)) > 0:
				heading = "夜莺 → %s%d · 本槽体力 %.1f" % [ACT[exec_act]["name"], int(ht["wild_num"]), cost]
		"blood":
			body = ["按重击9组牌；自伤4生命（最低1），伤害+35%。", "留在手中不打出：交锋时扣3体力。"]
		"void":
			body = ["0体力闪避，成功也不回体力；断掉本轮全部牌型。", "可躲重击；快攻仍造成25%追击蹭伤。"]
	return {"title": heading, "body": body, "accent": ACT_META[a]["col"]}

func _refresh_card_help() -> void:
	if not subtitle_ui: return
	var idx := hover_card if hover_card >= 0 else help_card
	var data := _card_help_data(idx) if window_open and result == "" else {}
	subtitle_ui.visible = not data.is_empty()
	if subtitle_ui.visible:
		subtitle_ui.title = String(data["title"])
		subtitle_ui.cells = data["body"]
		subtitle_ui.accent = data["accent"]
		subtitle_ui.queue_redraw()

func _explain_result(msg: String) -> void:
	result_explanation = msg
	result_explanation_t = time
	log_line = msg

func _refresh_ui() -> void:
	if not ui or units.is_empty():
		return
	var lines: Array = []
	for u in units:
		if u.get("waiting", false):
			continue  # 画外敌人无血条/不进状态栏
		if u.get("dead", false) and int(u["id"]) != gauntlet_current:
			continue
		lines.append("%s 生命%d 体力%d 空槽%d%s" % [u["name"], int(u["hp"]),
			int(u["stam"]), int(u["reserve"]), " 倒" if u["down"] else ""])
	ui_top.text = "  |  ".join(lines)
	var p := player()
	var qnames: Array = []
	if not p.is_empty():
		if p["state"] == "act":
			qnames.append("▶" + ACT[p["act"]]["name"])
		for q in p["queue"]:
			qnames.append(ACT[q["act"]]["name"])
	var phase := "决策窗口(慢动作)" if window_open else "执行中 %.1f/%.1fs" % [exec_t, WINDOW_LEN]
	ui_timeline.text = "时间轴 %s · 目标:%s · 指令链:%s" % [phase,
		_target_name(player_target), "→".join(qnames) if not qnames.is_empty() else "—"]
	ui_log.text = log_line
	# P2-1D 海报界面数据
	if status_ui:
		var p_unit := player()
		status_ui.cells = [p_unit] if not p_unit.is_empty() else []
		status_ui.queue_redraw()
	if enemy_status_ui:
		var foe_unit: Dictionary = {}
		if player_target >= 0 and player_target < units.size() \
				and not units[player_target].get("waiting", false):
			foe_unit = units[player_target]
		else:
			for u in units:
				if int(u["side"]) == 1 and not u.get("waiting", false):
					foe_unit = u
					break
		enemy_status_ui.cells = [foe_unit] if not foe_unit.is_empty() else []
		enemy_status_ui.visible = not foe_unit.is_empty()
		enemy_status_ui.queue_redraw()
	_refresh_card_help()
	_refresh_battle_log()
	# 生死牌局手牌刷新: 图标+数字+类别色, 已选上移(tick动画)
	for i in cards.size():
		var node := cards[i]["node"] as Poster
		if i < hand.size():
			var hc: Dictionary = hand[i]
			node.visible = true
			node.sub = String(hc["act"])
			node.phase = str(int(hc["num"]))
			node.title = ""  # 牌面无文字, 只大数字+插画
			node.accent = ACT_META[hc["act"]]["col"]
			node.dim = swap_armed and not (i in swap_marks)
		else:
			node.visible = false
			node.queue_redraw()
	if swap_btn:
		swap_btn.title = "确认换牌" if swap_armed else ("已换牌" if swap_used else "换牌")
		swap_btn.dim = swap_used
		swap_btn.queue_redraw()
	if env_ui:
		env_ui.visible = not situation.is_empty()
		if env_ui.visible:
			env_ui.title = "环境卡【%s】" % situation["name"]
			env_ui.sub = String(situation["desc"])
			env_ui.queue_redraw()
	if event_ui:
		event_ui.visible = not event_card.is_empty()
		if event_ui.visible:
			event_ui.position.y = 134.0 if not situation.is_empty() else 96.0
			event_ui.title = "事件卡【%s】" % event_card["name"]
			event_ui.sub = String(event_card["desc"])
			event_ui.card_tex = Poster.card_texture_by_key("event-" + String(event_card.get("id", "")))
			event_ui.queue_redraw()
	if timeline_ui:
		timeline_ui.cells.clear()
		var sel := selected_cards()
		for c in sel:
			timeline_ui.cells.append({"act": String(c["act"]), "num": int(c["num"]),
				"accent": ACT_META[c["act"]]["col"]})
		if window_open:
			var ht := hand_type(sel)
			var en := "SINGLE"
			var banner_col := Color(0.35, 0.37, 0.40)
			if String(ht["kind"]) == "flushstraight":
				en = "FLUSH RUN"; banner_col = Color(0.62, 0.30, 0.95)
			elif String(ht["kind"]) == "ladder":
				en = "LADDER"; banner_col = Color(0.95, 0.72, 0.12)
			elif String(ht["name"]).begins_with("三条"):
				en = "TRIPLE"; banner_col = Color(0.92, 0.08, 0.16)
			elif String(ht["name"]).begins_with("同类"):
				en = "SAME"; banner_col = Color(0.98, 0.60, 0.04)
			elif String(ht["name"]).begins_with("顺子"):
				en = "STRAIGHT"; banner_col = Color(0.04, 0.82, 0.60)
			elif String(ht["name"]).begins_with("对子"):
				en = "PAIR"; banner_col = Color(0.38, 0.07, 0.09)  # PAIR红底改暗红克制(Hao 2026-12-26)
			timeline_ui.title = en
			timeline_ui.accent = banner_col
			timeline_ui.phase = ""  # 牌型说明收进感叹号, 横幅只英文标记
			var pv := preview_selection()
			if pv.is_empty():
				timeline_ui.sub = ""
			else:  # 只留体力数字链
				var parts: Array = [str(int(round(float(player().get("stam", 0.0)))))]
				for e in pv:
					parts.append(str(int(round(float(e["stam_after"])))))
				timeline_ui.sub = "→".join(parts)
		else:
			timeline_ui.title = "CLASH"
			timeline_ui.accent = Color(0.55, 0.10, 0.10)
			timeline_ui.phase = ""
			timeline_ui.sub = ""  # x倍率显示取消(Hao 2026-12-26)
		timeline_ui.prog = 0.0 if window_open else exec_t / WINDOW_LEN
		timeline_ui.queue_redraw()
	if btn_execute:
		(btn_execute as Poster).sub = ""  # 清爽化: 交锋按钮只大字
		(btn_execute as Poster).dim = not window_open
		btn_execute.disabled = not window_open
		btn_execute.queue_redraw()
