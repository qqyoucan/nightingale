extends Node3D
## P4-D 公共秩序: 民众避让逃开 / 守卫凭目击证据介入 /
## 警告-罚款-通缉分级 / 一次结算一次 / 缴费·关系·剧情解除防软锁。
## 证据口径: 无人目击且巡警不在场 -> 不立案(城市不是全知监控);
## 单人目击(弱证据)只警告; 多人目击或巡警亲见才罚款;
## 严重/累犯/逾期不交/拒捕逃跑才通缉。通缉不堵门不堵剧情:
## 守卫只在街道自由阶段拦截, 有冷却, 缴费/劳役/说情/剧情均可解除。

const WITNESS_R := 9.0      # 目击半径(米)
const PATROL_SIGHT := 10.0  # 巡警亲见半径
const FINE_DUE_DAYS := 3    # 罚单缴纳期限(天), 逾期升级通缉
const LABELS := {
	"street_assault": "街头斗殴", "resist": "拒捕逃跑",
	"disturbance": "扰乱街区", "theft": "当街行窃",
	"property": "损坏摊位财物",
}

var host: Node
var state := {"seq": 0, "cases": {}, "wanted": 0, "wanted_until": -1,
	"intercept_cool_until": -1, "story_clears": {}, "history": []}
# 民众恐慌避让(真实秒)
var panic_x := 0.0
var panic_r := 8.0
var panic_t := 0.0
var panic_f := 0.0
# 守卫演员(复用 citypatrol 专属帧, 无新素材)
var guard_spr: Sprite3D
var guard_blob: MeshInstance3D
var guard_x := 0.0
var guard_state := "idle"   # idle/approach/talk/leave
var guard_case := ""
var guard_arrival_t := -1.0
var guard_dist := 0.0
var notice_queue: Array = []  # 待送达警告对白(等当前对白结束)
var t_acc := 0.0

func setup(p_host: Node) -> void:
	host = p_host
	guard_spr = host.sprite(self, ["citypatrol-idle-0"],
		Vector3(0, 1.10, -0.85), 0.0134, Color(0.94, 0.95, 0.98))
	host._ghost_of(guard_spr)
	guard_blob = host.blob(self, Vector3(0, 0.02, -0.83), 0.8)
	host._register_char_lighting(guard_spr, Color(0.94, 0.95, 0.98), 0.85,
		guard_blob)
	guard_spr.visible = false
	guard_blob.visible = false

# ---------- 民众避让逃开 ----------
func panic(x: float, radius := 8.0, dur := 7.0) -> void:
	panic_x = x
	panic_r = radius
	panic_t = maxf(panic_t, dur)

func panic_active() -> bool:
	return panic_f > 0.02

## 街上行人被事件点推开的偏移(米): 近处逃得远, 恐慌消退后回位。
func flee_offset(x: float) -> float:
	if panic_f <= 0.02:
		return 0.0
	var d := x - panic_x
	if absf(d) >= panic_r:
		return 0.0
	var dir := 1.0 if d >= 0.0 else -1.0
	return dir * (panic_r - absf(d)) * 0.55 * panic_f

# ---------- 证据: 目击者与巡警亲见(真实实体) ----------
func witness_count(x: float) -> int:
	var n := 0
	for a in host.life_agents:
		var spr := a["spr"] as Sprite3D
		if spr.visible and absf(float(a["x"]) - x) <= WITNESS_R:
			n += 1
	for a in host.npcs:
		var spr2 := a["spr"] as Sprite3D
		if spr2.visible and absf(spr2.position.x - x) <= WITNESS_R:
			n += 1
	for a in host.ambient:
		var spr3 := a["spr"] as Sprite3D
		if bool(a.get("active", false)) and spr3.visible \
				and absf(float(a["x"]) - x) <= WITNESS_R:
			n += 1
	for a in host.ext_npcs:
		if String(a["id"]) == "citypatrol":
			continue
		var spr4 := a["spr"] as Sprite3D
		if spr4.visible and absf(float(a["x"]) - x) <= WITNESS_R:
			n += 1
	if host.dyn_node:
		for a in host.dyn_node.actors:
			var spr5 := a["spr"] as Sprite3D
			if spr5.visible and absf(float(a["x"]) - x) <= WITNESS_R:
				n += 1
	return n

func patrol_sees(x: float) -> bool:
	for a in host.ext_npcs:
		if String(a["id"]) == "citypatrol":
			var spr := a["spr"] as Sprite3D
			if spr.visible and absf(float(a["x"]) - x) <= PATROL_SIGHT:
				return true
	if guard_spr and guard_spr.visible \
			and absf(guard_x - x) <= PATROL_SIGHT:
		return true
	return false

# ---------- 立案与分级 ----------
func _prior_count(day: int) -> int:
	var n := 0
	for cid in state["cases"]:
		var c: Dictionary = state["cases"][cid]
		if day - int(c["day"]) <= 7:
			n += 1
	return n

## 报告一起公共秩序事件。返回案件; 无证据返回空(不立案)。
## severity: 1扰乱 / 2斗殴行窃 / 3严重(袭击守卫等)
func report_offense(kind: String, x: float, severity: int) -> Dictionary:
	panic(x, 8.5, 8.0)  # 民众先避让逃开, 与是否立案无关
	if not host.story_dead or host.p14_stage < 5:
		return {}  # 测试模式可立案验收, _p14_save 自带隔离不写正式档
	var witnesses := witness_count(x)
	var seen := patrol_sees(x)
	var evidence := 2 if (seen or witnesses >= 2) else (1 if witnesses == 1 else 0)
	if evidence == 0:
		print("ORDER no-evidence kind=", kind, " x=", x,
			" witnesses=0 patrol=false -> 不立案")
		return {}
	var day := int(host.p14_clock) / 1440
	var prior := _prior_count(day)
	var tier := 1
	var fine := 0
	if severity >= 3 or (severity == 2 and prior >= 2):
		tier = 3
		fine = 90
	elif severity == 2 and evidence >= 2:
		tier = 2
		fine = mini(45 + prior * 15, 90)
	elif severity == 1 and prior >= 1 and evidence >= 2:
		tier = 2
		fine = 20
	# 弱证据(单人目击)封顶警告: 守卫凭证据办事, 不凭一句话罚款
	state["seq"] = int(state["seq"]) + 1
	var cid := "ord_%d_%s_%d" % [int(state["seq"]), kind, day]
	var c := {"id": cid, "kind": kind,
		"label": String(LABELS.get(kind, kind)), "severity": severity,
		"evidence": evidence, "witnesses": witnesses, "patrol_seen": seen,
		"tier": tier, "fine": fine, "at": int(host.p14_clock), "day": day,
		"due": int(host.p14_clock) + FINE_DUE_DAYS * 1440,
		"settled": false, "method": "", "x": x, "escalated": false,
		"postponed": false}
	state["cases"][cid] = c
	if tier == 3:
		_raise_wanted(clampi(1 + prior, 1, 3))
	if host.soc_node:
		host.soc_node.record("citypatrol", "order_" + cid,
			-1 if tier == 1 else -2,
			"Hao%s被%s" % [String(c["label"]),
				"巡警当场看见" if seen else "%d个街坊看见" % witnesses],
			{"harmed": true, "public": tier >= 2})
	_history(cid, "tier%d" % tier)
	print("ORDER case ", cid, " tier=", tier, " fine=", fine,
		" witnesses=", witnesses, " patrol=", seen,
		" wanted=", int(state["wanted"]))
	if tier >= 2:
		# 证据够硬: 守卫赶到现场介入(数秒后从街侧走来)
		guard_case = cid
		guard_arrival_t = 5.0
	else:
		notice_queue.append(c)
	host._p14_save()
	host._update_p14_hud()
	return c

func _raise_wanted(level: int) -> void:
	state["wanted"] = maxi(int(state["wanted"]), clampi(level, 1, 3))
	state["wanted_until"] = int(host.p14_clock) \
		+ int(state["wanted"]) * 2 * 1440

func wanted_level() -> int:
	return int(state["wanted"])

func pending_case() -> Dictionary:
	var best: Dictionary = {}
	for cid in state["cases"]:
		var c: Dictionary = state["cases"][cid]
		if bool(c["settled"]):
			continue
		if best.is_empty() or int(c["at"]) < int(best["at"]):
			best = c
	return best

func unsettled_count() -> int:
	var n := 0
	for cid in state["cases"]:
		if not bool(state["cases"][cid]["settled"]):
			n += 1
	return n

func hud_text() -> String:
	if int(state["wanted"]) > 0:
		return "  通缉Lv%d" % int(state["wanted"])
	var c := pending_case()
	if not c.is_empty() and int(c["fine"]) > 0:
		return "  罚单€%d" % int(c["fine"])
	if not c.is_empty():
		return "  警告未销"
	return ""

# ---------- 结算: 一次结算一次, 多条解除路径 ----------
func settle(cid: String, method: String) -> bool:
	if not state["cases"].has(cid):
		return false
	var c: Dictionary = state["cases"][cid]
	if bool(c["settled"]):
		return false  # 一次结算一次: 重复调用不重复扣钱/不重复销案
	var fine := int(c["fine"])
	match method:
		"pay":
			if host.p14_money < fine:
				return false
			host.p14_money -= fine
		"service":  # 没钱也能清扫抵偿, 不软锁
			host.p14_clock += 120
			host.p14_fatigue = clampf(host.p14_fatigue + 10.0, 0.0, 100.0)
			host.p14_hunger = maxf(host.p14_hunger - 5.0, 0.0)
		"mediate":  # 关系说情: 巡警/阿May面子, 罚金减半缴纳
			var half := fine / 2
			if host.p14_money < half:
				return false
			host.p14_money -= half
		"warning_ack", "story":
			pass
		_:
			return false
	c["settled"] = true
	c["method"] = method
	state["cases"][cid] = c
	_history(cid, "settled_" + method)
	# 无未结严重案则解除通缉
	var serious_open := false
	for oid in state["cases"]:
		var o: Dictionary = state["cases"][oid]
		if not bool(o["settled"]) and int(o["tier"]) >= 3:
			serious_open = true
	if not serious_open:
		state["wanted"] = 0
		state["wanted_until"] = -1
	if host.soc_node and method in ["pay", "service"]:
		host.soc_node.record("citypatrol", "order_settle_" + cid, 1,
			"Hao把%s的罚单结清了" % String(c["label"]), {"repaid": true})
	_consequence(c, method)
	print("ORDER settle ", cid, " method=", method,
		" money=", host.p14_money, " wanted=", int(state["wanted"]))
	host._p14_save()
	host._update_p14_hud()
	return true

## 剧情解除: 关键剧情节点销案(如夜间通缉查清/第一章收尾), 每因一次。
func clear_by_story(reason: String) -> bool:
	if bool(state["story_clears"].get(reason, false)):
		return false
	if unsettled_count() == 0 and int(state["wanted"]) == 0:
		return false
	state["story_clears"][reason] = true
	for cid in state["cases"].keys():
		if not bool(state["cases"][cid]["settled"]):
			settle(cid, "story")
	state["wanted"] = 0
	state["wanted_until"] = -1
	print("ORDER story-clear ", reason)
	host._p14_save()
	host._update_p14_hud()
	return true

func _mediate_ok() -> bool:
	if not host.soc_node:
		return false
	return host.soc_node.trust("citypatrol") >= 2 \
		or host.soc_node.trust("may") >= 4

# ---------- 守卫拦截对话(选择面板) ----------
func choice_opts() -> Array:
	var c := pending_case()
	if c.is_empty():
		return [["知道了", "order_ack", false]]
	var fine := int(c["fine"])
	var opts: Array = []
	if int(c["tier"]) == 1:
		opts.append(["认下警告：下不为例", "order_ack", false])
	else:
		var pay_label := "缴罚款 €%d，当场结清" % fine
		if host.p14_money < fine:
			pay_label += "（钱不够）"
		opts.append([pay_label, "order_pay", host.p14_money < fine])
		opts.append(["没钱：清扫街区两小时抵偿", "order_service", false])
		var med := _mediate_ok()
		var med_label := "找关系说情：罚金减半 €%d" % (fine / 2)
		if not med:
			med_label += "（没这面子）"
		opts.append([med_label, "order_mediate",
			not med or host.p14_money < fine / 2])
		if not bool(c.get("postponed", false)):
			opts.append(["先记账：三天内我自己去交", "order_postpone", false])
	opts.append(["跑：钻进人群甩掉他", "order_flee", false])
	return opts

func choose(choice_id: String) -> void:
	var c := pending_case()
	var cid := String(c.get("id", ""))
	match choice_id:
		"order_ack":
			if cid != "":
				settle(cid, "warning_ack")
			host._p14_say([["市政巡警", "记下了。再有下次，就不是警告了。"],
				["Hao", "这条街的事，你记你的，我走我的。"]])
			_guard_leave()
		"order_pay":
			if settle(cid, "pay"):
				host._p14_say([["市政巡警", "收据拿好。这事翻篇，报告我照规矩写。"],
					["Hao", "钱给你，清净给我。公平。"]])
			_guard_leave()
		"order_service":
			if settle(cid, "service"):
				host._p14_say([["Hao", "（扫了两小时街。烟头、碎玻璃、烂菜叶——这条街的真相全在地上。）"],
					["市政巡警", "行了。罚单销了，别让我再看见你动手。"]])
			_guard_leave()
		"order_mediate":
			if settle(cid, "mediate"):
				host._p14_say([["市政巡警", "……看在有人替你说话的份上。减半，下不为例。"],
					["Hao", "人情我记着。欠谁的，我自己还。"]])
			_guard_leave()
		"order_postpone":
			if cid != "":
				var cc: Dictionary = state["cases"][cid]
				cc["postponed"] = true
				cc["due"] = int(host.p14_clock) + FINE_DUE_DAYS * 1440
				state["cases"][cid] = cc
				host._p14_save()
				host._update_p14_hud()
			host._p14_say([["市政巡警", "三天。逾期不交，就不是罚款的事了——通缉令我亲手贴。"],
				["Hao", "三天够了。钱我会弄到。"]])
			_guard_leave()
		"order_flee":
			# 拒捕: 案件升级通缉(封顶3级), 拦截冷却12小时防连环堵人软锁
			if cid != "":
				var cc2: Dictionary = state["cases"][cid]
				if int(cc2["tier"]) < 3:
					cc2["tier"] = 3
					cc2["fine"] = maxi(int(cc2["fine"]), 60)
					cc2["escalated"] = true
					state["cases"][cid] = cc2
				_raise_wanted(int(state["wanted"]) + 1)
				_history(cid, "flee_wanted%d" % int(state["wanted"]))
			state["intercept_cool_until"] = int(host.p14_clock) + 720
			panic(host.hero_x, 7.0, 6.0)
			host.p14_fatigue = clampf(host.p14_fatigue + 8.0, 0.0, 100.0)
			host._p14_say([["市政巡警", "站住！Hao——你跑得了今天，通缉令跑不了！"],
				["Hao", "（人群让开一条缝，又合上。这条街的人，躲事比躲雨熟练。）"]])
			host._p14_save()
			host._update_p14_hud()
			_guard_leave()

func _guard_lines(c: Dictionary) -> Array:
	var ev := "我亲眼看见的" if bool(c.get("patrol_seen", false)) \
		else "%d个街坊都看见了，证词对得上" % int(c.get("witnesses", 0))
	if int(state["wanted"]) > 0:
		return [["市政巡警", "Hao，通缉令上你的脸贴了%d天了。%s——%s。" % [
				int(state["wanted"]), String(c["label"]), ev]],
			["Hao", "贴得再久，街还是这条街。说吧，怎么结。"],
			["市政巡警", "缴清，或者跟我走。没有第三条。……劳役也算，上面刚批的。"]]
	if int(c["tier"]) == 1:
		return [["市政巡警", "%s。%s。这次警告，下次罚款。" % [
				String(c["label"]), ev]],
			["Hao", "警告收到。你们的报告，字别写错。"]]
	return [["市政巡警", "%s。%s。罚款€%d，三天内交清，逾期通缉。" % [
			String(c["label"]), ev, int(c["fine"])]],
		["Hao", "证据都齐了，我就不费口舌了。"]]

## 主动找巡警交谈时: 有未结案先处理案件(缴费入口常驻, 防软锁)
func on_patrol_talk() -> bool:
	var c := pending_case()
	if c.is_empty():
		return false
	guard_case = String(c["id"])
	host._p14_say(_guard_lines(c), "order_guard")
	return true

func _spawn_guard_approach() -> void:
	var side := 1.0 if host.hero_x < 24.0 else -1.0
	guard_x = clampf(host.hero_x + side * 13.0, -34.0, 34.0)
	guard_state = "approach"
	guard_dist = 0.0
	guard_spr.visible = true
	guard_blob.visible = true

func _guard_leave() -> void:
	if guard_state != "idle":
		guard_state = "leave"

func _guard_hide() -> void:
	guard_state = "idle"
	# 不清 guard_arrival_t: 离场隐藏不能吞掉待赶到的新案件
	if guard_spr:
		guard_spr.visible = false
		guard_blob.visible = false

# ---------- 主循环 ----------
func tick(delta: float) -> void:
	t_acc += delta
	# 恐慌消退(真实秒), 偏移平滑进出不跳变
	if panic_t > 0.0:
		panic_t -= delta
		panic_f = minf(panic_f + delta * 2.2, 1.0)
	else:
		panic_f = maxf(panic_f - delta * 0.35, 0.0)
	if not host.story_dead or host.opening:
		_guard_hide()
		return
	# 逾期罚单升级通缉(只升一次, 罚金+20)
	for cid in state["cases"]:
		var c: Dictionary = state["cases"][cid]
		if not bool(c["settled"]) and int(c["tier"]) == 2 \
				and not bool(c.get("escalated", false)) \
				and int(host.p14_clock) > int(c["due"]):
			c["escalated"] = true
			c["tier"] = 3
			c["fine"] = int(c["fine"]) + 20
			state["cases"][cid] = c
			_raise_wanted(1)
			_history(cid, "overdue_wanted")
			print("ORDER overdue ", cid, " -> wanted")
			host._p14_save()
			host._update_p14_hud()
	# 通缉到期降级: 令过期, 罚单仍在(可去巡警处结清, 不永久堵人)
	if int(state["wanted"]) > 0 and int(state["wanted_until"]) >= 0 \
			and int(host.p14_clock) > int(state["wanted_until"]):
		state["wanted"] = 0
		state["wanted_until"] = -1
		print("ORDER wanted expired, fines remain")
		host._p14_save()
		host._update_p14_hud()
	# 第一章收尾剧情解除(只触发一次)
	if host.chapter1_complete:
		clear_by_story("chapter1")
	# 警告送达: 等当前对白/战斗结束
	if not notice_queue.is_empty() and not host.exam_active \
			and not host.battle_active and host.hero_level == 0 \
			and guard_state == "idle":
		var c2: Dictionary = notice_queue.pop_front()
		if not bool(state["cases"].get(String(c2["id"]), {}).get("settled", true)):
			guard_case = String(c2["id"])
			host._p14_say(_guard_lines(c2), "order_guard")
			guard_state = "talk"
	# 守卫赶到现场
	if guard_arrival_t > 0.0:
		guard_arrival_t -= delta
		if guard_arrival_t <= 0.0:
			if guard_state == "idle" and host.hero_level == 0 \
					and not host.battle_active:
				_spawn_guard_approach()
			else:
				guard_arrival_t = 0.01  # 守卫忙/玩家室内: 等待不作废
	# 通缉拦截: 只在街道自由阶段, 有冷却, 重伤/剧情期不堵人
	if int(state["wanted"]) > 0 and guard_state == "idle" \
			and guard_arrival_t < 0.0 and host.hero_level == 0 \
			and host.p14_stage >= 5 and not host.battle_active \
			and not host.exam_active and host.p14_hp > 15.0 \
			and int(host.p14_clock) >= int(state["intercept_cool_until"]) \
			and not (host.dyn_node and host.dyn_node.is_active()):
		var c3 := pending_case()
		if not c3.is_empty():
			guard_case = String(c3["id"])
			_spawn_guard_approach()
	_update_guard(delta)

func _update_guard(delta: float) -> void:
	if guard_state == "idle":
		return
	var street: bool = host.hero_level == 0 and not host.battle_active
	if not street and guard_state in ["approach", "talk"]:
		# 玩家进店/进战斗: 守卫不追进室内堵剧情, 冷却后街上再拦
		state["intercept_cool_until"] = maxi(
			int(state["intercept_cool_until"]), int(host.p14_clock) + 180)
		_guard_hide()
		return
	guard_spr.visible = street
	guard_blob.visible = street
	if not street:
		return
	var frame := "citypatrol-idle"
	if guard_state == "approach":
		var tx: float = host.hero_x + (1.7 if guard_x > host.hero_x else -1.7)
		var dir := 1.0 if tx > guard_x else -1.0
		var step := minf(2.6 * delta, absf(tx - guard_x))
		guard_x += dir * step
		guard_dist += step
		guard_spr.flip_h = dir < 0.0
		frame = "citypatrol-run"
		if absf(tx - guard_x) < 0.05:
			guard_state = "talk"
			panic(host.hero_x, 6.0, 5.0)  # 守卫对峙, 围观民众散开
			var c := pending_case()
			if not c.is_empty() and not host.exam_active:
				host._p14_say(_guard_lines(c), "order_guard")
			else:
				_guard_leave()
	elif guard_state == "talk":
		guard_spr.flip_h = host.hero_x < guard_x
		frame = "citypatrol-talk"
		if not host.exam_active and host.pending_choice != "order_guard":
			_guard_leave()  # 对话已结束/被打断, 离场不傻站
	elif guard_state == "leave":
		var dir2 := 1.0 if guard_x >= host.hero_x else -1.0
		guard_x += dir2 * 1.4 * delta
		guard_dist += 1.4 * delta
		guard_spr.flip_h = dir2 < 0.0
		frame = "citypatrol-walk"
		if absf(guard_x - host.hero_x) > 15.0 or absf(guard_x) > 35.0:
			_guard_hide()
			return
	var idx := int(guard_dist / 0.16) % 4 if frame != "citypatrol-talk" \
		else int(t_acc * 2.0) % 4
	guard_spr.texture = host.load_tex("%s-%d" % [frame, idx])
	guard_spr.position = Vector3(guard_x, 1.10, -0.85)
	guard_blob.position = Vector3(guard_x, 0.02, -0.83)

func _history(cid: String, what: String) -> void:
	var h: Array = state["history"]
	h.append({"case": cid, "what": what, "at": int(host.p14_clock)})
	while h.size() > 40:
		h.pop_front()
	state["history"] = h

func _consequence(c: Dictionary, method: String) -> void:
	# 后果进电视后续 + 街区闲聊(复用既有系统, 不另起)
	var ex: Dictionary = host._ext()
	var day := int(host.p14_clock) / 1440
	var news := ""
	var chat := ""
	if method == "story":
		news = "街区通缉令已撤销，警方称系证据不足。"
		chat = "通缉令撤了，贴了那么久，最后说证据不足。"
	elif int(c["tier"]) >= 3:
		news = "街头冲突罚单已结清，通缉令同步撤销。"
		chat = "罚单交清了，通缉令也撤了，街上又能大摇大摆了。"
	elif int(c["tier"]) == 2:
		news = "街头斗殴罚款已缴纳，涉事者已离开现场。"
		chat = "罚款交了，巡警报告写得比小说还长。"
	if news != "":
		ex["followup"]["order_%s_%d" % [String(c["id"]), day]] = {
			"title": "街区秩序", "aired": false, "text": news}
	if chat != "":
		host._chatter_inject("order_%s_%d" % [String(c["id"]), day],
			chat, "La multa e pagata, la strada resta.", "order_")

# ---------- 存档 ----------
func serialize() -> Dictionary:
	return state.duplicate(true)

func deserialize(d: Dictionary) -> void:
	state = {"seq": 0, "cases": {}, "wanted": 0, "wanted_until": -1,
		"intercept_cool_until": -1, "story_clears": {}, "history": []}
	for k in state.keys():
		if d.has(k):
			state[k] = d[k].duplicate(true) \
				if d[k] is Dictionary or d[k] is Array else d[k]
	notice_queue.clear()
	guard_arrival_t = -1.0
	_guard_hide()
