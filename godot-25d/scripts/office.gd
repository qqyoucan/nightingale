extends Node3D
# P2-2A 办公楼灰盒（docs/14）：独立脚本，main.gd 只委托。
# level=4, OFF_X=200, OFF_W=34, 楼层 B1-3.4/1F0/2F+3.4/3F+6.8。
# 现状: 灰盒+B1/1F/2F/3F环境已装配, C2固定遭遇战(B01-E01)已布怪可打;
# C3: E02负责人常服实体/谈判确认后变身开战/终局断臂/消防逃离已接(main.gd剧情播放器)。

var m: Node  # main.gd
var root: Node3D
var street_door: Node3D
var gates := {}  # id -> {floor,x,open,leaf}
var evidence := {}  # 调查点 id -> true
var keycard := false
var visited := {}  # floor -> true
var floor_roots: Array = []  # 每层根节点(非当前层压暗遮蔽)
var floor_lights: Array = []  # 每层 [{light,energy}]
var dim_quads: Array = []
var boss_spr: Sprite3D  # C3负责人常服实体(3F办公室X17.5)
var boss_blob: MeshInstance3D
var receptionist: Sprite3D  # 1F MEDITECH接待员64PNG专属帧(Hao供包G, 归档assets-reception-v1)
var receptionist_blob: MeshInstance3D
var rec_act := "idle"
var rec_t := 0.0
var rec_phase := 0.0
var rec_one_shot := ""
var rec_one_shot_t := 0.0
var props_2f: Node3D  # P2-2B2 2F施工包实例(12GLB/13装配/6证据预留Marker)
var props_3f: Node3D  # P2-2B3 3F施工包实例(11GLB/13装配)
var stair_active := false  # 走楼梯过渡中(真实走梯, 非白点传送)
var stair_pts: Array = []  # Vector3(局部x, 脚高y, z) 路点
var stair_i := 0
var stair_from := 0
var stair_to := 0
var stair_say: Array = []
var stair_path_len := 0.0  # 本次走梯累计路程(验收断言)
var stair_max_rise := 0.0
var slab_openings := {}  # floor -> [x0,x1] 楼板开口(梯段上方)
var demo_t := 0.0
var demo_step := 0
var demo_frame := 0
var test_done := false

const FLOOR_TINT := [
	Color(0.16, 0.17, 0.19), Color(0.32, 0.30, 0.27),
	Color(0.13, 0.20, 0.21), Color(0.24, 0.20, 0.17)]
const FLOOR_SIGN := ["B1 車庫 · 收貨區", "1F 大堂", "2F 義體製造", "3F 檔案 · 管理層"]

func setup(main_node: Node) -> void:
	m = main_node

func _lx(x: float) -> float:
	return m.OFF_X + x

func _fy(f: int) -> float:
	return m.OFF_FLOOR_Y[f]

func _label(parent: Node, pos: Vector3, text: String, size := 96,
		col := Color(0.85, 0.88, 0.90)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0035
	l.modulate = col
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.position = pos
	l.no_depth_test = false
	parent.add_child(l)
	return l

func _sign(parent: Node, x: float, y: float, text: String,
		col: Color, w := 2.2) -> void:
	# 墙上标识(Hao 2026-12-25): 贴后墙薄牌, 深色金属底+蚀刻字, 无悬浮灰底板/无自发光
	m.box(parent, Vector3(_lx(x), y, -3.57), Vector3(w, 0.34, 0.045),
		m.mat_color(Color(0.13, 0.14, 0.16), 0.45, 0.55))
	m.box(parent, Vector3(_lx(x) - w * 0.5 + 0.09, y, -3.54),
		Vector3(0.07, 0.26, 0.02), m.mat_color(col, 0.5, 0.3))
	_label(parent, Vector3(_lx(x) + 0.08, y, -3.53), text, 78,
		Color(0.86, 0.88, 0.90))

func _partition(parent: Node, f: int, x: float, col: Color) -> void:
	# 分区隔墙（后侧）+ 门洞框；通行带在前侧 z=0.2，门禁阻挡另计
	var y := _fy(f)
	m.box(parent, Vector3(_lx(x), y + 1.7, -2.6), Vector3(0.18, 3.4, 2.0),
		m.mat_color(col, 0.9))
	m.box(parent, Vector3(_lx(x), y + 2.25, -0.9), Vector3(0.16, 0.3, 1.6),
		m.mat_color(col.lightened(0.15), 0.85))

func _gate(parent: Node, id: String, f: int, x: float, col: Color) -> void:
	var y := _fy(f)
	if id == "f2_decon":
		# 消毒门旋转90度(Hao): 门扇在隔断线平面(YZ)内, 通道沿X穿过;
		# 关闭挡X6, 开启绕铰链转90度贴隔断, 不挡通行带/镜头
		var fm: Material = m.mat_color(Color(0.35, 0.37, 0.40), 0.5, 0.6)
		m.box(parent, Vector3(_lx(x), y + 1.1, -1.65), Vector3(0.14, 2.2, 0.14), fm)
		m.box(parent, Vector3(_lx(x), y + 1.1, -0.55), Vector3(0.14, 2.2, 0.14), fm)
		m.box(parent, Vector3(_lx(x), y + 2.28, -1.10), Vector3(0.14, 0.16, 1.24), fm)
		var leaf2 := Node3D.new()
		leaf2.position = Vector3(_lx(x), y, -1.60)
		parent.add_child(leaf2)
		m.box(leaf2, Vector3(0, 1.05, 0.52), Vector3(0.07, 2.1, 1.04),
			m.mat_color(col, 0.45, 0.55))
		m.box(leaf2, Vector3(-0.06, 1.55, 0.52), Vector3(0.03, 0.4, 0.62),
			m.mat_color(Color(0.10, 0.14, 0.17), 0.25, 0.4))
		gates[id] = {"floor": f, "x": x, "open": false, "leaf": leaf2,
			"open_rot": 96.0}
		return
	m.box(parent, Vector3(_lx(x) - 0.55, y + 1.1, -0.55),
		Vector3(0.14, 2.2, 0.14), m.mat_color(Color(0.35, 0.37, 0.40), 0.5, 0.6))
	m.box(parent, Vector3(_lx(x) + 0.55, y + 1.1, -0.55),
		Vector3(0.14, 2.2, 0.14), m.mat_color(Color(0.35, 0.37, 0.40), 0.5, 0.6))
	m.box(parent, Vector3(_lx(x), y + 2.28, -0.55), Vector3(1.24, 0.16, 0.14),
		m.mat_color(Color(0.35, 0.37, 0.40), 0.5, 0.6))
	var leaf := Node3D.new()
	leaf.position = Vector3(_lx(x) - 0.5, y, -0.55)
	parent.add_child(leaf)
	var lm: StandardMaterial3D = m.mat_color(col, 0.45, 0.55)
	m.box(leaf, Vector3(0.5, 1.05, 0), Vector3(1.0, 2.1, 0.07), lm)
	m.box(leaf, Vector3(0.5, 1.55, 0.06), Vector3(0.62, 0.4, 0.03),
		m.mat_color(Color(0.10, 0.14, 0.17), 0.25, 0.4))
	gates[id] = {"floor": f, "x": x, "open": false, "leaf": leaf}

# ===== 楼梯成对重做(Hao 2026-12-25) =====
# 严格成对: B1东X30-34↑1F同位 / 1F西X0-4↑2F同位 / 2F东X30-34↑3F同位;
# 3F西消防梯独立通B1, 不与普通楼梯混用。梯道前移中景z=-1.5(不贴墙),
# 上下平台+楼板真开口+扶手+点击站位齐, 人物真实走梯过渡。
const STAIR_Z := -1.5
const STAIR_STEPS := 11
# pair: [下层, dir(+1向东上/-1向西上), 底平台x, 顶平台x]
const STAIR_PAIRS := [[0, 1.0, 30.3, 33.4], [1, -1.0, 3.7, 0.65], [2, 1.0, 30.3, 33.4]]

func _stair_run(pair: Array) -> Vector2:
	# 梯段起止x(底->顶): 平台边到平台边
	var dir := float(pair[1])
	return Vector2(float(pair[2]) + dir * 0.4, float(pair[3]) - dir * 0.25)

func _stairwell(pair: Array) -> void:
	var f := int(pair[0])
	var dir := float(pair[1])
	var bx := float(pair[2])
	var tx := float(pair[3])
	var run := _stair_run(pair)
	var y0 := _fy(f)
	var y1 := _fy(f + 1)
	var fr := _fr(f)
	var fr_up := _fr(f + 1)
	var conc: Material = m.mat_color(Color(0.34, 0.35, 0.38), 0.82)
	var conc_d: Material = m.mat_color(Color(0.24, 0.25, 0.28), 0.85)
	var steel: Material = m.mat_color(Color(0.50, 0.53, 0.56), 0.38, 0.72)
	var nosing: Material = m.mat_color(Color(0.72, 0.66, 0.42), 0.6, 0.3)
	var g := Node3D.new()
	g.name = "StairPair%d" % f
	fr.add_child(g)
	# 底平台(桥接通行带z0.35到梯道) + 前沿收边 + 支撑柱
	m.box(g, Vector3(_lx(bx), y0 - 0.09, -0.85), Vector3(0.85, 0.18, 2.5), conc)
	m.box(g, Vector3(_lx(bx), y0 + 0.012, 0.32), Vector3(0.85, 0.025, 0.07), nosing)
	for cz in [-1.95, 0.15]:
		m.box(g, Vector3(_lx(bx - dir * 0.32), y0 - 0.09, cz),
			Vector3(0.12, 0.18, 0.12), conc_d)
	# 踏步: 11级, 每级踏面+踢面+前缘防滑条, 后置不挡家具(家具在z<-2.1)
	var rise := (y1 - y0) / float(STAIR_STEPS)
	var tread := absf(run.y - run.x) / float(STAIR_STEPS)
	for i in STAIR_STEPS:
		var cx := run.x + dir * tread * (float(i) + 0.5)
		var top_y := y0 + rise * float(i + 1)
		var st: MeshInstance3D = m.box(g, Vector3(_lx(cx), top_y - 0.09, STAIR_Z),
			Vector3(tread + 0.05, 0.18, 1.16), conc)
		st.name = "Step%d" % i
		m.box(g, Vector3(_lx(cx - dir * tread * 0.42), top_y + 0.008, STAIR_Z),
			Vector3(0.045, 0.016, 1.10), nosing)
	# 斜梁(前/后弦) + 中柱落地, 读出承重结构而非贴墙斜梯
	var ang := atan2(y1 - y0, absf(run.y - run.x))
	var blen := sqrt(pow(y1 - y0, 2.0) + pow(run.y - run.x, 2.0)) + 0.3
	for bz in [-0.94, -2.06]:
		m.box(g, Vector3(_lx((run.x + run.y) * 0.5), (y0 + y1) * 0.5 - 0.28, bz),
			Vector3(blen, 0.30, 0.09), conc_d, m.L_WORLD, Vector3(0, 0, dir * ang))
	var mid_x := (run.x + run.y) * 0.5
	m.box(g, Vector3(_lx(mid_x), y0 + (y1 - y0) * 0.25 - 0.1, -0.94),
		Vector3(0.14, (y1 - y0) * 0.5, 0.14), conc_d)
	# 前扶手: 斜杆+立柱(柱脚落踏步)
	m.box(g, Vector3(_lx(mid_x), (y0 + y1) * 0.5 + 0.82, -0.94),
		Vector3(blen, 0.07, 0.07), steel, m.L_WORLD, Vector3(0, 0, dir * ang))
	for i in [0, 3, 6, 10]:
		var px := run.x + dir * tread * (float(i) + 0.5)
		var py := y0 + rise * float(i + 1)
		m.box(g, Vector3(_lx(px), py + 0.42, -0.94), Vector3(0.06, 0.85, 0.06), steel)
	# 底平台入口牌(贴扶手柱): 上行方向
	var up_name: String = ["↑ 1F", "↑ 2F", "↑ 3F"][f]
	m.box(g, Vector3(_lx(bx + dir * 0.30), y0 + 1.02, -0.92),
		Vector3(0.52, 0.30, 0.04), m.mat_color(Color(0.13, 0.14, 0.16), 0.45, 0.55))
	_label(g, Vector3(_lx(bx + dir * 0.30), y0 + 1.02, -0.89), up_name, 72,
		Color(0.88, 0.90, 0.92))
	# ---- 上层: 顶平台(落脚点)+开口护栏+下行牌, 归上层根(当前层可见) ----
	var gu := Node3D.new()
	gu.name = "StairTop%d" % (f + 1)
	fr_up.add_child(gu)
	m.box(gu, Vector3(_lx(tx), y1 - 0.09, -0.85), Vector3(0.95, 0.18, 2.5), conc)
	m.box(gu, Vector3(_lx(tx), y1 + 0.012, 0.32), Vector3(0.95, 0.025, 0.07), nosing)
	# 顶平台支撑柱直落下层地面(剖面可见承重, 不悬空撞楼板)
	for cz2 in [-1.95, 0.15]:
		m.box(gu, Vector3(_lx(tx + dir * 0.38), (y0 + y1) * 0.5, cz2),
			Vector3(0.14, y1 - y0, 0.14), conc_d)
	# 开口前沿护栏: 沿梯段开口横杆+立柱, 顶平台出口处留空
	var ox0 := minf(run.x, run.y)
	var ox1 := maxf(run.x, run.y)
	m.box(gu, Vector3(_lx((ox0 + ox1) * 0.5), y1 + 0.52, -0.92),
		Vector3(ox1 - ox0, 0.06, 0.06), steel)
	m.box(gu, Vector3(_lx((ox0 + ox1) * 0.5), y1 + 0.28, -0.92),
		Vector3(ox1 - ox0, 0.045, 0.045), steel)
	for i in 5:
		var px2 := ox0 + (ox1 - ox0) * float(i) / 4.0
		m.box(gu, Vector3(_lx(px2), y1 + 0.26, -0.92), Vector3(0.06, 0.55, 0.06), steel)
	# 开口边梁(楼板切口收边, 下层仰视可读开口)
	for ez in [-2.14, -0.88]:
		m.box(gu, Vector3(_lx((ox0 + ox1) * 0.5), y1 - 0.16, ez),
			Vector3(ox1 - ox0 + 0.15, 0.34, 0.10), conc_d)
	m.box(gu, Vector3(_lx(run.x), y1 - 0.16, STAIR_Z),
		Vector3(0.10, 0.34, 1.36), conc_d)
	var dn_name: String = ["↓ B1", "↓ 1F", "↓ 2F"][f]
	m.box(gu, Vector3(_lx(tx - dir * 0.30), y1 + 1.02, -0.92),
		Vector3(0.52, 0.30, 0.04), m.mat_color(Color(0.13, 0.14, 0.16), 0.45, 0.55))
	_label(gu, Vector3(_lx(tx - dir * 0.30), y1 + 1.02, -0.89), dn_name, 72,
		Color(0.88, 0.90, 0.92))
	slab_openings[f + 1] = [ox0, ox1]

func _fire_shaft(f: int) -> void:
	# 消防梯独立井道(3F西/B1西, z=-2.9后道, 红扶手+EXIT, 与普通梯不混用)
	var y := _fy(f)
	var fr := _fr(f)
	var g := Node3D.new()
	g.name = "FireShaft%d" % f
	fr.add_child(g)
	var conc: Material = m.mat_color(Color(0.28, 0.27, 0.27), 0.88)
	var red: Material = m.mat_color(Color(0.52, 0.20, 0.16), 0.5, 0.45)
	# 梯段: 3F东高->西低下降; B1西高->东低到达(中间层在井道内)
	var hi_x := 2.9 if f == 3 else 0.9
	var lo_x := 0.9 if f == 3 else 2.9
	var dir := signf(lo_x - hi_x)
	for i in 6:
		var cx := hi_x + dir * 0.34 * (float(i) + 0.5)
		var top_y := y - 0.26 * float(i + 1) if f == 3 else y + 1.56 - 0.26 * float(i + 1)
		var st: MeshInstance3D = m.box(g, Vector3(_lx(cx), top_y - 0.08, -2.9),
			Vector3(0.38, 0.16, 0.92), conc)
		st.name = "FireStep%d" % i
	var ang := atan2(1.56, 2.0)
	m.box(g, Vector3(_lx(1.9), y + (0.55 if f == 3 else 0.55), -2.42),
		Vector3(2.6, 0.07, 0.07), red, m.L_WORLD, Vector3(0, 0, -dir * ang))
	for i in 4:
		var px := hi_x + dir * (0.2 + float(i) * 0.62)
		var py := (y - 0.26 * float(i) * 1.8) if f == 3 else (y + 1.3 - 0.26 * float(i) * 1.8)
		m.box(g, Vector3(_lx(px), py + 0.35, -2.42), Vector3(0.06, 0.8, 0.06), red)
	# 井道前围栏下半墙+EXIT牌+方向牌
	m.box(g, Vector3(_lx(1.05), y + 0.45, -2.42), Vector3(1.1, 0.9, 0.08),
		m.mat_color(Color(0.30, 0.22, 0.20), 0.85))
	m.box(g, Vector3(_lx(3.55), y + 0.45, -2.42), Vector3(0.9, 0.9, 0.08),
		m.mat_color(Color(0.30, 0.22, 0.20), 0.85))
	var exit_m: StandardMaterial3D = m.mat_color(Color(0.15, 0.75, 0.35), 0.5)
	exit_m.emission_enabled = true
	exit_m.emission = Color(0.15, 0.85, 0.40)
	exit_m.emission_energy_multiplier = 1.2
	m.box(g, Vector3(_lx(2.4), y + 2.42, -3.50), Vector3(0.85, 0.24, 0.06), exit_m)
	_label(g, Vector3(_lx(2.4), y + 2.42, -3.45), "EXIT", 64, Color(0.92, 1.0, 0.94))
	_fl(f, Vector3(_lx(2.4), y + 2.25, -2.55), Color(1.0, 0.42, 0.30), 0.55, 4.5)
	_sign(g, 2.4, y + 2.05, "消防梯 ↓B1" if f == 3 else "消防梯 ↑3F",
		Color(0.80, 0.32, 0.24), 1.9)

func build() -> void:
	root = Node3D.new()
	root.name = "OfficeRoot"
	m.add_child(root)
	m.office_root = root
	# 街道东侧门（夜市 x=26.8，废楼楼梯前）：灰盒门面+招牌残字
	street_door = Node3D.new()
	m.add_child(street_door)
	m.box(street_door, Vector3(26.8, 1.35, -3.95), Vector3(1.5, 2.7, 0.18),
		m.mat_color(Color(0.16, 0.18, 0.20), 0.6, 0.4))
	m.box(street_door, Vector3(26.8, 1.15, -3.84), Vector3(1.06, 2.3, 0.08),
		m.mat_color(Color(0.24, 0.27, 0.30), 0.45, 0.6))
	m.box(street_door, Vector3(26.45, 1.75, -3.78), Vector3(0.34, 0.5, 0.04),
		m.mat_color(Color(0.08, 0.12, 0.15), 0.25, 0.4))
	_label(street_door, Vector3(26.8, 3.05, -3.8), "MEDITECH", 120,
		Color(0.55, 0.62, 0.66))
	# 暗色背板：剖面外不露天空底色
	m.box(root, Vector3(_lx(17), 3.4, -6.5), Vector3(52, 19, 0.3),
		m.mat_color(Color(0.03, 0.035, 0.045), 1.0))
	for f in 4:
		var fr := Node3D.new()
		fr.name = "OfficeFloor%d" % f
		root.add_child(fr)
		floor_roots.append(fr)
		floor_lights.append([])
		_build_floor(f)
	_build_props()
	_build_env()
	_build_guards()
	_add_dots()
	_apply_gates()
	root.visible = false
	street_door.visible = true

func _fr(f: int) -> Node3D:
	return floor_roots[f]

func _fl(f: int, pos: Vector3, col: Color, energy: float, range_m: float) -> OmniLight3D:
	# 楼层局部灯: 有可见灯具对应, 非当前层在 tick 里压暗
	var l: OmniLight3D = m.omni(_fr(f), pos, col, energy, range_m, false, true)  # 注册采样: 人物单边轮廓吃真实灯具
	floor_lights[f].append({"light": l, "energy": energy})
	return l

func _build_floor(f: int) -> void:
	var y := _fy(f)
	var tint: Color = FLOOR_TINT[f]
	var fr := _fr(f)
	# 地板/后墙/侧墙: PBR材质(夜市水准), B1混凝土/1F暖灰石材+木饰面分区在环境层补
	var floor_mat: Material
	var wall_mat: Material
	if f == 0:
		floor_mat = m._pbr_mat("facade_concrete", Vector3(9, 1.6, 1),
			Color(0.55, 0.57, 0.60), 0.62)
		wall_mat = m._pbr_mat("facade_concrete", Vector3(9, 1, 1),
			Color(0.66, 0.68, 0.71), 0.9)
	elif f == 1:
		# 大堂墙干净体面冷漠(Hao 2026-12-25): 暖灰石材+平整墙板, 无脏旧污渍
		floor_mat = m._pbr_mat("facade_concrete", Vector3(9, 1.6, 1),
			Color(0.66, 0.62, 0.56), 0.38)
		wall_mat = m.mat_color(Color(0.70, 0.66, 0.60), 0.82)
	elif f == 2:
		# 2F冷干净反差: 青灰环氧地+平整冷白墙板, 与1F暖大堂/B1脏车库拉开
		floor_mat = m._pbr_mat("facade_concrete", Vector3(9, 1.6, 1),
			Color(0.52, 0.60, 0.62), 0.34)
		wall_mat = m.mat_color(Color(0.64, 0.72, 0.73), 0.78)
	else:
		# 3F高管层: 深木地+暖灰墙板(材质本身可读, 靠局部灯抬光非全局曝光)
		floor_mat = m._pbr_mat("interior_wood_floor", Vector3(9, 1.6, 1),
			Color(0.52, 0.42, 0.34), 0.5)
		wall_mat = m.mat_color(Color(0.56, 0.48, 0.40), 0.85)
	# 楼板: 梯段上方真开口(z梯道-2.15..-0.85), 后条承家具/前条通行带不断
	var opening: Array = []
	for pair in STAIR_PAIRS:
		if int(pair[0]) + 1 == f:
			var run := _stair_run(pair)
			opening = [minf(run.x, run.y), maxf(run.x, run.y)]
	if opening.is_empty():
		m.box(fr, Vector3(_lx(17), y - 0.16, -1.5), Vector3(34.4, 0.32, 5.4), floor_mat)
	else:
		m.box(fr, Vector3(_lx(17), y - 0.16, -3.18), Vector3(34.4, 0.32, 2.05), floor_mat)
		m.box(fr, Vector3(_lx(17), y - 0.16, 0.18), Vector3(34.4, 0.32, 2.05), floor_mat)
		var ox0 := float(opening[0]); var ox1 := float(opening[1])
		if ox0 > 0.0:
			m.box(fr, Vector3(_lx(ox0 * 0.5 - 0.1), y - 0.16, -1.5),
				Vector3(ox0 + 0.2, 0.32, 1.3), floor_mat)
		if ox1 < 34.0:
			m.box(fr, Vector3(_lx((ox1 + 34.2) * 0.5), y - 0.16, -1.5),
				Vector3(34.2 - ox1, 0.32, 1.3), floor_mat)
	m.box(fr, Vector3(_lx(17), y + 1.7, -3.75), Vector3(34.4, 3.4, 0.3), wall_mat)
	m.box(fr, Vector3(_lx(-0.15), y + 1.7, -1.5), Vector3(0.3, 3.4, 5.4),
		m.mat_color(tint.darkened(0.15), 0.95))
	m.box(fr, Vector3(_lx(34.15), y + 1.7, -1.5), Vector3(0.3, 3.4, 5.4),
		m.mat_color(tint.darkened(0.15), 0.95))
	# 楼板前沿收边(剖面不露杂乱边缘): 顶梁+地台边+踢脚
	m.box(fr, Vector3(_lx(17), y + 3.34, 1.05), Vector3(34.4, 0.22, 0.5),
		m.mat_color(Color(0.10, 0.11, 0.13), 0.8))
	m.box(fr, Vector3(_lx(17), y - 0.10, 1.12), Vector3(34.4, 0.24, 0.36),
		m.mat_color(Color(0.12, 0.13, 0.15), 0.75))
	m.box(fr, Vector3(_lx(17), y + 0.07, -3.56), Vector3(34.0, 0.14, 0.06),
		m.mat_color(Color(0.16, 0.16, 0.18), 0.8))
	# 楼层标识: 楼梯旁墙面小牌(删中央悬浮区域名灰底板)
	_sign(fr, 30.6, y + 2.55, FLOOR_SIGN[f],
		[Color(0.45, 0.55, 0.62), Color(0.72, 0.62, 0.42),
		Color(0.35, 0.75, 0.72), Color(0.78, 0.45, 0.38)][f], 2.6)
	var parts: Array = [[6.0, 16.0, 25.0], [4.0, 12.0, 25.0],
		[6.0, 15.0, 25.0], [10.0, 25.0]][f]
	for px in parts:
		_partition(fr, f, float(px), tint.lightened(0.10))
	# 照明: 天花灯具可见+局部光池, 人物吃真实场景光(无无来源补光)
	var lc: Color = [Color(0.78, 0.86, 0.95), Color(1.0, 0.88, 0.70),
		Color(0.72, 0.95, 0.92), Color(1.0, 0.80, 0.62)][f]
	for lx in [5.0, 17.0, 29.0]:
		_fl(f, Vector3(_lx(lx), y + 2.75, -1.1), lc,
			1.9 if f == 0 else (1.75 if f in [1, 2] else 1.35), 10.5)
		m.box(fr, Vector3(_lx(lx), y + 3.24, -1.1), Vector3(2.4, 0.07, 0.34),
			m.mat_color(Color(0.20, 0.21, 0.23), 0.5, 0.5))
		var tube: StandardMaterial3D = m.mat_color(Color(0.92, 0.94, 0.96), 0.4)
		tube.emission_enabled = true
		tube.emission = lc
		tube.emission_energy_multiplier = 1.15
		m.box(fr, Vector3(_lx(lx), y + 3.19, -1.1), Vector3(2.25, 0.035, 0.22), tube)
	# 非当前楼层压暗遮蔽罩(tick 按 office_floor 开关)
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.015, 0.018, 0.025, 0.74)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	dm.render_priority = 6  # 非当前层压暗罩恒在该层透明物之上, 防排序闪烁
	var dq: MeshInstance3D = m.quad(fr, Vector3(_lx(17), y + 1.7, 1.42),
		Vector2(34.6, 3.55), dm)
	dq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dim_quads.append(dq)

func _crate(x: float, y: float, z: float, s: float, col: Color) -> void:
	m.box(_fr(0), Vector3(_lx(x), y + s * 0.5, z), Vector3(s, s, s),
		m.mat_color(col, 0.85))
	m.box(_fr(0), Vector3(_lx(x), y + s * 0.52, z + s * 0.51),
		Vector3(s * 0.7, 0.09, 0.02), m.mat_color(Color(0.75, 0.72, 0.62), 0.8))

func _glb_props(tscn: String, f: int, desat := 0.18,
		tint := Color(0.88, 0.87, 0.86)) -> Node3D:
	# P2-2B1施工包: tscn局部(x,0,-D) D为进深; 灰盒前沿z=1.2/后墙内面z=-3.6共4.8m,
	# 根节点z=1.2使世界z=1.2-D, footprint落后侧z[-3.1,-1.9], 通行带z[-0.2,0.85]净空
	var inst: Node3D = m._glb_instance(tscn)
	inst.position = Vector3(m.OFF_X, _fy(f), 1.2)
	_fr(f).add_child(inst)
	m._tune_glb(inst, m.L_WORLD, desat, 0.55, tint)
	return inst

func _build_props() -> void:
	for pair in STAIR_PAIRS:
		_stairwell(pair)
	_glb_props("res://nightingale_office_B1_1F_v1/props_B1.tscn", 0)
	_glb_props("res://nightingale_office_B1_1F_v1/props_1F.tscn", 1)
	# P2-2B2: 12GLB/13装配, 冷白蓝工业光(tint偏冷), 证据Marker只预留不触发
	props_2f = _glb_props("res://nightingale_office_2F_v1/props_2F.tscn", 2,
		0.10, Color(0.84, 0.92, 0.98))
	# P2-2B3: 11GLB/13装配, 高管暖调; 地毯E07仅视觉无碰撞, BOSS场X14-21净空
	props_3f = _glb_props("res://nightingale_office_3F_v1/props_3F.tscn", 3,
		0.12, Color(0.95, 0.88, 0.80))
	# ---- B1 车库/收货 ----
	var fr := _fr(0)
	var y := _fy(0)
	# 货车（地标）
	m.box(fr, Vector3(_lx(7.35), y + 1.35, -2.3), Vector3(2.9, 1.9, 2.0),
		m.mat_color(Color(0.38, 0.42, 0.46), 0.5, 0.35))
	m.box(fr, Vector3(_lx(9.15), y + 0.95, -2.3), Vector3(0.9, 1.5, 1.9),
		m.mat_color(Color(0.20, 0.26, 0.32), 0.35, 0.45))
	m.box(fr, Vector3(_lx(9.35), y + 1.25, -1.32), Vector3(0.55, 0.55, 0.05),
		m.mat_color(Color(0.10, 0.16, 0.20), 0.2, 0.5))
	for wx in [6.6, 8.3, 9.15]:
		_truck_wheel(fr, wx, y)
	_label(fr, Vector3(_lx(7.35), y + 1.55, -1.26), "MEDITECH LOGISTICS", 64,
		Color(0.72, 0.76, 0.80))
	_sign(fr, 18.1, y + 2.55, "收貨辦公室", Color(0.55, 0.62, 0.68))
	_sign(fr, 28.0, y + 2.62, "警衛崗", Color(0.70, 0.55, 0.35))
	_gate(fr, "b1_staff", 0, 25.0, Color(0.30, 0.36, 0.42))
	_fire_shaft(0)  # 西端消防梯井道(捷径锁闭, 独立于普通梯)
	# ---- 1F 大堂外壳 ----
	fr = _fr(1)
	y = _fy(1)
	_gate(fr, "f1_iso", 1, 12.0, Color(0.42, 0.40, 0.36))
	for i in 3:
		_poster(fr, 15.5 + i * 3.6, y + 2.05,
			["讓生命延續", "義體 · 關懷", "二十年信賴"][i], i)
	_sign(fr, 8.0, y + 2.62, "員工辦公室", Color(0.62, 0.58, 0.48))
	# 消防井道封闭段(1F无门, 只读出独立井道穿层)
	m.box(fr, Vector3(_lx(1.2), y + 1.7, -3.42), Vector3(2.4, 3.4, 0.14),
		m.mat_color(Color(0.34, 0.30, 0.29), 0.88))
	_sign(fr, 1.2, y + 2.62, "消防梯 · 封閉", Color(0.80, 0.32, 0.24), 2.2)
	# ---- 2F 义体制造 ----
	fr = _fr(2)
	y = _fy(2)
	_gate(fr, "f2_decon", 2, 6.0, Color(0.28, 0.44, 0.44))
	_sign(fr, 3.0, y + 2.62, "消毒前室", Color(0.40, 0.78, 0.74))
	_sign(fr, 10.5, y + 2.62, "冷藏儲存", Color(0.40, 0.78, 0.74))
	_sign(fr, 20.0, y + 2.62, "義肢裝配 · 檢測", Color(0.40, 0.78, 0.74))
	_sign(fr, 28.0, y + 2.62, "管理室", Color(0.55, 0.62, 0.68))
	# ---- 3F 档案/管理层/BOSS场 ----
	fr = _fr(3)
	y = _fy(3)
	_sign(fr, 29.5, y + 2.85, "檔案室", Color(0.72, 0.52, 0.40))
	# 落地窗远景: 复用夜市skyline远景层贴窗框后(视觉层, 物理后墙保留)
	var sky_m := StandardMaterial3D.new()
	sky_m.albedo_texture = m.load_tex("skyline")
	sky_m.emission_enabled = true
	sky_m.emission_texture = m.load_tex("skyline")
	sky_m.emission_energy_multiplier = 0.42
	sky_m.albedo_color = Color(0.34, 0.46, 0.70)
	m.quad(fr, Vector3(_lx(18.16), y + 1.55, -3.57), Vector2(9.6, 3.0), sky_m)
	# 远景纵深: 窗外塔楼剪影层+亮窗(在skyline前/窗框后), 轮廓可辨
	for tw in [[14.6, 1.5, 2.6], [16.4, 1.1, 1.9], [18.3, 1.7, 3.0],
			[20.1, 1.2, 2.2], [21.7, 1.4, 2.7]]:
		m.box(fr, Vector3(_lx(float(tw[0])), y + float(tw[2]) * 0.5, -3.545),
			Vector3(float(tw[1]), float(tw[2]), 0.03),
			m.mat_color(Color(0.07, 0.11, 0.20), 0.9))
		for wy in 5:
			for wx in 3:
				if (wy * 3 + wx + int(float(tw[0]) * 10.0)) % 3 == 0:
					continue
				var wm: StandardMaterial3D = m.mat_color(
					Color(0.95, 0.78, 0.45) if (wy + wx) % 2 == 0
					else Color(0.55, 0.78, 0.95), 0.4)
				wm.emission_enabled = true
				wm.emission = wm.albedo_color
				wm.emission_energy_multiplier = 1.1
				m.box(fr, Vector3(_lx(float(tw[0])) - float(tw[1]) * 0.3
					+ float(wx) * float(tw[1]) * 0.3,
					y + 0.35 + float(wy) * float(tw[2]) * 0.18, -3.525),
					Vector3(0.13, 0.17, 0.015), wm)
	# 3F抬光不全局曝光(Hao): 高管两侧暖灯+38%/落地窗冷蓝环境光/档案冷白/消防暗
	_fl(3, Vector3(_lx(11.8), y + 2.6, -1.6), Color(1.0, 0.82, 0.60), 2.35, 7.5)
	_fl(3, Vector3(_lx(23.8), y + 2.6, -1.6), Color(1.0, 0.84, 0.62), 2.25, 7.0)
	_fl(3, Vector3(_lx(18.16), y + 2.2, -3.05), Color(0.45, 0.65, 1.0), 1.25, 9.0)
	_fl(3, Vector3(_lx(17.6), y + 2.45, -1.7), Color(0.55, 0.75, 1.0), 0.8, 6.0)
	_fl(3, Vector3(_lx(14.6), y + 2.0, 0.9), Color(0.50, 0.70, 1.0), 0.95, 6.0)  # 落地窗冷光入室反射, 照人物侧/刀刃
	_fl(3, Vector3(_lx(27.5), y + 2.6, -1.6), Color(0.85, 0.92, 0.98), 1.55, 7.0)
	# 消防区暗面板/档案冷面板(分区色温, 暗处仍暗)
	m.box(fr, Vector3(_lx(5.0), y + 1.7, -3.585), Vector3(10.0, 3.4, 0.03),
		m.mat_color(Color(0.20, 0.19, 0.18), 0.92))
	m.box(fr, Vector3(_lx(29.5), y + 1.7, -3.585), Vector3(9.0, 3.4, 0.03),
		m.mat_color(Color(0.35, 0.41, 0.45), 0.85))
	_sign(fr, 17.5, y + 2.85, "負責人辦公室", Color(0.80, 0.45, 0.36))
	# 消防通道（西端，内侧解锁）
	_gate(fr, "fire", 3, 5.0, Color(0.48, 0.22, 0.18))
	m.office_gate = gates["fire"]["leaf"]
	_fire_shaft(3)

# ================= 环境光影层(Hao 2026-12-25 办公楼美术五项) =================
func _apply_floor_dim() -> void:
	# 非当前楼层压暗遮蔽+灯光收至12%, 当前层全亮; 不露杂乱边缘
	for f in 4:
		var cur: bool = f == m.office_floor or (stair_active
			and (f == stair_from or f == stair_to))
		if f < dim_quads.size():
			(dim_quads[f] as MeshInstance3D).visible = not cur
		if f < floor_lights.size():
			for e in floor_lights[f]:
				(e["light"] as OmniLight3D).light_energy = \
					float(e["energy"]) * (1.0 if cur else 0.10)

func _cyl24(parent: Node, pos: Vector3, r: float, h: float,
		mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r; cm.bottom_radius = r; cm.height = h
	cm.radial_segments = 28; cm.material = mat
	mi.mesh = cm; mi.position = pos; mi.rotation = rot
	mi.layers = m.L_WORLD
	parent.add_child(mi)
	return mi

func _truck_wheel(fr: Node3D, wx: float, y: float) -> void:
	# 真实轮组: 胎侧盘+胎纹浅块+钢轮毂+螺栓(删圆饼/齿轮感)
	var c := Vector3(_lx(wx), y + 0.44, -1.30)
	var tire_m: Material = m.mat_color(Color(0.07, 0.07, 0.075), 0.92)
	_cyl24(fr, c, 0.44, 0.24, tire_m, Vector3(PI / 2, 0, 0))
	_cyl24(fr, c + Vector3(0, 0, 0.115), 0.40, 0.02,
		m.mat_color(Color(0.10, 0.10, 0.11), 0.88), Vector3(PI / 2, 0, 0))
	for i in 20:  # 胎纹浅块贴胎面
		var a := TAU * float(i) / 20.0
		m.box(fr, c + Vector3(cos(a) * 0.44, sin(a) * 0.44, 0),
			Vector3(0.11, 0.035, 0.25), tire_m, m.L_WORLD,
			Vector3(0, 0, a + PI / 2.0 + (0.3 if i % 2 == 0 else -0.3)))
	_cyl24(fr, c + Vector3(0, 0, 0.12), 0.21, 0.05,
		m.mat_color(Color(0.42, 0.44, 0.47), 0.42, 0.7), Vector3(PI / 2, 0, 0))
	_cyl24(fr, c + Vector3(0, 0, 0.145), 0.13, 0.03,
		m.mat_color(Color(0.30, 0.32, 0.35), 0.45, 0.7), Vector3(PI / 2, 0, 0))
	for i in 6:  # 螺栓
		var a2 := TAU * float(i) / 6.0 + 0.26
		_cyl24(fr, c + Vector3(cos(a2) * 0.085, sin(a2) * 0.085, 0.16),
			0.020, 0.03, m.mat_color(Color(0.66, 0.68, 0.71), 0.35, 0.8),
			Vector3(PI / 2, 0, 0))
	_cyl24(fr, c + Vector3(0, 0, 0.16), 0.045, 0.04,
		m.mat_color(Color(0.55, 0.57, 0.60), 0.35, 0.8), Vector3(PI / 2, 0, 0))
	m.blob(fr, Vector3(_lx(wx), y + 0.02, -1.28), 1.05)

func _stain(fr: Node3D, x: float, y: float, z: float, w: float, h: float,
		alpha := 0.34) -> void:
	# 墙面/地面水渍: blob贴图拉伸暗斑, 吃场景光
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = m.load_tex("blob")
	mat.albedo_color = Color(0.05, 0.06, 0.06, alpha)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.35
	var q: MeshInstance3D = m.quad(fr, Vector3(_lx(x), y, z), Vector2(w, h), mat)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _poster(fr: Node3D, x: float, y: float, text: String, idx: int) -> void:
	# 企业宣传海报: 画框+色块构图(义肢剪影/手/十字)+标语, 贴墙非灰底板
	m.box(fr, Vector3(_lx(x), y, -3.56), Vector3(1.55, 2.05, 0.05),
		m.mat_color(Color(0.16, 0.15, 0.14), 0.5, 0.4))
	var cols := [Color(0.16, 0.30, 0.34), Color(0.42, 0.30, 0.20),
		Color(0.20, 0.34, 0.28)]
	m.box(fr, Vector3(_lx(x), y + 0.08, -3.53), Vector3(1.38, 1.88, 0.02),
		m.mat_color(cols[idx], 0.85))
	m.box(fr, Vector3(_lx(x), y + 0.52, -3.51), Vector3(1.38, 0.55, 0.015),
		m.mat_color(cols[idx].lightened(0.35), 0.85))
	if idx == 0:  # 义肢臂剪影(上臂+前臂+手)
		m.box(fr, Vector3(_lx(x) - 0.18, y + 0.35, -3.50), Vector3(0.20, 0.85, 0.02),
			m.mat_color(Color(0.08, 0.10, 0.12), 0.7), m.L_WORLD, Vector3(0, 0, 0.35))
		m.box(fr, Vector3(_lx(x) + 0.16, y - 0.12, -3.50), Vector3(0.16, 0.70, 0.02),
			m.mat_color(Color(0.08, 0.10, 0.12), 0.7), m.L_WORLD, Vector3(0, 0, -0.55))
	elif idx == 1:  # 医疗十字
		m.box(fr, Vector3(_lx(x), y + 0.28, -3.50), Vector3(0.24, 0.85, 0.02),
			m.mat_color(Color(0.88, 0.86, 0.80), 0.7))
		m.box(fr, Vector3(_lx(x), y + 0.28, -3.50), Vector3(0.72, 0.24, 0.02),
			m.mat_color(Color(0.88, 0.86, 0.80), 0.7))
	else:  # 年轮环
		var ring := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = 0.30; rm.outer_radius = 0.42
		rm.rings = 24; rm.ring_segments = 8
		rm.material = m.mat_color(Color(0.85, 0.78, 0.58), 0.6)
		ring.mesh = rm
		ring.position = Vector3(_lx(x), y + 0.30, -3.50)
		ring.layers = m.L_WORLD
		fr.add_child(ring)
	# 海报字小且不超出海报(Hao 2026-12-25): 标语/MEDITECH均收进画框内
	_label(fr, Vector3(_lx(x), y - 0.40, -3.50), text, 54, Color(0.94, 0.92, 0.88))
	_label(fr, Vector3(_lx(x), y - 0.64, -3.50), "MEDITECH", 34,
		Color(0.75, 0.78, 0.80))

func _glass_partition(fr: Node3D, x: float, y: float) -> void:
	# 玻璃隔断移中景房间之间(Hao 2026-12-25): 沿进深方向立在房间分界x处,
	# 只占后侧z[-3.55,-1.65], 对镜头侧向成薄边, 不挡镜头/人物/通行带
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.62, 0.78, 0.88, 0.16)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.08; gm.metallic = 0.35
	var q: MeshInstance3D = m.quad(fr, Vector3(_lx(x), y + 1.55, -2.60),
		Vector2(1.90, 3.1), gm)
	q.rotation.y = PI / 2.0
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var frame: Material = m.mat_color(Color(0.22, 0.23, 0.25), 0.4, 0.7)
	for dz in [-3.53, -2.60, -1.67]:
		m.box(fr, Vector3(_lx(x), y + 1.55, dz), Vector3(0.06, 3.1, 0.06), frame)
	m.box(fr, Vector3(_lx(x), y + 3.08, -2.60), Vector3(0.07, 0.08, 1.95), frame)
	m.box(fr, Vector3(_lx(x), y + 0.06, -2.60), Vector3(0.07, 0.12, 1.95), frame)
	var frost := StandardMaterial3D.new()
	frost.albedo_color = Color(0.80, 0.86, 0.90, 0.30)
	frost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	frost.roughness = 0.6
	var fq: MeshInstance3D = m.quad(fr, Vector3(_lx(x) + 0.02, y + 1.25, -2.60),
		Vector2(1.90, 0.42), frost)
	fq.rotation.y = PI / 2.0
	fq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_env() -> void:
	# ---- B1: 管线/通风/水渍/装卸标线/局部灯 ----
	var fr := _fr(0)
	var y := _fy(0)
	var pipe_m: Material = m.mat_color(Color(0.42, 0.44, 0.47), 0.45, 0.7)
	var pipe2_m: Material = m.mat_color(Color(0.50, 0.36, 0.24), 0.55, 0.6)
	for spec in [[2.95, -3.42, 0.09, pipe_m], [2.72, -3.46, 0.06, pipe2_m],
			[2.52, -3.44, 0.045, pipe_m]]:
		_cyl24(fr, Vector3(_lx(17), y + float(spec[0]), float(spec[1])), float(spec[2]),
			33.0, spec[3], Vector3(0, 0, PI / 2))
	for px in [4.0, 11.0, 19.0, 27.0]:  # 立管+阀门轮
		_cyl24(fr, Vector3(_lx(px), y + 1.45, -3.44), 0.055, 2.9, pipe_m)
		var vw := MeshInstance3D.new()
		var vm := TorusMesh.new()
		vm.inner_radius = 0.10; vm.outer_radius = 0.15
		vm.rings = 16; vm.ring_segments = 8
		vm.material = m.mat_color(Color(0.55, 0.18, 0.14), 0.55, 0.4)
		vw.mesh = vm
		vw.position = Vector3(_lx(px), y + 1.55, -3.30)
		vw.layers = m.L_WORLD
		fr.add_child(vw)
	for vx in [8.0, 22.0]:  # 通风百叶
		m.box(fr, Vector3(_lx(vx), y + 2.55, -3.54), Vector3(1.5, 0.8, 0.08),
			m.mat_color(Color(0.18, 0.20, 0.22), 0.6, 0.5))
		for i in 6:
			m.box(fr, Vector3(_lx(vx), y + 2.28 + i * 0.11, -3.49),
				Vector3(1.36, 0.045, 0.03), m.mat_color(Color(0.38, 0.41, 0.45), 0.5, 0.6),
				m.L_WORLD, Vector3(0.5, 0, 0))
	# 墙面水渍+地面油渍
	_stain(fr, 5.2, y + 1.5, -3.57, 2.6, 2.8, 0.36)
	_stain(fr, 13.5, y + 1.1, -3.57, 3.4, 2.0, 0.30)
	_stain(fr, 24.5, y + 1.7, -3.57, 2.2, 2.6, 0.34)
	_stain(fr, 31.5, y + 0.9, -3.57, 2.8, 1.7, 0.30)
	for spec2 in [[7.6, -0.9, 3.2, 1.4], [15.0, -1.2, 2.4, 1.1], [26.0, -0.7, 2.0, 0.9]]:
		var oq: MeshInstance3D = m.quad(fr, Vector3(_lx(float(spec2[0])), y + 0.015,
			float(spec2[1])), Vector2(float(spec2[2]), float(spec2[3])),
			_stain_mat(0.42))
		oq.rotation.x = -PI / 2.0
		oq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 装卸标线: 车位框+黄黑警戒带+通道箭头
	var line_m: Material = m.mat_color(Color(0.78, 0.66, 0.22), 0.8)
	var white_m: Material = m.mat_color(Color(0.72, 0.74, 0.76), 0.85)
	for lx2 in [5.7, 10.1]:  # 货车车位边线
		m.box(fr, Vector3(_lx(lx2), y + 0.014, -1.9), Vector3(0.12, 0.028, 3.4), line_m)
	m.box(fr, Vector3(_lx(7.9), y + 0.014, -0.28), Vector3(4.5, 0.028, 0.12), line_m)
	for i in 10:  # 警戒斜纹(装卸口前)
		m.box(fr, Vector3(_lx(10.6 + i * 0.52), y + 0.014, -0.55),
			Vector3(0.30, 0.028, 0.62),
			line_m if i % 2 == 0 else m.mat_color(Color(0.08, 0.08, 0.09), 0.9),
			m.L_WORLD, Vector3(0, 0.6, 0))
	for ax in [14.0, 20.0, 26.0]:  # 地面方向箭头
		m.box(fr, Vector3(_lx(ax), y + 0.014, 0.55), Vector3(0.9, 0.028, 0.16), white_m)
		m.box(fr, Vector3(_lx(ax) + 0.55, y + 0.014, 0.55), Vector3(0.42, 0.028, 0.42),
			white_m, m.L_WORLD, Vector3(0, PI / 4.0, 0))
	_label(fr, Vector3(_lx(7.9), y + 0.06, -0.75), "BAY 01", 72,
		Color(0.80, 0.70, 0.30)).rotation.x = -PI / 2.0
	# B1局部灯: 装卸口暖灯+警卫岗台灯光+出口绿灯
	_fl(0, Vector3(_lx(8.0), y + 2.7, -0.9), Color(1.0, 0.78, 0.52), 1.7, 8.5)
	m.box(fr, Vector3(_lx(8.0), y + 3.05, -2.2), Vector3(0.5, 0.16, 0.3),
		m.mat_color(Color(0.20, 0.21, 0.23), 0.5, 0.5))
	_fl(0, Vector3(_lx(28.0), y + 1.7, -2.2), Color(1.0, 0.82, 0.58), 0.75, 5.0)
	var exit_m: StandardMaterial3D = m.mat_color(Color(0.15, 0.75, 0.35), 0.5)
	exit_m.emission_enabled = true
	exit_m.emission = Color(0.15, 0.85, 0.40)
	exit_m.emission_energy_multiplier = 1.3
	m.box(fr, Vector3(_lx(2.6), y + 2.42, -3.50), Vector3(0.85, 0.24, 0.06), exit_m)
	_label(fr, Vector3(_lx(2.6), y + 2.42, -3.45), "EXIT", 64, Color(0.92, 1.0, 0.94))
	# 货车细节: 侧板肋条/后门缝/保险杠/车灯/排气管
	for i in 7:
		m.box(fr, Vector3(_lx(6.15 + i * 0.42), y + 1.35, -1.28),
			Vector3(0.07, 1.82, 0.04), m.mat_color(Color(0.30, 0.34, 0.38), 0.5, 0.4))
	m.box(fr, Vector3(_lx(5.92), y + 1.35, -1.28), Vector3(0.05, 1.86, 0.05),
		m.mat_color(Color(0.14, 0.15, 0.17), 0.6))
	m.box(fr, Vector3(_lx(9.62), y + 0.42, -1.55), Vector3(0.16, 0.28, 1.5),
		m.mat_color(Color(0.18, 0.19, 0.21), 0.5, 0.6))
	var hl: StandardMaterial3D = m.mat_color(Color(0.95, 0.88, 0.62), 0.3)
	hl.emission_enabled = true; hl.emission = Color(1.0, 0.90, 0.62)
	hl.emission_energy_multiplier = 0.9
	m.box(fr, Vector3(_lx(9.58), y + 0.78, -1.62), Vector3(0.07, 0.22, 0.34), hl)
	_cyl24(fr, Vector3(_lx(5.95), y + 0.22, -1.75), 0.05, 0.7,
		m.mat_color(Color(0.35, 0.36, 0.38), 0.45, 0.7), Vector3(0, 0, PI / 2))
	# ---- 1F: 地面分区/玻璃隔断/接待员/局部灯 ----
	fr = _fr(1)
	y = _fy(1)
	# 等候区木地板+接待地毯+员工区深色地胶, 与大堂石材分区
	m.box(fr, Vector3(_lx(20.0), y + 0.012, -1.7), Vector3(9.6, 0.024, 3.6),
		m._pbr_mat("interior_wood_floor", Vector3(4, 1.6, 1),
			Color(0.66, 0.56, 0.46), 0.55))
	m.box(fr, Vector3(_lx(14.6), y + 0.016, -1.15), Vector3(3.4, 0.03, 2.2),
		m.mat_color(Color(0.34, 0.20, 0.20), 0.95))
	m.box(fr, Vector3(_lx(14.6), y + 0.020, -1.15), Vector3(3.1, 0.03, 1.9),
		m.mat_color(Color(0.42, 0.27, 0.25), 0.95))
	m.box(fr, Vector3(_lx(8.0), y + 0.012, -1.7), Vector3(7.6, 0.024, 3.6),
		m.mat_color(Color(0.30, 0.32, 0.34), 0.7))
	for gx in [12.0, 25.0]:  # 玻璃隔断: 员工区|大堂|门禁区房间分界, 中景侧向
		_glass_partition(fr, gx, y)
	# 大堂墙板竖缝+横腰线: 干净体面冷漠的企业墙面, 无污渍
	for px3 in range(5, 34, 4):
		m.box(fr, Vector3(_lx(float(px3)), y + 1.85, -3.585),
			Vector3(0.025, 2.5, 0.02), m.mat_color(Color(0.42, 0.39, 0.35), 0.85))
	m.box(fr, Vector3(_lx(17), y + 2.92, -3.585), Vector3(33.6, 0.035, 0.02),
		m.mat_color(Color(0.42, 0.39, 0.35), 0.85))
	# 胡桃木饰面墙裙(大堂后墙下半)
	m.box(fr, Vector3(_lx(18.5), y + 0.55, -3.57), Vector3(13.0, 1.1, 0.06),
		m._pbr_mat("interior_wood_floor", Vector3(6, 0.5, 1),
			Color(0.45, 0.34, 0.26), 0.6))
	# MEDITECH统一: 柜台/展示架几何字母NIGHTINGALE以铭牌覆盖换掉(Hao 2026-12-25)
	m.box(fr, Vector3(_lx(14.6), y + 0.58, -2.03), Vector3(2.05, 0.40, 0.045),
		m.mat_color(Color(0.16, 0.17, 0.19), 0.42, 0.55))
	_label(fr, Vector3(_lx(14.6), y + 0.58, -2.00), "MEDITECH", 62,
		Color(0.86, 0.88, 0.90))
	m.box(fr, Vector3(_lx(20.15), y + 1.98, -2.42), Vector3(0.72, 0.30, 0.04),
		m.mat_color(Color(0.16, 0.17, 0.19), 0.42, 0.55))
	_label(fr, Vector3(_lx(20.15), y + 1.98, -2.39), "MEDITECH", 34,
		Color(0.86, 0.88, 0.90))
	# 接待员专属64PNG(Hao供包G): 152x168/pixel0.012/offset-4/Y0.984,
	# 柜台东端侧旁站立(柜台封死无有效坐姿且后方只露头肩读不出人物, 不悬空打字), shaded吃吊灯环境光无补光
	receptionist = m.sprite(fr, m._frames("reception-idle"),
		Vector3(_lx(16.35), y + 0.984, -2.45), 0.012, Color(0.94, 0.92, 0.88))
	receptionist.offset = Vector2(-4, 0)
	receptionist.shaded = true
	receptionist_blob = m.blob(fr, Vector3(_lx(16.35), y + 0.02, -2.43), 0.75)
	m._register_char_lighting(receptionist, Color(0.94, 0.92, 0.88), 0.95,
		receptionist_blob)
	# 1F局部灯: 接待吊灯x2+等候落地灯光+海报射灯
	for px2 in [13.8, 15.4]:
		_cyl24(fr, Vector3(_lx(px2), y + 3.05, -2.3), 0.016, 0.65,
			m.mat_color(Color(0.16, 0.16, 0.18), 0.5, 0.6))
		_cyl24(fr, Vector3(_lx(px2), y + 2.68, -2.3), 0.20, 0.20,
			m.mat_color(Color(0.24, 0.20, 0.16), 0.45, 0.6), Vector3.ZERO)
		_fl(1, Vector3(_lx(px2), y + 2.45, -2.15), Color(1.0, 0.82, 0.58), 0.85, 5.5)
	_fl(1, Vector3(_lx(20.0), y + 2.2, -2.0), Color(1.0, 0.85, 0.64), 0.7, 6.0)
	_fl(1, Vector3(_lx(18.6), y + 2.9, -2.6), Color(0.92, 0.96, 1.0), 0.55, 5.0)
	_build_2f_env()

func _build_2f_env() -> void:
	# ---- 2F 环境层(P2-2B2施工包GLB已替换全部程序家具) ----
	# 只留墙面/导引线/冷雾/供冷主管/分区局部灯; 楼梯门禁碰撞通行带不动,
	# 不布怪不触发剧情不改左臂。冷白蓝工业光, 人物吃真实场景光无补光。
	var fr := _fr(2)
	var y := _fy(2)
	var steel: Material = m.mat_color(Color(0.52, 0.58, 0.60), 0.38, 0.65)
	var teal_m: StandardMaterial3D = m.mat_color(Color(0.25, 0.85, 0.80), 0.4)
	teal_m.emission_enabled = true
	teal_m.emission = Color(0.25, 0.85, 0.80)
	teal_m.emission_energy_multiplier = 1.1
	# 墙板竖缝+踢脚冷光带: 平整洁净, 无污渍
	for px3 in range(2, 34, 4):
		m.box(fr, Vector3(_lx(float(px3)), y + 1.85, -3.585),
			Vector3(0.025, 2.5, 0.02), m.mat_color(Color(0.40, 0.47, 0.48), 0.85))
	m.box(fr, Vector3(_lx(17), y + 0.20, -3.57), Vector3(33.6, 0.05, 0.03), teal_m)
	# 地面导引线: 消毒->冷藏->装配一条冷青线, 通行带边缘
	m.box(fr, Vector3(_lx(17), y + 0.014, -1.62), Vector3(31.0, 0.028, 0.09),
		m.mat_color(Color(0.30, 0.62, 0.60), 0.6))
	# 消毒前室暗蓝白顶灯 + AUTHORIZED STAFF墙牌(贴墙非悬浮)
	_fl(2, Vector3(_lx(3.2), y + 2.6, -2.2), Color(0.62, 0.72, 1.0), 0.8, 6.0)
	_sign(fr, 4.2, y + 2.95, "AUTHORIZED STAFF", Color(0.45, 0.65, 0.85), 2.4)
	# 冷藏区: 供冷主管+低层冷雾+冷白蓝光
	_cyl24(fr, Vector3(_lx(10.7), y + 3.05, -3.15), 0.09, 8.6, steel,
		Vector3(0, 0, PI / 2))
	for cx in [7.45, 9.8, 12.15]:
		_cyl24(fr, Vector3(_lx(cx), y + 2.72, -3.15), 0.045, 0.7, steel)
	var mist := StandardMaterial3D.new()
	mist.albedo_color = Color(0.75, 0.88, 0.92, 0.10)
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.roughness = 1.0
	for mx in [8.4, 10.7, 13.0]:
		var mq: MeshInstance3D = m.quad(fr, Vector3(_lx(mx), y + 0.32, -2.15),
			Vector2(2.6, 0.62), mist)
		mq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fl(2, Vector3(_lx(10.7), y + 2.7, -1.9), Color(0.55, 0.90, 0.95), 1.0, 8.0)
	# M04样本柜/M08装配/M09检测/M10成品架: 柜顶灯带(可见光源)+局部冷白光
	var bar_m: StandardMaterial3D = m.mat_color(Color(0.85, 0.97, 1.0), 0.35)
	bar_m.emission_enabled = true
	bar_m.emission = Color(0.65, 0.95, 1.0)
	bar_m.emission_energy_multiplier = 1.2
	for mx2 in [9.8, 18.05, 20.18, 22.08]:
		m.box(fr, Vector3(_lx(mx2), y + 2.38, -2.78), Vector3(1.15, 0.05, 0.10), bar_m)
		_fl(2, Vector3(_lx(mx2), y + 2.45, -1.85), Color(0.70, 0.95, 1.0), 0.65, 4.5)
	# 装配检测冷白光 / 管理室略转冷中性
	_fl(2, Vector3(_lx(20.0), y + 2.7, -1.9), Color(0.80, 0.95, 0.95), 1.05, 8.5)
	_fl(2, Vector3(_lx(28.5), y + 2.6, -2.0), Color(0.88, 0.90, 0.92), 0.75, 7.0)

func _stain_mat(alpha: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = m.load_tex("blob")
	mat.albedo_color = Color(0.04, 0.045, 0.05, alpha)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.18
	return mat


# C2固定攻坚遭遇(B01-E01; E02 BOSS属C3不布): 必经不可绕, 关键永久,
# 清后变可选巡逻(不挡路/不自动触发, 每日<=2收益递减由C1 repeat_day结算)
const ENCOUNTERS := [
	{"id": "B01", "floor": 0, "x": 10.5, "arena": 10.5, "dir": 1,
		"members": ["contractguard"], "xp": 50, "cash": 12,
		"say": [["夜班勤务员", "站住。收货区不许外人进——清单上没有你。"],
			["Hao", "那就别写上去了。"]]},
	{"id": "B02", "floor": 0, "x": 21.8, "arena": 20.5, "dir": 1,
		"members": ["enemy"], "xp": 75, "cash": 22,
		"say": [["清道夫", "员工通道。回头，或者躺下。"],
			["Hao", "我选第三个。"]]},
	{"id": "F01", "floor": 1, "x": 21.5, "arena": 20.0, "dir": -1,
		"members": ["scavshield"], "xp": 100, "cash": 25,
		"say": [["公司白甲盾", "安保检查。停下。"],
			["Hao", "你们前台刚说不要在走廊停留。"]]},
	{"id": "F02", "floor": 1, "x": 8.5, "arena": 8.0, "dir": -1,
		"members": ["contractguard", "enemy"], "xp": 100, "cash": 25,
		"say": [["夜班勤务员", "办公室不许进！"],
			["清道夫", "别废话。一起上——一个一个来。"]]},
	{"id": "M01", "floor": 2, "x": 10.5, "arena": 10.5, "dir": 1,
		"members": ["scavpulse"], "xp": 115, "cash": 30,
		"say": [["公司脉冲手", "冷藏区。编号样本不许看。"],
			["Hao", "我就是来看编号的。"]]},
	{"id": "M02", "floor": 2, "x": 19.7, "arena": 20.0, "dir": 1,
		"members": ["reclaimworker"], "xp": 135, "cash": 35,
		"say": [["R-09", "……别往前了。我欠他们的，停不下来。"],
			["Hao", "那就打完再说。"]]},
	{"id": "M03", "floor": 2, "x": 27.1, "arena": 27.6, "dir": 1,
		"members": ["scavarc"], "xp": 125, "cash": 35,
		"say": [["公司电弧枪", "主管区防卫。最后警告。"],
			["Hao", "收到。"]]},
	{"id": "E01", "floor": 3, "x": 28.1, "arena": 27.7, "dir": -1,
		"members": ["enemy", "scavshield"], "xp": 165, "cash": 45,
		"say": [["清道夫", "档案室。注销记录不是给你看的。"],
			["公司白甲盾", "负责人办公室，也不是。"]]}]
const ENC_SPRITE := {"contractguard": "contractguard-idle-0",
	"enemy": "btp-enemy-idle-0", "scavshield": "btp-scavshield-idle-0",
	"scavpulse": "btp-scavpulse-idle-0", "scavarc": "btp-scavarc-idle-0",
	"reclaimworker": "reclaimworker-idle-0"}
var enc_cool := 0.0  # 撤退后冷却, 防立刻再触发
var enc_pending: Dictionary = {}  # 对话后开战的遭遇

func _enc_cleared(id: String) -> bool:
	return m.cleared_ids.has(id)

func _build_guards() -> void:
	for d in ENCOUNTERS:
		var f := int(d["floor"])
		var who := String((d["members"] as Array)[0])
		var spr: Sprite3D
		if who in ["contractguard", "reclaimworker"]:
			spr = m.sprite(_fr(f), [who + "-idle-0", who + "-idle-1"],
				Vector3(_lx(float(d["x"])), _fy(f) + 0.984, -0.7), 0.012,
				Color(0.92, 0.92, 0.94))
			spr.offset = Vector2(-4, 0)
		else:
			spr = m.sprite(_fr(f), [ENC_SPRITE[who]],
				Vector3(_lx(float(d["x"])), _fy(f) + 1.0, -0.7), 0.024,
				Color(0.88, 0.90, 0.94))
		spr.flip_h = int(d["dir"]) > 0  # 面向来路
		var bl: MeshInstance3D = m.blob(_fr(f),
			Vector3(_lx(float(d["x"])), _fy(f) + 0.02, -0.68), 0.8)
		m.office_guards.append({"id": d["id"], "floor": f, "x": float(d["x"]),
			"arena": float(d["arena"]), "dir": int(d["dir"]),
			"members": d["members"], "xp": int(d["xp"]), "cash": int(d["cash"]),
			"say": d["say"], "defeated": false, "cool": 0.0,
			"spr": spr, "blob": bl})

	boss_spr = m.sprite(_fr(3), ["btp-boss-suit-idle-0", "btp-boss-suit-idle-1",
		"btp-boss-suit-idle-2", "btp-boss-suit-idle-3"],
		Vector3(_lx(17.5), _fy(3) + 1.03, -0.7), 0.019, Color(0.90, 0.90, 0.94))
	boss_spr.flip_h = true  # 面向来路(西)
	boss_blob = m.blob(_fr(3), Vector3(_lx(17.5), _fy(3) + 0.02, -0.68), 0.9)
	refresh_boss()

func refresh_boss() -> void:
	if not boss_spr:
		return
	var cleared: bool = m.cleared_ids.has("E02")
	if cleared:  # 终局倒地帧常驻办公室
		boss_spr.texture = m.load_tex("btp-boss-down-3")
		boss_spr.flip_h = false
		# down-3主体底边在画布114行(118行仅稀疏碎片), 按站立锚点主体悬空
		# 约7cm与影子脱开; 下沉0.06让尸堆实落毯面, 碎片沉入毯下不可见
		boss_spr.position.y = _fy(3) + 0.97
		# 倒地影子(Hao 2026-12-25核查): down-3身体横长bbox x32-136(心84,
		# 画布心96,pixel0.019)长约1.98m, 旧影0.9宽居中只剩尸体下断续黑痕
		# 且与身体有空隙; 影心移至身体心(-0.23)、拉长覆盖全长、z贴身体平面
		if boss_blob:
			boss_blob.scale = Vector3(2.55, 1.0, 2.0)
			boss_blob.position = Vector3(_lx(17.5) - 0.23, _fy(3) + 0.045, -0.70)
	else:
		boss_spr.flip_h = true
		boss_spr.position.y = _fy(3) + 1.03
		# 常服影子: 脚底x~88.5, flip后影心右移0.14对脚心, z贴脚平面不前飘
		if boss_blob:
			boss_blob.scale = Vector3(0.85, 1.0, 0.9)
			boss_blob.position = Vector3(_lx(17.5) + 0.14, _fy(3) + 0.045, -0.74)

func refresh_encounters() -> void:
	# 已清: 实体变巡逻(半透明站位, 不挡路); 未清: 实心守位
	for g in m.office_guards:
		var cleared := _enc_cleared(String(g["id"]))
		g["defeated"] = cleared
		var spr := g["spr"] as Sprite3D
		spr.modulate.a = 0.45 if cleared else 1.0

func _dot(id: String, level: int, x: float, y: float, stand: float,
		action: String, f := -1) -> void:
	m._add_dot(id, level, Vector3(x, y, -0.9), stand, action, 0.0, f)

func _add_dots() -> void:
	_dot("office_in", 0, 26.8, 1.45, 26.8, "office_in")
	# B1
	_dot("office_exit", 4, _lx(1.0), _fy(0) + 1.45, _lx(1.6), "office_exit", 0)
	_dot("office_fire_b1", 4, _lx(2.9), _fy(0) + 1.45, _lx(2.9), "office_fire_b1", 0)
	_dot("office_loot_crate", 4, _lx(8.2), _fy(0) + 1.3, _lx(8.2), "office_loot", 0)
	_dot("office_inv_cargo", 4, _lx(18.7), _fy(0) + 1.3, _lx(18.7), "office_inv", 0)
	_dot("office_loot_manifest", 4, _lx(21.5), _fy(0) + 1.35, _lx(21.5), "office_loot", 0)
	_dot("office_gate_b1", 4, _lx(25.0), _fy(0) + 1.45, _lx(24.1), "office_gate", 0)
	_dot("office_stair_b1", 4, _lx(30.3), _fy(0) + 1.5, _lx(30.3), "office_stair", 0)
	# 1F
	_dot("office_stair_1f_down", 4, _lx(33.4), _fy(1) + 1.5, _lx(33.4), "office_stair", 1)
	_dot("office_reception", 4, _lx(14.6), _fy(1) + 1.55, _lx(14.6),
		"office_reception", 1)
	_dot("office_inv_promo", 4, _lx(19.0), _fy(1) + 1.45, _lx(19.0), "office_inv", 1)
	_dot("office_gate_1f", 4, _lx(12.0), _fy(1) + 1.45, _lx(12.9), "office_gate", 1)
	_dot("office_inv_personnel", 4, _lx(8.0), _fy(1) + 1.35, _lx(8.0), "office_inv", 1)
	_dot("office_loot_1f", 4, _lx(6.0), _fy(1) + 1.3, _lx(6.0), "office_loot", 1)
	_dot("office_stair_1f_up", 4, _lx(3.7), _fy(1) + 1.5, _lx(3.7), "office_stair", 1)
	# 2F
	_dot("office_stair_2f_down", 4, _lx(0.65), _fy(2) + 1.5, _lx(0.65), "office_stair", 2)
	_dot("office_gate_2f", 4, _lx(6.0), _fy(2) + 1.45, _lx(5.1), "office_gate", 2)
	_dot("office_inv_cold", 4, _lx(9.8), _fy(2) + 1.45, _lx(9.8), "office_inv", 2)
	_dot("office_loot_parts", 4, _lx(19.0), _fy(2) + 1.35, _lx(19.0), "office_loot", 2)
	_dot("office_inv_research", 4, _lx(22.08), _fy(2) + 1.35, _lx(22.08), "office_inv", 2)
	_dot("office_inv_mgmt", 4, _lx(27.05), _fy(2) + 1.35, _lx(27.05), "office_inv", 2)
	_dot("office_stair_2f_up", 4, _lx(30.3), _fy(2) + 1.5, _lx(30.3), "office_stair", 2)
	# 3F
	_dot("office_stair_3f_down", 4, _lx(33.4), _fy(3) + 1.5, _lx(33.4), "office_stair", 3)
	_dot("office_inv_archive", 4, _lx(28.5), _fy(3) + 1.45, _lx(28.5), "office_inv", 3)
	_dot("office_loot_archive", 4, _lx(30.8), _fy(3) + 1.35, _lx(30.8), "office_loot", 3)
	_dot("office_boss_hook", 4, _lx(17.5), _fy(3) + 1.5, _lx(17.5), "office_boss_hook", 3)
	for d in ENCOUNTERS:  # 已清巡逻点选开打(无圆点, 点敌人本身)
		_dot("office_patrol_" + String(d["id"]), 4, _lx(float(d["x"])),
			_fy(int(d["floor"])) + 1.5,
			_lx(float(d["x"]) - float(d["dir"]) * 1.6),
			"office_patrol", int(d["floor"]))
	_dot("office_shortcut_unlock", 4, _lx(5.9), _fy(3) + 1.45, _lx(5.9),
		"office_shortcut_unlock", 3)
	_dot("office_fire_3f", 4, _lx(2.9), _fy(3) + 1.45, _lx(2.9), "office_fire_3f", 3)

func _apply_gates() -> void:
	for id in gates:
		var g: Dictionary = gates[id]
		var open: bool = bool(g["open"]) or (id == "fire" and m.office_shortcut)
		(g["leaf"] as Node3D).rotation.y = deg_to_rad(float(g.get("open_rot", -96.0))) if open else 0.0

func can_cross(old_x: float, new_x: float) -> bool:
	# 门禁+未清遭遇阻挡: 主线必过, 不许潜入绕路(撤回原路放行)
	if m.hero_level != 4:
		return true
	for g in m.office_guards:
		if int(g["floor"]) != m.office_floor or _enc_cleared(String(g["id"])):
			continue
		var gx2 := _lx(float(g["x"]))
		var dir := int(g["dir"])
		if dir > 0 and old_x < gx2 and new_x >= gx2: return false
		if dir < 0 and old_x > gx2 and new_x <= gx2: return false
	for id in gates:
		var g: Dictionary = gates[id]
		if int(g["floor"]) != m.office_floor:
			continue
		var open: bool = bool(g["open"]) or (id == "fire" and m.office_shortcut)
		if open:
			continue
		var gx := _lx(float(g["x"]))
		if (old_x < gx and new_x >= gx) or (old_x > gx and new_x <= gx):
			return false
	return true

func _say(lines: Array) -> void:
	m._p14_say(lines)

func _goto_floor(f: int, lx: float) -> void:
	stair_active = false
	m.office_hero_z = 0.2
	m.office_hero_y = -999.0
	m.office_floor = f
	_apply_floor_dim()
	visited[f] = true
	m.office_stage = maxi(m.office_stage, f + 1)
	m.hero_x = _lx(lx)
	m.hero_floor = _fy(f)
	m.cam_floor = m.hero_floor
	m._cancel_nav()
	m._apply_level_visibility()
	m._p14_save()

func _start_stair(pts: Array, to_f: int, say: Array = []) -> void:
	# 真实走梯: 路点(局部x,脚高,z)逐段走, 不白点传送
	m._cancel_nav()
	stair_pts = pts
	stair_i = 0
	stair_from = m.office_floor
	stair_to = to_f
	stair_say = say
	stair_path_len = 0.0
	stair_max_rise = 0.0
	stair_active = true
	_apply_floor_dim()

func _pair_pts(pair: Array, up: bool) -> Array:
	var dir := float(pair[1])
	var bx := float(pair[2]); var tx := float(pair[3])
	var run := _stair_run(pair)
	var y0 := _fy(int(pair[0])); var y1 := _fy(int(pair[0]) + 1)
	if up:
		return [Vector3(bx, y0, STAIR_Z),
			Vector3(run.x, y0 + 0.06, STAIR_Z),
			Vector3(run.y, y1 + 0.02, STAIR_Z),
			Vector3(tx, y1, STAIR_Z), Vector3(tx, y1, 0.2)]
	return [Vector3(tx, y1, STAIR_Z),
		Vector3(run.y, y1 - 0.04, STAIR_Z),
		Vector3(run.x, y0 + 0.10, STAIR_Z),
		Vector3(bx, y0, STAIR_Z), Vector3(bx, y0, 0.2)]

func _fire_pts(down: bool) -> Array:
	# 消防梯: 进井道->下/上半段->井道内过渡->另一端半段->出井道
	if down:
		return [Vector3(2.9, _fy(3), -2.9), Vector3(0.9, _fy(3) - 1.56, -2.9),
			Vector3(0.9, _fy(0) + 1.56, -2.9), Vector3(2.9, _fy(0), -2.9),
			Vector3(2.9, _fy(0), 0.2)]
	return [Vector3(2.9, _fy(0), -2.9), Vector3(0.9, _fy(0) + 1.56, -2.9),
		Vector3(0.9, _fy(3) - 1.56, -2.9), Vector3(2.9, _fy(3), -2.9),
		Vector3(2.9, _fy(3), 0.2)]

func stair_step(delta: float) -> void:
	if not stair_active or stair_i >= stair_pts.size():
		return
	var target: Vector3 = stair_pts[stair_i]
	var cur := Vector3(m.hero_x - m.OFF_X,
		m.office_hero_y if m.office_hero_y > -100.0 else _fy(m.office_floor),
		m.office_hero_z)
	var d := target - cur
	var horiz := Vector2(d.x, d.z).length()
	var speed := 3.4 if m.hero_running else 2.3
	var step := speed * delta
	if horiz <= step or horiz < 0.001:
		stair_path_len += horiz
		m.hero_dist += absf(d.z)  # x距离由_set_state计, z在此计防滑步
		cur = target
		stair_i += 1
	else:
		var k := step / horiz
		stair_path_len += step
		m.hero_dist += absf(d.z) * k
		cur += d * k
	if absf(d.x) > 0.01:
		m.hero_dir = 1 if d.x > 0.0 else -1
	m.hero_x = _lx(cur.x)
	m.office_hero_z = cur.z
	m.office_hero_y = cur.y
	m.hero_floor = cur.y
	stair_max_rise = maxf(stair_max_rise, absf(cur.y - _fy(stair_from)))
	# 过半切换楼层归属(两层全程不压暗, 警卫/标记按新层)
	var mid := (_fy(stair_from) + _fy(stair_to)) * 0.5
	if (stair_to > stair_from and cur.y >= mid) or \
			(stair_to < stair_from and cur.y <= mid):
		if m.office_floor != stair_to:
			m.office_floor = stair_to
			visited[stair_to] = true
			m.office_stage = maxi(m.office_stage, stair_to + 1)
			m._apply_level_visibility()
	if stair_i >= stair_pts.size():
		stair_active = false
		m.office_floor = stair_to
		visited[stair_to] = true
		m.office_stage = maxi(m.office_stage, stair_to + 1)
		m.office_hero_y = -999.0
		m.office_hero_z = 0.2
		m.hero_floor = _fy(stair_to)
		_apply_floor_dim()
		m._apply_level_visibility()
		m._p14_save()
		if not stair_say.is_empty():
			_say(stair_say)
			stair_say = []

func dot_action(cd: Dictionary) -> void:
	var id := String(cd["id"])
	match String(cd["action"]):
		"office_in":
			if not (m.story_dead and m.p14_stage >= 5 and m.battle_done):
				_say([["Hao", "側門鎖著。阿May的線索還沒對上，先別打草驚蛇。"]])
				return
			m.hero_level = 4
			m.hero_zoff = 0.0
			_goto_floor(0, 1.6)
			_say([["Hao", "側門沒鎖死。地下車庫……貨車還熱著，這裡根本沒停業。"]])
		"office_exit":
			m.hero_level = 0
			m.hero_x = 26.8
			m.hero_floor = 0.0
			m.cam_floor = 0.0
			m._cancel_nav()
			m._apply_level_visibility()
			m._p14_save()
			m._c3_exit_office()
		"office_fire_b1":
			if m.office_shortcut:
				_start_stair(_fire_pts(false), 3,
					[["Hao", "消防梯。直上三樓。"]])
			else:
				_say([["Hao", "消防門從裡面閂死了。這邊打不開——得從樓上那側開。"]])
		"office_fire_3f":
			if m._c3_fire_unlock():
				pass  # M076解锁对话后再次点击真实走梯下B1
			elif m.office_shortcut:
				_start_stair(_fire_pts(true), 0,
					[["Hao", "消防梯直下車庫側門。撤。"]])
			else:
				_say([["Hao", "消防門閂著。先把門閂打開。"]])
		"office_shortcut_unlock":
			if m._c3_fire_unlock():
				pass
			elif not m.office_shortcut:
				m.office_shortcut = true
				gates["fire"]["open"] = true
				_apply_gates()
				m._p14_save()
				_say([["Hao", "門閂鏽死了……開了。這條消防通道通到車庫側門，以後進出不用再爬四層。"]])
		"office_stair":
			match id:
				"office_stair_b1": _start_stair(_pair_pts(STAIR_PAIRS[0], true), 1)
				"office_stair_1f_down": _start_stair(_pair_pts(STAIR_PAIRS[0], false), 0)
				"office_stair_1f_up": _start_stair(_pair_pts(STAIR_PAIRS[1], true), 2)
				"office_stair_2f_down": _start_stair(_pair_pts(STAIR_PAIRS[1], false), 1)
				"office_stair_2f_up": _start_stair(_pair_pts(STAIR_PAIRS[2], true), 3)
				"office_stair_3f_down": _start_stair(_pair_pts(STAIR_PAIRS[2], false), 2)
		"office_gate":
			var gid: String = {"office_gate_b1": "b1_staff", "office_gate_1f": "f1_iso",
				"office_gate_2f": "f2_decon"}[id]
			if bool(gates[gid]["open"]):
				_say([["Hao", "門禁已經開了。"]])
			elif gid == "f1_iso" and not keycard:
				_say([["Hao", "隔離門要刷員工卡。卡應該在樓下收貨那邊。"]])
			else:
				gates[gid]["open"] = true
				_apply_gates()
				m._p14_save()
				_say([["Hao", "門禁開了。"]])
		"office_loot":
			if m.office_loot.has(id):
				return
			m.office_loot[id] = true
			match id:
				"office_loot_crate":
					m.p14_inv["bandage"] = int(m.p14_inv.get("bandage", 0)) + 1
					_say([["Hao", "密封箱裡是醫療耗材。拿一卷繃帶，不多拿，免得被發現。"]])
				"office_loot_manifest":
					keycard = true
					evidence["manifest"] = true
					_say([["Hao", "運貨單……編號和日期都對不上「停業」。抽屜裡還有張員工卡，先借用。"]])
				"office_loot_1f":
					m.p14_money += 40
					_say([["Hao", "辦公桌抽屜裡的零錢。€40。"]])
				"office_loot_parts":
					m.p14_inv["part_sensor"] = int(m.p14_inv.get("part_sensor", 0)) + 1
					_say([["Hao", "零件庫的傳感器，成色新。老周那邊能賣錢，也能自己留著。"]])
				"office_loot_archive":
					m.p14_money += 60
					evidence["archive_cash"] = true
					_say([["Hao", "檔案櫃夾層裡的現金。€60。誰會把錢藏在註銷紀錄旁邊。"]])
			m._update_p14_hud()
			m._p14_save()
		"office_inv":
			if id == "office_inv_archive" and m._c3_archive():
				evidence[id] = true
				m._p14_save()
				return
			var first: bool = not evidence.has(id)
			evidence[id] = true
			var lines := {
				"office_inv_cargo": "密封箱標籤只有編號和溫度要求。冷鏈貨物——這不是普通醫療器械的運法。",
				"office_inv_promo": "「讓生命延續」。宣傳牆擦得一塵不染，停業多年的公司不會有人天天擦牆。",
				"office_inv_personnel": "人員資料只有名字和工號，沒有照片。好幾頁的離職日期是同一天。",
				"office_inv_cold": "冷藏容器編號 K-17 起。溫度、入庫日期、來源欄全是空的——或者說，故意不寫。",
				"office_inv_research": "裝配記錄：左臂義肢，批量。檢測標準那欄寫的是「神經接駁相容性」。",
				"office_inv_mgmt": "管理室排班表排到了下個月。值班的人比樓下警衛還多。",
				"office_inv_archive": "身份註銷紀錄。一頁一個人，註銷日期之後，醫療檔案還在繼續更新。",
			}
			_say([["Hao", String(lines.get(id, "……"))]])
			if first:
				m._p14_save()
		"office_reception":
			# 职业冷淡接待; badge只表现核验, 不改门禁/剧情/存档(供包规范)
			if keycard:
				rec_one_shot = "badge"; rec_one_shot_t = 3.2
				_say([["接待員", "員工卡。……系統裡查不到你的排班。"],
					["接待員", "隔離門在左手邊。不要在走廊停留。"],
					["Hao", "（她把卡推回來，沒有多問。也不看我的臉。）"]])
			else:
				rec_one_shot = "talk"; rec_one_shot_t = 3.2
				_say([["接待員", "MEDITECH 前台。沒有預約的話，請先登記。"],
					["接待員", "隔離區只對持卡員工開放。"],
					["Hao", "（停業多年的公司，前台還在按流程說話。）"]])
		"office_guard":
			_say([["Hao", "警衛在巡邏。現在不是動手的時候——先摸清這棟樓。"]])
		"office_boss_hook":
			evidence["boss_office"] = true
			m._c3_boss_hook()  # 未满足提示缺什么; 满足走谈判/确认, 不直接开战
			m._p14_save()

func tick(delta: float) -> void:
	if street_door:
		street_door.visible = m.hero_level == 0
	if m.hero_level != 4:
		return
	_apply_floor_dim()
	_tick_receptionist(delta)
	# C2遭遇: 未清走近自动触发(对话->强制交锋); 已清巡逻点选才打
	if boss_spr:
		# 战斗中常服实体隐藏: 已变身为战斗BOSS, 不留第二个常服身影+双影子;
		# 战败/撤退后恢复常服, 胜利后refresh_boss切倒地实体
		var boss_vis: bool = m.office_floor == 3 and not m.battle_active
		boss_spr.visible = boss_vis
		boss_blob.visible = boss_vis
		if boss_vis and not m.cleared_ids.has("E02") and not m.battle_active:
			boss_spr.texture = m.load_tex("btp-boss-suit-idle-%d" % (int(m.t_now * 1.6) % 4))
	enc_cool = maxf(0.0, enc_cool - delta)
	if not enc_pending.is_empty() and not m.exam_active and not m.battle_active:
		var spec: Dictionary = enc_pending
		enc_pending = {}
		m._start_office_encounter(spec)
		return
	for g in m.office_guards:
		var spr := g["spr"] as Sprite3D
		var on_floor: bool = int(g["floor"]) == m.office_floor
		spr.visible = on_floor
		(g["blob"] as MeshInstance3D).visible = on_floor
		if not on_floor or m.battle_active or stair_active or m.exam_active:
			continue
		var dist: float = absf(m.hero_x - _lx(float(g["x"])))
		var cleared := _enc_cleared(String(g["id"]))
		if not cleared and enc_cool <= 0.0 and dist < 1.35 and m.arm_state == "intact":
			# 必须先打前一场: 顺序校验(前置未清不触发本场, 屏障也挡不住捷径误入)
			var idx := ENCOUNTERS.find_custom(func(e): return e["id"] == g["id"])
			if idx > 0 and not _enc_cleared(String(ENCOUNTERS[idx - 1]["id"])):
				continue
			enc_pending = g
			_say(g["say"])
			return

func _set_rec_act(act: String) -> void:
	if rec_act == act or not receptionist:
		return
	rec_act = act
	rec_phase = 0.0
	receptionist.set_meta("frames", m._frames("reception-" + act))
	m._anim_smooth(receptionist, 0.0)

func _tick_receptionist(delta: float) -> void:
	# 柜台状态机: 待机->电话->待机->指路; 玩家近柜台转talk面向玩家;
	# 对话核验badge/talk优先。只站柜台后, 不走动不滑步。
	if not receptionist:
		return
	rec_t += delta
	if rec_one_shot_t > 0.0:
		rec_one_shot_t -= delta
	var near: bool = m.office_floor == 1 and absf(m.hero_x - _lx(14.6)) < 2.3
	if rec_one_shot_t > 0.0:
		_set_rec_act(rec_one_shot)
	elif near and not m.battle_active:
		_set_rec_act("talk")
	else:
		var cyc := fmod(rec_t, 30.0)
		_set_rec_act("idle" if cyc < 11.0 else ("phone" if cyc < 19.0
			else ("idle" if cyc < 26.0 else "point")))
	if rec_act in ["talk", "badge", "point"] and m.office_floor == 1:
		receptionist.flip_h = m.hero_x < receptionist.position.x
	rec_phase += delta * 1.7
	m._anim_smooth(receptionist, rec_phase)

func save_dict() -> Dictionary:
	var gd := {}
	for id in gates:
		gd[id] = bool(gates[id]["open"])
	var defeated := {}
	for g in m.office_guards:
		defeated[String(g["id"])] = bool(g["defeated"])
	return {"floor": m.office_floor, "stage": m.office_stage,
		"shortcut": m.office_shortcut, "loot": m.office_loot.duplicate(),
		"gates": gd, "evidence": evidence.duplicate(), "keycard": keycard,
		"visited": visited.duplicate(), "defeated": defeated}

func load_dict(d: Dictionary) -> void:
	m.office_floor = clampi(int(d.get("floor", 0)), 0, 3)
	m.office_stage = int(d.get("stage", 0))
	m.office_shortcut = bool(d.get("shortcut", false))
	m.office_loot = (d.get("loot", {}) as Dictionary).duplicate()
	evidence = (d.get("evidence", {}) as Dictionary).duplicate()
	keycard = bool(d.get("keycard", false))
	visited = (d.get("visited", {}) as Dictionary).duplicate()
	var gd: Dictionary = d.get("gates", {})
	for id in gates:
		gates[id]["open"] = bool(gd.get(id, false))
	var defeated: Dictionary = d.get("defeated", {})
	for g in m.office_guards:
		g["defeated"] = _enc_cleared(String(g["id"])) \
			or bool(defeated.get(String(g["id"]), false))
	refresh_encounters()
	_apply_gates()

# ---------------- OFFICETEST（真实点击流，无 SKIP） ----------------
func _click(id: String) -> void:
	m._click_dot(id)
	m._nav_until_done()
	m._click_dot(id)
	m._nav_until_done()
	m._p14_finish_dialogue()

func run_test() -> void:
	if test_done:
		return
	test_done = true
	var fails := 0
	DirAccess.remove_absolute("user://nightingale_p14.cfg")
	m._p14_setup_free()
	m.story_dead = true
	m.p14_stage = 5
	m.battle_done = true
	m.p14_money = 100
	m.office_floor = 0
	m.office_stage = 0
	m.office_shortcut = false
	m.office_loot = {}
	evidence = {}
	keycard = false
	visited = {}
	for id in gates:
		gates[id]["open"] = false
	for g in m.office_guards:
		g["defeated"] = false
		m.cleared_ids[String(g["id"])] = true  # 路线测试预清; C2断言在末尾单独验
	refresh_encounters()
	_apply_gates()
	m.hero_level = 0
	m.hero_x = 24.0
	m.hero_zoff = 0.0
	m._apply_level_visibility()
	if not street_door.visible:
		fails += 1; print("FAIL office street door visible")
	# 1 侧门进入 B1
	_click("office_in")
	if m.hero_level != 4 or m.office_floor != 0 or not root.visible:
		fails += 1; print("FAIL office enter level=", m.hero_level, " floor=", m.office_floor)
	# 2 捷径初始锁闭（B1 侧打不开 + 3F 消防门挡路在后面验）
	_click("office_fire_b1")
	if m.office_floor != 0 or m.office_shortcut:
		fails += 1; print("FAIL office shortcut locked at B1")
	# 3 B1 搜刮+调查+拿员工卡（一次性）
	_click("office_loot_crate")
	_click("office_inv_cargo")
	_click("office_loot_manifest")
	if not keycard or not evidence.has("manifest"):
		fails += 1; print("FAIL office keycard/manifest")
	var band0: int = int(m.p14_inv.get("bandage", 0))
	dot_action({"id": "office_loot_crate", "action": "office_loot"})
	if int(m.p14_inv.get("bandage", 0)) != band0:
		fails += 1; print("FAIL office loot repeat refresh")
	# 4 B1 门禁阻挡：未开穿不过，开后可过
	m.hero_x = _lx(24.0)
	m._move_hero(2.0)
	if m.hero_x >= _lx(25.0):
		fails += 1; print("FAIL office b1 gate blocks x=", m.hero_x)
	_click("office_gate_b1")
	m.hero_x = _lx(24.0)
	m._move_hero(2.0)
	if m.hero_x < _lx(25.5):
		fails += 1; print("FAIL office b1 gate open pass x=", m.hero_x)
	# 5 逐层上行 B1->1F
	_click("office_stair_b1")
	if m.office_floor != 1 or absf(m.hero_x - _lx(33.4)) > 0.15 			or stair_path_len < 4.0 or stair_max_rise < 3.0:
		fails += 1; print("FAIL office walk stair to 1F floor=", m.office_floor,
			" x=", m.hero_x - m.OFF_X, " path=", stair_path_len,
			" rise=", stair_max_rise)
	# 6 1F 隔离门：有卡开门（无卡拒绝在逻辑层验）
	var saved_key: bool = keycard
	keycard = false
	dot_action({"id": "office_gate_1f", "action": "office_gate"})
	m._p14_finish_dialogue()
	if bool(gates["f1_iso"]["open"]):
		fails += 1; print("FAIL office 1F gate needs keycard")
	keycard = saved_key
	_click("office_inv_promo")
	_click("office_gate_1f")
	if not bool(gates["f1_iso"]["open"]):
		fails += 1; print("FAIL office 1F gate open with keycard")
	_click("office_inv_personnel")
	_click("office_loot_1f")
	# 7 1F->2F，消毒门禁，冷藏/车间调查搜刮
	_click("office_stair_1f_up")
	if m.office_floor != 2:
		fails += 1; print("FAIL office stair to 2F")
	# P2-2B2: 13装配+证据预留Marker在场(包内实际7处, 只预留不触发剧情)
	var m_cnt := 0
	var ev_cnt := 0
	if props_2f:
		for c in props_2f.get_children():
			if String(c.name).begins_with("M") and c is Node3D and not (c is Marker3D):
				m_cnt += 1
			if c is Marker3D:
				ev_cnt += 1
	if m_cnt != 13 or ev_cnt < 6:
		fails += 1; print("FAIL office 2F props m=", m_cnt, " ev=", ev_cnt)
	m.hero_x = _lx(5.0)
	m._move_hero(2.0)
	if m.hero_x >= _lx(6.0):
		fails += 1; print("FAIL office 2F decon blocks")
	_click("office_gate_2f")
	_click("office_inv_cold")
	_click("office_loot_parts")
	_click("office_inv_research")
	_click("office_inv_mgmt")
	# 8 2F->3F，档案/BOSS场预留（不触发战斗）
	_click("office_stair_2f_up")
	if m.office_floor != 3:
		fails += 1; print("FAIL office stair to 3F")
	_click("office_inv_archive")
	_click("office_loot_archive")
	_click("office_boss_hook")
	if m.battle_active or m.pending_choice == "story_M070":
		fails += 1; print("FAIL office boss hook unmet must not start battle/negotiation")
	if not boss_spr:
		fails += 1; print("FAIL office boss suit entity missing")
	# 9 消防门未解锁挡西端，内侧解锁后永久双向
	m.hero_x = _lx(6.0)
	m._move_hero(-2.0)
	if m.hero_x <= _lx(5.0):
		fails += 1; print("FAIL office fire gate blocks before unlock")
	_click("office_shortcut_unlock")
	if not m.office_shortcut:
		fails += 1; print("FAIL office shortcut unlock")
	_click("office_fire_3f")
	if m.office_floor != 0:
		fails += 1; print("FAIL office shortcut 3F->B1 floor=", m.office_floor)
	_click("office_fire_b1")
	if m.office_floor != 3:
		fails += 1; print("FAIL office shortcut B1->3F floor=", m.office_floor)
	# 10 原路返回 3F->2F->1F->B1->街道
	_click("office_stair_3f_down")
	_click("office_stair_2f_down")
	_click("office_stair_1f_down")
	if m.office_floor != 0:
		fails += 1; print("FAIL office return route floor=", m.office_floor)
	_click("office_exit")
	if m.hero_level != 0 or absf(m.hero_x - 26.8) > 0.2:
		fails += 1; print("FAIL office exit to street level=", m.hero_level)
	# 11 存档/读档：楼层位置门禁捷径调查搜刮击败不刷新
	m.office_guards[0]["defeated"] = true
	_click("office_in")
	_click("office_fire_b1")  # 捷径直达 3F
	m.hero_x = _lx(17.5)
	m._p14_save()
	var money0: int = m.p14_money
	m.office_floor = 0
	m.office_shortcut = false
	m.office_loot = {}
	evidence = {}
	keycard = false
	for id in gates:
		gates[id]["open"] = false
	m.office_guards[0]["defeated"] = false
	m.cleared_ids.erase("B01")
	m.hero_level = 0
	if not m._p14_load():
		fails += 1; print("FAIL office load returns false")
	m._p14_finish_dialogue()
	if m.hero_level != 4 or m.office_floor != 3 or not m.office_shortcut \
			or not keycard or not m.office_loot.has("office_loot_archive") \
			or not evidence.has("office_inv_archive") \
			or not bool(gates["f1_iso"]["open"]) \
			or not bool(m.office_guards[0]["defeated"]) \
			or m.p14_money != money0:
		fails += 1; print("FAIL office save/load state floor=", m.office_floor,
			" shortcut=", m.office_shortcut, " keycard=", keycard,
			" loot=", m.office_loot.keys(), " money=", m.p14_money)
	# 读档后搜刮不刷新
	dot_action({"id": "office_loot_archive", "action": "office_loot"})
	if m.p14_money != money0:
		fails += 1; print("FAIL office loot refresh after load")
	# 12 原街区回归：离楼回夜市可达安全屋方向（街道移动钳制）
	_click("office_fire_3f")
	_click("office_exit")
	m.hero_x = 26.8
	m._move_hero(-5.0)
	if m.hero_level != 0 or m.hero_x > 22.0:
		fails += 1; print("FAIL office street regression x=", m.hero_x)
	# 13 接待员专属帧/状态机/对话(不改门禁存档)
	var rfr: Array = receptionist.get_meta("frames")
	if not String(rfr[0]).begins_with("reception-") or not receptionist.shaded \
			or absf(receptionist.pixel_size - 0.012) > 0.001 \
			or receptionist.offset != Vector2(-4, 0):
		fails += 1; print("FAIL office receptionist frames/shaded/pixel")
	var gate_before: bool = bool(gates["f1_iso"]["open"])
	dot_action({"id": "office_reception", "action": "office_reception"})
	if rec_one_shot not in ["talk", "badge"] \
			or bool(gates["f1_iso"]["open"]) != gate_before:
		fails += 1; print("FAIL office reception dialogue/gate unchanged")
	m._p14_finish_dialogue()
	_tick_receptionist(0.1)
	if not String(receptionist.texture.resource_path).contains("reception-"):
		fails += 1; print("FAIL office receptionist texture")
	# 13b P2-2B3 3F: 13装配在场, BOSS场核心X14-21无实体家具(地毯/窗框视觉件除外)
	var e_cnt := 0
	if props_3f:
		for c in props_3f.get_children():
			if String(c.name).begins_with("E") and c is Node3D \
					and not (c is Marker3D):
				e_cnt += 1
				var cx: float = (c as Node3D).position.x
				if cx > 14.0 and cx < 21.0 and not \
						String(c.name).substr(0, 3) in ["E04", "E05", "E06", "E07"]:
					fails += 1; print("FAIL office 3F arena blocked ", c.name)
	if e_cnt != 13:
		fails += 1; print("FAIL office 3F props e=", e_cnt)
	# 14 楼梯成对(Hao 2026-12-25): 三组上下同位+平台+楼板开口+扶手,
	# 人物真实走梯(路程/爬升断言), 消防梯独立井道
	for pi in 3:
		var pair: Array = STAIR_PAIRS[pi]
		var f0 := int(pair[0])
		var gp: Node = _fr(f0).get_node_or_null("StairPair%d" % f0)
		var gt: Node = _fr(f0 + 1).get_node_or_null("StairTop%d" % (f0 + 1))
		if gp == null or gt == null:
			fails += 1; print("FAIL office stair pair missing ", pi); continue
		var s0: Node3D = gp.get_node("Step0")
		var s10: Node3D = gp.get_node("Step10")
		var run := _stair_run(pair)
		if not (s10.position.y > s0.position.y + 2.8
				and signf(s10.position.x - s0.position.x) == float(pair[1])
				and absf(s0.position.z - STAIR_Z) < 0.01
				and s0.position.x > _lx(minf(run.x, run.y)) - 0.3
				and s0.position.x < _lx(maxf(run.x, run.y)) + 0.3):
			fails += 1; print("FAIL office stair pair slope ", pi)
		var op: Array = slab_openings.get(f0 + 1, [])
		if op.is_empty() or absf(float(op[0]) - minf(run.x, run.y)) > 0.01 \
				or absf(float(op[1]) - maxf(run.x, run.y)) > 0.01:
			fails += 1; print("FAIL office slab opening ", pi, " ", op)
	if _fr(3).get_node_or_null("FireShaft3") == null \
			or _fr(0).get_node_or_null("FireShaft0") == null:
		fails += 1; print("FAIL office fire shaft missing")
	if stair_active or absf(m.office_hero_z - 0.2) > 0.01:
		fails += 1; print("FAIL office stair transit end z=", m.office_hero_z)
	# 15 C2固定布怪: 8场坐标/奖励/成员, 未清屏障挡路, 清后巡逻不挡, 顺序
	var expect := {"B01": [50, 12], "B02": [75, 22], "F01": [100, 25],
		"F02": [100, 25], "M01": [115, 30], "M02": [135, 35],
		"M03": [125, 35], "E01": [165, 45]}
	if m.office_guards.size() != 8:
		fails += 1; print("FAIL c2 encounter count ", m.office_guards.size())
	for g in m.office_guards:
		var e: Array = expect.get(String(g["id"]), [])
		if e.is_empty() or int(g["xp"]) != int(e[0]) or int(g["cash"]) != int(e[1]):
			fails += 1; print("FAIL c2 reward ", g["id"])
	m.hero_level = 4; m.office_floor = 0
	m.cleared_ids.erase("B01")
	if can_cross(_lx(9.0), _lx(12.0)):
		fails += 1; print("FAIL c2 B01 barrier must block east")
	if not can_cross(_lx(12.0), _lx(9.0)):
		fails += 1; print("FAIL c2 retreat west must pass")
	m.cleared_ids["B01"] = true
	if not can_cross(_lx(9.0), _lx(12.0)):
		fails += 1; print("FAIL c2 cleared patrol must not block")
	refresh_encounters()
	if not bool(m.office_guards[0]["defeated"]):
		fails += 1; print("FAIL c2 cleared permanent flag")
	print("OFFICETEST ", "PASS" if fails == 0 else "FAIL %d" % fails,
		" enter-floors-gates-shortcut-return-save-load-street-reception")
	m.get_tree().quit()

# ---------------- OFFICEDEMO：全程行走捕获 ----------------
const DEMO_ROUTE := [
	[0, 1.6], [0, 8.2], [0, 21.5], [0, 24.1], [0, 30.3],
	[1, 33.4], [1, 19.0], [1, 12.9], [1, 8.0], [1, 3.7],
	[2, 0.65], [2, 5.1], [2, 9.8], [2, 19.0], [2, 27.05], [2, 30.3],
	[3, 33.4], [3, 28.5], [3, 17.5], [3, 5.9], [3, 2.9], [0, 2.9], [0, 1.6]]

func run_demo(delta: float) -> void:
	demo_frame += 1
	_apply_floor_dim()
	if demo_frame == 1:
		m.story_dead = true
		m.p14_stage = 5
		m.battle_done = true
		m.hero_level = 4
		m.office_floor = 0
		m.hero_x = _lx(1.6)
		m.hero_floor = _fy(0)
		m.cam_floor = m.hero_floor
		m.hero_running = true
		for g in m.office_guards: m.cleared_ids[String(g["id"])] = true
		refresh_encounters()
		visited[0] = true
		m._apply_level_visibility()
		DirAccess.make_dir_recursive_absolute("res://capture")
	if demo_step >= DEMO_ROUTE.size():
		demo_t += delta
		m.cam_floor = lerpf(m.cam_floor, m.hero_floor, minf(delta * 3.0, 1.0))
		m._set_state(m.t_now + delta)
		if demo_frame % 3 == 0:
			m.get_viewport().get_texture().get_image().save_png(
				"res://capture/officeframe_%04d.png" % (demo_frame / 3))
		if demo_t < 1.2:
			return
		print("OFFICEDEMO DONE frames=", demo_frame)
		m.get_tree().quit()
		return
	var target: Array = DEMO_ROUTE[demo_step]
	var tf := int(target[0])
	var tx := _lx(float(target[1]))
	if stair_active:
		stair_step(delta)
		if not stair_active:
			demo_step += 1
	elif tf != m.office_floor:
		# 真实走梯/消防梯过渡(不传送)
		if demo_step == DEMO_ROUTE.size() - 2 and not m.office_shortcut:
			m.office_shortcut = true
			gates["fire"]["open"] = true
			_apply_gates()
		var prev: Array = DEMO_ROUTE[demo_step - 1]
		var pf := int(prev[0])
		if absi(tf - pf) > 1:
			_start_stair(_fire_pts(tf < pf), tf)
		else:
			var pair: Array = STAIR_PAIRS[mini(pf, tf)]
			_start_stair(_pair_pts(pair, tf > pf), tf)
	else:
		var dx: float = tx - m.hero_x
		if absf(dx) < 0.12:
			# 到点触发对应交互（开门/搜刮/调查），对话不阻塞演示
			_demo_interact(float(target[1]))
			demo_step += 1
		else:
			m.hero_dir = 1 if dx > 0.0 else -1
			m._move_hero(clampf(dx, -delta * 4.6, delta * 4.6))
	m.cam_floor = lerpf(m.cam_floor, m.hero_floor, minf(delta * 3.0, 1.0))
	m._set_state(m.t_now + delta)
	if m.exam_active:
		m.exam_active = false
		if m.dlg_panel:
			m.dlg_panel.visible = false
	if demo_frame % 3 == 0:
		m.get_viewport().get_texture().get_image().save_png(
			"res://capture/officeframe_%04d.png" % (demo_frame / 3))

func _demo_interact(lx: float) -> void:
	# 按位置触发灰盒交互，让演示真实开门/搜刮
	var key := "%d:%.1f" % [m.office_floor, lx]
	var map := {"0:8.2": "office_loot_crate", "0:21.5": "office_loot_manifest",
		"0:24.1": "office_gate_b1", "1:19.0": "office_inv_promo",
		"1:12.9": "office_gate_1f", "1:8.0": "office_inv_personnel",
		"2:5.1": "office_gate_2f", "2:9.8": "office_inv_cold",
		"2:19.0": "office_loot_parts", "3:28.5": "office_inv_archive",
		"3:17.5": "office_boss_hook", "3:5.9": "office_shortcut_unlock"}
	if map.has(key):
		var cd: Dictionary = m._find_dot(String(map[key]))
		if not cd.is_empty():
			dot_action(cd)


# ---------------- OFFICESTAIRDEMO: 成对剖面/GIF/3F光影捕获 ----------------
var sd_stage := -1
var sd_frame := 0
var sd_wait := 0.0
var sd_marks: Array = []

func _sd_setup(f: int, lx: float) -> void:
	stair_active = false
	m.story_dead = true
	m.p14_stage = 5
	m.battle_done = true
	m.hero_level = 4
	m.office_floor = f
	m.hero_x = _lx(lx)
	m.office_hero_z = 0.2
	m.office_hero_y = -999.0
	m.hero_floor = _fy(f)
	m.cam_floor = m.hero_floor
	m.hero_running = false
	visited[f] = true
	_apply_floor_dim()
	m._apply_level_visibility()

func run_stair_demo(delta: float) -> void:
	sd_frame += 1
	if sd_stage == -1:
		DirAccess.make_dir_recursive_absolute("res://capture")
		sd_stage = 0
		_sd_setup(0, 30.3)
		_start_stair(_pair_pts(STAIR_PAIRS[0], true), 1)
		sd_marks.append(sd_frame)
	elif stair_active:
		stair_step(delta)
	elif sd_wait > 0.0:
		sd_wait -= delta
	else:
		sd_stage += 1
		sd_marks.append(sd_frame)
		match sd_stage:
			1:
				_sd_setup(1, 3.7)
				_start_stair(_pair_pts(STAIR_PAIRS[1], true), 2)
			2:
				_sd_setup(2, 30.3)
				_start_stair(_pair_pts(STAIR_PAIRS[2], true), 3)
			3:
				_sd_setup(3, 2.9)
				m.office_shortcut = true
				gates["fire"]["open"] = true
				_apply_gates()
				_start_stair(_fire_pts(true), 0)
			4:
				_sd_setup(3, 17.5)  # 3F高管地毯/落地窗冷光
				m.hero_dir = -1
				sd_wait = 1.0
			5:
				_sd_setup(3, 28.5)  # 3F档案冷白
				sd_wait = 1.0
			6:
				_sd_setup(3, 3.5)  # 3F消防暗区
				sd_wait = 1.0
			_:
				print("OFFICESTAIRDEMO DONE marks=", sd_marks)
				m.get_tree().quit()
				return
	m.cam_floor = lerpf(m.cam_floor, m.hero_floor, minf(delta * 3.0, 1.0))
	m._set_state(m.t_now + delta)
	if m.exam_active:
		m.exam_active = false
		if m.dlg_panel:
			m.dlg_panel.visible = false
	if sd_frame % 2 == 0:
		m.get_viewport().get_texture().get_image().save_png(
			"res://capture/stairpair_%04d.png" % (sd_frame / 2))

# ---------------- C2DEMO: 四层布怪+B01实战捕获 ----------------
var c2_stage := -1
var c2_t := 0.0
var c2_frame := 0
func run_c2_demo(delta: float) -> void:
	c2_frame += 1
	c2_t += delta
	if c2_stage == -1:
		DirAccess.make_dir_recursive_absolute("res://capture")
		m.cleared_ids.clear()
		refresh_encounters()
		_sd_setup(0, 8.6)
		c2_stage = 0; c2_t = 0.0
	elif c2_stage < 4:
		# 每层站遭遇旁截布怪图(B1/1F/2F/3F)
		var spots := [[0, 8.6], [1, 23.2], [2, 8.6], [3, 30.0]]
		m.exam_active = false
		if m.dlg_panel: m.dlg_panel.visible = false
		if c2_t > 0.7:
			m.get_viewport().get_texture().get_image().save_png(
				"res://capture/c2floor_%d.png" % c2_stage)
			c2_stage += 1; c2_t = 0.0
			if c2_stage < 4:
				_sd_setup(int(spots[c2_stage][0]), float(spots[c2_stage][1]))
			else:
				_sd_setup(0, 8.8)  # 回B1走近B01触发
	elif c2_stage == 4:
		# 真实走近触发对话->交锋
		if not m.battle_active and not m.exam_active:
			m.hero_dir = 1
			m._move_hero(delta * 2.3)
			tick(delta)
		elif m.exam_active:
			m._p14_finish_dialogue()
			tick(delta)
		if m.battle_active:
			m.group_battle.debug_set_env("rain")
			m.group_battle._refresh_ui()
			c2_stage = 5; c2_t = 0.0
	elif c2_stage == 5:
		if c2_t > 0.6 and m.group_battle.window_open:
			m.group_battle.queue_player("quick")
			m.group_battle.queue_player("quick")
			m.group_battle.execute_window()
			c2_stage = 6; c2_t = 0.0
	elif c2_stage == 6:
		if c2_t > 2.2:
			m.group_battle._toggle_battle_log()  # 展开记录看伤害行
			c2_stage = 7; c2_t = 0.0
	elif c2_stage == 7 and c2_t > 0.8:
		print("C2DEMO DONE log=", m.group_battle.battle_log)
		m.get_tree().quit()
		return
	if m.battle_active:
		m._update_battle(delta)
	m.cam_floor = lerpf(m.cam_floor, m.hero_floor, minf(delta * 3.0, 1.0))
	m._set_state(m.t_now + delta)
	if c2_frame % 3 == 0:
		m.get_viewport().get_texture().get_image().save_png(
			"res://capture/c2frame_%04d.png" % (c2_frame / 3))
