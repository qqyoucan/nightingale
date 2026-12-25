extends Node3D
## P4-B 动态事件: 10模板(争吵/讨债/闭店/盘问/偷窃/纠纷/寻人/求助/清场/暴雨停运)
## 每日1-3次(日种子确定性计划), 同模板冷却3天防重, 同日不重复。
## 玩家可围观/介入/交易/无视(个别可动手, 非全打架); 后果进闲聊话题与电视后续报道。
## 城市不围着主角转: 事件按时钟在街上发生, 玩家不在场也会过期收场。

const COOLDOWN_DAYS := 3
const EVENT_WINDOW := 150  # 游戏分钟: 过期自动收场
const SHOP_DOOR := {"bar": -13.6, "clinic": 1.9, "ali": 12.9, "rep": -23.8}
const SHOP_NAME := {"bar": "BAR", "clinic": "诊所", "ali": "杂货店", "rep": "维修铺"}

# actors: [帧前缀, pixel, y, 帧数]  amb_*=44px路人帧, civil/citypatrol=168px专属帧
const TEMPLATES := [
{"id": "quarrel", "name": "街头争吵", "xs": [-6.3, 8.3, -13.6], "h0": 16, "h1": 23,
 "actors": [["amb_man", 0.0505, 1.05, 8], ["amb_woman", 0.0505, 1.05, 8]],
 "names": ["醉汉", "摊主阿姐"],
 "bubble": [[0, "你他妈再说一遍？欠的酒钱我没说不给！"], [1, "Cazzo, tre settimane che dici domani!"],
	[0, "明天就明天，你砸我瓶子算什么本事！"]],
 "intro": [["摊主阿姐", "Hao，你来得正好。这混蛋欠三周酒钱，还想掀我摊子。"],
	["醉汉", "别听她的！她往酒里兑水，还敢跟我要全价！"],
	["Hao", "兑没兑水我不管。掀摊子之前先想想，这条街谁收拾残局。"]],
 "choices": [
	["介入：把人拉开，账当面算清", "intervene",
		[["Hao", "酒钱减三成，瓶子钱你赔。今天结清，以后别在这条街喝酒。"],
		 ["醉汉", "……行。看你面子。"], ["摊主阿姐", "谢了。下次来，煎饼多加个蛋。"]],
		{"money": 8, "fatigue": 4.0, "clock": 20},
		"夜市摊位纠纷已平息，店方称系酒后误会。", "昨晚摊子前吵成那样，最后是Hao拉开的，账还当面算清了。"],
	["交易：替他垫酒钱，摊子归我清净", "trade",
		[["Hao", "他的账我垫。条件是今晚这摊子前别再闹，我要清净。"],
		 ["摊主阿姐", "垫钱的人我记着。热乎的拿一份，算我的。"]],
		{"money": -18, "item": "snack", "clock": 10},
		"夜市摊位恢复营业，欠账一事已私下结清。", "有人替醉汉垫了酒钱，摊主阿姐说那人图个清净。"],
	["围观：站远点，看他们吵完", "watch",
		[["Hao", "（吵了二十分钟，瓶子没掀，嗓子先哑了。街上的人散得比来时还快。）"]],
		{"clock": 25, "fatigue": 2.0},
		"夜市口角未升级，巡警到场时人群已散。", "昨晚那场吵架，围观的人比劝架的多，最后自己散了。"],
	["无视：绕过去，不沾这事", "ignore",
		[["Hao", "（身后还在吵。这条街每天都有人吵，不差这一场，也轮不到我管。）"]],
		{},
		"夜市摊位纠纷持续至深夜，无人受伤。", "摊子前吵到半夜，最后巡警来才散。"],
	["动手：掀摊子之前，先过我这关", "fight",
		[["Hao", "想掀？先把我放倒。放不倒，就把账结了滚。"]],
		{},
		"夜市摊位前发生冲突，一人被制服后离开。", "昨晚有人在摊子前动手，醉汉被打服了才肯结账。"]]},
{"id": "debt", "name": "上门讨债", "xs": [12.9, -23.8, 4.35], "h0": 10, "h1": 20,
 "actors": [["amb_man", 0.0505, 1.05, 8], ["amb_teen", 0.0505, 1.05, 8]],
 "names": ["讨债人", "欠债青年"],
 "bubble": [[0, "三天了！说好的钱呢？你他妈躲我躲出花来了？"], [1, "再宽限两天……工钱还没发，真的。"],
	[0, "宽限？我老板宽限我吗？"]],
 "intro": [["讨债人", "Hao，你评评理。借钱时叫哥，还钱时装死。"],
	["欠债青年", "我不是不还……工地停工，工钱压着，我能怎么办？"],
	["Hao", "欠债还钱，天经地义。但把人逼到墙角，你一分也拿不回来。"]],
 "choices": [
	["介入：谈个分期，写下来", "intervene",
		[["Hao", "分三期，每期日子写死。逾期你再来，他跑不了——他妈还住这条街。"],
		 ["讨债人", "……行。写。Hao作保，我认。"]],
		{"money": 12, "clock": 25},
		"街区债务纠纷达成私下分期协议。", "讨债的被劝住了，分期写在纸上，还有人作保。"],
	["交易：我替他还一半，剩下你自己谈", "trade",
		[["Hao", "一半我出。不是帮他，是买你今天别在这儿堵人。"],
		 ["欠债青年", "这钱我记着……等工钱发了，先还你。"]],
		{"money": -25, "clock": 10},
		"债务纠纷部分结清，余款另行协商。", "有人替欠债的垫了一半，讨债人拿钱走了。"],
	["围观：听听这笔账到底多少", "watch",
		[["Hao", "（账越听越糊涂：利息滚利息，本金早说不清了。这条街的账，十笔有九笔是糊涂账。）"]],
		{"clock": 20},
		"街头讨债未发生冲突，双方自行离场。", "讨债堵人堵了半天，账算不清，最后骂骂咧咧走了。"],
	["无视：欠债的事，轮不到我", "ignore",
		[["Hao", "（我欠的账比他还多。走。）"]],
		{},
		"讨债纠纷持续，欠债人住处被泼漆。", "欠债那小子家门被泼了漆，讨债的放话还没完。"]]},
{"id": "closure", "name": "临时闭店", "xs": [12.9, -23.8, -13.6], "h0": 8, "h1": 18,
 "actors": [["amb_woman", 0.0505, 1.05, 8], ["amb_old", 0.0505, 1.05, 8]],
 "names": ["店员", "老顾客"],
 "bubble": [[0, "今天不开门，检查的人还没走。别敲了。"], [1, "我跑两条街来的！药还在里面呢！"],
	[0, "Porca miseria, non dipende da me."]],
 "intro": [["老顾客", "Hao，你看看，门上贴个条子就关门了。我的东西还押在里面。"],
	["店员", "上面来检查，老板让先关。什么时候开，我也不知道。"],
	["Hao", "关门可以。押着人家的东西关门，这事说不过去。"]],
 "choices": [
	["介入：让她把押的东西先交出来", "intervene",
		[["Hao", "检查查的是店，不是顾客的东西。开门取件，五分钟，我站这儿看着。"],
		 ["店员", "……行，就五分钟。你别走，检查的问起来你解释。"]],
		{"clock": 30, "shop_block": 60, "fatigue": 3.0},
		"临时闭店的店铺已交还顾客寄存物品。", "闭店那家把押的东西交出来了，听说有人站在门口看着交的。"],
	["交易：€15，侧门让我进去拿货", "trade",
		[["Hao", "侧门，十五。检查的人在前门喝茶，我拿完就走。"],
		 ["店员", "……快点。被看见我工作就没了。"]],
		{"money": -15, "item": "drink", "clock": 10, "shop_block": 0},
		"闭店店铺短暂开门后恢复营业。", "那家店关了半天又开了，说是检查提前结束。"],
	["围观：等着看检查的人什么时候走", "watch",
		[["Hao", "（检查的人在里面翻账本，翻得比查案还细。这条街的账本，没一本经得起这么翻。）"]],
		{"clock": 30, "shop_block": 180},
		"店铺临时闭店接受检查，恢复时间未定。", "检查的人翻了一下午账本，店到晚上还没开。"],
	["无视：关门就关门，明天再来", "ignore",
		[["Hao", "（这条街关门的店比开门的还多。走。）"]],
		{"shop_block": 180},
		"店铺闭店至次日，顾客寄存物品未取回。", "那家店关了一整天，押在里面的东西还没人拿回来。"]]},
{"id": "interrogation", "name": "巡警盘问", "xs": [16.3, 23.2, -18.0], "h0": 9, "h1": 22,
 "actors": [["citypatrol-talk", 0.0134, 1.10, 4], ["amb_teen", 0.0505, 1.05, 8]],
 "names": ["市政巡警", "少年"],
 "bubble": [[0, "证件。没有？那你在这儿晃什么？"], [1, "我等我妈下班……她在里面洗碗。"],
	[0, "等了四十分钟了，你妈洗的是金碗？"]],
 "intro": [["市政巡警", "Hao，你认识这小子？在这儿站四十分钟了，问什么都说等妈。"],
	["少年", "我妈真在里面！她下班我跟她一起走，夜里这条街不安全。"],
	["Hao", "巡警，这条街夜里不安全，你比谁都清楚。他等妈，不犯法。"]],
 "choices": [
	["介入：我作证，他妈在这儿上班", "intervene",
		[["Hao", "后厨洗碗的，姓陈。这小子天天这个点等，你巡逻路线改了才没见过。"],
		 ["市政巡警", "……行。登记一下名字，下次别站暗处。"]],
		{"clock": 15, "rel_key": "citypatrol", "rel": 1},
		"巡警盘问少年后放行，称系例行检查。", "巡警盘问等妈的少年，被人作证才放行。"],
	["交易：€10买个清净，人放了", "trade",
		[["Hao", "十块，请你喝咖啡。人放了，报告你爱怎么写怎么写。"],
		 ["市政巡警", "……下不为例。"]],
		{"money": -10, "clock": 5, "rel_key": "citypatrol", "rel": -1},
		"盘问以罚款结案，金额未公开。", "盘问最后罚了十块，这条街的规矩大家都懂。"],
	["围观：站边上听他们对质", "watch",
		[["Hao", "（对质了二十分钟，少年他妈真从后门出来了。巡警脸都绿了，报告不知道怎么写。）"]],
		{"clock": 25},
		"盘问证实系误会，少年由母亲接走。", "等妈的少年是真的，他妈出来时巡警脸都绿了。"],
	["无视：巡警的事，少沾", "ignore",
		[["Hao", "（我自己的证件都经不起查。绕开走。）"]],
		{},
		"少年被带回登记后释放，家长表示不满。", "那少年被带去登记了，他妈追到街口才把人要回来。"]]},
{"id": "theft", "name": "当街偷窃", "xs": [11.0, 20.6, -21.3], "h0": 12, "h1": 23,
 "actors": [["amb_woman", 0.0505, 1.05, 8], ["amb_teen", 0.0505, 1.05, 8]],
 "names": ["被偷的女人", "小偷"],
 "bubble": [[0, "我的包！他拿了我的包！拦住他！"], [1, "让开！都他妈让开！"],
	[0, "里面有我女儿的药！求你们了！"]],
 "intro": [["被偷的女人", "Hao！他抢了我的包，往巷子跑了——里面有我女儿的药！"],
	["Hao", "包我去追。药要是没了，你先去诊所，沈医生那儿报我名字。"]],
 "choices": [
	["介入：追上去，把包抢回来", "intervene",
		[["Hao", "（巷子口堵住他。包抢回来了，人跑了——追到底要见血，不值。）"],
		 ["被偷的女人", "药还在……谢谢。真的谢谢。"]],
		{"fatigue": 10.0, "clock": 20, "hp": -3.0},
		"街头抢包未遂，失主财物已追回。", "有人追进巷子把包抢回来了，药还在里面。"],
	["交易：喊住他，€20买回那个包", "trade",
		[["Hao", "站住！包留下，二十块你拿走。药对你没用，对她是命。"],
		 ["小偷", "……成交。别追了啊。"]],
		{"money": -20, "clock": 10},
		"被抢挎包已找回，嫌疑人逃逸。", "包是花钱买回来的，这条街连抢劫都能谈价。"],
	["围观：看他往哪跑，记下方向", "watch",
		[["Hao", "（往废楼方向跑了。巡警来的时候，我把方向告诉他——他记没记，我就管不着了。）"]],
		{"clock": 15, "rel_key": "citypatrol", "rel": 1},
		"抢包嫌疑人往废楼方向逃逸，巡警已介入。", "抢包的往废楼跑了，有人给巡警指了方向。"],
	["无视：不是我的包", "ignore",
		[["Hao", "（她的喊声追了我半条街。这条街每天都有人喊，喊久了就没人听了。）"]],
		{},
		"女子挎包被抢，内含儿童药品，至今未找回。", "被抢的包里有孩子的药，到现在还没找回来。"],
	["动手：追上他，打到他交包", "fight",
		[["Hao", "跑？这条街的巷子我比你熟。包交出来，或者我自己拿。"]],
		{},
		"抢包者被当街制服，失物已归还。", "抢包的被当街打服了，包当场还给了失主。"]]},
{"id": "dispute", "name": "摊位纠纷", "xs": [-21.3, 8.3, 20.6], "h0": 8, "h1": 20,
 "actors": [["amb_man", 0.0505, 1.05, 8], ["amb_old", 0.0505, 1.05, 8]],
 "names": ["摊主", "老顾客"],
 "bubble": [[0, "称就是这个称，不信你去别家买！"], [1, "半斤少二两，你当我老糊涂？"],
	[0, "Che palle, ogni giorno la stessa storia."]],
 "intro": [["老顾客", "Hao，你来称称。这半斤菜，回家一称少二两。"],
	["摊主", "我这称用了十年，从没人说不准！老头子你别砸我招牌。"],
	["Hao", "称准不准，验一下就知道。吵十年也没用。"]],
 "choices": [
	["介入：找个标准砝码当面验称", "intervene",
		[["Hao", "五百克的罐头放上去——看，指针偏了。称该修了，菜补足，这事翻篇。"],
		 ["摊主", "……我明天就换称。菜您拿双份。"]],
		{"money": 6, "item": "raw_food", "clock": 20},
		"摊位称重纠纷查实系秤具误差，已补足差额。", "摊主的称真不准，当面验出来了，菜补了双份。"],
	["交易：菜我买了，别吵了", "trade",
		[["Hao", "这份菜我买，再补他一份。你们俩都消停，我赶时间。"],
		 ["老顾客", "还是你懂事。摊主，学着点。"]],
		{"money": -8, "item": "raw_food", "clock": 5},
		"摊位纠纷以顾客购买调解告终。", "有人把争议的菜买了，纠纷就这么散了。"],
	["围观：看他们吵出个结果", "watch",
		[["Hao", "（吵到最后摊主补了二两，老头子还不满意。菜价没变，人心变了。）"]],
		{"clock": 20},
		"摊位纠纷自行平息，摊主承诺校准秤具。", "吵了半天补了二两菜，老顾客还是骂骂咧咧。"],
	["无视：二两菜的事", "ignore",
		[["Hao", "（二两菜吵半天。这条街的人，命都按两算。）"]],
		{},
		"摊位称重争议持续，多名顾客反映缺斤少两。", "那摊子的称又被投诉了，这次不止一个人。"]]},
{"id": "missing", "name": "寻人", "xs": [-18.0, 14.0, -6.0], "h0": 7, "h1": 21,
 "actors": [["civil-elderwoman-talk", 0.0134, 1.10, 4], ["amb_woman", 0.0505, 1.05, 8]],
 "names": ["寻亲老妇", "路人"],
 "bubble": [[0, "他穿灰外套，左袖口有补丁，蓝线，我缝的。"], [1, "老太太，我真没见过。您去巡警那儿登记吧。"],
	[0, "登记了。登记的人说等消息，等了四个月。"]],
 "intro": [["寻亲老妇", "Hao，你走的地方多。他穿灰外套，左袖口蓝线补丁，针脚歪。你见过吗？"],
	["Hao", "老太太，我找人收费。但你这细节……我记下了，免费。"],
	["寻亲老妇", "记着就好。细节不会错，人不会凭空没了。"]],
 "choices": [
	["介入：陪她去巡警那儿再登记一遍", "intervene",
		[["Hao", "走，我陪你去。这次把补丁、针脚、最后出现的地方，一条一条写死。"],
		 ["寻亲老妇", "好。写死。省得他们又说没记录。"]],
		{"clock": 40, "fatigue": 5.0, "rel_key": "elderwoman", "rel": 2},
		"寻亲登记已更新，巡警承诺复查监控。", "老太太又去登记了，这次有人陪着，细节写满了一页。"],
	["交易：€10买线人的消息，问问灰外套", "trade",
		[["Hao", "线人那儿我去问。十块钱买一句话，值不值我先替你判断。"],
		 ["寻亲老妇", "问。钱我出——我出不起，你先垫，我记着。"]],
		{"money": -10, "clock": 30, "rel_key": "elderwoman", "rel": 1},
		"寻人线索正在核实，家属仍在等待。", "有人花钱去线人那儿打听灰外套，还没回音。"],
	["围观：听她把细节再说一遍", "watch",
		[["Hao", "（灰外套，蓝线补丁，针脚歪。她说得像在背经——背了四个月，一个字没错。）"]],
		{"clock": 20},
		"寻亲老妇仍在街头打听，暂无新线索。", "老太太还在街上问，灰外套，蓝线补丁。"],
	["无视：找人的事，我帮不上", "ignore",
		[["Hao", "（我连自己要找的人都还没找到。走。）"]],
		{},
		"寻亲启事张贴多日，仍无有效线索。", "寻人启事贴满了街口，灰外套那张最旧。"]]},
{"id": "help", "name": "求助", "xs": [4.35, -31.5, 16.3], "h0": 6, "h1": 22,
 "actors": [["civil-nightworker-talk", 0.0134, 1.10, 4], ["amb_old", 0.0505, 1.05, 8]],
 "names": ["夜班女工", "老人"],
 "bubble": [[0, "大爷您坐这儿别动，我叫人。"], [1, "没事……就是头晕，坐会儿就好。"],
	[0, "您脸都白了。Hao！过来搭把手！"]],
 "intro": [["夜班女工", "Hao，搭把手。这大爷头晕站不住，诊所就在前面，扶过去就行。"],
	["老人", "不用不用……我坐会儿，坐会儿就走。"],
	["Hao", "坐这儿只会更晕。胳膊给我，慢慢走，不收你钱。"]],
 "choices": [
	["介入：扶他去诊所", "intervene",
		[["Hao", "沈医生，人交给你。头晕，脸白，嘴硬——跟我一个毛病。"],
		 ["夜班女工", "谢了。夜里这条街，肯停下的人不多了。"]],
		{"clock": 30, "fatigue": 6.0, "rel_key": "nightworker", "rel": 2},
		"老人街头不适被送医，情况稳定。", "头晕的大爷被扶去诊所了，夜班女工喊的人。"],
	["交易：给€12叫辆车送他", "trade",
		[["Hao", "车我叫，钱我出。扶上车比扶去诊所快。"],
		 ["老人", "这钱……我记着。我儿子回来让他还你。"]],
		{"money": -12, "clock": 10, "rel_key": "nightworker", "rel": 1},
		"不适老人由车辆送往诊所。", "有人出钱叫车送大爷去诊所，没留名字。"],
	["围观：陪着等他缓过来", "watch",
		[["Hao", "（坐了二十分钟，脸色慢慢回来。他说谢谢，说得像欠了天大的债。）"]],
		{"clock": 25},
		"老人休息后自行离开，未就医。", "大爷坐了半天自己走了，嘴硬得很。"],
	["无视：我赶时间", "ignore",
		[["Hao", "（身后女工还在喊人。这条街总有人喊，也总有人停下——今天不是我。）"]],
		{},
		"老人街头晕倒后被路人送医。", "大爷最后晕倒了，是路人送去的诊所。"]]},
{"id": "sweep", "name": "临时清场", "xs": [-6.3, 11.0, 20.6], "h0": 17, "h1": 23,
 "actors": [["citypatrol-talk", 0.0134, 1.10, 4], ["amb_woman", 0.0505, 1.05, 8]],
 "names": ["市政巡警", "摊主阿姐"],
 "bubble": [[0, "今晚清场，摊子全撤。通知昨天就贴了。"], [1, "贴在哪了？我摆了八年，没见过通知！"],
	[0, "贴了就是贴了。半小时，不撤就没收。"]],
 "intro": [["摊主阿姐", "Hao，你听听！说清场就清场，我这一摊子货往哪放？"],
	["市政巡警", "上面命令，今晚这条街要干净。Hao，你别掺和。"],
	["Hao", "干净？这条街什么时候干净过。半小时撤不完，你心里清楚。"]],
 "choices": [
	["介入：谈个两小时，货先挪后巷", "intervene",
		[["Hao", "两小时，货挪后巷，明早再摆。你的报告写“已清场”，她的货保住。双赢。"],
		 ["市政巡警", "……两小时。明早我来查。"]],
		{"clock": 35, "fatigue": 8.0, "rel_key": "citypatrol", "rel": 1},
		"临时清场改为限时挪移，摊贩已配合。", "清场谈成了两小时挪货，摊子保住了。"],
	["交易：€20，今晚这摊子当没看见", "trade",
		[["Hao", "二十。今晚你的巡逻路线绕开这一段，报告照写。"],
		 ["市政巡警", "……我什么都没看见。"]],
		{"money": -20, "clock": 5, "rel_key": "citypatrol", "rel": -1},
		"清场行动结束，个别摊位未受影响。", "清场那晚就一个摊子没撤，大家都懂为什么。"],
	["围观：看他们撤摊", "watch",
		[["Hao", "（撤了半条街。货堆在后巷，摊主们蹲在边上抽烟，等巡警走远再摆回来。）"]],
		{"clock": 30},
		"临时清场完成，街道恢复通行。", "清场撤了半条街，巡警一走摊子又摆回来了。"],
	["无视：清场不关我的事", "ignore",
		[["Hao", "（明天这条街还是一样。清场清的是报告，不是街。）"]],
		{},
		"清场中没收多批货物，摊贩表示将申诉。", "清场没收了不少货，摊主们说要去申诉。"]]},
{"id": "storm", "name": "暴雨停运", "xs": [-31.5], "h0": 6, "h1": 23, "rain": true,
 "actors": [["amb_woman", 0.0505, 1.05, 8], ["amb_man", 0.0505, 1.05, 8], ["amb_old", 0.0505, 1.05, 8]],
 "names": ["等车的女人", "等车的男人"],
 "bubble": [[0, "停运了！牌子上写着呢，最后一班没了。"], [1, "他妈的，我站了四十分钟才贴通知？"],
	[0, "雨这么大，走回去要一个钟头。"]],
 "intro": [["等车的女人", "Hao，公交停运了。雨下成这样，你往哪走？带个路呗。"],
	["等车的男人", "通知贴得比雨还晚。这破城市，什么都晚。"],
	["Hao", "停运就停运。雨棚下挤挤，或者跟我走小路，至少不堵。"]],
 "choices": [
	["介入：带他们走小路穿过去", "intervene",
		[["Hao", "跟紧，别踩积水深的地方。后巷出去就是主路，车在那儿还能打。"],
		 ["等车的女人", "谢了。这条小路我住了三年都不知道。"]],
		{"clock": 35, "fatigue": 8.0, "hunger": -5.0},
		"暴雨停运期间，市民经小路疏散。", "停运那晚有人带路走小巷，躲开了积水。"],
	["交易：€15拼一辆车，大家分摊", "trade",
		[["Hao", "车我拦，十五块三个人分。谁不愿意谁继续等雨停。"],
		 ["等车的男人", "分。等下去我鞋都泡烂了。"]],
		{"money": -5, "clock": 20},
		"停运乘客拼车离开，公交恢复时间未定。", "等车的人拼了辆车走了，雨棚下空了。"],
	["围观：在雨棚下等雨小一点", "watch",
		[["Hao", "（雨棚下挤了十几个人，烟味混着雨味。没人说话，都在等一个不知道会不会来的车。）"]],
		{"clock": 40, "fatigue": 3.0},
		"暴雨停运持续，乘客滞留站台。", "雨棚下挤满了人，等一辆不会来的车。"],
	["无视：我走我的", "ignore",
		[["Hao", "（雨打在外套上，跟那天晚上一样。这条街的雨，从来不为谁停。）"]],
		{"fatigue": 5.0},
		"暴雨导致公交停运，恢复时间未公布。", "暴雨停运，站台的人等到半夜才散。"]]}]

var host: Node
var state := {"plan_day": -1, "plan": [], "last": {}, "history": [], "blocked": {}}
var active: Dictionary = {}        # 当前进行中事件(计划条目引用)
var actors: Array = []             # 池: {spr, blob, frame, n, x, tx, dir}
var bubble_root: Node3D
var bubble_label: Label3D
var bubble_bg: MeshInstance3D
var bubble_idx := 0
var bubble_t := 0.0
var leave_t := -1.0                # >0: 演员离场动画
var awaiting_battle := false
var battle_wait_t := 0.0
var t_acc := 0.0

func setup(p_host: Node) -> void:
	host = p_host
	for i in 3:
		var spr: Sprite3D = host.sprite(self, ["amb_man-0"],
			Vector3(0, 1.05, -0.85), 0.0505, Color(0.96, 0.97, 1.0))
		host._ghost_of(spr)
		var b: MeshInstance3D = host.blob(self, Vector3(0, 0.02, -0.83), 0.8)
		host._register_char_lighting(spr, Color(0.96, 0.97, 1.0), 0.85, b)
		spr.visible = false
		b.visible = false
		actors.append({"spr": spr, "blob": b, "frame": "amb_man", "n": 8,
			"x": 0.0, "tx": 0.0, "dir": 1, "dist": 0.0})
	_build_bubble()
	host._add_dot("dyn_event", 0, Vector3(0, 1.45, -0.85), 0.0, "dyn_event")
	_ensure_plan()

func _build_bubble() -> void:
	bubble_root = Node3D.new()
	bubble_root.name = "DynBubble"
	add_child(bubble_root)
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.10, 0.11, 0.13, 0.55)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # UI气泡例外
	bm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	bm.render_priority = 14
	bubble_bg = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.6, 0.42)
	qm.material = bm
	bubble_bg.mesh = qm
	bubble_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble_bg.position = Vector3(0, 0, 0.01)
	bubble_root.add_child(bubble_bg)
	bubble_label = Label3D.new()
	bubble_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble_label.no_depth_test = true
	bubble_label.render_priority = 15
	bubble_label.pixel_size = 0.0092
	bubble_label.font_size = 48
	bubble_label.width = 0.0  # 不限宽, 手动断行定宽
	bubble_label.autowrap_mode = TextServer.AUTOWRAP_OFF  # 中文手动断行, WORD_SMART不断中文长句
	bubble_label.font = load("res://assets/fonts/noto_sc_subset.ttf")
	bubble_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bubble_label.modulate = Color(0.96, 0.93, 0.86, 0.95)
	bubble_label.position = Vector3(0, 0.05, 0.02)
	bubble_root.add_child(bubble_label)
	bubble_root.visible = false

static func template(id: String) -> Dictionary:
	for t in TEMPLATES:
		if String(t["id"]) == id:
			return t
	return {}

# ---------- 每日计划: 1-3次, 冷却防重 ----------
static func make_plan(day: int, last: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 770001 + day * 977
	var pool: Array = []
	for t in TEMPLATES:
		var ld := int(last.get(String(t["id"]), -999))
		if day - ld >= COOLDOWN_DAYS:
			pool.append(t)
	# 种子洗牌(不用全局rng)
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp = pool[i]; pool[i] = pool[j]; pool[j] = tmp
	var count := mini(1 + rng.randi() % 3, pool.size())
	var slots := [9, 13, 17, 20]
	for i in range(slots.size() - 1, 0, -1):
		var j2 := rng.randi() % (i + 1)
		var tmp2 = slots[i]; slots[i] = slots[j2]; slots[j2] = tmp2
	var picked: Array = []
	for i in count:
		var t: Dictionary = pool[i]
		var hour := clampi(int(slots[i]), int(t["h0"]), int(t["h1"]))
		var at := day * 1440 + hour * 60 + rng.randi() % 40
		var xs: Array = t["xs"]
		var x := float(xs[rng.randi() % xs.size()])
		var shop := ""
		if String(t["id"]) == "closure":
			for sid in SHOP_DOOR:
				if absf(float(SHOP_DOOR[sid]) - x) < 0.1:
					shop = sid
		picked.append({"id": String(t["id"]), "at": at, "x": x, "shop": shop,
			"done": false, "outcome": ""})
	picked.sort_custom(func(a, b): return int(a["at"]) < int(b["at"]))
	return picked

func _ensure_plan() -> void:
	var day := int(host.p14_clock) / 1440
	if int(state["plan_day"]) == day:
		return
	# 跨日: 昨日未处理事件过期收场(城市不等人), 不补发
	for e in state["plan"]:
		if not bool(e["done"]) and int(state["plan_day"]) >= 0:
			e["done"] = true
			e["outcome"] = "expired"
			_record(e, "expired")
	if not active.is_empty():
		_clear_active()
	state["plan"] = make_plan(day, state["last"])
	state["plan_day"] = day

func is_active() -> bool:
	return not active.is_empty() and leave_t < 0.0

func shop_blocked(shop: String) -> bool:
	return int(state["blocked"].get(shop, -1)) > int(host.p14_clock)

func blocked_line(shop: String) -> String:
	var left := int(state["blocked"].get(shop, 0)) - int(host.p14_clock)
	return "%s临时闭店，检查的人还没走。门上贴着条子——约%d分钟后再来。" % [
		String(SHOP_NAME.get(shop, shop)), maxi(left, 1)]

# ---------- 主循环 ----------
func tick(delta: float) -> void:
	t_acc += delta
	if awaiting_battle:
		if not host.battle_active:
			battle_wait_t += delta
			if battle_wait_t > 0.6 and not host.exam_active:
				awaiting_battle = false
				var res := String(host.group_battle.result) if host.group_battle else ""
				_resolve_fight(res)
		_update_actors(delta)
		return
	if not host.story_dead or host.p14_stage < 5 or host.opening:
		_hide_all()
		return
	_ensure_plan()
	if active.is_empty() and leave_t < 0.0 and not host.battle_active:
		for e in state["plan"]:
			if bool(e["done"]):
				continue
			var at := int(e["at"])
			if int(host.p14_clock) < at:
				break
			if int(host.p14_clock) > at + EVENT_WINDOW:
				e["done"] = true
				e["outcome"] = "expired"
				_record(e, "expired")
				_consequence(e, "expired")
				continue
			var t := template(String(e["id"]))
			if bool(t.get("rain", false)) and float(host.wx_rain_f) < 0.35:
				continue  # 暴雨停运等真下雨, 窗口内雨来才发生
			_spawn(e)
			break
	if not active.is_empty():
		if int(host.p14_clock) > int(active["at"]) + EVENT_WINDOW \
				and not host.exam_active:
			# 玩家一直没管: 事件自己收场
			var e2 := active
			e2["done"] = true
			e2["outcome"] = "expired"
			_record(e2, "expired")
			_consequence(e2, "expired")
			_start_leave()
		_update_bubble(delta)
	_update_actors(delta)

func _spawn(e: Dictionary) -> void:
	active = e
	leave_t = -1.0
	bubble_idx = 0
	bubble_t = 0.0
	var t := template(String(e["id"]))
	var cx := float(e["x"])
	var specs: Array = t["actors"]
	var offsets := [-0.85, 0.85, 0.0]
	for i in actors.size():
		var a: Dictionary = actors[i]
		var spr := a["spr"] as Sprite3D
		var b := a["blob"] as MeshInstance3D
		if i >= specs.size():
			spr.visible = false
			b.visible = false
			continue
		var spec: Array = specs[i]
		a["frame"] = String(spec[0])
		a["n"] = int(spec[3])
		a["x"] = cx + float(offsets[i])
		a["tx"] = a["x"]
		a["dir"] = 1 if i == 0 else -1
		a["dist"] = 0.0
		spr.pixel_size = float(spec[1])
		spr.position = Vector3(float(a["x"]), float(spec[2]), -0.85)
		spr.flip_h = int(a["dir"]) < 0
		spr.texture = host.load_tex(String(spec[0]) + "-0")
		_sync_rim_pixel(spr)
		b.position = Vector3(float(a["x"]), 0.02, -0.83)
	# 互动点移到事件处(站位在事件旁)
	var cd: Dictionary = host._find_dot("dyn_event")
	if not cd.is_empty():
		cd["pos"] = Vector3(cx, 1.45, -0.85)
		cd["stand"] = cx + 1.7
	print("DYN spawn ", String(e["id"]), " x=", cx, " clock=", int(host.p14_clock))

func force_spawn(id: String, x := -999.0) -> bool:
	# 验收/演示钩子: 绕过计划与冷却直接发生(不写正式计划)
	var t := template(id)
	if t.is_empty():
		return false
	if not active.is_empty():
		_clear_active()
	var cx := float(t["xs"][0]) if x < -900.0 else x
	var shop := ""
	if id == "closure":
		for sid in SHOP_DOOR:
			if absf(float(SHOP_DOOR[sid]) - cx) < 0.1:
				shop = sid
	state["plan_day"] = int(host.p14_clock) / 1440  # 演示事件不被跨日计划清掉
	var e := {"id": id, "at": int(host.p14_clock), "x": cx, "shop": shop,
		"done": false, "outcome": "", "forced": true}
	_spawn(e)
	return true

func _sync_rim_pixel(spr: Sprite3D) -> void:
	for entry in host.char_light_entries:
		if entry["spr"] == spr:
			for side in ["l", "r"]:
				var rs := entry["rim_" + side] as Sprite3D
				rs.pixel_size = spr.pixel_size
				rs.offset = spr.offset

func _update_actors(delta: float) -> void:
	var street: bool = host.hero_level == 0 and not host.battle_active \
		and host.story_dead and host.p14_stage >= 5
	if leave_t >= 0.0:
		leave_t -= delta
		for a in actors:
			var spr := a["spr"] as Sprite3D
			if not spr.visible:
				continue
			var dir := 1 if float(a["x"]) >= float(active.get("x", 0.0)) else -1
			a["x"] = float(a["x"]) + float(dir) * delta * 1.1
			a["dist"] = float(a["dist"]) + delta * 1.1
			spr.flip_h = dir < 0
			spr.position.x = float(a["x"])
			(a["blob"] as MeshInstance3D).position.x = float(a["x"])
			_anim_actor(a)
		if leave_t <= 0.0:
			_clear_active()
		return
	for i in actors.size():
		var a: Dictionary = actors[i]
		var spr2 := a["spr"] as Sprite3D
		var show: bool = street and not active.is_empty() \
			and i < (template(String(active["id"]))["actors"] as Array).size()
		spr2.visible = show
		(a["blob"] as MeshInstance3D).visible = show
		if show:
			# 争吵/偷窃: 演员小幅逼近后退, 不傻站
			var id := String(active["id"])
			if id in ["quarrel", "theft", "debt"] and i < 2:
				var sway := sin(t_acc * 1.7 + float(i) * 2.4) * 0.10
				spr2.position.x = float(a["x"]) + sway
				(a["blob"] as MeshInstance3D).position.x = spr2.position.x
			_anim_actor(a)

func _anim_actor(a: Dictionary) -> void:
	var spr := a["spr"] as Sprite3D
	var n := int(a["n"])
	var idx := 0
	if leave_t >= 0.0:
		idx = int(float(a["dist"]) / 0.14) % n
	elif n == 4:
		idx = int(t_acc * 2.0) % 4  # talk帧
	else:
		idx = 0 if int(t_acc * 1.4) % 2 == 0 else 4  # 站立重心交替, 不走步
	spr.texture = host.load_tex("%s-%d" % [String(a["frame"]), idx])

func _update_bubble(delta: float) -> void:
	var t := template(String(active["id"]))
	var lines: Array = t["bubble"]
	var show: bool = host.hero_level == 0 and not host.battle_active \
		and not host.exam_active and leave_t < 0.0 \
		and absf(host.hero_x - float(active["x"])) <= 7.0
	bubble_root.visible = show
	if not show:
		return
	bubble_t += delta
	if bubble_t >= 3.2:
		bubble_t = 0.0
		bubble_idx = (bubble_idx + 1) % lines.size()
	var line: Array = lines[bubble_idx]
	var who := int(line[0])
	var a: Dictionary = actors[who]
	var spr := a["spr"] as Sprite3D
	bubble_root.position = spr.position + Vector3(0, 1.28, 0.10)
	var wrapped := _wrap_text(String(line[1]), 10)
	if bubble_label.text != wrapped:
		bubble_label.text = wrapped
	var fnt := bubble_label.font
	var tw := 0.0
	for seg in wrapped.split("\n"):
		if fnt:
			tw = maxf(tw, fnt.get_string_size(seg,
				HORIZONTAL_ALIGNMENT_LEFT, -1, bubble_label.font_size).x \
				* bubble_label.pixel_size)
	var w := clampf(minf(tw, 3.1) + 0.22, 0.7, 3.32)
	var lines_n := wrapped.split("\n").size()
	var h := 0.20 + float(lines_n) * 0.40
	bubble_label.position.y = h * 0.5 - 0.20 - float(lines_n - 1) * 0.20
	(bubble_bg.mesh as QuadMesh).size = Vector2(w, h)

static func _wrap_text(text: String, per_line: int) -> String:
	var out := ""
	var col := 0
	for ch in text:
		out += ch
		col += 1
		if col >= per_line and ch not in ["。", "！", "？", "，"]:
			out += "\n"
			col = 0
	return out.strip_edges()

func _hide_all() -> void:
	for a in actors:
		(a["spr"] as Sprite3D).visible = false
		(a["blob"] as MeshInstance3D).visible = false
	if bubble_root:
		bubble_root.visible = false

func _start_leave() -> void:
	leave_t = 2.5
	bubble_root.visible = false
	# active 保留到离场结束供演员方向计算, 互动已关闭(is_active判leave_t)

func _clear_active() -> void:
	active = {}
	leave_t = -1.0
	_hide_all()

# ---------- 玩家互动: 围观/介入/交易/无视 ----------
func interact() -> void:
	if not is_active() or host.battle_active or host.exam_active:
		return
	var t := template(String(active["id"]))
	host._p14_say(t["intro"], "dyn_event")

func choice_opts() -> Array:
	if active.is_empty():
		return []
	var t := template(String(active["id"]))
	var opts: Array = []
	for c in t["choices"]:
		var eff: Dictionary = c[3]
		var cost := -int(eff.get("money", 0))
		var disabled: bool = cost > 0 and host.p14_money < cost
		opts.append([String(c[0]) + ("（钱不够）" if disabled else ""),
			"dyn_" + String(c[1]), disabled])
	return opts

func choose(choice_id: String) -> void:
	if active.is_empty():
		return
	var kind := choice_id.trim_prefix("dyn_")
	var t := template(String(active["id"]))
	for c in t["choices"]:
		if String(c[1]) == kind:
			if kind == "fight":
				_start_fight(c)
				return
			_apply_outcome(c, kind)
			return

func _apply_outcome(c: Array, kind: String) -> void:
	var e := active
	var eff: Dictionary = c[3]
	_apply_effects(eff)
	e["done"] = true
	e["outcome"] = kind
	_record(e, kind)
	_consequence(e, kind, String(c[4]), String(c[5]))
	host._p14_say(c[2])
	host._p14_save()
	host._update_p14_hud()
	_start_leave()
	print("DYN resolve ", String(e["id"]), " ", kind, " money=", host.p14_money)

func _apply_effects(eff: Dictionary) -> void:
	if eff.has("money"):
		host.p14_money = maxi(host.p14_money + int(eff["money"]), 0)
	if eff.has("hp"):
		host.p14_hp = host._damage_floor(host.p14_hp, -float(eff["hp"]), 20.0)
	if eff.has("fatigue"):
		host.p14_fatigue = clampf(host.p14_fatigue + float(eff["fatigue"]), 0.0, 100.0)
	if eff.has("hunger"):
		host.p14_hunger = clampf(host.p14_hunger + float(eff["hunger"]), 0.0, 100.0)
	if eff.has("clock"):
		host.p14_clock += int(eff["clock"])
	if eff.has("item"):
		var item := String(eff["item"])
		host.p14_inv[item] = int(host.p14_inv.get(item, 0)) + 1
	if eff.has("rel_key"):
		var ex: Dictionary = host._ext()
		var k := String(eff["rel_key"])
		ex["npc_rel"][k] = int(ex["npc_rel"].get(k, 0)) + int(eff.get("rel", 0))
		# P4-C: 当事人记账, 目击者当场听说, 熟人次日传开
		if host.soc_node:
			var rv := int(eff.get("rel", 0))
			host.soc_node.record(k,
				"dyn_%s_%d" % [String(active["id"]), int(host.p14_clock) / 1440],
				rv, "Hao在街头%s时%s" % [String(template(String(active["id"]))["name"]),
					"帮了忙" if rv > 0 else "塞了钱了事"],
				{"helped": rv > 0, "deceived": rv < 0,
				"witnesses": ["nightworker"] if k != "nightworker" else ["lin"]})
	if eff.has("shop_block") and String(active.get("shop", "")) != "":
		var mins := int(eff["shop_block"])
		if mins > 0:
			state["blocked"][String(active["shop"])] = int(host.p14_clock) + mins
		else:
			state["blocked"].erase(String(active["shop"]))

func _start_fight(c: Array) -> void:
	var e := active
	if host.ord_node:
		host.ord_node.panic(float(e["x"]), 8.5, 8.0)  # P4-D 民众避让逃开
	awaiting_battle = true
	battle_wait_t = 0.0
	bubble_root.visible = false
	host.bt_return = {"quest_id": "dyn_" + String(e["id"]),
		"x": float(e["x"]) + 1.7, "xp": 35, "cash": 0}
	host._start_group_battle("encounter", "", false,
		float(e["x"]) + 0.2, 0.0, "quest", ["ruinraider"])
	print("DYN fight start ", String(e["id"]))

func _resolve_fight(res: String) -> void:
	var e := active
	if e.is_empty():
		return
	var t := template(String(e["id"]))
	var c: Array = []
	for cc in t["choices"]:
		if String(cc[1]) == "fight":
			c = cc
	e["done"] = true
	e["outcome"] = "fight_" + res
	_record(e, "fight_" + res)
	if host.soc_node:
		# 街头动手是公开事: 巡警记一笔, 新闻次日传遍关键NPC
		host.soc_node.record("citypatrol",
			"dyn_fight_%s_%d" % [String(e["id"]), int(host.p14_clock) / 1440],
			-1, "Hao在街上跟人动了手", {"harmed": true, "public": true})
	if host.ord_node and res != "escape":
		# P4-D 公共秩序: 玩家主动在街上动手, 凭目击证据立案
		# (无人目击不立案; 单人目击警告; 多人/巡警亲见罚款)
		host.ord_node.report_offense("street_assault", float(e["x"]), 2)
	if res == "win":
		host.p14_money += 15
		_consequence(e, "fight_win", String(c[4]), String(c[5]))
		host._p14_say([["Hao", "打完了。€15，算他赔的。街上的人散了，像什么都没发生。"]])
	elif res == "escape":
		_consequence(e, "fight_escape",
			"街头冲突一方撤离，巡警到场时已无事。", "打一半跑了，街上的人都看着呢。")
		host._p14_say([["Hao", "撤了。命比面子值钱，这账以后再算。"]])
	else:
		_consequence(e, "fight_lose",
			"街头冲突一人受伤，送医后情况稳定。", "昨晚打架那个被抬走了，听说伤得不轻。")
		host._p14_say([["Hao", "……输了。这条街不欠我一个赢。"]])
	host._p14_save()
	host._update_p14_hud()
	_start_leave()
	print("DYN fight resolve ", String(e["id"]), " ", res)

func _record(e: Dictionary, outcome: String) -> void:
	var day := int(e["at"]) / 1440
	state["last"][String(e["id"])] = day
	var hist: Array = state["history"]
	hist.append({"id": String(e["id"]), "day": day, "outcome": outcome,
		"x": float(e["x"])})
	while hist.size() > 40:
		hist.pop_front()
	state["history"] = hist

func _consequence(e: Dictionary, outcome: String,
		news_text := "", chatter_text := "") -> void:
	# 后果进电视后续报道(followup) + 街区闲聊话题(复用chatter系统注入)
	var t := template(String(e["id"]))
	if news_text == "":
		news_text = {
			"closure": "临时闭店店铺仍未恢复营业。",
			"sweep": "临时清场完成，街道恢复通行。",
			"storm": "暴雨停运，公交恢复时间未公布。",
		}.get(String(e["id"]), "")
	if chatter_text == "" and outcome == "expired":
		chatter_text = {
			"closure": "那家店关了大半天，押的东西还没人拿回来。",
			"sweep": "清场那晚撤了半条街，第二天又摆回来了。",
			"storm": "暴雨停运，站台的人等到半夜才散。",
			"quarrel": "摊子前吵到半夜，最后巡警来才散。",
			"theft": "被抢的包还没找回来，里面有孩子的药。",
		}.get(String(e["id"]), "")
	var day := int(e["at"]) / 1440
	if news_text != "":
		var ex: Dictionary = host._ext()
		ex["followup"]["dyn_%s_%d" % [String(e["id"]), day]] = {
			"title": String(t["name"]), "aired": false, "text": news_text}
	if chatter_text != "":
		host._chatter_inject("dyn_%s_%d" % [String(e["id"]), day],
			chatter_text, "Questa strada non dorme mai, cazzo.", "dyn_")

# ---------- 存档 ----------
func serialize() -> Dictionary:
	return state.duplicate(true)

func deserialize(d: Dictionary) -> void:
	if d.is_empty():
		return
	for k in ["plan_day", "plan", "last", "history", "blocked"]:
		if d.has(k):
			state[k] = d[k].duplicate(true) if d[k] is Dictionary or d[k] is Array else d[k]
	_clear_active()
	_ensure_plan()
	# 读档时事件窗口内: 重新发生(演员重建), 已完成不重演
	for e in state["plan"]:
		if not bool(e["done"]) and int(host.p14_clock) >= int(e["at"]) \
				and int(host.p14_clock) <= int(e["at"]) + EVENT_WINDOW:
			var t := template(String(e["id"]))
			if not bool(t.get("rain", false)) or float(host.wx_rain_f) >= 0.35:
				_spawn(e)
			break
