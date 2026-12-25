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
var marker: MeshInstance3D
var add_counter := 0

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
	_status("编辑模式: 点选/列表选家具, 拖动移动, F9退出")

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
const STORY_IDS := ["apt_table_dine", "apt_chair_e", "apt_chair_w", "apt_doorway"]
const FUNCTIONAL_IDS := ["apt_sofa", "apt_bed", "apt_stove", "apt_fridge",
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

func _rec(id: String, room: String, n: Node3D, asset: String) -> Dictionary:
	var def: Dictionary = m.furn_defaults.get(id, {})
	return {"id": id, "room": room, "node": n, "asset": asset,
		"cls": _class_of(id), "locked": _class_of(id) == "story",
		"def_pos": def.get("pos", n.position),
		"def_rot": def.get("rot", n.rotation.y),
		"def_scale": def.get("scale", n.scale), "added": false}

func _build_marker() -> void:
	marker = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 0.04, 1.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.25, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 编辑器调试框
	bm.material = mat
	marker.mesh = bm
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)

func _btn(parent: Control, text: String, fn: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func _build_ui() -> void:
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel.position = Vector2(-330, -162)  # 适配768x329视口, 旧640高面板上下溢出看不见标题
	panel.custom_minimum_size = Vector2(320, 324)
	add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	title_lab = Label.new()
	title_lab.text = "家具摆放编辑(开发者)"
	vb.add_child(title_lab)
	list_box = ItemList.new()
	list_box.custom_minimum_size = Vector2(300, 44)
	list_box.item_selected.connect(func(i: int) -> void: _select(i))
	vb.add_child(list_box)
	for key in ["x", "y", "z", "rot", "scale"]:
		var hb := HBoxContainer.new()
		var lab := Label.new()
		lab.text = {"x": "X", "y": "Y高度", "z": "Z深度",
			"rot": "旋转°", "scale": "缩放"}[key]
		lab.custom_minimum_size = Vector2(70, 0)
		hb.add_child(lab)
		var sp := SpinBox.new()
		sp.min_value = -1000.0
		sp.max_value = 1000.0
		sp.step = 0.05 if key != "rot" else 5.0
		sp.custom_minimum_size = Vector2(150, 0)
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
	_btn(row2, "重做", func() -> void: redo())
	_btn(row2, "俯视/原视角", func() -> void: toggle_top())
	var row3 := HBoxContainer.new()
	vb.add_child(row3)
	_btn(row3, "保存草稿", func() -> void: save_draft())
	_btn(row3, "确认应用", func() -> void: apply_formal())
	_btn(row3, "恢复默认", func() -> void: reset_default())
	_btn(row3, "退出(F9)", func() -> void: m._furn_editor_toggle(false))
	status_lab = Label.new()
	status_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(status_lab)

func _status(t: String) -> void:
	if status_lab:
		status_lab.text = t

func _refresh_list() -> void:
	list_box.clear()
	for it in items:
		list_box.add_item("%s · %s" % [it["room"], it["id"]])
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
	title_lab.text = "编辑: " + String(items[sel]["id"])
	_update_marker()
	_status("类别:%s%s 碰撞/交互/站位/坐姿锚点随变换同步" % [
		{"decor": "装饰自由", "functional": "功能绑定", "story": "剧情锁定"}[String(items[sel].get("cls", "decor"))],
		" 已锁定禁移删" if bool(items[sel].get("locked", false)) else ""])

func _set_spin(key: String, v: float) -> void:
	(spins[key] as SpinBox).set_value_no_signal(v)

func _snapshot() -> String:
	return JSON.stringify(serialize())

func _push_undo() -> void:
	undo_stack.append(_snapshot())
	if undo_stack.size() > 60:
		undo_stack.pop_front()
	redo_stack.clear()

func _apply_spins() -> void:
	if sel < 0:
		return
	if bool(items[sel].get("locked", false)):
		_status("剧情关键家具已锁定, 禁止变换: " + String(items[sel]["id"]))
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
		_status("剧情关键家具已锁定, 禁止移动: " + String(items[sel]["id"]))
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
		_status("功能/剧情家具禁止删除(删除会禁用对应交互): " + String(items[sel]["id"]))
		return
	_push_undo()
	var rec: Dictionary = items[sel]
	(rec["node"] as Node3D).visible = false
	rec["deleted"] = true
	_status("已删除(隐藏, 撤销可恢复): " + String(rec["id"]))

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
	_status("撤销")

func redo() -> void:
	if redo_stack.is_empty():
		return
	undo_stack.append(_snapshot())
	restore(redo_stack.pop_back())
	_status("重做")

func toggle_top() -> void:
	top_view = not top_view
	m.furn_top_view = top_view
	_status("俯视: 地面/墙面深度明确" if top_view else "原游戏视角")

func serialize() -> Dictionary:
	var out := {"version": 1, "items": {}}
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

func save_draft() -> bool:
	var f := FileAccess.open(DRAFT, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(serialize(), "\t"))
	_status("草稿已保存(重开保留, 未应用正式)")
	return true

func load_draft() -> bool:
	if not FileAccess.file_exists(DRAFT):
		return false
	restore(FileAccess.get_file_as_string(DRAFT))
	_status("草稿已恢复")
	return true

func validate() -> String:
	# 冲突提示禁应用: 功能家具堵通道/出界/重叠
	for it in items:
		if bool(it.get("deleted", false)):
			continue
		var n: Node3D = it["node"]
		if String(it["room"]) == "公寓":
			var lx: float = n.position.x - m.APT_X
			if lx < -0.5 or lx > 20.5 or n.position.z > 1.05:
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
	var conflict := validate()
	if conflict != "":
		_status(conflict + " — 禁止应用正式")
		return false
	var f := FileAccess.open(APPLIED, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(serialize(), "\t"))
	_status("已确认应用正式(下次启动加载)")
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
	if FileAccess.file_exists(APPLIED):
		DirAccess.remove_absolute(APPLIED)
	if sel >= 0:
		_select(sel)
	_status("已恢复默认布局")

func _update_marker() -> void:
	if sel < 0 or not marker:
		return
	var n: Node3D = items[sel]["node"]
	marker.position = Vector3(n.position.x, 0.03, n.position.z)
	marker.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.position.x > get_viewport().get_visible_rect().size.x - 340:
			return  # 面板区不拖
		if event.pressed:
			_pick(event.position)
			if sel >= 0:
				dragging = true
				_push_undo()
				var gp := _ground_point(event.position)
				drag_off = (items[sel]["node"] as Node3D).position - gp
		else:
			dragging = false
	if event is InputEventMouseMotion and dragging and sel >= 0:
		var gp2 := _ground_point(event.position) + drag_off
		var n: Node3D = items[sel]["node"]
		move_sel_to(Vector3(gp2.x, n.position.y, gp2.z), false)

func _ground_point(screen: Vector2) -> Vector3:
	var cam: Camera3D = m.cam
	var from := cam.project_ray_origin(screen)
	var dir := cam.project_ray_normal(screen)
	if absf(dir.y) < 0.001:
		return from
	var t := -from.y / dir.y
	return from + dir * t

func _pick(screen: Vector2) -> void:
	var best := -1
	var best_d := 90.0
	for i in items.size():
		var n: Node3D = items[i]["node"]
		if not n.visible:
			continue
		var sp: Vector2 = m.cam.unproject_position(n.position + Vector3(0, 0.6, 0))
		var d := sp.distance_to(screen)
		if d < best_d:
			best_d = d
			best = i
	if best >= 0:
		_select(best)
		list_box.select(best)
