extends CanvasLayer
# 轻量家具摆放编辑模式(Hao 2026-12-25): 开发者开关进入, 直接编辑真实室内。
# 只动家具变换/碰撞/交互锚点; 不改墙/楼梯拓扑/剧情/战斗/存档。
# 草稿 user://furn_draft.json, 确认应用 user://furn_applied.json, 可恢复默认。
# 正式游戏不启用时零界面开销(main 仅在开关/参数时实例化)。

var m: Node  # main.gd
var items: Array = []  # {id,room,node,def_pos,def_rot,def_scale,asset}
var sel := -1
var undo_stack: Array = []
var redo_stack: Array = []
var top_view := false
var dragging := false
var drag_off := Vector3.ZERO
var panel: PanelContainer
var list_box: ItemList
var title_lab: Label
var spins := {}
var status_lab: Label
var marker: Node3D  # 选中框: 按家具实际AABB的地面边框+填充+名字牌
var marker_fill: MeshInstance3D
var marker_edges: Array = []
var marker_label: Label3D
var hover_marker: Node3D
var hover_edges: Array = []
var hover_i := -1
var add_counter := 0
var close_btn: Button
var undo_all_btn: Button
var save_btn: Button
var exit_btn: Button
var dirty := false  # 本次打开后有未保存改动(保存按钮亮点提示)
# 本次打开编辑器时的基线(Hao 2026-12-26): 「撤销全部」回到点开编辑那一刻,
# 含当时草稿/正式文件内容, 本次保存/应用/恢复默认一并撤销。
var session_baseline := ""
var baseline_draft := ""
var baseline_draft_exists := false
var baseline_applied := ""
var baseline_applied_exists := false

const DRAFT := "user://furn_draft.json"
const APPLIED := "user://furn_applied.json"

func setup(main_node: Node) -> void:
	m = main_node
	layer = 90
	_collect()
	_build_ui()
	_build_marker()
	_refresh_list()
	if items.size() > 0:
		_select(0)
	mark_session_baseline()
	_status("编辑模式: 点家具本体选中(黄框+名字牌), 拖动移动, 底部💾保存/✕退出编辑")

func _collect() -> void:
	items.clear()
	for id in m.apt_furn_refs:
		var n: Node3D = m.apt_furn_refs[id]
		if is_instance_valid(n):
			items.append(_rec("apt_" + String(id), "公寓", n, ""))
	if m.apt_chair_e:
		items.append(_rec("apt_chair_e", "公寓", m.apt_chair_e, "chair"))
	if m.apt_chair_w:
		items.append(_rec("apt_chair_w", "公寓", m.apt_chair_w, "chair"))
	for id in m.bar_furn_refs:
		var n2: Node3D = m.bar_furn_refs[id]
		if is_instance_valid(n2):
			items.append(_rec("bar_" + String(id), "酒吧", n2, String(id)))

# 三类: decor装饰自由 / functional功能同步绑定 / story剧情关键默认锁定禁移删
# Hao 2026-12-26: 餐桌+两把餐椅必须能移动(此前锁死报「桌子无法移动」),
# 改功能绑定: 可移/旋转/缩放禁删, 餐椅随桌(FURN_CHILDREN), 进食点/坐姿锚点同步。
# 只剩公寓门洞锁定(出口拓扑)。
const STORY_IDS := ["apt_doorway"]
const FUNCTIONAL_IDS := ["apt_table_dine", "apt_chair_e", "apt_chair_w",
	"apt_sofa", "apt_bed", "apt_stove", "apt_fridge",
	"apt_sink_k", "apt_tv", "apt_wardrobe", "apt_shower", "apt_toilet",
	"apt_sink_bath", "apt_desk", "apt_screen", "apt_keyboard", "apt_pillow",
	"apt_mirror", "apt_lamp_table", "apt_cabinet_bed", "apt_coat", "apt_shoe",
	"bar_coffee_counter", "bar_register_counter",
	"bar_pastry_counter", "bar_table_set", "bar_booth_set",
	"bar_bottle_wall", "bar_drinks_fridge", "bar_sink_counter",
	"bar_pedal_bin", "bar_menu_board"]

func _class_of(id: String) -> String:
	if id in STORY_IDS:
		return "story"
	if id in FUNCTIONAL_IDS:
		return "functional"
	return "decor"

# 中文名: 列表/标题/选中名字牌都用它, 不再只有英文ID(Hao: 不知道点了哪个)
const NAMES := {
	"apt_doorway": "公寓门洞", "apt_shoe": "鞋柜", "apt_coat": "衣帽架",
	"apt_shower": "淋浴间", "apt_sink_bath": "洗手池", "apt_mirror": "镜子",
	"apt_toilet": "马桶", "apt_fridge": "冰箱", "apt_sink_k": "厨房水槽",
	"apt_stove": "灶台", "apt_table_dine": "餐桌", "apt_chair_w": "餐椅(西)",
	"apt_chair_e": "餐椅(东)", "apt_sofa": "沙发", "apt_tv": "电视",
	"apt_desk": "书桌", "apt_screen": "显示器", "apt_keyboard": "键盘",
	"apt_wardrobe": "衣柜", "apt_bed": "床", "apt_pillow": "枕头",
	"apt_cabinet_bed": "床头柜", "apt_lamp_table": "台灯",
	"apt_bag": "行李包", "apt_phone": "座机", "apt_medcab": "药柜",
	"bar_coffee_counter": "咖啡柜台", "bar_register_counter": "收银柜台",
	"bar_pastry_counter": "糕点柜台", "bar_table_set": "酒吧桌椅",
	"bar_booth_set": "卡座", "bar_bottle_wall": "酒瓶墙",
	"bar_drinks_fridge": "饮料冰箱", "bar_sink_counter": "水槽柜台",
	"bar_pedal_bin": "垃圾桶", "bar_menu_board": "菜单板"}

func _name_of(it: Dictionary) -> String:
	var id := String(it["id"])
	if NAMES.has(id):
		return String(NAMES[id])
	if "_copy" in id:
		return _name_of({"id": id.split("_copy")[0]}) + "·副本"
	if bool(it.get("added", false)):
		return "桌子(新增)" if String(it.get("asset", "")) == "table" else "椅子(新增)"
	return id

func _rec(id: String, room: String, n: Node3D, asset: String) -> Dictionary:
	var def: Dictionary = m.furn_defaults.get(id, {})
	return {"id": id, "room": room, "node": n, "asset": asset,
		"cls": _class_of(id), "locked": _class_of(id) == "story",
		"def_pos": def.get("pos", n.position),
		"def_rot": def.get("rot", n.rotation.y),
		"def_scale": def.get("scale", n.scale), "added": false}

func _marker_box(col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 编辑器调试框
	mat.no_depth_test = true  # 框压在家具上也看得见点了哪个
	bm.material = mat
	mi.mesh = bm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _build_marker() -> void:
	# 选中框: 半透明填充+四条亮边, 尺寸/位置按家具实际AABB(_update_marker),
	# 头顶名字牌。旧版1x1方块贴在家具原点(常在角上), 看不出选了哪个。
	marker = Node3D.new()
	add_child(marker)
	marker_fill = _marker_box(Color(1.0, 0.78, 0.20, 0.16))
	marker.add_child(marker_fill)
	for i in 4:
		var e := _marker_box(Color(1.0, 0.82, 0.25, 0.95))
		marker.add_child(e)
		marker_edges.append(e)
	marker_label = Label3D.new()
	marker_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker_label.no_depth_test = true
	marker_label.font_size = 64
	marker_label.pixel_size = 0.0046
	marker_label.modulate = Color(1.0, 0.88, 0.45)
	marker_label.outline_size = 12
	marker_label.outline_modulate = Color(0, 0, 0, 0.9)
	marker.add_child(marker_label)
	# 悬浮预览框(鼠标划过): 细白边, 点击前就知道会选哪个
	hover_marker = Node3D.new()
	add_child(hover_marker)
	for i in 4:
		var e2 := _marker_box(Color(0.92, 0.94, 0.97, 0.55))
		hover_marker.add_child(e2)
		hover_edges.append(e2)
	hover_marker.visible = false

func _node_aabb(n: Node3D) -> AABB:
	# 家具全部网格的世界AABB(GLB原点常在角上, 不能拿原点当中心)
	var out := AABB()
	var first := true
	var stack: Array = [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for c in cur.get_children():
			stack.append(c)
		if cur is MeshInstance3D and (cur as MeshInstance3D).mesh:
			var a: AABB = (cur as MeshInstance3D).global_transform \
				* (cur as MeshInstance3D).get_aabb()
			out = a if first else out.merge(a)
			first = false
	if first:
		out = AABB(n.global_position - Vector3(0.4, 0, 0.4),
			Vector3(0.8, 0.8, 0.8))
	return out

func _frame_to(edges: Array, a: AABB, thick: float) -> void:
	var c := a.get_center()
	var sx := maxf(a.size.x, 0.25) + 0.10
	var sz := maxf(a.size.z, 0.25) + 0.10
	var y := 0.04
	var defs := [
		[Vector3(c.x, y, c.z - sz / 2.0), Vector3(sx, 0.05, thick)],
		[Vector3(c.x, y, c.z + sz / 2.0), Vector3(sx, 0.05, thick)],
		[Vector3(c.x - sx / 2.0, y, c.z), Vector3(thick, 0.05, sz)],
		[Vector3(c.x + sx / 2.0, y, c.z), Vector3(thick, 0.05, sz)]]
	for i in 4:
		var e := edges[i] as MeshInstance3D
		e.global_position = defs[i][0]
		e.scale = defs[i][1]

func _btn(parent: Control, text: String, fn: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 22)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 11)
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func _set_dirty(v: bool) -> void:
	dirty = v
	if save_btn:
		save_btn.text = "💾 保存 ●未保存" if v else "💾 保存"

func save_all() -> bool:
	# 一键保存: 草稿+应用正式一步到位。冲突(堵通道/重叠)只警告不拦截:
	# Hao 2026-12-26真机「怎么没保存」——旧版冲突时只存草稿, 重启只读
	# 正式文件, 布局回原样像没保存。保存必须固定, 摆哪由他定。
	var conflict := validate()
	save_draft()
	if apply_formal():
		_set_dirty(false)
		if save_btn:
			save_btn.text = "💾 已保存 ✓"
		_status("已保存并固定(重启/读档都是这个布局)" \
			+ ("" if conflict == "" else " 提醒: " + conflict))
		return true
	_status("保存失败: 写文件出错")
	return false

func close_editor() -> void:
	if dirty:
		save_all()  # 退出=保存固定, 不再只存草稿(重启不读草稿=像没保存)
	m._furn_editor_toggle(false)

func _build_ui() -> void:
	# 面板必须完整落在768x329视口内(Hao 2026-12-26真机: 旧面板内容超高,
	# 底部「退出」被挤出屏幕且触屏无F9, 无法关闭)。紧凑字号/行高+右上常驻关闭。
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.position = Vector2(-328, 2)
	panel.size = Vector2(324, 325)
	panel.custom_minimum_size = Vector2(324, 325)
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.03, 0.03, 0.05, 0.92)
	ps.border_color = Color(0.55, 0.58, 0.65, 0.8)
	ps.set_border_width_all(1)
	ps.set_corner_radius_all(4)
	ps.content_margin_left = 6; ps.content_margin_right = 6
	ps.content_margin_top = 5; ps.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", ps)
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	panel.add_child(vb)
	var title_row := HBoxContainer.new()
	vb.add_child(title_row)
	title_lab = Label.new()
	title_lab.text = "家具摆放编辑(开发者)"
	title_lab.add_theme_font_size_override("font_size", 12)
	title_lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lab.clip_text = true
	title_row.add_child(title_lab)
	close_btn = _btn(title_row, "✕ 关闭编辑", func() -> void: close_editor())
	close_btn.custom_minimum_size = Vector2(78, 22)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_btn.add_theme_color_override("font_color", Color(1.0, 0.72, 0.62))
	list_box = ItemList.new()
	list_box.custom_minimum_size = Vector2(300, 24)
	list_box.add_theme_font_size_override("font_size", 11)
	list_box.item_selected.connect(func(i: int) -> void: _select(i))
	vb.add_child(list_box)
	for key in ["x", "y", "z", "rot", "scale"]:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 4)
		var lab := Label.new()
		lab.text = {"x": "X", "y": "Y高度", "z": "Z深度",
			"rot": "旋转°", "scale": "缩放"}[key]
		lab.custom_minimum_size = Vector2(52, 0)
		lab.add_theme_font_size_override("font_size", 11)
		hb.add_child(lab)
		var sp := SpinBox.new()
		sp.min_value = -1000.0
		sp.max_value = 1000.0
		sp.step = 0.05 if key != "rot" else 5.0
		sp.custom_minimum_size = Vector2(170, 18)
		var sps := StyleBoxFlat.new()
		sps.bg_color = Color(0.08, 0.08, 0.10, 0.95)
		sps.set_corner_radius_all(3)
		sps.content_margin_left = 6; sps.content_margin_right = 6
		sps.content_margin_top = 1; sps.content_margin_bottom = 1
		sp.add_theme_stylebox_override("normal", sps)
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.add_theme_font_size_override("font_size", 11)
		sp.get_line_edit().add_theme_font_size_override("font_size", 11)
		sp.get_line_edit().custom_minimum_size = Vector2(0, 18)
		sp.value_changed.connect(func(_v: float) -> void: _apply_spins())
		hb.add_child(sp)
		vb.add_child(hb)
		spins[key] = sp
	var row1 := HBoxContainer.new()
	vb.add_child(row1)
	_btn(row1, "复制", func() -> void: duplicate_sel())
	_btn(row1, "删除", func() -> void: delete_sel())
	_btn(row1, "添加椅子", func() -> void: add_furniture("chair"))
	_btn(row1, "添加桌子", func() -> void: add_furniture("table"))
	var row2 := HBoxContainer.new()
	vb.add_child(row2)
	_btn(row2, "撤销", func() -> void: undo())
	undo_all_btn = _btn(row2, "撤销全部", func() -> void: undo_all())
	undo_all_btn.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
	_btn(row2, "重做", func() -> void: redo())
	_btn(row2, "俯视/原视角", func() -> void: toggle_top())
	var row3 := HBoxContainer.new()
	vb.add_child(row3)
	_btn(row3, "💾 保存布局", func() -> void: save_all())
	_btn(row3, "恢复默认", func() -> void: reset_default())
	# 底部大按钮(Hao 2026-12-26: 没有保存和退出编辑): 保存=草稿+应用正式
	# 一步到位; 退出编辑常驻底行, 有未保存改动时自动存草稿再退。
	var row4 := HBoxContainer.new()
	vb.add_child(row4)
	save_btn = _btn(row4, "💾 保存", func() -> void: save_all())
	save_btn.custom_minimum_size = Vector2(0, 28)
	save_btn.add_theme_font_size_override("font_size", 13)
	save_btn.add_theme_color_override("font_color", Color(0.65, 1.0, 0.72))
	exit_btn = _btn(row4, "✕ 退出编辑", func() -> void: close_editor())
	exit_btn.custom_minimum_size = Vector2(0, 28)
	exit_btn.add_theme_font_size_override("font_size", 13)
	exit_btn.add_theme_color_override("font_color", Color(1.0, 0.72, 0.62))
	status_lab = Label.new()
	status_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_lab.add_theme_font_size_override("font_size", 10)
	status_lab.custom_minimum_size = Vector2(0, 22)
	status_lab.add_theme_color_override("font_color", Color(0.85, 0.87, 0.90))
	vb.add_child(status_lab)

func _status(t: String) -> void:
	if status_lab:
		status_lab.text = t

func _refresh_list() -> void:
	list_box.clear()
	for it in items:
		list_box.add_item("%s · %s" % [it["room"], _name_of(it)])
	if sel >= 0 and sel < items.size():
		list_box.select(sel)

func _select(i: int) -> void:
	if i < 0 or i >= items.size():
		return
	sel = i
	var n: Node3D = items[sel]["node"]
	_set_spin("x", n.position.x)
	_set_spin("y", n.position.y)
	_set_spin("z", n.position.z)
	_set_spin("rot", rad_to_deg(n.rotation.y))
	_set_spin("scale", n.scale.y)
	for key in spins:
		(spins[key] as SpinBox).editable = not bool(items[sel].get("locked", false))
	title_lab.text = "已选: " + _name_of(items[sel])
	if list_box and list_box.item_count > sel:
		list_box.select(sel)
		list_box.ensure_current_is_visible()
	_update_marker()
	if bool(items[sel].get("locked", false)):
		_status("已选「%s」: 锁定禁移删(出口)" % _name_of(items[sel]))
	else:
		_status("已选「%s」: 直接拖动移动, 或改下面数字; 改完点底部💾保存" \
			% _name_of(items[sel]))

func _set_spin(key: String, v: float) -> void:
	(spins[key] as SpinBox).set_value_no_signal(v)

func _snapshot() -> String:
	return JSON.stringify(serialize())

func _push_undo() -> void:
	_set_dirty(true)
	undo_stack.append(_snapshot())
	if undo_stack.size() > 60:
		undo_stack.pop_front()
	redo_stack.clear()

func _apply_spins() -> void:
	if sel < 0:
		return
	if bool(items[sel].get("locked", false)):
		_status("「%s」已锁定, 禁止变换" % _name_of(items[sel]))
		_select(sel)  # 数字框回滚到实体值, 不先写后判(P0-1验收)
		return
	_push_undo()
	var n: Node3D = items[sel]["node"]
	var old := n.position
	n.position = Vector3(float(spins["x"].value), float(spins["y"].value),
		float(spins["z"].value))
	n.rotation.y = deg_to_rad(float(spins["rot"].value))
	var sc := float(spins["scale"].value)
	if String(items[sel].get("cls", "decor")) == "functional":
		var def_sc: float = (items[sel]["def_scale"] as Vector3).y
		sc = clampf(sc, def_sc * 0.8, def_sc * 1.25)  # 功能家具禁过度缩放
		_set_spin("scale", sc)
	if sc > 0.05:
		var ratio := sc / maxf(n.scale.y, 0.001)
		n.scale = n.scale * ratio
	m._furn_sync_item(items[sel], n.position - old)
	_update_marker()

func move_sel_to(pos: Vector3, record := true) -> void:
	if sel < 0:
		return
	if bool(items[sel].get("locked", false)):
		_status("「%s」已锁定, 禁止移动" % _name_of(items[sel]))
		return
	if record:
		_push_undo()
	var n: Node3D = items[sel]["node"]
	var old := n.position
	n.position = pos
	m._furn_sync_item(items[sel], pos - old)
	_select(sel)

func duplicate_sel() -> void:
	if sel < 0:
		return
	_push_undo()
	var src: Dictionary = items[sel]
	var n: Node3D = (src["node"] as Node3D).duplicate()
	n.position += Vector3(0.8, 0, 0.35)
	(src["node"] as Node3D).get_parent().add_child(n)
	add_counter += 1
	var rec := _rec(String(src["id"]) + "_copy" + str(add_counter),
		String(src["room"]), n, String(src["asset"]))
	rec["added"] = true
	rec["cls"] = "decor"  # 复制不复制剧情事件ID/功能绑定, 副本为纯装饰
	rec["locked"] = false
	items.append(rec)
	_refresh_list()
	_select(items.size() - 1)
	_status("已复制(新稳定ID, 不复制剧情事件)")

func delete_sel() -> void:
	if sel < 0:
		return
	if String(items[sel].get("cls", "decor")) != "decor":
		_status("「%s」是功能家具禁止删除(可移动), 删除会禁用对应交互" % _name_of(items[sel]))
		return
	_push_undo()
	var rec: Dictionary = items[sel]
	(rec["node"] as Node3D).visible = false
	rec["deleted"] = true
	_status("已删除「%s」(撤销可恢复)" % _name_of(rec))

func add_furniture(asset: String) -> void:
	# 添加已有家具: 公寓用 assets_p0, 酒吧用 bar models
	_push_undo()
	var in_bar: bool = m.hero_level == 5
	var inst: Node3D
	if in_bar:
		inst = m._glb_instance("res://nightingale_interiors_v1/01_BAR/models/table_set.glb")
		inst.position = Vector3(m.BAR_X + 3.2, 0, -1.2)
		inst.rotation.y = PI
		m.bar_root.add_child(inst)
	else:
		inst = m._furn(m.apt_root, asset, 6.0, 0.35, 1.6, PI / 2.0)
	add_counter += 1
	var rec := _rec(("bar_add" if in_bar else "apt_add") + str(add_counter),
		"酒吧" if in_bar else "公寓", inst, asset)
	rec["added"] = true
	items.append(rec)
	_refresh_list()
	_select(items.size() - 1)
	_status("已添加已有家具: " + asset)

func undo() -> void:
	if undo_stack.is_empty():
		return
	redo_stack.append(_snapshot())
	restore(undo_stack.pop_back())
	_set_dirty(_snapshot() != session_baseline)
	_status("撤销")

func redo() -> void:
	if redo_stack.is_empty():
		return
	undo_stack.append(_snapshot())
	restore(redo_stack.pop_back())
	_set_dirty(true)
	_status("重做")

func mark_session_baseline() -> void:
	# main在草稿恢复后重标: 基线=用户点开编辑时看到的布局
	session_baseline = _snapshot()
	baseline_draft_exists = FileAccess.file_exists(DRAFT)
	baseline_draft = FileAccess.get_file_as_string(DRAFT) \
		if baseline_draft_exists else ""
	baseline_applied_exists = FileAccess.file_exists(APPLIED)
	baseline_applied = FileAccess.get_file_as_string(APPLIED) \
		if baseline_applied_exists else ""
	undo_stack.clear()
	redo_stack.clear()

func _restore_file(path: String, existed: bool, content: String) -> void:
	var key := WEB_DRAFT_KEY if path == DRAFT else WEB_APPLIED_KEY
	if existed:
		_write_file(path, content)
		_web_store(key, content)
	else:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		_web_clear(key)

func undo_all() -> void:
	# 撤销点开编辑后的全部动作: 移动/旋转/缩放/复制/添加/删除/恢复默认,
	# 以及本次保存草稿/确认应用写下的文件, 一并回到打开时状态。
	if session_baseline == "":
		mark_session_baseline()
		_status("本次编辑无改动")
		return
	var cur := _snapshot()
	var files_same := FileAccess.file_exists(DRAFT) == baseline_draft_exists \
		and FileAccess.file_exists(APPLIED) == baseline_applied_exists \
		and (not baseline_draft_exists
			or FileAccess.get_file_as_string(DRAFT) == baseline_draft) \
		and (not baseline_applied_exists
			or FileAccess.get_file_as_string(APPLIED) == baseline_applied)
	if cur == session_baseline and files_same:
		_status("本次编辑无改动, 无需撤销全部")
		return
	redo_stack = [cur]  # 误按可「重做」整体找回
	undo_stack.clear()
	restore(session_baseline)
	_restore_file(DRAFT, baseline_draft_exists, baseline_draft)
	_restore_file(APPLIED, baseline_applied_exists, baseline_applied)
	_set_dirty(false)
	_status("已撤销本次编辑全部动作(重做可整体恢复)")

func toggle_top() -> void:
	top_view = not top_view
	m.furn_top_view = top_view
	_status("俯视: 地面/墙面深度明确" if top_view else "原游戏视角")

func serialize() -> Dictionary:
	var out := {"version": 2, "items": {}}  # v2=厨房扩房后坐标系
	for it in items:
		var n: Node3D = it["node"]
		out["items"][it["id"]] = {
			"room": it["room"], "asset": it["asset"],
			"added": bool(it.get("added", false)), "cls": String(it.get("cls", "decor")),
			"deleted": bool(it.get("deleted", false)),
			"pos": [n.position.x, n.position.y, n.position.z],
			"rot_y": n.rotation.y,
			"scale": [n.scale.x, n.scale.y, n.scale.z]}
	return out

func restore(json_text: String) -> void:
	var data = JSON.parse_string(json_text)
	if not (data is Dictionary):
		return
	apply_data(data)

func apply_data(data: Dictionary) -> void:
	var saved: Dictionary = data.get("items", {})
	# v1->v2迁移(2026-12-26厨房扩房): 旧布局公寓东侧(x>=106.6)整体+1.2,
	# 餐桌/餐椅默认再东移0.6——旧保存位置按新房间等比落位, 不回原样不穿墙。
	if int(data.get("version", 1)) < 2:
		for id in saved:
			var sv: Dictionary = saved[id]
			if String(sv.get("room", "")) != "公寓":
				continue
			var pp: Array = sv["pos"]
			if float(pp[0]) >= m.APT_X + 6.6:
				pp[0] = float(pp[0]) + 1.2
			if String(id) in ["apt_table_dine", "apt_chair_w", "apt_chair_e"]:
				pp[0] = float(pp[0]) + 0.6
			sv["pos"] = pp
	# 撤销复制/添加: 快照里不存在的新增实体必须移除, 不残留可见副本
	for i in range(items.size() - 1, -1, -1):
		var it0: Dictionary = items[i]
		if bool(it0.get("added", false)) and not saved.has(it0["id"]):
			(it0["node"] as Node3D).visible = false
			(it0["node"] as Node3D).queue_free()
			items.remove_at(i)
	if sel >= items.size():
		sel = items.size() - 1
	for it in items:
		if not saved.has(it["id"]):
			continue
		var s: Dictionary = saved[it["id"]]
		if bool(it.get("locked", false)):
			continue  # JSON恢复同样验证锁定: 剧情家具不接受外部变换
		var n: Node3D = it["node"]
		var old := n.position
		var p: Array = s["pos"]
		n.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		n.rotation.y = float(s["rot_y"])
		var sc: Array = s["scale"]
		n.scale = Vector3(float(sc[0]), float(sc[1]), float(sc[2]))
		n.visible = not bool(s.get("deleted", false))
		it["deleted"] = bool(s.get("deleted", false))
		m._furn_sync_item(it, n.position - old)
	# 草稿中新增家具重开恢复(按asset重建)
	for id in saved:
		var exists := false
		for it in items:
			if it["id"] == id:
				exists = true
		if exists:
			continue
		var s2: Dictionary = saved[id]
		if not bool(s2.get("added", false)):
			continue
		var in_bar := String(s2["room"]) == "酒吧"
		var inst: Node3D
		if in_bar:
			inst = m._glb_instance("res://nightingale_interiors_v1/01_BAR/models/table_set.glb")
			m.bar_root.add_child(inst)
		else:
			inst = m._furn(m.apt_root, String(s2["asset"]), 6.0, 0.35, 1.6, PI / 2.0)
		var p2: Array = s2["pos"]
		inst.position = Vector3(float(p2[0]), float(p2[1]), float(p2[2]))
		inst.rotation.y = float(s2["rot_y"])
		var sc2: Array = s2["scale"]
		inst.scale = Vector3(float(sc2[0]), float(sc2[1]), float(sc2[2]))
		inst.visible = not bool(s2.get("deleted", false))
		var rec := _rec(String(id), String(s2["room"]), inst, String(s2["asset"]))
		rec["added"] = true
		rec["deleted"] = bool(s2.get("deleted", false))
		items.append(rec)
	_refresh_list()
	if sel >= 0 and sel < items.size():
		_select(sel)

# 网页版 user:// 靠 IndexedDB 异步落盘, 关页太快会丢(Hao真机没保存
# 嫌疑之一); 同步镜像一份到 localStorage, 启动文件缺失时回退读取。
const WEB_DRAFT_KEY := "nightingale_furn_draft"
const WEB_APPLIED_KEY := "nightingale_furn_applied"

func _web_store(key: String, content: String) -> void:
	if OS.has_feature("web"):
		var ls = JavaScriptBridge.get_interface("localStorage")
		if ls:
			ls.setItem(key, content)

func _web_load(key: String) -> String:
	if OS.has_feature("web"):
		var ls = JavaScriptBridge.get_interface("localStorage")
		if ls:
			var v = ls.getItem(key)
			if v != null:
				return String(v)
	return ""

func _web_clear(key: String) -> void:
	if OS.has_feature("web"):
		var ls = JavaScriptBridge.get_interface("localStorage")
		if ls:
			ls.removeItem(key)

func _write_file(path: String, content: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(content)
	f.flush()
	f.close()
	return true

func save_draft() -> bool:
	var content := JSON.stringify(serialize(), "\t")
	if not _write_file(DRAFT, content):
		return false
	_web_store(WEB_DRAFT_KEY, content)
	return true

func load_draft() -> bool:
	var content := FileAccess.get_file_as_string(DRAFT) \
		if FileAccess.file_exists(DRAFT) else _web_load(WEB_DRAFT_KEY)
	if content == "":
		return false
	restore(content)
	return true

func validate() -> String:
	# 冲突提示禁应用: 功能家具堵通道/出界/重叠
	for it in items:
		if bool(it.get("deleted", false)):
			continue
		var n: Node3D = it["node"]
		if String(it["room"]) == "公寓":
			var lx: float = n.position.x - m.APT_X
			if lx < -0.5 or lx > 21.7 or n.position.z > 1.05:  # 扩房后东界21.5
				return "冲突: %s 出界或堵通行带(z>1.05)" % it["id"]
		else:
			var bx: float = n.position.x - m.BAR_X
			if bx < 0.3 or bx > 9.7 or n.position.z < -4.9 or n.position.z > -0.2:
				return "冲突: %s 出酒吧范围或堵通道" % it["id"]
	for i in items.size():
		for j in range(i + 1, items.size()):
			var a: Dictionary = items[i]
			var b: Dictionary = items[j]
			if a["room"] != b["room"] or bool(a.get("deleted", false)) \
					or bool(b.get("deleted", false)):
				continue
			if String(a.get("cls", "")) == "decor" and String(b.get("cls", "")) == "decor":
				continue
			var pa: Vector3 = (a["node"] as Node3D).position
			var pb: Vector3 = (b["node"] as Node3D).position
			var pair := String(a["id"]) + "|" + String(b["id"])
			if pair in ["apt_sink_bath|apt_mirror", "apt_screen|apt_keyboard",
					"apt_bed|apt_pillow", "apt_lamp_table|apt_cabinet_bed"]:
				continue
			var da: Vector3 = a["def_pos"]
			var db: Vector3 = b["def_pos"]
			if absf(da.x - db.x) < 0.18 and absf(da.z - db.z) < 0.18:
				continue  # 默认布局本就相邻(床头柜/台灯等), 非编辑冲突
			if absf(pa.x - pb.x) < 0.18 and absf(pa.z - pb.z) < 0.18:
				return "冲突: %s 与 %s 重叠" % [a["id"], b["id"]]
	return ""

func apply_formal() -> bool:
	# 冲突只在 save_all 里警告, 不拦截保存(Hao: 保存了要固定)
	var content := JSON.stringify(serialize(), "\t")
	if not _write_file(APPLIED, content):
		return false
	_web_store(WEB_APPLIED_KEY, content)
	return true

func reset_default() -> void:
	_push_undo()
	for it in items:
		var n: Node3D = it["node"]
		var old := n.position
		n.position = it["def_pos"]
		n.rotation.y = float(it["def_rot"])
		n.scale = it["def_scale"]
		n.visible = not bool(it.get("added", false))
		it["deleted"] = bool(it.get("added", false))
		m._furn_sync_item(it, n.position - old)
	save_draft()  # 默认布局写成已保存布局, 重启也是默认(删文件会被草稿回退复活)
	apply_formal()
	_set_dirty(false)
	if sel >= 0:
		_select(sel)
	_status("已恢复默认布局")

func _update_marker() -> void:
	if sel < 0 or not marker:
		return
	var n: Node3D = items[sel]["node"]
	var a := _node_aabb(n)
	var c := a.get_center()
	marker.visible = true
	marker_fill.global_position = Vector3(c.x, 0.03, c.z)
	marker_fill.scale = Vector3(maxf(a.size.x, 0.25) + 0.10, 0.04,
		maxf(a.size.z, 0.25) + 0.10)
	_frame_to(marker_edges, a, 0.055)
	marker_label.global_position = Vector3(c.x,
		a.position.y + a.size.y + 0.28, c.z)
	marker_label.text = "▼ " + _name_of(items[sel])

func _update_hover() -> void:
	if hover_i < 0 or hover_i == sel or hover_i >= items.size():
		hover_marker.visible = false
		return
	hover_marker.visible = true
	_frame_to(hover_edges, _node_aabb(items[hover_i]["node"]), 0.035)

func _input(event: InputEvent) -> void:
	# Esc关闭(触屏走右上✕按钮, F9由main处理)
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_ESCAPE:
		close_editor()
		get_viewport().set_input_as_handled()

func _press_at(screen: Vector2) -> void:
	if screen.x > get_viewport().get_visible_rect().size.x - 340:
		return  # 面板区不拖
	var hit := _pick_at(screen)
	if hit < 0:
		_status("没点到家具: 点家具本体选中(划过有白框预览)")
		return
	_select(hit)
	list_box.select(hit)
	list_box.ensure_current_is_visible()
	if bool(items[sel].get("locked", false)):
		_status("已选「%s」: 锁定禁移删(出口)" % _name_of(items[sel]))
		return
	dragging = true
	_push_undo()
	drag_off = (items[sel]["node"] as Node3D).position - _ground_point(screen)

func _drag_to(screen: Vector2) -> void:
	if not dragging or sel < 0:
		return
	var gp := _ground_point(screen) + drag_off
	var n: Node3D = items[sel]["node"]
	move_sel_to(Vector3(gp.x, n.position.y, gp.z), false)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_at(event.position)
		else:
			dragging = false
	elif event is InputEventMouseMotion:
		if dragging:
			_drag_to(event.position)
		elif event.position.x <= get_viewport().get_visible_rect().size.x - 340:
			hover_i = _pick_at(event.position)  # 悬浮白框预览会选哪个
			_update_hover()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_press_at(event.position)
		else:
			dragging = false
	elif event is InputEventScreenDrag:
		_drag_to(event.position)

func _ground_point(screen: Vector2) -> Vector3:
	var cam: Camera3D = m.cam
	var from := cam.project_ray_origin(screen)
	var dir := cam.project_ray_normal(screen)
	if absf(dir.y) < 0.001:
		return from
	var t := -from.y / dir.y
	return from + dir * t

func _ray_aabb_t(origin: Vector3, dir: Vector3, a: AABB) -> float:
	var tmin := 0.0
	var tmax := INF
	for ax in 3:
		var o: float = origin[ax]
		var d: float = dir[ax]
		var lo: float = a.position[ax]
		var hi: float = lo + a.size[ax]
		if absf(d) < 0.00001:
			if o < lo or o > hi:
				return -1.0
		else:
			var t1 := (lo - o) / d
			var t2 := (hi - o) / d
			tmin = maxf(tmin, minf(t1, t2))
			tmax = minf(tmax, maxf(t1, t2))
			if tmin > tmax:
				return -1.0
	return tmin

func _pick_at(screen: Vector2) -> int:
	# 射线打家具实际AABB, 最近命中优先(Hao: 点选不直观; 旧版按原点距离90px,
	# 且能选中另一房间看不见的家具, 餐桌中心会被后面的灶台抢选)。
	# 射线没打中时退到投影矩形包含/中心近距, 小家具好点。
	var origin: Vector3 = m.cam.project_ray_origin(screen)
	var dir: Vector3 = m.cam.project_ray_normal(screen)
	var best := -1
	var best_t := INF
	var near_i := -1
	var near_d := 48.0
	for i in items.size():
		var n: Node3D = items[i]["node"]
		if not n.is_visible_in_tree() or bool(items[i].get("deleted", false)):
			continue
		var a := _node_aabb(n)
		var t := _ray_aabb_t(origin, dir, a.grow(0.03))
		if t >= 0.0 and t < best_t:
			best_t = t
			best = i
		if m.cam.is_position_behind(a.get_center()):
			continue
		var d: float = m.cam.unproject_position(a.get_center()).distance_to(screen)
		if d < near_d:
			near_d = d
			near_i = i
	return best if best >= 0 else near_i

func _pick(screen: Vector2) -> void:
	var hit := _pick_at(screen)
	if hit >= 0:
		_select(hit)
		list_box.select(hit)
