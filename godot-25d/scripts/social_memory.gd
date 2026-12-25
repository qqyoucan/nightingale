extends Node
## P4-C 社会记忆: 关键NPC各自记账(关系/欠债/欺骗/交易/帮过/害过),
## 消息经目击(当场)/相识(次日口耳)/新闻(次日公开, 更弱)传播。
## 影响报价/赊账额度/情报拒绝。无善恶条: 没有全局声望值,
## 同一件事对不同人可以是相反的记忆, 互不抵消成一个数。

const NPCS := {
	"may": {"name": "阿May", "shop": "-13.6",
		"knows": ["lin", "shen", "informant", "nightworker"]},
	"shen": {"name": "沈医生", "shop": "1.9",
		"knows": ["may", "elderwoman", "lin"]},
	"lin": {"name": "林姨", "shop": "12.9",
		"knows": ["may", "zhou", "elderwoman", "nightworker"]},
	"zhou": {"name": "老周", "shop": "-23.8",
		"knows": ["lin", "may", "informant"]},
	"citypatrol": {"name": "市政巡警", "shop": "",
		"knows": ["informant", "nightworker"]},
	"elderwoman": {"name": "阿婆", "shop": "",
		"knows": ["shen", "lin"]},
	"nightworker": {"name": "夜班女工", "shop": "",
		"knows": ["lin", "may", "citypatrol"]},
	"informant": {"name": "街头线人", "shop": "",
		"knows": ["may", "zhou", "citypatrol"]},
}
const SHOP_NPC := {"-13.6": "may", "1.9": "shen", "12.9": "lin",
	"-23.8": "zhou"}

var host: Node
var state := {"npcs": {}, "pending": [], "last_day": -1}

func setup(h: Node) -> void:
	host = h
	_ensure()

func _blank() -> Dictionary:
	return {"trust": 0, "deceived": 0, "helped": 0, "harmed": 0,
		"trades": 0, "repaid": 0, "debt_peak": 0, "facts": {},
		"last_day": -1}

func _ensure() -> void:
	for id in NPCS:
		if not state["npcs"].has(id):
			state["npcs"][id] = _blank()
		else:
			var m: Dictionary = state["npcs"][id]
			for k in _blank():
				if not m.has(k):
					m[k] = _blank()[k]

func day() -> int:
	return int(host.p14_clock) / 1440 if host else 0

func mem(id: String) -> Dictionary:
	_ensure()
	return state["npcs"].get(id, _blank())

func trust(id: String) -> int:
	return int(mem(id)["trust"])

func knows_fact(id: String, fact: String) -> bool:
	return (mem(id)["facts"] as Dictionary).has(fact)

## 记一笔。同一NPC同一fact只记一次(防重复结算/读档重演)。
## opts: witnesses[]当场目击 / public上新闻 / deceived欺骗 /
## helped / harmed / trade交易 / repaid还账 / debt欠款峰值
func record(id: String, fact: String, valence: int, text: String,
		opts := {}) -> bool:
	if not NPCS.has(id):
		return false
	var fresh := _apply(id, fact, valence, text, "direct", opts)
	if not fresh:
		return false
	var witnesses: Array = opts.get("witnesses", [])
	for w in witnesses:
		if String(w) != id:
			_apply(String(w), fact, _weaken(valence), text, "witness", {})
	# 相识传播: 本人+目击者的熟人次日听说(更弱一档)
	var sources := [id]
	sources.append_array(witnesses)
	for s in sources:
		for k in (NPCS.get(String(s), {}).get("knows", []) as Array):
			if String(k) != id and String(k) not in witnesses:
				_queue(String(k), fact, _weaken(valence), text,
					"acquaintance", day() + 1)
	# 新闻传播: 公开的事次日全街关键NPC都听说(再弱, 只记印象)
	if bool(opts.get("public", false)):
		for k in NPCS:
			if String(k) != id and String(k) not in witnesses:
				_queue(String(k), fact, _weaken(_weaken(valence)), text,
					"news", day() + 1)
	return true

func _weaken(v: int) -> int:
	return v - signi(v) if absi(v) > 1 else v

func _apply(id: String, fact: String, valence: int, text: String,
		source: String, opts: Dictionary) -> bool:
	if not NPCS.has(id):
		return false
	var m := mem(id)
	if (m["facts"] as Dictionary).has(fact):
		return false
	m["facts"][fact] = {"day": day(), "source": source,
		"valence": valence, "text": text}
	m["trust"] = clampi(int(m["trust"]) + valence, -10, 10)
	m["last_day"] = day()
	if bool(opts.get("deceived", false)):
		m["deceived"] = int(m["deceived"]) + 1
	if bool(opts.get("helped", false)):
		m["helped"] = int(m["helped"]) + 1
	if bool(opts.get("harmed", false)):
		m["harmed"] = int(m["harmed"]) + 1
	if bool(opts.get("trade", false)):
		m["trades"] = int(m["trades"]) + 1
	if bool(opts.get("repaid", false)):
		m["repaid"] = int(m["repaid"]) + 1
	if opts.has("debt"):
		m["debt_peak"] = maxi(int(m["debt_peak"]), int(opts["debt"]))
	state["npcs"][id] = m
	return true

func _queue(to: String, fact: String, valence: int, text: String,
		source: String, deliver_day: int) -> void:
	if knows_fact(to, fact):
		return
	for p in state["pending"]:
		if String(p["to"]) == to and String(p["fact"]) == fact:
			return  # 同一消息不重复排队, 先到为准
	state["pending"].append({"to": to, "fact": fact, "valence": valence,
		"text": text, "source": source, "deliver_day": deliver_day})

## 每帧廉价检查: 跨天才投递传播+欠债催记
func tick() -> void:
	if not host or not host.story_dead:
		return
	var d := day()
	if d == int(state["last_day"]):
		return
	state["last_day"] = d
	var keep: Array = []
	for p in state["pending"]:
		if int(p["deliver_day"]) <= d:
			if _apply(String(p["to"]), String(p["fact"]),
					int(p["valence"]), String(p["text"]),
					String(p["source"]), {}):
				_announce(p)
		else:
			keep.append(p)
	state["pending"] = keep
	_debt_watch(d)

func _announce(p: Dictionary) -> void:
	# 传播到人时街上会聊起(P4-E统一注入入口, 进存档重建)
	if not host.has_method("_chatter_inject"):
		return
	var tid := "soc_%s_%s" % [String(p["fact"]), String(p["to"])]
	var who := String(NPCS[String(p["to"])]["name"])
	var line := "%s听说了：%s" % [who, String(p["text"])]
	if String(p["source"]) == "news":
		line = "新闻里提了一句，%s也看见了：%s" % [who, String(p["text"])]
	host._chatter_inject(tid, line, "Questa strada ricorda tutto, cazzo.",
		"soc_%s_" % String(p["fact"]))

func _debt_watch(d: int) -> void:
	# 欠债拖过一周记一笔(每周至多一笔, fact带周号防刷)
	var wk := d / 7
	if int(host.ali_debt) >= 30:
		record("lin", "ali_debt_drag_w%d" % wk, -1,
			"Hao欠林姨的账拖着没还", {"debt": int(host.ali_debt)})
	if int(host.may_debt) >= 30:
		record("may", "may_debt_drag_w%d" % wk, -1,
			"Hao欠阿May的钱拖着没还", {"debt": int(host.may_debt)})
	if int(host.implant_debt) >= 60:
		record("shen", "implant_debt_drag_w%d" % wk, -1,
			"Hao的义肢账还欠着诊所", {"debt": int(host.implant_debt)})

## ---------- 后果: 报价 / 赊账 / 情报 ----------
func price_factor(id: String) -> float:
	# 累积记忆才动价: 单次支线选择已有各自后果, 不双重计价
	var t := trust(id)
	var f := 1.0
	if t >= 6:
		f = 0.90
	elif t >= 4:
		f = 0.95
	elif t <= -6:
		f = 1.20
	elif t <= -4:
		f = 1.10
	if int(mem(id)["deceived"]) > 0 and t < 0:
		f += 0.05
	return f

func shop_price_factor(shop: String) -> float:
	var id := String(SHOP_NPC.get(shop, ""))
	return price_factor(id) if id != "" else 1.0

func credit_limit(id: String) -> int:
	# 林姨赊账: 记仇/被骗过就关账, 处久了放宽
	var m := mem(id)
	if int(m["deceived"]) > 0 and int(m["trust"]) < 0:
		return 0
	if int(m["trust"]) <= -3:
		return 0
	if int(m["trust"]) >= 4:
		return 90
	return 60

func stance(id: String) -> String:
	# 情报态度: refuse记仇不说 / open处熟了多说 / normal
	var m := mem(id)
	if int(m["trust"]) <= -3 or (int(m["deceived"]) > 0
			and int(m["trust"]) < 0):
		return "refuse"
	if int(m["trust"]) >= 3:
		return "open"
	return "normal"

func remembered(id: String, negative: bool) -> String:
	# 他记得最重的那件事(对白引用, 不是数值条)
	var best := ""
	var best_v := 0
	for fact in (mem(id)["facts"] as Dictionary):
		var f: Dictionary = mem(id)["facts"][fact]
		var v := int(f["valence"])
		if negative and v < best_v:
			best_v = v
			best = String(f["text"])
		elif not negative and v > best_v:
			best_v = v
			best = String(f["text"])
	return best

func serialize() -> Dictionary:
	return state.duplicate(true)

func deserialize(d: Dictionary) -> void:
	if d.is_empty():
		state = {"npcs": {}, "pending": [], "last_day": -1}
		_ensure()
		return
	if d.has("npcs") and d["npcs"] is Dictionary:
		state["npcs"] = (d["npcs"] as Dictionary).duplicate(true)
	if d.has("pending") and d["pending"] is Array:
		state["pending"] = (d["pending"] as Array).duplicate(true)
	state["last_day"] = int(d.get("last_day", -1))
	_ensure()
