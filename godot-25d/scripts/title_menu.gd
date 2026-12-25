extends CanvasLayer
## 《夜莺》启动画面 / 主菜单 V1（2026-12-25 Hao 施工包）
## 无字背景 title_bg.png + 真实 Godot Button；雨丝/薄雾/霓虹微闪/涟漪缓慢动态。
## 继续/读档/新游戏走 main 原有存档与开篇逻辑，不覆写存档结构。

const BONE := Color("#E7E1D6")
const DIM := Color(0.82, 0.78, 0.70, 0.92)
const FAINT := Color(0.72, 0.68, 0.60, 0.75)
const RED := Color("#75352F")
const BG_ASPECT := 1672.0 / 941.0

class FX:
	extends Control
	var drops: Array = []
	var t := 0.0
	var dynamic_on := true
	var bg_rect := Rect2()
	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261225
		for i in 110:
			drops.append([rng.randf(), rng.randf(), rng.randf_range(0.55, 1.15), rng.randf_range(0.5, 1.0)])
	func _process(delta: float) -> void:
		if not visible:
			return
		t += delta
		queue_redraw()
	func _draw() -> void:
		pass

var main: Node
var state := "title"  # title/menu/settings/load/confirm_new/confirm_quit
var root: Control
var bg: TextureRect
var fx: FX
var black: ColorRect
var scrim: ColorRect
var title_box: Control
var prompt: Control
var menu_box: Control
var panel_box: Control
var buttons: Array = []
var focus_idx := 0
var guard_until := 0.0
var elapsed := 0.0
var font: Font
var rain_pl: AudioStreamPlayer
var tick_pl: AudioStreamPlayer
var settings := {"music": 80, "ambience": 80, "sfx": 80, "dynamic": true}
var demo_state := ""
var panel_primary: Button  # 验收截图: title/menu/settings/load

func setup(m: Node, p_demo_state := "") -> void:
	main = m
	demo_state = p_demo_state
	layer = 200
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_build()
	_apply_volumes()
	if demo_state != "":
		elapsed = 3.0
		black.modulate.a = 0.0
		title_box.modulate.a = 1.0
		if demo_state != "title":
			_show_menu(true)
		if demo_state == "settings":
			_show_settings()
		elif demo_state == "load":
			_show_load()
	_layout()

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://nightingale_settings.cfg") == OK:
		for k in settings:
			settings[k] = cfg.get_value("menu", k, settings[k])

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://nightingale_settings.cfg")  # 保留 control 等既有键
	for k in settings:
		cfg.set_value("menu", k, settings[k])
	cfg.save("user://nightingale_settings.cfg")

func _apply_volumes() -> void:
	for pair in [["Music", "music"], ["Ambience", "ambience"], ["SFX", "sfx"], ["UI", "sfx"]]:
		var i := AudioServer.get_bus_index(pair[0])
		if i >= 0:
			var v := clampf(float(settings[pair[1]]) / 100.0, 0.0, 1.0)
			AudioServer.set_bus_volume_db(i, -60.0 if v <= 0.001 else linear_to_db(v))
			AudioServer.set_bus_mute(i, v <= 0.001)

func _label(text: String, size: int, col: Color, spacing := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.25))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	if spacing > 0:
		l.add_theme_constant_override("font_spacing_glyph", spacing)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _build() -> void:
	font = load("res://assets/fonts/noto_serif_menu_subset.ttf")
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(back)
	bg = TextureRect.new()
	bg.texture = load("res://assets/ui/title_bg_v2.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	fx = FX.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.dynamic_on = bool(settings["dynamic"])
	root.add_child(fx)
	scrim = ColorRect.new()  # 左侧暗色留白渐隐底（纯色低透明，无边框无卡片）
	scrim.color = Color(0,0,0,0)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(scrim)
	title_box = Control.new()
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title_box)
	prompt = Control.new()
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(prompt)
	menu_box = Control.new()
	menu_box.visible = false
	root.add_child(menu_box)
	panel_box = Control.new()
	panel_box.visible = false
	root.add_child(panel_box)
	black = ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(black)
	# 雨夜环境音（现有素材，淡入；首次输入前浏览器可能静默，输入后补播）
	rain_pl = AudioStreamPlayer.new()
	rain_pl.process_mode = Node.PROCESS_MODE_ALWAYS
	var st: AudioStream = load("res://assets/audio/s3/rain_outside/rain_outside_01.ogg")
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	rain_pl.stream = st
	rain_pl.bus = "Ambience"
	rain_pl.volume_db = -60.0
	add_child(rain_pl)
	rain_pl.play()
	tick_pl = AudioStreamPlayer.new()
	tick_pl.process_mode = Node.PROCESS_MODE_ALWAYS
	tick_pl.bus = "UI"
	tick_pl.stream = _tick_wav()
	add_child(tick_pl)
	get_viewport().size_changed.connect(_layout)

func _tick_wav() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.07)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var k := float(i) / float(n)
		var v := sin(TAU * 620.0 * float(i) / rate) * (1.0 - k) * 0.18
		data.encode_s16(i * 2, int(v * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

func _tick(confirm := false) -> void:
	tick_pl.pitch_scale = 1.25 if confirm else 1.0
	tick_pl.volume_db = -16.0
	tick_pl.play()

func _bg_rect() -> Rect2:
	var vp := get_viewport().get_visible_rect().size
	var w := vp.x
	var h := w / BG_ASPECT
	if h > vp.y:
		h = vp.y
		w = h * BG_ASPECT
	return Rect2(Vector2((vp.x - w) * 0.5, (vp.y - h) * 0.5), Vector2(w, h))

func _clear(c: Control) -> void:
	for ch in c.get_children():
		c.remove_child(ch)
		ch.queue_free()

func _layout() -> void:
	if not is_inside_tree() or root == null:
		return
	var r := _bg_rect()
	bg.position = r.position
	bg.size = r.size
	fx.bg_rect = r
	scrim.position = r.position
	scrim.size = Vector2(r.size.x * 0.40, r.size.y)
	var u := r.size.y / 1080.0  # 1920x1080 逻辑画布缩放
	var x := r.position.x + r.size.x * 0.075
	# ---- 标题 V2 ----
	_clear(title_box)
	var big := _label("夜 莺", maxi(20, int(50 * u)), BONE, 4)
	big.position = Vector2(x, r.position.y + r.size.y * 0.22)
	title_box.add_child(big)
	var en := _label("NIGHTINGALE", maxi(9, int(20 * u)), BONE, 6)
	en.position = Vector2(x + 2*u, r.position.y + r.size.y * 0.285)
	title_box.add_child(en)
	_clear(prompt)
	var p1 := _label("点击继续", maxi(9, int(18 * u)), DIM, 3)
	p1.position = Vector2(x, r.position.y + r.size.y * 0.845)
	prompt.add_child(p1)
	var p2 := _label("PRESS ANY KEY", maxi(7, int(13 * u)), FAINT, 3)
	p2.position = Vector2(x, r.position.y + r.size.y * 0.875)
	prompt.add_child(p2)
	prompt.visible = state == "title"
	if state in ["menu", "settings", "load", "confirm_new", "confirm_quit"]:
		_build_menu_items()
	if state in ["settings", "load", "confirm_new", "confirm_quit"]:
		_rebuild_panel()

func _menu_defs() -> Array:
	var has_save: bool = main.menu_has_save()
	var defs := [
		["continue", "继续游戏", has_save],
		["new", "新游戏", true],
		["load", "读取存档", has_save],
		["settings", "设置", true],
	]
	if not (OS.has_feature("web") or OS.has_feature("mobile")):
		defs.append(["quit", "退出游戏", true])
	return defs

func _make_button(text: String, enabled: bool, font_px: int) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", font_px)
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(s, empty)
	b.add_theme_color_override("font_color", DIM)
	b.add_theme_color_override("font_hover_color", BONE)
	b.add_theme_color_override("font_focus_color", BONE)
	b.add_theme_color_override("font_pressed_color", BONE)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.52, 0.47, 0.45))
	b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	b.add_theme_constant_override("shadow_offset_x", 1)
	b.add_theme_constant_override("shadow_offset_y", 1)
	return b

func _build_menu_items() -> void:
	_clear(menu_box)
	buttons.clear()
	var r := _bg_rect()
	var u := r.size.y / 1080.0
	var x := r.position.x + r.size.x * 0.075
	var defs := _menu_defs()
	var row_h := r.size.y * 0.055
	for i in defs.size():
		var d: Array = defs[i]
		var holder := Control.new()
		holder.position = Vector2(x - 26 * u, r.position.y + r.size.y * 0.385 + row_h * float(i) - row_h * 0.5)
		holder.size = Vector2(r.size.x * 0.32, maxf(row_h, 44.0 * u))
		menu_box.add_child(holder)
		# 选中暗红擦痕横条 + 左侧短斜线（随焦点显隐）
		var brush := Polygon2D.new()
		var bw := r.size.x * 0.185
		var bh := row_h * 0.78
		brush.polygon = PackedVector2Array([
			Vector2(0, bh * 0.22), Vector2(bw * 0.55, bh * 0.02), Vector2(bw * 0.96, bh * 0.10),
			Vector2(bw, bh * 0.38), Vector2(bw * 0.90, bh * 0.72), Vector2(bw * 0.45, bh * 0.96),
			Vector2(bw * 0.04, bh * 0.86), Vector2(0, bh * 0.55)])
		brush.color = Color(0,0,0,0)
		brush.position = Vector2(4 * u, (holder.size.y - bh) * 0.5)
		brush.visible = i == focus_idx
		brush.name = "brush"
		holder.add_child(brush)
		var slash := _label("/", maxi(11, int(24 * u)), BONE)
		slash.position = Vector2(12 * u, holder.size.y * 0.5 - 26 * u)
		slash.visible = i == focus_idx
		slash.name = "slash"
		holder.add_child(slash)
		var b := _make_button(String(d[1]), bool(d[2]), maxi(12, int(26 * u)))
		b.position = Vector2(38 * u, 0)
		b.size = Vector2(holder.size.x - 38 * u, holder.size.y)
		b.set_meta("id", String(d[0]))
		b.set_meta("idx", i)
		var idx := i
		b.mouse_entered.connect(func() -> void:
			if state == "menu" and not b.disabled:
				_set_focus(idx))
		b.focus_entered.connect(func() -> void:
			if state == "menu":
				_set_focus(idx, false))
		b.pressed.connect(func() -> void: _activate(String(d[0])))
		holder.add_child(b)
		buttons.append(b)
	var hint := _label("", maxi(8, int(20 * u)), FAINT, 2)
	hint.position = Vector2(x, r.position.y + r.size.y * 0.925)
	menu_box.add_child(hint)
	menu_box.visible = true
	_refresh_focus_visual()

func _set_focus(idx: int, grab := true) -> void:
	if idx == focus_idx and grab:
		pass
	focus_idx = idx
	_refresh_focus_visual()
	if grab and idx < buttons.size() and is_instance_valid(buttons[idx]):
		(buttons[idx] as Button).grab_focus()
	_tick()

func _refresh_focus_visual() -> void:
	for i in menu_box.get_child_count():
		var holder := menu_box.get_child(i) as Control
		if holder == null:
			continue
		var brush := holder.get_node_or_null("brush")
		if brush:
			brush.visible = i == focus_idx and state == "menu"
		var slash := holder.get_node_or_null("slash")
		if slash:
			slash.visible = i == focus_idx and state == "menu"

func _show_menu(instant := false) -> void:
	state = "menu"
	prompt.visible = false
	panel_box.visible = false
	var defs := _menu_defs()
	focus_idx = 0
	if not bool(defs[0][2]):
		focus_idx = 1  # 无存档默认聚焦新游戏
	_build_menu_items()
	if not instant:
		menu_box.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(menu_box, "modulate:a", 1.0, 0.25)
	else:
		menu_box.modulate.a = 1.0
	guard_until = elapsed + 0.35  # 防同次输入穿透触发继续游戏
	if focus_idx < buttons.size():
		(buttons[focus_idx] as Button).grab_focus()

func _activate(id: String) -> void:
	if state != "menu" or elapsed < guard_until:
		return
	_tick(true)
	match id:
		"continue":
			_finish(func() -> void: main.menu_continue())
		"new":
			if main.menu_has_save():
				state = "confirm_new"
				_refresh_focus_visual()
				_rebuild_panel()
			else:
				_finish(func() -> void: main.menu_new_game())
		"load":
			_show_load()
		"settings":
			_show_settings()
		"quit":
			state = "confirm_quit"
			_refresh_focus_visual()
			_rebuild_panel()

func _finish(action: Callable) -> void:
	state = "done"
	var tw := create_tween()
	tw.tween_property(rain_pl, "volume_db", -60.0, 0.6)
	tw.parallel().tween_property(root, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func() -> void:
		get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		action.call()
		queue_free())

# ---------- 设置 / 读档 / 确认（左侧文字列，无卡片边框） ----------
func _panel_base(title: String) -> VBoxContainer:
	panel_primary = null
	_clear(panel_box)
	var r := _bg_rect()
	var u := r.size.y / 1080.0
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.01, 0.015, 0.55)
	dim.position = Vector2(r.position.x, r.position.y + r.size.y * 0.44)
	dim.size = Vector2(r.size.x * 0.44, r.size.y * 0.56)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_box.add_child(dim)
	var vb := VBoxContainer.new()
	vb.position = Vector2(r.position.x + r.size.x * 0.063, r.position.y + r.size.y * 0.455)
	vb.size = Vector2(r.size.x * 0.34, r.size.y * 0.5)
	vb.add_theme_constant_override("separation", int(4 * u))
	panel_box.add_child(vb)
	var t := _label(title, maxi(13, int(36 * u)), BONE, 3)
	vb.add_child(t)
	panel_box.visible = true
	menu_box.visible = false
	return vb

func _panel_button(vb: VBoxContainer, text: String, cb: Callable, enabled := true) -> Button:
	var u := _bg_rect().size.y / 1080.0
	var b := _make_button(text, enabled, maxi(11, int(30 * u)))
	b.custom_minimum_size = Vector2(0, maxf(44.0 * u, 18.0))
	b.pressed.connect(func() -> void:
		_tick(true)
		cb.call())
	if panel_primary == null and enabled:
		panel_primary = b
	vb.add_child(b)
	return b

func _rebuild_panel() -> void:
	match state:
		"settings":
			_show_settings()
		"load":
			_show_load()
		"confirm_new":
			var vb := _panel_base("开始新游戏？")
			var u := _bg_rect().size.y / 1080.0
			vb.add_child(_label("现有存档不会立即删除；\n推进开篇后将写入新进度。", maxi(10, int(24 * u)), DIM))
			var yes := _panel_button(vb, "确认开始", func() -> void:
				_finish(func() -> void: main.menu_new_game()))
			_panel_button(vb, "返回", func() -> void: _show_menu(true))
			yes.grab_focus()
		"confirm_quit":
			var vb2 := _panel_base("退出游戏？")
			var yes2 := _panel_button(vb2, "确认退出", func() -> void: get_tree().quit())
			_panel_button(vb2, "返回", func() -> void: _show_menu(true))
			yes2.grab_focus()

func _show_load() -> void:
	state = "load"
	var vb := _panel_base("读取存档")
	var u := _bg_rect().size.y / 1080.0
	var info: String = main.menu_save_info()
	var slot := _panel_button(vb, info, func() -> void:
		_finish(func() -> void: main.menu_continue()), info != "")
	if info == "":
		vb.add_child(_label("暂无有效存档。", maxi(10, int(24 * u)), DIM))
	_panel_button(vb, "返回", func() -> void: _show_menu(true))
	if info != "":
		slot.grab_focus()

func _show_settings() -> void:
	state = "settings"
	var vb := _panel_base("设置")
	var u := _bg_rect().size.y / 1080.0
	for pair in [["音乐音量", "music"], ["环境音量", "ambience"], ["音效音量", "sfx"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", int(14 * u))
		var lab := _label(String(pair[0]), maxi(10, int(26 * u)), DIM)
		lab.custom_minimum_size = Vector2(120 * u, 0)
		row.add_child(lab)
		var sl := HSlider.new()
		sl.min_value = 0
		sl.max_value = 100
		sl.step = 5
		sl.value = float(settings[pair[1]])
		sl.custom_minimum_size = Vector2(210 * u, maxf(34.0 * u, 18.0))
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0.75, 0.70, 0.62, 0.35)
		track.set_corner_radius_all(2)
		track.content_margin_top = 2; track.content_margin_bottom = 2
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(RED, 0.9)
		fill.set_corner_radius_all(2)
		fill.content_margin_top = 2; fill.content_margin_bottom = 2
		sl.add_theme_stylebox_override("slider", track)
		sl.add_theme_stylebox_override("grabber_area", fill)
		sl.add_theme_stylebox_override("grabber_area_highlight", fill)
		var key := String(pair[1])
		sl.value_changed.connect(func(v: float) -> void:
			settings[key] = int(v)
			_apply_volumes()
			_save_settings())
		row.add_child(sl)
		vb.add_child(row)
	var dyn := _panel_button(vb, "动态效果：" + ("开" if bool(settings["dynamic"]) else "关"), func() -> void:
		settings["dynamic"] = not bool(settings["dynamic"])
		fx.dynamic_on = bool(settings["dynamic"])
		_save_settings()
		_show_settings())
	var mode_text := "触摸" if String(main.get("control_mode")) == "touch" else "摇杆"
	_panel_button(vb, "操作方式：" + mode_text, func() -> void:
		main._set_control_mode("stick" if String(main.get("control_mode")) == "touch" else "touch")
		_save_settings()
		_show_settings())
	vb.add_child(_label("语言：中文", maxi(10, int(26 * u)), FAINT))
	if not (OS.has_feature("web") or OS.has_feature("mobile")):
		var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		_panel_button(vb, "全屏：" + ("开" if fs else "关"), func() -> void:
			var now := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_WINDOWED if now else DisplayServer.WINDOW_MODE_FULLSCREEN)
			_show_settings())
	var back := _panel_button(vb, "返回", func() -> void: _show_menu(true))
	dyn.grab_focus()
	back.focus_neighbor_top = dyn.get_path()

func _process(delta: float) -> void:
	elapsed += delta
	if demo_state == "":
		black.modulate.a = clampf(1.0 - elapsed / 1.0, 0.0, 1.0)
		title_box.modulate.a = clampf((elapsed - 0.45) / 0.7, 0.0, 1.0)
	if state == "title":
		prompt.modulate.a = 0.65 + 0.35 * sin(elapsed * 2.2)
	if rain_pl and not rain_pl.playing:
		rain_pl.play()
	if rain_pl and state != "done":
		rain_pl.volume_db = move_toward(rain_pl.volume_db, -24.0, delta * 14.0)

func _input(event: InputEvent) -> void:
	if state == "done":
		return
	var confirm: bool = (event is InputEventMouseButton and event.pressed
			and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventJoypadButton and event.pressed)
	if state == "title":
		if confirm:
			if event is InputEventKey and event.keycode == KEY_ESCAPE:
				return  # 开场 ESC 不退出
			get_viewport().set_input_as_handled()
			_tick(true)
			_show_menu()
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if state == "menu":
			state = "title"
			menu_box.visible = false
			prompt.visible = true
		else:
			_show_menu(true)
		return
	if state in ["confirm_new", "confirm_quit", "load"] and panel_primary != null:
		if (event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]) \
				or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A):
			get_viewport().set_input_as_handled()
			panel_primary.pressed.emit()
			return
	if state == "menu":
		var dir := 0
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_DOWN: dir = 1
			elif event.keycode == KEY_UP: dir = -1
			elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				get_viewport().set_input_as_handled()
				_activate(String(buttons[focus_idx].get_meta("id")))
				return
		elif event is InputEventJoypadButton and event.pressed:
			if event.button_index == JOY_BUTTON_DPAD_DOWN: dir = 1
			elif event.button_index == JOY_BUTTON_DPAD_UP: dir = -1
			elif event.button_index == JOY_BUTTON_A:
				get_viewport().set_input_as_handled()
				_activate(String(buttons[focus_idx].get_meta("id")))
				return
		if dir != 0:
			get_viewport().set_input_as_handled()
			var n := buttons.size()
			for k in range(1, n + 1):
				var idx := (focus_idx + dir * k) % n
				if idx < 0: idx += n
				if not (buttons[idx] as Button).disabled:
					_set_focus(idx)
					break
			return
	if event is InputEventJoypadButton and event.pressed \
			and event.button_index == JOY_BUTTON_B and state != "menu":
		get_viewport().set_input_as_handled()
		_show_menu(true)
