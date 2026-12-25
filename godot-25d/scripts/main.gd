extends Node3D
## 《夜莺》2.5D 单屏技术样板（2026-12-23 技术路线修正）
## 真实3D环境 + 像素化材质 + 2D剪影角色 + 长焦电影镜头。
## 反射：镜像相机真实平面反射（地面 shader 投影采样）。
## 景深：前景层单独 SubViewport 渲染 + 模糊合成；远景雾做空气透视。
## 层：1=世界 2=前景(失焦) 4=地面(反射相机排除)

const L_WORLD := 1
const L_FG := 2
const L_GROUND := 4
const VIEW := Vector2i(768, 329)
const CAM_H := 2.224  # Hao 18:25 锁定俯角2.5°：1.35+20*tan(2.5°)，构图再上移一点点(frustum_offset)
const CAM_Z := 20.0
const CAM_LOOK_Y := 1.35

var tex := {}
var cam: Camera3D
var fg_cam: Camera3D
var refl_cam: Camera3D
var ground_mat: ShaderMaterial
var fg_vp_ref: SubViewport
var refl_vp_ref: SubViewport
var hero: Sprite3D
var hero_blob: MeshInstance3D
var npcs: Array = []
var ambient: Array = []  # 环境路人：男女老少/儿童/推车/狗/猫，偶发经过
var cart_root: Node3D
var ambientdemo := false
var raindemo := false  # --raindemo 雨夜街道行走30秒有声录像
var traffic: Array = []  # 中远景停泊+双向通行车辆（假光池，无实时反射）
var trafficdemo := false
var skylinedemo := false
var far_root: Node3D
var far_train: Node3D
const SKYLINE_T0 := 300.0
const TRAFFIC_T0 := 200.0
const AMBIENT_T0 := 100.0  # 演示窗 t∈[100,120]：母子/推车/狗/猫各一类经过
var fg_walker: Sprite3D
var neon_light: OmniLight3D
var neon_mat: StandardMaterial3D
var tv_mats: Array = []
var demo := false
var demo_frame := 0
var shot_name := ""
var apt_shot := -1.0  # --aptshot=<公寓局部x> 与--shot配合拍公寓机位
var shot_frame := 0
var hero_fixed := -4.3
var fixed_t := 7.5
var old_cam := false
var pitch_override := -1.0
var pano := false  # --pano 全街拼接截图：隐藏主角/前景层/标签，防重影（仅截图）
var _shot_vis_applied := false  # --pitch=deg 仅对比截图用，默认-1不改机位
var camdemo := false
var hero_x := 100.85  # 起点：安全屋公寓玄关
var hero_dir := 1
var hero_dist := 0.0  # 累计实际行走距离，步伐相位由此驱动防滑步
var woman_dist := 0.0  # 映月开场行走累计距离, 帧按距离驱动不按时间
var _hero_prev_x := 100.85
var touch_move := 0.0
var touch_z := 0.0
var touch_e := false
var hero_level := 3  # 0=夜市 1=废楼屋顶 2=地下通道 3=安全屋公寓 4=办公楼(暂停) 5=BAR室内
var hero_floor := 0.0
var cam_floor := 0.0
var door_open := false
var iron_door: Node3D
var shortcut_gate: Node3D
var manhole_cover: Node3D
# v9 开场亲密戏：成年女性 + 淋浴/穿衣/沙发对话/自由交流
var woman: Sprite3D
var woman_blob: MeshInstance3D
var woman_x := 107.25
var woman_z := -1.40
var woman_frame := "woman-sitface-0"
var woman_flip := false
var woman_outlines: Array = []  # v25 开场映月白色涟漪点（8向偏移副本）
var woman_armed := false
var woman_talk_idx := 0
var woman_talk_t := 0.0
var hero_custom := ""  # 非空时覆盖主角帧（裸体/淋浴/穿衣/坐姿）
var hero_custom_z := -999.0
var hero_custom_y := 0.0
var opening := false
var opening_phase := 0  # 单一路线: 20餐桌吃饭 11走露台 21并肩看壁画抽烟 22看壁画聊天 14扫射 15拖行 16跪地止血/死亡 17带伤自由(9=旧自由)
var p13demo := false
var story_dead := false
var hero_wounded := false
var apt_damaged := false
var cam_shake := 0.0
var cam_event := 0.0  # P1-3 露台事件镜头推近
var damage_root: Node3D
var tracer_root: Node3D
var tracers: Array = []
var muzzle_flash: MeshInstance3D
var muzzle_light: OmniLight3D
var blood_fx: GPUParticles3D
var spark_fx: GPUParticles3D
var terrace_bulbs: Array = []
var terrace_lights: Array = []
var hero_blood_spr: Sprite3D
var hero_blood_cache := {}  # 帧名->alpha遮罩裁切后的肩伤血迹纹理
var blood_trail_x := -999.0
var p13_dots: Array = []  # 线索白点 {id,pos,stand,face,node,mat}
var p13_pending := ""
var p13_armed := ""
var exam_active := false
var gun_player: AudioStreamPlayer
var glass_player: AudioStreamPlayer
var heart_player: AudioStreamPlayer
# v15 枪声逐发空间声源池（与22发曳光同步触发）
var muzzle_players: Array = []
var whiz_players: Array = []
var impact_players: Array = []
var hit_players: Array = []
var gun_pool_idx := 0
var gun_fired := {}
var gun_pending: Array = []
var gun_shot_count := 0
var gun_whiz_count := 0
var gun_impact_count := 0
var gun_hit_count := 0
var opening_t := 0.0
var openingdemo := false
var openingtest := false
var openingwalkdemo := false  # 开场行走+阳台对话推进录制钩子
var walkcap := "after"
var hero_seated := false
var hero_stand_t := 0.0
var shower_water: GPUParticles3D
var tv_screen_mat: StandardMaterial3D
var tv_light: OmniLight3D
var shower_steam: GPUParticles3D
var apt_chair_e: Node3D  # 餐桌东椅(映月)
var apt_chair_w: Node3D  # 餐桌西椅(Hao)
var dlg_panel: PanelContainer
var dlg_hint: Label
var dlg_label: RichTextLabel
var dlg_t := 0.0
var dlg_auto := false  # 仅演示钩子内部用, 无AUTO按钮(Hao 2026-12-24删)
# 对话气泡(Hao 2026-12-25): 发言人头边小半透明白气泡+三点省略号, 浮动/依次亮
var dlg_who := ""
var dlg_phone := false  # 电话对话: 对方不在场, 气泡按听筒位置(主角头边)
var dlg_npc_spr: Sprite3D  # 最近对话的客人/路人/店员精灵(无专名映射时兜底)
var dlg_bubble: Control
var dlg_bubble_dots: Array = []
var dlg_bubble_pos := Vector2(-999, -999)
var dlg_bubble_alpha := 0.0
var dlg_bubble_prev_t := -1.0
var user_btn: Button  # 左上实心用户图标小按钮: 打开角色卡片
var char_panel: PanelContainer
var char_box: VBoxContainer
var char_page := 0  # 0状态 1装备 2任务 3增益 4设置
var control_mode := "touch"  # touch触摸点击 / stick摇杆+A(Hao 2026-12-25)
var joy_base: Panel
var joy_knob: Panel
var joy_vec := Vector2.ZERO
var joy_touch_id := -1
var a_btn: Button
var chardemo := false
var chartest := false
var skip_btn: Button  # v17 开发阶段跳过剧情到下个动作点
var last_click_msec := -10000  # v17 点击防抖：一次点击只推进一句
var last_click_pos := Vector2(-999, -999)
var hero_running := false  # 双击地面跑动(单击走), 到达/改点/键盘取消
var run_dist := 0.0  # 跑动累计距离驱动步频防滑步
var open_lines: Array = []  # 开场当前对话段 [[说话人, 台词], ...]
var open_line_idx := 0
var open_line_t := 0.0
var caption_label: Label
# v15 实玩修复：双指/滚轮缩放、白点近显、线索琥珀点+弱提示
var zoom_target := 1.0
var zoom_cur := 1.0
var touch_points := {}
var touch_press_pos := Vector2.ZERO
var touch_press_msec := 0
var pinch_active := false
var pinch_d0 := 0.0
var pinch_z0 := 1.0
var touch_suppress_click := false
var clue_hint_label: Label
var clues_examined := {}
# ===== P1-4 调查与生存 =====
var p14test := false
var p14demo := false
var p14_stage := 0  # 0搜查 1处理伤势/联系 2去BAR见阿May 3准备物资 4回家休息 5完成
var p14_hp := 72.0
var p14_hunger := 38.0  # 饱腹 0-100
var p14_fatigue := 52.0  # 疲倦 0-100
var p14_stam_boost := 0.0  # 红牛/咖啡/进食临时抬战斗体力上限(下一场战斗消耗)
var p14_money := 30
var p14_clock := 23 * 60 + 35  # 游戏分钟，23:35起
var p14_clock_acc := 0.0
var p14_inv := {"bandage": 0, "painkiller": 0, "raw_food": 0, "meal": 0,
	"drink": 0, "snack": 0, "knife": 0, "tool": 0, "token": 0, "shells": 0,
	"redbull": 0}  # 红牛: 下一场战斗体力上限+20
var p14_bandaged := false
var p14_pain_until := -1
var p14_ate := false
var p14_rested := false
var p14_called := false
var p14_met_may := false
var p14_attitude := 0  # 阿May态度：选择影响信息与价格
var p14_weapon_tier := 0  # 武器三档: 0廉价直刀 1像样太刀 2公司制式刃 (docs/12 成长曲线)
var p14_armor_tier := 0  # 防具三档: 0无 1防刺夹克 2公司防暴甲
var p14_weapon_dur := 100.0  # 当前武器耐久0-100: 低了攻击降, 修理店按磨损维修(docs/12)
var p14_jobs_done := {}  # 打工/跑腿每日各一次: key=job_id@天数
# P2-2C1 永久成长: XP唯一数据源, Lv由阈值算; 刀系熟练后台积累
const XP_THRESHOLDS := [0, 50, 130, 240, 380, 560, 790, 1060, 1380, 1750]
var combat_xp_total := 0
var weapon_mastery_blade := 28.0
var cleared_ids := {}  # 固定遭遇已清(防重复奖励)
var practice_log := {}  # 失败练习: encounter@day -> true
var practice_day := {}  # day -> 当日练习收益次数(上限2)
var repeat_day := {}  # day -> 重复巡逻胜利次数(上限2)
var bt_encounter_id := ""
var growtest := false
func hero_lv() -> int:
	var lv := 1
	for i in XP_THRESHOLDS.size():
		if combat_xp_total >= int(XP_THRESHOLDS[i]): lv = i + 1
	return mini(lv, 10)
func hero_max_hp() -> float:
	return 100.0 + 2.0 * float(hero_lv() - 1)
func hero_damage_mult() -> float:
	return 1.0 + 0.02 * float(hero_lv() - 1)
func _grant_xp(amount: int) -> int:
	var before := hero_lv()
	combat_xp_total = maxi(0, combat_xp_total + amount)
	return hero_lv() - before  # 升级不回血: 当前HP绝对值不变
func _apply_battle_growth(res: String, encounter_id: String, xp_reward: int, valid_actions: int) -> Dictionary:
	# 通用遭遇结算(幂等): 固定胜利只发一次XP+熟练+4; 重复胜利熟练+2;
	# 败退不发XP, 有效动作>=3首次练习+1熟练(每遭遇每日1/全局每日2)
	var out := {"xp": 0, "mastery": 0.0, "levelup": 0}
	if encounter_id == "": return out
	var day := int(p14_clock / 1440)
	if res == "win":
		if cleared_ids.has(encounter_id):
			var n := int(repeat_day.get(day, 0))
			if n >= 2: return out
			repeat_day[day] = n + 1
			var xp := int(floor(float(xp_reward) * (1.0 if n == 0 else 0.5)))
			out["levelup"] = _grant_xp(xp); out["xp"] = xp
			weapon_mastery_blade = minf(80.0, weapon_mastery_blade + 2.0); out["mastery"] = 2.0
		else:
			cleared_ids[encounter_id] = true
			out["levelup"] = _grant_xp(xp_reward); out["xp"] = xp_reward
			weapon_mastery_blade = minf(80.0, weapon_mastery_blade + 4.0); out["mastery"] = 4.0
	elif valid_actions >= 3:
		var key := "%s@%d" % [encounter_id, day]
		if not practice_log.has(key) and int(practice_day.get(day, 0)) < 2:
			practice_log[key] = true
			practice_day[day] = int(practice_day.get(day, 0)) + 1
			weapon_mastery_blade = minf(80.0, weapon_mastery_blade + 1.0); out["mastery"] = 1.0
	return out
var p14_purchases := 0
var p14_bought := {}
var p14_inquired := {}
var p14_done := false
var corpse_handled := false  # v23 映月遗体已处理（不能一直留在公寓）
var corpse_method := ""  # may=阿May收尸人 self=自己转移藏匿
var blood_cleaned := false  # v23 血迹已清理（可选）
var may_debt := 0  # 欠阿May的收尸钱（现金不足时记账）
var blood_decals: Array = []
var clue_hole_nodes: Array = []  # v25 弹孔贴花（黄感叹号光晕用）
var clue_shell_nodes: Array = []
var clue_token_node: MeshInstance3D
var status_label: Label
var objective_label: Label
var bag_btn: Button
var load_btn: Button  # v22 明确读档入口（右上，与背包并排）
var battle_test_btn: Button  # 测试用战斗入口（左上常驻，Hao 直接测战斗效果）
var battle_test_btns: Array = []
var battle_test_menu: PanelContainer  # v32 测试菜单(默认收起,小按钮展开)
var battle_test_mode := false
var bt_settled := false  # P2-FIX: 本场战斗只结算一次(奖励/扣钱/血量/时钟/存档)
var battle_test_saved := {}
var v22demo := false
var v23demo := false
var v24demo := false
var v25demo := false
# P2-1 三拍战斗
var battletest := false
var battledemo := false
var interactdemo := false
var interact_step := -1
var interact_t := 0.0
var rundemo := false
var rundemo_t := 0.0
var rundemo_n := 0
var battle_active := false
var battle_done := false
var bt_phase := ""
var bt_round := 1
var bt_beat := 0
var bt_beat_t := 0.0
var bt_beat_applied := false
var bt_ev := {}
var bt_plan: Array = []
var bt_enemy_plan: Array = ["slash", "guard", "thrust"]
var bt_weapon := "katana"
var bt_hp_e := 95.0
var bt_post_p := 100.0
var bt_post_e := 100.0
var bt_stam_p := 100.0
var bt_stam_e := 100.0
var bt_bleed_p := 0
var bt_bleed_e := 0
var bt_stagger_p := false
var bt_stagger_e := false
var bt_result := ""
var bt_hero_x := 0.0
var bt_enemy_x := 0.0
var bt_enemy: Sprite3D
var bt_light: OmniLight3D
var bt_enemy_blob: MeshInstance3D
var bt_arc: Sprite3D
var bt_spark_fx: GPUParticles3D
var bt_blood_fx: GPUParticles3D
var bt_dmg_label: Label3D
var bt_dmg_t := 0.0
var bt_music: AudioStreamPlayer
var bt_sfx := {}
var combat_sfx := {}
var audio_event_bus := {}  # MASTER registry event -> bus
var master_audio_loaded := 0
var master_audio_paths := {}      # Hao 音效包 v1.0: 类别 -> [AudioStream] (CC0, 见 assets/audio/combat/LICENSES.md)
var combat_pool: Array = []
var combat_pool_i := 0
var combat_last := {}
var combat_played := {}   # 类别 -> 触发次数 (验收统计)
var bt_ui: Control
var bt_panel: PanelContainer
var bt_log: Label
var bt_hint: Label
var bt_intent: Label
var bt_bars: Array = []
var bt_slot_btns: Array = []
var bt_move_btns := {}
var bt_weapon_btn: Button
var bt_start_btn: Button
# v28 战斗大改: 残影/多重刀光/光条/地面光池/闪光/顿帧/镜头推拉
var bt_ghosts: Array = []
var bt_arcs: Array = []
var bt_streaks: Array = []
var bt_pools: Array = []
var bt_pool_mats: Array = []
var bt_flash_rect: ColorRect
var bt_hitstop := 0.0
var bt_flash := 0.0
var bt_ghost_t := 0.0
var bt_hero_y := 0.0
var bt_enemy_y := 0.0
var bt_intent_chips: Array = []
var bt_whooshed := false
var bt_street_enemy: Sprite3D
var bt_enemy_outlines: Array = []
# P2-1A 群战底层（新系统，覆盖三拍单挑旧原型；旧代码仅复用素材/街道敌人）
var group_battle: Node3D
var grouptest := false
var p2fixtest := false
var groupdemo := false
var p2demo := false
var p2demo_nofx := false
var p2demo_t := 0.0
var p2demo_stage := 0
var guarddemo := false
var guarddemo_t := 0.0
var guarddemo_stage := 0
var stancedemo := false
var stancedemo_t := 0.0
var stancedemo_stage := 0
var weatherdemo := false
var statusdemo := false
var statusdemo_t := 0.0
var statusdemo_stage := 0
var fourcmdemo := false
var fourcmdemo_t := 0.0
var fourcmdemo_stage := 0
var fourcmdemo_emerg_done := false
var dodgedemo := false
var dodgedemo_t := 0.0
var dodgedemo_stage := 0
var bossdemo := false
var scavdemo := false
var carddemo := false
var c2framedemo := false
var flowdemo := false
var battlecamdemo := false  # --battlecamdemo 入战推近/背景压暗/右轮廓/环境音消掉验收
var geardemo := false
var cardtest := false
var carddemo_t := 0.0
var carddemo_stage := 0
var scavdemo_t := 0.0
var scavdemo_stage := 0
var bossdemo_t := 0.0
var bossdemo_stage := 0
var p21ddemo := false
var p21ddemo_t := 0.0
var p21ddemo_stage := 0
var weatherdemo_t := 0.0
var weatherdemo_stage := 0
var battle_weather := "rain"  # P2-1C：晴夜/雨夜（battle_group 同步）
# ---- P2-2 废弃办公楼（level 4，剖面多层 x[200,234]）----
const OFF_X := 200.0
const OFF_W := 34.0
const OFF_FLOOR_Y := [-3.4, 0.0, 3.4, 6.8]  # B1车库/1F大堂/2F办公区/3F档案室
const OFF_FLOOR_NAME := ["B1 · 地下車庫", "1F · 大堂", "2F · 辦公區", "3F · 檔案室"]
var office_root: Node3D
var office_node: Node3D  # scripts/office.gd 独立逻辑(P2-2A docs/14)
var office_floor := 0
var office_stage := 0  # 0未进 1潜入B1 2到1F 3到2F 4到3F 5取证撤离完成
var office_shortcut := false  # 西侧消防楼梯间已从3F内侧解锁(直达B1侧门)
var office_loot := {}  # 已搜刮点 id->true
var office_guards: Array = []  # {id,floor,x,lo,hi,dir,sc,boss,defeated,cool,spr,blob}
var office_gate: Node3D  # 消防楼梯间栅门(未解锁锁闭)
var office_hero_z := 0.2  # 办公楼人物进深: 通行带0.2 / 楼梯道-1.5 / 消防梯-2.9
var office_hero_y := -999.0  # 走楼梯时脚高覆盖(-999=按楼层地面)
var officedemo := false
var officedemo_t := 0.0
var officedemo_stage := 0
var officetest := false
var officestairdemo := false
var c2demo := false
# ---- BAR 室内（level 5，独立场景 x[300,310]，图纸坐标 x右/z向内，Godot z=-图纸z）----
const BAR_X := 300.0
const BAR_W := 10.0
const BAR_D := 5.1
var bar_root: Node3D
var hero_bar_z := 0.85  # 图纸深度(0临街前墙..5.1后墙)
var bar_entering := false  # 街道门廊走入中, 到位切室内
var bar_path: Array = []  # 室内导航航点 [Vector2(世界x, 图纸z)]
var nav_tz := -1.0  # 室内导航目标图纸深度
var bar_lights: Array = []  # [light, base, kind] kind=warm/window/neon
var bar_emissives: Array = []  # [mat, base, kind] kind=warm/neon(无玻璃)
var bar_fan: Node3D
var bar_guests: Node3D  # 公共室内客人通用系统(interior_guests.gd), BAR先行
var bartest := false
# ---- I2 诊所（level 6 表层 / 7 地下，docs/13）----
const CLINIC_X := 340.0
const CLINIC_W := 10.4
const CLINIC_D := 4.4
const CLINIC_B_X := 380.0
const CLINIC_B_W := 12.0
const CLINIC_B_D := 4.6
var clinic_root: Node3D
var clinic_b_root: Node3D
var hero_clinic_z := 0.85
var clinic_entering := false
var clinic_path: Array = []
var clinic_lights: Array = []
var clinic_emissives: Array = []
var clinic_guests: Node3D
var clinic_staff_leaf: Node3D
var doctor_spr: Sprite3D
var doctor_blob: MeshInstance3D
var doctor_phase := 0.0
var doctor_act := "write"  # 沈医生专属帧状态机(Hao 2026-12-24供包128PNG)
var doctor_dir := "r"  # 左右独立朝向帧, 永不flip_h镜像(义肢细节)
var doctor_act_t := 0.0
var doctor_path: Array = []
var doctor_routine := 0  # 0写账本 1去洗手 2洗手 3回挂号台 4电话 5待机
var doctor_one_shot := ""
var doctor_one_shot_t := 0.0
var clinic_treating := false
var clinic_staff_door_open := false
var clinic_quest_stage := 0  # 0未触发1听闻2调查3抉择后待深夜5结算
var clinic_facts := {}
var clinic_choice := ""
var clinic_doctor_rel := 0
var clinic_night_done := false
var clinic_reward_done := false
var clinic_prosthetic_hook := false
var clinictest := false
# ---- I3 ALIMENTARI杂货(level8表层/10储藏室4.5x3.5, docs/13) ----
const ALI_X := 420.0
const ALI_W := 9.6
const ALI_D := 3.95
const ALI_S_X := 460.0
const ALI_S_W := 4.5
const ALI_S_D := 3.5
var ali_root: Node3D
var ali_s_root: Node3D
var hero_ali_z := 0.85
var ali_entering := false
var ali_path: Array = []
var ali_lights: Array = []
var ali_emissives: Array = []
var ali_guests: Node3D
var ali_staff_leaf: Node3D
var lin_spr: Sprite3D  # 林姨专属帧(72PNG九动作, Hao 2026-12-25供包)
var lin_blob: MeshInstance3D
var lin_phase := 0.0
var lin_routine := 0
var lin_act := "write"
var lin_act_t := 0.0
var lin_one_shot_t := 0.0  # 真实成交后递商品trade单次(开面板不算)
var ali_staff_door_open := false
var ali_quest_stage := 0  # 0未触发1送货发现留饭2调查5结算
var ali_facts := {}
var ali_choice := ""
var ali_lin_rel := 0
var ali_debt := 0  # 赊账欠款(上限60)
var ali_credit_mode := false
var ali_stock := {"snack": 12, "drink": 10, "redbull": 6, "raw_food": 8}
var ali_stock_day := -1
var ali_reward_done := false
var ali_back_hook := false  # 后巷卸货出口预留接口(锁闭不扩街)
var alitest := false
var alitest_done := false
# ---- I4 维修铺(level9表层8.6x4.4/11工房5x3.8, docs/13) ----
const REP_X := 500.0
const REP_W := 8.6
const REP_D := 4.4
const REP_W_X := 540.0
const REP_W_W := 5.0
const REP_W_D := 3.8
var rep_root: Node3D
var rep_w_root: Node3D
var hero_rep_z := 0.85
var rep_entering := false
var rep_path: Array = []
var rep_lights: Array = []
var rep_emissives: Array = []
var rep_guests: Node3D
var rep_staff_leaf: Node3D
var zhou_spr: Sprite3D  # 老周专属64PNG八动作(Hao供包, 归档assets-zhou-v1)
var zhou_blob: MeshInstance3D
var zhou_phase := 0.0
var zhou_routine := 0
var zhou_act_t := 0.0
var zhou_act := "repair"
var zhou_one_shot_t := 0.0  # 真实成交后trade单次(开面板不算)
var rep_staff_door_open := false
var rep_quest_stage := 0  # 0未触发1发现记录2调查5结算
var rep_facts := {}
var rep_choice := ""
var rep_zhou_rel := 0
var rep_reward_done := false
var rep_prosthetic_hook := false  # 第一章后义肢维护/编号接口, 提前不解锁
var rep_services_done := {}
var reptest := false
var reptest_done := false
var clinictest_done := false
var clinicdemo := false
var clinicdemo_t := 0.0
var clinicdemo_stage := 0
var lifedemo := false
var bardemo := false
var npcdemo := false
var npcdemo_t := 0.0
var npcdemo_stage := 0
var markdemo := false
var markdemo_t := 0.0
var markdemo_stage := 0
var bubbledemo := false
var bubbledemo_t := 0.0
var bubbledemo_stage := 0
var bardemo_t := 0.0
var bardemo_stage := 0
var bt_arena_x := 18.6  # 当前战斗原点(街道18.6 / 办公楼内原地)
var bt_arena_y := 0.0
var bt_context := "street"  # street/office
var bt_return := {}  # 战后返回 {level,x,floor,guard_id}
var groupdemo_t := 0.0
var groupdemo_stage := 0
var gauntletdemo := false
var gauntletdemo_t := 0.0
var gauntletdemo_stage := 0
# 战斗专用摄影机（Hao 2026-12-24 视觉样片）：推近参战者、背景压暗降饱和、
# 路人离场、菜单交锋收起；不打白光，靠店铺侧光/轮廓光/地面反射立人物
var battlevisualdemo := false
var p3demo := false
var p3_node: Node3D
var bvisual_t := 0.0
var bvisual_stage := 0
var battle_cam := 0.0        # 0=街道探索镜头 1=战斗镜头，平滑过渡
var battle_cam_x := 18.6
var battle_cam_z := 20.0
var _prev_set_t := -1.0
var battle_vignette: ColorRect
var fg_rect_ref: TextureRect
var battle_emissives: Array = []  # [mat, base_energy] 招牌/发光面，战斗时压暗
var battle_lights: Array = []     # [light, base_energy]
var battle_mats_collected := false
var parked_cars: Array = []
var healthydemo := false  # 开场单一路线的演示截图钩子(eat/mural/shooting/drag)
var v27demo := false  # v27 字体验证: 映月首句截图后退出
var open_from_h := 4.47  # phase11 起点(餐桌西端HAO位)
var open_from_w := 6.52  # 餐桌东端映月位
var bag_panel: PanelContainer
var bag_box: VBoxContainer
var choice_panel: PanelContainer
var choice_box: VBoxContainer
var pending_choice := ""
var shop_panel: PanelContainer
var shop_box: VBoxContainer
var shop_title: Label
var cur_shop := ""
var act_kind := ""
var act_t := 0.0
var act_dur := 0.0
var may_spr: Sprite3D
var may_act := "idle"  # idle/walk/sitface/trade/talk/phone/drink/getup (阿May专有帧)
var may_act_t := 0.0
var may_phase := 0.0
var may_path: Array = []  # Vector2(x, 图纸z) 阿May真实走动路径, 不瞬移
var may_patrol_x := 7.05
var may_blob: MeshInstance3D
var v15demo := false
# S1/S2 音频：空间发射器 + 动态混音，首次点击解锁
var audio_unlocked := false
var amb_players: Dictionary = {}
var music_street: AudioStreamPlayer
var music_restricted: AudioStreamPlayer
var music_apt: AudioStreamPlayer  # 公寓氛围乐（bar钢琴2D低音量，开场可闻）
var audio_listener: AudioListener3D  # 监听点跟主角（旧版无监听=按相机z~20算距离，3D声源全被衰减/超max_distance静音）
var audiotest := false
var veh_l2r: AudioStreamPlayer
var veh_r2l: AudioStreamPlayer
var street_music_t := -1.0
var street_music_wait := 3.0  # v14: 进街3s起（旧20s+曲间40s像没音乐）
var hero_eye_spr: Sprite3D
var light_registry: Array = []  # 真实光源注册表：全角色轮廓光按位置/颜色/距离实时算
# 全角色统一光影注册表（Hao: 任何角色遵循主角光影类型，不能太纸片）：
# 每项 {spr, rim_l, rim_r, base, strength, blob, capture_base, col, wl, wr, frame}
# 单边环境轮廓光掩模 + 环境明暗/色温调制 + 接触阴影，见 _apply_char_lighting。
var char_light_entries: Array = []
var _char_light_last_t := -1.0
var tunnel_root: Node3D
var street_nodes: Array = []
var zone_label: Label
var loopdemo := false
var clickdemo := false
var clicktest := false
# 点击制导航（Hao 22:40）：点地走 / 点白点先走近站定、再点才进入
var nav_has := false
var nav_x := 0.0
var nav_face := 0
var nav_z_has := false
var nav_z := 0.0
var nav_block_t := 0.0
var nav_prev_x := 0.0
var pending_dot := ""
var armed_dot := ""
var pending_apt := -1
var armed_apt := -1
var click_dots: Array = []  # {id,level,pos,stand,face,action,arg,node,mat}
var npc_dot_nodes: Array = []  # NPC互动白点池 {node,mat,info} 动态跟随NPC
var stall_clerks: Array = []  # {spr,stall_x}
var pending_npc: Dictionary = {}
var hl_npc: Dictionary = {}  # 已高亮NPC(再点才对话, Hao 2026-12-25)
var npc_line_i := 0
var click_marker: MeshInstance3D
var click_marker_t := 0.0
var stairdemo := false
var shot_level := -1  # --level=N 截图指定层（地下标签验证）
var looptest := false
var fgdemo := false
var safedemo := false
var alleydemo := false
var safe_door_open := false
var safe_door_pivot: Node3D
var safe_front_mat: StandardMaterial3D
var safe_win_mat: StandardMaterial3D
var env_ref: Environment
var sun_ref: DirectionalLight3D
var char_fill: OmniLight3D  # 跟随主角前侧补光: shaded人物吃场景光  # 月光/日光同一方向光, 昼夜切换色温能量角度
var indoor_face_lights: Array = []  # [{spr, light, y_off}] 室内上半身柔和顺暖光(Hao 2026-12-24 19:58)
var dn_lights: Array = []  # [light, base_energy, kind, base_color] kind=street/indoor/window/terrace
var dn_emissives: Array = []  # [mat, base_energy, kind] kind=sign/city/terrace/indoor
var dn_collected := false
var dn_day := 0.0  # 昼夜: 0=夜 1=白天 (真实时钟 p14_clock 驱动)
var dn_warm := 0.0  # 清晨/黄昏暖光权重
var dn_side := 0.0  # 太阳方位: +东(右) -西(左)
var dn_sun_col := Color(0.45, 0.58, 0.85)
var dn_sign_f := 1.0  # 招牌发光系数(白天收, 战斗冻结回1)
var sun_gloss_f := 0.0  # 晴天地面阳光反光强度(白天晴干才有, 阴/雨/夜/战斗收掉)
# 天气系统(Hao 2026-12-24): 晴/阴/雨与昼夜正交, 随世界时钟演变;
# 地面湿润度连续量驱动水坑显隐/倒影/湿滑, 雨停后保留逐渐干涸
var wx_state := "rain"  # clear/cloudy/rain, 开局雨夜
var wx_until := 0  # 当前天气持续到(游戏分钟绝对值)
var wx_rain_f := 1.0  # 雨势平滑量(过渡不跳变不频闪)
var wx_cloud_f := 0.85  # 云量平滑量
var ground_wet := 1.0  # 地面湿润度 0干..1湿透
var wx_last_clock := -1
var wx_arg := ""  # --weather=clear|cloudy|rain|afterrain 验收指定
var wx_wet_arg := -1.0  # --wet=0..1
var life_agents: Array = []  # 白天目的性行人(去摊位/店门驻足再离开)
var residential_windows: Array = []  # [glass_mat, base_energy, phase, lit] 住宅窗时段亮灭
var facade_mats: Array = []  # [facade_mat, phase] 立面窗光按时段
var laundry_items: Array = []  # {node, base_rot, phase} 晴天晾衣随风, 雨天收起
var window_activity: Array = []  # {node, phase, base_x} 窗帘低频活动
var awning_drips: Array = []  # {pos, phase} 雨棚边缘滴水点
var drip_nodes: Array = []
var splash_nodes: Array = []
var citylife_t := 0.0
var city_demo := ""  # --citydemo=day|weather 连续录像钩子
var city_demo_t := 0.0
var apt_win_glass_mats: Array = []
var indoor_factor := 1.0
var terrace_factor := 0.0  # 主角上露台时相机拉远抬高俯看高空下方
var below_cars: Array = []
var chimney_smoke: GPUParticles3D  # 露台下方远处街道车流光点  # 起点在公寓，初始即室内机位，避免开局相机过渡错位
var rain_player: AudioStreamPlayer
var bird_player: AudioStreamPlayer  # 晴天清晨鸟鸣(程序合成啁啾, 无外部音源)
var room_player: AudioStreamPlayer
var rain_filter: AudioEffectLowPassFilter
const ALLEY_X := 6.2
const MANHOLE_X := -31.8  # 地下捷径出口：街道最左端阴井盖（Hao定，不再通公寓）
const APT_DOOR_X := -28.6  # V2：安全屋只从居民楼A入口进入
const SHOP_DOORS := [-28.6, -23.8, -13.6, -3.5, 1.9, 4.35, 12.9, 16.3, 23.2]
var hero_zoff := 0.0  # 店门前 W/S 走入凹门廊一小步（0=行走带，-3.95=门槛内）
var loop_frame := 0
var t_now := 0.0
var rng := RandomNumberGenerator.new()

# 老主角/老敌人模型冻结禁用(Hao 2026-12-24定版): 资产已移出工程至
# ~/workspace/games/nightingale/frozen-old-hero/(保留可回滚), 全游戏只用
# Hao人物包新模型(btp-*/hero2-*/hero-<生活动作>-*/woman-*/may-*)。
# 任何路径引用老资产直接报错拦截并记录, 不静默回退; 缺新帧列清单报Hao。
const FROZEN_OLD_PREFIXES := ["bt-hero-", "bt2-hero-", "bt-enemy-", "bt2-enemy-", "hero2-eye-"]
var frozen_old_blocked := 0
func is_frozen_old(n: String) -> bool:
	for pre in FROZEN_OLD_PREFIXES:
		if n.begins_with(pre):
			return true
	if n.begins_with("hero-") and n.length() > 5 and n[5].is_valid_int():
		return true  # hero-0..7 旧走路帧
	return false

func load_tex(n: String) -> Texture2D:
	if is_frozen_old(n):
		frozen_old_blocked += 1
		push_error("FROZEN_OLD_MODEL_BLOCKED load_tex: " + n)
		return null
	if not tex.has(n):
		tex[n] = load("res://assets/" + n + ".png")
	return tex[n]

func mat_albedo(n: String, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load_tex(n)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = rough
	m.metallic = metal
	return m

func mat_color(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func mat_emissive_tex(n: String, energy := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load_tex(n)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.emission_enabled = true
	m.emission_texture = load_tex(n)
	m.emission = Color.WHITE
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_energy_multiplier = energy
	m.roughness = 0.6
	return m

func box(parent: Node, pos: Vector3, size: Vector3, material: Material,
		layer := L_WORLD, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = material
	mi.mesh = bm
	mi.position = pos
	mi.rotation = rot
	mi.layers = layer
	parent.add_child(mi)
	return mi

func quad(parent: Node, pos: Vector3, size: Vector2, material: Material,
		layer := L_WORLD) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	qm.material = material
	mi.mesh = qm
	mi.position = pos
	mi.layers = layer
	parent.add_child(mi)
	return mi

func cyl(parent: Node, pos: Vector3, r: float, h: float, material: Material,
		layer := L_WORLD, rot := Vector3.ZERO, r_top := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r if r_top < 0.0 else r_top
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 10
	cm.material = material
	mi.mesh = cm
	mi.position = pos
	mi.rotation = rot
	mi.layers = layer
	parent.add_child(mi)
	return mi

func omni(parent: Node, pos: Vector3, color: Color, energy: float,
		range_m: float, shadow := false, register := true) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.omni_attenuation = 1.15
	l.shadow_enabled = shadow
	parent.add_child(l)
	if register:
		light_registry.append(l)
	return l

func sprite(parent: Node, frames: Array, pos: Vector3, pixel := 0.043,
		mod := Color.WHITE, layer := L_WORLD) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = load_tex(frames[0])
	s.pixel_size = pixel
	s.position = pos
	s.modulate = mod
	s.shaded = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	s.layers = layer
	s.set_meta("frames", frames)
	parent.add_child(s)
	return s

func blob(parent: Node, pos: Vector3, sx := 0.85) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load_tex("blob")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	m.no_depth_test = false
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(sx, sx * 0.42)
	pm.material = m
	mi.mesh = pm
	mi.position = pos
	mi.layers = L_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("base_sx", sx)
	parent.add_child(mi)
	return mi

func _ready() -> void:
	rng.seed = 20261223
	var args := OS.get_cmdline_user_args()
	demo = "--demo" in args
	camdemo = "--camdemo" in args
	loopdemo = "--loopdemo" in args
	clickdemo = "--clickdemo" in args
	openingdemo = "--openingdemo" in args
	p13demo = "--p13demo" in args
	v15demo = "--v15demo" in args
	p14test = "--p14test" in args
	p14demo = "--p14demo" in args
	v22demo = "--v22demo" in args
	v23demo = "--v23demo" in args
	v24demo = "--v24demo" in args
	v25demo = "--v25demo" in args
	battletest = "--battletest" in args
	battledemo = "--battledemo" in args
	grouptest = "--grouptest" in args
	p2fixtest = "--p2fixtest" in args
	groupdemo = "--groupdemo" in args
	gauntletdemo = "--gauntletdemo" in args
	p2demo = "--p2demo" in args or "--p2demo-nofx" in args
	p2demo_nofx = "--p2demo-nofx" in args
	guarddemo = "--guarddemo" in args
	stancedemo = "--stancedemo" in args
	weatherdemo = "--weatherdemo" in args
	statusdemo = "--statusdemo" in args
	fourcmdemo = "--fourcmdemo" in args
	dodgedemo = "--dodgedemo" in args
	bossdemo = "--bossdemo" in args
	scavdemo = "--scavdemo" in args
	carddemo = "--carddemo" in args
	c2framedemo = "--c2framedemo" in args
	flowdemo = "--flowdemo" in args
	battlecamdemo = "--battlecamdemo" in args
	geardemo = "--geardemo" in args
	cardtest = "--cardtest" in args
	growtest = "--growtest" in args
	chardemo = "--chardemo" in args
	chartest = "--chartest" in args
	p21ddemo = "--p21ddemo" in args
	officedemo = "--officedemo" in args
	officetest = "--officetest" in args
	officestairdemo = "--officestairdemo" in args
	c2demo = "--c2demo" in args
	bartest = "--bartest" in args
	clinictest = "--clinictest" in args
	alitest = "--alitest" in args
	reptest = "--reptest" in args
	clinicdemo = "--clinicdemo" in args
	lifedemo = "--lifedemo" in args
	bardemo = "--bardemo" in args
	npcdemo = "--npcdemo" in args
	markdemo = "--markdemo" in args
	bubbledemo = "--bubbledemo" in args
	battlevisualdemo = "--battlevisualdemo" in args
	p3demo = "--p3demo" in args
	interactdemo = "--interactdemo" in args
	rundemo = "--rundemo" in args
	healthydemo = "--healthydemo" in args
	v27demo = "--v27demo" in args
	if v27demo:
		healthydemo = true
	if healthydemo:
		openingdemo = true
	if p13demo:
		openingdemo = true
	openingtest = "--openingtest" in args
	openingwalkdemo = "--openingwalkdemo" in args
	audiotest = "--audiotest" in args
	ext_test = "--exttest" in args
	npc6demo = "--npc6demo" in args
	extdemo = "--extdemo" in args
	ruindemo = "--ruindemo" in args
	chatterdemo = "--chatterdemo" in args
	chattertest = "--chattertest" in args
	furntest = "--furntest" in args
	furndemo = "--furndemo" in args
	clicktest = "--clicktest" in args
	stairdemo = "--stairdemo" in args
	looptest = "--looptest" in args
	fgdemo = "--fgdemo" in args
	safedemo = "--safedemo" in args
	alleydemo = "--alleydemo" in args
	aptdemo = "--aptdemo" in args
	apttest = "--apttest" in args
	ambientdemo = "--ambientdemo" in args
	raindemo = "--raindemo" in args
	trafficdemo = "--trafficdemo" in args
	skylinedemo = "--skylinedemo" in args
	old_cam = "--oldcam" in args
	pano = "--pano" in args
	for a in args:
		if a.begins_with("--shot="):
			shot_name = a.trim_prefix("--shot=")
		if a.begins_with("--hero="):
			hero_fixed = float(a.trim_prefix("--hero="))
		if a.begins_with("--t="):
			fixed_t = float(a.trim_prefix("--t="))
		if a.begins_with("--aptshot="):
			apt_shot = float(a.trim_prefix("--aptshot="))
		if a.begins_with("--level="):
			shot_level = int(a.trim_prefix("--level="))
		if a.begins_with("--officefloor="):  # 办公楼截图指定楼层
			office_floor = clampi(int(a.trim_prefix("--officefloor=")), 0, 3)
		if a.begins_with("--pitch="):
			pitch_override = float(a.trim_prefix("--pitch="))
		if a.begins_with("--clock="):  # 截图/验收指定游戏时钟(分钟)
			p14_clock = int(a.trim_prefix("--clock="))
		if a.begins_with("--weather="):  # 验收指定天气 clear/cloudy/rain/afterrain
			wx_arg = a.trim_prefix("--weather=")
		if a.begins_with("--wet="):
			wx_wet_arg = float(a.trim_prefix("--wet="))
		if a.begins_with("--citydemo="):  # day|weather 连续变化录像
			city_demo = a.trim_prefix("--citydemo=")
		if a.begins_with("--walkcap="):
			walkcap = a.trim_prefix("--walkcap=")
	_build_environment()
	_build_ground()
	_build_skyline()
	_build_far_hub()
	_build_buildings()
	_build_stalls_and_props()
	_build_foreground()
	_build_traffic()
	_build_fg_fill()
	_build_benchmark()
	_build_street_v2()
	street_nodes = get_children().duplicate()
	_build_alley_street()
	_build_loop()
	_build_apartment()
	_build_office()
	_build_bar()
	_build_clinic()
	_build_ali()
	_build_rep()
	_build_p13()
	_build_click_dots()
	_ext_build()
	_load_door()
	_build_audio()
	_build_characters()
	_build_citylife()
	_build_particles()
	_build_cameras_and_viewports()
	_build_battle()
	group_battle = preload("res://scripts/battle_group.gd").new()
	add_child(group_battle)
	group_battle.setup(self)
	_collect_daynight()
	_wx_init()
	_init_opening()
	_set_state(0.0)
	if p3demo:
		p3_node = preload("res://scripts/p3_demo.gd").new()
		add_child(p3_node)
		p3_node.setup(self)

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.02, 0.038)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.38, 0.55)
	env.ambient_light_energy = 0.52
	env.fog_enabled = true
	env.fog_light_color = Color(0.045, 0.07, 0.11)
	env.fog_light_energy = 1.0
	env.fog_density = 0.011
	env.glow_enabled = true
	env.glow_intensity = 0.44
	env.glow_strength = 0.64
	env.glow_bloom = 0.22  # 提高阈值: 招牌移动时辉光不逐像素跳
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.10
	env.adjustment_contrast = 1.13
	we.environment = env
	env_ref = env
	add_child(we)
	# 极弱月光方向光，给建筑侧面/屋顶一点冷色体积
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.45, 0.58, 0.85)
	moon.light_energy = 0.38
	moon.rotation_degrees = Vector3(-38, -24, 0)
	moon.shadow_enabled = false  # 阴影罩室内人物全黑, 关方向光阴影(接触影+blob承担)
	moon.shadow_opacity = 0.28
	moon.shadow_bias = 0.06
	moon.shadow_normal_bias = 0.08
	moon.shadow_blur = 1.2
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	moon.directional_shadow_max_distance = 90.0
	sun_ref = moon
	add_child(moon)
	# 镜头侧柔和补光(场景光源): shaded人物正面吃环境光, 不直接贴图;
	# 强度克制, 人物仍偏暗融入环境, 轮廓由身后店铺光单边形成
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.82, 0.84, 0.90)
	fill.light_energy = 0.85
	fill.rotation_degrees = Vector3(-12, 8, 0)
	fill.shadow_enabled = false
	add_child(fill)
	char_fill = OmniLight3D.new()
	char_fill.light_color = Color(0.85, 0.82, 0.88)
	char_fill.light_energy = 1.6
	char_fill.omni_range = 7.5
	char_fill.omni_attenuation = 1.4
	char_fill.shadow_enabled = false
	add_child(char_fill)

func _build_ground() -> void:
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = load("res://shaders/ground.gdshader")
	# Hao 提供真实沥青 PBR（street_asphalt）+ 低频平滑积水 mask
	ground_mat.set_shader_parameter("albedo_tex",
		load("res://assets_p0/materials/street_asphalt/albedo.png"))
	ground_mat.set_shader_parameter("normal_tex",
		load("res://assets_p0/materials/street_asphalt/normal_gl.png"))
	ground_mat.set_shader_parameter("rough_tex",
		load("res://assets_p0/materials/street_asphalt/roughness.png"))
	ground_mat.set_shader_parameter("puddle_tex", load_tex("puddle_mask"))
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(96, 30)
	pm.material = ground_mat
	mi.mesh = pm
	mi.position = Vector3(0, 0, 4)
	mi.layers = L_GROUND
	# 地面不投阴影: 平面自投射在正午方向光下产生整片波纹状 shadow acne
	# (Hao 2026-12-24 判摩尔纹太夸张, 纯色诊断图证实非贴图混叠)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# 人行道台阶（真实高差，摊位立于其上）
	var curb_mat := mat_color(Color(0.17, 0.18, 0.21), 0.6)
	box(self, Vector3(0, 0.07, -2.9), Vector3(96, 0.14, 3.4), curb_mat)
	box(self, Vector3(0, 0.035, -1.18), Vector3(96, 0.07, 0.16),
		mat_color(Color(0.26, 0.27, 0.30), 0.45))

func _build_skyline() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load_tex("skyline")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.emission_enabled = true
	m.emission_texture = load_tex("skyline")
	m.emission = Color(0.75, 0.85, 1.0)
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_energy_multiplier = 0.38
	m.roughness = 1.0
	var xs := [-40.0, -32.5, -25.0, -17.5, -10.0, -2.5, 28.5, 36.0]  # x12.5~19 缺口后不放普通住宅
	var hs := [12.0, 14.5, 11.0, 13.5, 10.5, 12.5, 11.0, 13.0]
	for i in xs.size():
		box(self, Vector3(xs[i], hs[i] / 2.0, -21.0 - float(i % 3) * 2.5),
			Vector3(6.5, hs[i], 4.0), m)
	# 地标塔楼：全程远景可见，建立空间记忆（魂式地标）
	var lm := m.duplicate() as StandardMaterial3D
	lm.emission_energy_multiplier = 0.70
	box(self, Vector3(2.0, 9.0, -24.0), Vector3(7.5, 18.0, 5.0), lm)
	box(self, Vector3(2.0, 18.4, -24.0), Vector3(5.0, 1.2, 4.0), lm)
	var strip := mat_color(Color(0.08, 0.03, 0.03), 0.5)
	strip.emission_enabled = true
	strip.emission = Color(1.0, 0.30, 0.22)
	strip.emission_energy_multiplier = 3.6
	box(self, Vector3(2.0, 14.0, -21.4), Vector3(0.95, 11.0, 0.2), strip)
	cyl(self, Vector3(2.0, 19.8, -24.0), 0.06, 3.0, mat_color(Color(0.2, 0.2, 0.24), 0.6))
	var beacon2 := mat_color(Color(0.2, 0.02, 0.02), 0.4)
	beacon2.emission_enabled = true
	beacon2.emission = Color(1, 0.12, 0.1)
	beacon2.emission_energy_multiplier = 3.2
	var bs := MeshInstance3D.new()
	var bsm := SphereMesh.new()
	bsm.radius = 0.22; bsm.height = 0.44; bsm.material = beacon2
	bs.mesh = bsm
	bs.position = Vector3(2.0, 15.1, -21.4)
	add_child(bs)


# ---- 独立远景层：架空轨道枢纽（x12.5~19 缺口后奇观）----
# 冷灰低对比、z=-34 真实距离 + 跟随系数0.30，视差约为中景1/3；
# 保留天空负空间，地标塔(x=2)不在此轴线不被遮。
func _build_far_hub() -> void:
	far_root = Node3D.new()
	far_root.name = "FarHub"
	far_root.position = Vector3(16.6, 0, -34.0)
	add_child(far_root)
	var steel := mat_color(Color(0.26, 0.32, 0.40), 0.85, 0.25)
	var steel2 := mat_color(Color(0.30, 0.37, 0.46), 0.9, 0.2)
	var darkm := mat_color(Color(0.10, 0.13, 0.18), 0.95)
	var glass := mat_color(Color(0.16, 0.24, 0.32), 0.35, 0.3)
	glass.emission_enabled = true
	glass.emission = Color(0.42, 0.54, 0.66)
	glass.emission_energy_multiplier = 0.38
	# 高架轨道：长 deck 横贯，薄而高，天空负空间在上下
	box(far_root, Vector3(-6, 8.8, 0), Vector3(64, 0.7, 3.2), steel)
	box(far_root, Vector3(-6, 9.45, 1.45), Vector3(64, 0.55, 0.18), steel2)
	box(far_root, Vector3(-6, 9.45, -1.45), Vector3(64, 0.55, 0.18), steel2)
	var edge := mat_color(Color(0.10, 0.14, 0.18), 0.6)
	edge.emission_enabled = true
	edge.emission = Color(0.55, 0.72, 0.88)
	edge.emission_energy_multiplier = 0.9
	box(far_root, Vector3(-6, 9.22, 1.62), Vector3(64, 0.09, 0.09), edge)
	for i in range(-18, 19):  # 桁架斜撑
		var d := box(far_root, Vector3(i * 1.7 - 6, 7.9, 1.55), Vector3(0.16, 1.9, 0.16), steel2)
		d.rotation.z = deg_to_rad(38 if i % 2 == 0 else -38)
	for px in [-26.0, -14.0, -2.0, 10.0, 22.0]:  # 桥墩（缺口正后方留空一跨）
		box(far_root, Vector3(px, 5.4, 0), Vector3(1.5, 10.8, 2.4), darkm)
		box(far_root, Vector3(px, 8.1, 0), Vector3(3.2, 0.7, 3.0), steel)
	# 巨型站体：东侧偏置，拱形屋面（斜面拼）+ 玻璃带，超尺度
	var hall_x := 9.0
	box(far_root, Vector3(hall_x, 11.8, -1.0), Vector3(24, 5.6, 6.5), steel2)
	box(far_root, Vector3(hall_x, 11.4, 2.32), Vector3(23, 2.6, 0.18), glass)
	for i in 12:  # 玻璃带竖框
		box(far_root, Vector3(hall_x - 11 + i * 2.0, 11.4, 2.45), Vector3(0.22, 2.7, 0.12), darkm)
	var roof_l := box(far_root, Vector3(hall_x - 5.6, 15.8, -1.0), Vector3(13.5, 0.45, 7.6), steel)
	roof_l.rotation.z = deg_to_rad(13)
	var roof_r := box(far_root, Vector3(hall_x + 5.6, 15.8, -1.0), Vector3(13.5, 0.45, 7.6), steel)
	roof_r.rotation.z = deg_to_rad(-13)
	box(far_root, Vector3(hall_x, 17.25, -1.0), Vector3(2.2, 0.5, 7.6), darkm)
	for px in [hall_x - 10.0, hall_x + 10.0]:  # 站体巨柱
		box(far_root, Vector3(px, 6.0, 1.2), Vector3(1.9, 12.0, 1.9), darkm)
	# 站名光带（冷白低亮，不抢霓虹）
	var band := mat_color(Color(0.10, 0.14, 0.18), 0.6)
	band.emission_enabled = true
	band.emission = Color(0.62, 0.78, 0.92)
	band.emission_energy_multiplier = 1.25
	box(far_root, Vector3(hall_x, 13.8, 2.42), Vector3(10.5, 0.55, 0.14), band)
	# 列车光带（偶尔缓慢通过，_set_state 驱动）
	far_train = Node3D.new()
	far_root.add_child(far_train)
	var tbody := mat_color(Color(0.22, 0.28, 0.36), 0.5, 0.4)
	box(far_train, Vector3(0, 10.05, 3.15), Vector3(17, 1.7, 1.9), tbody)
	var twin := mat_color(Color(0.14, 0.18, 0.22), 0.4)
	twin.emission_enabled = true
	twin.emission = Color(0.95, 0.82, 0.58)
	twin.emission_energy_multiplier = 1.7
	box(far_train, Vector3(0, 10.35, 4.13), Vector3(16.2, 0.62, 0.08), twin)
	for i in 8:
		box(far_train, Vector3(-7.4 + i * 2.1, 10.05, 4.14), Vector3(0.3, 1.7, 0.06), darkm)
	var head := mat_color(Color(0.2, 0.18, 0.14), 0.4)
	head.emission_enabled = true
	head.emission = Color(1.0, 0.9, 0.7)
	head.emission_energy_multiplier = 2.2
	box(far_train, Vector3(8.55, 9.9, 3.15), Vector3(0.12, 0.5, 1.2), head)

func _building(cx: float, w: float, h: float, facade: String, kind: int,
		ac_specs: Array = [], dress := 0) -> void:
	var zf := -4.6  # 立面平面
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = load_tex(facade + "_alb")
	fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	fm.normal_enabled = true
	fm.normal_texture = load_tex(facade + "_nrm")
	fm.emission_enabled = true
	fm.emission_texture = load_tex(facade + "_emi")
	fm.emission = Color.WHITE
	fm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	fm.emission_energy_multiplier = 0.45
	fm.roughness = 0.82
	facade_mats.append([fm, fposmod(sin(cx * 12.9898) * 43758.5453, 1.0)])
	quad(self, Vector3(cx, h / 2.0, zf), Vector2(w, h), fm)
	var wall := mat_albedo("wall_alb", 0.9)
	wall.uv1_scale = Vector3(3, 3, 3)
	box(self, Vector3(cx, h / 2.0, zf - 2.05), Vector3(w, h, 4.0), wall)
	# 屋檐/女儿墙突出
	box(self, Vector3(cx, h + 0.14, zf + 0.12), Vector3(w + 0.35, 0.28, 0.5),
		mat_color(Color(0.13, 0.13, 0.15), 0.8))
	box(self, Vector3(cx, h * 0.30, zf + 0.10), Vector3(w + 0.2, 0.16, 0.34),
		mat_color(Color(0.15, 0.15, 0.17), 0.8))
	# 空调外机：按住户/阳台/管线定点（全街约原1/3），有的楼无、有的集中侧墙
	var ac_mat := mat_color(Color(0.42, 0.45, 0.48), 0.6, 0.3)
	var fan_mat := mat_color(Color(0.10, 0.11, 0.13), 0.7)
	for spec in ac_specs:  # spec=[dx, y]
		var ax: float = cx + float(spec[0])
		var ay: float = float(spec[1])
		box(self, Vector3(ax, ay, zf + 0.22), Vector3(0.72, 0.55, 0.42), ac_mat)
		cyl(self, Vector3(ax, ay, zf + 0.45), 0.19, 0.05, fan_mat,
			L_WORLD, Vector3(PI / 2, 0, 0))
		cyl(self, Vector3(ax + 0.28, ay - 0.55, zf + 0.14), 0.025, 0.6,
			mat_color(Color(0.5, 0.5, 0.48), 0.6))
	# 立面窗格真实网格(与gen_textures facade cols/rows/贴图高一致),
	# 阳台/铁窗/窗帘/遮雨棚/晒衣全部对齐贴图窗中心, 不再近似5x5错位
	var grid: Array = {"facade_a": [6, 7, 320.0], "facade_b": [5, 6, 288.0],
		"facade_c": [7, 5, 256.0]}[facade]
	var cols: int = int(grid[0])
	var rows: int = int(grid[1])
	var tex_h: float = float(grid[2])
	var cell_h_px := (tex_h - tex_h * 0.22 - 14.0) / rows
	var win_xs: Array = []
	var win_ys: Array = []  # 自下而上
	for c in cols:
		win_xs.append(cx - w / 2 + (c + 0.5) * w / cols)
	for r in rows:
		var v := 14.0 + (rows - 1 - r + 0.5) * cell_h_px
		win_ys.append(h * (1.0 - v / tex_h))
	var win_w := 0.56 * w / cols
	var win_h := 0.60 * h * cell_h_px / tex_h
	_facade_dress(cx, w, h, zf, dress, win_xs, win_ys, win_w, win_h)
	# 竖向管道
	var pipe_mat := mat_color(Color(0.30, 0.32, 0.36), 0.45, 0.55)
	for px in [cx - w / 2 + 0.35, cx + w / 2 - 0.35]:
		cyl(self, Vector3(px, h / 2.0, zf + 0.16), 0.09, h, pipe_mat)
	if kind == 1:
		# 阳台两层（B栋）: 阳台对齐贴图窗列, 板面在窗下沿
		for fy in [win_ys[2] - win_h / 2 - 0.10, win_ys[4] - win_h / 2 - 0.10]:
			for bx in [win_xs[1], win_xs[2], win_xs[3]]:
				box(self, Vector3(bx, fy, zf + 0.55), Vector3(1.9, 0.12, 1.1),
					mat_color(Color(0.20, 0.21, 0.24), 0.8))
				box(self, Vector3(bx, fy + 0.42, zf + 1.06), Vector3(1.9, 0.05, 0.05),
					pipe_mat)
				for rx in range(-4, 5):
					box(self, Vector3(bx + rx * 0.22, fy + 0.22, zf + 1.06),
						Vector3(0.035, 0.42, 0.035), pipe_mat)
	if kind == 2:
		# 屋顶水箱 + 天线（C栋工业）
		cyl(self, Vector3(cx + 2.6, h + 1.0, zf - 1.6), 1.05, 2.0,
			mat_color(Color(0.28, 0.26, 0.24), 0.7, 0.2))
		cyl(self, Vector3(cx - 3.0, h + 1.7, zf - 1.2), 0.035, 3.4, pipe_mat)
		box(self, Vector3(cx - 3.0, h + 3.0, zf - 1.2), Vector3(1.1, 0.04, 0.04), pipe_mat)
		var beacon := mat_color(Color(0.2, 0.02, 0.02), 0.4)
		beacon.emission_enabled = true
		beacon.emission = Color(1, 0.12, 0.1)
		beacon.emission_energy_multiplier = 2.4
		var sph := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.09; sm.height = 0.18; sm.material = beacon
		sph.mesh = sm
		sph.position = Vector3(cx - 3.0, h + 3.45, zf - 1.2)
		add_child(sph)


# 立面差异填充：晒衣架/遮雨棚/铁窗/雨水管/窗帘，各楼组合不同（dress 编号）
func _facade_dress(cx: float, w: float, h: float, zf: float, dress: int,
		win_xs: Array, win_ys: Array, win_w: float, win_h: float) -> void:
	if dress == 0:
		return
	var pipe := mat_color(Color(0.30, 0.32, 0.36), 0.45, 0.55)
	var cloth_cols := [Color(0.55, 0.48, 0.42), Color(0.38, 0.48, 0.58),
		Color(0.62, 0.44, 0.36), Color(0.46, 0.56, 0.44), Color(0.70, 0.66, 0.58)]
	# 窗格位置=贴图真实窗中心(自下而上行序), 尺寸=贴图窗尺寸
	var wx := func(i: int) -> float: return win_xs[clampi(i, 0, win_xs.size() - 1)]
	var wy := func(j: int) -> float: return win_ys[clampi(j, 0, win_ys.size() - 1)]
	if dress in [1, 4, 6]:  # 晒衣架：横杆+垂布
		for spec in [[1, 3], [3, 2]] if dress != 6 else [[2, 3]]:
			var lx: float = wx.call(spec[0])
			var ly: float = wy.call(spec[1]) + win_h / 2 + 0.22
			box(self, Vector3(lx, ly, zf + 0.42), Vector3(1.7, 0.035, 0.035), pipe)
			box(self, Vector3(lx - 0.8, ly - 0.12, zf + 0.22), Vector3(0.035, 0.035, 0.45), pipe)
			box(self, Vector3(lx + 0.8, ly - 0.12, zf + 0.22), Vector3(0.035, 0.035, 0.45), pipe)
			for k in 3:
				var cl := quad(self, Vector3(lx - 0.52 + k * 0.52, ly - 0.42, zf + 0.42),
					Vector2(0.44, 0.78 - k * 0.1),
					mat_color(cloth_cols[(dress + k + spec[0]) % 5], 0.95))
				cl.rotation.z = deg_to_rad(-3 + k * 3)
				laundry_items.append({"node": cl,
					"base_rot": cl.rotation.z, "phase": float(k) * 1.7 + lx})
	if dress in [2, 5, 7]:  # 铁窗：暗窗+竖杆
		for spec in [[0, 2], [4, 3]] if dress != 5 else [[1, 3], [3, 1]]:
			var ix: float = wx.call(spec[0])
			var iy: float = wy.call(spec[1])
			quad(self, Vector3(ix, iy, zf + 0.04), Vector2(win_w, win_h),
				mat_color(Color(0.09, 0.11, 0.15), 0.4, 0.2))
			for k in range(-2, 3):
				box(self, Vector3(ix + k * win_w / 5.0, iy, zf + 0.13), Vector3(0.035, win_h + 0.04, 0.035), pipe)
			box(self, Vector3(ix, iy + win_h / 2 + 0.03, zf + 0.13), Vector3(win_w + 0.1, 0.05, 0.05), pipe)
			box(self, Vector3(ix, iy - win_h / 2 - 0.03, zf + 0.13), Vector3(win_w + 0.1, 0.05, 0.05), pipe)
	if dress in [3, 5, 7]:  # 遮雨棚：斜面棚
		for spec in [[1, 4], [3, 2]] if dress != 3 else [[0, 3], [2, 4], [4, 2]]:
			var ax2: float = wx.call(spec[0])
			var ay2: float = wy.call(spec[1]) + win_h / 2 + 0.18
			var awn := box(self, Vector3(ax2, ay2, zf + 0.38), Vector3(win_w + 0.45, 0.05, 0.85),
				mat_color([Color(0.36, 0.30, 0.26), Color(0.28, 0.36, 0.38),
					Color(0.42, 0.34, 0.24)][(dress + spec[0]) % 3], 0.85))
			awn.rotation.x = deg_to_rad(24)
	if dress in [1, 3, 6]:  # 窗帘：半幅色块各异
		for spec in [[0, 4], [2, 2], [4, 3]]:
			var kx: float = wx.call(spec[0]) + (win_w * 0.24 if spec[1] % 2 == 0 else -win_w * 0.24)
			quad(self, Vector3(kx, wy.call(spec[1]), zf + 0.05), Vector2(0.5, 1.25),
				mat_color(cloth_cols[(dress + spec[0] + spec[1]) % 5].darkened(0.25), 0.95))
	if dress in [2, 4, 7]:  # 雨水管：竖管+弯头+箍
		var px2 := cx + (w / 2 - 1.1 if dress != 4 else -w / 2 + 1.2)
		cyl(self, Vector3(px2, h / 2 + 0.4, zf + 0.20), 0.075, h - 0.6, pipe)
		var elb := cyl(self, Vector3(px2, 0.55, zf + 0.38), 0.075, 0.55, pipe)
		elb.rotation.x = deg_to_rad(55)
		for fy in [2.2, h * 0.55, h - 1.0]:
			cyl(self, Vector3(px2, fy, zf + 0.20), 0.095, 0.09, pipe)

# 低层实体店上盖：杂货两层/洗衣一层，屋顶真实结构
func _low_building(cx: float, w: float, h: float, floors: int, tint: Color) -> void:
	var zf := -4.6
	var wall := _mat_tex("bench_wall", 0.92, 0.0, Vector3(maxf(w / 2.2, 1.0), maxf(h / 2.2, 1.0), 1), tint)
	box(self, Vector3(cx, h / 2.0, zf - 2.0), Vector3(w, h, 4.0), wall)
	quad(self, Vector3(cx, h / 2.0, zf), Vector2(w, h), wall)
	# 女儿墙 + 屋面
	box(self, Vector3(cx, h + 0.22, zf + 0.05), Vector3(w + 0.25, 0.45, 0.35),
		mat_color(Color(0.16, 0.16, 0.18), 0.85))
	box(self, Vector3(cx, h + 0.05, zf - 2.0), Vector3(w, 0.12, 4.0),
		mat_color(Color(0.12, 0.12, 0.14), 0.95))
	if floors >= 2:  # 二层窗（住户）+ 窗帘/铁窗各一
		_window_unit(self, cx - w * 0.24, 4.65, zf + 0.02, 0.95, 1.35,
			Color(1.0, 0.72, 0.42), 0.8, 1)
		_window_unit(self, cx + w * 0.26, 4.65, zf + 0.02, 0.85, 1.25,
			Color(0.62, 0.82, 0.95), 0.35, -1)
		# 屋顶水箱 + 管线 + 晾衣
		cyl(self, Vector3(cx + w * 0.28, h + 0.85, zf - 1.7), 0.62, 1.5,
			mat_color(Color(0.30, 0.28, 0.26), 0.7, 0.2))
		_tube(self, [Vector3(cx - w * 0.4, h + 0.3, zf - 0.6),
			Vector3(cx + w * 0.1, h + 0.55, zf - 1.4),
			Vector3(cx + w * 0.28, h + 0.4, zf - 1.7)], 0.045,
			mat_color(Color(0.32, 0.34, 0.38), 0.5, 0.5))
		box(self, Vector3(cx - w * 0.22, h + 1.05, zf - 1.2), Vector3(1.7, 0.035, 0.035),
			mat_color(Color(0.35, 0.37, 0.4), 0.5, 0.6))
		for k in 3:
			quad(self, Vector3(cx - w * 0.22 - 0.5 + k * 0.5, h + 0.68, zf - 1.2),
				Vector2(0.42, 0.7), mat_color([Color(0.58, 0.5, 0.44),
					Color(0.4, 0.5, 0.6), Color(0.66, 0.6, 0.52)][k], 0.95))
		# 屋顶一台空调（住户）
		box(self, Vector3(cx - w * 0.36, h + 0.42, zf - 2.6), Vector3(0.72, 0.55, 0.42),
			mat_color(Color(0.42, 0.45, 0.48), 0.6, 0.3))
	else:  # 一层洗衣店屋顶：排气管/风机/晾衣架（店面延伸）
		cyl(self, Vector3(cx + w * 0.3, h + 0.75, zf - 1.6), 0.16, 1.4,
			mat_color(Color(0.36, 0.34, 0.32), 0.55, 0.5))
		cyl(self, Vector3(cx + w * 0.3, h + 1.5, zf - 1.6), 0.30, 0.18,
			mat_color(Color(0.24, 0.24, 0.26), 0.6, 0.4), L_WORLD, Vector3.ZERO, 0.16)
		box(self, Vector3(cx - w * 0.18, h + 0.95, zf - 1.1), Vector3(2.2, 0.035, 0.035),
			mat_color(Color(0.35, 0.37, 0.4), 0.5, 0.6))
		for k in 4:
			quad(self, Vector3(cx - w * 0.18 - 0.8 + k * 0.53, h + 0.55, zf - 1.1),
				Vector2(0.44, 0.75), mat_color([Color(0.72, 0.74, 0.76),
					Color(0.5, 0.62, 0.78), Color(0.78, 0.72, 0.66),
					Color(0.56, 0.68, 0.6)][k], 0.95))
		cyl(self, Vector3(cx - w * 0.42, h / 2.0, zf + 0.18), 0.07, h + 0.3,
			mat_color(Color(0.3, 0.32, 0.36), 0.5, 0.5))

func _sign_vertical(x: float, y: float, z: float, tex_name: String,
		size: Vector2, energy := 2.2) -> StandardMaterial3D:
	var m := mat_emissive_tex(tex_name, energy)
	var side := mat_color(Color(0.08, 0.08, 0.10), 0.6, 0.4)
	# 灯箱：正面/背面发光面 + 侧框
	quad(self, Vector3(x, y, z + 0.16), size, m)
	var back := quad(self, Vector3(x, y, z - 0.16), size, m)
	back.rotation.y = PI
	box(self, Vector3(x, y, z), Vector3(size.x + 0.08, size.y + 0.08, 0.30), side)
	# 支架连到墙面
	box(self, Vector3(x, y + size.y * 0.32, z - 0.55), Vector3(0.07, 0.07, 0.85), side)
	box(self, Vector3(x, y - size.y * 0.32, z - 0.55), Vector3(0.07, 0.07, 0.85), side)
	return m

func _build_buildings() -> void:
	# 空调定点：A3(阳台侧)/B0/C4(侧墙集中)/D2/E2/F东3/G0 + 低层屋顶1 + 标杆1
	# =16 台，原 7栋×7+标杆3=52 台，约 31%。dress=立面差异组合编号。
	_building(-28.6, 9.0, 9.4, "facade_b", 1, [[2.6, 5.1], [3.4, 6.9], [-3.2, 7.6]], 1)
	_building(-19.4, 9.2, 8.2, "facade_c", 2, [], 2)
	_building(-9.6, 8.2, 9.8, "facade_a", 0,
		[[3.55, 4.4], [3.55, 5.9], [3.55, 7.4], [3.55, 8.8]], 3)
	_building(-0.6, 9.2, 8.8, "facade_b", 1, [[-2.6, 6.2], [2.9, 7.7]], 4)
	_building(8.3, 8.4, 7.8, "facade_c", 2, [[-3.0, 5.4], [3.3, 6.6]], 5)
	# x=12.5~19 天际缺口：ALIMENTARI 两层 / LAVANDERIA 一层（入口招牌不变）
	_low_building(13.85, 2.7, 6.0, 2, Color(1.12, 1.08, 1.0))
	_low_building(17.1, 3.8, 3.7, 1, Color(0.98, 1.06, 1.14))
	_building(21.0, 4.0, 9.2, "facade_a", 0, [[-1.2, 5.6], [1.1, 7.0], [-1.2, 8.2]], 6)
	_building(27.6, 9.0, 8.6, "facade_b", 1, [], 7)
	# 店面雨棚（斜面真实结构）
	var awn_a := box(self, Vector3(-9.6, 2.75, -3.95), Vector3(7.6, 0.08, 1.5),
		mat_albedo("canopy_food", 0.9))
	awn_a.rotation.x = deg_to_rad(16)
	var awn_b := box(self, Vector3(-0.6, 2.6, -3.95), Vector3(8.6, 0.08, 1.5),
		mat_albedo("canopy_elec", 0.9))
	awn_b.rotation.x = deg_to_rad(16)
	# 卷帘门（V2：原 x=11.8 挡 ALIMENTARI 门面，移至西侧空墙面）
	quad(self, Vector3(-17.2, 1.35, -4.55), Vector2(2.6, 2.7), mat_albedo("shutter", 0.5, 0.5))
	# 招牌 + 对应真实光源
	# V2 去重：夜鶯旅館仅保留 x=-5.35 这一块；原酒馆/重复修理/重复旅馆
	# 竖招牌删除，改由 _build_street_v2 的实体店面招牌承担。
	neon_mat = _sign_vertical(-5.35, 5.6, -3.9, "sign_hotel", Vector2(0.85, 3.6), 2.4)
	neon_light = omni(self, Vector3(-5.35, 5.4, -3.1), Color(1.0, 0.36, 0.62), 2.0, 9.0)
	var clinic := mat_emissive_tex("sign_clinic", 2.2)
	quad(self, Vector3(1.9, 3.6, -4.5), Vector2(0.95, 0.95), clinic)
	omni(self, Vector3(1.9, 3.5, -3.7), Color(0.4, 0.92, 1.0), 1.5, 7.5)
	for ax in [-28.6, -19.4, 27.6]:
		var awn := box(self, Vector3(ax, 2.65, -3.95), Vector3(8.2, 0.08, 1.5),
			mat_albedo("canopy_food" if ax < 0 else "canopy_elec", 0.9))
		awn.rotation.x = deg_to_rad(16)
		omni(self, Vector3(ax, 1.6, -3.4),
			Color(1.0, 0.66, 0.34) if ax < 0 else Color(0.55, 0.85, 0.95), 1.3, 7.0)
	_sign_vertical(-23.8, 5.0, -3.9, "sign_repair", Vector2(0.75, 2.2), 1.9)
	omni(self, Vector3(-23.8, 4.9, -3.2), Color(0.45, 1.0, 0.6), 1.2, 7.0)
	# 店面暖光溢出
	omni(self, Vector3(-9.6, 1.6, -3.4), Color(1.0, 0.66, 0.34), 1.5, 7.0)
	omni(self, Vector3(-0.6, 1.6, -3.4), Color(0.55, 0.85, 0.95), 1.2, 7.0)

func _bulb_string(parent: Node, a: Vector3, b: Vector3, n: int, color: Color) -> void:
	var bm := mat_color(Color(0.1, 0.08, 0.06), 0.5)
	bm.emission_enabled = true
	bm.emission = color
	bm.emission_energy_multiplier = 2.4
	var wire := mat_color(Color(0.05, 0.05, 0.06), 0.7)
	var prev := a
	for i in range(1, n + 1):
		var t := float(i) / float(n)
		var p := a.lerp(b, t)
		p.y -= sin(t * PI) * 0.22
		var seg := cyl(parent, (prev + p) / 2.0, 0.012, prev.distance_to(p), wire)
		seg.look_at_from_position((prev + p) / 2.0, p, Vector3.UP)
		seg.rotate_object_local(Vector3.RIGHT, PI / 2)
		if i < n:
			var sph := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.045; sm.height = 0.09; sm.material = bm
			sph.mesh = sm
			sph.position = p + Vector3(0, -0.07, 0)
			parent.add_child(sph)
		prev = p

func _stall(cx: float, cz: float, canopy_tex: String, sign_tex: String,
		light_color: Color, kind: int, variant := "", sign_w := 1.7) -> void:
	var root := Node3D.new()
	root.position = Vector3(cx, 0.14, cz)
	add_child(root)
	var wood := mat_color(Color(0.30, 0.22, 0.16), 0.85)
	var metal := mat_color(Color(0.32, 0.35, 0.40), 0.45, 0.6)
	# 柜台 + 台面
	box(root, Vector3(0, 0.55, 0.35), Vector3(2.7, 1.1, 0.85), wood)
	box(root, Vector3(0, 1.13, 0.35), Vector3(2.9, 0.07, 1.0),
		mat_color(Color(0.42, 0.34, 0.26), 0.7))
	# 四柱 + 篷布（斜顶）
	for px in [-1.35, 1.35]:
		for pz in [-0.55, 0.85]:
			cyl(root, Vector3(px, 1.35, pz), 0.035, 2.7, metal)
	var canopy_m := mat_albedo(canopy_tex, 0.92)
	canopy_m.albedo_color = Color(0.72, 0.72, 0.75)
	var canopy := box(root, Vector3(0, 2.78, 0.15), Vector3(3.2, 0.07, 2.0), canopy_m)
	canopy.rotation.x = deg_to_rad(10)
	# 招牌板
	var sm := mat_emissive_tex(sign_tex, 1.25)
	box(root, Vector3(0, 2.32, 0.88), Vector3(sign_w + 0.1, 0.68, 0.07),
		mat_color(Color(0.10, 0.09, 0.10), 0.7, 0.3))
	quad(root, Vector3(0, 2.32, 0.93), Vector2(sign_w, 0.58), sm)
	# 灯串 + 真实光源
	_bulb_string(root, Vector3(-1.4, 2.55, 0.95), Vector3(1.4, 2.55, 0.95), 7, light_color)
	omni(root, Vector3(0, 2.0, 0.9), light_color, 2.4, 7.0, kind == 0)
	# 货箱/圆凳
	var crate_m := mat_albedo("crate", 0.9)
	box(root, Vector3(-1.75, 0.32, 0.5), Vector3(0.64, 0.64, 0.64), crate_m)
	box(root, Vector3(-1.7, 0.95, 0.45), Vector3(0.55, 0.55, 0.55), crate_m,
		L_WORLD, Vector3(0, 0.4, 0))
	box(root, Vector3(1.8, 0.32, 0.2), Vector3(0.64, 0.64, 0.64), crate_m)
	for sx in [-0.8, 0.1, 0.95]:
		cyl(root, Vector3(sx, 0.26, 1.25), 0.19, 0.52,
			mat_color(Color(0.55, 0.20, 0.16) if kind == 0 else Color(0.16, 0.32, 0.42), 0.6))
	if variant != "":
		_stall_props_v2(root, variant)
	elif kind == 0:
		# 食摊：蒸锅 + 食材盒 + 蒸汽
		cyl(root, Vector3(-0.75, 1.32, 0.35), 0.34, 0.34,
			mat_color(Color(0.55, 0.58, 0.62), 0.35, 0.8))
		_steam(root, Vector3(-0.75, 1.75, 0.35))
	else:
		for i in 3:
			box(root, Vector3(-0.8 + i * 0.8, 1.45, 0.1), Vector3(0.72, 0.56, 0.5),
				mat_color(Color(0.12, 0.12, 0.14), 0.6))
	# 店员 2D 剪影站柜台后
	var clerk_frames: Array = []
	for i in 8:
		clerk_frames.append("npcv%d-%d" % [2 if kind == 0 else 5, i])
	var clerk := sprite(root, clerk_frames, Vector3(0.55 if kind == 0 else -0.4, 0.98, -0.25),
		0.046, Color(0.88, 0.81, 0.75))
	clerk.texture = load_tex(clerk_frames[1])
	_register_char_lighting(clerk, Color(0.88, 0.81, 0.75), 0.9)  # 店员同主角光影
	stall_clerks.append({"spr": clerk, "stall_x": cx})

func _steam(parent: Node, pos: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.amount = 26
	p.lifetime = 2.4
	p.position = pos
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.15, 1, 0)
	pm.spread = 14.0
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 0.6
	pm.gravity = Vector3(0, 0.25, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.1
	pm.color = Color(0.85, 0.9, 0.95, 0.55)
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.55)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load_tex("puff")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	q.material = m
	p.draw_pass_1 = q
	parent.add_child(p)

func _streetlamp(x: float, z: float) -> void:
	var metal := mat_color(Color(0.16, 0.18, 0.22), 0.5, 0.6)
	cyl(self, Vector3(x, 2.3, z), 0.06, 4.6, metal)
	var arm := cyl(self, Vector3(x, 4.62, z + 0.55), 0.045, 1.2, metal)
	arm.rotation.x = PI / 2
	var head_m := mat_color(Color(0.1, 0.09, 0.08), 0.5)
	head_m.emission_enabled = true
	head_m.emission = Color(1.0, 0.72, 0.4)
	head_m.emission_energy_multiplier = 3.0
	box(self, Vector3(x, 4.58, z + 1.1), Vector3(0.34, 0.12, 0.55), head_m)
	var spot := SpotLight3D.new()
	spot.position = Vector3(x, 4.55, z + 1.1)
	spot.rotation_degrees = Vector3(-78, 0, 0)
	spot.light_color = Color(1.0, 0.70, 0.38)
	spot.light_energy = 4.4
	spot.spot_range = 11.0
	spot.spot_angle = 42.0
	spot.spot_attenuation = 1.1
	spot.shadow_enabled = true
	add_child(spot)
	light_registry.append(spot)

func _build_stalls_and_props() -> void:
	# V2 摊位（禁重复面馆/电子）：位置按施工图，避让店门/后巷小幅平移——
	# 拉麵 -22.5→-21.3（让修理门 -23.8）；煎餅 -4.3→-6.3（让旅馆门廊）；
	# CHIAVI 7.2→8.3（让后巷 6.2）；烤栗子 10.8→11.0；FRUTTA 21.8→20.6（让 TABACCHI 门）。
	_stall(-21.3, -3.2, "canopy_food", "v2_ramen", Color(1.0, 0.68, 0.36), 0, "ramen", 1.5)
	_stall(-6.3, -3.15, "canopy_food", "v2_jianbing", Color(1.0, 0.74, 0.40), 0, "jianbing", 1.5)
	_stall(8.3, -3.3, "canopy_elec", "v2_chiavi", Color(0.55, 0.85, 1.0), 1, "chiavi", 2.2)
	_stall(11.0, -3.15, "canopy_food", "v2_castagne", Color(1.0, 0.62, 0.32), 0, "castagne", 1.8)
	_stall(20.6, -3.3, "canopy_food", "v2_frutta", Color(0.75, 1.0, 0.65), 0, "frutta", 2.6)
	for lx in [-25.5, -15.4, -7.0, 7.0, 16.2, 22.9]:  # 东灯移出SUV车身  # 避开停泊车车身（原-16.8/-7.9/25.0灯杆穿车）
		_streetlamp(lx, -2.1)
	# 散落道具：货箱堆、油桶、垃圾桶、路锥
	var crate_m := mat_albedo("crate", 0.9)
	box(self, Vector3(-15.9, 0.46, -3.3), Vector3(0.9, 0.9, 0.9), crate_m)
	box(self, Vector3(-14.95, 0.46, -3.15), Vector3(0.9, 0.9, 0.9), crate_m,
		L_WORLD, Vector3(0, 0.3, 0))
	box(self, Vector3(-15.45, 1.32, -3.25), Vector3(0.8, 0.8, 0.8), crate_m,
		L_WORLD, Vector3(0, -0.2, 0))
	for bx in [14.6, 15.3]:  # 原-11.3/-10.6油桶与停泊van重叠，移至杂货洗衣之间
		cyl(self, Vector3(bx, 0.48, -3.2), 0.32, 0.95,
			mat_color(Color(0.20, 0.32, 0.42), 0.55, 0.4))
	cyl(self, Vector3(-1.6, 0.42, -2.15), 0.30, 0.84,
		mat_color(Color(0.22, 0.30, 0.26), 0.6, 0.4))
	cyl(self, Vector3(1.7, 0.30, -1.5), 0.20, 0.6,
		mat_color(Color(0.85, 0.38, 0.12), 0.7), L_WORLD, Vector3.ZERO, 0.05)
	cyl(self, Vector3(-6.6, 0.30, -1.3), 0.20, 0.6,
		mat_color(Color(0.85, 0.38, 0.12), 0.7), L_WORLD, Vector3.ZERO, 0.05)

# ---- 前景车：Hao 提供真实 GLB（Kenney Car Kit CC0）替换方块/放样车。
# 尺寸归一：轿车 4.4×1.8×1.45m、面包车 4.8×1.9×2.0m（长/宽/高，非均匀缩放）。
# 低模默认颜色非最终美术：降饱和、提粗糙度减塑料反光、压暗融入夜色。
func _glb_instance(path: String) -> Node3D:
	var ps: PackedScene = load(path)
	return ps.instantiate() as Node3D

func _tune_glb(root: Node, layer: int, desat: float, rough_min: float,
		tint: Color) -> void:
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			mi.layers = layer
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for si in mi.mesh.get_surface_count():
				var m := mi.get_active_material(si)
				if m is StandardMaterial3D:
					var d := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
					var c := d.albedo_color
					var grey := (c.r + c.g + c.b) / 3.0
					d.albedo_color = Color(
						lerpf(c.r, grey, desat) * tint.r,
						lerpf(c.g, grey, desat) * tint.g,
						lerpf(c.b, grey, desat) * tint.b, c.a)
					d.roughness = maxf(d.roughness, rough_min)
					d.metallic = minf(d.metallic, 0.25)
					mi.set_surface_override_material(si, d)

func _car_glb(kind: String, cx: float, cz: float, rot_y: float,
		sink: float, layer := L_FG) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(cx, -sink, cz)
	root.rotation.y = rot_y
	add_child(root)
	var car := _glb_instance("res://assets_p0/vehicles/" + kind + ".glb")
	# GLB 本地：长沿 Z、宽沿 X、高 Y，原点在地面中心附近
	if kind == "sedan":  # 本地 1.5×1.3×2.55 -> 4.4长/1.8宽/1.45高
		car.scale = Vector3(1.20, 1.12, 1.725)
	elif kind == "suv":
		car.scale = Vector3(1.24, 1.30, 1.70)
	elif kind == "delivery":
		car.scale = Vector3(1.27, 1.42, 1.80)
	else:  # van 本地 1.5×1.35×2.75 -> 4.8长/1.9宽/2.0高
		car.scale = Vector3(1.27, 1.48, 1.745)
	car.rotation.y = PI / 2.0  # 车长转到街道 X 向
	root.add_child(car)
	_tune_glb(car, layer, 0.62, 0.50, Color(0.82, 0.86, 0.97))
	_apply_car_paint(car)
	return root

# 车漆/玻璃分材质 shader（静态环境反射，无实时反射相机）
func _apply_car_paint(root: Node) -> void:
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			for si in mi.mesh.get_surface_count():
				var m := mi.get_active_material(si) as StandardMaterial3D
				var sm := ShaderMaterial.new()
				sm.shader = load("res://shaders/car_paint.gdshader")
				if m and m.albedo_texture:
					sm.set_shader_parameter("colormap", m.albedo_texture)
				sm.set_shader_parameter("env_tex", load_tex("car_env"))
				mi.set_surface_override_material(si, sm)


func _build_foreground() -> void:
	# 稀疏布置：全街仅 2 辆，多数机位路面空白可读，偶尔经过画面边缘。
	_car_glb("sedan", -15.5, 11.2, deg_to_rad(-5), 0.58)
	_car_glb("van", 16.5, 11.8, deg_to_rad(6), 0.92)
	# 栏杆收敛为两小段（少而真实），不再横贯全街
	var rail := mat_color(Color(0.30, 0.34, 0.40), 0.5, 0.55)
	for seg in [[-27.0, -21.0], [22.0, 28.0]]:
		var x: float = seg[0]
		while x <= seg[1]:
			box(self, Vector3(x, 0.30, 10.4), Vector3(0.07, 0.85, 0.07), rail, L_FG)
			x += 1.5
		box(self, Vector3((seg[0] + seg[1]) / 2.0, 0.72, 10.4),
			Vector3(seg[1] - seg[0], 0.07, 0.07), rail, L_FG)
	# 一条电缆 + 三盏挂灯（前景上沿，稀疏）
	var wire := mat_color(Color(0.10, 0.10, 0.12), 0.8)
	var prev := Vector3(-34, 6.6, 10.8)
	for i in range(1, 35):
		var x := -34.0 + i * 2.0
		var pt := Vector3(x, 6.6 - sin(float(i) / 34.0 * PI * 4.0) * 0.30, 10.8)
		var seg2 := cyl(self, (prev + pt) / 2.0, 0.02, prev.distance_to(pt), wire, L_FG)
		seg2.look_at_from_position((prev + pt) / 2.0, pt, Vector3.UP)
		seg2.rotate_object_local(Vector3.RIGHT, PI / 2)
		prev = pt
	var lamp_m := mat_color(Color(0.12, 0.08, 0.05), 0.5)
	lamp_m.emission_enabled = true
	lamp_m.emission = Color(1.0, 0.62, 0.30)
	lamp_m.emission_energy_multiplier = 2.4
	for lx in [-18.0, 2.0, 20.0]:
		cyl(self, Vector3(lx, 6.25, 10.8), 0.15, 0.28, lamp_m, L_FG, Vector3.ZERO, 0.07)

func _light_pool(parent: Node, pos: Vector3, size: Vector2, color: Color) -> StandardMaterial3D:
	# 假光池：加色渐变贴片照亮局部路面，零光源成本
	var m := StandardMaterial3D.new()
	m.albedo_texture = load_tex("glowdot")
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	m.no_depth_test = false
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	pm.material = m
	mi.mesh = pm
	mi.position = pos
	mi.layers = L_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return m

func _build_traffic() -> void:
	# 停泊：建筑侧停车带 z=-2.0。V2 避让店门：delivery -27.5→-31.6（让A公寓门）、
	# van 8.3→-9.8（让后巷/CHIAVI）、suv 17.4→26.8（让 LAVANDERIA 门）。
	# 包围盒逐辆核（长×宽）：delivery5.85×1.91 x[-36.7,-30.9]，
	# sedan4.40×1.80 x[-19.9,-15.5]，van4.80×1.91 x[-12.5,-7.7]，
	# suv4.34×1.86 原x26.8东端29.0嵌入廢樓西墙(28.2)挡楼梯口，
	# 移至25.9/z-1.55完整停车位 x[23.7,28.1]，不碰墙/不挡TABACCHI门(23.2)
	parked_cars.append(_car_glb("delivery", -33.8, -1.9, 0.0, 0.0, L_WORLD))
	parked_cars.append(_car_glb("sedan", -17.7, -1.9, 0.0, 0.0, L_WORLD))
	parked_cars.append(_car_glb("van", -10.1, -1.95, 0.0, 0.0, L_WORLD))
	parked_cars.append(_car_glb("suv", 25.9, -1.55, 0.0, 0.0, L_WORLD))
	# 通行：独立车道 z=2.2（向右）/4.2（向左）, 车宽~1.9, 对向不穿模(Hao 2026-12-25)。数量/频率随作息密度:
	# 白天与傍晚夜市时段车多, 夜深稀疏; 雨天开灯减速。状态机推进(非周期公式)
	# [kind, dir, speed, z, 初始x, 初始等待秒]
	var defs := [
		["sedan", 1, 6.0, 2.2, -12.0, 0.0],
		["van", -1, 7.5, 4.2, 10.0, 0.0],
		["suv", 1, 5.2, 2.2, 22.0, 0.0],
		["delivery", -1, 5.6, 4.2, -26.0, 0.0],
		["sedan", -1, 6.8, 4.2, 34.0, 8.0],
		["van", 1, 5.8, 2.2, -38.0, 14.0]]
	for d in defs:
		var root := _car_glb(d[0], 0.0, d[3], 0.0, 0.0, L_WORLD)
		# 车灯假光池 + 尾灯红晕（随车移动；车头朝 +X 本地, 亮度随昼夜/天气）
		var pools := [
			[_light_pool(root, Vector3(3.6, 0.03, 0), Vector2(4.6, 2.4),
				Color(1.0, 0.82, 0.55, 0.34)), 0.34],
			[_light_pool(root, Vector3(-2.9, 0.03, 0), Vector2(1.8, 1.7),
				Color(1.0, 0.16, 0.12, 0.30)), 0.30]]
		var splash: Array = []
		for wx2 in [1.55, -1.55]:
			var spm := StandardMaterial3D.new()
			spm.albedo_texture = load_tex("glowdot")
			spm.albedo_color = Color(0.75, 0.85, 0.95, 0.0)
			spm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			spm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			spm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
			var spmi := MeshInstance3D.new()
			var sppm := PlaneMesh.new()
			sppm.size = Vector2(1.5, 0.85)
			spmi.mesh = sppm
			spmi.material_override = spm
			spmi.position = Vector3(wx2, 0.05, 0.75)
			spmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(spmi)
			splash.append(spmi)
		var wheels: Array = []
		var stack: Array = [root]
		while not stack.is_empty():
			var nd: Node = stack.pop_back()
			for ch in nd.get_children():
				stack.append(ch)
			if String(nd.name).begins_with("wheel") and nd is Node3D:
				wheels.append(nd)
		var car_len: float = {"delivery": 5.85, "van": 4.80, "sedan": 4.40, "suv": 4.34}.get(String(d[0]), 4.6)
		traffic.append({"root": root, "dir": d[1], "speed": d[2], "z": d[3],
			"x": float(d[4]), "wait": float(d[5]), "pools": pools,
			"splash": splash, "prev_x": float(d[4]), "len": car_len,
			"wheels": wheels, "cur_spd": 0.0})

func _update_traffic(t: float, dt: float) -> void:
	var street_vis := hero_level == 0 or hero_level == 1
	var hour := fmod(float(p14_clock), 1440.0) / 60.0
	var dens := _life_density(hour, true)
	var target := int(round(float(traffic.size()) * dens))
	# 车灯: 夜晚全亮, 白天晴近熄, 阴天微亮, 雨天白天也开灯
	var lamp_k := clampf((1.0 - dn_day) + wx_rain_f * 0.95 \
		+ wx_cloud_f * dn_day * 0.45 + dn_warm * 0.55, 0.02, 1.0)
	var active_n := 0
	for a in traffic:
		if float(a["wait"]) <= 0.0:
			active_n += 1
	for i in traffic.size():
		var a: Dictionary = traffic[i]
		var root := a["root"] as Node3D
		for pe in a["pools"]:
			(pe[0] as StandardMaterial3D).albedo_color.a = float(pe[1]) * lamp_k
		# 车辆过积水溅水: 只湿路面, 与湿润度/车速联动, 干路面不溅
		for sp2 in a.get("splash", []):
			var sm3 := (sp2 as MeshInstance3D).material_override as StandardMaterial3D
			var splash_k := clampf((ground_wet - 0.42) / 0.4, 0.0, 1.0) \
				* clampf(float(a["speed"]) / 7.0, 0.4, 1.0)
			sm3.albedo_color.a = 0.34 * splash_k
			var puls := 0.85 + 0.30 * sin(t * 13.0 + float(a["x"]) * 2.1)
			(sp2 as MeshInstance3D).scale = Vector3(puls, 1.0, puls)
		if float(a["wait"]) > 0.0:
			a["wait"] = float(a["wait"]) - dt
			root.visible = false
			if float(a["wait"]) <= 0.0 and i < target:
				var entry_x := -float(a["dir"]) * 46.0
				var blocked_entry := false
				for o in traffic:
					if o != a and float(o["wait"]) <= 0.0 and int(o["dir"]) == int(a["dir"]) \
							and absf(float(o["x"]) - entry_x) < (float(o["len"]) + float(a["len"])) / 2.0 + 2.5:
						blocked_entry = true
				if blocked_entry:
					a["wait"] = 2.0  # 入口有车, 等净空再进场不叠车
				else:
					a["x"] = entry_x
					a["prev_x"] = a["x"]
			elif float(a["wait"]) <= 0.0:
				a["wait"] = 4.0  # 当前时段车已够, 继续等待(夜深稀疏)
			continue
		if i >= target and absf(float(a["x"]) - hero_x) > 17.0:
			a["wait"] = 6.0  # 夜深/低密度: 画外车辆直接退场等待
			root.visible = false
			continue
		# 雨天减速+同车道跟车: 前车慢则减速保持车距, 不穿模不超车
		var spd := float(a["speed"]) * (1.0 - 0.28 * wx_rain_f)
		var dir_i := int(a["dir"])
		for o in traffic:
			if o == a or float(o["wait"]) > 0.0 or int(o["dir"]) != dir_i:
				continue
			var gap := (float(o["x"]) - float(a["x"])) * float(dir_i) \
				- (float(o["len"]) + float(a["len"])) / 2.0
			if gap > -0.5 and gap < 7.0:
				var lead_spd := float(o.get("cur_spd", float(o["speed"])))
				spd = minf(spd, lead_spd + maxf(gap - 1.8, 0.0) * 0.55)
				if gap < 1.8:
					spd = minf(spd, lead_spd)
		spd = maxf(spd, 0.0)
		a["cur_spd"] = spd
		var nx := float(a["x"]) + float(dir_i) * spd * dt
		for o in traffic:  # 硬钳制: 本帧位移不侵入前车包围盒
			if o == a or float(o["wait"]) > 0.0 or int(o["dir"]) != dir_i:
				continue
			var ahead := (float(o["x"]) - nx) * float(dir_i)
			var min_gap := (float(o["len"]) + float(a["len"])) / 2.0 + 1.2
			if ahead > 0.0 and ahead < min_gap:
				nx = float(o["x"]) - float(dir_i) * min_gap
		a["x"] = nx
		for w in a.get("wheels", []):  # 车轮按实际位移转, 不滑行
			(w as Node3D).rotate_object_local(Vector3.BACK, -spd * dt / 0.33)
		var x := float(a["x"])
		root.visible = street_vis
		root.position = Vector3(x, 0.0, a["z"])
		root.rotation.y = 0.0 if int(a["dir"]) > 0 else PI
		if audio_unlocked and hero_level == 0 and not battle_active:  # 战斗期环境音消掉
			var px := float(a["prev_x"])
			if (px - hero_x) * (x - hero_x) < 0.0 and absf(x - hero_x) < 14.0:
				var vp := veh_l2r if int(a["dir"]) > 0 else veh_r2l
				if vp and not vp.playing:
					vp.volume_db = -13.0 - absf(float(a["z"])) * 1.2
					vp.play()
		a["prev_x"] = x
		if absf(x) > 47.0:
			# 出街后等待再进场: 等待时长反比于作息密度
			a["wait"] = rng.randf_range(6.0, 20.0) / maxf(dens, 0.15)
			root.visible = false

func _frames(prefix: String) -> Array:  # 8帧为主，坐姿/待机4帧自动兼容
	var a: Array = []
	for i in 8:
		a.append("%s-%d" % [prefix, i])
	return a

func _build_fg_fill() -> void:
	for fx in [-16.0, 0.0, 17.0]:
		var l := omni(self, Vector3(fx, 4.2, 14.5), Color(1.0, 0.76, 0.52), 2.4, 13.0, false, false)
		l.light_cull_mask = L_FG

func _ghost_of(spr: Sprite3D) -> Sprite3D:
	# 下一帧交叉淡化层：帧切换平滑过渡，消除一卡一卡
	var g := Sprite3D.new()
	g.texture = spr.texture
	g.pixel_size = spr.pixel_size
	g.offset = spr.offset
	g.position = spr.position
	g.shaded = spr.shaded
	g.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.layers = spr.layers
	g.modulate = Color(spr.modulate.r, spr.modulate.g, spr.modulate.b, 0.0)
	g.set_meta("frames", spr.get_meta("frames"))
	add_child(g)
	spr.set_meta("ghost", g)
	return g

func _anim_smooth(spr: Sprite3D, phase: float) -> void:
	# v7: 去交叉淡化。ghost 把下一帧叠在当前帧上（alpha 至 0.55），
	# 边缘双影是"人物周边瑕疵/贴图感"主因；8 帧步态相位分明后
	# 直接切帧，帧频由行走距离驱动，不卡不重影。
	var fr: Array = spr.get_meta("frames")
	var idx := int(floor(phase)) % 8
	spr.texture = load_tex(fr[idx])
	if spr.has_meta("ghost"):
		(spr.get_meta("ghost") as Sprite3D).visible = false

func _build_characters() -> void:
	hero = sprite(self, _frames("hero2"), Vector3(hero_x, 1.00, 0.0), 0.024, Color(1.02, 0.99, 0.96))
	hero.render_priority = 2
	hero.offset = Vector2(-2, 0)  # 46px 画布剪影中心对齐
	_ghost_of(hero)
	# 眼睛霓虹绿微光层（不打光，克制小点）
	hero_eye_spr = Sprite3D.new()
	# 眼罩层已停用(老资产冻结), 脸由新帧主图表现
	hero_eye_spr.pixel_size = 0.024
	hero_eye_spr.offset = Vector2(-2, 0)
	hero_eye_spr.position = hero.position + Vector3(0, 0, 0.03)
	hero_eye_spr.shaded = false  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	hero_eye_spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	hero_eye_spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	hero_eye_spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero_eye_spr.layers = L_WORLD
	add_child(hero_eye_spr)
	hero_blob = blob(self, Vector3(hero_x, 0.02, 0.05), 0.95)
	# 主角光影基准：单边轮廓光+环境调制+接触阴影，全角色统一走此注册表；
	# capture_base: 基础调制由 _set_state 按姿势/室内暖压每帧给出，再叠环境光
	_register_char_lighting(hero, Color(1.02, 0.99, 0.96), 1.0, hero_blob, true)
	# 常驻路人：男女老少剪影变体（gen_ambient.py 程序生成，暗色+轮廓光）
	# [帧前缀, z车道, 速度, 方向, pixel_size, 帧步长m]
	var defs := [
		["amb_woman", -0.75, 0.72, -1, 0.046, 0.144],
		["amb_man", 0.95, 0.85, 1, 0.047, 0.147],
		["amb_old", -0.35, 0.42, -1, 0.046, 0.105],
		["amb_teen", 0.55, 1.05, 1, 0.044, 0.138],
		["amb_man", -1.0, 0.78, 1, 0.046, 0.144],
		["amb_woman", 1.25, 0.66, -1, 0.045, 0.141],
		["amb_teen", -0.95, 0.95, -1, 0.043, 0.135]]
	for i in defs.size():
		var d: Array = defs[i]
		var half_h := 44.0 * float(d[4]) / 2.0
		var spr := sprite(self, _frames(d[0]), Vector3(0, half_h, d[1]), d[4],
			Color(0.96, 0.97, 1.0))  # 路人弱于主角
		_ghost_of(spr)
		var b := blob(self, Vector3(0, 0.02, d[1] + 0.05), 0.8)
		_register_char_lighting(spr, Color(0.96, 0.97, 1.0), 0.85, b)  # 路人同主角光影
		npcs.append({"spr": spr, "blob": b, "z": d[1], "speed": d[2],
			"kind": String(d[0]).trim_prefix("amb_"),
			"dir": d[3], "off": i * 9.3, "half_h": half_h, "stride": d[5]})
	# 前景失焦行人剪影（独立实体，自己走）
	fg_walker = sprite(self, _frames("amb_man"), Vector3(6, 0.45, 10.6), 0.05,
		Color(0.34, 0.36, 0.42), L_FG)
	fg_walker.shaded = true  # 常驻规矩: 模型必须经场景光照渲染
	_ghost_of(fg_walker)
	_register_char_lighting(fg_walker, Color(0.34, 0.36, 0.42), 0.3)  # 前景剪影弱轮廓
	# 映月（开场）：独立帧，默认坐沙发
	woman = sprite(self, _frames("woman-sitface"), Vector3(woman_x, 1.00, woman_z),
		0.012, Color(0.80, 0.68, 0.60))  # 室内暖压收高光(Hao 2026-12-24), 肤色层次靠帧内三阶
	woman.offset = Vector2(0, 0)  # 人物帧大包: 锚点已居中, 旧-4补偿取消
	woman.shaded = true  # 常驻规矩: shaded+环境光, 暖压调制+单边轮廓
	woman_blob = blob(self, Vector3(woman_x, 0.02, woman_z + 0.06), 0.85)
	_register_char_lighting(woman, Color(0.80, 0.68, 0.60), 1.0, woman_blob)  # 映月同主角光影(室内暖压基底)
	woman_outlines = _sprite_outlines(Color(1, 1, 1))  # v25 白涟漪点代白点
	# v25 尸体黄感叹号副本（遗体未处理时描映月轮廓）
	for pd in p13_dots:
		if String(pd["id"]) == "corpse":
			var copies := _sprite_outlines(Color(1.0, 0.62, 0.16))
			for cp in copies:
				(cp as Sprite3D).set_meta("kind", "woman")
				pd["outlines"].append(cp)
				pd["sprite_outlines"].append(cp)
	# P1-4 阿May（BAR老板娘，电话约定后在BAR门口等）
	may_spr = sprite(self, _frames("may-idle"), Vector3(-12.15, 1.00, -2.55),
		0.012, Color(0.92, 0.88, 0.84))
	may_spr.offset = Vector2(-4, 0)
	may_spr.shaded = true
	may_spr.flip_h = true
	may_spr.visible = false
	may_blob = blob(self, Vector3(-12.15, 0.02, -2.49), 0.85)
	may_blob.visible = false
	_register_char_lighting(may_spr, Color(0.92, 0.88, 0.84), 1.0, may_blob)  # 阿May同主角光影
	_build_shower_fx()
	_build_ambient()
	_build_life_agents()
	# 室内柔和顺暖光(Hao 2026-12-24 19:58): 暖色点光罩上半身/脸部高度,
	# 近距离强衰减使下半身自然沉回环境; 场景光源实现, 非unshaded/非整人提亮。
	# 安全屋主角/映月、BAR阿May同口径, 后续店铺NPC照此注册。
	_add_indoor_face_light(hero, 0.62)
	_add_indoor_face_light(woman, 0.45)
	_add_indoor_face_light(may_spr, 0.55)

func _add_indoor_face_light(spr: Sprite3D, y_off: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.80, 0.60)  # 柔和顺暖光
	l.light_energy = 0.0  # _apply_all_char_lighting 按 indoor_factor 驱动
	l.omni_range = 2.4
	l.omni_attenuation = 1.9  # 脸近光抬、下半身远光沉
	l.shadow_enabled = false
	add_child(l)
	indoor_face_lights.append({"spr": spr, "light": l, "y_off": y_off})

# 环境路人：偶发经过的独立实体，密度克制。周期含长等待（低概率），
# 在摊位/巷口驻足，儿童跟随母亲、推车人带货车、猫贴墙、狗独行小跑。
# 字段：kind/dir/speed/z/feet/pixel/stride/cycle/off/pause_at(行进距离)/pause_dur
func _ambient_agent(kind: String, dir: int, speed: float, z: float,
		feet: float, pixel: float, frame_h: float, stride: float,
		cycle: float, off: float, pause_at: float, pause_dur: float,
		blob_sx: float) -> Dictionary:
	var half_h := frame_h * pixel / 2.0
	var spr := sprite(self, _frames(kind), Vector3(0, feet + half_h, z), pixel,
		Color(0.96, 0.97, 1.0))
	_ghost_of(spr)
	var b := blob(self, Vector3(0, feet + 0.02, z + 0.05), blob_sx)
	_register_char_lighting(spr, Color(0.96, 0.97, 1.0), 0.8, b)  # 环境路人同主角光影
	var a := {"kind": kind, "spr": spr, "blob": b, "dir": dir, "speed": speed,
		"z": z, "feet": feet, "half_h": half_h, "stride": stride,
		"cycle": cycle, "off": off, "pause_at": pause_at,
		"pause_dur": pause_dur, "span": 72.0, "x": 0.0, "dist": 0.0,
		"active": false, "leader": -1, "follow_dx": 0.0}
	ambient.append(a)
	return a

func _build_ambient() -> void:
	# 母亲牵儿童（驻足麵館摊前）+ 儿童跟随
	_ambient_agent("amb_woman", -1, 0.78, 0.55, 0.0, 0.046, 44, 0.144,
		153.0, 96.6, 40.3, 6.0, 0.8)
	var child := _ambient_agent("amb_child", -1, 0.78, 0.72, 0.0, 0.042, 32,
		0.100, 153.0, 96.6, 40.3, 6.0, 0.5)
	child["leader"] = 0
	child["follow_dx"] = 0.85  # 在母亲身后（dir=-1 时 x 更大一侧）
	# 推手推车的人（驻足手機維修摊前），货车为真实 3D
	_ambient_agent("amb_pusher", 1, 0.62, -0.35, 0.0, 0.046, 44, 0.144,
		161.0, 94.9, 39.7, 5.0, 0.8)
	cart_root = Node3D.new()
	add_child(cart_root)
	var wood := mat_color(Color(0.26, 0.20, 0.15), 0.85)
	var metal := mat_color(Color(0.30, 0.33, 0.38), 0.45, 0.6)
	box(cart_root, Vector3(0, 0.62, 0), Vector3(1.5, 0.08, 0.92), wood)
	for sz in [-0.44, 0.44]:
		box(cart_root, Vector3(0, 0.82, sz), Vector3(1.5, 0.34, 0.05), wood)
		var wheel := cyl(cart_root, Vector3(0.1, 0.34, sz * 1.12), 0.34, 0.07,
			mat_color(Color(0.10, 0.10, 0.12), 0.7))
		wheel.rotation.x = PI / 2
		var hub := cyl(cart_root, Vector3(0.1, 0.34, sz * 1.16), 0.09, 0.05, metal)
		hub.rotation.x = PI / 2
		# 把手：车床后缘斜向推车人手高
		var handle := cyl(cart_root, Vector3(-0.95, 0.78, sz * 0.8), 0.028, 0.75, metal)
		handle.rotation.z = deg_to_rad(72)
	box(cart_root, Vector3(0.75, 0.45, 0), Vector3(0.06, 0.5, 0.8), metal)  # 前撑脚
	var crate_m := mat_albedo("crate", 0.9)
	box(cart_root, Vector3(0.32, 0.98, 0), Vector3(0.72, 0.64, 0.72), crate_m)
	box(cart_root, Vector3(-0.42, 0.92, 0.08), Vector3(0.58, 0.52, 0.58), crate_m,
		L_WORLD, Vector3(0, 0.25, 0))
	var sack := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.34; sm.height = 0.68
	sm.material = mat_color(Color(0.36, 0.33, 0.27), 0.95)
	sack.mesh = sm
	sack.scale = Vector3(1.0, 0.72, 0.9)
	sack.position = Vector3(0.3, 1.48, -0.05)
	cart_root.add_child(sack)
	var tarp := cyl(cart_root, Vector3(-0.45, 1.32, -0.1), 0.16, 0.85,
		mat_color(Color(0.16, 0.30, 0.34), 0.8))
	tarp.rotation.x = PI / 2
	# 狗独行小跑（低概率：长等待）
	_ambient_agent("amb_dog", 1, 1.45, 1.35, 0.0, 0.045, 16, 0.200,
		145.0, 60.2, -1.0, 0.0, 0.7)
	# 猫贴墙窜过（人行道上，巷口驻足）
	_ambient_agent("amb_cat", -1, 2.1, -1.95, 0.14, 0.040, 13, 0.150,
		123.0, 44.1, 29.8, 4.0, 0.45)

func _ambient_progress(a: Dictionary, t: float) -> void:
	# 返回经由 a["x"]/a["dist"]/a["active"]；含驻足与长等待（不活跃=未出现）
	var local := fmod(t + float(a["off"]), float(a["cycle"]))
	if local < 0.0:
		local += float(a["cycle"])
	var travel := float(a["span"]) / float(a["speed"]) + float(a["pause_dur"])
	a["active"] = local <= travel
	var dist := local * float(a["speed"])
	if float(a["pause_at"]) > 0.0:
		var t_pause := float(a["pause_at"]) / float(a["speed"])
		if local > t_pause + float(a["pause_dur"]):
			dist = float(a["pause_at"]) + (local - t_pause - float(a["pause_dur"])) * float(a["speed"])
		elif local > t_pause:
			dist = float(a["pause_at"])
	a["paused"] = float(a["pause_at"]) > 0.0 and local > float(a["pause_at"]) / float(a["speed"]) and local <= float(a["pause_at"]) / float(a["speed"]) + float(a["pause_dur"])
	a["dist"] = clampf(dist, 0.0, float(a["span"]))
	a["x"] = -float(a["dir"]) * 36.0 + float(a["dir"]) * float(a["dist"])

func _update_ambient(t: float) -> void:
	var street_vis := hero_level == 0 or hero_level == 1
	var dens := _life_density(fmod(float(p14_clock), 1440.0) / 60.0, false)
	for ai in ambient.size():
		var a: Dictionary = ambient[ai]
		if int(a["leader"]) >= 0:
			var lead: Dictionary = ambient[int(a["leader"])]
			a["active"] = lead["active"]
			a["dist"] = lead["dist"]
			a["x"] = float(lead["x"]) - float(a["dir"]) * float(a["follow_dx"])
			a["paused"] = lead.get("paused", false)
		else:
			_ambient_progress(a, t)
		var spr := a["spr"] as Sprite3D
		# 作息密度门控: 只在街端切换显隐, 不在画面中间凭空出现/消失
		if absf(float(a["x"])) > 30.0:
			a["life_on"] = ai < int(round(float(ambient.size()) * dens))
		var vis: bool = bool(a["active"]) and street_vis and bool(a.get("life_on", true))
		spr.visible = vis
		(a["blob"] as MeshInstance3D).visible = vis
		var aphase: float = float(a["dist"]) / float(a["stride"])
		spr.position = Vector3(a["x"], float(a["feet"]) + float(a["half_h"]) - 0.05
			, a["z"])
		spr.flip_h = int(a["dir"]) < 0
		_anim_smooth(spr, aphase)  # 驻足 dist 不增=帧冻结不跳帧
		(a["blob"] as MeshInstance3D).position = Vector3(a["x"],
			float(a["feet"]) + 0.02, float(a["z"]) + 0.05)
	# 货车跟随推车人（index 2），轻微颠簸
	var pusher: Dictionary = ambient[2]
	cart_root.visible = bool(pusher["active"]) and street_vis and bool(pusher.get("life_on", true))
	cart_root.position = Vector3(float(pusher["x"]) + 1.28,
		abs(sin(float(pusher["dist"]) * 6.0)) * 0.012, float(pusher["z"]))
	cart_root.rotation.z = sin(float(pusher["dist"]) * 6.0) * 0.008

# 白天城市生活: 目的性行人(从街端/店门出发 -> 摊位/店门驻足 -> 离开),
# 活跃数量随作息密度(白天/傍晚多, 夜深少, 雨天少而快步), 上限克制
const LIFE_TARGETS := [-21.3, -13.6, -6.3, 1.9, 4.35, 8.3, 11.0, 12.9, 16.3, 20.6, 23.2]
func _build_life_agents() -> void:
	var kinds := ["amb_woman", "amb_man", "amb_teen", "amb_old",
		"amb_man", "amb_woman", "amb_teen", "amb_man",
		"amb_woman", "amb_teen", "amb_man", "amb_old"]
	for i in kinds.size():
		var z := -0.85 + float(i % 4) * 0.55
		var spr := sprite(self, _frames(kinds[i]), Vector3(0, 1.0, z), 0.045,
			Color(0.96, 0.97, 1.0))
		_ghost_of(spr)
		var b := blob(self, Vector3(0, 0.02, z + 0.05), 0.8)
		_register_char_lighting(spr, Color(0.96, 0.97, 1.0), 0.85, b)
		life_agents.append({"spr": spr, "blob": b, "z": z,
			"kind": kinds[i].trim_prefix("amb_"),
			"x": -30.0 + float(i) * 5.5, "tx": LIFE_TARGETS[i % LIFE_TARGETS.size()],
			"state": "walk", "pause_t": 0.0, "wait": 0.0,
			"speed": 0.72 + float(i % 3) * 0.14, "dist": float(i) * 3.1,
			"half_h": 44.0 * 0.045 / 2.0, "stride": 0.105 if kinds[i] == "amb_old" else 0.141, "dir": 1})

func _update_life_agents(dt: float) -> void:
	var street_vis := hero_level == 0 or hero_level == 1
	var hour := fmod(float(p14_clock), 1440.0) / 60.0
	var dens := _life_density(hour, false)
	var target := int(round(float(life_agents.size()) * dens))
	for i in life_agents.size():
		var a: Dictionary = life_agents[i]
		var spr := a["spr"] as Sprite3D
		var blob_mi := a["blob"] as MeshInstance3D
		if float(a["wait"]) > 0.0:
			a["wait"] = float(a["wait"]) - dt
			spr.visible = false
			blob_mi.visible = false
			if float(a["wait"]) <= 0.0:
				if i < target:
					# 从街端或店门进场, 目标摊位/店门(目的性, 非无目的徘徊)
					a["x"] = -35.0 if i % 2 == 0 else 35.0
					a["tx"] = LIFE_TARGETS[rng.randi() % LIFE_TARGETS.size()]
					a["state"] = "walk"
				else:
					a["wait"] = 5.0
			continue
		var x := float(a["x"])
		if i >= target and absf(x - hero_x) > 14.0:
			a["wait"] = 5.0  # 低密度时段画外行人退场, 不在画面内凭空消失
			spr.visible = false
			blob_mi.visible = false
			continue
		var tx := float(a["tx"])
		var paused := false
		if String(a["state"]) == "pause":
			paused = true
			a["pause_t"] = float(a["pause_t"]) - dt
			if float(a["pause_t"]) <= 0.0:
				a["state"] = "leave"
				a["tx"] = -36.0 if x < 0.0 else 36.0
		else:
			var dir := 1 if tx > x else -1
			a["dir"] = dir
			# 雨天快步(无伞资产, 不做低质替代, 缺口见回报)
			var spd := float(a["speed"]) * (1.0 + 0.35 * wx_rain_f)
			var step := minf(spd * dt, absf(tx - x))
			x += float(dir) * step
			a["dist"] = float(a["dist"]) + step
			a["x"] = x
			if absf(tx - x) < 0.05:
				if String(a["state"]) == "walk":
					a["state"] = "pause"
					a["pause_t"] = rng.randf_range(3.5, 8.0)
				else:
					a["wait"] = rng.randf_range(4.0, 14.0) / maxf(dens, 0.15)
					spr.visible = false
					blob_mi.visible = false
					continue
		var vis: bool = street_vis and not (battle_active and absf(x - BT_ARENA_X) < 9.5)
		spr.visible = vis
		blob_mi.visible = vis
		spr.position = Vector3(x, float(a["half_h"]) - 0.06, a["z"])
		spr.flip_h = int(a["dir"]) < 0
		_anim_smooth(spr, float(a["dist"]) / float(a["stride"]))
		blob_mi.position = Vector3(x, 0.02, float(a["z"]) + 0.06)

func _build_citylife() -> void:
	# 雨天行人不再打伞(Hao 2026-12-24 定): 程序像素伞层已删除, 保留人少快步/滴水/溅水
	# 雨棚滴水点: 店面雨棚/摊位篷边缘
	for dx in [-24.0, -18.0, -12.0, -6.3, -1.0, 4.0, 8.3, 11.0, 16.0, 20.6, 26.0]:
		awning_drips.append({"pos": Vector3(dx, 2.42, -3.05),
			"phase": fposmod(dx * 0.37, 1.0)})
	for i in 22:
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(0.72, 0.82, 0.92, 0.75)
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
		var dmi := MeshInstance3D.new()
		var dbm := BoxMesh.new()
		dbm.size = Vector3(0.018, 0.16, 0.018)
		dbm.material = dm
		dmi.mesh = dbm
		dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dmi.visible = false
		add_child(dmi)
		drip_nodes.append(dmi)

func _update_citylife(t: float, dt: float) -> void:
	citylife_t += dt
	# 雨棚滴水: 下雨时滴落+地面小溅(拉长落下), 雨停后短暂残滴
	var drip_k := clampf(wx_rain_f + clampf((ground_wet - 0.75) * 1.2, 0.0, 0.35), 0.0, 1.0)
	for i in drip_nodes.size():
		var dmi := drip_nodes[i] as MeshInstance3D
		var src: Dictionary = awning_drips[i % awning_drips.size()]
		var cyc := fposmod(citylife_t * (0.55 + float(src["phase"]) * 0.5)
			+ float(src["phase"]) * 3.1 + float(i) * 0.618, 1.0)
		var on := drip_k > 0.18 and hero_level in [0, 1] \
			and float(src["phase"]) < drip_k
		dmi.visible = on
		if on:
			var sp: Vector3 = src["pos"]
			var fall := cyc * cyc
			dmi.position = Vector3(sp.x + sin(float(i) * 7.3) * 0.7,
				lerpf(sp.y, 0.06, fall), sp.z)
			dmi.scale = Vector3(1.0, 0.6 + fall * 1.6, 1.0)
	# 晴天晾衣随风轻摆, 雨天收起不出现
	var laundry_on := wx_rain_f < 0.35
	var wind := 0.5 + 0.5 * sin(t * 0.23) * sin(t * 0.071 + 1.3)
	for li in laundry_items:
		var node := li["node"] as Node3D
		node.visible = laundry_on
		if laundry_on:
			node.rotation.z = float(li["base_rot"]) \
				+ sin(t * 1.25 + float(li["phase"])) * 0.045 * (0.4 + wind)
	# 窗户活动: 窗帘低频偶尔移位, 不抢戏
	for wa in window_activity:
		var node2 := wa["node"] as Node3D
		var act := fposmod(t / 53.0 + float(wa["phase"]), 1.0)
		var off := sin(clampf(act / 0.18, 0.0, 1.0) * PI) * 0.07 if act < 0.18 else 0.0
		node2.position.x = float(wa["base_x"]) + off

func _build_particles() -> void:
	# 雨
	var rain := GPUParticles3D.new()
	rain.amount = 420
	rain.lifetime = 1.1
	rain.position = Vector3(0, 7.5, 0)
	var rpm := ParticleProcessMaterial.new()
	rpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rpm.emission_box_extents = Vector3(17, 0.2, 7)
	rpm.direction = Vector3(0.12, -1, 0)
	rpm.spread = 3.0
	rpm.initial_velocity_min = 8.5
	rpm.initial_velocity_max = 10.5
	rpm.gravity = Vector3.ZERO
	rpm.scale_min = 0.8
	rpm.scale_max = 1.3
	rpm.color = Color(0.72, 0.82, 1.0, 0.30)  # 雨丝压暗, 不抢画面闪烁
	rain.process_material = rpm
	var rq := QuadMesh.new()
	rq.size = Vector2(0.035, 0.42)
	var rm := StandardMaterial3D.new()
	rm.albedo_texture = load_tex("rain")
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	rm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	rm.vertex_color_use_as_albedo = true
	rq.material = rm
	rain.draw_pass_1 = rq
	rain_ref = rain
	add_child(rain)
	# 光中尘埃
	var dust := GPUParticles3D.new()
	dust.amount = 130
	dust.lifetime = 5.0
	dust.position = Vector3(0, 2.2, -1.5)
	var dpm := ParticleProcessMaterial.new()
	dpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	dpm.emission_box_extents = Vector3(14, 2.2, 3.5)
	dpm.direction = Vector3(1, 0.15, 0)
	dpm.spread = 40.0
	dpm.initial_velocity_min = 0.08
	dpm.initial_velocity_max = 0.25
	dpm.gravity = Vector3.ZERO
	dpm.scale_min = 0.4
	dpm.scale_max = 1.0
	dpm.color = Color(1.0, 0.85, 0.6, 0.35)
	dust.process_material = dpm
	var dq := QuadMesh.new()
	dq.size = Vector2(0.05, 0.05)
	var dm := StandardMaterial3D.new()
	dm.albedo_texture = load_tex("glowdot")
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dm.vertex_color_use_as_albedo = true
	dq.material = dm
	dust.draw_pass_1 = dq
	dust_ref = dust
	add_child(dust)

func _build_cameras_and_viewports() -> void:
	cam = Camera3D.new()
	cam.fov = 30.0  # 长焦压缩透视
	cam.near = 0.1
	cam.far = 90.0
	cam.cull_mask = 0xFFFFF ^ L_FG  # 主画面不画前景层（单独模糊合成）
	cam.current = true
	add_child(cam)
	# 前景失焦层
	var fg_vp := SubViewport.new()
	fg_vp.size = VIEW
	fg_vp.transparent_bg = true
	fg_vp.own_world_3d = false
	fg_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	fg_vp_ref = fg_vp
	add_child(fg_vp)
	fg_cam = Camera3D.new()
	fg_cam.fov = 30.0
	fg_cam.near = 0.1
	fg_cam.far = 90.0
	fg_cam.cull_mask = L_FG
	fg_cam.current = true
	fg_vp.add_child(fg_cam)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var rect := TextureRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.texture = fg_vp.get_texture()
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var blur := ShaderMaterial.new()
	blur.shader = load("res://shaders/fg_blur.gdshader")
	blur.set_shader_parameter("radius", 4.2)  # 轻微失焦，轮廓可辨认
	rect.material = blur
	rect.visible = not pano
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	fg_rect_ref = rect
	# 战斗暗角：只压画面边缘，把视线收回参战者（非全屏滤镜，人物不受影响）
	battle_vignette = ColorRect.new()
	battle_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	battle_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vsh := Shader.new()
	vsh.code = "shader_type canvas_item; uniform float strength : hint_range(0.0, 1.0) = 0.0; void fragment() { vec2 d = UV - vec2(0.5, 0.46); d.x *= 1.55; float v = smoothstep(0.42, 0.95, length(d)); COLOR = vec4(0.0, 0.0, 0.0, v * strength); }"
	var vmat := ShaderMaterial.new()
	vmat.shader = vsh
	battle_vignette.material = vmat
	battle_vignette.visible = false
	layer.add_child(battle_vignette)
	zone_label = Label.new()
	zone_label.position = Vector2(12, 10)
	zone_label.z_index = 100
	zone_label.add_theme_font_size_override("font_size", 14)
	zone_label.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0, 0.96))
	zone_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	zone_label.add_theme_constant_override("outline_size", 6)
	zone_label.visible = not pano
	layer.add_child(zone_label)
	var caption := Label.new()
	caption.text = "NIGHTINGALE · 点击移动 · 靠近物件标记才显，点物件互动 · 双指放大"
	caption.position = Vector2(12, VIEW.y - 24)
	caption.z_index = 100
	caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	caption.add_theme_constant_override("outline_size", 5)
	caption.add_theme_font_size_override("font_size", 11)
	caption.add_theme_color_override("font_color", Color(0.75, 0.82, 0.92, 0.75))
	caption.visible = not pano
	if pano:
		hero.visible = false
		hero_blob.visible = false
	layer.add_child(caption)
	caption_label = caption
	clue_hint_label = Label.new()
	clue_hint_label.position = Vector2(VIEW.x / 2.0 - 150.0, 34)
	clue_hint_label.size = Vector2(300, 20)
	clue_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clue_hint_label.z_index = 105
	clue_hint_label.add_theme_font_size_override("font_size", 12)
	clue_hint_label.add_theme_color_override("font_color",
		Color(1.0, 0.72, 0.28, 0.92))
	clue_hint_label.add_theme_color_override("font_outline_color",
		Color(0, 0, 0, 0.92))
	clue_hint_label.add_theme_constant_override("outline_size", 5)
	clue_hint_label.visible = false
	layer.add_child(clue_hint_label)
	# 底部对话（开场/与她交流）
	dlg_panel = PanelContainer.new()
	# 底部黑框条：半透明黑底全宽，不遮主画面人物动作
	dlg_panel.position = Vector2(0, VIEW.y - 54)
	dlg_panel.size = Vector2(VIEW.x, 54)
	dlg_panel.z_index = 110
	var dlg_style := StyleBoxFlat.new()
	dlg_style.bg_color = Color(0.0, 0.0, 0.0, 0.72)
	dlg_style.corner_radius_top_left = 0
	dlg_style.corner_radius_top_right = 0
	dlg_style.corner_radius_bottom_left = 0
	dlg_style.corner_radius_bottom_right = 0
	dlg_style.border_color = Color(0.45, 0.55, 0.72, 0.35)
	dlg_style.border_width_top = 1
	dlg_style.content_margin_left = 18
	dlg_style.content_margin_right = 110
	dlg_style.content_margin_top = 7
	dlg_style.content_margin_bottom = 7
	dlg_panel.add_theme_stylebox_override("panel", dlg_style)
	dlg_label = RichTextLabel.new()
	dlg_label.bbcode_enabled = true
	dlg_label.fit_content = true
	dlg_label.scroll_active = false
	dlg_label.add_theme_font_size_override("normal_font_size", 15)
	dlg_label.add_theme_font_size_override("bold_font_size", 15)
	dlg_label.add_theme_color_override("default_color",
		Color(0.95, 0.96, 0.99))
	dlg_label.add_theme_constant_override("line_separation", 3)
	dlg_panel.add_child(dlg_label)
	dlg_panel.visible = false
	layer.add_child(dlg_panel)
	dlg_hint = Label.new()
	dlg_hint.text = "点击继续 >"
	dlg_hint.position = Vector2(VIEW.x - 96, VIEW.y - 24)
	dlg_hint.size = Vector2(84, 18)
	dlg_hint.z_index = 111
	dlg_hint.add_theme_font_size_override("font_size", 11)
	dlg_hint.add_theme_color_override("font_color",
		Color(0.80, 0.86, 0.96, 0.85))
	dlg_hint.visible = false
	layer.add_child(dlg_hint)
	_build_dlg_bubble(layer)
	# AUTO按钮已删(Hao 2026-12-24): 对话只点击推进, 画面更简单
	var ab_style := StyleBoxFlat.new()
	ab_style.bg_color = Color(0.03, 0.04, 0.07, 0.62)
	ab_style.set_corner_radius_all(5)
	ab_style.border_color = Color(0.45, 0.55, 0.72, 0.55)
	ab_style.set_border_width_all(1)
	skip_btn = Button.new()
	skip_btn.text = "跳过 >>"
	skip_btn.position = Vector2(VIEW.x - 164, 10)
	skip_btn.size = Vector2(74, 26)
	skip_btn.z_index = 120
	skip_btn.add_theme_font_size_override("font_size", 12)
	skip_btn.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
	skip_btn.add_theme_stylebox_override("normal", ab_style)
	skip_btn.add_theme_stylebox_override("hover", ab_style)
	skip_btn.add_theme_stylebox_override("pressed", ab_style)
	skip_btn.visible = false
	skip_btn.pressed.connect(_skip_dialogue)
	layer.add_child(skip_btn)
	# ===== P1-4 HUD：状态/目标/背包/选择/交易（克制，不占画面）=====
	status_label = Label.new()
	status_label.position = Vector2(12, 32)
	status_label.z_index = 100
	status_label.add_theme_font_size_override("font_size", 12)
	status_label.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0, 0.92))
	status_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	status_label.add_theme_constant_override("outline_size", 5)
	status_label.visible = false
	layer.add_child(status_label)
	objective_label = Label.new()
	objective_label.position = Vector2(12, 52)
	objective_label.size = Vector2(430, 20)
	objective_label.z_index = 100
	objective_label.add_theme_font_size_override("font_size", 12)
	objective_label.add_theme_color_override("font_color", Color(1.0, 0.80, 0.45, 0.95))
	objective_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	objective_label.add_theme_constant_override("outline_size", 5)
	objective_label.visible = false
	layer.add_child(objective_label)
	bag_btn = Button.new()
	bag_btn.text = "背包"
	bag_btn.position = Vector2(VIEW.x - 244, 10)
	bag_btn.size = Vector2(74, 26)
	bag_btn.z_index = 120
	bag_btn.add_theme_font_size_override("font_size", 12)
	bag_btn.add_theme_color_override("font_color", Color(0.85, 0.90, 1.0))
	bag_btn.add_theme_stylebox_override("normal", ab_style)
	bag_btn.add_theme_stylebox_override("hover", ab_style)
	bag_btn.add_theme_stylebox_override("pressed", ab_style)
	bag_btn.visible = false
	bag_btn.pressed.connect(_toggle_bag)
	layer.add_child(bag_btn)
	# v22 读档入口：右上与背包并排，有存档才显示（开场/自由活动都在）
	load_btn = Button.new()
	load_btn.text = "读档"
	load_btn.position = Vector2(VIEW.x - 324, 10)
	load_btn.size = Vector2(74, 26)
	load_btn.z_index = 120
	load_btn.add_theme_font_size_override("font_size", 12)
	load_btn.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
	load_btn.add_theme_stylebox_override("normal", ab_style)
	load_btn.add_theme_stylebox_override("hover", ab_style)
	load_btn.add_theme_stylebox_override("pressed", ab_style)
	load_btn.visible = false
	load_btn.pressed.connect(_load_from_button)
	layer.add_child(load_btn)
	_build_char_card(layer, ab_style)
	_build_stick_ui(layer)
	# 测试用战斗入口：左上常驻醒目按钮，一键进战斗测效果（含61音效），
	# 战斗中变退出钮；测试不改存档/金钱/生命（退出恢复）。
	var test_layer := CanvasLayer.new()
	test_layer.layer = 30
	add_child(test_layer)
	var test_style := StyleBoxFlat.new()
	test_style.bg_color = Color(0.16, 0.03, 0.04, 0.88)
	test_style.border_color = Color(1.0, 0.35, 0.30, 0.95)
	test_style.set_border_width_all(2)
	test_style.set_corner_radius_all(4)
	battle_test_btn = Button.new()
	battle_test_btn.text = "测试"
	battle_test_btn.position = Vector2(10, 8)
	battle_test_btn.size = Vector2(52, 26)
	battle_test_btn.add_theme_font_size_override("font_size", 13)
	battle_test_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.80))
	battle_test_btn.add_theme_stylebox_override("normal", test_style)
	battle_test_btn.add_theme_stylebox_override("hover", test_style)
	battle_test_btn.add_theme_stylebox_override("pressed", test_style)
	battle_test_btn.visible = not pano
	battle_test_btn.pressed.connect(func() -> void:
		if battle_active:
			_toggle_battle_test("1v1")
		elif battle_test_menu:
			battle_test_menu.visible = not battle_test_menu.visible)
	test_layer.add_child(battle_test_btn)
	battle_test_menu = PanelContainer.new()
	battle_test_menu.position = Vector2(10, 38)
	battle_test_menu.size = Vector2(104, 178)
	var menu_style := StyleBoxFlat.new()
	menu_style.bg_color = Color(0.05, 0.02, 0.03, 0.92)
	menu_style.border_color = Color(1.0, 0.35, 0.30, 0.7)
	menu_style.set_border_width_all(1)
	menu_style.set_corner_radius_all(4)
	menu_style.content_margin_left = 6; menu_style.content_margin_right = 6
	menu_style.content_margin_top = 6; menu_style.content_margin_bottom = 6
	battle_test_menu.add_theme_stylebox_override("panel", menu_style)
	battle_test_menu.visible = false
	test_layer.add_child(battle_test_menu)
	var menu_box := VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 4)
	battle_test_menu.add_child(menu_box)
	for entry in [["战斗 1V1", "1v1"], ["1V2", "1v2"], ["1V3", "1v3"], ["BOSS战", "boss"], ["三型战", "scav3"]]:
		var mb := Button.new()
		mb.text = String(entry[0])
		mb.custom_minimum_size = Vector2(92, 24)
		mb.add_theme_font_size_override("font_size", 13)
		mb.add_theme_color_override("font_color", Color(1.0, 0.85, 0.78))
		mb.add_theme_stylebox_override("normal", test_style)
		mb.add_theme_stylebox_override("hover", test_style)
		mb.add_theme_stylebox_override("pressed", test_style)
		var mode := String(entry[1])
		mb.pressed.connect(func() -> void:
			if battle_test_menu: battle_test_menu.visible = false
			_toggle_battle_test(mode))
		menu_box.add_child(mb)
		battle_test_btns.append(mb)
	# 家具编辑可见入口(F9在web/Mac可能被系统或焦点拦截, 不靠键盘)
	var fb := Button.new()
	fb.text = "家具编辑"
	fb.custom_minimum_size = Vector2(92, 24)
	fb.add_theme_font_size_override("font_size", 13)
	fb.add_theme_color_override("font_color", Color(1.0, 0.85, 0.78))
	fb.add_theme_stylebox_override("normal", test_style)
	fb.add_theme_stylebox_override("hover", test_style)
	fb.add_theme_stylebox_override("pressed", test_style)
	fb.pressed.connect(func() -> void:
		if battle_test_menu: battle_test_menu.visible = false
		if hero_level not in [3, 5]:  # 不在室内先回安全屋再开编辑
			_p14_setup_free()
			_apply_level_visibility()
		_furn_editor_toggle(true))
	menu_box.add_child(fb)
	battle_test_btns.append(fb)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.02, 0.03, 0.06, 0.88)
	panel_style.corner_radius_top_left = 6; panel_style.corner_radius_top_right = 6
	panel_style.corner_radius_bottom_left = 6; panel_style.corner_radius_bottom_right = 6
	panel_style.border_color = Color(0.45, 0.55, 0.72, 0.6)
	panel_style.set_border_width_all(1)
	panel_style.content_margin_left = 12; panel_style.content_margin_right = 12
	panel_style.content_margin_top = 10; panel_style.content_margin_bottom = 10
	bag_panel = PanelContainer.new()
	bag_panel.position = Vector2(VIEW.x - 264, 44)
	bag_panel.size = Vector2(252, 240)
	bag_panel.z_index = 130
	bag_panel.add_theme_stylebox_override("panel", panel_style)
	bag_box = VBoxContainer.new()
	bag_box.add_theme_constant_override("separation", 5)
	bag_panel.add_child(bag_box)
	bag_panel.visible = false
	layer.add_child(bag_panel)
	choice_panel = PanelContainer.new()
	choice_panel.position = Vector2(VIEW.x / 2.0 - 190, VIEW.y - 178)
	choice_panel.size = Vector2(380, 112)
	choice_panel.z_index = 130
	choice_panel.add_theme_stylebox_override("panel", panel_style)
	choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 6)
	choice_panel.add_child(choice_box)
	choice_panel.visible = false
	layer.add_child(choice_panel)
	shop_panel = PanelContainer.new()
	shop_panel.position = Vector2(VIEW.x / 2.0 - 170, 30)
	shop_panel.size = Vector2(340, 300)  # 装备三档+打工行
	shop_panel.z_index = 130
	shop_panel.add_theme_stylebox_override("panel", panel_style)
	shop_box = VBoxContainer.new()
	shop_box.add_theme_constant_override("separation", 5)
	shop_title = Label.new()
	shop_title.add_theme_font_size_override("font_size", 14)
	shop_box.add_child(shop_title)
	shop_panel.add_child(shop_box)
	shop_panel.visible = false
	layer.add_child(shop_panel)
	# 平面反射镜像相机
	var refl_vp := SubViewport.new()
	refl_vp.size = VIEW
	refl_vp.own_world_3d = false
	refl_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	refl_vp_ref = refl_vp
	add_child(refl_vp)
	refl_cam = Camera3D.new()
	refl_cam.fov = 30.0
	refl_cam.near = 0.1
	refl_cam.far = 90.0
	refl_cam.cull_mask = 0xFFFFF ^ L_GROUND
	refl_cam.current = true
	refl_vp.add_child(refl_cam)
	ground_mat.set_shader_parameter("refl_tex", refl_vp.get_texture())

func _flicker(t: float) -> float:
	# 霓虹呼吸：旧版每2.7秒31Hz哈希在0.12/0.85间跳=整街频闪主因。
	# 改慢呼吸±1.5% + 每约11秒一次平滑浅 dip(最低0.84, 约0.9秒), 保留活气不闪眼。
	var v := 1.0 + sin(t * 0.9) * 0.015 + sin(t * 0.37 + 1.7) * 0.010
	var cyc := fmod(t, 11.0)
	if cyc > 9.8:
		var k := (cyc - 9.8) / 1.2  # 0..1
		v *= 1.0 - 0.16 * sin(k * PI) * sin(k * PI)
	return v


func _register_char_lighting(spr: Sprite3D, base: Color, strength := 1.0,
		blob_mi: MeshInstance3D = null, capture_base := false) -> void:
	# 全角色统一光影注册（Hao 2026-12-24 19:23 常驻规矩）：所有模型禁止
	# unshaded 直接贴图，必须 shaded 经场景光照渲染(ambient+场景光源)，
	# 再叠环境明暗色温调制 + 单边轮廓光掩模 + 接触阴影。
	spr.shaded = true
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # 自阴影会把shaded精灵打全黑, 接触影由blob承担
	var entry := {"spr": spr, "base": base, "strength": strength,
		"blob": blob_mi, "capture_base": capture_base,
		"col": Color(0.35, 0.45, 0.65), "wl": 0.0, "wr": 0.0, "frame": ""}
	for side in ["l", "r"]:
		var rs := Sprite3D.new()
		rs.pixel_size = spr.pixel_size
		rs.offset = spr.offset
		rs.position = spr.position + Vector3(0, 0, 0.02)
		rs.shaded = true  # 轮廓层同经场景光照
		rs.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		rs.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		rs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rs.layers = spr.layers
		rs.visible = false
		spr.get_parent().add_child(rs)
		entry["rim_" + side] = rs
	char_light_entries.append(entry)

func _sample_char_light(pos: Vector3) -> Array:
	# 按场景真实光源算单边轮廓光+环境色（原主角 _update_hero_rim 口径，
	# 现全角色共用）：距离衰减、光在身后(z<角色)轮廓最强、左右方位决定
	# 亮哪侧边缘、高饱和霓虹颜色权重更高不被暖光洗白。
	# 返回 [轮廓色(朝光侧), 左权重, 右权重, 环境权重, 环境色]
	var col_acc := Color(0, 0, 0)
	var col_l := Color(0, 0, 0)  # 左侧光源颜色(轮廓在左时取此, 不与右侧冷暖平均成粉灰)
	var col_r := Color(0, 0, 0)
	var wsum_l := 0.0
	var wsum_r := 0.0
	var w_l := 0.0
	var w_r := 0.0
	var w_sum := 0.0
	for l in light_registry:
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
		var side := clampf((lp.x - pos.x) / 2.2, -1.0, 1.0)  # 光在左<0 右>0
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
	# 昼夜虚拟光源进同一采样: 室外太阳(晨东昏西, 身后侧逆光给单边轮廓),
	# 安全屋窗光(白天自然光从窗侧来); 夜晚两者权重0, 现行夜光影不变。
	# 战斗中 dn 系数已冻结回夜口径, 但太阳权重按 battle_cam 压掉防改坏战斗。
	var sun_w := dn_day * (1.0 - 0.65 * wx_cloud_f) * (1.0 - battle_cam)  # 阴天无强方向轮廓
	if sun_w > 0.01 and pos.x < 90.0 and pos.y > -1.0:
		var att_s := sun_w * 0.85 + dn_warm * 0.25 * (1.0 - battle_cam)
		w_l += att_s * pow(maxf(-dn_side, 0.0), 0.7)
		w_r += att_s * pow(maxf(dn_side, 0.0), 0.7)
		col_acc += dn_sun_col * att_s * 1.6
		w_sum += att_s * 1.6
		if dn_side < -0.05:
			col_l += dn_sun_col * att_s * 1.6; wsum_l += att_s * 1.6
		elif dn_side > 0.05:
			col_r += dn_sun_col * att_s * 1.6; wsum_r += att_s * 1.6
	elif pos.x >= 299.0 and pos.x < 311.0:
		# BAR橱窗光: 白天窗光从前侧进入, 阴雨漫射, 夜晚街道霓虹冷反射
		var att_b := dn_day * 0.50 * (1.0 - 0.55 * wx_cloud_f) \
			+ dn_warm * 0.18 + (1.0 - dn_day) * 0.22
		var win_col_b := Color(0.80, 0.87, 1.0).lerp(Color(1.0, 0.62, 0.40),
			dn_warm * 0.55).lerp(Color(1.0, 0.55, 0.42), (1.0 - dn_day) * 0.6)
		if dn_side < 0.0:
			w_l += att_b * 0.45
			col_l += win_col_b * att_b * 1.3; wsum_l += att_b * 1.3
		else:
			w_r += att_b * 0.45
			col_r += win_col_b * att_b * 1.3; wsum_r += att_b * 1.3
		col_acc += win_col_b * att_b * 1.3
		w_sum += att_b * 1.3
	elif dn_day > 0.01 and pos.x >= 99.0 and pos.x < 113.0:
		var att_w := dn_day * 0.55 * (1.0 - 0.55 * wx_cloud_f) + dn_warm * 0.20
		var win_col := Color(0.78, 0.86, 1.0).lerp(Color(1.0, 0.62, 0.40), dn_warm * 0.55)
		w_r += att_w * 0.5  # 窗在东/前侧, 轮廓偏右且克制
		col_acc += win_col * att_w * 1.4
		w_sum += att_w * 1.4
		col_r += win_col * att_w * 1.4; wsum_r += att_w * 1.4
	var tl := clampf(w_l * 0.55, 0.0, 0.90)
	var tr := clampf(w_r * 0.55, 0.0, 0.90)
	# 单边轮廓光: 只亮朝光一侧, 背光侧完全不亮 (不是描边)
	if tl >= tr: tr = 0.0
	else: tl = 0.0
	var env_col := Color(0.35, 0.45, 0.65)  # 环境色(全体光源平均, 供调制)
	if w_sum > 0.001:
		env_col = col_acc / w_sum
	# 轮廓色只取朝光侧光源: 室内右侧暖光给暖边, 不与左侧冷光平均成粉灰
	var col := env_col
	if tl > 0.0 and wsum_l > 0.001:
		col = col_l / wsum_l
	elif tr > 0.0 and wsum_r > 0.001:
		col = col_r / wsum_r
	if w_sum > 0.001:
		# 推饱和读得出色温: 暖光暖边/冷光冷边, 多光混合不洗成白
		var mx := maxf(col.r, maxf(col.g, col.b))
		var mn := minf(col.r, minf(col.g, col.b))
		var mid := (mx + mn) * 0.5
		col = Color(clampf(mid + (col.r - mid) * 1.25, 0.0, 1.0),
			clampf(mid + (col.g - mid) * 1.25, 0.0, 1.0),
			clampf(mid + (col.b - mid) * 1.25, 0.0, 1.0))
		# 去饱和一档: 边缘不染成糖果色, 街道霓虹仍读得出色
		var lum := col.r * 0.35 + col.g * 0.45 + col.b * 0.20
		col = col.lerp(Color(lum, lum, lum), 0.28)
	return [col, tl, tr, clampf(w_sum * 0.30, 0.0, 1.0), env_col]

func _apply_char_lighting(entry: Dictionary, k: float) -> void:
	var spr := entry["spr"] as Sprite3D
	var rim_l := entry["rim_l"] as Sprite3D
	var rim_r := entry["rim_r"] as Sprite3D
	if not spr or not spr.visible or not spr.texture:
		rim_l.visible = false
		rim_r.visible = false
		return
	var gp := spr.global_position
	if absf(gp.x - hero_x) > 30.0:  # 远离镜头角色不算光(省性能, 也看不见)
		rim_l.visible = false
		rim_r.visible = false
		return
	var sample := _sample_char_light(gp + Vector3(0, 0.1, 0))
	var strength := float(entry["strength"])
	if k >= 1.0:  # 截图模式直接落定，避免平滑未收敛
		entry["col"] = sample[0]
		entry["wl"] = sample[1]
		entry["wr"] = sample[2]
	else:
		entry["col"] = (entry["col"] as Color).lerp(sample[0], k)
		entry["wl"] = lerpf(float(entry["wl"]), float(sample[1]), k)
		entry["wr"] = lerpf(float(entry["wr"]), float(sample[2]), k)
	var col: Color = entry["col"]
	var env_w := float(sample[3])
	# 环境明暗/色温调制: 近光提亮并染光色(街道霓虹/室内暖), 远光压暗,
	# 幅度克制不洗白; 基底含各角色固有调制(室内暖压等)
	var base: Color = spr.modulate if bool(entry["capture_base"]) else entry["base"]
	var tint := Color.WHITE.lerp(sample[4], 0.48 * env_w)
	var bright := 2.60 + 0.55 * env_w  # shaded后ambient约减半, 调制补偿; 仍整体偏暗融入环境, 近光抬远光沉
	spr.modulate = Color(base.r * tint.r * bright, base.g * tint.g * bright,
		base.b * tint.b * bright, base.a)
	# 单边轮廓光掩模: 跟随当前帧/位置/翻转, flip 时左右互换
	var frame := spr.texture.resource_path.get_file().trim_suffix(".png")
	if frame != String(entry["frame"]):
		entry["frame"] = frame
		for pair in [[rim_l, "l"], [rim_r, "r"]]:
			var rn := frame + "-rim" + String(pair[1])
			(pair[0] as Sprite3D).texture = \
				load_tex(rn) if ResourceLoader.exists("res://assets/" + rn + ".png") else null
	var wl := float(entry["wr"]) if spr.flip_h else float(entry["wl"])
	var wr := float(entry["wl"]) if spr.flip_h else float(entry["wr"])
	for pair in [[rim_l, wl], [rim_r, wr]]:
		var rs := pair[0] as Sprite3D
		rs.visible = rs.texture != null and float(pair[1]) * strength > 0.01
		rs.pixel_size = spr.pixel_size
		rs.offset = spr.offset
		rs.position = spr.position + Vector3(0, 0, 0.02)
		rs.flip_h = spr.flip_h
		rs.modulate = Color(col.r, col.g, col.b, 1.0) * float(pair[1]) * strength
	# 接触阴影: 光越强影越实, 无光处淡; 只调透明度不抢可见性管理
	var blob_mi := entry["blob"] as MeshInstance3D
	if blob_mi and blob_mi.visible:
		var pm := blob_mi.mesh as PlaneMesh
		if pm and pm.material is StandardMaterial3D:
			(pm.material as StandardMaterial3D).albedo_color.a = \
				clampf(0.62 + 0.38 * env_w, 0.0, 1.0)
		# 人物投影与太阳方向一致: 晨昏长影偏向, 正午短, 阴天收回接触影
		if blob_mi.has_meta("base_sx") and blob_mi.global_position.x < 90.0:
			var sun_k := dn_day * (1.0 - wx_cloud_f) * (1.0 - wx_rain_f * 0.7) \
				* (1.0 - battle_cam)
			var bsx := float(blob_mi.get_meta("base_sx"))
			var stretch := 1.0 + sun_k * (0.35 + dn_warm * 1.15)
			pm.size = Vector2(bsx * stretch, bsx * 0.42)
			blob_mi.rotation.y = -dn_side * sun_k * (0.25 + dn_warm * 0.55)

func _apply_all_char_lighting(t: float) -> void:
	if char_fill and hero:
		char_fill.position = hero.position + Vector3(0.4, 0.7, 3.4)
		char_fill.light_color = Color(0.72, 0.80, 0.95).lerp(Color(1.0, 0.82, 0.66), indoor_factor)
		# 办公楼(Hao 2026-12-25): 人物只吃天花/局部真实灯具, 关无来源跟随补光
		char_fill.light_energy = 0.0 if hero_level == 4 else 1.6
	for e in indoor_face_lights:
		var spr := e["spr"] as Sprite3D
		var l := e["light"] as OmniLight3D
		if spr == null or l == null:
			continue
		# 光源在人物前侧脸部高度, 顺光罩上半身; 仅室内亮, 街道熄灭
		l.position = spr.global_position + Vector3(0.18, float(e["y_off"]), 1.35)
		# 办公楼脸光减至三成且随楼层色温, 不无来源抬亮
		var face_k := 0.30 if hero_level == 4 else 0.85
		if spr == hero and hero_level == 4 and office_floor == 2:
			# 2F主角冷光: 青白侧光不过黑(Hao), 与冷藏/装配灯带同色温
			l.light_color = Color(0.72, 0.94, 1.0)
			face_k = 0.60
		elif spr == hero:
			l.light_color = Color(1.0, 0.80, 0.60)
		l.light_energy = face_k * indoor_factor if spr.visible else 0.0
	var k := 1.0
	if shot_name == "":
		var dt := 0.016 if _char_light_last_t < 0.0 \
			else clampf(absf(t - _char_light_last_t), 0.001, 0.10)
		k = 1.0 - exp(-dt * 6.0)  # 与帧率无关的指数平滑, 低帧率不跳变
	_char_light_last_t = t
	for entry in char_light_entries:
		_apply_char_lighting(entry, k)

func _dot_fade(dist: float, keep := false) -> float:
	# Hao 2026-12-24 23:53: 普通互动细感叹号仅靠近2米内显示(1.5m内全显,
	# 2m外消失不挡画面); keep=任务/事件黄标或已选目标, 无距离限制。
	if keep:
		return 1.0
	var k := clampf((2.0 - dist) / 0.5, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)

func _is_outdoor_level(_level: int) -> bool:
	# Hao 2026-12-25 00:33: 室内全部换成户外同款小圆点+慢扩散圈,
	# 不再分室内外(函数名保留少改调用处)。普通2米内/任务事件
	# 黄色无距离/高亮两段规则不变, 高亮只视觉不发声。
	return true

const RIPPLE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float phase = 0.0;
uniform float anim_t = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],
		INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
float ring_line(float d, float cyc, float wmul) {
	float r = mix(0.24, 0.96, cyc);
	float w = mix(0.088, 0.054, cyc) * wmul;
	return smoothstep(w, 0.0, abs(d - r)) * pow(1.0 - cyc, 1.6);
}
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float cyc = fract(anim_t * 0.26 + phase);
	float cyc2 = fract(anim_t * 0.26 + phase + 0.5);
	float dot_a = smoothstep(0.195, 0.148, d);
	float ring_a = max(ring_line(d, cyc, 1.0),
		ring_line(d, cyc2, 1.0) * 0.68);
	float col_a = max(dot_a, ring_a);
	float dark_a = max(smoothstep(0.252, 0.192, d) * (1.0 - dot_a) * 0.92,
		max(ring_line(d, cyc, 2.2), ring_line(d, cyc2, 2.2) * 0.68) * 0.48);
	ALBEDO = mix(vec3(0.02, 0.02, 0.03), col.rgb,
		col_a / max(col_a + dark_a, 0.001));
	ALPHA = clamp(col_a + dark_a, 0.0, 1.0) * col.a;
	if (ALPHA < 0.004) { discard; }
}
"""

func _ripple_mat(phase: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = RIPPLE_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = 20
	m.set_shader_parameter("phase", phase)
	m.set_shader_parameter("col", Color(1, 1, 1, 0.95))
	return m

func _mark_set_color(mat: Material, col: Color, anim_t := -1.0) -> void:
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("col", col)
		if anim_t >= 0.0:
			(mat as ShaderMaterial).set_shader_parameter("anim_t", anim_t)
	elif mat is StandardMaterial3D:
		(mat as StandardMaterial3D).albedo_color = col

# 高亮提示音已删(Hao 2026-12-25 00:33 放弃): 高亮只视觉不发声
var _mark_tex: ImageTexture = null
func _excl_texture() -> ImageTexture:
	# 很细的感叹号(程序生成, 无二进制资产): 细竖杆微收尖 + 小圆点, 柔边
	if _mark_tex:
		return _mark_tex
	var img := Image.create(24, 72, false, Image.FORMAT_RGBA8)
	for y in 72:
		for x in 24:
			var a := 0.0
			if y >= 4 and y <= 46:  # 竖杆: 宽约3px, 下端收尖
				var hw := 2.3 - clampf((float(y) - 34.0) / 12.0, 0.0, 1.0) * 0.9
				a = clampf(hw + 0.5 - absf(float(x) - 11.5), 0.0, 1.0)
			elif y >= 56 and y <= 67:  # 圆点
				var d := Vector2(float(x) - 11.5, float(y) - 61.5).length()
				a = clampf(3.8 - d, 0.0, 1.0)
			if a > 0.0:
				img.set_pixel(x, y, Color(1, 1, 1, a))
	# 深色描边: 亮招牌/墙面前也读得出, 仍细
	var src := img.duplicate() as Image
	for y in 72:
		for x in 24:
			if src.get_pixel(x, y).a > 0.05:
				continue
			var near := false
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var nx := x + dx; var ny := y + dy
					if nx >= 0 and nx < 24 and ny >= 0 and ny < 72 \
							and src.get_pixel(nx, ny).a > 0.4:
						near = true
			if near:
				img.set_pixel(x, y, Color(0.02, 0.02, 0.03, 0.85))
	_mark_tex = ImageTexture.create_from_image(img)
	return _mark_tex

func _mark_quad(mat: Material, outdoor := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.84, 0.84) if outdoor else Vector2(0.17, 0.51)
	q.material = mat
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = L_WORLD
	mi.visible = false
	mi.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))  # billboard防视锥误裁
	return mi

func _hide_interact_dots() -> void:
	# 进战斗瞬间全藏交互提示(白点/橙点/线索提示/点击标记), 不等下一帧_set_state
	for cd in click_dots:
		(cd["node"] as MeshInstance3D).visible = false
	for dd in apt_dots:
		_outline_visible(dd, false)
	for pd in p13_dots:
		_outline_visible(pd, false)
	if clue_hint_label: clue_hint_label.visible = false
	if click_marker: click_marker.visible = false

func _p13_dot_done(id: String) -> bool:
	# v24：处理完的事不留橙点。搜查/线索查完即完成；电话打完完成；
	# 尸体须遗体处理+血迹清理都完才消失（中间还要点它清血）。
	if id == "corpse":
		return corpse_handled and blood_cleaned
	if id == "phone":
		return p14_called
	return clues_examined.has(id)

func _sync_pickup_nodes() -> void:
	# 地面拾取物拾取后模型消失(Hao实玩): 信物/弹壳/映月包按已搜查状态
	# 同步显隐, 读档恢复clues后同样不复活; 交互点由_p13_dot_done隐藏
	if clue_token_node:
		clue_token_node.visible = not clues_examined.has("token")
	for n in clue_shell_nodes:
		(n as Node3D).visible = not clues_examined.has("shells")
	if apt_furn_refs.has("bag"):
		(apt_furn_refs["bag"] as Node3D).visible = not clues_examined.has("bag")

func _apt_dot_done(i: int) -> bool:
	# v24：与橙点/阶段目标重复的白点，处理完同步消失；
	# 烹饪/进食无食材无餐时消失，买到食材/餐后重新出现（可重复生活）。
	# 出门/淋浴/沙发/床/抽烟等可重复设施白点保留。
	if not story_dead:
		return false
	match i:
		5:  # 冰箱（与搜查橙点重复）
			return clues_examined.has("fridge")
		7:  # 烹饪：食材用完且已做出餐/已进食
			return int(p14_inv.get("raw_food", 0)) <= 0 \
				and (int(p14_inv.get("meal", 0)) > 0 or p14_ate)
		8:  # 进食：餐/零食吃完
			return p14_ate and int(p14_inv.get("meal", 0)) <= 0 \
				and int(p14_inv.get("snack", 0)) <= 0
		10:  # 电视（与线索橙点重复）
			return clues_examined.has("tv")
		11:  # 电脑/手机（与电话橙点重复）
			return p14_called
		12:  # 换装储物（与衣柜搜查橙点重复）
			return clues_examined.has("wardrobe")
	return false

func _set_state(t: float) -> void:
	var dt_state := 0.016
	if _prev_set_t >= 0.0:
		dt_state = clampf(absf(t - _prev_set_t), 0.001, 0.10)
	_prev_set_t = t
	t_now = t
	_wx_tick(dt_state)
	# 震屏必须衰减: 强命中轻震约0.3秒消退, 不常驻抖动
	cam_shake *= exp(-dt_state * 9.0)
	if cam_shake < 0.004:
		cam_shake = 0.0
	if zone_label and hero_level in [3, 4, 5, 6, 7, 8, 9, 10, 11, 12]:
		zone_label.text = _zone_name()
	if city_demo != "":
		if city_demo_t == 0.0:  # 录像起点晴干, 不继承开局雨夜
			wx_rain_f = 0.0; wx_cloud_f = 0.0; ground_wet = 0.02
			wx_state = "clear"
		city_demo_t += dt_state
		if city_demo == "day":
			# 清晨6:30->深夜21:00 连续推进(约40秒, 22游戏分钟/秒)
			p14_clock = int(minf(390.0 + city_demo_t * 22.0, 1260.0))
			wx_state = "clear"
			ground_wet = maxf(ground_wet - dt_state * 0.02, 0.02)
		else:
			# 晴->雨->雨停(15:00固定机位): 0-7晴 7-19雨 19-34阴雨后渐干
			p14_clock = 900
			if city_demo_t < 7.0:
				wx_state = "clear"
				ground_wet = maxf(ground_wet - dt_state * 0.05, 0.02)
			elif city_demo_t < 19.0:
				wx_state = "rain"
				ground_wet = minf(ground_wet + dt_state / 14.0, 0.97)
			else:
				wx_state = "cloudy"
				ground_wet = maxf(ground_wet - dt_state / 55.0, 0.18)
		wx_until = p14_clock + 600
	if demo or camdemo or fgdemo or ambientdemo or raindemo or trafficdemo or skylinedemo or shot_name != "" or city_demo != "":
		hero_level = 3 if apt_shot >= 0.0 else (shot_level if shot_level >= 0 else 0)
		hero_floor = _floor_y()
		cam_floor = hero_floor
		if apt_shot >= 0.0:
			indoor_factor = 1.0
		if zone_label:
			zone_label.text = _zone_name()
		if not _shot_vis_applied:
			_shot_vis_applied = true
			if hero_level == 5:  # BAR截图: 阿May在柜台后+客人按时段就座
				story_dead = true
				p14_met_may = true
				if bar_guests:
					bar_guests.populate_instant()
			_apply_level_visibility()
	# 主角横向行走（固定活动带 z=0）
	if demo:
		hero_x = -24.0 + t * 3.2  # 走满连续三屏街道
		hero_dir = 1
	elif camdemo:
		hero_x = -8.5 + t * 1.7  # 商铺段 5 秒真实横移
		hero_dir = 1
	elif fgdemo:
		hero_x = -20.0 + t * 2.3  # 5 秒横移：前景车过边缘→空白路面
		hero_dir = 1
	elif ambientdemo or raindemo:
		hero_x = -16.0 + (t - AMBIENT_T0) * 0.75 if raindemo else -10.0 + (t - AMBIENT_T0) * 0.5  # 20 秒慢走，看路人经过
		hero_dir = 1
	elif trafficdemo:
		hero_x = -16.0 + (t - TRAFFIC_T0) * 1.6  # 12 秒连续横移看交通层次
		hero_dir = 1
	elif skylinedemo:
		hero_x = -8.0 + (t - SKYLINE_T0) * 2.1  # 16 秒横移：缺口远景自然露出
		hero_dir = 1
	elif shot_name != "" or city_demo != "":
		hero_x = APT_X + apt_shot if apt_shot >= 0.0 else hero_fixed
		hero_dir = 1
	var _dx := absf(hero_x - _hero_prev_x)
	if _dx < 1.0:
		hero_dist += _dx  # 传送/切层大跳不计入步伐
		if hero_running and hero_custom == "":
			run_dist += _dx
	_hero_prev_x = hero_x
	var hphase: float = hero_dist / 0.14  # 帧距0.14m(NPC同口径): 实测脚幅0.51-0.60m=一步, 一周期8帧1.12m两步, 支撑脚贴地不滑
	var bob := 0.0  # 身体起伏已烘进帧（双支撑最低/单支撑最高），不再叠加
	var hz := hero_custom_z if hero_custom_z > -100.0 else _hero_z()
	# 吃饭坐姿与映月同大小同高度(Hao 2026-12-25): hero-eat2人物高114px/顶52,
	# woman-eat高130px/顶36, 同画布168底166; 放大130/114并抬0.127对齐头顶与脚底
	var eat_lift := 0.127 if hero_custom.begins_with("hero-eat2") else 0.0
	hero.position = Vector3(hero_x, hero_floor + (0.92 if hero_level == 3 else 1.00) + bob + hero_custom_y + eat_lift, hz)
	hero.flip_h = hero_dir < 0
	_anim_smooth(hero, hphase)
	if hero_custom != "":
		hero.texture = load_tex(hero_custom)
	elif not hero_running and _dx <= 0.0001 and not demo and not camdemo:
		# 真正站立待机(人物帧大包 hero-idle), 不冻结在走路跨步帧
		hero.texture = load_tex("hero-idle-%d" % (int(t_now * 1.4) % 2))
	elif hero_running and _dx > 0.0001:
		# 跑动帧: 步频由实际距离驱动(帧距0.24m, 一步两帧0.48m)防滑步;
		# 双脚交替/双臂反相/身体前倾烘进帧(gen_run.py)
		hero.texture = load_tex("hero-run-%d" % (int(run_dist / 0.24) % 8))
	# v19 传教士男帧 120x168 与映月同尺度（男女等比），其余帧旧尺度
	if hero_custom.begins_with("hero-eat2"):
		hero.pixel_size = 0.012 * 130.0 / 114.0  # 与映月woman-eat同人物高度
		hero.offset = Vector2(0, 0)
		hero.modulate = Color(1.02, 0.99, 0.96)
	elif hero_custom.begins_with("hero-hug") \
			or hero_custom.begins_with("hero-drag"):
		hero.pixel_size = 0.012
		hero.offset = Vector2(0, 0)
		hero.modulate = Color(1.02, 0.99, 0.96)  # 新帧不无故抬亮
	elif hero_custom.begins_with("btp-"):
		hero.pixel_size = 0.024  # 人物帧大包战斗帧 160x112
		hero.offset = Vector2(0, 0)
		hero.modulate = Color(1.02, 0.99, 0.96)
	elif hero_running and hero_custom == "":
		hero.pixel_size = 0.024
		hero.offset = Vector2(-11, 0)
		hero.modulate = Color(1.02, 0.99, 0.96)
	elif hero_custom.begins_with("hero-sleep"):
		hero.pixel_size = 0.021  # v25 躺长对齐床长 1.74m
		hero.offset = Vector2(-2, 0)
		hero.modulate = Color(1.02, 0.99, 0.96)
	else:
		hero.pixel_size = 0.024
		hero.offset = Vector2(-2, 0)
		hero.modulate = Color(1.02, 0.99, 0.96)
	if hero_level == 3:
		hero.pixel_size *= 0.92  # 室内人物与放大后家具比例协调
		hero.modulate *= Color(0.74, 0.64, 0.56)  # 室内暖压收高光: 脸手层次靠帧内色阶, 不平亮
	elif hero_level == 5:
		hero.modulate *= Color(0.82, 0.72, 0.64)  # BAR暖压: 家具真实米制, 人物不缩
	elif hero_level in [6, 7]:
		hero.modulate *= Color(0.78, 0.82, 0.80)  # 诊所冷压融入荧光环境
	elif hero_level in [9, 11]:
		hero.modulate *= Color(0.80, 0.78, 0.70)  # 维修铺暗青暖工作灯压
	elif hero_level == 4:
		# 办公楼按楼层环境压色: B1冷荧光/1F暖大堂/2F冷青/3F暖暗
		hero.modulate *= [Color(0.72, 0.78, 0.86), Color(0.84, 0.78, 0.70),
			Color(0.90, 1.04, 1.02), Color(0.94, 0.90, 0.84)][office_floor]
	if woman:
		woman.position = Vector3(woman_x, 0.92, woman_z)
		woman.pixel_size = 0.012 * 0.92
		woman.texture = load_tex(woman_frame)
		woman.flip_h = woman_flip
		woman_blob.position = Vector3(woman_x, 0.02, woman_z + 0.06)
	var hfr := int(floor(hphase)) % 8
	if hero_eye_spr:
		hero_eye_spr.pixel_size = hero.pixel_size
		hero_eye_spr.position = hero.position + Vector3(0, 0, 0.03)
		hero_eye_spr.flip_h = hero.flip_h
		hero_eye_spr.visible = false  # 新帧眼罩有意透明, 脸由主图/真实光源表现
		hero_eye_spr.modulate = Color(1, 1, 1, 0.82 + 0.18 * sin(t * 2.3))
	hero_blob.position = Vector3(hero_x, hero_floor + 0.02, hz + 0.06)
	if chimney_smoke:
		chimney_smoke.emitting = shot_name != "" or fmod(t, 18.0) < 7.0
	if bar_fan and hero_level == 5:
		bar_fan.rotation.y = t * 2.6  # 旧吊扇慢转
	if tv_screen_mat:  # 电视节目画面：约4秒切镜头+不规则明暗闪烁，冷光同步溢出
		var scene_cols := [Color(0.55, 0.68, 0.92), Color(0.92, 0.72, 0.50),
			Color(0.45, 0.80, 0.66), Color(0.85, 0.55, 0.62),
			Color(0.62, 0.58, 0.90)]
		var sc: Color = scene_cols[int(t / 4.0) % scene_cols.size()]
		# 电视明暗平滑漂移(旧14Hz哈希+31Hz正弦=室内频闪), 切镜头仍4秒一换
		var flick: float = 0.94 + 0.06 * sin(t * 1.7) + 0.03 * sin(t * 0.63 + 2.0)
		if apt_damaged:  # 电视被打坏：黑屏裂纹，偶发电流火花
			var spark: float = 0.30 * pow(maxf(sin(t * 0.9 + 4.0), 0.0), 24.0)  # 坏电视偶发电流光, 平滑脉冲非逐帧跳
			tv_screen_mat.albedo_color = Color(0.03, 0.04, 0.06)
			tv_screen_mat.emission = Color(0.65, 0.78, 1.0)
			tv_screen_mat.emission_energy_multiplier = spark
			if tv_light:
				tv_light.light_energy = spark * 0.4
		else:
			tv_screen_mat.albedo_color = sc * flick * 0.55  # 压白, 节目色可读
			tv_screen_mat.emission = sc
			tv_screen_mat.emission_energy_multiplier = 0.85 * flick
			if tv_light:
				tv_light.light_color = sc
				tv_light.light_energy = 0.55 * flick
	# NPC 双向走动(活跃数量随作息密度, 只在街端切换不凭空出现)
	var ped_dens := _life_density(fmod(float(p14_clock), 1440.0) / 60.0, false)
	for ni in npcs.size():
		var n: Dictionary = npcs[ni]
		var sp: float = n["speed"]
		var dir: int = n["dir"]
		var raw := fmod(n["off"] + t * sp * dir, 64.0)
		var x := -32.0 + (raw if raw >= 0.0 else raw + 64.0)
		var s: Sprite3D = n["spr"]
		var nphase: float = (n["off"] + t * sp) / float(n["stride"])
		# 战斗时路人离开战斗范围（向外散开并消失，不穿过战场）
		var clear := battle_cam
		if clear > 0.01:
			x += signf(x - BT_ARENA_X) * clear * 9.0
		s.position = Vector3(x, n["half_h"] - 0.06, n["z"])
		if absf(x) > 30.0:
			n["life_on"] = ni < int(round(float(npcs.size()) * ped_dens))
		var npc_vis := bool(n.get("life_on", true)) \
			and not (battle_active and absf(x - BT_ARENA_X) < 8.5)
		s.visible = npc_vis
		(n["blob"] as MeshInstance3D).visible = npc_vis
		s.flip_h = dir < 0
		_anim_smooth(s, nphase)
		(n["blob"] as MeshInstance3D).position = Vector3(x, 0.02, n["z"] + 0.06)
	_update_ambient(t)
	_update_traffic(t, dt_state)
	_update_life_agents(dt_state)
	_update_citylife(t, dt_state)
	_update_may_anim(dt_state)
	if bar_guests and hero_level == 5:
		bar_guests.update_guests(dt_state, t,
			Vector2(hero_x - BAR_X, hero_bar_z), true)
	if clinic_guests and hero_level == 6:
		clinic_guests.update_guests(dt_state, t,
			Vector2(hero_x - CLINIC_X, hero_clinic_z), true)
	if ali_guests and hero_level == 8:
		ali_guests.update_guests(dt_state, t,
			Vector2(hero_x - ALI_X, hero_ali_z), true)
	_update_lin(dt_state)
	if rep_guests and hero_level == 9:
		rep_guests.update_guests(dt_state, t,
			Vector2(hero_x - REP_X, hero_rep_z), true)
	_update_zhou(dt_state)
	if rep_staff_leaf:
		rep_staff_leaf.rotation.y = lerpf(rep_staff_leaf.rotation.y,
			-1.9 if rep_staff_door_open else 0.0, 0.12)
	if ali_staff_leaf:
		ali_staff_leaf.rotation.y = lerpf(ali_staff_leaf.rotation.y,
			-1.9 if ali_staff_door_open else 0.0, 0.12)
	_update_doctor(dt_state)
	if clinic_staff_leaf:
		clinic_staff_leaf.rotation.y = lerpf(
			clinic_staff_leaf.rotation.y,
			-1.9 if clinic_staff_door_open else 0.0, 0.12)
	if battle_active:
		for a in ambient:
			if absf(float(a["x"]) - BT_ARENA_X) < 9.5:
				(a["spr"] as Sprite3D).visible = false
				(a["blob"] as MeshInstance3D).visible = false
		if cart_root and absf(cart_root.position.x - BT_ARENA_X) < 9.5:
			cart_root.visible = false
		for a in traffic:  # 通行车辆不穿战斗区
			var tr := a["root"] as Node3D
			if absf(tr.position.x - BT_ARENA_X) < 9.0:
				tr.visible = false
		for pc in parked_cars:  # 近旁停泊车（如东侧SUV）不挡主体
			(pc as Node3D).visible = absf((pc as Node3D).position.x - BT_ARENA_X) > 8.0
	for bc in below_cars:  # 高空下方街道车流光带缓慢移动
		var bn := bc["node"] as MeshInstance3D
		bn.position.x = APT_X + 8.0 + fmod(bc["off"] + t * bc["sp"], 30.0)
	# 前景行人
	var fx := 30.0 - fmod(t * 1.25, 64.0)
	fg_walker.visible = not battle_active
	fg_walker.position = Vector3(fx, 0.45, 10.6)
	fg_walker.flip_h = true
	_anim_smooth(fg_walker, t * 1.25 / 0.156)
	# 霓虹闪烁（光源与发光面同步，地面反射随之同步——真实反射）
	var fl := _flicker(t)
	neon_light.light_energy = 2.0 * fl * dn_sign_f * lerpf(1.0, 0.34, battle_cam)  # 战斗背景压暗突出人物
	neon_mat.emission_energy_multiplier = 2.4 * fl * dn_sign_f * lerpf(1.0, 0.30, battle_cam)
	for i in tv_mats.size():
		(tv_mats[i] as StandardMaterial3D).emission_energy_multiplier = \
			(0.97 + 0.05 * sin(t * 1.3 + float(i) * 2.1)) * dn_sign_f * lerpf(1.0, 0.42, battle_cam)
	# 摄影机固定高度/角度/焦距，仅横移平滑跟随（软钳制，街端减速）
	# 战斗专用摄影机：按参战者包围盒推近/拉远，中心平滑跟随四人
	battle_cam = lerpf(battle_cam, 1.0 if battle_active else 0.0,
		1.0 - exp(-dt_state * 3.8))  # 与帧率无关，约0.9秒推近到位(Hao 22:51 入战放大)
	if battle_cam < 0.001:
		battle_cam = 0.0
	var bc := battle_cam * battle_cam * (3.0 - 2.0 * battle_cam)  # smoothstep
	var want_x := bt_arena_x
	var want_z := 12.6
	if group_battle and group_battle.active and not group_battle.units.is_empty():
		var bb: Dictionary = group_battle.bounds()
		want_x = bt_arena_x + clampf(float(bb["cx"]), -1.3, 1.3)
		# 人物高约1.78m(新帧74px*0.024, 旧帧97px): 单挑占画面高约1/3,
		# 决策期也不拉太远(Hao 2026-12-24 判人物缩小一半), 多人拉远全员可见
		var frac := 0.38 if int(bb["n"]) <= 2 else (0.36 if int(bb["n"]) == 3 else 0.35)  # 单挑人物约占画面高1/3+
		want_z = 1.78 / frac / (2.0 * tan(deg_to_rad(15.0)))
		# 横向包围盒兜底：所有人完整可见留边
		want_z = maxf(want_z, (float(bb["span"]) + 2.2) / (2.0 * tan(deg_to_rad(15.0)) * 2.335))
		# P2-1D 电影运镜: 决策略拉开看清牌面, 交锋推近人物(平滑由 battle_cam_z 插值)
		want_z *= 1.02 if group_battle.window_open else 0.94
	if absf(want_x - battle_cam_x) < 0.06:
		want_x = battle_cam_x  # 中心死区: 小步进退/击退不拽镜头
	battle_cam_x = lerpf(battle_cam_x, want_x, 1.0 - exp(-dt_state * 2.4))
	battle_cam_z = lerpf(battle_cam_z, want_z, 1.0 - exp(-dt_state * 2.6))  # 推近真到位,不拖
	var cam_x := lerpf(hero_x, battle_cam_x, bc)
	if hero_level == 5:  # BAR 10m宽: 镜头轻跟随不跑出店面
		cam_x = clampf(hero_x, BAR_X + 3.9, BAR_X + 6.1)
	elif hero_level == 6:
		cam_x = clampf(hero_x, CLINIC_X + 4.1, CLINIC_X + 6.3)
	elif hero_level == 7:
		cam_x = clampf(hero_x, CLINIC_B_X + 4.4, CLINIC_B_X + 7.6)
	elif hero_level == 8:
		cam_x = clampf(hero_x, ALI_X + 3.9, ALI_X + 5.7)
	elif hero_level == 10:
		cam_x = ALI_S_X + 2.25
	elif hero_level == 9:
		cam_x = clampf(hero_x, REP_X + 3.6, REP_X + 5.0)
	elif hero_level == 11:
		cam_x = REP_W_X + 2.5
	if far_root:  # 远景慢视差：跟随系数0.30 + z=-34 距离，约中景1/3速度
		far_root.position.x = 16.6 + (cam_x - 15.0) * 0.30
		var tcyc := fmod(t, 72.0)
		far_train.position.x = -52.0 + tcyc * 2.2  # 列车光带缓慢通过
		far_train.visible = tcyc < 58.0
	if old_cam:
		cam.position = Vector3(cam_x, 1.95, 22.0)
		cam.look_at(Vector3(cam_x, 2.70, 0.0), Vector3.UP)
	else:
		# 摄影机：高2.224m / 俯拍2.5°锁定（Hao 18:25）/ FOV30，仅随楼层平移
		# 公寓室内机位：降低拉近（高2.55m/z11.5/看向1.25m），FOV不变
		var base_h := CAM_H
		if pitch_override >= 0.0:
			base_h = CAM_LOOK_Y + CAM_Z * tan(deg_to_rad(pitch_override))
		var tf_target := clampf((hero_x - APT_X - 15.1) / 2.6, 0.0, 1.0) \
			if hero_level == 3 else 0.0
		terrace_factor = tf_target if shot_name != "" \
			else lerpf(terrace_factor, tf_target, 0.06)
		var tf := terrace_factor * indoor_factor
		var ev_target := 1.0 if opening and opening_phase in [12, 13, 14, 21, 22] else 0.0
		cam_event = lerpf(cam_event, ev_target, 0.045)
		var ch := lerpf(lerpf(base_h, 2.55, indoor_factor), 3.6, tf)
		var cz := lerpf(lerpf(CAM_Z, 11.5, indoor_factor), 14.5, tf)
		if hero_level == 5:
			cz = 9.4
		elif hero_level in [6, 7, 8, 9]:
			cz = 9.6
		elif hero_level in [10, 11]:
			cz = 8.6
		var ly := lerpf(lerpf(CAM_LOOK_Y, 1.25, indoor_factor), -0.7, tf)
		if furn_top_view:  # 家具编辑俯视: 地面/墙面深度明确
			ch = 9.5
			cz = 2.2
			ly = -2.6
		if ruin_section:  # 四层剖面: 拉远同框28m宽x四层, 不压暗
			cz = 37.0
			ch = 1.8
			ly = 0.0
		# 战斗机位：略低、看向人物腰胸，商铺退到上沿背景
		ch = lerpf(ch, 1.62, bc)
		cz = lerpf(cz, battle_cam_z, bc)
		ly = lerpf(ly, 0.92, bc)  # 人物抬进画面中带, 脚不被决策栏吃掉
		# 事件推近：看壁画/扫射段镜头缓推，人物读形（游戏内镜头，非视频）
		ch = lerpf(ch, 2.72, cam_event)
		cz = lerpf(cz, 11.6, cam_event)
		ly = lerpf(ly, 0.95, cam_event)
		var shake := Vector3(sin(t * 23.0), cos(t * 19.0), 0.0) * 0.045 * cam_shake  # 低频震, 高频61Hz在低帧率下混叠成频闪
		cam.position = Vector3(cam_x, cam_floor + ch, cz) + shake
		cam.look_at(Vector3(cam_x, cam_floor + ly, 0.0) + shake, Vector3.UP)
	# v15 双指/滚轮缩放：改 FOV（限幅1.0-2.4，平滑，松手保持），
	# 主/前景/反射三相机同步，2.5°俯角与构图不变，UI 不缩放。
	zoom_cur = lerpf(zoom_cur, zoom_target, 0.18)
	var fov_now := 30.0 / zoom_cur
	cam.fov = fov_now
	fg_cam.fov = fov_now
	refl_cam.fov = fov_now
	# 构图上移一点点：frustum 偏移裁掉更多底部路面（室内渐退为0）
	var fo := Vector2(0.0, lerpf(0.055 * (1.0 - indoor_factor), 0.045, bc))
	if fg_rect_ref:
		fg_rect_ref.visible = not pano and battle_cam < 0.5  # 前景车/栏杆不挡主体
	if battle_vignette:
		battle_vignette.visible = battle_cam > 0.01
		(battle_vignette.material as ShaderMaterial).set_shader_parameter(
			"strength", battle_cam * 0.52)
	cam.frustum_offset = fo
	fg_cam.frustum_offset = fo
	refl_cam.frustum_offset = fo
	fg_cam.global_transform = cam.global_transform
	# 镜像相机（关于 y=0 平面反射，右向量取反保持行列式为正）
	var b := cam.global_transform.basis
	var r := Vector3(-b.x.x, b.x.y, -b.x.z)
	var u := Vector3(b.y.x, -b.y.y, b.y.z)
	var bk := Vector3(b.z.x, -b.z.y, b.z.z)
	refl_cam.global_transform = Transform3D(Basis(r, u, bk),
		Vector3(cam.position.x, -cam.position.y, cam.position.z))
	var vp: Projection = refl_cam.get_camera_projection() * \
		Projection(refl_cam.global_transform.affine_inverse())
	ground_mat.set_shader_parameter("refl_vp", vp)
	ground_mat.set_shader_parameter("cam_pos", cam.position)
	for di in apt_dots.size():
		var dd: Dictionary = apt_dots[di]
		var done_a := _apt_dot_done(di)
		if done_a:
			if armed_apt == di: armed_apt = -1
			if pending_apt == di: pending_apt = -1
		var keep_a := not done_a and (armed_apt == di or pending_apt == di)
		var fade_a := _dot_fade(absf(hero_x - float(dd["stand"])), keep_a)
		# v25 白色涟漪点慢闪（周期约2.9秒）；同物件黄感叹号在场时白涟漪点让位
		var orange_on := story_dead and String(dd.get("orange_id", "")) != "" \
			and not _p13_dot_done(String(dd["orange_id"]))
		var a_arm := armed_apt == di
		var pulse := ((0.82 + 0.18 * sin(t * 9.0)) if a_arm else \
			0.72 + 0.26 * sin(t * 2.2 + float(di) * 0.7)) * fade_a
		_outline_alpha(dd, pulse,
			Color(0.45, 0.95, 1.0) if a_arm else Color.TRANSPARENT)
		# 安全屋设施小圆点慢扩散提示(Hao 2026-12-25恢复): 普通靠近2m内显,
		# 任务黄点在场时让位(重合只启用任务点), 处理完撤点
		_outline_visible(dd, hero_level == 3 and not done_a and not orange_on \
			and fade_a > 0.02 and not battle_active and not opening and act_kind == "")
	for di in click_dots.size():
		var cd: Dictionary = click_dots[di]
		var armed := armed_dot == String(cd["id"])
		var keep_c := armed or pending_dot == String(cd["id"])
		var cdist2 := absf(hero_x - float(cd["stand"]))
		if int(cd["level"]) == 5:
			cdist2 = Vector2(hero_x, hero_bar_z).distance_to(
				Vector2(float(cd["stand"]), float(cd.get("stand_z", 0.85))))
		elif int(cd["level"]) in [8, 10]:
			cdist2 = Vector2(hero_x, hero_ali_z).distance_to(
				Vector2(float(cd["stand"]), float(cd.get("stand_z", 0.85))))
		elif int(cd["level"]) in [6, 7]:
			cdist2 = Vector2(hero_x, hero_clinic_z).distance_to(
				Vector2(float(cd["stand"]), float(cd.get("stand_z", 0.85))))
		elif int(cd["level"]) in [9, 11]:
			cdist2 = Vector2(hero_x, hero_rep_z).distance_to(
				Vector2(float(cd["stand"]), float(cd.get("stand_z", 0.85))))
		var quest_c := _dot_is_quest(String(cd["id"]))
		var fade_c := _dot_fade(cdist2, keep_c or quest_c)
		var outdoor_c := _is_outdoor_level(int(cd["level"]))
		var pulse2 := ((0.82 + 0.18 * sin(t * 9.0)) if armed else \
			(0.95 if outdoor_c else 0.85 + 0.15 * sin(t * 2.2 \
			+ float(di) * 0.7))) * fade_c
		var base_col := Color(1.0, 0.88, 0.25) if quest_c else Color(1, 1, 1)
		if armed and not quest_c:
			base_col = Color(0.45, 0.95, 1.0)  # 高亮青色
		base_col.a = pulse2
		_mark_set_color(cd["mat"], base_col, t)
		var cnode := cd["node"] as MeshInstance3D
		cnode.position = Vector3((cd["pos"] as Vector3).x,
			(cd["pos"] as Vector3).y + (0.22 if outdoor_c else \
				sin(t * 2.2 + float(di) * 0.7) * 0.035),
			(cd["pos"] as Vector3).z + 1.6)  # 室内浮动/户外涟漪扩散; 前移免被招牌吃掉
		cnode.scale = Vector3.ONE * (1.75 if armed else 1.0)
		var dot_ok := not battle_active  # 战斗中街道/场景白点全藏(原仅battle/office_in判了)
		if String(cd["id"]) == "battle":
			dot_ok = story_dead and p14_stage >= 5 and not battle_done \
				and not battle_active
		if String(cd["id"]) == "office_in":
			dot_ok = story_dead and p14_stage >= 5 and battle_done and not battle_active
		if not _dot_floor_ok(cd):
			dot_ok = false
		if String(cd["action"]) == "ext_ruin_loot" and _ext()["ruin_looted"].has(
				"%d_%d" % [_ext_day(), int(cd["arg"])]):
			dot_ok = false  # 搜刮完撤点
		if String(cd["id"]).begins_with("ext_ruin_en_") and \
				_ext()["ruin_cleared"].has(String(cd["id"]).trim_prefix("ext_ruin_en_")):
			dot_ok = false
		if String(cd["action"]) == "office_loot" and office_loot.has(String(cd["id"])):
			dot_ok = false  # 搜刮完撤点(v24规则)
		if String(cd["id"]) == "office_shortcut_unlock" and office_shortcut:
			dot_ok = false
		(cd["node"] as MeshInstance3D).visible = not pano and dot_ok \
			and int(cd["level"]) == hero_level and fade_c > 0.02 \
			and (quest_c or _dot_is_key(String(cd["id"])) or armed)
	_stick_highlight()
	_update_npc_dots(t)
	_update_stick_ui()
	var nearest_clue := 999.0
	var nearest_dir := 0
	_sync_pickup_nodes()
	for pd in p13_dots:
		var done := _p13_dot_done(String(pd["id"]))
		if done:
			if p13_armed == String(pd["id"]): p13_armed = ""
			if p13_pending == String(pd["id"]): p13_pending = ""
		var parmed := not done and p13_armed == String(pd["id"])
		var keep_p := parmed or (not done and p13_pending == String(pd["id"]))
		var cdist := absf(hero_x - float(pd["stand"]))
		var fade_p := _dot_fade(cdist, true)  # 线索=任务类, 黄标无距离限制
		# v25 黄色感叹号慢闪，与白涟漪点区分；处理完消失（v24规则）
		var pp := ((0.82 + 0.18 * sin(t * 9.0)) if parmed else \
			0.82 + 0.18 * sin(t * 2.2)) * fade_p
		_outline_alpha(pd, pp,
			Color(1.0, 0.9, 0.3) if parmed else Color.TRANSPARENT)
		for onode in pd.get("outlines", []):
			(onode as Node3D).scale = Vector3.ONE * (1.45 if parmed else 1.0)
		_outline_visible(pd, story_dead and hero_level == 3 and not done \
			and act_kind == "" and not battle_active and fade_p > 0.02)
		if story_dead and not done and cdist < nearest_clue:
			nearest_clue = cdist
			nearest_dir = 1 if float(pd["stand"]) > hero_x else -1
	if clue_hint_label:
		# 找不到线索时的弱提示：方向+距离，不占画面、不剧透内容
		if story_dead and hero_level == 3 and not exam_active \
				and not battle_active and nearest_clue < 900.0:
			clue_hint_label.visible = true
			if nearest_clue > 3.4:
				clue_hint_label.text = "◇ 线索在%s · 约 %.0f 米" % \
					["东边 →" if nearest_dir > 0 else "← 西边", nearest_clue]
			elif p13_armed != "":
				clue_hint_label.text = "◇ 再点黄色圆点查看"
			else:
				clue_hint_label.text = "◇ 黄色圆点是线索 · 走近点物件"
		else:
			clue_hint_label.visible = false
	if hero_blood_spr:
		hero_blood_spr.visible = hero_wounded and not p14_bandaged and hero_custom == "" and hero.visible
		if hero_blood_spr.visible and hero.texture:
			var bname := hero.texture.resource_path.get_file().trim_suffix(".png")
			hero_blood_spr.texture = _hero_blood_texture(bname)
			hero_blood_spr.pixel_size = hero.pixel_size
			hero_blood_spr.offset = hero.offset
		hero_blood_spr.position = hero.position + Vector3(0, 0, 0.04)
		hero_blood_spr.flip_h = hero.flip_h
	if hero_wounded and not p14_bandaged and hero_level == 3 and not opening \
			and absf(hero_x - blood_trail_x) > 0.8:
		blood_trail_x = hero_x  # 带伤行走滴血留痕
		_floor_decal(damage_root, "blood-pool", hero_x - APT_X, 0.9,
			Vector2(0.34, 0.20), sin(t * 7.0) * 0.6, 0.048)
	if woman_outlines.size() > 0:
		var fade_w := _dot_fade(absf(hero_x - (woman_x - 0.78)), woman_armed)
		var wp := (0.88 if woman_armed else \
			0.72 + 0.26 * sin(t * 2.2)) * fade_w
		_sprite_outline_sync(woman_outlines, wp, false and hero_level == 3 \
			and opening_phase == 9 and not story_dead and fade_w > 0.02)
	# v25 尸体黄感叹号副本跟随映月帧（遗体处理后改描血迹，见 _outline_visible）
	for pd2 in p13_dots:
		if String(pd2["id"]) == "corpse":
			_sprite_outline_sync(pd2.get("sprite_outlines", []), 1.0, false, true)
	if click_marker and click_marker_t > 0.0:
		click_marker_t = maxf(click_marker_t - 0.016, 0.0)
		var mm := click_marker.material_override as StandardMaterial3D
		mm.albedo_color.a = click_marker_t / 0.6 * 0.9
		click_marker.scale = Vector3.ONE * (1.6 - click_marker_t)
		click_marker.visible = click_marker_t > 0.0 and not battle_active
	var indoor_target := 1.0 if hero_level in [3, 4, 5, 6, 7, 8, 9, 10, 11, 12] else 0.0
	indoor_factor = lerpf(indoor_factor, indoor_target, 0.16)
	_apply_indoor_transition()
	_update_audio_mix(0.016)
	_apply_all_char_lighting(t)  # 全角色统一光影(位置/帧已更新后)
	_update_dlg_bubble(t)  # 对话气泡跟随发言人(相机已定位)

func _process(delta: float) -> void:
	if p3demo:
		p3_node.process_demo(delta)
	elif shot_name != "":
		shot_frame += 1
		_set_state(fixed_t)
		if shot_name.begins_with("char-") and shot_frame == 8:
			story_dead = true; p14_stage = 5; p14_money = 86
			p14_weapon_tier = 1; p14_armor_tier = 1; p14_weapon_dur = 38.0
			p14_stam_boost = 20.0; p14_bandaged = true
			p14_inv["bandage"] = 2; p14_inv["redbull"] = 1; p14_inv["meal"] = 1
			p14_jobs_done["job_bar_wash@0"] = true
			_update_p14_hud()
			if shot_name == "char-evidence":
				# 证据图标验收截图: 只置测试状态展示已获得既有证据, 不写存档
				clues_examined["token"] = true
				if office_node:
					office_node.keycard = true
					for ek in ["manifest", "office_inv_cargo", "office_inv_personnel",
							"office_inv_cold", "office_inv_research", "office_inv_mgmt",
							"office_inv_archive"]:
						office_node.evidence[ek] = true
				char_page = 2
				char_panel.visible = true; _refresh_char_card()
			elif shot_name != "char-street":
				char_page = int(shot_name.trim_prefix("char-p"))
				char_panel.visible = true; _refresh_char_card()
		if shot_name.begins_with("clinic-") and shot_frame == 8:
			story_dead = true; hero_clinic_z = 0.95
			if clinic_guests and hero_level == 6:
				clinic_guests.populate_instant()
			_apply_level_visibility(); _update_doctor(0.016)
		if shot_name.begins_with("ali-") and shot_frame == 8:
			story_dead = true; hero_ali_z = 0.95
			if ali_guests and hero_level == 8:
				ali_guests.populate_instant()
			_apply_level_visibility(); _update_lin(0.016)
		if shot_name.begins_with("rep-") and shot_frame == 8:
			story_dead = true; hero_rep_z = 0.95
			if rep_guests and hero_level == 9:
				rep_guests.populate_instant()
			_apply_level_visibility(); _update_zhou(0.016)
		if shot_name.begins_with("mark-") and shot_frame == 8:
			story_dead = true; p14_called = true; p14_met_may = false
			p14_stage = 5; battle_done = false
			if shot_name == "mark-hl-bar":
				armed_dot = "bar_b03"
			if shot_name in ["mark-bar", "mark-hl-bar"]:
				hero_x = BAR_X + 4.95; hero_bar_z = 1.22
				if bar_guests: bar_guests.populate_instant()
			_apply_level_visibility()
		if shot_name.begins_with("office-") and shot_frame == 8:
			story_dead = true; p14_stage = 5; battle_done = true
			_apply_level_visibility()
			for i in 24:
				_office_tick(0.016)
		if shot_name == "stick-street" and shot_frame == 8:
			story_dead = true; control_mode = "stick"; joy_vec = Vector2(0.8, 0)
			hero_x = 20.0; _apply_level_visibility(); _update_stick_ui()
		if shot_name == "guest-bubble" and shot_frame == 8:
			story_dead = true; p14_met_may = true; p14_clock = 21 * 60
			hero_x = BAR_X + 4.7; hero_bar_z = 0.95
			if bar_guests:
				bar_guests.populate_instant()
				if not bar_guests.guests.is_empty():
					bar_guests.force_bubble(bar_guests.guests[0], "这雨下得没完。", 9.0)
			_apply_level_visibility()
		if shot_name == "chatter-bubble" and shot_frame == 8:
			story_dead = true; p14_stage = 5; hero_level = 0; hero_x = 2.0
			if dlg_panel: dlg_panel.visible = false
			exam_active = false
			var spk: Array = []
			for ag in life_agents:
				if spk.size() < 2:
					(ag["spr"] as Sprite3D).position.x = 1.4 + spk.size() * 1.2
					(ag["spr"] as Sprite3D).visible = true
					spk.append(ag)
			_chatter_force("s04", spk)
			_chatter_tick(0.016)
			_apply_level_visibility()
		if shot_name == "chatter-edge" and shot_frame == 8:
			story_dead = true; p14_stage = 5; hero_level = 0; hero_x = 4.6
			if dlg_panel: dlg_panel.visible = false
			exam_active = false
			var spk2: Array = []
			for ag2 in life_agents:
				if spk2.size() < 2:
					(ag2["spr"] as Sprite3D).position.x = 7.6 + spk2.size() * 0.9
					(ag2["spr"] as Sprite3D).visible = true
					spk2.append(ag2)
			_chatter_force("s04", spk2)
			_chatter_tick(0.016)
			_apply_level_visibility()
		if shot_name == "apt-dine" and shot_frame == 8:
			story_dead = false; hero_level = 3; indoor_factor = 1.0
			apt_shot = _dine_seat_west().x - APT_X; hero_x = _dine_seat_west().x; hero_dir = 1  # apt_shot每帧覆写hero_x, 须与坐位锚点同值
			hero_custom = "hero-eat2-1"; hero_custom_z = _dine_seat_west().z
			woman_x = _dine_seat_east().x; woman_z = _dine_seat_east().z; woman_flip = false
			woman_frame = "woman-eat-1"; woman.visible = true
			if dlg_panel: dlg_panel.visible = false
			exam_active = false
			_apply_level_visibility()
		if shot_name == "bag-durability" and shot_frame == 8:
			story_dead = true; p14_weapon_dur = 38.0; p14_money = 86
			_update_p14_hud(); bag_panel.visible = true; _refresh_bag()
		if shot_name.begins_with("ext-") and shot_frame == 8:
			story_dead = true; p14_stage = 5; battle_done = true
			if shot_name == "ext-npc-patrol":
				shot_level = 0; hero_fixed = 22.6; hero_level = 0; hero_x = 22.6
			elif shot_name == "ext-npc-civil":
				shot_level = 0; hero_fixed = -19.2; hero_level = 0; hero_x = -19.2
			elif shot_name == "ext-npc-civil2":
				shot_level = 0; hero_fixed = 12.6; hero_level = 0; hero_x = 12.6
			elif shot_name == "ext-ruin-section":
				_ruin_ensure_day()
				shot_level = 12; hero_fixed = RUIN_X + 14.0
				hero_level = 12; ruin_floor = 1; ruin_section = true
				hero_x = RUIN_X + 14.0
				hero_floor = 3.4; cam_floor = 3.4
				indoor_factor = 1.0; ruin_root.visible = true
				p14_clock = _ext_day() * 1440 + 10 * 60
				for rl in ruin_lights:
					(rl[0] as OmniLight3D).light_energy = float(rl[1]) * 3.2
				_ruin_apply_dim()
			elif shot_name.begins_with("ext-ruin"):
				_ruin_ensure_day()
				shot_level = 12; hero_fixed = RUIN_X + 13.0
				hero_level = 12
				ruin_floor = int(shot_name.trim_prefix("ext-ruin"))
				hero_x = RUIN_X + 13.0
				hero_floor = float(RUIN_FLOOR_Y[ruin_floor]); cam_floor = hero_floor
				indoor_factor = 1.0; ruin_root.visible = true
			elif shot_name == "ext-tv":
				shot_level = 3; apt_shot = 8.2
				hero_level = 3; hero_x = APT_X + 8.2; indoor_factor = 1.0
				p14_clock = _ext_day() * 1440 + 8 * 60
				_ext_watch_tv()
			_ext_tick(0.016)
			_apply_level_visibility()
		if shot_name.begins_with("facade-") and shot_frame == 8:
			# 上层立面同机位验收: 煎饼摊上方/诊所上方, 带肩伤血迹近景
			story_dead = true; p14_stage = 5; hero_level = 0
			hero_wounded = true; p14_bandaged = false; hero_custom = ""
			shot_level = 0
			hero_fixed = -6.3 if shot_name == "facade-jianbing" else 1.9
			hero_x = hero_fixed
			if dlg_panel: dlg_panel.visible = false
			exam_active = false
			_apply_level_visibility()
		if shot_name == "pickup-gone" and shot_frame == 8:
			story_dead = true; hero_level = 3; apt_shot = 10.9; hero_x = APT_X + 10.9
			indoor_factor = 1.0
			clues_examined["token"] = true
			_sync_pickup_nodes()
			_apply_damage()
			_apply_level_visibility()
		if shot_name == "apt-dots" and shot_frame == 8:
			story_dead = true; hero_level = 3; apt_shot = 5.4; hero_x = APT_X + 5.4
			indoor_factor = 1.0
			if dlg_panel: dlg_panel.visible = false
			exam_active = false
			_apply_damage()
			_apply_level_visibility()
		if shot_name == "furn-entry" and shot_frame == 8:
			story_dead = true; hero_level = 3; apt_shot = 5.4; hero_x = APT_X + 5.4
			indoor_factor = 1.0
			if dlg_panel: dlg_panel.visible = false
			exam_active = false
			_apply_level_visibility()
			_furn_editor_toggle(true)
		if shot_frame == 16:
			get_viewport().get_texture().get_image().save_png("res://" + shot_name + ".png")
			DirAccess.make_dir_recursive_absolute("res://capture")
			fg_vp_ref.get_texture().get_image().save_png("res://capture/fg_" + shot_name + ".png")
		if shot_frame > 18:
			get_tree().quit()
	elif city_demo != "":
		demo_frame += 1
		_set_state(demo_frame / 10.0)
		if demo_frame >= 6:
			DirAccess.make_dir_recursive_absolute("res://capture")
			get_viewport().get_texture().get_image().save_png(
				"res://capture/city%s_%03d.png" % [city_demo, demo_frame - 5])
		var total := 405 if city_demo == "day" else 345
		if demo_frame > total:
			print("CITYDEMO DONE ", city_demo, " clock=", p14_clock,
				" wet=", ground_wet, " rain_f=", wx_rain_f)
			get_tree().quit()
	elif raindemo:
		demo_frame += 1
		if demo_frame == 1:
			opening = false
			hero_level = 0
			_wx_set("rain", true)
			p14_clock = 21 * 60 + 30
			_unlock_audio()
			_apply_level_visibility()
		_set_state(AMBIENT_T0 + demo_frame / 30.0)
		_update_audio_mix(delta)
		if demo_frame > 31 * 30:
			get_tree().quit()
	elif camdemo:
		demo_frame += 1
		var tt := demo_frame / 10.0
		_set_state(tt)
		if demo_frame >= 6 and demo_frame <= 55:
			var img := get_viewport().get_texture().get_image()
			DirAccess.make_dir_recursive_absolute("res://capture")
			img.save_png("res://capture/camframe_%03d.png" % (demo_frame - 5))
			if demo_frame == 11:
				img.save_png("res://cam1.png")
			if demo_frame == 30:
				img.save_png("res://cam2.png")
				fg_vp_ref.get_texture().get_image().save_png("res://capture/fg_cam2.png")
			if demo_frame == 50:
				img.save_png("res://cam3.png")
		if demo_frame > 56:
			get_tree().quit()
	elif demo:
		demo_frame += 1
		_set_state(demo_frame / 10.0)
		if demo_frame >= 6 and demo_frame <= 155:
			var img := get_viewport().get_texture().get_image()
			DirAccess.make_dir_recursive_absolute("res://capture")
			img.save_png("res://capture/frame_%03d.png" % (demo_frame - 5))
			if demo_frame == 81:
				img.save_png("res://preview.png")
				fg_vp_ref.get_texture().get_image().save_png("res://capture/debug_fg.png")
				refl_vp_ref.get_texture().get_image().save_png("res://capture/debug_refl.png")
		if demo_frame > 156:
			get_tree().quit()
	elif fgdemo:
		demo_frame += 1
		_set_state(demo_frame / 10.0)
		if demo_frame >= 6 and demo_frame <= 55:
			DirAccess.make_dir_recursive_absolute("res://capture")
			get_viewport().get_texture().get_image().save_png(
				"res://capture/fgframe_%03d.png" % (demo_frame - 5))
		if demo_frame > 56:
			get_tree().quit()
	elif ambientdemo:
		demo_frame += 1
		_set_state(AMBIENT_T0 + demo_frame / 10.0)
		if demo_frame >= 6 and demo_frame <= 205:
			DirAccess.make_dir_recursive_absolute("res://capture")
			get_viewport().get_texture().get_image().save_png(
				"res://capture/ambframe_%03d.png" % (demo_frame - 5))
		if demo_frame > 206:
			get_tree().quit()
	elif trafficdemo:
		demo_frame += 1
		_set_state(TRAFFIC_T0 + demo_frame / 10.0)
		if demo_frame >= 6 and demo_frame <= 125:
			DirAccess.make_dir_recursive_absolute("res://capture")
			get_viewport().get_texture().get_image().save_png(
				"res://capture/trframe_%03d.png" % (demo_frame - 5))
		if demo_frame > 126:
			get_tree().quit()
	elif skylinedemo:
		demo_frame += 1
		_set_state(SKYLINE_T0 + demo_frame / 10.0)
		if demo_frame >= 6 and demo_frame <= 165:
			DirAccess.make_dir_recursive_absolute("res://capture")
			get_viewport().get_texture().get_image().save_png(
				"res://capture/skyframe_%03d.png" % (demo_frame - 5))
		if demo_frame > 166:
			get_tree().quit()
	elif apttest:
		_run_apttest()
	elif lifedemo:
		_run_lifedemo()
	elif aptdemo:
		_run_aptdemo()
	elif safedemo or alleydemo:
		_run_scripted_demo()
	elif looptest:
		_run_looptest()
	elif clicktest:
		_run_clicktest()
	elif clickdemo:
		_run_clickdemo()
	elif p14test:
		_run_p14test()
	elif p14demo:
		_run_p14demo(delta)
	elif v22demo:
		_run_v22demo()
	elif v23demo:
		_run_v23demo()
	elif v24demo:
		_run_v24demo()
	elif v25demo:
		_run_v25demo()
	elif p2fixtest:
		_run_p2fixtest()
	elif grouptest or battletest:
		_run_grouptest()
	elif battlevisualdemo:
		_run_battlevisualdemo(delta)
	elif bartest:
		_run_bartest()
	elif clinictest:
		_run_clinictest()
	elif alitest:
		_run_alitest()
	elif reptest:
		_run_reptest()
	elif clinicdemo:
		_run_clinicdemo(delta)
	elif markdemo:
		_run_markdemo(delta)
	elif bubbledemo:
		_run_bubbledemo(delta)
	elif npcdemo:
		_run_npcdemo(delta)
	elif bardemo:
		_run_bardemo(delta)
	elif officetest:
		_run_officetest()
	elif c2demo:
		if office_node:
			office_node.run_c2_demo(delta)
	elif officestairdemo:
		if office_node:
			office_node.run_stair_demo(delta)
	elif officedemo:
		_run_officedemo(delta)
	elif statusdemo:
		_run_statusdemo(delta)
	elif chartest:
		_run_chartest()
	elif growtest:
		_run_growtest()
	elif cardtest:
		_run_cardtest()
	elif geardemo:
		_run_geardemo(delta)
	elif battlecamdemo:
		_run_battlecamdemo(delta)
	elif flowdemo:
		_run_flowdemo(delta)
	elif c2framedemo:
		_run_c2framedemo(delta)
	elif carddemo:
		_run_carddemo(delta)
	elif scavdemo:
		_run_scavdemo(delta)
	elif bossdemo:
		_run_bossdemo(delta)
	elif dodgedemo:
		_run_dodgedemo(delta)
	elif fourcmdemo:
		_run_fourcmdemo(delta)
	elif p21ddemo:
		_run_p21ddemo(delta)
	elif weatherdemo:
		_run_weatherdemo(delta)
	elif stancedemo:
		_run_stancedemo(delta)
	elif guarddemo:
		_run_guarddemo(delta)
	elif p2demo:
		_run_p2demo(delta)
	elif gauntletdemo:
		_run_gauntletdemo(delta)
	elif groupdemo or battledemo:
		_run_groupdemo(delta)
	elif interactdemo:
		_run_interactdemo(delta)
	elif rundemo:
		_run_rundemo(delta)
	elif ext_test:
		_run_exttest()
	elif npc6demo:
		_run_npc6demo(delta)
	elif ruindemo:
		_run_ruindemo(delta)
	elif chatterdemo:
		_run_chatterdemo(delta)
	elif furntest:
		_run_furntest()
	elif furndemo:
		_run_furndemo(delta)
	elif chattertest:
		_run_chattertest()
	elif extdemo:
		_run_extdemo(delta)
	elif audiotest:
		_run_audiotest()
	elif openingtest:
		_run_openingtest()
	elif v15demo:
		_run_v15demo()
	elif openingwalkdemo:
		_run_openingwalkdemo()
	elif openingdemo:
		_run_openingdemo()
	elif stairdemo:
		# 廢樓楼梯上下行验证：街道->进门上楼->二层->下楼回街道
		demo_frame += 1
		if demo_frame == 1:
			hero_level = 0
			hero_x = 25.5
			hero_zoff = 0.0
			_apply_level_visibility()
		var sdir := 1.0 if demo_frame < 95 else -1.0
		_move_hero(sdir * delta * 2.3)
		cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
		_set_state(t_now + delta)
		if demo_frame >= 6 and demo_frame % 2 == 0:
			DirAccess.make_dir_recursive_absolute("res://capture")
			get_viewport().get_texture().get_image().save_png(
				"res://capture/stairframe_%03d.png" % (demo_frame / 2))
		if demo_frame == 34:
			get_viewport().get_texture().get_image().save_png("res://stairs-v4.png")
		if demo_frame > 190:
			print("STAIRDEMO DONE x=", hero_x, " level=", hero_level,
				" floor=", hero_floor)
			get_tree().quit()
	elif loopdemo:
		loop_frame += 1
		if loop_frame == 1:
			hero_level = 0
			hero_x = -27.0
			hero_zoff = 0.0
			_apply_level_visibility()
		var dir := 1.0 if hero_level < 2 else -1.0
		if hero_level == 2 and not door_open and hero_x < -36.5:
			_open_door()
		_move_hero(dir * delta * 13.0)
		cam_floor = hero_floor
		_set_state(t_now + delta)
		if loop_frame % 2 == 0:
			DirAccess.make_dir_recursive_absolute("res://capture")
			get_viewport().get_texture().get_image().save_png(
				"res://capture/loopframe_%03d.png" % (loop_frame / 2))
		if hero_level == 0 and loop_frame > 60 and abs(hero_x - MANHOLE_X) < 0.2:
			print("LOOPDEMO DONE frames=", loop_frame)
			get_tree().quit()
		if loop_frame > 2400:
			print("LOOPDEMO TIMEOUT x=", hero_x, " level=", hero_level)
			get_tree().quit()
	else:
		_bt_street_update()
		if battle_active:
			_update_battle(delta)
			cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
			_set_state(t_now + delta)
			return
		if opening:
			_update_opening(delta)
			cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
			_set_state(t_now + delta)
			return
		_update_action(delta)
		_office_tick(delta)
		_ext_tick(delta)
		_p14_tick(delta)
		if exam_active and _open_lines_tick(delta, 3.2):
			exam_active = false
			if pending_choice != "":
				_show_choices()
		if dlg_t > 0.0 and not exam_active:
			dlg_t -= delta
			if dlg_t <= 0.0 and dlg_panel:
				dlg_panel.visible = false
				if dlg_hint:
					dlg_hint.visible = false
				if caption_label:
					caption_label.visible = true
		if woman_talk_t > 0.0:
			woman_talk_t -= delta
			woman_frame = "woman-sitface-%d" % (1 + int(t_now * 3.0) % 2)
			if woman_talk_t <= 0.0:
				woman_frame = "woman-sitface-0"
		var move := 0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			move -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			move += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or touch_z < 0.0:
			_move_hero_z(-delta * 2.0)
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or touch_z > 0.0:
			_move_hero_z(delta * 2.0)
		if touch_move != 0.0:
			move = touch_move
		if control_mode == "stick" and joy_vec != Vector2.ZERO:
			move = joy_vec.x
			if absf(joy_vec.y) > 0.18:
				_move_hero_z(joy_vec.y * delta * 2.0)
		if hero_seated and (move != 0.0 or nav_has):
			_start_stand()
		if hero_stand_t > 0.0:
			hero_stand_t -= delta
			var k := clampf(1.0 - hero_stand_t / 0.55, 0.0, 1.0)
			hero_custom_y = 0.10 * (1.0 - k)
			hero_custom_z = lerpf(-1.08, 0.9, k * k)
			if hero_stand_t <= 0.0:
				hero_seated = false
				hero_custom = ""
				hero_custom_z = -999.0
				hero_custom_y = 0.0
				hero.shaded = true  # 常驻规矩: shaded+环境光+单边轮廓
		elif move != 0.0:
			_cancel_nav()
			hero_running = Input.is_key_pressed(KEY_SHIFT) or (control_mode == "stick" and joy_vec.length() > 0.92)
			_move_hero(move * delta * _hero_speed() * (1.9 if hero_running else 1.0))
		else:
			_nav_step(delta)
		if Input.is_key_pressed(KEY_E) or touch_e:
			touch_e = false
			_try_interact()
		if Input.is_key_pressed(KEY_R):
			door_open = false
			_apply_door()
			_save_door()
		cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
		_set_state(t_now + delta)

# ================= 美术标杆段（夜莺旅馆+相邻店铺，约14米） =================
func _mat_tex(n: String, rough := 0.85, metal := 0.0, uv := Vector3.ONE,
		tint := Color.WHITE) -> StandardMaterial3D:
	var m := mat_albedo(n, rough, metal)
	m.uv1_scale = uv
	m.albedo_color = tint
	return m

func _tube(parent: Node, pts: Array, r: float, material: Material) -> void:
	for i in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var seg := cyl(parent, (a + b) / 2.0, r, a.distance_to(b), material)
		seg.look_at_from_position((a + b) / 2.0, b, Vector3.UP)
		seg.rotate_object_local(Vector3.RIGHT, PI / 2)

func _catenary(parent: Node, a: Vector3, b: Vector3, sag: float, r: float,
		material: Material) -> void:
	var pts: Array = []
	for i in 13:
		var t := float(i) / 12.0
		var p := a.lerp(b, t)
		p.y -= sin(t * PI) * sag
		pts.append(p)
	_tube(parent, pts, r, material)

func _window_unit(parent: Node, x: float, y: float, z: float, w: float, h: float,
		lit: Color, energy: float, curtain: int, broken := false) -> void:
	var frame := mat_color(Color(0.16, 0.15, 0.14), 0.7, 0.2)
	var sill := _mat_tex("bench_concrete", 0.9, 0.0, Vector3(1, 0.3, 1))
	# 真实窗框几何：上下左右框 + 窗台 + 中棂
	box(parent, Vector3(x, y + h / 2, z), Vector3(w + 0.14, 0.10, 0.14), frame)
	box(parent, Vector3(x, y - h / 2 - 0.04, z + 0.05), Vector3(w + 0.24, 0.09, 0.26), sill)
	box(parent, Vector3(x - w / 2 - 0.03, y, z), Vector3(0.10, h, 0.14), frame)
	box(parent, Vector3(x + w / 2 + 0.03, y, z), Vector3(0.10, h, 0.14), frame)
	box(parent, Vector3(x, y, z + 0.01), Vector3(0.055, h, 0.08), frame)
	box(parent, Vector3(x, y + h * 0.18, z + 0.01), Vector3(w, 0.05, 0.08), frame)
	# 玻璃：低粗糙度、微自发光（室内光），非平面色块——内有帘/暗部层次
	var glass := StandardMaterial3D.new()
	glass.albedo_color = lit.darkened(0.55)
	glass.roughness = 0.12
	glass.metallic = 0.25
	if energy > 0.01:
		glass.emission_enabled = true
		glass.emission = lit
		glass.emission_energy_multiplier = energy
		residential_windows.append([glass, energy,
			fposmod(sin(x * 78.233 + y * 37.719) * 12543.21, 1.0), lit])
	quad(parent, Vector3(x, y, z - 0.05), Vector2(w, h), glass)
	if curtain != 0:
		var cm := _mat_tex("bench_cloth", 0.95, 0.0, Vector3(0.6, 1, 1),
			Color(0.62, 0.60, 0.58))
		var cw := w * (0.42 if curtain > 0 else 0.30)
		var cx := x + (w / 2 - cw / 2) * signf(curtain)
		var curt := box(parent, Vector3(cx, y, z - 0.015),
			Vector3(cw, h * 0.96, 0.03), cm)
		window_activity.append({"node": curt, "base_x": cx,
			"phase": fposmod(sin(x * 31.7 + y * 17.3) * 9876.5, 1.0)})
	if broken:
		var board := box(parent, Vector3(x, y - 0.1, z + 0.06),
			Vector3(w * 1.05, 0.16, 0.04), mat_color(Color(0.34, 0.26, 0.18), 0.9))
		board.rotation.z = deg_to_rad(14)

func _balcony(parent: Node, x: float, y: float, z: float, w: float) -> void:
	var conc := _mat_tex("bench_concrete", 0.9)
	var iron := _mat_tex("bench_rust", 0.55, 0.55, Vector3(1, 0.2, 1))
	box(parent, Vector3(x, y, z + 0.5), Vector3(w, 0.13, 1.05), conc)
	box(parent, Vector3(x, y + 0.86, z + 1.0), Vector3(w, 0.055, 0.055), iron)
	box(parent, Vector3(x, y + 0.45, z + 1.0), Vector3(w, 0.04, 0.04), iron)
	var n := int(w / 0.16)
	for i in n + 1:
		box(parent, Vector3(x - w / 2 + i * 0.16, y + 0.45, z + 1.0),
			Vector3(0.03, 0.85, 0.03), iron)
	for sx in [-1.0, 1.0]:
		box(parent, Vector3(x + sx * w / 2, y + 0.86, z + 0.5),
			Vector3(0.05, 0.05, 1.0), iron)
	# 阳台杂物：花盆/晾衣/纸箱
	cyl(parent, Vector3(x - w / 2 + 0.3, y + 0.2, z + 0.8), 0.14, 0.26,
		mat_color(Color(0.45, 0.26, 0.18), 0.9), L_WORLD, Vector3.ZERO, 0.17)
	var leaf := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.22; lm.height = 0.4
	lm.material = mat_color(Color(0.16, 0.30, 0.18), 0.95)
	leaf.mesh = lm
	leaf.position = Vector3(x - w / 2 + 0.3, y + 0.48, z + 0.8)
	parent.add_child(leaf)
	var laundry := quad(parent, Vector3(x + w / 2 - 0.45, y + 0.55, z + 0.97),
		Vector2(0.62, 0.7), _mat_tex("bench_cloth", 0.95, 0.0, Vector3(0.5, 0.7, 1),
		Color(0.55, 0.62, 0.70)))
	laundry.rotation.x = deg_to_rad(4)
	laundry_items.append({"node": laundry, "base_rot": 0.0,
		"phase": x * 0.7 + y})

func _shelf_goods(parent: Node, x: float, y: float, z: float, w: float, kind: int) -> void:
	var wood := mat_color(Color(0.30, 0.23, 0.17), 0.85)
	for lvl in 3:
		var sy := y + lvl * 0.52
		box(parent, Vector3(x, sy, z), Vector3(w, 0.05, 0.34), wood)
		var n := int(w / 0.24)
		for i in n:
			var gx := x - w / 2 + 0.14 + i * 0.24
			if kind == 0:  # 麵館：罐瓶碗碟
				var cols := [Color(0.62, 0.34, 0.18), Color(0.72, 0.62, 0.42),
					Color(0.36, 0.48, 0.36), Color(0.66, 0.66, 0.62)]
				cyl(parent, Vector3(gx, sy + 0.15, z), 0.075, 0.26,
					mat_color(cols[(i + lvl) % 4], 0.35))
				cyl(parent, Vector3(gx, sy + 0.30, z), 0.05, 0.05,
					mat_color(Color(0.5, 0.16, 0.12), 0.5))
			else:  # 電子維修：零件盒/小屏
				box(parent, Vector3(gx, sy + 0.13, z), Vector3(0.19, 0.22, 0.26),
					mat_color([Color(0.20, 0.24, 0.30), Color(0.34, 0.30, 0.24),
						Color(0.16, 0.30, 0.34)][(i + lvl) % 3], 0.7))
				if (i + lvl) % 3 == 0:
					var scr := mat_color(Color(0.04, 0.08, 0.10), 0.3)
					scr.emission_enabled = true
					scr.emission = Color(0.45, 0.85, 1.0)
					scr.emission_energy_multiplier = 0.55
					quad(parent, Vector3(gx, sy + 0.14, z + 0.14), Vector2(0.14, 0.11), scr)

func _hanging_lamp(parent: Node, pos: Vector3, color: Color, energy: float) -> void:
	cyl(parent, pos + Vector3(0, 0.35, 0), 0.012, 0.7, mat_color(Color(0.05, 0.05, 0.06), 0.7))
	cyl(parent, pos, 0.16, 0.16, _mat_tex("bench_rust", 0.5, 0.5), L_WORLD,
		Vector3.ZERO, 0.06)
	var bulb := mat_color(Color(0.2, 0.16, 0.1), 0.4)
	bulb.emission_enabled = true
	bulb.emission = color
	bulb.emission_energy_multiplier = 2.6
	var sph := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.07; sm.height = 0.14; sm.material = bulb
	sph.mesh = sm
	sph.position = pos + Vector3(0, -0.10, 0)
	parent.add_child(sph)
	omni(parent, pos + Vector3(0, -0.15, 0.25), color, energy, 6.5)

func _build_benchmark() -> void:
	var root := Node3D.new()
	root.name = "Benchmark"
	add_child(root)
	# UV按约2.2m一贴图平铺(旧1.6铺满5m墙, 水渍砖斑被拉成巨型黑条)
	var wall := _mat_tex("bench_wall", 0.92, 0.0, Vector3(2.2, 2.6, 1),
		Color(1.28, 1.24, 1.18))
	var wall2 := _mat_tex("bench_wall", 0.92, 0.0, Vector3(2.5, 2.9, 1),
		Color(1.05, 1.10, 1.18))
	var conc := _mat_tex("bench_concrete", 0.9)
	var rust := _mat_tex("bench_rust", 0.58, 0.5)
	var dark := mat_color(Color(0.07, 0.07, 0.09), 0.95)
	# 错层立面：左店凸出 / 旅馆退后 / 右店居中，地面层留凹门廊与橱窗洞口
	box(root, Vector3(-8.6, 5.95, -5.0), Vector3(4.8, 5.7, 1.3), wall)     # 左 y3.1..8.8 z前-4.35
	box(root, Vector3(-3.5, 6.25, -5.15), Vector3(5.4, 6.3, 1.4), wall2)   # 旅馆 y3.1..9.4 z前-4.45(须在立面贴图-4.6之前, 旧-4.75被贴图盖住窗框错位)
	box(root, Vector3(1.1, 5.5, -5.1), Vector3(3.8, 4.8, 1.3), wall)       # 右 y3.1..7.9 z前-4.45
	# 楼层腰线错层（每栋高度不同）
	for spec in [[-8.6, 4.95, -4.28, 4.95], [-8.6, 6.85, -4.28, 4.95],
			[-3.5, 5.25, -4.38, 5.55], [-3.5, 7.15, -4.38, 5.55],
			[1.1, 4.85, -4.38, 3.95], [1.1, 6.55, -4.38, 3.95]]:
		box(root, Vector3(spec[0], spec[1], spec[2]), Vector3(spec[3], 0.14, 0.22), conc)
	# 窗户：每层大小/亮暗/窗帘/破损各异，不重复
	var warm := Color(1.0, 0.72, 0.42)
	var cool := Color(0.62, 0.82, 0.95)
	_window_unit(root, -10.1, 4.05, -4.33, 0.95, 1.35, warm, 0.85, 1)
	_window_unit(root, -8.55, 4.0, -4.33, 0.75, 1.2, cool, 0.30, -1)
	_window_unit(root, -7.15, 4.1, -4.33, 1.05, 1.45, Color(0.1, 0.12, 0.16), 0.0, 0, true)
	_window_unit(root, -9.7, 5.95, -4.33, 0.8, 1.25, warm, 0.55, -1)
	_window_unit(root, -8.1, 5.9, -4.33, 1.1, 1.5, warm, 1.0, 1)
	_window_unit(root, -6.85, 6.0, -4.33, 0.7, 1.1, Color(0.12, 0.14, 0.18), 0.0, 0)
	_window_unit(root, -10.0, 7.8, -4.33, 0.9, 1.2, cool, 0.42, 1)
	_window_unit(root, -8.4, 7.85, -4.33, 0.75, 1.15, warm, 0.7, 0)
	_window_unit(root, -7.2, 7.75, -4.33, 0.95, 1.3, Color(0.1, 0.12, 0.15), 0.0, -1, true)
	_window_unit(root, -5.45, 4.25, -4.43, 0.85, 1.4, warm, 0.95, -1)
	_window_unit(root, -3.55, 4.3, -4.43, 1.0, 1.5, warm, 0.6, 1)
	_window_unit(root, -1.75, 4.2, -4.43, 0.8, 1.3, cool, 0.35, 0)
	_window_unit(root, -5.3, 6.15, -4.43, 0.95, 1.45, Color(0.11, 0.13, 0.17), 0.0, 1)
	_window_unit(root, -3.6, 6.2, -4.43, 0.85, 1.35, warm, 1.05, -1)
	_window_unit(root, -1.9, 6.1, -4.43, 1.05, 1.5, warm, 0.5, 1)
	_window_unit(root, -5.5, 8.1, -4.43, 0.8, 1.25, cool, 0.5, 0)
	_window_unit(root, -3.7, 8.15, -4.43, 0.95, 1.4, warm, 0.8, 1)
	_window_unit(root, -2.0, 8.05, -4.43, 0.75, 1.2, Color(0.1, 0.12, 0.16), 0.0, 0, true)
	_window_unit(root, 0.15, 4.0, -4.43, 0.85, 1.3, cool, 0.65, 1)
	_window_unit(root, 1.75, 3.95, -4.43, 0.95, 1.4, warm, 0.45, -1)
	_window_unit(root, 0.3, 5.75, -4.43, 1.0, 1.45, warm, 0.9, 0)
	_window_unit(root, 1.9, 5.8, -4.43, 0.8, 1.25, Color(0.11, 0.13, 0.17), 0.0, 1)
	_window_unit(root, 1.05, 7.25, -4.43, 1.15, 1.1, warm, 0.6, -1)
	_balcony(root, -4.55, 5.28, -4.45, 2.0)
	_balcony(root, -2.45, 7.18, -4.45, 1.8)
	_balcony(root, -8.9, 6.88, -4.35, 1.9)
	# 地面层柱墩与过梁（洞口之间）
	for px in [-11.0, -6.25, -0.85, 3.0]:
		box(root, Vector3(px, 1.55, -4.55), Vector3(0.42, 3.1, 0.9), wall)
	box(root, Vector3(-4.0, 3.02, -4.5), Vector3(14.2, 0.34, 1.0), conc)
	# 左店 麵館：凹橱窗内真实货架柜台吊灯
	box(root, Vector3(-8.6, 1.5, -5.85), Vector3(4.4, 3.0, 0.25),
		mat_color(Color(0.24, 0.18, 0.13), 0.95))
	box(root, Vector3(-10.75, 1.5, -5.1), Vector3(0.25, 3.0, 1.6), dark)
	box(root, Vector3(-6.45, 1.5, -5.1), Vector3(0.25, 3.0, 1.6), dark)
	_shelf_goods(root, -9.3, 1.15, -5.55, 2.2, 0)
	box(root, Vector3(-7.6, 0.62, -4.95), Vector3(1.9, 1.05, 0.7),
		mat_color(Color(0.36, 0.27, 0.19), 0.85))
	box(root, Vector3(-7.6, 1.18, -4.95), Vector3(2.0, 0.07, 0.8), conc)
	for i in 3:
		cyl(root, Vector3(-8.15 + i * 0.55, 1.30, -4.9), 0.13, 0.12,
			mat_color(Color(0.78, 0.76, 0.72), 0.4), L_WORLD, Vector3.ZERO, 0.16)
	_hanging_lamp(root, Vector3(-9.2, 2.45, -5.0), Color(1.0, 0.70, 0.40), 2.0)
	_hanging_lamp(root, Vector3(-7.7, 2.45, -4.95), Color(1.0, 0.70, 0.40), 1.6)
	var glass_m := StandardMaterial3D.new()
	glass_m.albedo_color = Color(0.65, 0.80, 0.88, 0.16)
	glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_m.roughness = 0.08
	glass_m.metallic = 0.3
	quad(root, Vector3(-8.6, 1.55, -4.32), Vector2(4.15, 2.7), glass_m)
	for mx in [-10.6, -9.55, -8.6, -7.65, -6.6]:
		box(root, Vector3(mx, 1.55, -4.30), Vector3(0.07, 2.75, 0.07),
			mat_color(Color(0.14, 0.13, 0.12), 0.6, 0.3))
	# 布料篷布（斜面+波浪边小片）
	var awn := box(root, Vector3(-8.6, 3.28, -3.85), Vector3(4.5, 0.06, 1.35),
		_mat_tex("bench_cloth", 0.95, 0.0, Vector3(2.2, 1, 1)))
	awn.rotation.x = deg_to_rad(17)
	for i in 9:
		var flap := box(root, Vector3(-10.6 + i * 0.5, 3.02, -3.28),
			Vector3(0.46, 0.22, 0.03), _mat_tex("bench_cloth", 0.95, 0.0,
			Vector3(0.4, 0.3, 1)))
		flap.rotation.x = deg_to_rad(6 + (i % 3) * 4)
	# 旅馆凹门廊：侧墙/顶棚/台阶/玻璃门/塑料帘/海报墙/吊灯
	box(root, Vector3(-5.15, 1.5, -5.3), Vector3(0.28, 3.0, 1.9), wall2)
	box(root, Vector3(-1.85, 1.5, -5.3), Vector3(0.28, 3.0, 1.9), wall2)
	box(root, Vector3(-3.5, 2.92, -5.3), Vector3(3.6, 0.22, 1.9), conc)
	box(root, Vector3(-3.5, 1.5, -6.2), Vector3(3.6, 3.0, 0.25),
		mat_color(Color(0.20, 0.16, 0.13), 0.95))
	for i in 3:
		box(root, Vector3(-3.5, 0.07 + i * 0.09, -4.15 + i * 0.0 - (2 - i) * 0.28),
			Vector3(2.6, 0.14, 0.34), conc)
	var door_glass := glass_m.duplicate() as StandardMaterial3D
	door_glass.albedo_color = Color(1.0, 0.78, 0.5, 0.30)
	quad(root, Vector3(-3.95, 1.45, -6.05), Vector2(0.85, 2.5), door_glass)
	quad(root, Vector3(-3.05, 1.45, -6.05), Vector2(0.85, 2.5), door_glass)
	box(root, Vector3(-3.5, 1.45, -6.03), Vector3(0.08, 2.55, 0.08),
		mat_color(Color(0.3, 0.24, 0.16), 0.5, 0.5))
	quad(root, Vector3(-4.55, 1.5, -5.55), Vector2(0.95, 2.7),
		_mat_tex("bench_poster", 0.95))
	var curtain_m := StandardMaterial3D.new()
	curtain_m.albedo_texture = load_tex("bench_curtain")
	curtain_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	curtain_m.roughness = 0.35
	curtain_m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	quad(root, Vector3(-2.25, 1.55, -4.85), Vector2(0.85, 2.75), curtain_m)
	_hanging_lamp(root, Vector3(-3.5, 2.55, -5.2), Color(1.0, 0.72, 0.42), 2.2)
	# 右店 電子維修：货架/柜台/半降卷帘门（条片几何）/營業中小牌
	box(root, Vector3(1.1, 1.5, -5.8), Vector3(3.5, 3.0, 0.25),
		mat_color(Color(0.13, 0.17, 0.20), 0.95))
	_shelf_goods(root, 0.55, 1.1, -5.5, 2.0, 1)
	box(root, Vector3(2.05, 0.6, -4.95), Vector3(1.5, 1.0, 0.65),
		mat_color(Color(0.22, 0.26, 0.30), 0.7, 0.3))
	_hanging_lamp(root, Vector3(1.1, 2.5, -5.0), Color(0.62, 0.90, 1.0), 1.7)
	quad(root, Vector3(1.1, 1.5, -4.42), Vector2(3.3, 2.7), glass_m)
	for i in 6:
		box(root, Vector3(1.1, 2.78 - i * 0.13, -4.36), Vector3(3.35, 0.11, 0.05), rust)
	cyl(root, Vector3(1.1, 2.92, -4.36), 0.11, 3.35, rust, L_WORLD, Vector3(0, 0, PI / 2))
	var open_m := mat_emissive_tex("bench_sign_open", 1.5)
	quad(root, Vector3(2.35, 1.85, -4.38), Vector2(0.72, 0.27), open_m)
	# V2 招牌：左店改旅馆接待橱窗、右店改診所（原麵館/電子維修招牌撤下）
	var noodle_m := mat_emissive_tex("v2_reception", 1.35)
	box(root, Vector3(-8.6, 3.62, -4.22), Vector3(1.55, 0.68, 0.14),
		mat_color(Color(0.16, 0.11, 0.08), 0.7))
	quad(root, Vector3(-8.6, 3.62, -4.14), Vector2(1.4, 0.55), noodle_m)
	var elec_m := mat_emissive_tex("v2_clinic", 1.5)
	box(root, Vector3(1.1, 3.55, -4.30), Vector3(1.85, 0.66, 0.12),
		mat_color(Color(0.08, 0.14, 0.18), 0.6, 0.3))
	quad(root, Vector3(1.1, 3.55, -4.23), Vector2(1.7, 0.55), elec_m)
	# 旅馆竖招牌悬挂式（支架+链条），接管霓虹闪烁
	neon_mat = mat_emissive_tex("bench_sign_hotel", 2.1)
	var sign_box := box(root, Vector3(-5.85, 5.7, -3.95), Vector3(0.86, 3.5, 0.34),
		mat_color(Color(0.10, 0.07, 0.11), 0.6, 0.4))
	quad(root, Vector3(-5.85, 5.7, -3.77), Vector2(0.72, 3.35), neon_mat)
	var sign_back := quad(root, Vector3(-5.85, 5.7, -4.13), Vector2(0.72, 3.35), neon_mat)
	sign_back.rotation.y = PI
	for sy in [7.15, 4.25]:
		_tube(root, [Vector3(-5.85, sy, -4.1), Vector3(-5.85, sy + 0.12, -4.72)],
			0.03, rust)
	neon_light.position = Vector3(-5.85, 5.6, -3.2)
	# V2：雜貨竖牌/當舖立式灯箱撤下（當舖灯箱原挡 RISTORANTE 门前）
	# 排气管/风机/外露电缆/电表箱
	_tube(root, [Vector3(-6.35, 0.2, -4.25), Vector3(-6.35, 6.4, -4.25),
		Vector3(-6.05, 6.85, -4.05)], 0.11, rust)
	_tube(root, [Vector3(2.85, 0.2, -4.3), Vector3(2.85, 5.2, -4.3)], 0.085, rust)
	cyl(root, Vector3(-6.9, 3.55, -4.28), 0.30, 0.22, rust, L_WORLD, Vector3(PI / 2, 0, 0))
	for i in 4:
		var blade := box(root, Vector3(-6.9, 3.55, -4.15), Vector3(0.5, 0.09, 0.03),
			mat_color(Color(0.2, 0.2, 0.22), 0.6, 0.5))
		blade.rotation.z = i * PI / 4.0
	var wire := mat_color(Color(0.04, 0.04, 0.05), 0.8)
	_catenary(root, Vector3(-11.0, 7.6, -4.2), Vector3(-5.9, 8.3, -4.55), 0.55, 0.025, wire)
	_catenary(root, Vector3(-5.9, 8.3, -4.55), Vector3(0.2, 7.4, -4.3), 0.7, 0.025, wire)
	_catenary(root, Vector3(0.2, 7.4, -4.3), Vector3(3.0, 6.6, -4.25), 0.45, 0.022, wire)
	_catenary(root, Vector3(-6.35, 5.4, -4.22), Vector3(-8.6, 3.95, -4.18), 0.35, 0.02, wire)
	_catenary(root, Vector3(2.85, 4.6, -4.28), Vector3(1.1, 3.9, -4.26), 0.3, 0.02, wire)
	for mx in [-6.55, 2.62]:
		box(root, Vector3(mx, 1.85, -4.32), Vector3(0.52, 0.72, 0.20), rust)
		cyl(root, Vector3(mx - 0.12, 1.98, -4.20), 0.09, 0.04,
			mat_color(Color(0.78, 0.78, 0.74), 0.35), L_WORLD, Vector3(PI / 2, 0, 0))
		cyl(root, Vector3(mx + 0.13, 1.98, -4.20), 0.09, 0.04,
			mat_color(Color(0.78, 0.78, 0.74), 0.35), L_WORLD, Vector3(PI / 2, 0, 0))
		box(root, Vector3(mx, 1.66, -4.20), Vector3(0.36, 0.16, 0.03),
			mat_color(Color(0.72, 0.68, 0.55), 0.8))
	# 旧空调（锈）+ 滴水管
	for spec in [[-2.2, 3.4]]:  # 标杆段空调 3->1
		box(root, Vector3(spec[0], spec[1], -4.18), Vector3(0.78, 0.58, 0.44), rust)
		cyl(root, Vector3(spec[0], spec[1], -3.94), 0.20, 0.05,
			mat_color(Color(0.10, 0.11, 0.13), 0.7), L_WORLD, Vector3(PI / 2, 0, 0))
		_tube(root, [Vector3(spec[0] + 0.3, spec[1] - 0.29, -4.1),
			Vector3(spec[0] + 0.34, 0.25, -4.05)], 0.022,
			mat_color(Color(0.55, 0.56, 0.54), 0.6))
	# 街道设施：消防栓/垃圾桶/轮胎/纸箱瓶罐/水桶扫帚
	var hyd := mat_color(Color(0.62, 0.20, 0.14), 0.55, 0.3)
	cyl(root, Vector3(-6.15, 0.42, -2.75), 0.16, 0.72, hyd, L_WORLD, Vector3.ZERO, 0.13)
	var dome := MeshInstance3D.new()
	var dm2 := SphereMesh.new()
	dm2.radius = 0.15; dm2.height = 0.26; dm2.material = hyd
	dome.mesh = dm2
	dome.position = Vector3(-6.15, 0.82, -2.75)
	root.add_child(dome)
	cyl(root, Vector3(-6.15, 0.55, -2.52), 0.07, 0.18, rust, L_WORLD, Vector3(PI / 2, 0, 0))
	cyl(root, Vector3(-5.95, 0.55, -2.75), 0.06, 0.16, rust, L_WORLD, Vector3(0, 0, PI / 2))
	for spec in [[-1.35, Color(0.20, 0.30, 0.24)], [2.75, Color(0.28, 0.28, 0.32)]]:
		cyl(root, Vector3(spec[0], 0.46, -2.85), 0.31, 0.92,
			mat_color(spec[1], 0.6, 0.4), L_WORLD, Vector3.ZERO, 0.35)
		cyl(root, Vector3(spec[0], 0.95, -2.85), 0.37, 0.07, rust)
	for i in 3:
		var tyre := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.20; tm.outer_radius = 0.34
		tm.material = mat_color(Color(0.05, 0.05, 0.06), 0.95)
		tyre.mesh = tm
		tyre.position = Vector3(-10.55, 0.17 + i * 0.27, -2.95)
		tyre.rotation.x = PI / 2
		tyre.rotation.z = i * 0.35
		root.add_child(tyre)
	for i in 4:
		var card := box(root, Vector3(-0.55 + (i % 2) * 0.55, 0.26 + (i / 2) * 0.5, -3.0),
			Vector3(0.52, 0.46, 0.48), mat_color(Color(0.52, 0.42, 0.30), 0.95))
		card.rotation.y = i * 0.28
	for i in 5:
		cyl(root, Vector3(-6.75 + i * 0.17, 0.16, -2.62), 0.045, 0.3,
			mat_color([Color(0.2, 0.42, 0.3), Color(0.5, 0.36, 0.16),
				Color(0.3, 0.4, 0.5)][i % 3], 0.25))
	cyl(root, Vector3(-2.0, 0.24, -2.7), 0.20, 0.44,
		mat_color(Color(0.24, 0.38, 0.52), 0.6), L_WORLD, Vector3.ZERO, 0.24)
	_tube(root, [Vector3(-1.78, 0.05, -2.78), Vector3(-1.62, 1.25, -3.05)],
		0.025, mat_color(Color(0.45, 0.34, 0.2), 0.9))
	box(root, Vector3(-1.80, 0.14, -2.76), Vector3(0.09, 0.3, 0.16),
		mat_color(Color(0.62, 0.52, 0.3), 0.95))
	# 立面洗墙光：灯光真实照亮墙/设施/地面（非发光面板）
	omni(root, Vector3(-8.6, 3.6, -2.4), Color(1.0, 0.72, 0.44), 2.6, 10.0)
	omni(root, Vector3(-3.5, 3.8, -2.6), Color(1.0, 0.62, 0.55), 2.2, 10.0)
	omni(root, Vector3(1.1, 3.5, -2.4), Color(0.60, 0.88, 1.0), 2.2, 9.0)

# ================= 第一街区店铺定位 V2 =================
# 只换门面/招牌/入口/摊位：实体店各自真实凹门廊门洞（暂不做室内，
# W 在店门前走入一小步到门槛内，S 退回行走带），中意混居招牌。
func _mat_goods(n: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets_p0/shop_goods/" + n + ".png")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.85
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission = Color.WHITE
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_energy_multiplier = 0.35
	return m

func _door_porch(root: Node, door_x: float, light: Color, leaf_col: Color) -> void:
	# 凹门廊：两侧门垛向街面突出、过梁、内暗部、半开门扇、门槛台阶
	var jamb := _mat_tex("bench_wall", 0.92, 0.0, Vector3(0.5, 1.4, 0.5),
		Color(0.82, 0.80, 0.78))
	var conc := _mat_tex("bench_concrete", 0.9)
	for sx in [-0.66, 0.66]:
		box(root, Vector3(door_x + sx, 1.38, -4.24), Vector3(0.20, 2.76, 0.74), jamb)
	box(root, Vector3(door_x, 2.86, -4.24), Vector3(1.52, 0.24, 0.74), jamb)
	# 内暗部后墙（微透室内暖光，读作真实进深而非贴图）
	var inner := mat_color(Color(0.16, 0.12, 0.09), 0.95)
	inner.emission_enabled = true
	inner.emission = light
	inner.emission_energy_multiplier = 0.38
	quad(root, Vector3(door_x, 1.38, -4.60), Vector2(1.16, 2.76), inner)
	box(root, Vector3(door_x, 2.72, -4.42), Vector3(1.16, 0.10, 0.4),
		mat_color(Color(0.10, 0.09, 0.09), 0.95))
	# 半开门扇（铰链在左门垛，向内开）
	var pivot := Node3D.new()
	pivot.position = Vector3(door_x - 0.54, 0.0, -4.48)
	pivot.rotation.y = deg_to_rad(-38)
	root.add_child(pivot)
	box(pivot, Vector3(0.52, 1.32, 0), Vector3(1.04, 2.60, 0.07),
		mat_color(leaf_col, 0.65, 0.15))
	var dglass := StandardMaterial3D.new()
	dglass.albedo_color = Color(light.r, light.g, light.b, 0.42)
	dglass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dglass.roughness = 0.10
	dglass.emission_enabled = true
	dglass.emission = light
	dglass.emission_energy_multiplier = 0.5
	quad(pivot, Vector3(0.52, 1.82, 0.045), Vector2(0.72, 1.05), dglass)
	box(pivot, Vector3(0.52, 1.82, 0.05), Vector3(0.05, 1.08, 0.03),
		mat_color(Color(0.12, 0.11, 0.10), 0.6, 0.4))
	var knob := MeshInstance3D.new()
	var ksm := SphereMesh.new()
	ksm.radius = 0.045; ksm.height = 0.09
	ksm.material = mat_color(Color(0.72, 0.60, 0.32), 0.3, 0.9)
	knob.mesh = ksm
	knob.position = Vector3(0.94, 1.05, 0.09)
	pivot.add_child(knob)
	# 门槛 + 台阶
	box(root, Vector3(door_x, 0.10, -4.05), Vector3(1.45, 0.20, 0.85), conc)
	box(root, Vector3(door_x, 0.035, -3.62), Vector3(1.65, 0.07, 0.42), conc)
	_hanging_lamp(root, Vector3(door_x, 2.62, -4.18), light, 1.5)

func _shopfront(root: Node, x: float, w: float, sign_tex: String, sign_w: float,
		light: Color, kind: String, door_side: float, goods: String,
		panel: Color) -> void:
	# 店面底板（压在立面地面层）+ 橱窗（货物图在玻璃深处）+ 招牌 + 雨棚
	box(root, Vector3(x, 1.58, -4.54), Vector3(w, 3.16, 0.16),
		mat_color(panel.lightened(0.30), 0.88))
	var door_x := x  # 坐标锚点即门洞中心
	var win_w := clampf(w - 2.2, 1.0, 1.85)
	var win_x := x + door_side * (0.82 + win_w / 2.0)  # door_side=橱窗侧
	# 橱窗：内衬货物图 + 玻璃 + 窗框竖棂 + 窗台
	if goods != "":
		quad(root, Vector3(win_x, 1.45, -4.50), Vector2(win_w, 2.15), _mat_goods(goods))
	else:
		quad(root, Vector3(win_x, 1.45, -4.50), Vector2(win_w, 2.15),
			mat_color(Color(0.10, 0.12, 0.15), 0.9))
	var glass_m := StandardMaterial3D.new()
	glass_m.albedo_color = Color(0.65, 0.80, 0.88, 0.15)
	glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_m.roughness = 0.08
	glass_m.metallic = 0.3
	quad(root, Vector3(win_x, 1.45, -4.40), Vector2(win_w + 0.07, 2.25), glass_m)
	var frame := mat_color(Color(0.13, 0.12, 0.11), 0.6, 0.35)
	for mx in [-win_w / 2.0, -win_w / 6.0, win_w / 6.0, win_w / 2.0]:
		box(root, Vector3(win_x + mx, 1.45, -4.38), Vector3(0.07, 2.32, 0.07), frame)
	box(root, Vector3(win_x, 2.60, -4.38), Vector3(win_w + 0.17, 0.09, 0.09), frame)
	box(root, Vector3(win_x, 0.30, -4.34), Vector3(win_w + 0.25, 0.10, 0.22),
		_mat_tex("bench_concrete", 0.9))
	_door_porch(root, door_x, light, panel.darkened(0.25))
	# 招牌横匾（尺寸/年代各异）+ 雨棚
	var sm := mat_emissive_tex(sign_tex, 1.95)
	box(root, Vector3(x, 3.42, -4.38), Vector3(sign_w + 0.16, 0.86, 0.16),
		mat_color(Color(0.09, 0.08, 0.09), 0.65, 0.3))
	quad(root, Vector3(x, 3.42, -4.29), Vector2(sign_w, 0.74), sm)
	var awn := box(root, Vector3(x, 3.02, -4.02), Vector3(w * 0.94, 0.06, 1.05),
		_mat_tex("bench_cloth", 0.95, 0.0, Vector3(2.4, 1, 1),
			Color(panel.r * 1.9, panel.g * 1.9, panel.b * 1.9)))
	awn.rotation.x = deg_to_rad(15)
	omni(root, Vector3(x, 2.3, -3.45), light, 2.3, 7.5)
	_shop_props(root, x, door_x, win_x, kind, light)

func _shop_props(root: Node, x: float, door_x: float, win_x: float,
		kind: String, light: Color) -> void:
	var wood := mat_color(Color(0.34, 0.26, 0.18), 0.85)
	var metal := mat_color(Color(0.34, 0.37, 0.42), 0.45, 0.6)
	if kind == "apt":
		# 信箱墙 + 门禁面板 + A 牌
		for i in 6:
			box(root, Vector3(win_x - 0.55 + (i % 3) * 0.55, 1.15 + (i / 3) * 0.42, -4.40),
				Vector3(0.48, 0.36, 0.10), metal)
			box(root, Vector3(win_x - 0.55 + (i % 3) * 0.55, 1.24 + (i / 3) * 0.42, -4.34),
				Vector3(0.30, 0.035, 0.03), mat_color(Color(0.08, 0.08, 0.09), 0.6))
		var inter := mat_color(Color(0.10, 0.12, 0.14), 0.4, 0.4)
		inter.emission_enabled = true
		inter.emission = Color(0.5, 0.9, 0.7)
		inter.emission_energy_multiplier = 0.8
		box(root, Vector3(door_x + 0.95, 1.45, -4.42), Vector3(0.22, 0.42, 0.08), inter)
	elif kind == "repair":
		# 待修自行车（两轮+车架管）+ 轮胎堆 + 工具箱
		var tyre_m := mat_color(Color(0.05, 0.05, 0.06), 0.95)
		for wx in [win_x - 0.55, win_x + 0.55]:
			var tyre := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.24; tm.outer_radius = 0.34; tm.material = tyre_m
			tyre.mesh = tm
			tyre.position = Vector3(wx, 0.36, -3.85)
			root.add_child(tyre)
		_tube(root, [Vector3(win_x - 0.55, 0.36, -3.85), Vector3(win_x, 0.78, -3.85),
			Vector3(win_x + 0.55, 0.36, -3.85)], 0.03, metal)
		_tube(root, [Vector3(win_x, 0.78, -3.85), Vector3(win_x + 0.42, 0.92, -3.85)],
			0.03, metal)
		box(root, Vector3(door_x - 1.15, 0.22, -3.85), Vector3(0.62, 0.4, 0.4),
			mat_color(Color(0.55, 0.20, 0.14), 0.6, 0.3))
	elif kind == "bar":
		# 街边小圆桌+凳（避开门洞）+ 窗内瓶架光
		for tx in [x - 1.75, x + 1.85]:
			cyl(root, Vector3(tx, 0.72, -3.62), 0.42, 0.05,
				mat_color(Color(0.62, 0.60, 0.56), 0.4, 0.5))
			cyl(root, Vector3(tx, 0.36, -3.62), 0.04, 0.72, metal)
			cyl(root, Vector3(tx + 0.62, 0.26, -3.45), 0.19, 0.52, wood)
			cyl(root, Vector3(tx - 0.15, 0.82, -3.62), 0.05, 0.14,
				mat_color(Color(0.85, 0.80, 0.72), 0.35))
	elif kind == "ristorante":
		# 菜单 A 字牌 + 餐桌椅 + 盆栽
		var menu := box(root, Vector3(door_x - 1.05, 0.48, -3.70),
			Vector3(0.58, 0.92, 0.05), wood)
		menu.rotation.x = deg_to_rad(-12)
		quad(root, Vector3(door_x - 1.05, 0.52, -3.64), Vector2(0.46, 0.72),
			_mat_tex("bench_poster", 0.95))
		cyl(root, Vector3(x + 1.45, 0.70, -3.62), 0.48, 0.05,
			mat_color(Color(0.70, 0.66, 0.60), 0.6))
		cyl(root, Vector3(x + 1.45, 0.35, -3.62), 0.05, 0.70, wood)
		cyl(root, Vector3(x - 1.65, 0.28, -3.80), 0.24, 0.52,
			mat_color(Color(0.45, 0.26, 0.18), 0.9), L_WORLD, Vector3.ZERO, 0.30)
	elif kind == "alimentari":
		# 门口蔬果/食品货箱堆
		var crate_m := mat_albedo("crate", 0.9)
		for i in 4:
			var cr := box(root, Vector3(x - 1.35 + (i % 2) * 0.72, 0.32 + (i / 2) * 0.6, -3.78),
				Vector3(0.66, 0.56, 0.6), crate_m)
			cr.rotation.y = i * 0.22
			box(root, Vector3(x - 1.35 + (i % 2) * 0.72, 0.64 + (i / 2) * 0.6, -3.78),
				Vector3(0.58, 0.10, 0.52),
				mat_color([Color(0.62, 0.30, 0.14), Color(0.36, 0.52, 0.20),
					Color(0.72, 0.56, 0.22), Color(0.56, 0.22, 0.20)][i], 0.85))
	elif kind == "lavanderia":
		# 橱窗内一排洗衣机（圆门）+ 晾衣
		for i in 3:
			var mx := win_x - 0.62 + i * 0.62
			box(root, Vector3(mx, 0.62, -4.42), Vector3(0.56, 1.05, 0.14),
				mat_color(Color(0.62, 0.66, 0.70), 0.45, 0.3))
			cyl(root, Vector3(mx, 0.68, -4.33), 0.20, 0.05,
				mat_color(Color(0.10, 0.16, 0.22), 0.15, 0.4),
				L_WORLD, Vector3(PI / 2, 0, 0))
		var cloth := quad(root, Vector3(door_x + 1.05, 1.85, -4.30),
			Vector2(0.62, 0.85), _mat_tex("bench_cloth", 0.95, 0.0,
				Vector3(0.5, 0.7, 1), Color(0.62, 0.72, 0.85)))
		cloth.rotation.x = deg_to_rad(4)
	elif kind == "tabacchi":
		# 意式蓝牌下海报 + 报刊架
		quad(root, Vector3(win_x - 0.55, 1.55, -4.36), Vector2(0.62, 0.9),
			_mat_tex("bench_poster", 0.95))
		for i in 3:
			box(root, Vector3(x + 1.55, 0.35 + i * 0.34, -3.80),
				Vector3(0.72, 0.06, 0.42), metal)
			box(root, Vector3(x + 1.55, 0.48 + i * 0.34, -3.82),
				Vector3(0.64, 0.22, 0.36),
				mat_color([Color(0.72, 0.68, 0.60), Color(0.55, 0.62, 0.72),
					Color(0.70, 0.55, 0.45)][i], 0.9))

func _stall_props_v2(root: Node, variant: String) -> void:
	var metal := mat_color(Color(0.40, 0.43, 0.48), 0.35, 0.8)
	if variant == "ramen":
		# 拉麵：大汤锅蒸汽 + 面碗排 + 食材盒
		cyl(root, Vector3(-0.78, 1.34, 0.35), 0.36, 0.38, metal)
		cyl(root, Vector3(-0.78, 1.56, 0.35), 0.30, 0.06,
			mat_color(Color(0.72, 0.58, 0.38), 0.5))
		_steam(root, Vector3(-0.78, 1.78, 0.35))
		for i in 4:
			cyl(root, Vector3(0.05 + i * 0.40, 1.24, 0.62), 0.13, 0.11,
				mat_color(Color(0.80, 0.78, 0.74), 0.35), L_WORLD, Vector3.ZERO, 0.16)
			box(root, Vector3(0.05 + i * 0.40, 1.22, 0.18), Vector3(0.34, 0.14, 0.36),
				mat_color([Color(0.36, 0.52, 0.20), Color(0.66, 0.30, 0.16),
					Color(0.74, 0.62, 0.40), Color(0.56, 0.24, 0.22)][i], 0.8))
	elif variant == "jianbing":
		# 煎餅：鏊子圆盘 + 面糊摊 + 鸡蛋筐 + 酱料瓶
		cyl(root, Vector3(-0.55, 1.30, 0.38), 0.42, 0.16,
			mat_color(Color(0.16, 0.15, 0.15), 0.55, 0.5))
		cyl(root, Vector3(-0.55, 1.40, 0.38), 0.36, 0.03,
			mat_color(Color(0.82, 0.70, 0.46), 0.7))
		_steam(root, Vector3(-0.55, 1.62, 0.38))
		box(root, Vector3(0.55, 1.26, 0.45), Vector3(0.62, 0.20, 0.5),
			mat_albedo("crate", 0.9))
		for i in 6:
			var egg := MeshInstance3D.new()
			var em := SphereMesh.new()
			em.radius = 0.055; em.height = 0.13
			em.material = mat_color(Color(0.85, 0.76, 0.64), 0.6)
			egg.mesh = em
			egg.position = Vector3(0.38 + (i % 3) * 0.17, 1.40, 0.36 + (i / 3) * 0.18)
			root.add_child(egg)
		for i in 3:
			cyl(root, Vector3(1.05, 1.30, 0.20 + i * 0.22), 0.05, 0.24,
				mat_color([Color(0.55, 0.18, 0.12), Color(0.30, 0.22, 0.14),
					Color(0.62, 0.44, 0.18)][i], 0.4))
	elif variant == "chiavi":
		# 配鎖：钥匙串挂板 + 锁芯排 + 小机床
		box(root, Vector3(-0.55, 1.72, -0.28), Vector3(1.25, 1.05, 0.06),
			mat_color(Color(0.20, 0.24, 0.30), 0.7))
		for r in 3:
			for i in 6:
				var kx := -1.05 + i * 0.20
				var ky := 2.05 - r * 0.32
				cyl(root, Vector3(kx, ky, -0.22), 0.035, 0.03,
					mat_color(Color(0.78, 0.70, 0.42), 0.3, 0.9),
					L_WORLD, Vector3(PI / 2, 0, 0))
				box(root, Vector3(kx, ky - 0.09, -0.22), Vector3(0.035, 0.13, 0.02),
					mat_color(Color(0.72, 0.74, 0.78), 0.3, 0.9))
		box(root, Vector3(0.72, 1.34, 0.35), Vector3(0.78, 0.34, 0.55), metal)
		cyl(root, Vector3(0.72, 1.62, 0.35), 0.16, 0.22,
			mat_color(Color(0.55, 0.20, 0.14), 0.5, 0.4), L_WORLD, Vector3(0, 0, PI / 2))
		for i in 4:
			box(root, Vector3(-0.85 + i * 0.34, 1.24, 0.62), Vector3(0.26, 0.16, 0.3),
				mat_color(Color(0.62, 0.52, 0.30), 0.4, 0.7))
	elif variant == "castagne":
		# 烤栗子：炭炉 + 栗子堆 + 纸袋
		cyl(root, Vector3(-0.55, 1.05, 0.40), 0.44, 0.85,
			mat_color(Color(0.14, 0.13, 0.13), 0.6, 0.5), L_WORLD, Vector3.ZERO, 0.36)
		var coals := mat_color(Color(0.30, 0.10, 0.04), 0.9)
		coals.emission_enabled = true
		coals.emission = Color(1.0, 0.42, 0.12)
		coals.emission_energy_multiplier = 1.6
		cyl(root, Vector3(-0.55, 1.50, 0.40), 0.34, 0.06, coals)
		_steam(root, Vector3(-0.55, 1.72, 0.40))
		for i in 10:
			var nut := MeshInstance3D.new()
			var nm := SphereMesh.new()
			nm.radius = 0.055; nm.height = 0.10
			nm.material = mat_color(Color(0.36, 0.20, 0.10), 0.45)
			nut.mesh = nm
			nut.position = Vector3(0.35 + (i % 5) * 0.15, 1.24 + (i / 5) * 0.09,
				0.42 + (i % 2) * 0.14)
			root.add_child(nut)
		for i in 3:
			var bag := box(root, Vector3(1.08, 1.32, 0.22 + i * 0.24),
				Vector3(0.20, 0.34, 0.16), mat_color(Color(0.68, 0.56, 0.40), 0.95))
			bag.rotation.z = deg_to_rad(-8 + i * 7)
	elif variant == "frutta":
		# 蔬果：多层筐架红绿橙
		for lvl in 2:
			for i in 4:
				var bx := -1.02 + i * 0.68
				var by := 1.28 + lvl * 0.52
				box(root, Vector3(bx, by, 0.42 - lvl * 0.16), Vector3(0.62, 0.24, 0.52),
					mat_albedo("crate", 0.9))
				box(root, Vector3(bx, by + 0.16, 0.42 - lvl * 0.16),
					Vector3(0.56, 0.12, 0.46),
					mat_color([Color(0.68, 0.22, 0.14), Color(0.38, 0.58, 0.20),
						Color(0.85, 0.52, 0.16), Color(0.55, 0.68, 0.24),
						Color(0.72, 0.36, 0.42), Color(0.88, 0.72, 0.24),
						Color(0.30, 0.50, 0.26), Color(0.78, 0.28, 0.18)][lvl * 4 + i], 0.75))

func _build_street_v2() -> void:
	var root := Node3D.new()
	root.name = "StreetV2"
	add_child(root)
	# A 公寓入口（安全屋唯一入口）/ 修理 / BAR / 診所门 / RISTORANTE /
	# ALIMENTARI / LAVANDERIA / TABACCHI；夜鶯旅館保留标杆凹门廊。
	_shopfront(root, -28.6, 4.6, "v2_apt", 0.72, Color(1.0, 0.78, 0.52),
		"apt", -1.0, "", Color(0.30, 0.27, 0.24))
	_shopfront(root, -23.8, 4.4, "v2_repair", 1.7, Color(0.55, 1.0, 0.70),
		"repair", -1.0, "goods_repair", Color(0.16, 0.24, 0.20))
	_shopfront(root, -13.6, 4.8, "v2_bar", 1.8, Color(1.0, 0.72, 0.42),
		"bar", 1.0, "goods_drinks", Color(0.30, 0.20, 0.14))
	# 診所：标杆右店橱窗保留，只补真实门洞（门在 x=1.9）
	_door_porch(root, 1.9, Color(0.55, 0.92, 1.0), Color(0.16, 0.30, 0.34))
	_shopfront(root, 4.35, 3.7, "v2_ristorante", 3.1, Color(1.0, 0.62, 0.40),
		"ristorante", 1.0, "goods_noodle", Color(0.32, 0.20, 0.15))
	_shopfront(root, 12.9, 3.3, "v2_alimentari", 3.1, Color(0.70, 1.0, 0.68),
		"alimentari", -1.0, "goods_grocery", Color(0.17, 0.28, 0.19))
	_shopfront(root, 16.3, 3.3, "v2_lavanderia", 3.0, Color(0.55, 0.88, 1.0),
		"lavanderia", -1.0, "", Color(0.18, 0.26, 0.34))
	_shopfront(root, 23.2, 4.4, "v2_tabacchi", 2.9, Color(0.65, 0.82, 1.0),
		"tabacchi", 1.0, "goods_supply", Color(0.14, 0.22, 0.42))
	# 旅馆门廊门槛补强（门洞 x=-3.5，招牌锚点 x=-5.35 仅保留一块）
	box(root, Vector3(-3.5, 0.06, -3.95), Vector3(2.4, 0.12, 0.7),
		_mat_tex("bench_concrete", 0.9))

# ================= 五场景闭环灰盒 =================
func _label3d(parent: Node, text: String, pos: Vector3, color := Color(0.9, 0.92, 0.95)) -> void:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = 96
	l.pixel_size = 0.006
	l.modulate = color
	l.outline_size = 12
	l.outline_modulate = Color(0.02, 0.02, 0.03, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.no_depth_test = true
	l.render_priority = 10
	parent.add_child(l)

func _build_loop() -> void:
	var root := Node3D.new()
	root.name = "LoopGreybox"
	loop_root_ref = root
	add_child(root)
	var conc := _mat_tex("bench_concrete", 0.92, 0.0, Vector3(3, 1, 1))
	var wallm := _mat_tex("bench_wall", 0.94, 0.0, Vector3(2.4, 1.2, 1),
		Color(0.72, 0.74, 0.78))
	var rust := _mat_tex("bench_rust", 0.6, 0.5)
	var dark := mat_color(Color(0.09, 0.09, 0.11), 0.95)
	var warm_wall := mat_color(Color(0.34, 0.27, 0.20), 0.95)
	# ---- 安全屋 x[-46,-37] 室内（剖面：无前墙） ----
	var old_safe := Node3D.new()  # V2：西端临时安全屋门/室内删除（隐藏），捷径逻辑保留
	old_safe.visible = false
	root.add_child(old_safe)
	box(old_safe, Vector3(-41.5, -0.06, -1.2), Vector3(9.4, 0.12, 4.6), conc)
	box(old_safe, Vector3(-41.5, 1.7, -3.45), Vector3(9.4, 3.6, 0.3), warm_wall)
	box(old_safe, Vector3(-41.5, 3.55, -1.2), Vector3(9.4, 0.25, 4.6), dark)
	box(old_safe, Vector3(-46.1, 1.7, -1.2), Vector3(0.3, 3.6, 4.6), wallm)
	# 东墙：门洞 z[-1.85,-0.55]，其余封死；门可开合（E）
	box(old_safe, Vector3(-37.0, 1.7, -2.72), Vector3(0.3, 3.6, 1.75), wallm)
	box(old_safe, Vector3(-37.0, 1.7, 0.30), Vector3(0.3, 3.6, 1.7), wallm)
	box(old_safe, Vector3(-37.0, 3.05, -1.2), Vector3(0.3, 1.1, 1.35), wallm)
	safe_door_pivot = Node3D.new()
	safe_door_pivot.position = Vector3(-37.0, 0.0, -1.85)
	old_safe.add_child(safe_door_pivot)
	var door_mat := mat_color(Color(0.30, 0.22, 0.16), 0.8)
	box(safe_door_pivot, Vector3(0, 1.25, 0.65), Vector3(0.09, 2.5, 1.3), door_mat)
	box(safe_door_pivot, Vector3(0.07, 1.85, 0.65), Vector3(0.04, 0.55, 0.6),
		mat_color(Color(0.85, 0.62, 0.34), 0.35))  # 门上小窗透暖光
	var knob := MeshInstance3D.new()
	var ksm := SphereMesh.new()
	ksm.radius = 0.055; ksm.height = 0.11
	ksm.material = mat_color(Color(0.7, 0.58, 0.3), 0.3, 0.9)
	knob.mesh = ksm
	knob.position = Vector3(0.12, 1.05, 1.18)
	safe_door_pivot.add_child(knob)
	# 前墙（z=1.15）：独立室内围合，带窗；主角进屋后淡化以便观看（剖面惯例）
	safe_front_mat = StandardMaterial3D.new()
	safe_front_mat.albedo_texture = load_tex("bench_wall")
	safe_front_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	safe_front_mat.uv1_scale = Vector3(2.4, 1.2, 1)
	safe_front_mat.albedo_color = Color(0.78, 0.76, 0.74, 1.0)
	safe_front_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	safe_front_mat.roughness = 0.94
	box(old_safe, Vector3(-44.6, 1.7, 1.15), Vector3(3.2, 3.6, 0.28), safe_front_mat)
	box(old_safe, Vector3(-38.4, 1.7, 1.15), Vector3(3.2, 3.6, 0.28), safe_front_mat)
	box(old_safe, Vector3(-41.5, 0.55, 1.15), Vector3(3.0, 1.1, 0.28), safe_front_mat)
	box(old_safe, Vector3(-41.5, 3.05, 1.15), Vector3(3.0, 1.1, 0.28), safe_front_mat)
	safe_win_mat = mat_color(Color(0.95, 0.72, 0.42, 0.92), 0.2)
	safe_win_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	safe_win_mat.emission_enabled = true
	safe_win_mat.emission = Color(1.0, 0.72, 0.42)
	safe_win_mat.emission_energy_multiplier = 0.55
	quad(old_safe, Vector3(-41.5, 2.05, 1.13), Vector2(2.9, 0.95), safe_win_mat)
	box(old_safe, Vector3(-41.5, 2.05, 1.17), Vector3(0.07, 1.0, 0.07), dark)
	box(old_safe, Vector3(-41.5, 2.05, 1.17), Vector3(2.95, 0.07, 0.07), dark)
	# 安全屋后景楼体（遮远景碎块，建立街区围合）
	box(old_safe, Vector3(-41.5, 4.6, -8.5), Vector3(13.0, 9.2, 3.0), wallm)
	omni(old_safe, Vector3(-41.5, 2.3, -0.6), Color(1.0, 0.74, 0.46), 2.6, 7.5)
	# 室内补件：地毯/储物架/收音机/墙面海报
	box(old_safe, Vector3(-41.3, 0.03, -1.3), Vector3(3.4, 0.05, 1.9),
		mat_color(Color(0.42, 0.24, 0.20), 0.98))
	for i in 3:
		box(old_safe, Vector3(-45.55, 0.7 + i * 0.62, -2.4), Vector3(0.55, 0.06, 1.7),
			mat_color(Color(0.36, 0.27, 0.19), 0.9))
		box(old_safe, Vector3(-45.55, 0.92 + i * 0.62, -2.75), Vector3(0.4, 0.38, 0.5),
			mat_color(Color(0.5, 0.42, 0.3), 0.9))
	box(old_safe, Vector3(-39.3, 0.72, -2.8), Vector3(0.55, 0.34, 0.3),
		mat_color(Color(0.24, 0.20, 0.17), 0.7))
	quad(old_safe, Vector3(-40.6, 2.15, -3.28), Vector2(1.1, 1.45),
		_mat_tex("bench_poster", 0.95))
	box(old_safe, Vector3(-44.3, 1.7, -3.0), Vector3(0.25, 3.6, 1.2), wallm)  # 捷径隔墙留门
	box(old_safe, Vector3(-44.3, 3.15, -1.2), Vector3(0.25, 0.8, 4.6), wallm)
	# 家具：床/桌/柜/台灯
	box(old_safe, Vector3(-42.6, 0.32, -2.7), Vector3(2.2, 0.5, 1.0),
		mat_color(Color(0.30, 0.34, 0.42), 0.95))
	box(old_safe, Vector3(-43.4, 0.62, -2.7), Vector3(0.55, 0.16, 0.7),
		mat_color(Color(0.72, 0.70, 0.66), 0.95))
	box(old_safe, Vector3(-39.6, 0.45, -2.8), Vector3(1.5, 0.08, 0.8),
		mat_color(Color(0.36, 0.27, 0.19), 0.9))
	for lx in [-40.25, -38.95]:
		box(old_safe, Vector3(lx, 0.22, -2.8), Vector3(0.08, 0.45, 0.7), dark)
	box(old_safe, Vector3(-38.2, 1.0, -3.0), Vector3(0.9, 2.0, 0.55),
		mat_color(Color(0.28, 0.22, 0.17), 0.9))
	_hanging_lamp(old_safe, Vector3(-41.0, 2.7, -1.6), Color(1.0, 0.74, 0.46), 2.4)
	_label3d(old_safe, "安全屋", Vector3(-41.5, 3.15, -3.2), Color(1.0, 0.85, 0.62))
	# 捷径栅门（安全屋侧，未开启时锁闭）
	shortcut_gate = Node3D.new()
	shortcut_gate.position = Vector3(-44.3, 0, -1.2)
	old_safe.add_child(shortcut_gate)
	for i in 7:
		box(shortcut_gate, Vector3(0, 1.35, -0.95 + i * 0.32), Vector3(0.06, 2.7, 0.06), rust)
	box(shortcut_gate, Vector3(0, 2.55, 0), Vector3(0.08, 0.1, 2.1), rust)
	box(shortcut_gate, Vector3(0, 0.25, 0), Vector3(0.08, 0.1, 2.1), rust)
	# ---- 废楼 x[28,40]：门洞进楼、楼梯上行（室内外转换+高差） ----
	box(root, Vector3(34, 4.4, -3.6), Vector3(12.5, 9.2, 0.35), wallm)
	# 西墙真实门洞：z[-2.25,-0.55] y[0,2.4] 开口与楼梯通行带对齐
	box(root, Vector3(28.2, 2.2, -2.95), Vector3(0.35, 4.6, 1.4), wallm)
	box(root, Vector3(28.2, 2.2, 0.15), Vector3(0.35, 4.6, 1.4), wallm)
	box(root, Vector3(28.2, 3.55, -1.4), Vector3(0.35, 2.3, 1.7), wallm)  # 门楣
	box(root, Vector3(28.2, 4.9, -1.6), Vector3(0.35, 3.4, 4.2), wallm)
	box(root, Vector3(34, 3.29, -1.6), Vector3(12.5, 0.22, 4.4), conc)   # 二层楼板顶3.4
	box(root, Vector3(34, 6.9, -1.6), Vector3(12.5, 0.25, 4.4), dark)    # 破屋顶
	# 连续实体楼梯 x29.6-37.6：17级等高0.2/踏面0.47，实体至地面不悬空，
	# 首级顶0.2、末级顶3.4与二层楼板齐平；主角脚高按踏步走(_floor_y)
	box(root, Vector3(28.9, 0.01, -1.4), Vector3(1.5, 0.02, 1.9), conc)  # 入口地面
	for i in 17:
		var top := 0.2 * float(i + 1)
		box(root, Vector3(29.6 + (i + 0.5) * 0.4706, top / 2.0, -1.4),
			Vector3(0.48, top, 1.7), conc)
		box(root, Vector3(29.6 + (i + 0.5) * 0.4706, top - 0.015, -0.53),
			Vector3(0.48, 0.03, 0.05), dark)  # 踏步前缘压暗读形
	for rz in [-0.5, -2.3]:  # 两侧扶手：立柱落踏步+斜扶手
		_tube(root, [Vector3(29.7, 1.05, rz), Vector3(37.5, 4.35, rz)], 0.035, rust)
		for i in range(0, 17, 3):
			var px := 29.6 + (i + 0.5) * 0.4706
			_tube(root, [Vector3(px, 0.2 * float(i + 1), rz),
				Vector3(px, 0.2 * float(i + 1) + 0.92, rz)], 0.028, rust)
	for i in 6:  # 碎石杂物
		var rub := box(root, Vector3(29.3 + i * 1.7, 0.18, -2.7 + (i % 3) * 0.5),
			Vector3(0.55, 0.36, 0.5), conc)
		rub.rotation = Vector3(i * 0.2, i * 0.7, 0.1)
	_window_unit(root, 31.5, 5.4, -3.38, 1.0, 1.5, Color(0.12, 0.14, 0.18), 0.0, 0, true)
	_window_unit(root, 35.5, 5.5, -3.38, 1.1, 1.6, Color(0.62, 0.82, 0.95), 0.28, 1)
	_window_unit(root, 38.3, 5.35, -3.38, 0.85, 1.35, Color(0.11, 0.13, 0.17), 0.0, -1)
	omni(root, Vector3(33.5, 2.6, -0.6), Color(0.62, 0.76, 1.0), 2.2, 9.0)  # 楼梯间冷光读踏步
	_label3d(root, "廢樓", Vector3(34, 6.45, -3.3), Color(0.75, 0.84, 0.95))
	# ---- 屋顶天桥 x[40,48] ----
	box(root, Vector3(44, 3.32, -1.6), Vector3(8.4, 0.22, 3.6), conc)
	for i in 17:
		box(root, Vector3(40.2 + i * 0.48, 3.95, 0.05), Vector3(0.04, 1.05, 0.04), rust)
	box(root, Vector3(44, 4.5, 0.05), Vector3(8.2, 0.06, 0.06), rust)
	cyl(root, Vector3(42.2, 4.35, -2.7), 0.85, 1.8, rust)  # 屋顶水箱
	# 远景地标塔（屋顶高度可见红光）
	var lm := mat_color(Color(0.05, 0.07, 0.11), 1.0)
	box(root, Vector3(46, 8.0, -24), Vector3(6.5, 17, 5), lm)
	var strip := mat_color(Color(0.08, 0.03, 0.03), 0.5)
	strip.emission_enabled = true
	strip.emission = Color(1.0, 0.30, 0.22)
	strip.emission_energy_multiplier = 3.4
	box(root, Vector3(46, 12.5, -21.4), Vector3(0.85, 10, 0.2), strip)
	# ---- 下行楼梯 x[48,56] 3.4 -> -3.6 ----
	box(root, Vector3(52, 1.2, -3.6), Vector3(8.6, 9.6, 0.35), wallm)
	# 连续实体下行楼梯 x48-55.6：28级等高0.25，顶3.4接天桥、底-3.6接地下
	for i in 28:
		var dtop := 3.4 - 0.25 * float(i + 1)
		box(root, Vector3(48.0 + (i + 0.5) * 0.2714, (dtop - 3.6) / 2.0, -1.4),
			Vector3(0.28, dtop + 3.6, 1.7), conc)
	for rz2 in [-0.5, -2.3]:
		_tube(root, [Vector3(48.1, 4.3, rz2), Vector3(55.5, -2.7, rz2)], 0.035, rust)
		for i in range(0, 28, 4):
			var px2 := 48.0 + (i + 0.5) * 0.2714
			var py2 := 3.4 - 0.25 * float(i + 1)
			_tube(root, [Vector3(px2, py2, rz2), Vector3(px2, py2 + 0.92, rz2)],
				0.028, rust)
	omni(root, Vector3(52, 0.6, -1.2), Color(0.6, 0.72, 0.92), 1.0, 8.0)
	# ---- 地下通道（剖面层，level2 时显示） ----
	tunnel_root = Node3D.new()
	tunnel_root.name = "Underground"
	root.add_child(tunnel_root)
	box(tunnel_root, Vector3(8, -3.72, 0.6), Vector3(98, 0.16, 4.6),
		_mat_tex("bench_concrete", 0.35, 0.0, Vector3(16, 1, 1),
		Color(0.95, 0.98, 1.02)))
	box(tunnel_root, Vector3(8, -2.1, -1.75), Vector3(98, 3.4, 0.35),
		_mat_tex("bench_wall", 0.94, 0.0, Vector3(8, 1.2, 1), Color(1.15, 1.12, 1.08)))
	for seg in [[-24, 32], [16, 30], [51, 12]]:  # 顶棚留天窗缺口 x[31,46] 近地标侧
		box(tunnel_root, Vector3(seg[0], -0.48, 0.6), Vector3(seg[1], 0.3, 4.6), dark)
	for px in range(-36, 55, 8):
		box(tunnel_root, Vector3(float(px), -2.1, 2.55), Vector3(0.42, 3.3, 0.42), conc)
	_tube(tunnel_root, [Vector3(-39, -1.05, -1.45), Vector3(55, -1.05, -1.45)], 0.14, rust)
	_tube(tunnel_root, [Vector3(-39, -1.42, -1.45), Vector3(55, -1.42, -1.45)], 0.09,
		mat_color(Color(0.3, 0.34, 0.4), 0.45, 0.6))
	box(tunnel_root, Vector3(8, -3.60, 2.15), Vector3(96, 0.07, 0.55),
		mat_color(Color(0.10, 0.16, 0.20), 0.12, 0.2))  # 排水渠水面
	for lx in range(-36, 53, 8):
		_hanging_lamp(tunnel_root, Vector3(float(lx), -0.95, 0.4),
			Color(1.0, 0.66, 0.34), 3.2)
	# 天窗红光（地标塔光透入）
	var shaft := mat_color(Color(0.1, 0.02, 0.02), 1.0)
	shaft.emission_enabled = true
	shaft.emission = Color(1.0, 0.30, 0.22)
	shaft.emission_energy_multiplier = 1.6
	quad(tunnel_root, Vector3(44, -0.2, -1.5), Vector2(5.5, 1.1), shaft)
	omni(tunnel_root, Vector3(44, -1.2, 0.2), Color(1.0, 0.36, 0.26), 1.6, 9.0)
	_label3d(tunnel_root, "地下通道", Vector3(8, -0.92, -1.2), Color(0.90, 0.93, 0.97))
	# 后巷竖井汇合点（夜市中段后巷通到此处，第二条路线）
	box(tunnel_root, Vector3(ALLEY_X, -0.55, -1.35), Vector3(1.5, 0.25, 0.9), dark)
	for i in 9:
		box(tunnel_root, Vector3(ALLEY_X, -3.35 + i * 0.33, -1.35),
			Vector3(0.62, 0.05, 0.08), rust)
	for sx in [-0.34, 0.34]:
		_tube(tunnel_root, [Vector3(ALLEY_X + sx, -3.6, -1.35),
			Vector3(ALLEY_X + sx, -0.6, -1.35)], 0.03, rust)
	omni(tunnel_root, Vector3(ALLEY_X, -1.4, -0.6), Color(1.0, 0.72, 0.44), 1.3, 6.0)
	# 铁门捷径 x=-39（只能从地下侧开启）
	box(tunnel_root, Vector3(-39.6, -2.1, -1.2), Vector3(0.35, 3.4, 1.4), wallm)
	box(tunnel_root, Vector3(-39.6, -0.75, 1.6), Vector3(0.35, 0.7, 3.2), wallm)
	iron_door = Node3D.new()
	iron_door.position = Vector3(-39.6, -3.6, 0.15)
	tunnel_root.add_child(iron_door)
	box(iron_door, Vector3(0, 1.35, 0.85), Vector3(0.14, 2.7, 1.7), rust)
	for i in 4:
		box(iron_door, Vector3(0.10, 0.45 + i * 0.62, 0.85), Vector3(0.06, 0.14, 1.6), dark)
	var wheel := MeshInstance3D.new()
	var wm := TorusMesh.new()
	wm.inner_radius = 0.20; wm.outer_radius = 0.30
	wm.material = rust
	wheel.mesh = wm
	wheel.position = Vector3(0.22, 1.35, 0.85)
	wheel.rotation.y = PI / 2
	iron_door.add_child(wheel)
	_label3d(tunnel_root, "鐵門 · 另一側開啟", Vector3(-39.6, -0.95, -1.5),
		Color(1.0, 0.80, 0.55))
	# 捷径楼梯 x[-44.5,-39.6] 上升回安全屋
	# 连续实体捷径楼梯 x-39.6..-44.5：15级等高0.24，底-3.6接地下、顶0接公寓
	for i in 15:
		var stop := -3.6 + 0.24 * float(i + 1)
		box(tunnel_root, Vector3(-39.6 - (i + 0.5) * 0.3267, (stop - 3.6) / 2.0, 0.9),
			Vector3(0.34, stop + 3.6, 1.9), conc)
	for rz3 in [0.02, 1.78]:
		_tube(tunnel_root, [Vector3(-39.7, -2.45, rz3),
			Vector3(-44.4, 0.9, rz3)], 0.035, rust)
		for i in range(0, 15, 3):
			var px3 := -39.6 - (i + 0.5) * 0.3267
			var py3 := -3.6 + 0.24 * float(i + 1)
			_tube(tunnel_root, [Vector3(px3, py3, rz3),
				Vector3(px3, py3 + 0.92, rz3)], 0.028, rust)
	# 阴井盖竖井（地下侧）：梯子+井口微光，出口通街道最左端路面
	for sx2 in [-0.30, 0.30]:
		_tube(tunnel_root, [Vector3(-44.85 + sx2, -0.1, 0.15),
			Vector3(-44.85 + sx2, 0.55, 0.15)], 0.03, rust)
	for i in 4:
		box(tunnel_root, Vector3(-44.85, -0.02 + i * 0.17, 0.15),
			Vector3(0.62, 0.045, 0.06), rust)
	var shaft_glow := mat_color(Color(0.10, 0.12, 0.16), 0.6)
	shaft_glow.emission_enabled = true
	shaft_glow.emission = Color(0.55, 0.68, 0.95)
	shaft_glow.emission_energy_multiplier = 0.9
	cyl(tunnel_root, Vector3(-44.85, 0.62, 0.15), 0.52, 0.05, shaft_glow)
	omni(tunnel_root, Vector3(-43.8, -1.0, 0.6), Color(0.65, 0.78, 1.0), 2.0, 8.0)
	_label3d(tunnel_root, "陰井蓋出口", Vector3(-43.4, -0.55, -1.2),
		Color(0.85, 0.90, 0.97))
	tunnel_root.visible = false
	# 街道最左端阴井盖（行走带旁 z=0.9，不挡路/不碰停泊delivery z-2.85..-0.95）
	var mh_metal := mat_color(Color(0.30, 0.32, 0.36), 0.45, 0.65)
	var mh_dark := mat_color(Color(0.02, 0.025, 0.035), 0.95)
	cyl(root, Vector3(MANHOLE_X, 0.025, 0.9), 0.64, 0.05, mh_metal)
	cyl(root, Vector3(MANHOLE_X, 0.045, 0.9), 0.53, 0.03, mh_dark)  # 井口黑洞
	manhole_cover = Node3D.new()
	manhole_cover.position = Vector3(MANHOLE_X, 0, 0.9)
	root.add_child(manhole_cover)
	cyl(manhole_cover, Vector3(0, 0.075, 0), 0.56, 0.07, mh_metal)
	for i in 3:
		box(manhole_cover, Vector3(0, 0.115, -0.28 + i * 0.28),
			Vector3(0.78, 0.015, 0.07), mh_dark)  # 井盖防滑槽
	cyl(manhole_cover, Vector3(0.34, 0.12, 0), 0.07, 0.03, mh_dark)  # 提手孔
	var mh_ring := mat_color(Color(0.45, 0.38, 0.25), 0.5)
	mh_ring.emission_enabled = true
	mh_ring.emission = Color(1.0, 0.72, 0.42)
	mh_ring.emission_energy_multiplier = 0.55
	cyl(root, Vector3(MANHOLE_X, 0.055, 0.9), 0.66, 0.02, mh_ring)  # 井口暖边读形
	omni(root, Vector3(MANHOLE_X, 1.3, 1.8), Color(1.0, 0.74, 0.46), 0.9, 4.5)

func _hero_z() -> float:
	if hero_level in [9, 11]:
		return -hero_rep_z
	if hero_level in [8, 10]:
		return -hero_ali_z
	if hero_level in [6, 7]:
		return -hero_clinic_z
	if hero_level == 5:
		return -hero_bar_z  # 图纸深度转 Godot z
	if hero_level == 4:
		return office_hero_z  # 通行带0.2, 走楼梯时进梯道-1.5
	if hero_level == 12:
		return ruin_hero_z  # 通行带0.2, 走楼梯时进梯道-1.5
	if hero_level == 3:
		return 0.9  # 公寓前侧连续通行带
	if hero_level == 2:
		return lerpf(1.0, -1.1, clamp((-42.0 - hero_x) / 2.5, 0.0, 1.0)) \
			if hero_x < -42.0 else 1.0
	if hero_level == 1:
		return -1.4
	return hero_zoff  # V2 店门凹门廊走入深度

func _floor_y() -> float:
	if hero_level == 4:
		return office_hero_y if office_hero_y > -100.0 else OFF_FLOOR_Y[clampi(office_floor, 0, 3)]
	if hero_level == 12:
		return ruin_hero_y if ruin_hero_y > -100.0 else float(RUIN_FLOOR_Y[clampi(ruin_floor, 0, 3)])
	if hero_level in [0, 3, 5, 6, 7, 8, 9, 10, 11]:
		return 0.0  # 街道/安全屋/BAR同为地面层（缺此分支曾落入地下-3.6）
	if hero_level == 1:
		# 脚高=所在踏步顶面，上下楼贴台阶不飘不陷
		if hero_x < 29.6:
			return 0.0
		if hero_x < 37.6:
			return minf((floor((hero_x - 29.6) / 0.4706) + 1.0) * 0.2, 3.4)
		if hero_x < 48.0:
			return 3.4
		if hero_x < 55.6:
			return maxf(3.4 - (floor((hero_x - 48.0) / 0.2714) + 1.0) * 0.25, -3.6)
		return -3.6
	if hero_x >= -39.6:
		return -3.6
	if hero_x > -44.5:
		return minf(-3.6 + (floor((-39.6 - hero_x) / 0.3267) + 1.0) * 0.24, 0.0)
	return 0.0

func _zone_name() -> String:
	if hero_level == 12:
		return "廢樓 · " + RUIN_FLOOR_NAME[clampi(ruin_floor, 0, 3)]
	if hero_level == 11:
		return "RIPARAZIONI · 封闭工房"
	if hero_level == 9:
		return "RIPARAZIONI · 维修铺"
	if hero_level == 10:
		return "ALIMENTARI · 储藏室"
	if hero_level == 8:
		return "ALIMENTARI · 杂货店"
	if hero_level == 7:
		return "診所 · 地下诊疗区"
	if hero_level == 6:
		return "診所 · AMBULATORIO"
	if hero_level == 5:
		return "BAR · 意式咖啡酒吧"
	if hero_level == 4:
		return "廢棄辦公樓 · " + OFF_FLOOR_NAME[clampi(office_floor, 0, 3)]
	if hero_level == 3:
		var lx := hero_x - APT_X
		if lx < 1.6: return "安全屋 · 玄关"
		if lx < 3.7: return "安全屋 · 卫生间"
		if lx < 6.6: return "安全屋 · 厨房"
		if lx < 9.5: return "安全屋 · 起居"
		if lx < 15.3: return "安全屋 · 卧室"
		return "安全屋 · 露台"
	if hero_level == 2:
		return "地下通道" if hero_x > -39.6 else "捷徑樓梯 → 安全屋"
	if hero_level == 1:
		if hero_x < 38.0:
			return "廢樓 · 樓梯上行"
		if hero_x < 48.0:
			return "屋頂天橋"
		return "下行樓梯 → 地下"
	return "夜市 · 西端陰井蓋" if hero_x < -30.4 else "夜市"

func _apply_level_visibility() -> void:
	var under := hero_level == 2
	var in_apt := hero_level == 3
	var in_office := hero_level == 4
	var in_bar := hero_level == 5
	var in_clinic := hero_level in [6, 7]
	var in_ali := hero_level in [8, 10]
	var in_rep := hero_level in [9, 11]
	var hide_street := in_apt or in_office or in_bar or in_clinic or in_ali or in_rep or hero_level == 12
	if apt_root:
		apt_root.visible = in_apt
	if office_root:
		office_root.visible = in_office
	if bar_root:
		bar_root.visible = in_bar
	if clinic_root:
		clinic_root.visible = hero_level == 6
	if clinic_b_root:
		clinic_b_root.visible = hero_level == 7
	if ali_root:
		ali_root.visible = hero_level == 8
	if ali_s_root:
		ali_s_root.visible = hero_level == 10
	if rep_root:
		rep_root.visible = hero_level == 9
	if rep_w_root:
		rep_w_root.visible = hero_level == 11
	if ruin_root:
		ruin_root.visible = hero_level == 12
	if ruin_alley_door:
		ruin_alley_door.visible = hero_level == 0
	if loop_root_ref:
		loop_root_ref.visible = not hide_street
	if rain_ref:
		rain_ref.visible = not hide_street
	if dust_ref:
		dust_ref.visible = not hide_street
	if tunnel_root:
		tunnel_root.visible = under and not in_apt
	for n in street_nodes:
		if n is Node3D or n is GPUParticles3D:
			(n as Node3D).visible = not under and not hide_street
	for n in npcs:
		(n["spr"] as Node3D).visible = not under and not hide_street
		(n["blob"] as Node3D).visible = not under and not hide_street
	if fg_walker:
		fg_walker.visible = not under and not hide_street
	_update_may_placement()
	for g in office_guards:
		var gv: bool = in_office and int(g["floor"]) == office_floor  # C2已清巡逻半透明保留
		(g["spr"] as Node3D).visible = gv
		(g["blob"] as Node3D).visible = gv
	if woman:
		var corpse_gone := story_dead and corpse_handled
		woman.visible = in_apt and not corpse_gone
		woman_blob.visible = in_apt and not corpse_gone
	for wo in woman_outlines:
		(wo as Sprite3D).visible = false  # v25 近显由 _set_state 按距离决定
	if zone_label:
		zone_label.text = _zone_name()
	for cd in click_dots:
		(cd["node"] as MeshInstance3D).visible = false  # 近显见 _set_state

func _move_hero(dx: float) -> void:
	hero_dir = int(sign(dx)) if dx != 0.0 else hero_dir
	var nx := hero_x + dx
	if hero_level in [9, 11]:
		var rorigin := _rep_origin()
		nx = clampf(nx, rorigin + 0.35, rorigin + _rep_w() - 0.35)
		if not _rep_blocked(nx - rorigin, hero_rep_z):
			hero_x = nx
	elif hero_level in [8, 10]:
		var aorigin := _ali_origin()
		nx = clampf(nx, aorigin + 0.35, aorigin + _ali_w() - 0.35)
		if not _ali_blocked(nx - aorigin, hero_ali_z):
			hero_x = nx
	elif hero_level in [6, 7]:
		var corigin := _clinic_origin()
		nx = clampf(nx, corigin + 0.35, corigin + _clinic_w() - 0.35)
		if not _clinic_blocked(nx - corigin, hero_clinic_z):
			hero_x = nx
	elif hero_level == 5:
		nx = clampf(nx, BAR_X + 0.35, BAR_X + BAR_W - 0.35)
		if not _bar_blocked(nx - BAR_X, hero_bar_z):
			hero_x = nx
	elif hero_level == 4:
		if office_node and office_node.stair_active:
			return  # 走楼梯中不横移打断
		nx = clamp(nx, OFF_X + 0.6, OFF_X + OFF_W - 0.6)
		if office_node == null or office_node.can_cross(hero_x, nx):
			hero_x = nx  # 门禁未开不许穿(P2-2A)
	elif hero_level == 12:
		if ruin_stair_active:
			return  # 走楼梯中不横移打断
		hero_x = clamp(nx, RUIN_X + 0.6, RUIN_X + RUIN_W - 0.6)
	elif hero_level == 3:
		hero_x = clamp(nx, APT_X + 0.45, APT_X + 19.9)
	elif hero_level == 0:
		if hero_zoff < -0.35:
			nx = hero_x  # 在凹门廊内先退回行走带再横移，不穿门垛
		nx = clamp(nx, -32.8, 29.2)  # 街道西界=A楼西端（西端临时门已删）
		hero_x = nx
		if hero_x >= 29.1:
			hero_level = 1
		elif false:
			hero_level = 2
	elif hero_level == 1:
		nx = clamp(nx, 28.6, 55.9)
		hero_x = nx
		if hero_x <= 28.7:
			hero_level = 0
			hero_x = 28.6
		elif hero_x >= 55.8:
			hero_level = 2
	else:
		if not door_open:
			nx = max(nx, -38.9)  # 铁门未开：地下侧也须先按 E 开门
		nx = clamp(nx, -45.6, 55.9)
		hero_x = nx
		if hero_x <= -44.5:
			hero_level = 0  # 捷径楼梯上行从街道最左端阴井盖出来（不通公寓）
			hero_x = MANHOLE_X
			hero_zoff = 0.0
			if nav_has and nav_x < -44.0:
				nav_has = false  # 已从阴井盖爬出，导航目标达成
			print("UNDERGROUND -> STREET MANHOLE")
		elif hero_x >= 55.8:
			hero_level = 1
	hero_floor = _floor_y()
	_apply_level_visibility()

func _try_open_door() -> void:
	if hero_level == 2 and not door_open and hero_x < -35.0 and hero_x > -40.5:
		_open_door()

func _open_door() -> void:
	door_open = true
	_apply_door()
	_save_door()
	print("IRON DOOR OPENED from underground side")

func _apply_door() -> void:
	if iron_door:
		iron_door.rotation.y = deg_to_rad(-102) if door_open else 0.0
	if shortcut_gate:
		shortcut_gate.visible = not door_open
	if manhole_cover:  # 打开状态存档保留：盖滑开露出井口
		manhole_cover.position.x = MANHOLE_X + (0.92 if door_open else 0.0)
	_apply_level_visibility()

func _save_door() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("loop", "door_open", door_open)
	cfg.save("user://nightingale_loop.cfg")

func _load_door() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://nightingale_loop.cfg") == OK:
		door_open = bool(cfg.get_value("loop", "door_open", false))
	_apply_door()

func _run_looptest() -> void:
	var fails := 0
	door_open = false
	_apply_door()
	# 1 安全屋侧打不开：公寓西栅门未开时 E 只出街道、不下捷径
	hero_level = 3; hero_x = APT_X + 0.5
	_try_interact()
	if hero_level == 2:
		fails += 1; print("FAIL shortcut locked from apartment")
	# 2 夜市→废楼上行高差
	hero_level = 0; hero_x = 28.0
	_move_hero(2.0)
	_move_hero(8.0)
	if hero_level != 1 or hero_floor < 3.0:
		fails += 1; print("FAIL ruin climb level=", hero_level, " floor=", hero_floor)
	# 3 屋顶→下行→地下
	_move_hero(20.0)
	if hero_level != 2 or hero_floor > -3.4:
		fails += 1; print("FAIL underground level=", hero_level, " floor=", hero_floor)
	# 4 地下侧未开门被铁门挡
	hero_x = -36.0
	_move_hero(-10.0)
	if hero_x < -38.91:
		fails += 1; print("FAIL iron door blocks x=", hero_x)
	# 5 地下侧开门→走通从街道最左阴井盖出来（不通公寓）
	_try_open_door()
	if not door_open:
		fails += 1; print("FAIL open door")
	_move_hero(-10.0)
	if hero_level != 0 or abs(hero_x - MANHOLE_X) > 0.1:
		fails += 1; print("FAIL manhole exit level=", hero_level, " x=", hero_x)
	# 6 开启后双向：街道阴井盖 E 可下地下；公寓不再通捷径
	_try_interact()
	if hero_level != 2:
		fails += 1; print("FAIL manhole bidirectional level=", hero_level)
	hero_level = 3; hero_x = APT_X + 0.5
	_try_interact()
	if hero_level != 0:
		fails += 1; print("FAIL apartment no shortcut level=", hero_level)
	# 7 存档保留
	door_open = false; _save_door(); _load_door()
	if door_open:
		fails += 1; print("FAIL save false")
	door_open = true; _save_door(); _load_door()
	if not door_open:
		fails += 1; print("FAIL save true")
	# 8 公寓门：街道 E 进公寓，玄关 E 出街道
	hero_level = 0; hero_x = APT_DOOR_X
	_try_interact()
	if hero_level != 3:
		fails += 1; print("FAIL enter apartment level=", hero_level)
	hero_x = APT_X + 0.85
	_try_interact()
	if hero_level != 0:
		fails += 1; print("FAIL exit apartment level=", hero_level)
	# 9 后巷第二路线：夜市中段 -> 地下汇合 -> 爬回
	hero_level = 0; hero_x = ALLEY_X
	_try_interact()
	if hero_level != 2 or hero_floor > -3.4:
		fails += 1; print("FAIL alley to underground level=", hero_level)
	_move_hero(6.0)
	if hero_level != 2:
		fails += 1; print("FAIL alley merge walk level=", hero_level)
	hero_x = ALLEY_X
	_try_interact()
	if hero_level != 0:
		fails += 1; print("FAIL alley return level=", hero_level)
	# 10 后巷到地下后铁门捷径仍有效（door_open 已开）
	hero_level = 0; hero_x = ALLEY_X
	_try_interact()
	hero_x = -36.0
	_move_hero(-10.0)
	if hero_level != 0 or abs(hero_x - MANHOLE_X) > 0.1:
		fails += 1; print("FAIL alley+manhole return level=", hero_level, " x=", hero_x)
	# 11 V2 店门走入：RISTORANTE 门前 W 入门槛、门廊内横移被挡、S 退回
	hero_level = 0; hero_x = 4.35; hero_zoff = 0.0
	_move_hero_z(-10.0)
	if hero_zoff > -3.9:
		fails += 1; print("FAIL shop door step-in zoff=", hero_zoff)
	_move_hero(2.0)
	if abs(hero_x - 4.35) > 0.01:
		fails += 1; print("FAIL porch x blocked x=", hero_x)
	_move_hero_z(10.0)
	if hero_zoff != 0.0:
		fails += 1; print("FAIL porch step-out zoff=", hero_zoff)
	hero_x = 0.0
	_move_hero_z(-10.0)
	if hero_zoff != 0.0:
		fails += 1; print("FAIL no wall clip away from door zoff=", hero_zoff)
	print("LOOPTEST ", "PASS" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit()

# ================= 后巷入口（夜市中段，第二条路线） =================
func _build_alley_street() -> void:
	# 不起眼窄巷口：无招牌、货箱油桶半遮、深处微光，通往地下通道竖井汇合。
	var root := Node3D.new()
	root.name = "AlleyEntrance"
	add_child(root)
	var dark := mat_color(Color(0.035, 0.04, 0.05), 0.98)
	var wallm := _mat_tex("bench_wall", 0.94, 0.0, Vector3(1.2, 1.2, 1),
		Color(0.55, 0.56, 0.60))
	# 巷道凹口（压在立面前读作洞口）+ 两侧墙向内收
	quad(root, Vector3(ALLEY_X, 1.45, -4.52), Vector2(1.35, 2.9), dark)
	box(root, Vector3(ALLEY_X - 0.78, 1.5, -4.35), Vector3(0.22, 3.0, 0.65), wallm)
	box(root, Vector3(ALLEY_X + 0.78, 1.5, -4.35), Vector3(0.22, 3.0, 0.65), wallm)
	box(root, Vector3(ALLEY_X, 3.02, -4.35), Vector3(1.8, 0.28, 0.7), wallm)
	# 深处微光 + 湿台阶
	var glow := mat_color(Color(0.2, 0.14, 0.08), 0.6)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.70, 0.40)
	glow.emission_energy_multiplier = 1.1
	quad(root, Vector3(ALLEY_X + 0.25, 1.7, -4.50), Vector2(0.34, 0.5), glow)
	omni(root, Vector3(ALLEY_X, 1.6, -3.9), Color(1.0, 0.72, 0.44), 0.85, 4.5)
	box(root, Vector3(ALLEY_X, 0.10, -4.05), Vector3(1.3, 0.2, 0.7),
		_mat_tex("bench_concrete", 0.4))
	# 杂物半遮：货箱叠 + 油桶 + 垃圾袋
	var crate_m := mat_albedo("crate", 0.9)
	box(root, Vector3(ALLEY_X - 0.95, 0.42, -3.75), Vector3(0.8, 0.8, 0.8), crate_m)
	var top := box(root, Vector3(ALLEY_X - 0.88, 1.12, -3.8), Vector3(0.62, 0.6, 0.62), crate_m)
	top.rotation.y = 0.35
	cyl(root, Vector3(ALLEY_X + 0.95, 0.46, -3.7), 0.31, 0.92,
		mat_color(Color(0.24, 0.34, 0.30), 0.55, 0.4))
	var bag := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.34; bm.height = 0.62
	bm.material = mat_color(Color(0.08, 0.09, 0.10), 0.35, 0.1)
	bag.mesh = bm
	bag.position = Vector3(ALLEY_X + 0.62, 0.30, -3.55)
	bag.scale = Vector3(1.0, 0.85, 1.0)
	root.add_child(bag)
	# 垂落电缆横过巷口上方（低调）
	_catenary(root, Vector3(ALLEY_X - 1.6, 3.6, -4.2), Vector3(ALLEY_X + 1.7, 3.45, -4.2),
		0.32, 0.02, mat_color(Color(0.04, 0.04, 0.05), 0.8))

# ================= 声场（程序音效 + 总线滤波） =================
func _noise_wav(seconds: float, brown: bool, hum: float) -> AudioStreamWAV:
	# 无缝循环: 多生成2秒尾巴与头部等功率交叉淡化(循环相位连续),
	# 禁止首尾淡到零(旧版3秒循环每3秒音量归零=断续沙沙, Hao实机判不行)。
	# 雨声用双极点平滑粉噪去颗粒感, 恒定RMS不呼吸抖动。
	var rate := 22050
	var frames := int(seconds * rate)
	var xfade := rate * 2
	var raw := PackedFloat32Array()
	raw.resize(frames + xfade)
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 777
	var last := 0.0
	var last2 := 0.0
	for i in frames + xfade:
		var w := rng2.randf_range(-1.0, 1.0)
		if brown:
			last = last * 0.94 + w * 0.06
			raw[i] = last * 2.6
		else:
			last = last * 0.72 + w * 0.28
			last2 = last2 * 0.72 + last * 0.28
			raw[i] = last2 * 1.9
		raw[i] += sin(TAU * 50.0 * i / rate) * hum
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var v := raw[i]
		if i < xfade:
			var k := float(i) / float(xfade)
			v = raw[i] * sqrt(k) + raw[frames + i] * sqrt(1.0 - k)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = frames
	return wav

func _bird_wav() -> AudioStreamWAV:
	# 稀疏鸟鸣啁啾: 正弦扫频短句随机间隔, 8秒循环(合成, 列明无真实音源)
	var rate := 22050
	var frames := rate * 8
	var data := PackedByteArray()
	data.resize(frames * 2)
	var rng3 := RandomNumberGenerator.new()
	rng3.seed = 4242
	var chirps: Array = []
	for i in 14:
		chirps.append([rng3.randf_range(0.1, 7.6), rng3.randf_range(2400.0, 4200.0),
			rng3.randf_range(0.08, 0.20)])
	for i in frames:
		var tt := float(i) / rate
		var v := 0.0
		for c in chirps:
			var lt := tt - float(c[0])
			if lt >= 0.0 and lt < float(c[2]):
				var env2 := sin(PI * lt / float(c[2]))
				v += sin(TAU * (float(c[1]) + 900.0 * lt) * lt) * env2 * 0.16
		var fade := minf(1.0, minf(i, frames - i) / 2205.0)
		data.encode_s16(i * 2, int(clampf(v * fade, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = frames
	return wav

func _build_audio() -> void:
	# 室外：雨声/市声底噪（粉噪）经低通总线；进屋后截止频率压低=闷静。
	# 室内：低频房间底噪+50Hz 嗡鸣，进屋后淡入。全部程序生成，无外部素材。
	var bus := AudioServer.bus_count
	AudioServer.add_bus(bus)
	AudioServer.set_bus_name(bus, "Outside")
	rain_filter = AudioEffectLowPassFilter.new()
	rain_filter.cutoff_hz = 6200.0  # 压高频颗粒, 雨声连续柔和
	AudioServer.add_bus_effect(bus, rain_filter)
	# v15 沙沙声根因：程序粉噪/棕噪是3秒循环且首尾各0.1秒淡入淡出，
	# 每3秒音量归零一次=断断续续；叠在S1真实街声上更违和。宁缺毋滥：
	# 两层程序噪声全部删除（不播放），只留S1城市底声/人声/室内底噪。
	rain_player = AudioStreamPlayer.new()
	rain_player.stream = _noise_wav(14.0, false, 0.0)
	rain_player.bus = "Outside"
	rain_player.volume_db = -60.0
	add_child(rain_player)
	bird_player = AudioStreamPlayer.new()
	bird_player.stream = _bird_wav()
	bird_player.volume_db = -60.0
	add_child(bird_player)
	room_player = AudioStreamPlayer.new()
	room_player.stream = _noise_wav(14.0, true, 0.05)
	room_player.volume_db = -60.0
	add_child(room_player)
	_build_audio_s1s2()

# ---------- 天气系统: 晴/阴/雨 x 昼夜, 地面湿润度 ----------
func _wx_init() -> void:
	wx_until = p14_clock + 170
	wx_last_clock = p14_clock
	if wx_arg != "":
		_wx_set(wx_arg, true)
	else:
		_wx_snap_blends()
	if wx_wet_arg >= 0.0:
		ground_wet = clampf(wx_wet_arg, 0.0, 1.0)

func _wx_snap_blends() -> void:
	wx_rain_f = 1.0 if wx_state == "rain" else 0.0
	wx_cloud_f = 1.0 if wx_state == "cloudy" else (0.85 if wx_state == "rain" else 0.0)

func _wx_set(state: String, snap := false) -> void:
	# 开发/验收指定天气; afterrain=雨停后(阴, 地面未干, 无雨幕)
	if state == "afterrain":
		wx_state = "cloudy"
		ground_wet = 0.78
		if snap:
			wx_rain_f = 0.0
			wx_cloud_f = 0.7
	else:
		wx_state = state if state in ["clear", "cloudy", "rain"] else "clear"
		if snap and wx_state == "rain":
			ground_wet = maxf(ground_wet, 0.92)  # 下雨必然有水坑
		if snap and wx_state == "clear":
			ground_wet = minf(ground_wet, 0.04)  # 验收晴天=干路面
		if snap and wx_state == "cloudy":
			ground_wet = minf(ground_wet, 0.35)  # 验收阴天=微湿, 非雨后湿透
		if snap:
			_wx_snap_blends()
	wx_until = p14_clock + (240 if wx_state == "clear" else (180 if wx_state == "cloudy" else 150))
	if not battle_active:
		battle_weather = wx_state

func _wx_next_state() -> String:
	var r := rng.randf()
	match wx_state:
		"rain":
			return "cloudy" if r < 0.65 else "clear"
		"cloudy":
			return "rain" if r < 0.35 else ("clear" if r < 0.80 else "cloudy")
		_:
			return "clear" if r < 0.45 else ("cloudy" if r < 0.85 else "rain")

func _wx_advance(minutes: float) -> void:
	# 按游戏分钟推进天气演变与湿润度(睡觉/战斗结算跳时同样走这里)
	var cursor := float(wx_last_clock)
	var remain := minutes
	while remain > 0.001:
		var step := minf(5.0, remain)
		remain -= step
		cursor += step
		if cursor >= float(wx_until):
			wx_state = _wx_next_state()
			wx_until = int(cursor) + rng.randi_range(90, 300)
			if not battle_active:
				battle_weather = wx_state
		if wx_state == "rain":
			# 雨中积水必然出现并增强: 约半小时湿透
			ground_wet = clampf(ground_wet + (1.0 - ground_wet) \
				* (1.0 - exp(-step / 28.0)) + step * 0.002, 0.0, 1.0)
		else:
			# 雨停后保留逐渐干涸: 白天晴干得快, 阴天/夜晚慢
			var day := float(_daynight_params_at(int(cursor))["day"])
			var tau := lerpf(360.0, 150.0, day) * (1.4 if wx_state == "cloudy" else 1.0)
			ground_wet *= exp(-step / tau)
			if ground_wet < 0.02:
				ground_wet = 0.0

func _wx_tick(dt: float) -> void:
	if wx_last_clock < 0:
		wx_last_clock = p14_clock
	var diff := p14_clock - wx_last_clock
	if diff > 0 and diff <= 2880:
		_wx_advance(float(diff))
	wx_last_clock = p14_clock
	# 雨势/云量平滑过渡(约6秒), 不跳变不频闪
	var rain_t := 1.0 if wx_state == "rain" else 0.0
	var cloud_t := 1.0 if wx_state == "cloudy" else (0.85 if wx_state == "rain" else 0.0)
	wx_rain_f = move_toward(wx_rain_f, rain_t, dt / 6.0)
	wx_cloud_f = move_toward(wx_cloud_f, cloud_t, dt / 6.0)

func _life_density(hour: float, cars: bool) -> float:
	# 城市作息密度: 夜深少/清晨渐增/白天与傍晚夜市时段多
	var keys := [[0.0, 0.22], [5.0, 0.22], [6.5, 0.45], [8.0, 0.85],
		[9.5, 1.0], [12.0, 1.0], [14.0, 0.92], [17.0, 0.95],
		[18.5, 1.0], [21.0, 0.95], [22.5, 0.65], [24.0, 0.30]]
	var d := 0.3
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if hour >= float(a[0]) and hour <= float(b[0]):
			var k := clampf((hour - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k)
			d = lerpf(float(a[1]), float(b[1]), k)
			break
	if cars:
		d *= 1.0 - 0.15 * wx_rain_f  # 雨天车流略减但仍通行(开灯减速)
	else:
		d *= (1.0 - 0.5 * wx_rain_f) * (1.0 - 0.1 * wx_cloud_f)  # 雨天行人明显减少
	return clampf(d, 0.05, 1.0)

func _daynight_params() -> Dictionary:
	return _daynight_params_at(p14_clock)

func _daynight_params_at(clock_min: int) -> Dictionary:
	# 真实世界时钟 -> 昼夜参数: 清晨/白天/黄昏/夜晚平滑过渡(smoothstep插值)
	# 关键帧 [小时, daylight, warm]: 5:00夜 6:30清晨 8:00白天 16:30白天 18:30黄昏 20:00夜
	var hour := fmod(float(clock_min), 1440.0) / 60.0
	var keys := [[0.0, 0.0, 0.0], [5.0, 0.0, 0.0], [6.5, 0.45, 1.0],
		[8.0, 1.0, 0.15], [16.5, 1.0, 0.10], [18.5, 0.42, 1.0],
		[20.0, 0.0, 0.15], [24.0, 0.0, 0.0]]
	var day := 0.0
	var warm := 0.0
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if hour >= float(a[0]) and hour <= float(b[0]):
			var k := clampf((hour - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k)
			day = lerpf(float(a[1]), float(b[1]), k)
			warm = lerpf(float(a[2]), float(b[2]), k)
			break
	# 太阳方位: 清晨在东(右+), 正午居中, 黄昏在西(左-); 夜晚月光偏左
	var side := clampf((12.5 - hour) / 6.0, -1.0, 1.0) if day > 0.01 else -0.4
	return {"hour": hour, "day": day, "warm": warm, "side": side}

func _window_lit_frac(hour: float) -> float:
	# 住宅窗亮灯比例: 白天近熄, 傍晚渐亮, 深夜只剩少数
	var keys := [[0.0, 0.30], [2.0, 0.14], [5.0, 0.10], [6.5, 0.22],
		[8.0, 0.05], [16.5, 0.06], [18.0, 0.55], [19.5, 0.85],
		[22.5, 0.72], [24.0, 0.30]]
	for i in keys.size() - 1:
		if hour >= float(keys[i][0]) and hour <= float(keys[i + 1][0]):
			var k := clampf((hour - float(keys[i][0]))
				/ maxf(float(keys[i + 1][0]) - float(keys[i][0]), 0.001), 0.0, 1.0)
			return lerpf(float(keys[i][1]), float(keys[i + 1][1]),
				k * k * (3.0 - 2.0 * k))
	return 0.1

func _collect_daynight() -> void:
	# 收集夜市+安全屋两处的真实光源与自发光材质(基底值), 昼夜只缩放不改资产;
	# 办公楼/地下/隧道等其他区域不收, 保持原样。战斗光源 bt_light 不收(冻结)。
	if dn_collected:
		return
	dn_collected = true
	var seen_mat := {}
	var stack: Array = [self]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if (n is OmniLight3D or n is SpotLight3D) and n != bt_light \
				and n != muzzle_light and n != tv_light:
			var li := n as Light3D
			var gp := li.global_position
			var kind := ""
			if gp.x >= 99.0 and gp.x < 112.8:
				kind = "indoor"
			elif gp.x >= 112.8 and gp.x < 118.0:
				kind = "window" if li.light_color.b > li.light_color.r + 0.2 else "terrace"
			elif gp.x >= -42.0 and gp.x <= 33.0 and gp.y >= -0.5:
				kind = "street"
			if kind != "" and li.light_energy > 0.01:
				dn_lights.append([li, li.light_energy, kind, li.light_color,
					fposmod(sin(gp.x * 12.9898 + gp.y * 3.7) * 43758.5453, 1.0)])
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			for si in mi.mesh.get_surface_count():
				var m := mi.get_active_material(si)
				if not (m is StandardMaterial3D):
					continue
				var sm := m as StandardMaterial3D
				if not sm.emission_enabled or sm.emission_energy_multiplier <= 0.35:
					continue
				if sm == tv_screen_mat or tv_mats.has(sm):
					continue
				var is_facade := false
				for fe in facade_mats:
					if fe[0] == sm:
						is_facade = true
				if is_facade:
					continue  # 住宅立面窗光走时段调度, 不跟招牌
				if seen_mat.has(sm.get_instance_id()):
					continue
				var gp2 := mi.global_position
				var kind2 := ""
				if gp2.x >= 99.0:
					if gp2.z < -8.0:
						kind2 = "city"  # 窗外城市灯火: 白天熄
					elif gp2.x >= 112.8:
						kind2 = "terrace"
					else:
						kind2 = "indoor"
				elif gp2.x >= -42.0 and gp2.x <= 33.0 and gp2.y >= -0.5:
					kind2 = "sign"
				if kind2 != "":
					seen_mat[sm.get_instance_id()] = true
					dn_emissives.append([sm, sm.emission_energy_multiplier, kind2,
					fposmod(sin(gp2.x * 12.9898 + gp2.y * 3.7) * 43758.5453, 1.0),
					sm.albedo_color])

func _apply_indoor_transition() -> void:
	# 光线/声场/空间过渡 + 昼夜光照(夜市+安全屋): indoor_factor 0=街道 1=室内,
	# 昼夜由真实时钟驱动; 战斗(bc->1)冻结回现行夜战光影, 不被昼夜改坏。
	var f := indoor_factor
	var bc := battle_cam
	if bc > 0.001 and not battle_mats_collected:
		_collect_battle_mats()
	var dn := _daynight_params()
	var d := float(dn["day"])
	var w := float(dn["warm"])
	dn_day = d
	dn_warm = w
	dn_side = float(dn["side"])
	# 天气光感: 阴=漫射灰光收方向光, 雨=更暗冷+招牌车灯白天点亮一部分
	var cloud := wx_cloud_f
	var rainf := wx_rain_f
	var d_eff := d * (1.0 - 0.38 * cloud) * (1.0 - 0.30 * rainf)
	# 各类光源昼夜系数: 白天招牌/路灯/摊位灯收光不抢, 黄昏逐步接管, 夜晚=现行值1
	# 城市灯光联动: 白天晴路灯/霓虹关(灯体在, 光晕光池辉光关, 招牌留色);
	# 阴雨部分店铺开灯(phase 子集); 黄昏按 phase 分区渐亮, 不同帧全开
	var darkness := clampf(1.0 - d_eff, 0.0, 1.0)
	var sign_f := clampf(lerpf(1.0, 0.03, d_eff), 0.0, 1.0)
	var street_f := clampf(lerpf(1.0, 0.04, d_eff), 0.0, 1.0)
	var shop_subset := maxf(rainf * d * 0.62, cloud * d * 0.34)
	var lamp_f := clampf(lerpf(1.0, 0.25, d_eff) + w * 0.10, 0.0, 1.0)
	var terrace_f := clampf(lerpf(1.0, 0.15, d_eff) + w * 0.10, 0.0, 1.0)
	var city_f := clampf(lerpf(1.0, 0.05, d_eff) + w * 0.08, 0.0, 1.0)
	var window_f := lerpf(1.0, 2.4, d_eff) + w * 0.5 * (1.0 - 0.6 * cloud)
	# 战斗冻结: 街面光源/招牌系数随 bc 回到夜战口径
	sign_f = lerpf(sign_f, 1.0, bc)
	street_f = lerpf(street_f, 1.0, bc)
	shop_subset *= (1.0 - bc)
	dn_sign_f = sign_f
	var battle_light_ids := {}
	for e in battle_lights:
		battle_light_ids[(e[0] as Object).get_instance_id()] = true
	var battle_em_ids := {}
	for e in battle_emissives:
		battle_em_ids[(e[0] as Object).get_instance_id()] = true
	for e in dn_lights:
		var li := e[0] as Light3D
		var kind := String(e[2])
		var fac := street_f
		if kind == "indoor":
			fac = lamp_f
		elif kind == "terrace":
			fac = terrace_f
		elif kind == "window":
			fac = window_f
			li.light_color = (e[3] as Color).lerp(Color(0.78, 0.86, 1.0), d_eff) \
				.lerp(Color(1.0, 0.62, 0.40), w * 0.55 * (1.0 - cloud)) \
				.lerp(Color(0.58, 0.64, 0.74), cloud * d * 0.5)
		if kind == "street" and bc < 0.5:
			var ph := float(e[4]) if e.size() > 4 else 0.0
			var gradual := clampf((darkness - 0.18 - ph * 0.42) / 0.30, 0.0, 1.0)
			fac = maxf(gradual, shop_subset if ph < 0.45 else 0.0)
			fac = lerpf(fac, 1.0, bc)
		if battle_light_ids.has(li.get_instance_id()):
			fac *= lerpf(1.0, 0.42, bc)  # 战斗背景光压暗一档突出人物(Hao 22:51)
		li.light_energy = float(e[1]) * fac
	for e in dn_emissives:
		var sm := e[0] as StandardMaterial3D
		var kind2 := String(e[2])
		var fac2 := sign_f
		if kind2 == "city":
			fac2 = city_f
		elif kind2 == "terrace":
			fac2 = terrace_f
		elif kind2 == "indoor":
			fac2 = lerpf(1.0, 0.55, d_eff)
		if kind2 == "sign" and bc < 0.5:
			var ph2 := float(e[3]) if e.size() > 3 else 0.0
			var gradual2 := clampf((darkness - 0.15 - ph2 * 0.45) / 0.30, 0.0, 1.0)
			fac2 = maxf(gradual2, shop_subset if ph2 < 0.45 else 0.0)
			fac2 = maxf(fac2, 0.03 * d)  # 白天招牌留自身颜色可读不发光
			fac2 = lerpf(fac2, 1.0, bc)
		if battle_em_ids.has(sm.get_instance_id()):
			fac2 *= lerpf(1.0, 0.32, bc)  # 战斗招牌压暗降饱和感(Hao 22:51)
		sm.emission_energy_multiplier = float(e[1]) * fac2
		if kind2 == "sign" and e.size() > 4:
			var ba: Color = e[4]
			var dim := lerpf(1.0, 0.52, d * (1.0 - clampf(fac2, 0.0, 1.0)))
			sm.albedo_color = Color(ba.r * dim, ba.g * dim, ba.b * dim, ba.a)
	# 住宅窗时段调度: 白天反光玻璃, 傍晚渐亮, 深夜只剩少数
	var hour_now := fmod(float(p14_clock), 1440.0) / 60.0
	var lit_frac := _window_lit_frac(hour_now)
	for we2 in residential_windows:
		var gm2 := we2[0] as StandardMaterial3D
		var on_k := clampf((lit_frac - float(we2[2])) / 0.12, 0.0, 1.0)
		gm2.emission_energy_multiplier = float(we2[1]) * on_k * lerpf(1.0, 0.85, bc)
		gm2.albedo_color = (we2[3] as Color).darkened(0.55).lerp(
			Color(0.55, 0.68, 0.82), d * (1.0 - on_k) * 0.8)
	for fe2 in facade_mats:
		var fm2 := fe2[0] as StandardMaterial3D
		var on_f := clampf((lit_frac + 0.15 - float(fe2[1])) / 0.25, 0.0, 1.0)
		fm2.emission_energy_multiplier = 0.45 * on_f * lerpf(1.0, 0.85, bc)
	for gm in apt_win_glass_mats:  # 安全屋窗玻璃: 白天透天光, 夜晚冷蓝微光
		var g := gm as StandardMaterial3D
		g.albedo_color = Color(0.55, 0.75, 0.95, 0.13).lerp(
			Color(0.82, 0.90, 0.98, 0.22), d_eff).lerp(
			Color(0.55, 0.62, 0.72, 0.20), cloud * d * 0.6).lerp(
			Color(1.0, 0.70, 0.48, 0.20), w * 0.5 * (1.0 - cloud))
	# 日/月方向光: 夜月光冷弱, 清晨黄昏低角度暖光, 白天高角度中性光; 战斗冻结回月光
	if sun_ref:
		var sun_col := Color(0.45, 0.58, 0.85).lerp(Color(1.0, 0.95, 0.88), d) \
			.lerp(Color(1.0, 0.55, 0.30), w * 0.5 * (1.0 - cloud)) \
			.lerp(Color(0.62, 0.68, 0.78), cloud * d * 0.55) \
			.lerp(Color(0.50, 0.58, 0.70), rainf * d * 0.4)
		dn_sun_col = sun_col
		sun_ref.light_color = sun_col.lerp(Color(0.45, 0.58, 0.85), bc)
		# 晴天方向光强+阴影实; 阴天漫射收方向光/阴影; 雨天再收
		var sun_day_e := 1.38 * (1.0 - 0.68 * cloud) * (1.0 - 0.28 * rainf)
		sun_ref.light_energy = lerpf(lerpf(0.38, sun_day_e, d) \
			+ w * 0.20 * (1.0 - cloud), 0.38, bc)
		# 晴天方向阴影实, 阴天漫射基本消失(非降亮度), 雨天再收
		sun_ref.shadow_opacity = clampf(lerpf(
			lerpf(0.28, 0.78, d) * (1.0 - 0.90 * cloud) * (1.0 - 0.55 * rainf),
			0.28, bc), 0.03, 0.72)
		# 真实太阳: 晨昏低角度(-24)长影, 正午高角度(-62)短影;
		# 方位清晨东/正午中/黄昏西, 阴影方向随之真实转动
		var elev := lerpf(-24.0, -62.0, clampf(d * (1.0 - w * 0.85), 0.0, 1.0))
		sun_ref.rotation_degrees = Vector3(
			lerpf(lerpf(-38.0, elev, d), -38.0, bc),
			lerpf(dn_side * -48.0, -24.0, bc), 0)
	if ground_mat:
		# 地面状态与探索一致进战斗(湿润度不冻结); 战斗只冻结光影口径
		ground_mat.set_shader_parameter("wetness", ground_wet)
		var rain_battle := 1.0 if battle_weather == "rain" else 0.0
		ground_mat.set_shader_parameter("rain_f", lerpf(rainf, rain_battle, bc))
		ground_mat.set_shader_parameter("refl_strength",
			lerpf(lerpf(1.35, 0.90, d_eff), 1.35, bc) * (0.35 + 0.65 * ground_wet))
		var noon_k := d * (1.0 - cloud) * (1.0 - rainf) * (1.0 - bc)
		ground_mat.set_shader_parameter("alb_lift",
			lerpf(lerpf(1.0, 0.95 - 0.10 * cloud - 0.08 * rainf, d), 1.0, bc) - 0.30 * noon_k)
		# 晴天阳光反光: 只白天晴(云量低/无雨)干地面; 阴天漫射收掉方向性反光,
		# 雨天/雨后走湿润度水坑, 夜晚无太阳反光, 战斗冻结口径不带入
		sun_gloss_f = d * pow(1.0 - cloud, 1.5) * (1.0 - rainf) \
			* (0.78 + 0.42 * w) * (1.0 - bc)
		ground_mat.set_shader_parameter("sun_gloss", sun_gloss_f)
		ground_mat.set_shader_parameter("sun_color", dn_sun_col)
		ground_mat.set_shader_parameter("sun_side", dn_side)
		ground_mat.set_shader_parameter("sun_low", w)
	if env_ref:
		# 环境光: 街道夜冷蓝/白天阴天蓝灰/晨昏暖; 室内夜暖压/白天自然窗光中性
		var amb_street := Color(0.30, 0.38, 0.55).lerp(Color(0.62, 0.70, 0.82), d_eff) \
			.lerp(Color(0.85, 0.55, 0.38), w * 0.28 * (1.0 - cloud)) \
			.lerp(Color(0.52, 0.56, 0.62), cloud * d * 0.55) \
			.lerp(Color(0.36, 0.42, 0.52), rainf * d * 0.45)
		var amb_indoor := Color(0.42, 0.30, 0.20).lerp(Color(0.62, 0.64, 0.62), d_eff) \
			.lerp(Color(0.88, 0.62, 0.42), w * 0.35 * (1.0 - cloud))
		env_ref.ambient_light_color = amb_street.lerp(amb_indoor, f) \
			.lerp(Color(0.30, 0.38, 0.55), bc)
		env_ref.ambient_light_energy = lerpf(
			lerpf(lerpf(0.52, 0.88 - 0.10 * cloud - 0.16 * rainf, d),
				lerpf(1.35, 1.10 - 0.10 * cloud, d), f), 0.52, bc)  # 室内ambient抬高: shaded人物吃暖环境光不全黑
		var bg_street := Color(0.012, 0.02, 0.038).lerp(Color(0.34, 0.44, 0.56), d_eff) \
			.lerp(Color(0.62, 0.38, 0.30), w * 0.35 * (1.0 - cloud)) \
			.lerp(Color(0.42, 0.46, 0.52), cloud * d * 0.6) \
			.lerp(Color(0.24, 0.30, 0.38), rainf * d * 0.55)
		var bg_indoor := Color(0.05, 0.035, 0.02).lerp(Color(0.36, 0.38, 0.40), d_eff) \
			.lerp(Color(0.55, 0.36, 0.26), w * 0.45 * (1.0 - cloud))
		env_ref.background_color = bg_street.lerp(bg_indoor, f) \
			.lerp(Color(0.012, 0.02, 0.038), bc)
		env_ref.fog_light_color = Color(0.045, 0.07, 0.11) \
			.lerp(Color(0.42, 0.50, 0.60), d_eff) \
			.lerp(Color(0.55, 0.36, 0.28), w * 0.5 * (1.0 - cloud)) \
			.lerp(Color(0.46, 0.50, 0.56), cloud * d * 0.5)
		var rain_w := 1.0 if battle_weather == "rain" else 0.0
		# 雾: 白天散开(雨天仍留湿雾), 室内近无雾, 战斗原口径
		env_ref.fog_density = lerpf(
			lerpf(lerpf(0.011, 0.006, d) + cloud * d * 0.004 + rainf * 0.010,
				0.002, f),
			lerpf(0.010, 0.020, rain_w), bc)
		env_ref.tonemap_exposure = lerpf(
			lerpf(lerpf(1.12, 0.96, d) + w * 0.02 - rainf * d * 0.06,
				lerpf(0.96, 1.0, d), f),
			lerpf(0.86, 0.80, rain_w), bc)  # 战斗整体暗一档,人物调制补偿
		env_ref.adjustment_saturation = lerpf(
			lerpf(1.10, 0.94, d) + w * 0.06 * (1.0 - cloud)
			- cloud * d * 0.16 - rainf * d * 0.08, 0.62, bc)  # 战斗背景降饱和
		env_ref.adjustment_contrast = lerpf(
			lerpf(1.13, 1.04, d) - cloud * d * 0.05, 1.00, bc)
		env_ref.glow_intensity = lerpf(
			lerpf(0.44, 0.16, d_eff) + rainf * d * 0.12, 0.36, bc)  # 战斗辉光抬: 拼刀火星发光体进HDR辉光
		env_ref.glow_strength = lerpf(
			lerpf(0.64, 0.30, d_eff) + rainf * d * 0.15, 0.58, bc)
		if rain_ref:
			rain_ref.visible = (battle_active and battle_weather == "rain") \
				or (not battle_active and f < 0.5 and wx_rain_f > 0.04)
			# 发射器按4米量化跟随 + amount只在变化时写: 每帧改amount会重置粒子,
			# 每帧跟相机x会让雨丝整体横跳, 两者都是满屏闪烁源
			var rx := cam.position.x if cam else BT_ARENA_X
			rain_ref.position.x = floorf(rx / 4.0) * 4.0 + 2.0
			var want_amt := 900 if (battle_active and battle_weather == "rain") \
				else clampi(int(round(420.0 * wx_rain_f / 70.0)) * 70, 70, 420)
			if rain_ref.amount != want_amt:
				rain_ref.amount = want_amt
	# BAR灯光联动: 白天晴窗光为主暖灯收, 阴雨店铺开灯, 黄昏逐步暖灯接管, 夜晚暖绿琥珀
	var bar_lamp_f := clampf(lerpf(1.0, 0.30, d_eff) + shop_subset * 0.75
		+ w * 0.18, 0.0, 1.0)
	for e in bar_lights:
		var li2 := e[0] as Light3D
		var kind3 := String(e[2])
		var fac3 := bar_lamp_f
		if kind3 == "window":
			fac3 = lerpf(0.35, 2.1, d_eff) + w * 0.35 * (1.0 - cloud)
			li2.light_color = Color(0.58, 0.66, 0.90).lerp(
				Color(0.86, 0.91, 1.0), d_eff).lerp(
				Color(1.0, 0.64, 0.42), w * 0.5 * (1.0 - cloud)).lerp(
				Color(0.55, 0.62, 0.72), cloud * d * 0.5)
		elif kind3 == "neon":
			fac3 = clampf(1.0 - d_eff + rainf * d * 0.4, 0.0, 1.0)
		li2.light_energy = float(e[1]) * fac3 * f
	for e in bar_emissives:
		var sm2 := e[0] as StandardMaterial3D
		var kind4 := String(e[2])
		if kind4 == "warm":
			sm2.emission_energy_multiplier = float(e[1]) * bar_lamp_f
		elif kind4 == "neon":
			sm2.emission_energy_multiplier = float(e[1]) * clampf(
				1.0 - d_eff + rainf * d * 0.45, 0.04, 1.0)
	# 诊所灯光联动: 荧光白天收夜晚亮, 窗光随昼夜, 地下恒冷白低照度
	var clinic_fluor_f := clampf(lerpf(1.0, 0.45, d_eff) + w * 0.2, 0.0, 1.0)
	for e in clinic_lights:
		var li3 := e[0] as Light3D
		var kind5 := String(e[2])
		var fac5 := clinic_fluor_f
		if kind5 == "window":
			fac5 = lerpf(0.30, 1.9, d_eff) + w * 0.3 * (1.0 - cloud)
		elif kind5 == "warm":
			fac5 = bar_lamp_f
		elif kind5 == "fluor_b":
			fac5 = 1.0
		li3.light_energy = float(e[1]) * fac5 * f
	for e in clinic_emissives:
		var sm3 := e[0] as StandardMaterial3D
		sm3.emission_energy_multiplier = float(e[1]) * \
			(1.0 if String(e[2]) == "fluor_b" else clinic_fluor_f)
	# 杂货暖荧光: 白天收/阴雨开/夜晚暖, 冷柜冷光恒定, 储藏室暗
	var ali_fluor_f := clampf(lerpf(1.0, 0.42, d_eff) + shop_subset * 0.5
		+ w * 0.2, 0.0, 1.0)
	for e in ali_lights:
		var li4 := e[0] as Light3D
		var kind6 := String(e[2])
		var fac6 := ali_fluor_f
		if kind6 == "window":
			fac6 = lerpf(0.30, 1.9, d_eff) + w * 0.3 * (1.0 - cloud)
		elif kind6 == "warm":
			fac6 = bar_lamp_f
		elif kind6 in ["cold", "store"]:
			fac6 = 1.0
		li4.light_energy = float(e[1]) * fac6 * f
	for e in ali_emissives:
		var sm4 := e[0] as StandardMaterial3D
		sm4.emission_energy_multiplier = float(e[1]) * \
			(1.0 if String(e[2]) in ["cold", "store"] else ali_fluor_f)
	# 维修铺: 顶灯白天收/夜晚亮, 工作灯暖恒定, 工房恒暗
	for e in rep_lights:
		var li5 := e[0] as Light3D
		var kind7 := String(e[2])
		var fac7 := ali_fluor_f
		if kind7 == "window":
			fac7 = lerpf(0.30, 1.9, d_eff) + w * 0.3 * (1.0 - cloud)
		elif kind7 in ["warm", "work"]:
			fac7 = 1.0
		li5.light_energy = float(e[1]) * fac7 * f
	for e in rep_emissives:
		var sm5 := e[0] as StandardMaterial3D
		sm5.emission_energy_multiplier = float(e[1]) * \
			(1.0 if String(e[2]) in ["warm", "work"] else ali_fluor_f)
	if safe_front_mat:
		safe_front_mat.albedo_color.a = lerpf(1.0, 0.13, f)
	if safe_win_mat:
		safe_win_mat.albedo_color.a = lerpf(0.92, 0.07, f)
		safe_win_mat.emission_energy_multiplier = lerpf(0.55, 0.05, f) * city_f
	if rain_filter:
		rain_filter.cutoff_hz = lerpf(9000.0, 420.0, f)
	# 雨声由 _update_audio_mix 按雨势交叉淡化(室内低通闷化), 不在此硬切
	if room_player:
		room_player.volume_db = -60.0
	if safe_door_pivot:
		safe_door_pivot.rotation.y = lerpf(safe_door_pivot.rotation.y,
			deg_to_rad(-104) if safe_door_open else 0.0, 0.14)

func _collect_battle_mats() -> void:
	battle_mats_collected = true
	var seen := {}
	var stack: Array = [self]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is OmniLight3D and n != bt_light:
			var li := n as OmniLight3D
			if li.light_energy > 0.05 and absf(li.global_position.x - bt_arena_x) < 16.0:
				battle_lights.append([li, li.light_energy])
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			for si in mi.mesh.get_surface_count():
				var m := mi.get_active_material(si)
				if m is StandardMaterial3D:
					var sm := m as StandardMaterial3D
					if sm.emission_enabled and sm.emission_energy_multiplier > 0.7 \
							and sm != neon_mat and not tv_mats.has(sm) \
							and not seen.has(sm.get_instance_id()):
						seen[sm.get_instance_id()] = true
						battle_emissives.append([sm, sm.emission_energy_multiplier])

func _near_shop_door() -> bool:
	if hero_level != 0:
		return false
	for dx in SHOP_DOORS:
		if abs(hero_x - float(dx)) < 0.62:
			return true
	return false

func _move_hero_z(dz: float) -> void:
	if hero_level in [9, 11]:
		var rnz := clampf(hero_rep_z - dz, 0.30, _rep_d() - 0.35)
		if not _rep_blocked(hero_x - _rep_origin(), rnz):
			hero_rep_z = rnz
		return
	if hero_level in [8, 10]:
		var anz := clampf(hero_ali_z - dz, 0.30, _ali_d() - 0.35)
		if not _ali_blocked(hero_x - _ali_origin(), anz):
			hero_ali_z = anz
		return
	if hero_level in [6, 7]:
		var cnz := clampf(hero_clinic_z - dz, 0.30, _clinic_d() - 0.35)
		if not _clinic_blocked(hero_x - _clinic_origin(), cnz):
			hero_clinic_z = cnz
		return
	# BAR室内 W 向店内(图纸z增大)/S 向门口, 家具碰撞在 _bar_blocked
	if hero_level == 5:
		var nz := clampf(hero_bar_z - dz, 0.30, BAR_D - 0.35)
		if not _bar_blocked(hero_x - BAR_X, nz):
			hero_bar_z = nz
		return
	# 店门前 W 走入凹门廊一小步（至门槛内 z=-3.95），S 退回；非门前不可穿墙
	if hero_level != 0:
		return
	if dz < 0.0 and not _near_shop_door():
		return
	hero_zoff = clampf(hero_zoff + dz, -3.95, 0.0)

func _try_interact() -> void:
	# E：BAR门进出 / 安全屋门 / 后巷进出 / 铁门（地下侧）
	if hero_level == 5 and hero_x < BAR_X + 1.6 and hero_bar_z < 1.3:
		_exit_bar()
		return
	if hero_level == 6 and hero_x < CLINIC_X + 1.6 and hero_clinic_z < 1.3:
		_exit_clinic()
		return
	if hero_level == 8 and hero_x < ALI_X + 1.6 and hero_ali_z < 1.3:
		_exit_ali()
		return
	if hero_level == 9 and hero_x < REP_X + 1.6 and hero_rep_z < 1.3:
		_exit_rep()
		return
	if hero_level == 0 and abs(hero_x + 23.8) < 1.2:
		_enter_rep()
		return
	if hero_level == 0 and abs(hero_x - 12.9) < 1.2:
		_enter_ali()
		return
	if hero_level == 0 and abs(hero_x + 13.6) < 1.2:
		_enter_bar()
		return
	if hero_level == 0 and abs(hero_x - 1.9) < 1.2:
		_enter_clinic()
		return
	if hero_level == 0 and abs(hero_x - APT_DOOR_X) < 1.2:
		safe_door_open = true
		hero_level = 3
		hero_x = APT_X + 0.85
		hero_floor = 0.0
		_apply_level_visibility()
		print("ENTER APARTMENT from street door")
	elif hero_level == 3 and hero_x < APT_X + 1.3:
		hero_level = 0
		hero_x = APT_DOOR_X
		hero_zoff = 0.0
		hero_floor = 0.0
		_apply_level_visibility()
		print("EXIT APARTMENT to street")
	elif hero_level == 0 and abs(hero_x - MANHOLE_X) < 1.1 and door_open:
		hero_level = 2  # 阴井盖已从地下打开：E 爬梯下地下
		hero_x = -44.3
		hero_floor = _floor_y()
		_apply_level_visibility()
		print("STREET MANHOLE -> UNDERGROUND")
	elif hero_level == 0 and abs(hero_x - ALLEY_X) < 1.1:
		hero_level = 2
		hero_floor = _floor_y()
		_apply_level_visibility()
		print("ALLEY -> UNDERGROUND x=", hero_x)
	elif hero_level == 2 and abs(hero_x - ALLEY_X) < 1.1:
		hero_level = 0
		hero_floor = 0.0
		_apply_level_visibility()
		print("ALLEY -> NIGHT MARKET x=", hero_x)
	else:
		_try_open_door()

func _run_scripted_demo() -> void:
	# safedemo：街道→开门→进安全屋室内（光线/声场过渡）；alleydemo：夜市→后巷→地下汇合
	demo_frame += 1
	var f := demo_frame
	if safedemo:
		if f == 1:
			hero_level = 0; hero_x = -25.0; safe_door_open = false
		if f == 16:
			_try_interact()  # A楼门 E 进公寓
		if f < 16:
			_move_hero(-0.23)
		elif f >= 34 and f < 62:
			_move_hero(0.23)
	elif alleydemo:
		if f == 1:
			hero_level = 0; hero_x = 0.6
		if f == 30:
			_try_interact()  # E 进后巷
		if f < 30:
			_move_hero(0.20)
		elif f >= 38 and f < 72:
			_move_hero(0.23)
	cam_floor = lerpf(cam_floor, hero_floor, 0.12)
	_set_state(f / 10.0)
	if f >= 6:
		DirAccess.make_dir_recursive_absolute("res://capture")
		var prefix := "safeframe" if safedemo else "alleyframe"
		get_viewport().get_texture().get_image().save_png(
			"res://capture/%s_%03d.png" % [prefix, f - 5])
	if safedemo and f == 70:
		get_viewport().get_texture().get_image().save_png("res://safehouse.png")
	if alleydemo and f == 24:
		get_viewport().get_texture().get_image().save_png("res://alley.png")
	if f > 78:
		print("SCRIPTED DEMO DONE ", "safe" if safedemo else "alley",
			" x=", hero_x, " level=", hero_level, " indoor=", indoor_factor)
		get_tree().quit()

# ================= 安全屋公寓（Hao layout.png 严格布置） =================
# 14.5m宽 × 3.6m深 × 净高2.7m，六区自左至右：
# 玄关0-1.6 / 卫生间1.6-3.7 / 厨房餐桌3.7-6.6 / 起居书桌6.6-9.5 /
# 卧室9.5-15.3（2026-12-25 Hao扩大一倍，原2.9m->5.8m）/ 阳台15.3-20.3。
# 前墙剖开、家具后侧、主角前侧连续通行带≥1.1m、门口≥0.9m。
# 白点16个（游戏内无编号无常驻文字），点击自动走位转向；
# 本批只验收空间与通行，人物交互动作下一批。
const APT_X := 100.0
var apt_root: Node3D
var apt_dots: Array = []  # v25 {pos,stand,face,rect,outlines,omats,ocol,orange_id}
var apt_furn_refs := {}  # v25 互动物件实体引用（描边复制网格用）
var bar_furn_refs := {}  # 家具编辑: 酒吧家具稳定ID引用
var furn_editor: CanvasLayer  # 轻量家具摆放编辑(开发者开关, 正式不加载界面)
var furn_top_view := false
var furn_anchor_delta := {}  # id -> Vector3 坐姿/站位锚点累计偏移
var bar_fp_dyn: Array = []  # 酒吧碰撞footprint动态版(编辑同步)
var furntest := false
var furndemo := false
var furndemo_frame := 0
var apt_target := -1.0
var apt_face := 1
var aptdemo := false
var apttest := false
var rain_ref: GPUParticles3D
var dust_ref: GPUParticles3D
var loop_root_ref: Node3D

func _apt_emissive(c: Color, e: float) -> StandardMaterial3D:
	var m := mat_color(c, 0.5)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m

func _pbr_mat(name: String, uv := Vector3.ONE, tint := Color.WHITE,
		rough_mul := 1.0) -> StandardMaterial3D:
	var base := "res://assets_p0/materials/" + name + "/"
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(base + "albedo.png")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(base + "normal_gl.png")  # OpenGL Y+
	m.roughness_texture = load(base + "roughness.png")
	m.roughness = rough_mul
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.uv1_scale = uv
	return m

func _furn(parent: Node, name: String, x: float, z: float, scale_f := 2.0,
		rot_y := 0.0, y := 0.0, desat := 0.35,
		tint := Color(0.72, 0.70, 0.68), rough_min := 0.66) -> Node3D:
	# 家具等比放大1.18: x/z 在此放大, y 由 apt_root.scale.y=1.18 统一放大
	var inst := _glb_instance("res://assets_p0/furniture/" + name + ".glb")
	inst.position = Vector3(APT_X + x, y, z)
	inst.rotation.y = rot_y
	inst.scale = Vector3(scale_f * 1.18, scale_f, scale_f * 1.18)
	parent.add_child(inst)
	_tune_glb(inst, L_WORLD, desat, rough_min, tint)
	return inst

# ================= v25 安全屋描边（Hao 定：白色涟漪点慢闪代替白点） =================
# 家具真轮廓：复制网格+法线外扩着色器（背面剔除正面，只露轮廓边）；
# 无实体/贴花物件：边框或放大光晕副本。点击判物件矩形（+手指余量），
# 处理完描边消失（v24 规则）；黄色感叹号=线索/搜查，与白涟漪点区分，
# 同物件黄感叹号在场时白涟漪点让位。街道白点暂不变。
const OUTLINE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_front, blend_mix, depth_draw_never;
uniform vec4 col : source_color = vec4(1.0);
uniform float width = 0.034;
void vertex() { VERTEX += NORMAL * width; }
void fragment() { ALBEDO = col.rgb; ALPHA = col.a; }
"""

func _outline_shader_mat(col: Color) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = OUTLINE_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("col", col)
	m.render_priority = 10
	return m

func _outline_std_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	m.render_priority = 10
	return m

func _outline_meshes(node: Node, mat: Material, out: Array) -> void:
	var targets: Array = []
	_collect_meshes(node, targets)
	for mi in targets:
		var dup := MeshInstance3D.new()
		dup.mesh = (mi as MeshInstance3D).mesh
		dup.material_override = mat
		dup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dup.layers = L_WORLD
		dup.visible = false
		(mi as MeshInstance3D).add_child(dup)
		out.append(dup)

func _collect_meshes(node: Node, out: Array) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		out.append(node)
	for c in node.get_children():
		_collect_meshes(c, out)

func _outline_frame(spec: Array, mat: Material, out: Array) -> void:
	# spec=[cx(公寓内), cy, w, h, z] 竖直边框；spec[5]=true 时平躺地面
	var cx: float = spec[0]; var cy: float = spec[1]
	var w: float = spec[2]; var h: float = spec[3]; var z: float = spec[4]
	var flat: bool = spec.size() > 5 and bool(spec[5])
	var th := 0.035
	var edges := [
		[Vector3(APT_X + cx, cy + h / 2.0, z), Vector3(w + th, th, th)],
		[Vector3(APT_X + cx, cy - h / 2.0, z), Vector3(w + th, th, th)],
		[Vector3(APT_X + cx - w / 2.0, cy, z), Vector3(th, h, th)],
		[Vector3(APT_X + cx + w / 2.0, cy, z), Vector3(th, h, th)]]
	if flat:  # 地面边框：cy 为地面高度，h 为纵深
		edges = [
			[Vector3(APT_X + cx, cy, z - h / 2.0), Vector3(w + th, th, th)],
			[Vector3(APT_X + cx, cy, z + h / 2.0), Vector3(w + th, th, th)],
			[Vector3(APT_X + cx - w / 2.0, cy, z), Vector3(th, th, h)],
			[Vector3(APT_X + cx + w / 2.0, cy, z), Vector3(th, th, h)]]
	for e in edges:
		var b := box(apt_root, e[0], e[1], mat)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visible = false
		out.append(b)

func _outline_halo(src: MeshInstance3D, mat: Material, out: Array,
		scale_f := 1.45, dz := -0.012, dy := 0.0) -> void:
	# 贴花描边：同贴花放大副本垫底，只露一圈光晕边
	var dup := MeshInstance3D.new()
	dup.mesh = src.mesh
	dup.material_override = mat
	dup.transform = src.transform
	dup.scale = src.scale * scale_f
	dup.position += Vector3(0, dy, dz)
	dup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dup.layers = L_WORLD
	dup.visible = false
	src.get_parent().add_child(dup)
	out.append(dup)

func _make_outlines(refs: Array, frames: Array, col: Color,
		frame_refs: Array = []) -> Dictionary:
	# 网格轮廓描边 + 紧贴 AABB 的描边框双层：部分 GLB 是开放网格，
	# 单靠倒 hull 描边会缺边，框保证物件轮廓一眼可辨、方便点。
	var nodes: Array = []
	var mats: Array = []
	if refs.size() > 0:
		var sm := _outline_shader_mat(col)
		mats.append(sm)
		for r in refs:
			if r is Node:
				_outline_meshes(r, sm, nodes)
	var all_frames := frames.duplicate()
	var frs: Array = frame_refs if frame_refs.size() > 0 else refs
	for r in frs:
		if not (r is Node):
			continue
		var bb := AABB()
		var first := true
		var ms: Array = []
		_collect_meshes(r, ms)
		for mi in ms:
			var ga: AABB = (mi as MeshInstance3D).global_transform \
				* (mi as MeshInstance3D).get_aabb()
			bb = ga if first else bb.merge(ga)
			first = false
		if not first and bb.size.x > 0.03 and bb.size.y > 0.03:
			all_frames.append([bb.get_center().x - APT_X,
				bb.get_center().y, bb.size.x + 0.05, bb.size.y + 0.05,
				bb.end.z + 0.03])
	if all_frames.size() > 0:
		var fm := _outline_std_mat(col)
		mats.append(fm)
		for f in all_frames:
			_outline_frame(f, fm, nodes)
	return {"nodes": nodes, "mats": mats}

func _make_ripple(pos: Vector3, col: Color) -> Dictionary:
	# Hao 2026-12-25 00:33: 安全屋/线索点同户外小圆点+慢扩散圈,
	# 颜色由shader col染(白/黄), anim_t在_outline_alpha推进
	var cm := _ripple_mat(fposmod(pos.x * 0.173 + pos.y * 0.31, 1.0))
	cm.set_shader_parameter("col", Color(col.r, col.g, col.b, 0.95))
	var dot := _mark_quad(cm, true)
	dot.position = pos
	dot.set_meta("ripple", 0)
	dot.set_meta("base_y", pos.y)
	add_child(dot)
	return {"nodes": [dot], "mats": [cm]}

func _outline_alpha(d: Dictionary, a: float,
		col_override := Color.TRANSPARENT) -> void:
	var col: Color = col_override if col_override.a > 0.0 \
		else d.get("ocol", Color.WHITE)
	for m in d.get("omats", []):
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("col",
				Color(col.r, col.g, col.b, a))
			(m as ShaderMaterial).set_shader_parameter("anim_t", t_now)
		elif m is StandardMaterial3D:
			(m as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, a)
	for sp in d.get("sprite_outlines", []):
		(sp as Sprite3D).modulate = Color(col.r, col.g, col.b, a)
	# 圆点不浮动, 只扩散圈动画(shader anim_t)
	for n in d.get("outlines", []):
		var node := n as Node3D
		if node.has_meta("ripple"):
			node.position.y = float(node.get_meta("base_y"))

func _outline_visible(d: Dictionary, vis: bool) -> void:
	for n in d.get("outlines", []):
		var node := n as Node3D
		var v := vis
		if node.has_meta("kind"):
			# 尸体描边：遗体在描映月，处理后改描血迹，清血后全消失
			if String(node.get_meta("kind")) == "woman" and corpse_handled:
				v = false
			if String(node.get_meta("kind")) == "blood" and not corpse_handled:
				v = false
		node.visible = v

func _sprite_outlines(col: Color) -> Array:
	var out: Array = []
	for off in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1),
			Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var sp := Sprite3D.new()
		sp.pixel_size = 0.012
		sp.offset = Vector2(-4, 0)
		sp.shaded = true  # 店员同经场景光照
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.layers = L_WORLD
		sp.modulate = col
		sp.visible = false
		sp.set_meta("off", off * 0.034)
		add_child(sp)
		out.append(sp)
	return out

func _sprite_outline_sync(copies: Array, alpha: float, vis: bool,
		geometry_only := false) -> void:
	if not woman:
		return
	for sp in copies:
		var s3 := sp as Sprite3D
		s3.texture = woman.texture
		s3.flip_h = woman.flip_h
		s3.pixel_size = woman.pixel_size
		s3.offset = woman.offset
		var off: Vector2 = s3.get_meta("off")
		s3.position = woman.position + Vector3(off.x, off.y, -0.02)
		if not geometry_only:
			s3.modulate.a = alpha
			s3.visible = vis and woman.visible

func _screen_rect(rect: Vector4, z: float) -> Rect2:
	# 物件世界矩形 -> 屏幕矩形（手指余量 20px，方便点物件本身）
	var a := cam.unproject_position(Vector3(APT_X + rect.x - rect.z / 2.0,
		rect.y - rect.w / 2.0, z))
	var b := cam.unproject_position(Vector3(APT_X + rect.x + rect.z / 2.0,
		rect.y + rect.w / 2.0, z))
	var r := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)),
		Vector2(absf(b.x - a.x), absf(b.y - a.y)))
	return r.grow(20.0)

func _apt_dot(stand: float, face: int, rect: Vector4, z: float,
		refs: Array = [], frames: Array = [], orange_id := "",
		frame_refs: Array = []) -> void:
	var made := _make_ripple(Vector3(APT_X + rect.x, rect.y * 1.18, z + 0.55),
		Color(1, 1, 1))  # 白点涟漪, 不再白线描边
	apt_dots.append({"pos": Vector3(APT_X + rect.x, rect.y, z),
		"stand": APT_X + stand, "face": face, "rect": rect, "z": z,
		"outlines": made["nodes"], "omats": made["mats"],
		"ocol": Color(1, 1, 1), "orange_id": orange_id, "refs": refs,
		"sprite_outlines": []})

func _build_apartment() -> void:
	apt_root = Node3D.new()
	apt_root.name = "Apartment"
	apt_root.scale.y = 1.18  # 室内建筑/家具等比放大: 层高2.7->3.19, 人物不再比家具大
	add_child(apt_root)
	var plaster := _pbr_mat("interior_worn_plaster", Vector3(4.5, 1, 1),
		Color(0.80, 0.74, 0.66))
	var plaster_cool := _pbr_mat("interior_worn_plaster", Vector3(1.2, 1, 1),
		Color(0.82, 0.90, 0.98))
	var wood_floor := _pbr_mat("interior_wood_floor", Vector3(5, 1.4, 1),
		Color(0.72, 0.66, 0.60))
	var tile := _pbr_mat("bathroom_blue_tile", Vector3(1.4, 1, 1),
		Color(0.62, 0.74, 0.84))
	# 地砖专用：砖格更小、色压暗偏灰蓝、湿面低粗糙反光（与墙砖区分）
	var floor_tile := _pbr_mat("bathroom_blue_tile", Vector3(3.2, 2.6, 1),
		Color(0.46, 0.56, 0.66), 0.42)
	var conc := _mat_tex("bench_concrete", 0.9)
	var dark := mat_color(Color(0.10, 0.10, 0.12), 0.95)
	# 地面：木地板全屋 + 卫生间瓷砖段 + 阳台混凝土段
	box(apt_root, Vector3(APT_X + 7.65, -0.05, 0), Vector3(15.3, 0.1, 3.6), wood_floor)
	# 卫生间防水地砖段：与木地板齐平（顶面 y=0.012 微高防溢水），
	# 两侧门口石材门槛分界、淋浴/池前湿痕反光、地漏、墙脚踢脚砖
	box(apt_root, Vector3(APT_X + 2.65, -0.004, 0), Vector3(2.1, 0.032, 3.6),
		floor_tile)
	var stone := mat_color(Color(0.32, 0.33, 0.36), 0.55)
	for tx in [1.6, 3.7]:  # 门槛：门口段 z[-0.25,1.8]，挡水+材质分界
		box(apt_root, Vector3(APT_X + tx, 0.016, 0.78),
			Vector3(0.16, 0.032, 2.05), stone)
	box(apt_root, Vector3(APT_X + 2.65, 0.05, -1.70), Vector3(2.1, 0.10, 0.05),
		floor_tile)  # 后墙踢脚砖
	var bath_wet := StandardMaterial3D.new()
	bath_wet.albedo_color = Color(0.62, 0.78, 0.95, 0.16)
	bath_wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bath_wet.roughness = 0.05
	bath_wet.metallic = 0.1
	for spec in [[2.45, -0.55, 1.15, 1.5], [3.05, -0.75, 0.85, 0.95],
			[2.85, 0.15, 0.7, 0.8]]:  # 淋浴前/池前/门口湿痕
		var wq := quad(apt_root, Vector3(APT_X + spec[0], 0.016, spec[1]),
			Vector2(spec[2], spec[3]), bath_wet)
		wq.rotation.x = -PI / 2.0
	var drain_m := mat_color(Color(0.16, 0.17, 0.19), 0.35)
	drain_m.metallic = 0.7
	var drain := MeshInstance3D.new()
	var dcyl := CylinderMesh.new()
	dcyl.top_radius = 0.075
	dcyl.bottom_radius = 0.075
	dcyl.height = 0.012
	dcyl.material = drain_m
	drain.mesh = dcyl
	drain.position = Vector3(APT_X + 2.30, 0.016, -0.42)  # 淋浴区地漏
	drain.layers = L_WORLD
	apt_root.add_child(drain)
	for i in 4:  # 地漏格栅
		box(apt_root, Vector3(APT_X + 2.30, 0.023, -0.465 + i * 0.03),
			Vector3(0.11, 0.004, 0.012), stone)
	# 大露台板：x15.3-20.3 向东扩、向镜头加深至z=3.4，下方高空悬挑
	box(apt_root, Vector3(APT_X + 17.80, -0.10, 0.8), Vector3(5.0, 0.2, 5.2), conc)
	for i in 6:  # 木地板条
		box(apt_root, Vector3(APT_X + 17.80, 0.012, -1.35 + i * 0.86),
			Vector3(4.9, 0.025, 0.78), wood_floor)
	# 后墙（净高2.7）+ 卫生间瓷砖墙面 + 天花（后半，剖面）
	box(apt_root, Vector3(APT_X + 7.65, 1.35, -1.85), Vector3(15.3, 2.7, 0.18), plaster)
	box(apt_root, Vector3(APT_X + 2.65, 1.35, -1.74), Vector3(2.1, 2.7, 0.06), tile)
	box(apt_root, Vector3(APT_X + 7.65, 2.78, -0.9), Vector3(15.3, 0.16, 1.9), dark)
	# 西墙（玄关，捷径栅门在西端）/ 阳台东端无墙
	box(apt_root, Vector3(APT_X - 0.05, 1.35, -0.9), Vector3(0.18, 2.7, 1.9), plaster)
	# 隔断：卫生间两侧、卧室西侧——后段封死，前侧留≥0.9m门口，真实门洞
	for px in [1.6, 3.7, 9.5]:
		box(apt_root, Vector3(APT_X + px, 1.35, -1.05), Vector3(0.14, 2.7, 1.6),
			plaster_cool if px < 4.0 else plaster)
		box(apt_root, Vector3(APT_X + px, 2.5, 0.65), Vector3(0.14, 0.4, 1.5),
			plaster_cool if px < 4.0 else plaster)
	# 前墙全删(Hao 2026-12-25, 同店铺干净规矩): 玻璃/窗框竖棂/上下墙/两端短墙全删,
	# 只留隔断结构柱与门洞(上方隔断), 画面干净开阔, 家具电视剧情站位不动
	# 窗外冷色霓虹城市背景（起居/卧室窗 + 阳台远望共用）
	var city := mat_color(Color(0.055, 0.075, 0.11), 1.0)
	var city2 := mat_color(Color(0.04, 0.055, 0.085), 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for spec in [[4.0, 9.0, -18.0], [8.5, 12.0, -20.0], [13.0, 10.0, -17.0],
			[17.5, 13.0, -19.0], [21.5, 9.0, -16.0]]:
		box(apt_root, Vector3(APT_X + spec[0], spec[1] / 2.0 - 7.0, spec[2]),
			Vector3(5.2, spec[1], 3.0), city if int(spec[0]) % 2 == 0 else city2)
		for w in 26:
			if rng.randf() < 0.45:
				continue
			var warm := rng.randf() < 0.7
			var wm := _apt_emissive(Color(1.0, 0.72, 0.42) if warm
				else Color(0.55, 0.85, 1.0), rng.randf_range(0.30, 0.75))
			quad(apt_root, Vector3(APT_X + spec[0] + rng.randf_range(-2.3, 2.3),
				rng.randf_range(-6.0, spec[1] - 7.5), spec[2] + 1.53),
				Vector2(0.20, 0.30), wm)
	# 地标塔红光（阳台可见）
	var strip := mat_color(Color(0.08, 0.03, 0.03), 0.5)
	strip.emission_enabled = true
	strip.emission = Color(1.0, 0.30, 0.22)
	strip.emission_energy_multiplier = 1.5
	box(apt_root, Vector3(APT_X + 22.40, 5.0, -16.5), Vector3(0.32, 8.0, 0.2), strip)
	# 阳台下方街道车辆（远景小车，冷光）
	var street_car := _glb_instance("res://assets_p0/vehicles/sedan.glb")
	street_car.position = Vector3(APT_X + 25.90, -8.6, -11.0)
	street_car.rotation.y = PI / 2.0
	street_car.scale = Vector3(1.20, 1.12, 1.725)
	apt_root.add_child(street_car)
	_tune_glb(street_car, L_WORLD, 0.5, 0.5, Color(0.7, 0.76, 0.88))
	omni(apt_root, Vector3(APT_X + 18.10, 2.0, 1.4), Color(0.45, 0.65, 1.0), 1.5, 8.0)
	# ---- 01 玄关：入户门/鞋柜/挂衣架/门禁 ----
	# 生活逻辑重排(2026-12-25 Hao判穿模): 门西侧净空, 鞋柜贴东隔断, 衣帽架鞋柜前东角, 逐件footprint不重叠
	apt_furn_refs["doorway"] = _furn(apt_root, "doorway_front", 0.12, -1.70, 1.7)
	apt_furn_refs["shoe"] = _furn(apt_root, "kitchen_cabinet_drawer", 1.02, -1.18, 1.1)  # 鞋柜 x[1.02,1.58] z[-1.76,-1.18]
	apt_furn_refs["coat"] = _furn(apt_root, "coat_rack_standing", 1.30, -0.85, 1.75)  # x[1.01,1.59] z[-1.14,-0.56]
	box(apt_root, Vector3(APT_X + 1.02, 1.35, -1.72), Vector3(0.16, 0.24, 0.05),
		_apt_emissive(Color(0.4, 1.0, 0.75), 1.2))  # 门禁小屏
	omni(apt_root, Vector3(APT_X + 0.8, 2.3, -0.4), Color(1.0, 0.76, 0.5), 1.8, 5.0)
	# ---- 02 卫生间：淋浴/马桶/水槽/镜子（冷白私密） ----
	# 厕所理性重排(Hao 2026-12-25 判堆在一起): 湿区淋浴西端/洗手池居中/
	# 马桶东端贴东隔断, 件间各留空隙, 前侧整条干区动线不堵
	apt_furn_refs["shower"] = _furn(apt_root, "shower", 2.48, -0.92, 1.28)  # x[1.63,2.48] z[-1.77,-0.92]
	apt_furn_refs["shower"].scale.y *= 1.18  # 淋浴间加高至约1.95m, 不再矮过人头
	apt_furn_refs["sink_bath"] = _furn(apt_root, "bathroom_sink", 2.60, -1.35, 1.3, 0.0, 0.58)  # x[2.60,3.12]
	apt_furn_refs["mirror"] = _furn(apt_root, "bathroom_mirror", 2.63, -1.68, 1.3, 0.0, 1.08)  # 镜对洗手池中心2.86
	apt_furn_refs["toilet"] = _furn(apt_root, "toilet", 3.18, -1.80, 1.22)  # x[3.18,3.62] 水箱贴后墙
	# 镜面玻璃过透在瓷砖前不可见: 补深框+冷灰镜面(贴GLB镜面)
	box(apt_root, Vector3(APT_X + 2.86, 1.48, -1.62), Vector3(0.54, 0.68, 0.04), dark)
	var mir_m := StandardMaterial3D.new()
	mir_m.albedo_color = Color(0.62, 0.74, 0.84)
	mir_m.roughness = 0.08
	mir_m.metallic = 0.55
	quad(apt_root, Vector3(APT_X + 2.86, 1.48, -1.59), Vector2(0.46, 0.60), mir_m)
	box(apt_root, Vector3(APT_X + 2.65, 0.015, -0.45), Vector3(1.15, 0.03, 0.55),
		_mat_tex("bench_cloth", 0.95, 0.0, Vector3(1, 1, 1), Color(0.38, 0.44, 0.50)))  # 浴室地垫(干区)
	cyl(apt_root, Vector3(APT_X + 3.48, 0.16, -0.55), 0.11, 0.32,
		mat_color(Color(0.42, 0.44, 0.46), 0.5, 0.4))  # 垃圾桶东前角
	box(apt_root, Vector3(APT_X + 3.62, 0.62, -1.15), Vector3(0.05, 0.05, 0.22), mat_color(Color(0.45, 0.47, 0.5), 0.4, 0.7))  # 纸巾架东隔断
	cyl(apt_root, Vector3(APT_X + 3.58, 0.58, -1.15), 0.055, 0.11,
		mat_color(Color(0.88, 0.86, 0.82), 0.9))  # 卷纸
	omni(apt_root, Vector3(APT_X + 2.65, 2.45, -0.5), Color(0.85, 0.93, 1.0), 1.7, 5.0)
	# ---- 03 厨房/餐桌：冰箱/洗备/灶台/吊柜/餐桌椅 ----
	apt_furn_refs["fridge"] = _furn(apt_root, "kitchen_fridge", 3.78, -1.20, 1.7,
		0.0, 0.0, 0.45, Color(0.54, 0.52, 0.49), 0.80)  # 冰箱高光轻收
	apt_furn_refs["sink_k"] = _furn(apt_root, "kitchen_sink", 4.70, -1.08, 1.45)  # 台面深0.77, 前沿z-1.08
	apt_furn_refs["stove"] = _furn(apt_root, "kitchen_stove", 5.50, -1.08, 1.45)
	_furn(apt_root, "kitchen_cabinet_upper", 4.70, -1.45, 1.45, 0.0, 1.55,
		0.55, Color(0.42, 0.40, 0.38), 0.88)  # 吊柜偏亮收高光+降饱和, 保留暖调
	_furn(apt_root, "kitchen_cabinet_upper", 5.50, -1.45, 1.45, 0.0, 1.55,
		0.55, Color(0.42, 0.40, 0.38), 0.88)
	_furn(apt_root, "kitchen_microwave", 3.90, -1.55, 1.2, 0.0, 1.57)  # 微波炉上冰箱顶, 不占台面
	# 餐桌横放(Hao 2026-12-25令重新摆放家具贴合人物): 桌长轴横向(rot0), 人物坐两端
	# 桌footprint x[4.55,6.32]z[-0.59,0.35]; 西椅x[4.02,4.42]东椅x[6.42,6.82]间隙0.13膝入桌下
	# 两椅z[-0.32,0.08]中心-0.12对齐桌心; 桌前沿z0.35通行带z0.9净空0.55; 东椅不撞沙发x6.85
	apt_furn_refs["table_dine"] = _furn(apt_root, "table", 4.55, 0.35, 1.78, 0.0)
	# 椅GLB局部x[0,0.2]z[-0.2,0]缩放1.98: 西椅rot+90 footprint x[origin-0.40,origin]z[origin-0.40,origin]
	# 东椅rot-90 footprint x[origin,origin+0.40]z[origin,origin+0.40]
	apt_chair_w = _furn(apt_root, "chair", 4.42, 0.08, 1.68, PI / 2.0)  # 西端椅朝东(HAO)
	apt_chair_e = _furn(apt_root, "chair", 6.42, -0.32, 1.68, -PI / 2.0)  # 东端椅朝西(映月)
	omni(apt_root, Vector3(APT_X + 5.1, 2.4, -0.5), Color(1.0, 0.74, 0.46), 2.0, 6.0)
	# ---- 04 起居/书桌：沙发/电视/桌PC/收音机/地毯/落地灯 ----
	_furn(apt_root, "rug_rectangle", 8.30, -0.28, 0.75, PI / 2.0)  # 地毯沙发-茶几-T V之间
	# 沙发朝东(靠背西 x[6.85,7.55] z[-1.83,-0.15]), 茶几居中, 电视东端朝西: 真看电视布局
	apt_furn_refs["sofa"] = _furn(apt_root, "lounge_sofa", 7.55, -0.15, 1.45, PI / 2.0,
		0.0, 0.62, Color(0.60, 0.55, 0.52))  # 靠背carpet条纹压暗去饱和, 不再像立着的毯子
	# 真毯子翻平: 平铺座面南半+垂搭南扶手, 不立着(Hao 2026-12-25)
	var blanket_m := _mat_tex("bench_cloth", 0.95, 0.0, Vector3(0.8, 0.8, 1),
		Color(0.52, 0.34, 0.30))
	box(apt_root, Vector3(APT_X + 7.20, 0.46, -0.48), Vector3(0.62, 0.045, 0.62), blanket_m)
	box(apt_root, Vector3(APT_X + 7.20, 0.30, -0.14), Vector3(0.62, 0.34, 0.04), blanket_m)
	_furn(apt_root, "side_table", 8.15, -0.60, 1.2, PI / 2.0)  # 茶几 x[7.84,8.15]
	_furn(apt_root, "side_table", 9.38, -0.60, 1.25, PI / 2.0)  # 电视柜 x[9.06,9.38]
	apt_furn_refs["tv"] = _furn(apt_root, "television_modern", 9.22, -0.99, 1.25, -PI / 2.0, 0.47)
	# 电视开着：屏幕自发光（节目画面色块随时间切换，见 _set_state），
	# 冷光溢到沙发/地面，与电视闷声对应
	tv_screen_mat = StandardMaterial3D.new()
	tv_screen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	tv_screen_mat.albedo_color = Color(0.55, 0.68, 0.92)
	tv_screen_mat.emission_enabled = true
	tv_screen_mat.emission = Color(0.55, 0.68, 0.92)
	tv_screen_mat.emission_energy_multiplier = 1.6
	var tv_scr := quad(apt_root, Vector3(APT_X + 9.12, 0.82, -0.99), Vector2(0.84, 0.50),
		tv_screen_mat)
	tv_scr.rotation.y = -PI / 2.0  # 屏幕朝西对沙发
	tv_light = omni(apt_root, Vector3(APT_X + 8.85, 0.95, -0.99),
		Color(0.55, 0.68, 0.95), 0.55, 3.2, false, false)
	# 书桌移卧室西段(衣柜-床之间贴后墙), 起居只留沙发茶几电视
	# 电脑桌椅整体放大(Hao 2026-12-25 判太小): 桌高0.57->0.75m 宽1.08->1.40m,
	# 椅高0.67->0.85m, 屏幕/键盘/书同步放大上桌(桌面y=0.62)
	apt_furn_refs["desk"] = _furn(apt_root, "desk", 10.66, -1.10, 1.62)  # x[10.64,12.04] z[-1.83,-0.76]
	apt_furn_refs["screen"] = _furn(apt_root, "computer_screen", 10.99, -1.55, 1.5, 0.0, 0.62)
	apt_furn_refs["keyboard"] = _furn(apt_root, "computer_keyboard", 11.10, -1.05, 1.45, 0.0, 0.62)
	_furn(apt_root, "chair_desk", 11.68, 0.0, 1.72, PI)  # 椅朝书桌 x[11.00,11.68] z[-0.62,0.0]
	_furn(apt_root, "radio", 4.78, -1.62, 1.0, 0.0, 0.72)  # 收音机厨房台面后角
	_furn(apt_root, "lamp_round_floor", 6.65, -1.62, 1.5)  # 落地灯沙发靠背北角外
	_furn(apt_root, "books", 10.74, -1.32, 1.35, 0.3, 0.62)
	omni(apt_root, Vector3(APT_X + 8.0, 2.35, -0.4), Color(1.0, 0.74, 0.48), 1.9, 6.5)
	# ---- 05 卧室（扩大一倍 9.5-15.3）：衣柜西/床中东/床头柜东，家具疏开 ----
	apt_furn_refs["wardrobe"] = _furn(apt_root, "bookcase_closed_doors", 9.60, -1.28, 1.85)  # 衣柜左移贴卧室西隔断 x[9.60,10.47], 不卡电脑桌x[10.64,12.04](Hao 2026-12-25)
	# 床：GLB原点不在中心（AABB x[0.385,0.956] z[-1.125,0]，枕头在z=-1.03端）。
	# 旧摆法(11.05,-1.05,rot90°)整床落到z[-2.95,-1.81]后墙外=Hao问"床呢"根因。
	# 现按包围盒对齐：床右移贴床头柜 x[12.76,14.50] z[-1.72,-0.84](Hao 2026-12-25), 床头柜x[14.59,14.92]
	apt_furn_refs["bed"] = _furn(apt_root, "bed_single", 14.50, -0.25, 1.55, PI / 2.0)
	apt_furn_refs["pillow"] = _furn(apt_root, "pillow", 12.89, -1.10, 1.2, 0.2, 0.50)
	apt_furn_refs["cabinet_bed"] = _furn(apt_root, "cabinet_bed_drawer", 14.60, -1.50, 1.05)
	apt_furn_refs["lamp_table"] = _furn(apt_root, "lamp_round_table", 14.76, -1.52, 1.3, 0.0, 0.28)
	_furn(apt_root, "cardboard_box_closed", 14.62, -0.38, 1.3, 0.15)  # 纸箱床尾东前侧, 床右移后不压床角/不挡动线
	omni(apt_root, Vector3(APT_X + 12.4, 1.9, -0.6), Color(1.0, 0.68, 0.40), 1.35, 6.5)
	# ---- 06 大露台（高楼）：推拉门/栏杆/小桌椅/盆栽/晾衣/烟灰缸 ----
	# 卧室与露台之间推拉门（x=15.3）：后段墙+固定玻璃+滑开的玻璃扇，
	# 开口在前侧 z[0.75,1.8] 与通行带对齐，室内外连续通行
	box(apt_root, Vector3(APT_X + 15.30, 1.35, -1.28), Vector3(0.14, 2.7, 1.05), plaster)
	box(apt_root, Vector3(APT_X + 15.30, 2.52, 0.65), Vector3(0.14, 0.36, 2.5), dark)
	box(apt_root, Vector3(APT_X + 15.30, 0.03, 0.65), Vector3(0.18, 0.06, 2.5), dark)
	var slide_glass := StandardMaterial3D.new()
	slide_glass.albedo_color = Color(0.55, 0.78, 0.95, 0.20)
	slide_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	slide_glass.roughness = 0.06
	var sg1 := quad(apt_root, Vector3(APT_X + 15.26, 1.22, -0.28), Vector2(1.0, 2.3), slide_glass)
	sg1.rotation.y = PI / 2.0
	var sg2 := quad(apt_root, Vector3(APT_X + 15.40, 1.22, 0.28), Vector2(1.0, 2.3), slide_glass)
	sg2.rotation.y = PI / 2.0
	for pz in [-0.78, 0.22, 0.78]:
		box(apt_root, Vector3(APT_X + 15.33, 1.22, pz), Vector3(0.07, 2.3, 0.07), dark)
	# 露台后墙：本栋外立面延续（邻户窗+空调外机），非平地围墙
	box(apt_root, Vector3(APT_X + 17.80, 1.35, -1.92), Vector3(5.0, 2.7, 0.18), plaster_cool)
	quad(apt_root, Vector3(APT_X + 18.80, 1.55, -1.81), Vector2(1.1, 1.2),
		_apt_emissive(Color(1.0, 0.72, 0.42), 0.5))
	box(apt_root, Vector3(APT_X + 18.80, 1.55, -1.84), Vector3(1.24, 1.34, 0.05), dark)
	box(apt_root, Vector3(APT_X + 16.20, 0.55, -1.62), Vector3(0.85, 0.62, 0.35),
		mat_color(Color(0.55, 0.57, 0.60), 0.6, 0.3))  # 空调外机
	# 栏杆：前(z=3.32)/东(x=20.28)/西回折(x=15.32)，立柱+上下横杆
	var rail := mat_color(Color(0.32, 0.36, 0.42), 0.5, 0.55)
	for i in 11:
		box(apt_root, Vector3(APT_X + 15.35 + i * 0.49, 0.55, 3.32),
			Vector3(0.04, 1.1, 0.04), rail)
	for i in 11:
		box(apt_root, Vector3(APT_X + 20.28, 0.55, -1.75 + i * 0.51),
			Vector3(0.04, 1.1, 0.04), rail)
	for i in 4:
		box(apt_root, Vector3(APT_X + 15.32, 0.55, 1.9 + i * 0.47),
			Vector3(0.04, 1.1, 0.04), rail)
	box(apt_root, Vector3(APT_X + 17.80, 1.12, 3.32), Vector3(5.0, 0.06, 0.09), rail)
	box(apt_root, Vector3(APT_X + 17.80, 0.58, 3.32), Vector3(5.0, 0.04, 0.05), rail)
	box(apt_root, Vector3(APT_X + 20.28, 1.12, 0.8), Vector3(0.09, 0.06, 5.2), rail)
	box(apt_root, Vector3(APT_X + 20.28, 0.58, 0.8), Vector3(0.05, 0.04, 5.2), rail)
	box(apt_root, Vector3(APT_X + 15.32, 1.12, 2.6), Vector3(0.09, 0.06, 1.5), rail)
	# 凉棚柱+前梁+串灯（暖光小灯泡，露台生活感）
	for px in [15.45, 20.15]:
		box(apt_root, Vector3(APT_X + px, 1.25, 3.22), Vector3(0.09, 2.5, 0.09), dark)
	box(apt_root, Vector3(APT_X + 17.80, 2.52, 3.22), Vector3(4.8, 0.09, 0.09), dark)
	_catenary(apt_root, Vector3(APT_X + 15.50, 2.45, 3.2),
		Vector3(APT_X + 20.10, 2.45, 3.2), 0.35, 0.012, dark)
	for i in 9:
		var fx := 15.75 + i * 0.51
		var fy := 2.45 - 0.35 * 4.0 * (float(i) / 8.0) * (1.0 - float(i) / 8.0) - 0.07
		terrace_bulbs.append(box(apt_root, Vector3(APT_X + fx, fy, 3.2),
			Vector3(0.07, 0.09, 0.07), _apt_emissive(Color(1.0, 0.72, 0.40), 1.6)))
	terrace_lights.append(omni(apt_root, Vector3(APT_X + 17.80, 2.1, 2.6),
		Color(1.0, 0.70, 0.42), 1.9, 7.0))
	for lx2 in [16.3, 17.8, 19.3]:  # 串灯真实光池（不只是装饰点）
		terrace_lights.append(omni(apt_root, Vector3(APT_X + lx2, 2.15, 3.0),
			Color(1.0, 0.72, 0.42), 0.95, 3.6))
	# 地毯/盆栽(阳台桌椅凳及桌上烟灰缸已按Hao 2026-12-25移除, 并肩看壁画区净空)
	box(apt_root, Vector3(APT_X + 18.40, 0.02, 1.9), Vector3(2.7, 0.03, 1.9),
		_mat_tex("bench_cloth", 0.95, 0.0, Vector3(1, 1, 1), Color(0.42, 0.36, 0.34)))
	_furn(apt_root, "potted_plant", 15.70, 2.85, 1.9)
	_furn(apt_root, "potted_plant", 19.90, 2.85, 2.2)
	_furn(apt_root, "potted_plant", 19.85, -1.25, 1.7)
	# 晾衣架贴后墙：两杆+横杆+衣物
	_tube(apt_root, [Vector3(APT_X + 16.00, 0.0, -1.35),
		Vector3(APT_X + 16.00, 1.55, -1.35)], 0.025, rail)
	_tube(apt_root, [Vector3(APT_X + 17.60, 0.0, -1.35),
		Vector3(APT_X + 17.60, 1.55, -1.35)], 0.025, rail)
	_tube(apt_root, [Vector3(APT_X + 16.00, 1.55, -1.35),
		Vector3(APT_X + 17.60, 1.55, -1.35)], 0.02, rail)
	# 三条毛巾搭在横杆上：杆顶 y=1.57（杆心1.55+半径0.02），
	# 前垂面贴杆前(z=-1.315)、后垂短面贴杆后(z=-1.385)，
	# 顶边与杆顶齐平并以折边盖住杆身，不悬空不穿杆、无倾斜
	for i in 3:
		var tx := APT_X + 16.30 + i * 0.45
		var th: float = [0.68, 0.62, 0.71][i]
		var tcol: Color = [Color(0.55, 0.62, 0.70), Color(0.70, 0.60, 0.50),
			Color(0.45, 0.55, 0.48)][i]
		var tmat := _mat_tex("bench_cloth", 0.95, 0.0, Vector3(0.4, 0.7, 1), tcol)
		quad(apt_root, Vector3(tx, 1.57 - th / 2.0, -1.315),
			Vector2(0.38, th), tmat)
		quad(apt_root, Vector3(tx, 1.57 - 0.15, -1.385),
			Vector2(0.38, 0.30), _mat_tex("bench_cloth", 0.95, 0.0,
			Vector3(0.4, 0.35, 1), tcol.darkened(0.35)))
		box(apt_root, Vector3(tx, 1.565, -1.35), Vector3(0.38, 0.025, 0.075), tmat)
	# 露台板悬挑结构：前缘饰带+斜撑入下方立面（下方是空的）
	box(apt_root, Vector3(APT_X + 17.80, -0.30, 3.38), Vector3(5.0, 0.38, 0.12), dark)
	box(apt_root, Vector3(APT_X + 20.32, -0.30, 0.8), Vector3(0.12, 0.38, 5.2), dark)
	for bx in [15.9, 17.8, 19.7]:
		_tube(apt_root, [Vector3(APT_X + bx, -0.35, 3.25),
			Vector3(APT_X + bx, -2.6, -1.7)], 0.05, rail)
	# ---- 生活痕迹：海报/照片/杯子/衣物/电线/杂物 ----
	# 海报/照片：旧bench_poster是招租告示拼贴，低分辨率下像怪脸，已换
	box(apt_root, Vector3(APT_X + 8.2, 1.95, -1.76), Vector3(0.93, 1.23, 0.04), dark)
	quad(apt_root, Vector3(APT_X + 8.2, 1.95, -1.73), Vector2(0.85, 1.15),
		mat_albedo("apt_poster_city", 0.95))
	box(apt_root, Vector3(APT_X + 13.0, 2.0, -1.76), Vector3(0.78, 1.03, 0.04), dark)
	quad(apt_root, Vector3(APT_X + 13.0, 2.0, -1.73), Vector2(0.7, 0.95),
		mat_albedo("apt_photo_lake", 0.95))
	for spec in [[5.44, 0.52, -0.12], [11.95, 0.52, -1.30], [12.24, 0.34, -1.42]]:
		cyl(apt_root, Vector3(APT_X + spec[0], spec[1], spec[2]), 0.04, 0.09,
			mat_color(Color(0.78, 0.76, 0.72), 0.4))
	_catenary(apt_root, Vector3(APT_X + 11.1, 0.60, -1.80),
		Vector3(APT_X + 11.7, 0.12, -1.78), 0.16, 0.014,
		mat_color(Color(0.05, 0.05, 0.06), 0.8))
	# 马桶刷已删(Hao 2026-12-25): 原马桶前trashcan高窄筒读成马桶刷, 卫生间只留东前角垃圾桶
	# 建筑外环境：住高楼——本栋立面自公寓下方直落十余米，
	# 露台外下方高空虚空：雾层/低层屋顶/远处街道灯火车流，禁平地贴阳台
	var facade := _pbr_mat("facade_grey_plaster", Vector3(6, 2, 1),
		Color(0.42, 0.44, 0.50))
	box(apt_root, Vector3(APT_X + 8.0, 4.6, -2.4), Vector3(23.0, 3.6, 0.3), facade)
	box(apt_root, Vector3(APT_X - 1.6, 1.35, -0.9), Vector3(3.0, 2.7, 0.3), facade)
	box(apt_root, Vector3(APT_X + 21.80, 1.35, -0.9), Vector3(2.6, 2.7, 0.3), facade)
	for wx in [-1.8, 21.7]:
		for wy in [0.9, 1.9]:
			quad(apt_root, Vector3(APT_X + wx, wy, -0.72), Vector2(0.7, 0.9),
				_apt_emissive(Color(1.0, 0.72, 0.42), 0.55))
	for wx in [1.5, 5.0, 8.5, 12.0, 15.5, 19.0]:
		quad(apt_root, Vector3(APT_X + wx, 4.7, -2.22), Vector2(0.8, 1.0),
			_apt_emissive(Color(0.75, 0.82, 0.95), 0.35))
	# 本栋立面下坠 v5：立面齐露台前缘(z=3.30)与公寓剖面前缘(z=1.82)向下连续多层，
	# 窗格小+楼板线+空调+排水管，微自发光保证暗部可读，不再是悬浮发光方块
	var facade_low := _pbr_mat("facade_grey_plaster", Vector3(8, 6, 1),
		Color(0.50, 0.54, 0.62))
	facade_low.emission_enabled = true
	facade_low.emission = Color(0.10, 0.12, 0.17)
	facade_low.emission_energy_multiplier = 0.55
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 97
	# 两段下坠立面：[中心x, 宽, z]
	for fseg in [[17.9, 9.6, 3.30], [7.05, 16.5, 1.82]]:
		box(apt_root, Vector3(APT_X + fseg[0], -8.2, fseg[2]),
			Vector3(fseg[1], 15.8, 0.3), facade_low)
		for row in 5:  # 五层下坠，层高2.85透视收分靠真实透视
			var wy := -1.95 - row * 2.85
			box(apt_root, Vector3(APT_X + fseg[0], wy + 1.18, fseg[2] + 0.17),
				Vector3(fseg[1], 0.10, 0.05), mat_color(Color(0.20, 0.23, 0.29), 0.9))
			var ncol := int(fseg[1] / 1.55)
			for col in ncol:
				var wx: float = fseg[0] - fseg[1] / 2.0 + 0.85 + col * 1.55
				# 窗框+玻璃：多数暗窗，少数暖/冷亮窗且亮度克制
				box(apt_root, Vector3(APT_X + wx, wy, fseg[2] + 0.16),
					Vector3(0.66, 0.92, 0.04), mat_color(Color(0.13, 0.15, 0.19), 0.7))
				var lit := rng2.randf()
				var glass_m: Material
				if lit < 0.20:
					glass_m = _apt_emissive(Color(1.0, 0.70, 0.40), rng2.randf_range(0.22, 0.4))
				elif lit < 0.28:
					glass_m = _apt_emissive(Color(0.55, 0.80, 0.95), rng2.randf_range(0.16, 0.3))
				else:
					glass_m = mat_color(Color(0.07, 0.10, 0.15), 0.25, 0.4)
				quad(apt_root, Vector3(APT_X + wx, wy, fseg[2] + 0.19),
					Vector2(0.54, 0.80), glass_m)
				box(apt_root, Vector3(APT_X + wx, wy, fseg[2] + 0.20),
					Vector3(0.04, 0.80, 0.02), mat_color(Color(0.13, 0.15, 0.19), 0.7))
				if rng2.randf() < 0.30:  # 空调外机稀疏挂窗下
					box(apt_root, Vector3(APT_X + wx + 0.42, wy - 0.68, fseg[2] + 0.28),
						Vector3(0.52, 0.38, 0.24), mat_color(Color(0.42, 0.45, 0.48), 0.65, 0.3))
		for px2 in [fseg[0] - fseg[1] / 2.0 + 0.35, fseg[0] + fseg[1] / 2.0 - 0.35]:
			cyl(apt_root, Vector3(APT_X + px2, -8.2, fseg[2] + 0.24), 0.05, 15.8,
				mat_color(Color(0.24, 0.27, 0.32), 0.6, 0.4))  # 排水立管
	# 露台地面与室内区分：户外灰蓝地砖（低粗糙潮湿反光）+排水口+湿痕
	var terrace_tile := _pbr_mat("bathroom_blue_tile", Vector3(5, 5, 1),
		Color(0.52, 0.58, 0.66), 0.38)
	box(apt_root, Vector3(APT_X + 17.80, 0.012, 0.8), Vector3(5.0, 0.025, 5.2),
		terrace_tile)
	cyl(apt_root, Vector3(APT_X + 19.80, 0.03, 3.0), 0.11, 0.02,
		mat_color(Color(0.16, 0.17, 0.19), 0.4, 0.7))  # 地漏
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.05, 0.08, 0.12, 0.45)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.08
	box(apt_root, Vector3(APT_X + 17.10, 0.028, 2.5), Vector3(2.2, 0.006, 1.3), wet)
	# 雾层分层（横向薄雾，越低越浓，栏杆外保留天空负空间）
	for fspec in [[-3.4, 0.045], [-6.8, 0.075], [-11.0, 0.11]]:
		var fogm := StandardMaterial3D.new()
		fogm.albedo_color = Color(0.55, 0.65, 0.82, fspec[1])
		fogm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fogm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
		box(apt_root, Vector3(APT_X + 18.90, fspec[0], -12.0),
			Vector3(72.0, 0.06, 34.0), fogm)
	# 低层屋顶剪影（远低于露台、退到后方）
	for rspec in [[24.0, -7.5, -14.0, 7.0], [30.0, -9.5, -18.0, 8.0],
			[25.0, -11.0, -22.0, 9.0]]:
		box(apt_root, Vector3(APT_X + rspec[0], rspec[1] - 2.5, rspec[2]),
			Vector3(rspec[3], 5.0, 6.0), mat_color(Color(0.030, 0.040, 0.062), 1.0))
		box(apt_root, Vector3(APT_X + rspec[0] + 1.4, rspec[1] + 0.3, rspec[2]),
			Vector3(0.9, 0.6, 0.9), dark)
		for w2 in 10:
			if rng2.randf() < 0.55:
				continue
			quad(apt_root, Vector3(APT_X + rspec[0] + rng2.randf_range(-2.8, 2.8),
				rspec[1] - rng2.randf_range(1.0, 4.0), rspec[2] + 3.03),
				Vector2(0.16, 0.22), _apt_emissive(Color(1.0, 0.72, 0.42), 0.35))
	box(apt_root, Vector3(APT_X + 32.90, -6.8, -18.0), Vector3(0.10, 0.10, 0.10),
		_apt_emissive(Color(1.0, 0.25, 0.2), 1.6))  # 屋顶红航标
	# 远下方城市（y=-16）：细小光点+街道光带，禁止大方块
	box(apt_root, Vector3(APT_X + 18.90, -16.2, -18.0), Vector3(76.0, 0.2, 44.0),
		mat_color(Color(0.016, 0.022, 0.036), 1.0))
	for az in [-10.0, -17.0, -25.0]:
		box(apt_root, Vector3(APT_X + 18.90, -16.05, az), Vector3(72.0, 0.03, 0.35),
			_apt_emissive(Color(1.0, 0.66, 0.34), 0.13))
	for ax in [0.0, 12.0, 24.0, 36.0]:
		box(apt_root, Vector3(APT_X + ax, -16.05, -18.0), Vector3(0.35, 0.03, 40.0),
			_apt_emissive(Color(0.75, 0.82, 0.95), 0.15))
	for i in 260:
		var warm3 := rng2.randf() < 0.75
		var sz := rng2.randf_range(0.05, 0.10)
		box(apt_root, Vector3(APT_X + rng2.randf_range(-14.0, 46.0), -16.0,
			rng2.randf_range(-36.0, -4.0)), Vector3(sz, 0.04, sz),
			_apt_emissive(Color(1.0, 0.72, 0.42) if warm3
			else Color(0.55, 0.85, 1.0), rng2.randf_range(0.4, 0.9)))
	for i in 7:
		var streak := box(apt_root, Vector3(APT_X + 10.0, -15.95,
			[-9.7, -10.3, -16.7, -17.3, -24.7, -25.3, -16.7][i]),
			Vector3(0.8, 0.05, 0.10),
			_apt_emissive(Color(1.0, 0.92, 0.78) if i % 2 == 0
			else Color(1.0, 0.30, 0.22), 1.3))
		below_cars.append({"node": streak, "off": i * 4.3,
			"sp": 1.1 + 0.35 * (i % 3)})
	# 露台对面园景（v6 重做）：涂鸦融进整面砖墙——砖纹透漆/剥落/水痕
	# (gen_graffiti_v6.py)，无自发光；粉/绿墙灯近距掠射真实衰减，
	# 近灯亮远处暗；管线/窗/空调真实遮挡涂鸦并投局部阴影
	var opp := mat_color(Color(0.10, 0.10, 0.12), 0.95)
	box(apt_root, Vector3(APT_X + 27.40, -4.15, -9.5), Vector3(10.0, 13.1, 6.0), opp)
	var graf_m := StandardMaterial3D.new()
	graf_m.albedo_texture = load_tex("graffiti_wall")
	graf_m.albedo_color = Color(0.88, 0.90, 0.96)  # 压进夜景，不抢
	graf_m.normal_enabled = true
	graf_m.normal_texture = load_tex("graffiti_wall_n")
	graf_m.normal_scale = 0.85
	graf_m.roughness = 0.96
	graf_m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	quad(apt_root, Vector3(APT_X + 27.40, -3.85, -6.47), Vector2(10.0, 12.5), graf_m)
	var trim_m := mat_color(Color(0.16, 0.17, 0.20), 0.85)
	box(apt_root, Vector3(APT_X + 27.40, 2.48, -6.38), Vector3(10.3, 0.22, 0.45), trim_m)  # 女儿墙压顶
	box(apt_root, Vector3(APT_X + 27.40, -6.55, -6.40), Vector3(10.1, 0.16, 0.28), trim_m)  # 楼层腰线
	# 排水立管（穿过涂鸦头发，粉灯下投长影）+ 管卡
	var pipe_m := mat_color(Color(0.20, 0.22, 0.26), 0.55, 0.45)
	for px3 in [22.2, 27.85]:
		cyl(apt_root, Vector3(APT_X + px3, -3.9, -6.30), 0.07, 12.6, pipe_m)
		for py3 in [1.6, -1.8, -5.2, -8.4]:
			box(apt_root, Vector3(APT_X + px3, py3, -6.38), Vector3(0.20, 0.07, 0.16), trim_m)
	# 窗（右窗切进头发、左下窗微暖光）+ 窗台，真实遮挡漆面
	for wspec in [[28.45, -0.45, 0.0], [20.35, -5.45, 1.0]]:
		box(apt_root, Vector3(APT_X + wspec[0], wspec[1], -6.40),
			Vector3(0.98, 1.34, 0.14), mat_color(Color(0.13, 0.14, 0.17), 0.7))
		var wglass: Material = _apt_emissive(Color(1.0, 0.68, 0.38), 0.30) \
			if wspec[2] > 0.5 else mat_color(Color(0.05, 0.08, 0.12), 0.22, 0.45)
		quad(apt_root, Vector3(APT_X + wspec[0], wspec[1], -6.32), Vector2(0.82, 1.18), wglass)
		box(apt_root, Vector3(APT_X + wspec[0], wspec[1], -6.30),
			Vector3(0.045, 1.18, 0.04), trim_m)
		box(apt_root, Vector3(APT_X + wspec[0], wspec[1] - 0.74, -6.33),
			Vector3(1.12, 0.09, 0.30), trim_m)
	# 空调外机 + 通风口（压住涂鸦下缘）
	box(apt_root, Vector3(APT_X + 29.80, -5.75, -6.22), Vector3(0.92, 0.68, 0.42),
		mat_color(Color(0.34, 0.36, 0.39), 0.65, 0.3))
	for gi in 4:
		box(apt_root, Vector3(APT_X + 29.80, -5.95 + gi * 0.14, -6.00),
			Vector3(0.78, 0.045, 0.03), trim_m)
	box(apt_root, Vector3(APT_X + 23.55, -2.85, -6.42), Vector3(0.55, 0.55, 0.10), trim_m)
	# 墙面垂缆（分段下垂，横切涂鸦上部）
	var cable_pts := [Vector2(19.6, 1.15), Vector2(22.0, 0.72), Vector2(24.5, 0.60),
		Vector2(27.0, 0.78), Vector2(29.4, 1.25)]
	for ci in cable_pts.size() - 1:
		var pa2: Vector2 = cable_pts[ci]
		var pb2: Vector2 = cable_pts[ci + 1]
		var mid2 := (pa2 + pb2) * 0.5
		box(apt_root, Vector3(APT_X + mid2.x, mid2.y, -6.28),
			Vector3(pa2.distance_to(pb2), 0.035, 0.035),
			mat_color(Color(0.05, 0.05, 0.06), 0.8), L_WORLD,
			Vector3(0, 0, atan2(pb2.y - pa2.y, pb2.x - pa2.x)))
	# 粉/绿墙灯：灯具实体在墙上，掠射打墙——近灯亮、远处衰减暗
	for lspec in [[20.75, 2.05, Color(1.0, 0.36, 0.60), 11.5, 14.0, 44.0,
			Vector3(APT_X + 28.10, -2.6, -6.5), true],
			[28.85, -4.95, Color(0.32, 1.0, 0.58), 6.5, 11.0, 40.0,
			Vector3(APT_X + 27.50, -2.2, -6.5), false]]:
		var lx3: float = lspec[0]
		var ly3: float = lspec[1]
		var lcol: Color = lspec[2]
		box(apt_root, Vector3(APT_X + lx3, ly3 + 0.12, -6.42), Vector3(0.16, 0.30, 0.10), trim_m)
		var arm3 := cyl(apt_root, Vector3(APT_X + lx3, ly3 + 0.22, -5.35), 0.03, 2.15, pipe_m)
		arm3.rotation.x = PI / 2
		cyl(apt_root, Vector3(APT_X + lx3, ly3 + 0.10, -4.30), 0.17, 0.16,
			mat_color(Color(0.10, 0.10, 0.11), 0.5, 0.5), L_WORLD, Vector3.ZERO, 0.07)
		box(apt_root, Vector3(APT_X + lx3, ly3, -4.30), Vector3(0.13, 0.07, 0.13),
			_apt_emissive(lcol, 2.6))  # 只有灯泡本身发光
		var wspot := SpotLight3D.new()
		wspot.light_color = lcol
		wspot.light_energy = lspec[3]
		wspot.spot_range = lspec[4]
		wspot.spot_angle = lspec[5]
		wspot.spot_attenuation = 1.7
		wspot.shadow_enabled = lspec[7]
		apt_root.add_child(wspot)
		wspot.look_at_from_position(Vector3(APT_X + lx3, ly3, -4.30), lspec[6])
		light_registry.append(wspot)
	box(apt_root, Vector3(APT_X + 23.90, 3.15, -7.2), Vector3(0.9, 1.6, 0.9),
		mat_color(Color(0.24, 0.18, 0.16), 0.9))  # 烟囱
	box(apt_root, Vector3(APT_X + 23.90, 4.02, -7.2), Vector3(1.1, 0.18, 1.1), dark)
	chimney_smoke = GPUParticles3D.new()
	chimney_smoke.amount = 26
	chimney_smoke.lifetime = 6.5
	chimney_smoke.preprocess = 6.0
	chimney_smoke.position = Vector3(APT_X + 23.90, 4.18, -7.2)
	var spm := ParticleProcessMaterial.new()
	spm.direction = Vector3(0.35, 1, 0)
	spm.spread = 14.0
	spm.initial_velocity_min = 0.55
	spm.initial_velocity_max = 0.95
	spm.gravity = Vector3(0.16, 0.10, 0)  # 随风飘散
	spm.scale_min = 0.7
	spm.scale_max = 2.2
	spm.color = Color(0.70, 0.74, 0.82, 0.52)
	chimney_smoke.process_material = spm
	var sq := QuadMesh.new()
	sq.size = Vector2(0.85, 0.85)
	var sm2 := StandardMaterial3D.new()
	sm2.albedo_texture = load_tex("blob")
	sm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	sm2.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm2.vertex_color_use_as_albedo = true
	sq.material = sm2
	chimney_smoke.draw_pass_1 = sq
	apt_root.add_child(chimney_smoke)
	# v25 搜查物件实体（占位，专属形象后补）：映月包/手机/药柜
	# 此前只有橙点无实体，描边须有物件可描
	var bag_g := Node3D.new()
	bag_g.position = Vector3(APT_X + 7.65, 0.02, -0.10)  # 地上靠沙发南端
	apt_root.add_child(bag_g)
	box(bag_g, Vector3(0, 0.11, 0), Vector3(0.34, 0.22, 0.14),
		mat_color(Color(0.16, 0.12, 0.14), 0.6))
	box(bag_g, Vector3(0, 0.23, 0.02), Vector3(0.36, 0.05, 0.15),
		mat_color(Color(0.24, 0.18, 0.20), 0.55))
	var handle := MeshInstance3D.new()
	var htm := TorusMesh.new()
	htm.inner_radius = 0.11; htm.outer_radius = 0.145
	htm.material = mat_color(Color(0.20, 0.07, 0.10), 0.5)
	handle.mesh = htm
	handle.position = Vector3(0, 0.26, 0)
	handle.scale = Vector3(0.8, 0.8, 0.8)
	handle.layers = L_WORLD
	bag_g.add_child(handle)
	apt_furn_refs["bag"] = bag_g
	var phone_g := Node3D.new()
	phone_g.position = Vector3(APT_X + 11.86, 0.78, -1.42)
	phone_g.rotation.x = deg_to_rad(-62)
	apt_root.add_child(phone_g)
	box(phone_g, Vector3.ZERO, Vector3(0.17, 0.34, 0.025),
		mat_color(Color(0.06, 0.06, 0.08), 0.35, 0.4))
	box(phone_g, Vector3(0, 0, 0.016), Vector3(0.145, 0.31, 0.006),
		_apt_emissive(Color(0.45, 0.65, 0.95), 0.9))
	apt_furn_refs["phone"] = phone_g
	var med_g := Node3D.new()
	med_g.position = Vector3(APT_X + 3.60, 1.62, -0.95)  # 东隔断内侧面, 原位盖住镜子
	med_g.rotation.y = -PI / 2.0
	apt_root.add_child(med_g)
	box(med_g, Vector3.ZERO, Vector3(0.34, 0.62, 0.13),
		mat_color(Color(0.62, 0.66, 0.68), 0.45, 0.25))
	box(med_g, Vector3(0, 0, 0.072), Vector3(0.07, 0.30, 0.01),
		mat_color(Color(0.62, 0.16, 0.16), 0.5))
	box(med_g, Vector3(0, 0, 0.072), Vector3(0.22, 0.07, 0.01),
		mat_color(Color(0.62, 0.16, 0.16), 0.5))
	apt_furn_refs["medcab"] = med_g
	# ---- v25 白色涟漪点 16 物件（编号仅制作说明，游戏内不显示） ----
	# rect=[物件中心x(公寓内), 中心y, 宽, 高]，点击判物件本身+手指余量
	_apt_dot(0.85, -1, Vector4(0.76, 0.96, 0.92, 1.92), -1.3,
		[apt_furn_refs["doorway"]])  # 01 出入公寓
	_apt_dot(1.28, -1, Vector4(0.76, 0.73, 1.60, 1.46), -1.1,
		[apt_furn_refs["coat"], apt_furn_refs["shoe"]])  # 02 收纳/衣帽
	_apt_dot(2.05, -1, Vector4(2.05, 0.98, 0.85, 1.95), -1.3,
		[apt_furn_refs["shower"]])  # 03 洗澡
	_apt_dot(3.40, -1, Vector4(3.40, 0.36, 0.44, 0.72), -1.4,
		[apt_furn_refs["toilet"]])  # 04 如厕
	_apt_dot(2.86, -1, Vector4(2.86, 0.80, 0.52, 1.60), -1.5,
		[apt_furn_refs["sink_bath"], apt_furn_refs["mirror"]])  # 05 洗漱
	_apt_dot(4.21, -1, Vector4(4.21, 0.92, 0.86, 1.85), -1.5,
		[apt_furn_refs["fridge"]], [], "fridge")  # 06 开冰箱
	_apt_dot(5.07, -1, Vector4(5.07, 0.42, 0.74, 0.84), -1.45,
		[apt_furn_refs["sink_k"]])  # 07 洗菜备餐
	_apt_dot(5.87, -1, Vector4(5.87, 0.39, 0.74, 0.77), -1.45,
		[apt_furn_refs["stove"]])  # 08 烹饪
	_apt_dot(4.47, 1, Vector4(5.44, 0.35, 1.77, 0.70), -0.12,
		[apt_furn_refs["table_dine"], apt_chair_e], [], "",
		[apt_furn_refs["table_dine"]])  # 09 拉椅进食（框只围餐桌，椅会移位）
	_apt_dot(7.20, 1, Vector4(7.20, 0.40, 0.75, 0.80), -1.0,
		[apt_furn_refs["sofa"]])  # 10 沙发休息
	_apt_dot(8.60, 1, Vector4(9.22, 0.82, 0.35, 0.70), -1.0,
		[apt_furn_refs["tv"]], [], "tv")  # 11 看电视
	_apt_dot(11.34, -1, Vector4(11.34, 0.85, 0.72, 0.55), -1.5,
		[apt_furn_refs["screen"], apt_furn_refs["keyboard"]],
		[], "phone")  # 12 电脑查阅
	_apt_dot(9.90, -1, Vector4(10.04, 0.78, 0.87, 1.57), -1.1,
		[apt_furn_refs["wardrobe"]], [], "wardrobe")  # 13 换装储物
	_apt_dot(13.40, 1, Vector4(13.63, 0.38, 1.74, 0.77), -0.8,
		[apt_furn_refs["bed"], apt_furn_refs["pillow"]])  # 14 坐床躺起床
	_apt_dot(14.60, -1, Vector4(14.76, 0.48, 0.35, 0.69), -1.3,
		[apt_furn_refs["lamp_table"],
		apt_furn_refs["cabinet_bed"]])  # 15 床头灯
	_apt_dot(19.45, 1, Vector4(19.45, 0.60, 1.7, 1.2), 3.3,
		[], [[19.45, 0.58, 1.7, 1.16, 3.34]])  # 16 露台靠栏吸烟
	apt_root.visible = false


# ================= P1-3 公寓突发事件：受损/曳光/线索 =================
func _decal_mat(n: String, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load_tex(n)
	m.albedo_color = Color(1, 1, 1, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if n.begins_with("blood"):
		m.roughness = 0.14  # 湿血反光, 吃场景光不结块
		m.metallic = 0.05
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # 羽化边缘
	else:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.no_depth_test = false
	return m

func _floor_decal(parent: Node, n: String, x: float, z: float,
		size: Vector2, rot_y := 0.0, y := 0.035) -> MeshInstance3D:
	var q := quad(parent, Vector3(APT_X + x, y, z), size, _decal_mat(n))
	q.rotation.x = -PI / 2.0
	q.rotation.z = rot_y
	return q

func _build_p13() -> void:
	damage_root = Node3D.new()
	damage_root.name = "P13Damage"
	apt_root.add_child(damage_root)
	# 弹孔：露台后墙/起居卧室后墙（扫射穿透方向东→西散布）
	for spec in [[17.05, 1.72, -1.80], [19.65, 1.18, -1.80], [16.45, 2.14, -1.80],
			[17.95, 2.30, -1.80], [8.92, 1.86, -1.73], [7.55, 2.24, -1.73],
			[11.82, 1.94, -1.73], [10.35, 2.32, -1.73]]:
		clue_hole_nodes.append(quad(damage_root,
			Vector3(APT_X + spec[0], spec[1], spec[2]),
			Vector2(0.30, 0.30), _decal_mat("bullet-hole")))
	# 玻璃碎：推拉门裂纹+地面碎片(起居前窗已删, 无悬空裂纹)
	var crack := quad(damage_root, Vector3(APT_X + 15.34, 1.35, 0.28),
		Vector2(1.05, 1.55), _decal_mat("glass-crack", 0.92))
	crack.rotation.y = PI / 2.0
	_floor_decal(damage_root, "glass-shards", 15.75, 0.85, Vector2(1.5, 0.8), 0.4)
	_floor_decal(damage_root, "glass-shards", 18.6, 2.35, Vector2(1.3, 0.7), -0.3)
	_floor_decal(damage_root, "glass-shards", 8.1, 0.55, Vector2(1.4, 0.7), 0.2)
	# 血泊：露台椅下+拖行血痕一路进卧室+尸体下
	blood_decals.append(_floor_decal(damage_root, "blood-pool", 18.45, 1.95, Vector2(1.7, 0.95), 0.15, 0.045))
	for spec in [[17.65, 1.62], [16.75, 1.45], [15.85, 1.25], [14.90, 1.10],
			[13.95, 0.95], [13.00, 0.85], [12.15, 1.05]]:  # 拖行血痕随卧室扩大延长
		blood_decals.append(_floor_decal(damage_root, "blood-pool", spec[0], spec[1],
			Vector2(1.25, 0.42), 0.06, 0.042))
	blood_decals.append(_floor_decal(damage_root, "blood-pool", 11.35, 0.72, Vector2(2.0, 1.05), 0.1, 0.046))
	# 沙发/电视受损：血溅、屏幕裂纹
	quad(damage_root, Vector3(APT_X + 7.20, 0.55, -0.99), Vector2(0.52, 0.52),
		_decal_mat("blood-splash", 0.85))
	var tv_crack := quad(damage_root, Vector3(APT_X + 9.11, 0.82, -0.99), Vector2(0.86, 0.52),
		_decal_mat("glass-crack", 0.95))
	tv_crack.rotation.y = -PI / 2.0
	# 弹壳（露台地面数枚）+ 信物（尸体手边黑色金属牌）
	for spec in [[17.52, 2.48, 0.5], [17.85, 2.62, -0.4], [18.18, 2.42, 1.1],
			[19.25, 1.35, 0.2]]:
		clue_shell_nodes.append(_floor_decal(damage_root, "shell-casing",
			spec[0], spec[1], Vector2(0.17, 0.14), spec[2], 0.05))
	clue_token_node = _floor_decal(damage_root, "clue-token", 11.86, 1.02,
		Vector2(0.34, 0.23), -0.35, 0.052)
	# 翻倒的盆栽（扫射时被打翻; 露台椅已移除不再有翻倒椅）
	var pot := _furn(damage_root, "potted_plant", 16.30, 2.75, 1.7, 0.4)
	pot.rotation.z = deg_to_rad(88)
	pot.position.y = 0.22
	# 串灯被打断：垂落的断线+熄灭灯泡
	_tube(damage_root, [Vector3(APT_X + 18.25, 2.16, 3.2),
		Vector3(APT_X + 18.52, 1.72, 3.2), Vector3(APT_X + 18.60, 1.38, 3.2)],
		0.014, mat_color(Color(0.05, 0.05, 0.06), 0.8))
	for spec in [[18.52, 1.66], [18.60, 1.34]]:
		box(damage_root, Vector3(APT_X + spec[0], spec[1], 3.2),
			Vector3(0.07, 0.09, 0.07), mat_color(Color(0.16, 0.14, 0.12), 0.6))
	damage_root.visible = false
	# 曳光弹道池：对面楼顶/窗口 → 露台与公寓内（冲 Hao 来，散布压制）
	tracer_root = Node3D.new()
	add_child(tracer_root)
	var tracer_mat := StandardMaterial3D.new()
	tracer_mat.albedo_color = Color(1.0, 0.72, 0.30)
	tracer_mat.emission_enabled = true
	tracer_mat.emission = Color(1.0, 0.55, 0.16)
	tracer_mat.emission_energy_multiplier = 4.5
	tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	var targets := [Vector3(APT_X + 18.45, 1.15, 1.85), Vector3(APT_X + 18.25, 1.42, 1.9),
		Vector3(APT_X + 17.05, 1.72, -1.7), Vector3(APT_X + 19.65, 1.18, -1.7),
		Vector3(APT_X + 18.80, 0.75, 2.5), Vector3(APT_X + 16.45, 2.14, -1.7),
		Vector3(APT_X + 18.52, 1.05, 1.8), Vector3(APT_X + 15.34, 1.35, 0.28),
		Vector3(APT_X + 17.95, 2.30, -1.7), Vector3(APT_X + 19.45, 0.55, 2.55),
		Vector3(APT_X + 18.35, 1.30, 1.88), Vector3(APT_X + 11.82, 1.94, -1.65),
		Vector3(APT_X + 17.75, 0.35, 2.7), Vector3(APT_X + 18.60, 0.95, 1.82),
		Vector3(APT_X + 8.92, 1.86, -1.65), Vector3(APT_X + 16.05, 0.45, 2.8),
		Vector3(APT_X + 18.42, 1.22, 1.86), Vector3(APT_X + 10.35, 2.32, -1.65),
		Vector3(APT_X + 19.10, 1.65, 0.4), Vector3(APT_X + 18.38, 1.08, 1.84),
		Vector3(APT_X + 7.55, 2.24, -1.65), Vector3(APT_X + 18.48, 1.18, 1.87)]
	var from := Vector3(APT_X + 24.30, 3.05, -6.05)
	for i in targets.size():
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.022, 0.022, 1.0)
		bm.material = tracer_mat
		mi.mesh = bm
		mi.layers = L_WORLD
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		tracer_root.add_child(mi)
		var burst := 0 if i < 7 else (1 if i < 16 else 2)
		var shot_i := i if i < 7 else (i - 7 if i < 16 else i - 16)
		tracers.append({"node": mi, "from": from, "to": targets[i],
			"at": 0.15 + burst * 1.25 + shot_i * 0.088})
	# 枪口火光（对面楼，只见火光不见人）
	muzzle_flash = MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.30; fm.height = 0.60
	fm.material = _apt_emissive(Color(1.0, 0.62, 0.20), 5.0)
	muzzle_flash.mesh = fm
	muzzle_flash.position = from
	muzzle_flash.layers = L_WORLD
	muzzle_flash.visible = false
	add_child(muzzle_flash)
	muzzle_light = omni(self, from, Color(1.0, 0.60, 0.22), 0.0, 16.0, false, false)
	# 中弹血雾 + 弹着火花
	blood_fx = _make_fx(Vector3(APT_X + 18.50, 1.15, 1.9), Color(0.36, 0.02, 0.04, 0.55), 90, 0.5)
	spark_fx = _make_fx(Vector3(APT_X + 17.90, 1.6, -1.5), Color(1.0, 0.72, 0.30, 0.9), 60, 0.35)
	# Hao 肩伤血迹（自由行走时贴身）
	hero_blood_spr = Sprite3D.new()
	hero_blood_spr.render_priority = 3
	hero_blood_spr.pixel_size = 0.024
	hero_blood_spr.shaded = true  # 浸染随场景光, 不浮亮
	hero_blood_spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED  # 羽化半透明, 不硬边凝块
	hero_blood_spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hero_blood_spr.modulate = Color(1, 1, 1, 0.9)
	hero_blood_spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero_blood_spr.layers = L_WORLD
	hero_blood_spr.visible = false
	add_child(hero_blood_spr)
	# v25 线索/搜查黄色感叹号（死亡后出现，两段式查看；处理完消失）
	_add_p13_dot("corpse", APT_X + 10.55, 1,
		Vector4(11.35, 0.45, 1.9, 0.9), 0.95)  # 映月副本+血迹光晕
	_add_p13_dot("token", APT_X + 11.15, 1,
		Vector4(11.86, 0.35, 0.7, 0.7), 1.02, [], [],
		[clue_token_node])
	_add_p13_dot("shells", APT_X + 17.85, 1,
		Vector4(17.9, 0.35, 1.6, 0.7), 2.5, [], [], clue_shell_nodes)
	_add_p13_dot("holes", APT_X + 17.95, -1,
		Vector4(17.95, 1.75, 3.4, 1.3), -1.7, [], [], clue_hole_nodes)
	_add_p13_dot("tv", APT_X + 8.60, 1,
		Vector4(9.22, 0.82, 0.35, 0.70), -1.0, [apt_furn_refs["tv"]])
	# P1-4 搜查物件（黄感叹号）：映月包/书桌抽屉/药柜/冰箱/衣柜/手机
	_add_p13_dot("bag", APT_X + 7.65, -1,
		Vector4(7.65, 0.25, 0.46, 0.37), -0.25, [apt_furn_refs["bag"]])
	_add_p13_dot("drawer", APT_X + 11.34, -1,
		Vector4(11.34, 0.38, 1.40, 0.75), -1.5, [apt_furn_refs["desk"]])
	_add_p13_dot("medcab", APT_X + 3.42, -1,
		Vector4(3.60, 1.62, 0.34, 0.62), -0.95, [apt_furn_refs["medcab"]])
	_add_p13_dot("fridge", APT_X + 4.05, -1,
		Vector4(4.20, 0.90, 0.84, 1.79), -1.0, [apt_furn_refs["fridge"]])
	_add_p13_dot("wardrobe", APT_X + 9.90, -1,
		Vector4(10.04, 0.78, 0.87, 1.57), -1.1, [apt_furn_refs["wardrobe"]])
	_add_p13_dot("phone", APT_X + 11.86, -1,
		Vector4(11.86, 0.78, 0.30, 0.36), -1.42, [apt_furn_refs["phone"]])

func _make_fx(pos: Vector3, col: Color, amount: int, life: float) -> GPUParticles3D:
	var fx := GPUParticles3D.new()
	fx.amount = amount
	fx.lifetime = life
	fx.position = pos
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(-0.7, 0.45, 0.35)
	pm.spread = 55.0
	pm.initial_velocity_min = 1.1
	pm.initial_velocity_max = 2.9
	pm.gravity = Vector3(0, -5.5, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	pm.color = col
	fx.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.045)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	q.material = m
	fx.draw_pass_1 = q
	fx.layers = L_WORLD
	fx.emitting = false
	add_child(fx)
	return fx

func _add_p13_dot(id: String, stand: float, face: int, rect: Vector4,
		z: float, refs: Array = [], frames: Array = [],
		halos: Array = []) -> void:
	# v25 黄色感叹号慢闪代替琥珀点，与白涟漪点一眼区分
	var col := Color(1.0, 0.82, 0.15)  # 任务/事件黄感叹号
	# 线索黄色感叹号(与白点同式, 颜色区分), 不再黄感叹号/光晕
	var made := _make_ripple(Vector3(APT_X + rect.x, rect.y * 1.18, z + 0.55), col)
	var nodes: Array = made["nodes"]
	var mats: Array = made["mats"]
	p13_dots.append({"id": id,
		"pos": Vector3(APT_X + rect.x, rect.y, z), "stand": stand,
		"face": face, "rect": rect, "z": z, "outlines": nodes,
		"omats": mats, "ocol": col, "sprite_outlines": []})

func _apply_damage() -> void:
	if apt_damaged:
		return
	apt_damaged = true
	# 电视被打坏：摇滚戛然而止（立即停，不淡出）+ 碎玻璃声
	var tv_pl := amb_players.get("tv") as AudioStreamPlayer3D
	if tv_pl:
		tv_pl.stop()
		tv_pl.volume_db = -60.0
	if glass_player and (audio_unlocked or openingdemo) \
			and not has_meta("p13_glass_played"):
		set_meta("p13_glass_played", true)
		glass_player.play()
	if damage_root:
		damage_root.visible = true
	# 串灯半数熄灭、其余闪烁（_set_state 里驱动）
	for i in terrace_bulbs.size():
		if i % 2 == 0:
			(terrace_bulbs[i] as MeshInstance3D).visible = false
	for i in terrace_lights.size():
		(terrace_lights[i] as OmniLight3D).light_energy *= 0.45

func _play_pool(pool: Array, pos: Vector3, pitch := 1.0) -> void:
	if pool.is_empty():
		return
	gun_pool_idx += 1
	var pl := pool[gun_pool_idx % pool.size()] as AudioStreamPlayer3D
	pl.position = pos
	pl.pitch_scale = pitch
	if audio_unlocked or openingdemo:
		pl.play()

func _gunfire_at(i: int, from: Vector3, to: Vector3) -> void:
	# v15 逐发同步：枪口爆鸣（对面楼顶）+ 弹道呼啸（中段）立即触发，
	# 弹着/中弹延迟20-25ms（弹丸飞行+入肉）排队触发。
	gun_shot_count += 1
	_play_pool(muzzle_players, from, rng.randf_range(0.96, 1.04))
	gun_whiz_count += 1
	gun_pending.append({"at": -1.0, "kind": "whiz",
		"pos": (from + to) * 0.5 + Vector3(0, 0.1, 0.4), "delay": 0.012})
	if i in [6, 10, 16]:  # 三发命中映月（与中弹帧/瘫倒抽动同步）
		gun_pending.append({"at": -1.0, "kind": "hit",
			"pos": Vector3(woman_x, 1.05, woman_z), "delay": 0.02})
	elif i % 4 == 3:
		gun_pending.append({"at": -1.0, "kind": "glass",
			"pos": to, "delay": 0.025})
	else:
		gun_pending.append({"at": -1.0, "kind": "wall",
			"pos": to, "delay": 0.025})

func _update_tracers(t: float) -> void:
	# t 为扫射阶段时间；曳光逐发闪现、枪口火光同步、血雾/火花喷发
	var any := false
	for pend in gun_pending.duplicate():
		if float(pend["at"]) < 0.0:
			pend["at"] = t + float(pend["delay"])
		if t >= float(pend["at"]):
			gun_pending.erase(pend)
			match String(pend["kind"]):
				"whiz":
					_play_pool(whiz_players, pend["pos"],
						rng.randf_range(0.94, 1.06))
				"hit":
					gun_hit_count += 1
					_play_pool(hit_players, pend["pos"],
						rng.randf_range(0.97, 1.03))
				"glass", "wall":
					gun_impact_count += 1
					# impact池前2/后2为墙、中间2为玻璃，按kind选段
					var seg: Array = impact_players.slice(2, 4) \
						if String(pend["kind"]) == "glass" \
						else impact_players.slice(0, 2) + impact_players.slice(4, 6)
					_play_pool(seg, pend["pos"], rng.randf_range(0.95, 1.05))
	for ti in tracers.size():
		var tr: Dictionary = tracers[ti]
		if t >= float(tr["at"]) and not gun_fired.has(ti):
			gun_fired[ti] = true
			_gunfire_at(ti, tr["from"], tr["to"])
		var node := tr["node"] as MeshInstance3D
		var local: float = t - float(tr["at"])
		if local >= 0.0 and local < 0.055:
			var from: Vector3 = tr["from"]
			var to: Vector3 = tr["to"]
			node.visible = true
			node.look_at_from_position((from + to) * 0.5, to, Vector3.UP)
			node.scale = Vector3(1, 1, from.distance_to(to))
			any = true
			if spark_fx and to.z < 0.0:
				spark_fx.position = to
				spark_fx.emitting = true
		else:
			node.visible = false
	if muzzle_flash:
		muzzle_flash.visible = any
		muzzle_flash.scale = Vector3.ONE * (0.8 + 0.5 * absf(sin(t * 47.0)))
	if muzzle_light:
		muzzle_light.light_energy = 3.2 if any else 0.0
	if blood_fx:
		blood_fx.emitting = t > 0.55 and t < 3.6

func _hide_tracers() -> void:
	for tr in tracers:
		(tr["node"] as MeshInstance3D).visible = false
	if muzzle_flash:
		muzzle_flash.visible = false
	if muzzle_light:
		muzzle_light.light_energy = 0.0
	if blood_fx:
		blood_fx.emitting = false
	if spark_fx:
		spark_fx.emitting = false

# ================= 点击制：点地移动 + 白点两段式 =================
func _dot_mat(outdoor := false, phase := 0.0) -> Material:
	if outdoor:
		return _ripple_mat(phase)
	var m := StandardMaterial3D.new()
	m.render_priority = 20
	m.albedo_color = Color(1, 1, 1, 0.92)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.albedo_texture = _excl_texture()  # 细感叹号, 颜色由albedo_color染(白/黄)
	return m

func _add_dot(id: String, level: int, pos: Vector3, stand: float,
		action: String, arg := 0.0, floor_i := -1, stand_z := -1.0) -> void:
	var outdoor := _is_outdoor_level(level)
	var m := _dot_mat(outdoor, fposmod(pos.x * 0.173 + pos.y * 0.31, 1.0))
	var mi := _mark_quad(m, outdoor)
	mi.position = pos
	add_child(mi)
	click_dots.append({"id": id, "level": level, "pos": pos, "stand": stand,
		"action": action, "arg": arg, "floor": floor_i, "node": mi, "mat": m,
		"stand_z": stand_z, "outdoor": outdoor})

func _dot_floor_ok(cd: Dictionary) -> bool:
	# 交互点限定当前楼层: 办公楼比office_floor, 废楼比ruin_floor
	var fl := int(cd.get("floor", -1))
	if fl < 0:
		return true
	if int(cd["level"]) == 12:
		return fl == ruin_floor and not ruin_stair_active
	if int(cd["level"]) == 4:
		return fl == office_floor
	return true

func _dot_is_quest(id: String) -> bool:
	# 任务/事件类黄感叹号无距离限制; 其余普通互动白标2米内
	if id in ["battle", "office_in"]:
		return true
	if id.begins_with("ext_q_"):
		var st: Dictionary = _ext()["news_state"].get(id.trim_prefix("ext_q_"), {})
		return int(st.get("stage", 0)) == 1
	if id.begins_with("ext_ruin_en_"):
		return true
	if id.begins_with("office_inv_") or id == "office_shortcut_unlock":
		return true  # 办公楼证据/捷径=任务类黄标(P2-2A)
	if id == "bar_b01" and p14_called and not p14_met_may:
		return true  # 去BAR见阿May
	if id == "apt_door" and story_dead and p14_stage == 4:
		return true  # 回家休息
	if ali_quest_stage in [1, 2] and id in ["ali_staff",
			"ali_s_ledger", "ali_s_goods"]:
		return true  # 《多出来的一份》调查
	if rep_quest_stage in [1, 2] and id in ["rep_staff",
			"rep_w_terminal", "rep_w_archive", "rep_r08"]:
		return true  # 《二手货》调查
	if clinic_quest_stage in [1, 2] and id in ["clinic_staff",
			"clinic_b_archive", "clinic_b_fridge", "clinic_b_bed"]:
		return true  # 《两个名字》调查
	return false

func _dot_is_key(id: String) -> bool:
	# Hao 2026-12-25: 只有任务点与关键人物点显示圆点; 普通物件/店门/
	# 摊位/家具不显点, 但点物件本身仍可交互(点击判定不依赖显隐)
	return id in ["bar_b01", "bar_b04", "clinic_c01", "ali_g01", "rep_r06"] or id.begins_with("ext_npc_") or id == "ext_ruin_in"

func _build_click_dots() -> void:
	# 店门（公寓门单列）/ 摊位 / 后巷 / 阴井盖 / 楼梯 / 鐵門：统一白点无文字
	for dx in SHOP_DOORS:
		if abs(float(dx) - APT_DOOR_X) < 0.1:
			continue
		_add_dot("shop_%s" % dx, 0, Vector3(float(dx), 1.45, -3.85),
			float(dx), "shop", float(dx))
	_add_dot("apt_door", 0, Vector3(APT_DOOR_X, 1.45, -3.85), APT_DOOR_X, "apt_enter")
	for sx in [-21.3, -6.3, 8.3, 11.0, 20.6]:
		_add_dot("stall_%s" % sx, 0, Vector3(sx, 1.35, -2.2), sx, "stall")
	_add_dot("battle", 0, Vector3(18.6, 1.45, -0.6), 17.2, "battle")
	_add_dot("alley_in", 0, Vector3(ALLEY_X, 1.45, -3.9), ALLEY_X, "alley_in")
	_add_dot("manhole_down", 0, Vector3(MANHOLE_X, 0.55, 0.9), MANHOLE_X, "manhole_down")
	_add_dot("stair_up", 0, Vector3(28.5, 1.35, -1.4), 27.9, "nav_to", 33.0)
	_add_dot("roof_down", 1, Vector3(48.2, 4.75, -1.4), 47.6, "nav_to", 52.5)
	_add_dot("stair_down_street", 1, Vector3(30.2, 1.55, -1.4), 30.8, "nav_to", 26.5)
	_add_dot("alley_out", 2, Vector3(ALLEY_X, -2.1, -1.35), ALLEY_X, "alley_out")
	_add_dot("iron_door", 2, Vector3(-38.7, -2.15, -0.6), -38.55, "iron_door")
	_add_dot("manhole_up", 2, Vector3(-43.3, -1.15, -1.1), -42.7, "nav_to", -44.7)
	_add_dot("under_east_up", 2, Vector3(54.2, -2.2, -1.0), 53.6, "nav_to", 55.85)
	# BAR室内白点（layout.json 交互站位, 图纸坐标转世界: x=BAR_X+lx, z=-lz）
	_add_dot("bar_exit", 5, Vector3(BAR_X + 0.8, 1.45, -0.15), BAR_X + 0.8,
		"bar_exit", 0.0, -1, 0.65)
	_add_dot("bar_b01", 5, Vector3(BAR_X + 1.48, 1.30, -1.75), BAR_X + 1.48,
		"bar_b01", 0.0, -1, 1.22)
	_add_dot("bar_b02", 5, Vector3(BAR_X + 1.51, 1.35, -3.35), BAR_X + 1.51,
		"bar_b02", 0.0, -1, 3.08)
	_add_dot("bar_b03", 5, Vector3(BAR_X + 4.95, 1.55, -1.80), BAR_X + 4.95,
		"bar_b03", 0.0, -1, 1.22)
	_add_dot("bar_b04", 5, Vector3(BAR_X + 7.05, 1.55, -1.80), BAR_X + 7.05,
		"bar_b04", 0.0, -1, 1.22)
	_add_dot("bar_b05", 5, Vector3(BAR_X + 8.48, 1.55, -1.80), BAR_X + 8.48,
		"bar_b05", 0.0, -1, 1.22)
	# I2诊所白点(layout交互站位) + 地下白点
	_add_dot("clinic_exit", 6, Vector3(CLINIC_X + 0.7, 1.45, -0.15),
		CLINIC_X + 0.7, "clinic_exit", 0.0, -1, 0.65)
	_add_dot("clinic_c01", 6, Vector3(CLINIC_X + 1.25, 1.5, -2.1),
		CLINIC_X + 1.25, "clinic_c01", 0.0, -1, 1.35)
	_add_dot("clinic_c02", 6, Vector3(CLINIC_X + 3.13, 1.3, -2.05),
		CLINIC_X + 3.13, "clinic_c02", 0.0, -1, 1.30)
	_add_dot("clinic_c03", 6, Vector3(CLINIC_X + 4.55, 1.6, -3.87),
		CLINIC_X + 4.55, "clinic_c03", 0.0, -1, 3.10)
	_add_dot("clinic_c04", 6, Vector3(CLINIC_X + 6.4, 1.3, -2.2),
		CLINIC_X + 6.4, "clinic_c04", 0.0, -1, 1.35)
	_add_dot("clinic_c06", 6, Vector3(CLINIC_X + 8.62, 1.4, -3.87),
		CLINIC_X + 8.62, "clinic_c06", 0.0, -1, 3.02)
	_add_dot("clinic_c07", 6, Vector3(CLINIC_X + 8.04, 1.4, -2.15),
		CLINIC_X + 8.04, "clinic_c07", 0.0, -1, 1.35)
	_add_dot("clinic_staff", 6, Vector3(CLINIC_X + 10.35, 1.45, -0.85),
		CLINIC_X + 9.55, "clinic_staff", 0.0, -1, 0.85)
	_add_dot("clinic_b_exit", 7, Vector3(CLINIC_B_X + 0.4, 1.45, -0.85),
		CLINIC_B_X + 0.85, "clinic_b_exit", 0.0, -1, 0.85)
	_add_dot("clinic_b_bed", 7, Vector3(CLINIC_B_X + 3.2, 1.3, -1.55),
		CLINIC_B_X + 3.2, "clinic_b_bed", 0.0, -1, 0.70)
	_add_dot("clinic_b_fridge", 7, Vector3(CLINIC_B_X + 5.4, 1.6, -3.9),
		CLINIC_B_X + 5.4, "clinic_b_fridge", 0.0, -1, 3.05)
	_add_dot("clinic_b_archive", 7, Vector3(CLINIC_B_X + 7.2, 1.6, -3.9),
		CLINIC_B_X + 7.2, "clinic_b_archive", 0.0, -1, 3.05)
	_add_dot("clinic_b_workbench", 7, Vector3(CLINIC_B_X + 9.0, 1.4, -2.2),
		CLINIC_B_X + 9.0, "clinic_b_workbench", 0.0, -1, 1.40)
	_add_dot("clinic_b_storage", 7, Vector3(CLINIC_B_X + 11.45, 1.45, -0.85),
		CLINIC_B_X + 10.95, "clinic_b_storage", 0.0, -1, 0.85)
	# I3杂货白点(layout交互站位)+储藏室白点
	_add_dot("ali_exit", 8, Vector3(ALI_X + 0.7, 1.45, -0.15),
		ALI_X + 0.7, "ali_exit", 0.0, -1, 0.65)
	_add_dot("ali_g01", 8, Vector3(ALI_X + 1.22, 1.5, -2.50),
		ALI_X + 1.22, "ali_g01", 0.0, -1, 1.83)
	_add_dot("ali_g02", 8, Vector3(ALI_X + 3.03, 1.6, -3.35),
		ALI_X + 3.03, "ali_g02", 0.0, -1, 2.70)
	_add_dot("ali_g03", 8, Vector3(ALI_X + 4.90, 1.6, -3.35),
		ALI_X + 4.90, "ali_g03", 0.0, -1, 2.70)
	_add_dot("ali_g04", 8, Vector3(ALI_X + 6.73, 1.6, -3.27),
		ALI_X + 6.73, "ali_g04", 0.0, -1, 2.53)
	_add_dot("ali_g05", 8, Vector3(ALI_X + 8.55, 1.4, -3.04),
		ALI_X + 8.55, "ali_g05", 0.0, -1, 2.24)
	_add_dot("ali_g08", 8, Vector3(ALI_X + 2.30, 1.2, -1.83),
		ALI_X + 2.30, "ali_g08", 0.0, -1, 1.29)
	_add_dot("ali_staff", 8, Vector3(ALI_X + 9.55, 1.45, -0.85),
		ALI_X + 8.75, "ali_staff", 0.0, -1, 0.85)
	_add_dot("ali_s_exit", 10, Vector3(ALI_S_X + 0.4, 1.45, -0.85),
		ALI_S_X + 0.85, "ali_s_exit", 0.0, -1, 0.85)
	_add_dot("ali_s_ledger", 10, Vector3(ALI_S_X + 2.2, 1.3, -3.05),
		ALI_S_X + 2.2, "ali_s_ledger", 0.0, -1, 2.35)
	_add_dot("ali_s_goods", 10, Vector3(ALI_S_X + 3.7, 1.4, -3.0),
		ALI_S_X + 3.55, "ali_s_goods", 0.0, -1, 1.30)
	_add_dot("ali_s_lock", 10, Vector3(ALI_S_X + 0.75, 1.4, -3.05),
		ALI_S_X + 0.75, "ali_s_lock", 0.0, -1, 2.35)
	_add_dot("ali_s_backdoor", 10, Vector3(ALI_S_X + 4.45, 1.45, -0.85),
		ALI_S_X + 3.75, "ali_s_backdoor", 0.0, -1, 0.85)
	# I4维修白点(layout交互站位)+工房白点
	_add_dot("rep_exit", 9, Vector3(REP_X + 0.95, 1.45, -0.15),
		REP_X + 0.95, "rep_exit", 0.0, -1, 0.65)
	_add_dot("rep_r01", 9, Vector3(REP_X + 0.7, 1.6, -3.68),
		REP_X + 0.7, "rep_r01", 0.0, -1, 2.98)
	_add_dot("rep_r02", 9, Vector3(REP_X + 2.45, 1.5, -3.6),
		REP_X + 2.45, "rep_r02", 0.0, -1, 2.67)
	_add_dot("rep_r03", 9, Vector3(REP_X + 4.25, 1.5, -3.6),
		REP_X + 4.36, "rep_r03", 0.0, -1, 2.94)
	_add_dot("rep_r05", 9, Vector3(REP_X + 6.75, 1.6, -3.68),
		REP_X + 6.75, "rep_r05", 0.0, -1, 3.02)
	_add_dot("rep_r06", 9, Vector3(REP_X + 6.65, 1.4, -2.15),
		REP_X + 6.65, "rep_r06", 0.0, -1, 1.28)
	_add_dot("rep_r08", 9, Vector3(REP_X + 1.0, 1.1, -2.35),
		REP_X + 1.0, "rep_r08", 0.0, -1, 1.80)
	_add_dot("rep_staff", 9, Vector3(REP_X + 8.55, 1.45, -0.85),
		REP_X + 7.85, "rep_staff", 0.0, -1, 0.85)
	_add_dot("rep_w_exit", 11, Vector3(REP_W_X + 0.35, 1.45, -0.85),
		REP_W_X + 0.85, "rep_w_exit", 0.0, -1, 0.85)
	_add_dot("rep_w_terminal", 11, Vector3(REP_W_X + 1.1, 1.4, -3.2),
		REP_W_X + 1.1, "rep_w_terminal", 0.0, -1, 2.55)
	_add_dot("rep_w_bench", 11, Vector3(REP_W_X + 2.6, 1.3, -3.25),
		REP_W_X + 2.6, "rep_w_bench", 0.0, -1, 2.55)
	_add_dot("rep_w_archive", 11, Vector3(REP_W_X + 4.1, 1.5, -3.2),
		REP_W_X + 4.1, "rep_w_archive", 0.0, -1, 2.55)
	_add_dot("rep_w_monitor", 11, Vector3(REP_W_X + 4.55, 1.5, -1.9),
		REP_W_X + 4.0, "rep_w_monitor", 0.0, -1, 1.35)
	# NPC互动白点池(Hao 2026-12-24): 动态跟随客人/路人/店员, 靠近显示
	for i in 24:
		var nm := _dot_mat()
		var nmi := _mark_quad(nm)
		add_child(nmi)
		var om := _ripple_mat(fposmod(float(i) * 0.37, 1.0))
		var oquad := QuadMesh.new()
		oquad.size = Vector2(0.84, 0.84)
		oquad.material = om
		npc_dot_nodes.append({"node": nmi, "mat": nm, "info": {},
			"in_mesh": nmi.mesh, "out_mesh": oquad, "out_mat": om})
	# 点击反馈小标记（白色小环，落点闪现后淡出）
	var mm := _dot_mat() as StandardMaterial3D
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	click_marker = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.13
	tm.outer_radius = 0.17
	tm.material = mm
	click_marker.mesh = tm
	click_marker.material_override = mm
	click_marker.layers = L_WORLD
	click_marker.visible = false
	add_child(click_marker)

func _show_marker(pos: Vector3) -> void:
	if click_marker:
		click_marker.position = pos + Vector3(0, 0.04, 0)
		click_marker.visible = true
		click_marker_t = 0.6

func _cancel_nav() -> void:
	bar_path.clear()
	clinic_path.clear()
	ali_path.clear()
	rep_path.clear()
	nav_tz = -1.0
	nav_has = false
	hero_running = false
	nav_z_has = false
	pending_dot = ""
	armed_dot = ""
	pending_apt = -1
	armed_apt = -1
	apt_target = -1.0

func _nav_to(x: float, face := 0) -> void:
	# 目标钳制到可达范围（允许跨层：点远处连续走过楼梯/天桥）
	if hero_level in [9, 11]:
		var rorigin2 := _rep_origin()
		x = clampf(x, rorigin2 + 0.35, rorigin2 + _rep_w() - 0.35)
		var rtz := nav_tz if nav_tz > 0.0 else hero_rep_z
		rtz = clampf(rtz, 0.30, _rep_d() - 0.35)
		rep_path = _rep_path_to(x, rtz)
		nav_x = x
		nav_has = true
		nav_face = face
		nav_block_t = 0.0
		nav_prev_x = hero_x
		return
	if hero_level in [8, 10]:
		var aorigin2 := _ali_origin()
		x = clampf(x, aorigin2 + 0.35, aorigin2 + _ali_w() - 0.35)
		var atz := nav_tz if nav_tz > 0.0 else hero_ali_z
		atz = clampf(atz, 0.30, _ali_d() - 0.35)
		ali_path = _ali_path_to(x, atz)
		nav_x = x
		nav_has = true
		nav_face = face
		nav_block_t = 0.0
		nav_prev_x = hero_x
		return
	if hero_level in [6, 7]:
		var corigin2 := _clinic_origin()
		x = clampf(x, corigin2 + 0.35, corigin2 + _clinic_w() - 0.35)
		var ctz := nav_tz if nav_tz > 0.0 else hero_clinic_z
		ctz = clampf(ctz, 0.30, _clinic_d() - 0.35)
		clinic_path = _clinic_path_to(x, ctz)
		nav_x = x
		nav_has = true
		nav_face = face
		nav_block_t = 0.0
		nav_prev_x = hero_x
		return
	if hero_level == 5:
		x = clampf(x, BAR_X + 0.35, BAR_X + BAR_W - 0.35)
		var tz := nav_tz if nav_tz > 0.0 else hero_bar_z
		tz = clampf(tz, 0.30, 3.20)
		if tz > 1.55 and x - BAR_X > 3.85:
			tz = 1.22  # 吧台后员工区玩家不进, 目标收回主通道
		bar_path = _bar_path_to(x, tz)
		nav_x = x
		nav_has = true
		nav_face = face
		nav_block_t = 0.0
		nav_prev_x = hero_x
		return
	if hero_level == 12:
		x = clampf(x, RUIN_X + 0.6, RUIN_X + RUIN_W - 0.6)
	elif hero_level == 4:
		x = clampf(x, OFF_X + 0.6, OFF_X + OFF_W - 0.6)
	elif hero_level == 3:
		x = clampf(x, APT_X + 0.45, APT_X + 19.9)
	elif hero_level == 0:
		x = clampf(x, -32.8, 38.0)
	elif hero_level == 1:
		x = clampf(x, 20.0, 56.0)
	else:
		x = clampf(x, -45.5, 56.0)
	nav_x = x
	nav_has = true
	nav_face = face
	nav_block_t = 0.0
	nav_prev_x = hero_x
	if hero_level == 0 and hero_zoff < -0.35:
		nav_z = 0.0  # 在店门廊内先退回行走带再横移，不穿门垛
		nav_z_has = true

func _click_ground_bar(x: float, lz: float) -> void:
	pending_npc = {}
	hl_npc = {}
	pending_dot = ""
	armed_dot = ""
	nav_tz = clampf(lz, 0.30, 3.20)
	_nav_to(x, 1 if x > hero_x else -1)
	_show_marker(Vector3(nav_x, 0.0, -nav_tz))

func _click_ground_clinic(x: float, lz: float) -> void:
	pending_npc = {}
	hl_npc = {}
	pending_dot = ""
	armed_dot = ""
	nav_tz = clampf(lz, 0.30, _clinic_d() - 0.35)
	_nav_to(x, 1 if x > hero_x else -1)
	_show_marker(Vector3(nav_x, 0.0, -nav_tz))

func _click_ground_rep(x: float, lz: float) -> void:
	pending_npc = {}
	hl_npc = {}
	pending_dot = ""
	armed_dot = ""
	nav_tz = clampf(lz, 0.30, _rep_d() - 0.35)
	_nav_to(x, 1 if x > hero_x else -1)
	_show_marker(Vector3(nav_x, 0.0, -nav_tz))

func _click_ground_ali(x: float, lz: float) -> void:
	pending_npc = {}
	hl_npc = {}
	pending_dot = ""
	armed_dot = ""
	nav_tz = clampf(lz, 0.30, _ali_d() - 0.35)
	_nav_to(x, 1 if x > hero_x else -1)
	_show_marker(Vector3(nav_x, 0.0, -nav_tz))

func _click_ground_x(x: float) -> void:
	if hero_level == 4 and office_node and office_node.stair_active:
		return
	if hero_level == 12 and ruin_stair_active:
		return
	woman_armed = false
	pending_npc = {}
	hl_npc = {}
	pending_dot = ""
	armed_dot = ""
	pending_apt = -1
	armed_apt = -1
	p13_armed = ""
	p13_pending = ""
	_nav_to(x, 1 if x > hero_x else -1)
	_show_marker(Vector3(nav_x, hero_floor, _hero_z() if hero_level != 0 else 0.0))

func _find_dot(id: String) -> Dictionary:
	for cd in click_dots:
		if String(cd["id"]) == id:
			return cd
	return {}

func _click_dot(id: String) -> void:
	if battle_active or (hero_level == 4 and office_node and office_node.stair_active) \
			or (hero_level == 12 and ruin_stair_active):
		return  # 战斗中/走楼梯中白点不可触发
	var cd := _find_dot(id)
	if cd.is_empty() or int(cd["level"]) != hero_level:
		return
	if not _dot_floor_ok(cd):
		return
	_show_marker(Vector3(float(cd["stand"]), hero_floor,
		-float(cd.get("stand_z", 0.85)) if hero_level in [5, 6, 7, 8, 9, 10, 11]
		else _hero_z()))
	# 两段式：已站定在该白点前（armed）再点才进入/互动；
	# 未到站位时点（包括连点）只走近，绝不瞬移直接进。
	var at_stand := absf(hero_x - float(cd["stand"])) < 0.4
	if hero_level == 5:
		at_stand = Vector2(hero_x, hero_bar_z).distance_to(Vector2(
			float(cd["stand"]), float(cd.get("stand_z", 0.85)))) < 0.45
	elif hero_level in [8, 10]:
		at_stand = Vector2(hero_x, hero_ali_z).distance_to(Vector2(
			float(cd["stand"]), float(cd.get("stand_z", 0.85)))) < 0.45
	elif hero_level in [9, 11]:
		at_stand = Vector2(hero_x, hero_rep_z).distance_to(Vector2(
			float(cd["stand"]), float(cd.get("stand_z", 0.85)))) < 0.45
	elif hero_level in [6, 7]:
		at_stand = Vector2(hero_x, hero_clinic_z).distance_to(Vector2(
			float(cd["stand"]), float(cd.get("stand_z", 0.85)))) < 0.45
	if armed_dot == id and (at_stand or control_mode == "stick") and not nav_has and not nav_z_has:
		armed_dot = ""
		pending_dot = ""
		_dot_action(cd)
		return
	if pending_dot == id and nav_has:
		return  # 正在走近，连点不加速不瞬移
	pending_apt = -1
	armed_apt = -1
	hl_npc = {}
	if at_stand and not nav_has and not nav_z_has:
		# 已在旁: 首点只高亮(只视觉), 再点才交互(Hao 2026-12-25)
		armed_dot = id
		pending_dot = ""
		hero_dir = 1 if float(cd["stand"]) > hero_x + 0.05 else \
			(-1 if float(cd["stand"]) < hero_x - 0.05 else hero_dir)
		return
	armed_dot = ""
	pending_dot = id
	var stand := float(cd["stand"])
	if hero_level in [5, 6, 7, 8, 9, 10, 11]:
		nav_tz = float(cd.get("stand_z", 0.85))
	_nav_to(stand, 1 if stand > hero_x + 0.05 else (-1 if stand < hero_x - 0.05 else hero_dir))
	if absf(hero_x - stand) < 0.08 and hero_zoff > -0.35 and hero_level not in [5, 6, 7, 9, 11]:
		nav_has = false
		armed_dot = id  # 本来就站在门前：第一次点只高亮，仍需再点

func _dot_action(cd: Dictionary) -> void:
	match String(cd["action"]):
		"shop":  # 再点走入凹门廊；BAR走入室内, 其他店门廊内再点交易
			var shop_key := String(cd["id"]).trim_prefix("shop_")
			if shop_key == "-13.6":
				if hero_zoff < -0.4:
					_enter_bar()
				else:
					bar_entering = true
					nav_z = -3.6
					nav_z_has = true
					pending_dot = String(cd["id"])
				return
			if shop_key == "12.9":
				if hero_zoff < -0.4:
					_enter_ali()
				else:
					ali_entering = true
					nav_z = -3.6
					nav_z_has = true
					pending_dot = String(cd["id"])
				return
			if shop_key == "-23.8":
				if hero_zoff < -0.4:
					_enter_rep()
				else:
					rep_entering = true
					nav_z = -3.6
					nav_z_has = true
					pending_dot = String(cd["id"])
				return
			if shop_key == "1.9":
				if hero_zoff < -0.4:
					_enter_clinic()
				else:
					clinic_entering = true
					nav_z = -3.6
					nav_z_has = true
					pending_dot = String(cd["id"])
				return
			if hero_zoff < -0.4 and story_dead and SHOP_DEFS.has(shop_key):
				_open_shop(shop_key)
				armed_dot = String(cd["id"])
				return
			nav_z = 0.0 if hero_zoff < -0.4 else -3.6
			nav_z_has = true
			pending_dot = String(cd["id"])  # 到位后重新 armed，可再点退出
		"bar_exit":
			_exit_bar()
		"bar_b01", "bar_b02", "bar_b03", "bar_b04", "bar_b05":
			armed_dot = String(cd["id"])
			_bar_action(String(cd["action"]))
		"clinic_exit", "clinic_c01", "clinic_c02", "clinic_c03", \
				"clinic_c04", "clinic_c06", "clinic_c07", "clinic_staff", \
				"clinic_b_exit", "clinic_b_bed", "clinic_b_fridge", \
				"clinic_b_archive", "clinic_b_workbench", "clinic_b_storage":
			armed_dot = String(cd["id"])
			_clinic_action(String(cd["action"]))
		"ali_exit", "ali_g01", "ali_g02", "ali_g03", "ali_g04", \
				"ali_g05", "ali_g08", "ali_staff", "ali_s_exit", \
				"ali_s_ledger", "ali_s_goods", "ali_s_lock", \
				"ali_s_backdoor":
			armed_dot = String(cd["id"])
			_ali_action(String(cd["action"]))
		"rep_exit", "rep_r01", "rep_r02", "rep_r03", "rep_r05", \
				"rep_r06", "rep_r08", "rep_staff", "rep_w_exit", \
				"rep_w_terminal", "rep_w_bench", "rep_w_archive", \
				"rep_w_monitor":
			armed_dot = String(cd["id"])
			_rep_action(String(cd["action"]))
		"apt_enter":
			hero_x = APT_DOOR_X
			_try_interact()
		"alley_in", "alley_out":
			hero_x = ALLEY_X
			_try_interact()
		"manhole_down":
			if door_open:
				hero_x = MANHOLE_X
				_try_interact()
			else:
				armed_dot = String(cd["id"])  # 裡面鎖著：不进，保持站定
		"iron_door":
			if not door_open:
				_try_open_door()
			_nav_to(-41.5, -1)
		"nav_to":
			_nav_to(float(cd["arg"]), 1 if float(cd["arg"]) > hero_x else -1)
		"battle":
			if story_dead and p14_stage >= 5 and not battle_done:
				_start_battle()
			else:
				armed_dot = String(cd["id"])
		_ when String(cd["action"]).begins_with("office_"):
			armed_dot = String(cd["id"])
			if office_node:
				office_node.dot_action(cd)
		_ when String(cd["action"]).begins_with("ext_"):
			armed_dot = String(cd["id"])
			_ext_dot_action(cd)
		"stall":
			armed_dot = String(cd["id"])
			if story_dead:
				_p14_say([["摊主阿姐", "热乎的，吃点？€6。半夜还出来晃，想姐姐了直说，别饿着肚子逞强。"]])
				if p14_money >= 6:
					p14_money -= 6
					p14_inv["snack"] = int(p14_inv["snack"]) + 1
					if not p14_bought.has("snack"):
						p14_bought["snack"] = true
						p14_purchases += 1
					_p14_refresh_stage()
					_p14_save()
			_show_marker(Vector3(float(cd["stand"]), hero_floor, -2.2))

func _click_apt_dot(i: int) -> void:
	if battle_active:
		return  # 战斗中白点不可触发
	if hero_level != 3 or i < 0 or i >= apt_dots.size():
		return
	if _apt_dot_done(i):
		if armed_apt == i: armed_apt = -1
		if pending_apt == i: pending_apt = -1
		return  # v24 处理完的白点不可再点
	var d: Dictionary = apt_dots[i]
	_show_marker(Vector3(float(d["stand"]), 0.0, 0.9))
	if armed_apt == i and (absf(hero_x - float(d["stand"])) < 0.4 or control_mode == "stick") and not nav_has:
		armed_apt = -1
		pending_apt = -1
		hero_dir = int(d["face"])
		armed_apt = i  # 保持站定，可重复触发动作
		_apt_action(i)
		return
	if pending_apt == i and nav_has:
		return
	pending_dot = ""
	armed_dot = ""
	hl_npc = {}
	apt_face = int(d["face"])
	if absf(hero_x - float(d["stand"])) < 0.4 and not nav_has:
		armed_apt = i  # 首点高亮(只视觉), 再点交互
		pending_apt = -1
		hero_dir = apt_face
		return
	armed_apt = -1
	pending_apt = i
	_nav_to(float(d["stand"]), apt_face)
	if absf(hero_x - float(d["stand"])) < 0.08:
		nav_has = false
		hero_dir = apt_face
		armed_apt = i

func _nav_step(delta: float) -> void:
	if hero_level == 12 and ruin_stair_active:
		_ruin_stair_step(delta)
		return
	if hero_level == 4 and office_node and office_node.stair_active:
		office_node.stair_step(delta)
		return
	if hero_level in [9, 11] and nav_has:
		_rep_nav_step(delta)
		return
	if hero_level in [8, 10] and nav_has:
		_ali_nav_step(delta)
		return
	if hero_level in [6, 7] and nav_has:
		_clinic_nav_step(delta)
		return
	if hero_level == 5 and nav_has:
		_bar_nav_step(delta)
		return
	if nav_z_has:
		var dz := nav_z - hero_zoff
		if absf(dz) < 0.05:
			hero_zoff = nav_z
			nav_z_has = false
			if bar_entering:
				bar_entering = false
				pending_dot = ""
				_enter_bar()
				return
			if clinic_entering:
				clinic_entering = false
				pending_dot = ""
				_enter_clinic()
				return
			if ali_entering:
				ali_entering = false
				pending_dot = ""
				_enter_ali()
				return
			if rep_entering:
				rep_entering = false
				pending_dot = ""
				_enter_rep()
				return
			if pending_dot != "" and not nav_has:
				armed_dot = pending_dot  # 门廊进/出到位，站定可再点
				pending_dot = ""
		else:
			_move_hero_z(clampf(dz, -delta * 2.0, delta * 2.0))
		return
	if not nav_has:
		return
	var diff := nav_x - hero_x
	if absf(diff) < 0.06:
		nav_has = false
		hero_running = false
		if nav_face != 0:
			hero_dir = nav_face
		if pending_dot != "":
			armed_dot = pending_dot
			pending_dot = ""
		if pending_apt >= 0:
			armed_apt = pending_apt
			pending_apt = -1
		if p13_pending != "":
			p13_armed = p13_pending
			p13_pending = ""
		if hero_level == 3 and absf(hero_x - (woman_x - 0.78)) < 0.2:
			woman_armed = true
		return
	var nav_spd := _hero_speed() * (1.9 if hero_running else 1.0)  # 双击跑动
	_move_hero(clampf(diff, -delta * nav_spd, delta * nav_spd))
	# 被墙/铁门挡住走不动：取消导航，不原地踏步
	if absf(hero_x - nav_prev_x) < 0.0005:
		nav_block_t += delta
		if nav_block_t > 0.6:
			nav_has = false
			pending_dot = ""
			pending_apt = -1
	else:
		nav_block_t = 0.0
	nav_prev_x = hero_x


# ---- NPC互动点(Hao 2026-12-24): 靠近显白点, 点击走近对话; 战斗隐藏,
# 剧情/场景白点优先(点击判定先查click_dots), 不挡路 ----
func _npc_candidates() -> Array:
	# Hao 2026-12-25: 只有关键人物有互动圆点; 街上行人/室内顾客/摊位
	# 店员无点(顾客头顶气泡低频发言, 摊位点摊子交易)
	var out: Array = []
	if battle_active or opening or exam_active or act_kind != "":
		return out
	if hero_level == 5:
		if may_spr and may_spr.visible:
			out.append({"spr": may_spr, "kind": "may", "ref": {},
				"stand_x": may_spr.position.x - 0.85,
				"stand_z": clampf(-may_spr.position.z - 0.6, 0.65, 3.10)})
	elif hero_level == 6:
		if doctor_spr and doctor_spr.visible:
			out.append({"spr": doctor_spr, "kind": "doctor", "ref": {},
				"stand_x": CLINIC_X + 1.25, "stand_z": 1.35})
	elif hero_level == 8:
		if lin_spr and lin_spr.visible:
			out.append({"spr": lin_spr, "kind": "lin", "ref": {},
				"stand_x": ALI_X + 1.22, "stand_z": 1.83})
	elif hero_level == 9:
		if zhou_spr and zhou_spr.visible:
			out.append({"spr": zhou_spr, "kind": "zhou", "ref": {},
				"stand_x": REP_X + 6.65, "stand_z": 1.28})
	return out

func _guest_witness_tick() -> void:
	# 顾客无点击点: 任务证词靠走近听见气泡自动记下(Hao 2026-12-25)
	if hero_level == 8 and ali_quest_stage in [1, 2] and not ali_facts.has("witness") and ali_guests:
		for g in ali_guests.guests:
			if absf((g["spr"] as Sprite3D).position.x - hero_x) < 2.4:
				ali_facts["witness"] = true
				ali_quest_stage = 2
				ali_guests.force_bubble(g, "林姨留的那份饭，收的钱可不止饭钱。", 4.5)
				_p14_save()
				break
	if hero_level == 9 and rep_quest_stage in [1, 2] and not rep_facts.has("witness") and rep_guests:
		for g in rep_guests.guests:
			if absf((g["spr"] as Sprite3D).position.x - hero_x) < 2.4:
				rep_facts["witness"] = true
				rep_quest_stage = 2
				rep_guests.force_bubble(g, "那只二手义手，手指还会自己敲桌子。", 4.5)
				_p14_save()
				break

func _update_npc_dots(t: float) -> void:
	_guest_witness_tick()
	var cands := _npc_candidates()
	# 按距主角排序, 只显近处(不刷屏), 池外隐藏
	cands.sort_custom(func(a, b):
		return absf((a["spr"] as Sprite3D).position.x - hero_x) \
			< absf((b["spr"] as Sprite3D).position.x - hero_x))
	for i in npc_dot_nodes.size():
		var slot: Dictionary = npc_dot_nodes[i]
		var node := slot["node"] as MeshInstance3D
		if i >= cands.size():
			node.visible = false
			slot["info"] = {}
			continue
		var info: Dictionary = cands[i]
		var spr: Sprite3D = info["spr"]
		var dist := absf(spr.position.x - hero_x)
		if hero_level == 5:
			dist = Vector2(hero_x, hero_bar_z).distance_to(
				Vector2(spr.position.x, -spr.position.z))
		elif hero_level == 6:
			dist = Vector2(hero_x, hero_clinic_z).distance_to(
				Vector2(spr.position.x, -spr.position.z))
		elif hero_level == 8:
			dist = Vector2(hero_x, hero_ali_z).distance_to(
				Vector2(spr.position.x, -spr.position.z))
		elif hero_level == 9:
			dist = Vector2(hero_x, hero_rep_z).distance_to(
				Vector2(spr.position.x, -spr.position.z))
		var quest_n := (String(info["kind"]) == "may" and p14_called \
				and not p14_met_may) or (String(info["kind"]) == "doctor" \
				and clinic_quest_stage in [1, 2, 3]) \
				or (String(info["kind"]) == "lin" \
				and ali_quest_stage in [1, 2]) \
			or (String(info["kind"]) == "zhou" \
				and rep_quest_stage in [1, 2])
		var hl_n: bool = not hl_npc.is_empty() and hl_npc.get("spr") == spr
		var fade := _dot_fade(dist, quest_n or hl_n
			or (not pending_npc.is_empty()
			and pending_npc.get("spr") == spr))
		var outdoor_n := _is_outdoor_level(hero_level)
		node.mesh = slot["out_mesh"] if outdoor_n else slot["in_mesh"]
		var quest_overlap := false
		if not quest_n:
			for cdq in click_dots:
				if int(cdq["level"]) == hero_level and _dot_is_quest(String(cdq["id"])) \
						and (cdq["node"] as MeshInstance3D).visible \
						and absf((cdq["pos"] as Vector3).x - spr.position.x) < 1.1:
					quest_overlap = true  # 与任务点重合只启用任务点(Hao)
					break
		node.visible = fade > 0.02 and not pano and not battle_active and not quest_overlap
		node.position = spr.position + Vector3(0, 1.06 \
			+ (0.0 if outdoor_n else sin(t * 2.2 + float(i) * 0.7) * 0.035), 0.06)
		var npc_col := Color(1.0, 0.88, 0.25) if quest_n else Color(1, 1, 1)
		if hl_n and not quest_n:
			npc_col = Color(0.45, 0.95, 1.0)
		npc_col.a = ((0.82 + 0.18 * sin(t * 9.0)) if hl_n else 0.94) * fade
		node.scale = Vector3.ONE * (1.75 if hl_n else 1.0)
		_mark_set_color(slot["out_mat"] if outdoor_n else slot["mat"],
			npc_col, t)
		slot["info"] = info
	# 待对话NPC: 跟随站位走近, 到位自动对话
	if not pending_npc.is_empty():
		var pspr = pending_npc.get("spr")
		if not is_instance_valid(pspr) or not (pspr as Sprite3D).visible \
				or battle_active:
			pending_npc = {}
		else:
			var sx := float(pending_npc["stand_x"])
			if String(pending_npc["kind"]) == "street":
				sx = (pspr as Sprite3D).position.x \
					+ (0.85 if hero_x <= (pspr as Sprite3D).position.x else -0.85)
				pending_npc["stand_x"] = sx
			var arrived := absf(hero_x - sx) < 0.35 and not nav_has
			if hero_level == 5:
				arrived = Vector2(hero_x, hero_bar_z).distance_to(Vector2(sx,
					float(pending_npc["stand_z"]))) < 0.45 and not nav_has
			elif hero_level == 6:
				arrived = Vector2(hero_x, hero_clinic_z).distance_to(
					Vector2(sx, float(pending_npc["stand_z"]))) < 0.45 \
					and not nav_has
			elif hero_level == 8:
				arrived = Vector2(hero_x, hero_ali_z).distance_to(
					Vector2(sx, float(pending_npc["stand_z"]))) < 0.45 \
					and not nav_has
			elif hero_level == 9:
				arrived = Vector2(hero_x, hero_rep_z).distance_to(
					Vector2(sx, float(pending_npc["stand_z"]))) < 0.45 \
					and not nav_has
			if arrived:
				var info2 := pending_npc
				pending_npc = {}
				hl_npc = info2  # 到位先高亮(只视觉), 再点才对话
			elif not nav_has:
				if hero_level in [5, 6, 8, 9]:
					nav_tz = float(pending_npc["stand_z"])
				_nav_to(sx, 1 if sx > hero_x else -1)

func _click_npc_dot(screen_pos: Vector2) -> bool:
	var best: Dictionary = {}
	var best_d := 64.0
	for slot in npc_dot_nodes:
		var node := slot["node"] as MeshInstance3D
		if not node.visible or (slot["info"] as Dictionary).is_empty():
			continue
		var dd := cam.unproject_position(node.position).distance_to(screen_pos)
		if dd < best_d:
			best_d = dd
			best = slot["info"]
	if best.is_empty():
		return false
	if not hl_npc.is_empty() and hl_npc.get("spr") == best.get("spr"):
		hl_npc = {}
		pending_npc = {}
		_npc_talk(best)  # 已高亮再点才开启对话
		return true
	pending_dot = ""
	armed_dot = ""
	pending_npc = best
	if hero_level in [5, 6, 8, 9]:
		nav_tz = float(best["stand_z"])
	_nav_to(float(best["stand_x"]),
		1 if float(best["stand_x"]) > hero_x else -1)
	_show_marker(Vector3(float(best["stand_x"]), hero_floor,
		-float(best["stand_z"]) if hero_level in [5, 6, 8, 9] else _hero_z()))
	return true

func _npc_talk(info: Dictionary) -> void:
	var spr: Sprite3D = info["spr"]
	dlg_npc_spr = spr
	hero_dir = 1 if spr.position.x > hero_x else -1
	spr.flip_h = hero_x < spr.position.x
	npc_line_i += 1
	match String(info["kind"]):
		"zhou":
			_rep_zhou_talk()
		"guest":
			if hero_level == 9 and rep_quest_stage in [1, 2] \
					and not rep_facts.has("witness"):
				rep_facts["witness"] = true
				if rep_quest_stage < 2:
					rep_quest_stage = 2
				_p14_say([["取件的客人", "老周这儿的二手义肢，便宜是便宜。"
					+ "上回那只，手指还会自己敲桌子——前任主人的习惯，"
					+ "擦不干净。听说那人后来不见了。"],
					["Hao", "（证词有了。记录和货源再对上，就能摊牌。）"]])
				_p14_save()
				return
			if hero_level == 8 and ali_quest_stage in [1, 2] \
					and not ali_facts.has("witness"):
				ali_facts["witness"] = true
				if ali_quest_stage < 2:
					ali_quest_stage = 2
				_p14_say([["买菜的客人", "林姨每天留一份饭，收的钱可不止饭钱。"
					+ "那人没身份，不敢报警，只能认。"],
					["Hao", "（证词有了。账本和货物再对上，就能摊牌。）"]])
				_p14_save()
				return
			var g: Dictionary = info["ref"]
			if not g.is_empty():
				g["act"] = "talk"
			var lines := [
				"这雨下得没完。公司的人今晚又在东街口查证件，少往那边走。",
				"阿May的咖啡还是全街最稳的。坐吧，外面冷。",
				"听说办公楼那边夜里有灯。谁敢去看？反正不是我。",
				"你脸色不好。吃点东西再走，命比面子重要。"]
			_p14_say([["客人", lines[npc_line_i % lines.size()]]])
		"street":
			var lines2 := [
				"打听消息？东街口今晚有公司的人，别凑热闹。",
				"雨这么大还出来。BAR还开着，去躲躲吧。",
				"最近夜里总听见办公楼那边有动静，怪得很。",
				"摊子都快收了，要买吃的趁现在。"]
			_p14_say([["路人", lines2[npc_line_i % lines2.size()]]])
		"clerk":
			var cd := _find_dot("stall_%s" % float(info["ref"]["stall_x"]))
			if not cd.is_empty():
				_dot_action(cd)  # 店员走原摊位交易
			else:
				_p14_say([["店员", "吃点什么？热乎的。"]])
		"doctor":
			_clinic_doctor_talk()
		"lin":
			_ali_lin_talk()
		"may":
			if p14_called and not p14_met_may:
				_bar_action("bar_b01")
			elif p14_met_may:
				_p14_say([["阿May", "又来了。坐，咖啡还是酒？账先记着，命先留着。"]])
			else:
				_p14_say([["阿May", "喝点什么？柜台那边点单。"]])

func _handle_click(screen_pos: Vector2) -> void:
	# v17 防抖：触摸模拟鼠标已关（project.godot），此处再挡
	# 350ms 内重复事件，一次点击只推进一句/只触发一次
	var now_ms := Time.get_ticks_msec()
	var is_double := now_ms - last_click_msec < 550 \
		and screen_pos.distance_to(last_click_pos) < 110.0 \
		and not opening and not battle_active
	if now_ms - last_click_msec < 350 and not is_double:
		return
	last_click_msec = now_ms
	last_click_pos = screen_pos
	if is_double:
		hero_running = true  # 双击: 跑向该点
	elif not opening:
		hero_running = false  # 单击: 走
	if opening:
		# 开场中点击推进对话（洗手池/沙发段），说完进下一段
		if opening_phase == 0:
			if _advance_open_line():
				_next_opening(1)
		elif opening_phase == 3:
			if _advance_open_line():
				_next_opening(10)
		elif opening_phase == 10:
			if _advance_open_line():
				_next_opening(4)
		elif opening_phase == 8:
			if _advance_open_line():
				_next_opening(11)
		elif opening_phase == 11:
			_advance_open_line()  # 只推进对话: 到位+说完由_update_opening转21(旧版跳不存在的12卡死)
		elif opening_phase == 13:
			if _advance_open_line():
				_next_opening(14)
		elif opening_phase == 16:
			if _advance_open_line():
				_next_opening(17)
		elif opening_phase in [20, 21, 22]:
			_advance_open_line()  # 说完由_update_opening统一转段, 点击/AUTO同口径不丢事件
		return
	if battle_active:
		if group_battle and group_battle.result != "":
			_leave_battle()
		return  # 战斗中地面点击不穿透，指令走按钮
	if choice_panel and choice_panel.visible:
		return  # 选择按钮处理，地面点击不穿透
	if act_kind != "":
		return  # 动作演出中不打断
	if exam_active:  # 线索查看黑框独白，点击/AUTO 推进
		if _advance_open_line():
			exam_active = false
			if pending_choice != "":
				_show_choices()
		return
	if shop_panel and shop_panel.visible:
		shop_panel.visible = false
		return
	if bag_panel and bag_panel.visible:
		bag_panel.visible = false
		return
	# 先判白点（屏幕距离，取最近），再判地面点击走位
	# v15 点击判定加大适配手指（42→64，线索/映月68），且只认近显的点，
	# 远处点不显示也不误触（已选/站定目标除外）
	if hero_level == 3 and opening_phase == 9 and not story_dead:
		# v25 点映月本身（人物矩形+手指余量）
		if _dot_fade(absf(hero_x - (woman_x - 0.78)), woman_armed) > 0.10 \
				and _screen_rect(Vector4(woman_x - APT_X, 1.0, 0.9, 1.9),
					woman_z).has_point(screen_pos):
			_click_woman()
			return
	var best := ""
	var best_d := 64.0
	var best_plain := ""
	var best_plain_d := 64.0
	if hero_level == 3 and story_dead:
		# v25 点黄感叹号物件本身；重叠时取面积最小（最具体）者
		var clue_best := ""
		var clue_area := 1e18
		for pd in p13_dots:
			if _p13_dot_done(String(pd["id"])):
				continue  # v24 处理完的描边消失、不可再点
			var keep_p := p13_armed == String(pd["id"]) \
				or p13_pending == String(pd["id"])
			if _dot_fade(absf(hero_x - float(pd["stand"])), true) <= 0.10:  # 黄标常显可点
				continue
			var pr := _screen_rect(pd["rect"], float(pd["z"]))
			if pr.has_point(screen_pos) and pr.get_area() < clue_area:
				clue_area = pr.get_area()
				clue_best = String(pd["id"])
		if clue_best != "":
			_click_p13_dot(clue_best)
			return
	if hero_level == 3:
		var best_i := -1
		var best_area := 1e18
		for i in apt_dots.size():
			if _apt_dot_done(i):
				continue  # v24 处理完的描边消失、不可再点
			if _dot_fade(absf(hero_x - float(apt_dots[i]["stand"])),
					armed_apt == i or pending_apt == i) <= 0.10:
				continue
			var ar := _screen_rect(apt_dots[i]["rect"],
				float(apt_dots[i]["z"]))
			if ar.has_point(screen_pos) and ar.get_area() < best_area:
				best_area = ar.get_area()
				best_i = i
		if best_i >= 0:
			_click_apt_dot(best_i)
			return
	else:
		for cd in click_dots:
			if int(cd["level"]) != hero_level:
				continue
			if not _dot_floor_ok(cd):
				continue
			if String(cd["action"]) == "office_loot" and office_loot.has(String(cd["id"])):
				continue
			var cd_dist := absf(hero_x - float(cd["stand"]))
			if hero_level == 5:
				cd_dist = Vector2(hero_x, hero_bar_z).distance_to(Vector2(
					float(cd["stand"]), float(cd.get("stand_z", 0.85))))
			elif hero_level in [8, 10]:
				cd_dist = Vector2(hero_x, hero_ali_z).distance_to(Vector2(
					float(cd["stand"]), float(cd.get("stand_z", 0.85))))
			elif hero_level in [6, 7]:
				cd_dist = Vector2(hero_x, hero_clinic_z).distance_to(Vector2(
					float(cd["stand"]), float(cd.get("stand_z", 0.85))))
			elif hero_level in [9, 11]:
				cd_dist = Vector2(hero_x, hero_rep_z).distance_to(Vector2(
					float(cd["stand"]), float(cd.get("stand_z", 0.85))))
			if _dot_fade(cd_dist, _dot_is_quest(String(cd["id"]))
					or armed_dot == String(cd["id"]) \
					or pending_dot == String(cd["id"])) <= 0.10:
				continue
			var sp2: Vector2 = cam.unproject_position(cd["pos"])
			var dd2 := sp2.distance_to(screen_pos)
			if _dot_is_quest(String(cd["id"])):
				if dd2 < best_d:
					best_d = dd2
					best = String(cd["id"])
			elif dd2 < best_d and best == "":
				best_plain = String(cd["id"])
				best_plain_d = dd2
			elif dd2 < best_plain_d and best == "":
				best_plain = String(cd["id"])
				best_plain_d = dd2
		if best != "":
			_click_dot(best)  # 任务点优先, 与互动点重合只启用任务点
			return
		if _click_npc_dot(screen_pos):  # 其次关键人物
			return
		if best_plain != "":
			_click_dot(best_plain)  # 普通物件无点, 点物件本身
			return
	var from := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	if hero_level == 5:
		if absf(dir.y) > 0.001:
			var tg := -from.y / dir.y
			if tg > 0.0:
				var gp := from + dir * tg
				_click_ground_bar(gp.x, -gp.z)
		return
	if hero_level in [8, 10]:
		if absf(dir.y) > 0.001:
			var tg3 := -from.y / dir.y
			if tg3 > 0.0:
				var gp3 := from + dir * tg3
				_click_ground_ali(gp3.x, -gp3.z)
		return
	if hero_level in [9, 11]:
		if absf(dir.y) > 0.001:
			var tg4 := -from.y / dir.y
			if tg4 > 0.0:
				var gp4 := from + dir * tg4
				_click_ground_rep(gp4.x, -gp4.z)
		return
	if hero_level in [6, 7]:
		if absf(dir.y) > 0.001:
			var tg2 := -from.y / dir.y
			if tg2 > 0.0:
				var gp2 := from + dir * tg2
				_click_ground_clinic(gp2.x, -gp2.z)
		return
	var plane_z := 0.0 if hero_level == 0 else _hero_z()
	if absf(dir.z) > 0.001:
		var tt := (plane_z - from.z) / dir.z
		if tt > 0.0:
			_click_ground_x((from + dir * tt).x)

func _input(event: InputEvent) -> void:
	# F9家具编辑: 放_input在GUI焦点消费之前(web版按钮焦点/iframe曾吞键),
	# keycode与physical_keycode都认(Mac功能键映射差异)
	if event is InputEventKey and event.pressed and not event.echo \
			and (event.keycode == KEY_F9 or event.physical_keycode == KEY_F9):
		_furn_editor_toggle(furn_editor == null)
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if furn_editor:
		return  # 编辑模式不触发游戏点击
	# v15 双指捏合缩放（限幅1.0-2.4、松手保持）+ 鼠标滚轮同效；
	# 单指点击改为松手判定，第二指落下即取消点击，不与移动冲突。
	if event is InputEventMagnifyGesture:
		zoom_target = clampf(zoom_target * event.factor, 1.0, 2.4)
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP,
			MOUSE_BUTTON_WHEEL_DOWN]:
		var step := 1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP \
			else 1.0 / 1.12
		zoom_target = clampf(zoom_target * step, 1.0, 2.4)
		return
	var just_unlocked := false
	if not audio_unlocked and ((event is InputEventMouseButton and event.pressed)
			or (event is InputEventScreenTouch and event.pressed)
			or (event is InputEventKey and event.pressed)):
		_unlock_audio()
		just_unlocked = true
		if opening and event is InputEventMouseButton:
			return  # 首次点击只解锁声音，不推进开场
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_click(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = event.position
			if touch_points.size() == 1:
				touch_press_pos = event.position
				touch_press_msec = Time.get_ticks_msec()
				touch_suppress_click = just_unlocked and opening
			elif touch_points.size() == 2:
				pinch_active = true
				touch_suppress_click = true
				var pts: Array = touch_points.values()
				pinch_d0 = maxf((pts[0] as Vector2).distance_to(pts[1]), 1.0)
				pinch_z0 = zoom_target
		else:
			var was_pinch := pinch_active
			touch_points.erase(event.index)
			if touch_points.is_empty():
				pinch_active = false
				if not was_pinch and not touch_suppress_click \
						and Time.get_ticks_msec() - touch_press_msec < 700 \
						and event.position.distance_to(touch_press_pos) < 26.0:
					_handle_click(event.position)
				touch_suppress_click = false
	elif event is InputEventScreenDrag:
		if touch_points.has(event.index):
			touch_points[event.index] = event.position
		if pinch_active and touch_points.size() >= 2:
			var pts2: Array = touch_points.values()
			var d_now: float = (pts2[0] as Vector2).distance_to(pts2[1])
			zoom_target = clampf(pinch_z0 * d_now / pinch_d0, 1.0, 2.4)
		elif event.position.distance_to(touch_press_pos) > 26.0:
			touch_suppress_click = true  # 单指拖动不误判点击

func _apt_walk_to(target: float, max_steps := 400) -> bool:
	_nav_to(target, apt_face)
	for i in max_steps:
		if not nav_has:
			return absf(hero_x - target) < 0.1
		_nav_step(0.04)
	return not nav_has

func _run_apttest() -> void:
	var fails := 0
	hero_level = 3
	hero_x = APT_X + 0.85
	_apply_level_visibility()
	# 16 白点站位逐个点击走位可达
	for i in apt_dots.size():
		var d: Dictionary = apt_dots[i]
		apt_face = d["face"]
		if not _apt_walk_to(d["stand"]):
			fails += 1
			print("FAIL dot ", i + 1, " unreachable x=", hero_x)
		elif hero_dir != int(d["face"]):
			fails += 1
			print("FAIL dot ", i + 1, " facing")
	# 全程通行 玄关->阳台->玄关
	hero_x = APT_X + 0.5
	_move_hero(20.0)
	if hero_floor != 0.0:
		fails += 1; print("FAIL apartment floor_y=", hero_floor)
	if hero_x < APT_X + 19.7:
		fails += 1; print("FAIL walk to balcony x=", hero_x)
	_move_hero(-20.0)
	if hero_x > APT_X + 0.6:
		fails += 1; print("FAIL walk back entry x=", hero_x)
	# 出门到街道 / 街道进门
	hero_x = APT_X + 0.85
	_try_interact()
	if hero_level != 0 or abs(hero_x - APT_DOOR_X) > 0.1:
		fails += 1; print("FAIL exit to street level=", hero_level, " x=", hero_x)
	hero_x = APT_DOOR_X
	_try_interact()
	if hero_level != 3:
		fails += 1; print("FAIL enter apartment level=", hero_level)
	# 捷径：地下开门后从街道阴井盖出；街道 E 下井；公寓不通捷径
	door_open = true
	_apply_door()
	hero_level = 2
	hero_x = -43.0
	_move_hero(-3.0)
	if hero_level != 0 or abs(hero_x - MANHOLE_X) > 0.1:
		fails += 1; print("FAIL manhole exit level=", hero_level, " x=", hero_x)
	_try_interact()
	if hero_level != 2:
		fails += 1; print("FAIL manhole down level=", hero_level)
	hero_level = 3; hero_x = APT_X + 0.5
	_try_interact()
	if hero_level != 0:
		fails += 1; print("FAIL apartment no shortcut level=", hero_level)
	print("APTTEST ", "PASS 16/16 dots + walkthrough + doors" if fails == 0
		else "FAIL %d" % fails)
	get_tree().quit()

func _run_aptdemo() -> void:
	# 点击寻路演示：灶台(08) -> 床(14) -> 阳台(16)，真实自动走位转向
	demo_frame += 1
	var f := demo_frame
	if f == 1:
		hero_level = 3
		hero_x = APT_X + 0.85
		_apply_level_visibility()
	var targets := [7, 13, 15]  # 0-based: 08灶台 14床 16阳台
	var starts := [8, 130, 250]
	for k in targets.size():
		if f == starts[k]:
			_click_apt_dot(targets[k])
	_nav_step(0.07)
	cam_floor = 0.0
	_set_state(f / 10.0)
	if f >= 6:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/aptframe_%03d.png" % (f - 5))
	if f > 360:
		print("APTDEMO DONE x=", hero_x)
		get_tree().quit()

func _nav_until_done(max_steps := 2400) -> void:
	for i in max_steps:
		if not nav_has and not nav_z_has and not (office_node and office_node.stair_active):
			return
		_nav_step(1.0 / 30.0)

func _run_clicktest() -> void:
	var fails := 0
	# 1 点地走过去 + 再点改向
	hero_level = 0; hero_x = -18.0; hero_zoff = 0.0
	_apply_level_visibility()
	_click_ground_x(-14.0)
	_nav_until_done()
	if absf(hero_x + 14.0) > 0.1:
		fails += 1; print("FAIL click ground walk x=", hero_x)
	_click_ground_x(-20.0)
	for i in 15: _nav_step(1.0 / 30.0)
	_click_ground_x(-16.0)  # 中途改向
	_nav_until_done()
	if absf(hero_x + 16.0) > 0.1:
		fails += 1; print("FAIL click redirect x=", hero_x)
	# 2 店门两段式：点白点先走到门前站定（不进），连点不瞬移，再点才进门廊
	_click_dot("shop_-13.6")
	_click_dot("shop_-13.6")  # 未到站位连点
	if hero_zoff < -0.1:
		fails += 1; print("FAIL double click teleported into shop zoff=", hero_zoff)
	_nav_until_done()
	if absf(hero_x + 13.6) > 0.1 or hero_zoff < -0.1 or armed_dot != "shop_-13.6":
		fails += 1; print("FAIL shop stand x=", hero_x, " zoff=", hero_zoff, " armed=", armed_dot)
	_click_dot("shop_-13.6")  # 第二次点：走入BAR室内
	_nav_until_done()
	if hero_level != 5:
		fails += 1; print("FAIL bar second click enter level=", hero_level)
	# 3 BAR出口两段式回街道, 再点地面横移
	_click_dot("bar_exit"); _nav_until_done()
	_click_dot("bar_exit"); _nav_until_done()
	if hero_level != 0 or absf(hero_x + 13.6) > 0.1 or hero_zoff < -0.1:
		fails += 1; print("FAIL bar exit street level=", hero_level, " x=", hero_x)
	_click_ground_x(-17.0)
	_nav_until_done()
	if hero_zoff < -0.1 or absf(hero_x + 17.0) > 0.1:
		fails += 1; print("FAIL porch exit+walk x=", hero_x, " zoff=", hero_zoff)
	# 4 公寓门两段式进 / 白点01两段式出
	_click_dot("apt_door")
	_nav_until_done()
	if hero_level != 0 or armed_dot != "apt_door":
		fails += 1; print("FAIL apt door stand level=", hero_level)
	_click_dot("apt_door")
	if hero_level != 3:
		fails += 1; print("FAIL apt door second click enter level=", hero_level)
	_click_apt_dot(0)
	_nav_until_done()
	if hero_level != 3 or armed_apt != 0:
		fails += 1; print("FAIL apt dot01 stand level=", hero_level, " armed=", armed_apt)
	_click_apt_dot(0)
	if hero_level != 0:
		fails += 1; print("FAIL apt dot01 second click exit level=", hero_level)
	# 5 后巷两段式
	_click_dot("alley_in")
	_nav_until_done()
	if hero_level != 0:
		fails += 1; print("FAIL alley stand level=", hero_level)
	_click_dot("alley_in")
	if hero_level != 2:
		fails += 1; print("FAIL alley enter level=", hero_level)
	# 6 铁门未开：点地西行被挡取消导航不踏步；白点开门后可过
	door_open = false; _apply_door()
	hero_level = 2; hero_x = -36.0
	_click_ground_x(-43.0)
	_nav_until_done()
	if hero_x < -39.0 or nav_has:
		fails += 1; print("FAIL iron door blocks nav x=", hero_x, " nav=", nav_has)
	_click_dot("iron_door")
	_nav_until_done()
	if hero_level != 2 or armed_dot != "iron_door":
		fails += 1; print("FAIL iron door stand armed=", armed_dot)
	_click_dot("iron_door")  # 第二次点才开铁门
	_nav_until_done()
	if not door_open:
		fails += 1; print("FAIL iron door dot opens")
	# 7 阴井盖：地下白点爬出街道；街道白点两段式下井
	hero_level = 2; hero_x = -41.0
	_click_dot("manhole_up")
	_nav_until_done()
	if hero_level != 2 or armed_dot != "manhole_up":
		fails += 1; print("FAIL manhole up stand level=", hero_level)
	_click_dot("manhole_up")
	_nav_until_done()
	if hero_level != 0 or absf(hero_x - MANHOLE_X) > 0.2:
		fails += 1; print("FAIL manhole climb out level=", hero_level, " x=", hero_x)
	_click_dot("manhole_down")
	_nav_until_done()
	if hero_level != 0:
		fails += 1; print("FAIL manhole stand level=", hero_level)
	_click_dot("manhole_down")
	if hero_level != 2:
		fails += 1; print("FAIL manhole second click down level=", hero_level)
	# 8 摊位白点走近站定
	hero_level = 0; hero_x = 5.0; hero_zoff = 0.0
	_click_dot("stall_8.3")
	_nav_until_done()
	if absf(hero_x - 8.3) > 0.1 or armed_dot != "stall_8.3":
		fails += 1; print("FAIL stall stand x=", hero_x, " armed=", armed_dot)
	# 9 楼梯白点两段式上废楼
	hero_x = 25.0
	_click_dot("stair_up")
	_nav_until_done()
	if hero_level != 0 or armed_dot != "stair_up":
		fails += 1; print("FAIL stair stand level=", hero_level)
	_click_dot("stair_up")
	_nav_until_done()
	if hero_level != 1 or hero_floor < 0.5:
		fails += 1; print("FAIL stair climb level=", hero_level, " floor=", hero_floor)
	# 10 v15 白点近显：远处不显、近处渐显；缩放限幅
	if _dot_fade(2.1) > 0.01 or _dot_fade(3.0) > 0.01 \
			or _dot_fade(1.4) < 0.99 or _dot_fade(1.75) < 0.2 \
			or _dot_fade(1.75) > 0.8 or _dot_fade(9.0, true) < 0.99:
		fails += 1; print("FAIL dot proximity fade")
	zoom_target = clampf(zoom_target * 99.0, 1.0, 2.4)
	if zoom_target > 2.4:
		fails += 1; print("FAIL zoom clamp")
	zoom_target = 1.0; zoom_cur = 1.0
	# 11 v25 线索黄色感叹号（与白涟漪点区分）+ 安全屋无白点节点
	for pd in p13_dots:
		var mc: Color = pd["ocol"]
		if mc.g < 0.7 or mc.b > 0.35:
			fails += 1; print("FAIL clue mark not yellow ", pd["id"], " ", mc)
		if (pd["outlines"] as Array).is_empty():
			fails += 1; print("FAIL clue outline empty ", pd["id"])
	for ad in apt_dots:
		if (ad["outlines"] as Array).is_empty():
			fails += 1; print("FAIL apt outline empty")
	# 12 v25 点物件本身判定：冰箱矩形中心命中、远离物件不命中
	hero_level = 3
	_set_state(1.0)
	var fr := _screen_rect(apt_dots[5]["rect"], float(apt_dots[5]["z"]))
	if not fr.has_point(fr.get_center()):
		fails += 1; print("FAIL v25 object rect center")
	if fr.has_point(fr.get_center() + Vector2(400, 0)):
		fails += 1; print("FAIL v25 object rect too wide")
	# 13 全场景小圆点+慢扩散圈, 室内外统一(Hao 2026-12-25 00:33)
	var mark_by_id := {}
	for cd2 in click_dots:
		mark_by_id[String(cd2["id"])] = cd2
	if not (mark_by_id["battle"]["mat"] is ShaderMaterial) \
			or not (mark_by_id["stall_11.0"]["mat"] is ShaderMaterial) \
			or not (mark_by_id["bar_b03"]["mat"] is ShaderMaterial) \
			or not (mark_by_id["rep_w_terminal"]["mat"] is ShaderMaterial) \
			or not (npc_dot_nodes[0]["out_mat"] is ShaderMaterial):
		fails += 1; print("FAIL unified ripple material")
	story_dead = true; p14_stage = 5; battle_done = false
	hero_level = 0; hero_x = 11.8; hero_zoff = 0.0
	_apply_level_visibility()
	_set_state(2.0)
	if not (mark_by_id["battle"]["node"] as MeshInstance3D).visible:
		fails += 1; print("FAIL quest ripple far not visible")
	if (mark_by_id["stall_11.0"]["node"] as MeshInstance3D).visible:
		fails += 1; print("FAIL ordinary dot visible (only quest/key)")
	if (mark_by_id["shop_16.3"]["node"] as MeshInstance3D).visible:
		fails += 1; print("FAIL ordinary ripple far visible")
	# 室内普通点2米内显/2米外隐, 室内任务黄点无距离(BAR见阿May)
	hero_level = 5; hero_x = BAR_X + 4.95; hero_bar_z = 1.22
	p14_called = true; p14_met_may = false
	_apply_level_visibility(); _set_state(2.05)
	if (mark_by_id["bar_b03"]["node"] as MeshInstance3D).visible:
		fails += 1; print("FAIL indoor ordinary dot visible")
	if (mark_by_id["bar_b05"]["node"] as MeshInstance3D).visible:
		fails += 1; print("FAIL indoor ordinary ripple far visible")
	if not (mark_by_id["bar_b01"]["node"] as MeshInstance3D).visible:
		fails += 1; print("FAIL indoor quest ripple far not visible")
	var bq := ((mark_by_id["bar_b03"]["node"] as MeshInstance3D).mesh
			as QuadMesh).size
	if bq.x < 0.80 or bq.x > 0.88:
		fails += 1; print("FAIL indoor dot size off ", bq)
	hero_level = 0; hero_x = 11.8
	var oq := ((mark_by_id["stall_11.0"]["node"] as MeshInstance3D).mesh
			as QuadMesh).size
	if oq.x < 0.80 or oq.x > 0.88:
		fails += 1; print("FAIL outdoor dot size off ", oq)
	var bcol: Color = (mark_by_id["battle"]["mat"] as ShaderMaterial) \
		.get_shader_parameter("col")
	if bcol.g < 0.7 or bcol.b > 0.35:
		fails += 1; print("FAIL quest ripple not yellow ", bcol)
	# 14 高亮两段(Hao 2026-12-25): 近旁首点高亮(只视觉)不交互,
	# 点别处取消, 再点才交互
	hero_x = 11.0; hero_zoff = 0.0; armed_dot = ""; pending_dot = ""
	var money0 := p14_money
	_click_dot("stall_11.0")
	if armed_dot != "stall_11.0" or p14_money != money0:
		fails += 1; print("FAIL hl first tap armed=", armed_dot)
	_set_state(2.1)
	var hlcol: Color = (mark_by_id["stall_11.0"]["mat"] as ShaderMaterial) \
		.get_shader_parameter("col")
	if hlcol.b < 0.9 or hlcol.r > 0.6:
		fails += 1; print("FAIL hl not cyan ", hlcol)
	_click_ground_x(9.0)
	if armed_dot != "":
		fails += 1; print("FAIL hl not cancelled by ground tap")
	_nav_until_done()
	hero_x = 11.0
	_click_dot("stall_11.0")
	_click_dot("stall_11.0")  # 第二点才交互(买零食扣款或对话)
	if not exam_active and p14_money == money0:
		fails += 1; print("FAIL hl second tap no interact")
	_p14_finish_dialogue()
	print("CLICKTEST ", "PASS click-move + two-stage dots + proximity/zoom/clue" if fails == 0
		else "FAIL %d" % fails)
	get_tree().quit()

func _run_clickdemo() -> void:
	# 点击演示：点地走 -> 点BAR门白点走近站定 -> 再点进门廊 -> 点地退出走开
	demo_frame += 1
	var f := demo_frame
	if f == 1:
		hero_level = 0; hero_x = -18.5; hero_zoff = 0.0
		_apply_level_visibility()
	if f == 8:
		_click_ground_x(-15.2)
	if f == 58:
		_click_dot("shop_-13.6")
	if f == 108:
		_click_dot("shop_-13.6")
	if f == 175:
		_click_ground_x(-16.5)
	_nav_step(1.0 / 30.0)
	cam_floor = lerpf(cam_floor, hero_floor, 0.1)
	_set_state(t_now + 1.0 / 30.0)
	if f >= 4 and f % 6 == 1:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/clickframe_%03d.png" % (f / 3))
	if f > 292:
		print("CLICKDEMO DONE x=", hero_x, " zoff=", hero_zoff)
		get_tree().quit()

# ================= 开场亲密戏（v10 修订） =================
# 开场单一路线：餐桌吃饭 -> 走露台 -> 并肩看对面壁画(Hao抽烟) -> 看壁画聊天 -> 扫射突袭（2026-12-25 Hao删拥抱戏）
# 映月中弹死亡留信物、Hao 肩擦伤+肋骨挫伤。文艺晦涩聊天点击继续。
const OPEN_SOFA_H := 7.25   # 沙发座位（audiotest/v15demo 定位用）
const OPEN_SOFA_W := 7.25
const P13_RAIL_W := 19.45   # 映月靠栏位(旧)
const P13_MURAL_H := 17.85  # 并肩看壁画 Hao位(西)
const P13_MURAL_W := 18.50  # 并肩看壁画 映月位(东, 与曳光命中点对齐)
const P13_BODY_X := 11.35    # 拖进卧室尸体中心
const P13_KNEEL_H := 10.62   # Hao 跪地止血位
const OPEN_LINES_DEATH := [
	["Hao", "映月。映月！看着我，别睡——"],
	["映月", "好疼……他们……不是冲我……是冲你来的……"],
	["Hao", "别说话，我按住伤口了。血会止住的，你听我的。"],
	["映月", "止不住的……我知道……你肩膀也在流血……"],
	["Hao", "擦伤而已。你撑住，我打电话——"],
	["映月", "别打……他们会听见……我包里……那块牌子……别给任何人看……"],
	["映月", "还有……替我跟他说……说我今晚……没等他……"],
	["Hao", "映月？……映月！"]
]
const OPEN_LINES_EAT := [
	["映月", "尝尝，我绕过老街才买到的。你这冰箱啊，除了啤酒，只剩夜里回声。"],
	["Hao", "他知道你这么晚，还来给我送一顿饭吗？"],
	["映月", "他加班，灯还亮在另一条街。……我想见你，路就自己弯过来了。"],
	["Hao", "吃你的。筷子拿不稳，还学人把心事藏进袖口。"],
	["映月", "手抖怪楼梯太长，风又冷。刚才站在门口，我像走了很远的冬天。"],
	["Hao", "慢点吃。夜还长，没人跟你抢这点人间烟火。"],
	["映月", "你别忽然温柔。……你一温柔，我就分不清哪边是岸。"],
	["Hao", "怕什么？"],
	["映月", "怕哪天真靠了岸，就再也回不到原来的生活。……现在这样，隔着雾，刚刚好。"],
	["Hao", "吃完去阳台透透气。屋里闷，电视吵得像一场不散的雨。"],
	["映月", "好啊。你抽你的烟，我站在旁边，看对面墙上那个女人。"],
	["Hao", "别站太久。风凉，你又要把感冒赖到我头上。"]
]
const OPEN_LINES_TERRACE := [
	["映月", "走，阳台去。屋里闷得像没写完的信，电视吵得我头疼。"],
	["Hao", "刚吃完就走，胃不疼了？"],
	["映月", "胃不疼。……看，对面那面墙，她闭着眼睛，睫毛上全是雨。"],
	["Hao", "别靠太出去，栏杆旧了，经不起人把心事都压上去。"],
	["映月", "你这人，关心人都像在赶人。……他从没带我来过这样的地方。"],
	["Hao", "他带你去哪？灯很亮的餐厅，点一桌你不爱吃的菜？"],
	["映月", "闭嘴。抽你的烟，我就站这儿，陪你把这幅画看完一点。"]
]
const OPEN_LINES_MURAL_A := [
	["映月", "你看她。闭着眼睛，嘴角那点红，像一句没说完的话。"],
	["Hao", "……"],
	["映月", "画她的人肯定爱过她。不然线条不会这么舍不得收尾。"],
	["Hao", "也可能只是梯子不够高，画到一半就走了。"],
	["映月", "你这人，浪漫过敏。……她头发里还藏着半座城。"],
	["Hao", "烟抽完就进去。风把你的头发都吹成她的了。"],
	["映月", "那正好。今晚我借她的脸，站你旁边一会儿。"],
	["Hao", "别站太靠外。看归看，手扶着栏杆。"]
]
const OPEN_LINES_MURAL_B := [
	["映月", "你说她在等谁？等一个永远不回头的人吗？"],
	["Hao", "等天亮。墙上的女人，都比活人有耐心。"],
	["映月", "他要是看见我站在这儿看画，肯定又说我矫情。"],
	["Hao", "他不懂的多了。你不用把每件喜欢都翻译给他听。"],
	["映月", "……你抽烟的样子，比说话诚实。眉头又皱起来了。"],
	["Hao", "想你什么时候走。他快下班了吧。"],
	["映月", "赶我？画还没看完，月亮也没落。"],
	["Hao", "看完这支烟。我送你到楼下，别一个人走夜路。"],
	["映月", "嗯……等等，她眼睛上面，对面楼顶，那是什么——"]
]

func _build_shower_fx() -> void:
	# 淋浴水流：细长水线下落；蒸汽：软团缓慢上升扩散
	shower_water = GPUParticles3D.new()
	shower_water.amount = 170
	shower_water.lifetime = 0.55
	shower_water.position = Vector3(APT_X + 3.42, 1.12, -1.30)  # 池龙头水流
	var wm := ParticleProcessMaterial.new()
	wm.direction = Vector3(0, -1, 0)
	wm.spread = 7.0
	wm.initial_velocity_min = 2.6
	wm.initial_velocity_max = 3.4
	wm.gravity = Vector3(0, -3.0, 0)
	wm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	wm.emission_box_extents = Vector3(0.10, 0.02, 0.08)
	wm.color = Color(0.75, 0.88, 1.0, 0.35)
	shower_water.process_material = wm
	var wq := QuadMesh.new()
	wq.size = Vector2(0.013, 0.20)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.80, 0.92, 1.0, 0.38)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	wmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	wmat.vertex_color_use_as_albedo = true
	wq.material = wmat
	shower_water.draw_pass_1 = wq
	shower_water.layers = L_WORLD
	shower_water.emitting = false
	add_child(shower_water)
	shower_steam = GPUParticles3D.new()
	shower_steam.amount = 42
	shower_steam.lifetime = 2.6
	shower_steam.position = Vector3(APT_X + 3.05, 0.55, -0.95)
	var sm := ParticleProcessMaterial.new()
	sm.direction = Vector3(0.12, 1, 0)
	sm.spread = 24.0
	sm.initial_velocity_min = 0.16
	sm.initial_velocity_max = 0.34
	sm.gravity = Vector3(0, 0.05, 0)
	sm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sm.emission_box_extents = Vector3(0.34, 0.35, 0.14)
	sm.scale_min = 0.7
	sm.scale_max = 1.9
	sm.color = Color(0.85, 0.90, 0.97, 0.20)
	shower_steam.process_material = sm
	var sq2 := QuadMesh.new()
	sq2.size = Vector2(0.55, 0.55)
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = load_tex("steam")
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.vertex_color_use_as_albedo = true
	sq2.material = smat
	shower_steam.draw_pass_1 = sq2
	shower_steam.layers = L_WORLD
	shower_steam.emitting = false
	add_child(shower_steam)

# ---- 对话气泡(Hao 2026-12-25): 所有对话发言人头边漂浮小半透明白气泡,
# 内三点省略号依次亮, 轻微上下浮动; 换发言人滑跟随; 电话按听筒位置;
# 对话结束(dlg_panel隐藏)即消失。覆盖开篇/BAR/诊所/杂货/维修/路人
# (全部对话都经 _say 入口, 按发言人名解析场景精灵) ----
func _build_dlg_bubble(layer: CanvasLayer) -> void:
	dlg_bubble = Control.new()
	dlg_bubble.size = Vector2(42, 26)
	dlg_bubble.z_index = 108
	dlg_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlg_bubble.visible = false
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(13, 17), Vector2(24, 17),
		Vector2(15, 26)])
	tail.color = Color(0.94, 0.97, 1.0, 0.52)
	dlg_bubble.add_child(tail)
	var body := Panel.new()
	body.size = Vector2(42, 19)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(0.94, 0.97, 1.0, 0.52)
	bs.set_corner_radius_all(9)
	bs.border_color = Color(1, 1, 1, 0.35)
	bs.set_border_width_all(1)
	bs.shadow_color = Color(0, 0, 0, 0.25)
	bs.shadow_size = 3
	bs.shadow_offset = Vector2(0, 1)
	body.add_theme_stylebox_override("panel", bs)
	dlg_bubble.add_child(body)
	for i in 3:
		var dot := Panel.new()
		dot.size = Vector2(5, 5)
		dot.position = Vector2(9.5 + i * 9.5, 7)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ds := StyleBoxFlat.new()
		ds.bg_color = Color(0.16, 0.20, 0.28, 0.9)
		ds.set_corner_radius_all(3)
		dot.add_theme_stylebox_override("panel", ds)
		dlg_bubble.add_child(dot)
		dlg_bubble_dots.append(dot)
	layer.add_child(dlg_bubble)

func _dlg_speaker_spr() -> Sprite3D:
	# 发言人名 -> 场景精灵; 电话对方/画外返回 null(走听筒/隐藏)
	match dlg_who:
		"Hao":
			return hero
		"映月":
			return woman if woman and woman.visible else null
		"阿May":
			if dlg_phone:
				return null
			return may_spr if may_spr and may_spr.visible else null
		"沈医生":
			return doctor_spr if doctor_spr and doctor_spr.visible else null
		"林姨":
			return lin_spr if lin_spr and lin_spr.visible else null
		"老周":
			return zhou_spr if zhou_spr and zhou_spr.visible else null
		"接待員":
			if office_node and office_node.receptionist \
					and office_node.receptionist.visible:
				return office_node.receptionist
			return null
	# 客人/路人/店员/摊主/阿婆/讨要病人的人/护士等:
	# 优先最近对话的NPC精灵, 否则当前层离主角最近的可见客人/路人/店员
	if dlg_npc_spr and is_instance_valid(dlg_npc_spr) and dlg_npc_spr.visible:
		return dlg_npc_spr
	var best: Sprite3D = null
	var best_d := 6.0
	var pools: Array = []
	for gnode in [bar_guests, clinic_guests, ali_guests, rep_guests]:
		if gnode:
			for g in gnode.guests:
				pools.append(g["spr"])
	for c in stall_clerks:
		pools.append(c["spr"])
	for a in life_agents:
		pools.append(a["spr"])
	for n in npcs:
		pools.append(n["spr"])
	for sp in pools:
		var s3 := sp as Sprite3D
		if s3 and s3.visible:
			var d := absf(s3.position.x - hero_x)
			if d < best_d:
				best_d = d
				best = s3
	return best

func _update_dlg_bubble(t: float) -> void:
	if not dlg_bubble:
		return
	var dt := 0.016
	if dlg_bubble_prev_t >= 0.0:
		dt = clampf(absf(t - dlg_bubble_prev_t), 0.001, 0.10)
	dlg_bubble_prev_t = t
	var on := dlg_panel and dlg_panel.visible and not battle_active \
		and not pano and dlg_who != ""
	var anchor := Vector3.ZERO
	var have_anchor := false
	if on:
		var spr := _dlg_speaker_spr()
		if spr and is_instance_valid(spr):
			# 头边: 朝向一侧(flip_h=面朝左), 头顶略下
			var side := -1.0 if spr.flip_h else 1.0
			anchor = spr.position + Vector3(side * 0.34, 0.72, 0.05)
			have_anchor = true
		elif dlg_phone and hero:
			# 电话画外: 气泡贴主角听筒边(头侧)
			var hside := -1.0 if hero.flip_h else 1.0
			anchor = hero.position + Vector3(hside * 0.30, 0.82, 0.05)
			have_anchor = true
	if have_anchor and cam and not cam.is_position_behind(anchor):
		var sp := cam.unproject_position(anchor)
		# unproject为窗口像素坐标, UI为768x329逻辑坐标: 按可见矩形换算
		var vp := get_viewport().get_visible_rect().size
		if vp.x > 0.0 and absf(vp.x - VIEW.x) > 1.0:
			sp = Vector2(sp.x * VIEW.x / vp.x, sp.y * VIEW.y / vp.y)
		var target := sp + Vector2(-21.0, -30.0 + sin(t * 2.4) * 2.0)
		target.x = clampf(target.x, 4.0, VIEW.x - 46.0)
		target.y = clampf(target.y, 4.0, VIEW.y - 92.0)
		if dlg_bubble_pos.x < -100.0:
			dlg_bubble_pos = target
		else:
			# 换发言人滑跟随移动, 不瞬移
			dlg_bubble_pos = dlg_bubble_pos.lerp(target,
				1.0 - exp(-dt * 11.0))
		dlg_bubble_alpha = minf(dlg_bubble_alpha + dt * 6.0, 1.0)
	else:
		dlg_bubble_alpha = maxf(dlg_bubble_alpha - dt * 8.0, 0.0)
		if dlg_bubble_alpha <= 0.0:
			dlg_bubble_pos = Vector2(-999, -999)
	dlg_bubble.visible = dlg_bubble_alpha > 0.01
	if dlg_bubble.visible:
		dlg_bubble.position = dlg_bubble_pos
		dlg_bubble.modulate.a = dlg_bubble_alpha
		for i in dlg_bubble_dots.size():
			var dot := dlg_bubble_dots[i] as Panel
			# 三点依次亮: 1.26秒周期, 每点相位错开
			var ph := fmod(t * 0.794 + float(i) * 0.21, 1.0)
			var glow := pow(maxf(sin(ph * PI), 0.0), 2.0)
			dot.modulate.a = 0.30 + 0.70 * glow
			dot.position.y = 7.0 - glow * 1.6

func _say(who: String, text: String, dur := 3.2) -> void:
	dlg_who = who
	if dlg_panel:
		var name_col := "#7fb2ff" if who == "Hao" else "#ff9db4"
		dlg_label.text = "[b][color=%s]%s[/color][/b]：%s" % [name_col, who, text]
		dlg_panel.visible = true
		if dlg_hint:
			dlg_hint.visible = true
			dlg_hint.text = "AUTO 推进中" if dlg_auto else "点击继续 >"
		if caption_label:
			caption_label.visible = false
	dlg_t = dur
	if skip_btn:
		skip_btn.visible = opening or exam_active

func _toggle_auto() -> void:
	dlg_auto = not dlg_auto
	open_line_t = 0.0
	if skip_btn:
		skip_btn.visible = opening or exam_active

func _restart_opening() -> void:
	opening = true
	story_dead = false
	hero_wounded = false
	hero_seated = false
	hero_dir = 1
	hero_level = 3
	hero_floor = 0.0
	cam_floor = 0.0
	indoor_factor = 1.0
	hero_custom_y = 0.0
	hero.shaded = true  # 常驻规矩: shaded+室内环境光, 暖压调制补偿
	if apt_chair_e:
		apt_chair_e.position.x = APT_X + 6.42
		apt_chair_e.position.z = -0.32
		apt_chair_e.rotation.y = -PI / 2.0
	_apply_level_visibility()
	shower_water.emitting = false
	shower_steam.emitting = false
	_next_opening(20)

func _skip_dialogue() -> void:
	# v17 开发阶段：跳过当前对话/动作段到下个动作点，状态衔接
	# （位置/朝向/椅子/受损/伤势按段末状态补齐）
	if exam_active:
		exam_active = false
		if pending_choice != "":
			_show_choices()  # 跳过对话直达选择，不吞选择
		if dlg_panel: dlg_panel.visible = false
		if dlg_hint: dlg_hint.visible = false
		if skip_btn: skip_btn.visible = false
		return
	if not opening:
		return
	match opening_phase:
		20: _next_opening(11)
		21: _next_opening(22)
		22: _next_opening(14)
		11:
			hero_x = APT_X + P13_MURAL_H; woman_x = APT_X + P13_MURAL_W
			hero_custom_z = 1.82; woman_z = 2.55; hero_custom_y = 0.0
			_next_opening(21)
		14:
			_apply_damage(); _hide_tracers(); cam_shake = 0.0
			_next_opening(15)
		15:
			hero_x = APT_X + P13_KNEEL_H; woman_x = APT_X + P13_BODY_X
			hero_custom_z = 0.72; woman_z = 0.72; cam_shake = 0.0
			hero_custom_y = 0.0
			_next_opening(16)
		16: _next_opening(17)
	if skip_btn:
		skip_btn.visible = opening

func _start_open_lines(lines: Array) -> void:
	open_lines = lines
	open_line_idx = 0
	open_line_t = 0.0
	if lines.size() > 0:
		_say(lines[0][0], lines[0][1], 999.0)

func _advance_open_line() -> bool:
	# 返回 true = 本段对话已说完(越界后重复调用仍true且不再累加)
	if open_line_idx >= open_lines.size():
		return true
	open_line_idx += 1
	open_line_t = 0.0
	if open_line_idx >= open_lines.size():
		dlg_phone = false
		if dlg_panel:
			dlg_panel.visible = false
		if dlg_hint:
			dlg_hint.visible = false
		return true
	_say(open_lines[open_line_idx][0], open_lines[open_line_idx][1], 999.0)
	return false

func _open_lines_tick(delta: float, interval: float) -> bool:
	# AUTO 自动推进；返回 true = 本段说完（演示时加速）
	if not dlg_auto:
		return false
	if openingdemo:
		interval *= 0.30
	open_line_t += delta
	if open_line_t >= interval:
		return _advance_open_line()
	return false

func _init_opening() -> void:
	var no_open := demo or camdemo or fgdemo or ambientdemo or trafficdemo \
		or city_demo != "" \
		or skylinedemo or apttest or aptdemo or looptest or clicktest \
		or clickdemo or stairdemo or loopdemo or safedemo or alleydemo or v15demo \
		or p14test or p14demo or v22demo or v23demo or v24demo or v25demo or shot_name != "" or pano or bubbledemo or openingwalkdemo
	if p14test or p14demo or v22demo or v23demo or v24demo or v25demo:
		opening = false
		opening_phase = 17
		_p14_setup_free()
		return
	if not no_open and not openingdemo and not openingtest and not audiotest \
			and FileAccess.file_exists("user://nightingale_p14.cfg"):
		opening_phase = 17
		if _p14_load():
			return
	if no_open and not openingdemo and not openingtest:
		opening = false
		opening_phase = 9
		return
	# 单一开场: 餐桌吃饭 -> 露台并肩看壁画抽烟聊天 -> 被射杀
	opening = true
	hero_level = 3
	hero_floor = 0.0
	cam_floor = 0.0
	indoor_factor = 1.0
	hero.shaded = true  # 常驻规矩: shaded+室内环境光, 暖压调制补偿
	shower_water.emitting = false
	shower_steam.emitting = false
	_apply_level_visibility()
	_next_opening(20)

func _opening_walk(from_x: float, to_x: float, k: float) -> float:
	return lerpf(from_x, to_x, clampf(k, 0.0, 1.0))

func _opening_walk_k(elapsed: float, dist: float, avg_speed: float) -> float:
	# 梯形速度: 起步0.7s加速/末段0.9s减速, 不匀速突起突停; 帧由实际位移驱动
	if elapsed <= 0.0 or dist <= 0.0:
		return 0.0
	var total := dist / avg_speed
	if elapsed >= total:
		return 1.0
	var ta := 0.7
	var td := 0.9
	var vmax := dist / (total - (ta + td) * 0.5)
	var d := 0.0
	if elapsed < ta:
		d = 0.5 * vmax / ta * elapsed * elapsed
	elif elapsed < total - td:
		d = 0.5 * vmax * ta + vmax * (elapsed - ta)
	else:
		var rem := total - elapsed
		d = dist - 0.5 * vmax / td * rem * rem
	return clampf(d / dist, 0.0, 1.0)

func _update_opening(delta: float) -> void:
	opening_t += delta
	var t := opening_t
	match opening_phase:
		11:  # 起身走通行带去露台并肩看壁画(对话7句, 说完+到位才转21)
			var stand_k := clampf(t / 0.8, 0.0, 1.0)
			var stand_kw := clampf(t / 0.55, 0.0, 1.0)
			# 步伐根修(Hao实玩v33): 旧版此处手动hero_dist+=1.5*delta与_set_state
			# 按实际位移累计叠加, 腿速翻倍滑步; 现只由实际位移累计(帧距0.14m),
			# 速度1.5->平均1.18m/s梯形加减速, 起步与起身帧对齐不坐着滑
			var kh11 := _opening_walk_k(t - 0.8, P13_MURAL_H - open_from_h, 1.18)
			var kw11 := _opening_walk_k(t - 0.55, P13_MURAL_W - open_from_w, 1.18)
			hero_dir = 1
			woman_flip = false
			hero_custom = "hero-eat2-0" if t < 0.8 else ""
			hero_custom_y = 0.10 * (1.0 - stand_k)
			hero_x = APT_X + _opening_walk(open_from_h, P13_MURAL_H, kh11)
			var woman_prev_x := woman_x
			woman_x = APT_X + _opening_walk(open_from_w, P13_MURAL_W, kw11)
			woman_dist += absf(woman_x - woman_prev_x)
			# 纵深随行走进度走斜线, 不再前4.5s独立漂移致脚底横滑
			hero_custom_z = lerpf(_dine_seat_west().z, 0.9, stand_k * stand_k) \
				if kh11 <= 0.0 else lerpf(0.9, 1.82, kh11)
			woman_z = lerpf(_dine_seat_east().z, 0.9, stand_kw * stand_kw) \
				if kw11 <= 0.0 else lerpf(0.9, 2.55, kw11)
			if kw11 <= 0.0:
				woman_frame = "woman-eat-0"
			elif kw11 < 1.0:
				# 映月帧按实际距离(脚幅约0.44m/步, 帧距0.115m), 旧版按时间7fps滑步
				woman_frame = "woman-walk-%d" % (int(woman_dist / 0.115) % 8)
			else:
				woman_frame = "woman-standtalk-0"
			_open_lines_tick(delta, 2.9)
			if open_line_idx >= open_lines.size() and kh11 >= 1.0 and kw11 >= 1.0:
				_next_opening(21)
		12:  # 旧版卡死段残留恢复(点完对话误跳12): 直接进壁画对话
			hero_x = APT_X + P13_MURAL_H
			woman_x = APT_X + P13_MURAL_W
			hero_custom_z = 1.82
			woman_z = 2.55
			_next_opening(21)
		14:  # 扫射突袭：冲 Hao 来，并肩看壁画的映月被扫中瘫倒
			hero_dir = 1  # 面朝东(她与壁画方向)
			woman_flip = false
			# Hao 退半步蹲下抓她腋下: 14.95->14.75, 与拖行抓握偏移0.85衔接
			hero_x = APT_X + lerpf(P13_MURAL_H, P13_MURAL_W - 0.85,
				clampf((t - 0.55) / 1.4, 0.0, 1.0))
			woman_x = APT_X + P13_MURAL_W
			hero_custom_z = 2.30
			woman_z = 2.38
			_update_tracers(t)
			cam_shake = clampf(1.2 - t * 0.28, 0.0, 1.0) if t > 0.5 else 0.0
			if t < 0.55:  # 枪响前一瞬: 他叼烟、她看画, 尚无反应
				hero_custom = "hero-smoke-2"
				woman_frame = "woman-standtalk-0"
			elif t < 1.7:  # 中弹瘫坐, 他俯身伸手抓腋下(缺中弹专属帧, 用瘫坐帧过渡)
				hero_custom = "hero-drag-%d" % (int(t * 7.5) % 8)
				woman_frame = "woman-drag-3"
				if t > 0.65:
					_apply_damage()
			else:  # 她被托住上身后仰, 头朝西靠向他、脚朝东拖地
				hero_custom = "hero-drag-%d" % (int(t * 5.0) % 8)
				woman_frame = "woman-drag-%d" % (2 - mini(2, int((t - 1.7) * 1.2)))
			if t >= 2.65 and t < 2.88:
				woman_frame = "woman-drag-3"  # 第三发命中抽动瘫坐
			if t > 1.7 and not has_meta("p13_heart_played"):
				set_meta("p13_heart_played", true)
				if heart_player and (audio_unlocked or openingdemo):
					heart_player.play()
			if t > 1.05 and not has_meta("p13_shout"):
				set_meta("p13_shout", true)
				_say("Hao", "映月——！趴下！", 2.2)
			if t >= 4.7:
				_hide_tracers()
				cam_shake = 0.0
				_next_opening(15)
		15:  # 慌乱拖她进室内掩体：抓腋下面朝东(朝她)倒退向西拖行
			# 朝向铁律(Hao 2026-12-25): 她头西脚东, 头端靠他双手抓握点,
			# 脚端朝东拖地尾随; 他面朝东不翻转, 倒退向西。旧版dir=-1
			# 把他翻成面朝西、双手伸向无人侧, 身体在背后=反向, 已根修。
			hero_dir = 1
			woman_flip = false
			# 速度不匀：猛拖两步、踉跄停顿、再拖（旧版匀速太从容）
			var surge := t * 0.72 + sin(t * 2.1) * 0.22 + sin(t * 5.3) * 0.05
			var drag_from := P13_MURAL_W - 0.85  # 抓握偏移0.85: 双手落她肩腋
			var kd15 := clampf(surge / (drag_from - P13_KNEEL_H), 0.0, 1.0)
			var fr15 := int(t * 7.5) % 8
			hero_custom = "hero-drag-%d" % fr15
			woman_frame = "woman-drag-%d" % (int(t * 5.0) % 4)
			hero_x = APT_X + _opening_walk(drag_from, P13_KNEEL_H, kd15) \
				+ sin(t * 9.0) * 0.012  # 手抖/踉跄微晃
			woman_x = hero_x + lerpf(0.85, 0.73, kd15) + sin(t * 3.7) * 0.03  # 头端靠抓握点, 末端对齐尸体位
			hero_custom_z = lerpf(2.30, 0.72, kd15)
			woman_z = lerpf(2.38, 0.72, kd15) + sin(t * 2.9) * 0.03
			hero_custom_y = absf(sin(t * 7.5)) * 0.018
			cam_shake = 0.16 + 0.10 * absf(sin(t * 2.1))  # 呼吸急促的镜头微抖
			var drag_stage := int(get_meta("p13_drag_stage", 0))
			if t > 0.4 and drag_stage < 1:
				set_meta("p13_drag_stage", 1)
				_say("Hao", "映月！别睡——看着我！撑住，墙后面就安全了！", 2.4)
			elif t > 2.7 and drag_stage < 2:
				set_meta("p13_drag_stage", 2)
				_say("Hao", "肩膀使不上劲。你别松手，听见没有？别松手！", 2.4)
			elif t > 5.0 and drag_stage < 3:
				set_meta("p13_drag_stage", 3)
				_say("Hao", "快了……就快了。求你，喘口气给我听。", 2.4)
			if kd15 >= 1.0:
				cam_shake = 0.0
				hero_custom_y = 0.0
				_next_opening(16)
		16:  # 跪地按压止血失败，遗言+信物线索，她死亡（8句）
			hero_dir = 1
			woman_flip = false
			# 对话期间保持跪姿按压(Hao实玩): 帧0站立/3起身禁用,
			# 只在蹲(1)与跪压(2)间慢速按压, 不反复站起蹲下
			hero_custom = "hero-kneel-1" if fmod(t, 1.6) < 0.35 else "hero-kneel-2"
			woman_frame = "woman-dead-0"
			hero_x = APT_X + P13_KNEEL_H + sin(t * 11.0) * 0.008  # 手抖
			cam_shake = 0.10 * clampf(1.0 - t / 6.0, 0.0, 1.0)
			woman_x = APT_X + P13_BODY_X
			hero_custom_z = 0.72
			woman_z = 0.72
			_open_lines_tick(delta, 3.2)
			if open_line_idx >= open_lines.size():
				_next_opening(17)
		20:  # 餐桌对坐吃饭(12句)
			hero_dir = 1
			woman_flip = false
			var _ta := _dine_seat_west()
			var _tb := _dine_seat_east()
			hero_x = _ta.x
			woman_x = _tb.x
			hero_custom_z = _ta.z
			woman_z = _tb.z
			var idx20 := mini(open_line_idx, open_lines.size() - 1)
			var eat_fr := int(t * 1.6) % 4
			hero_custom = "hero-eat2-%d" % (eat_fr if open_lines[idx20][0] == "Hao" else 0)
			woman_frame = "woman-eat-%d" % (eat_fr if open_lines[idx20][0] == "映月" else 0)
			_open_lines_tick(delta, 2.8)
			if open_line_idx >= open_lines.size():
				_next_opening(11)
		21:  # 露台并肩看对面壁画: Hao抽烟, 她站旁边看画聊天(8句)
			hero_dir = 1  # 朝东看壁画
			woman_flip = false  # 与他同向并肩, 不回头不拥抱
			hero_x = APT_X + P13_MURAL_H
			woman_x = APT_X + P13_MURAL_W
			hero_custom_z = 2.30
			woman_z = 2.38
			hero_custom = "hero-smoke-%d" % (int(t * 1.4) % 4)
			woman_frame = "woman-standtalk-%d" % (1 + int(t * 2.4) % 2 \
				if open_lines[mini(open_line_idx, open_lines.size() - 1)][0] == "映月" else 0)
			_open_lines_tick(delta, 2.9)
			if open_line_idx >= open_lines.size():
				_next_opening(22)
		22:  # 继续并肩看壁画聊天(9句), 最后一句察觉楼顶
			hero_dir = 1
			woman_flip = false
			hero_x = APT_X + P13_MURAL_H
			woman_x = APT_X + P13_MURAL_W
			hero_custom_z = 2.30
			woman_z = 2.38
			hero_custom = "hero-smoke-%d" % (int(t * 1.1) % 4)
			woman_frame = "woman-standtalk-%d" % (1 + int(t * 2.4) % 2 \
				if open_lines[mini(open_line_idx, open_lines.size() - 1)][0] == "映月" else 0)
			_open_lines_tick(delta, 2.9)
			if open_line_idx >= open_lines.size():
				_next_opening(14)
		9, 17:
			pass

func _next_opening(phase: int) -> void:
	opening_phase = phase
	opening_t = 0.0
	if phase == 20:
		_start_open_lines(OPEN_LINES_EAT)
	if phase == 21:
		_start_open_lines(OPEN_LINES_MURAL_A)
	if phase == 22:
		_start_open_lines(OPEN_LINES_MURAL_B)
	if phase == 11:
		hero_seated = false
		# 起步帧对齐步态周期起点(frame0双脚触地), 不从跨步中间帧起步
		hero_dist = roundf(hero_dist / (0.14 * 8.0)) * 0.14 * 8.0
		woman_dist = 0.0
		open_from_h = (hero_x - APT_X) if hero_x > APT_X else 4.47
		open_from_w = (woman_x - APT_X) if woman_x > APT_X else 6.52
		_start_open_lines(OPEN_LINES_TERRACE)
	if phase == 14:
		hero_wounded = true  # 肩部擦伤+肋骨挫伤
		# v15 枪声逐发触发（见 _gunfire_at），不再整段播放旧混音；
		# 碎玻璃在受损时刻、心跳在第二串后主观声进入。
		gun_fired.clear(); gun_pending.clear()
		gun_shot_count = 0; gun_whiz_count = 0
		gun_impact_count = 0; gun_hit_count = 0
		if has_meta("p13_glass_played"):
			remove_meta("p13_glass_played")
		if has_meta("p13_heart_played"):
			remove_meta("p13_heart_played")
	if phase == 16:
		_start_open_lines(OPEN_LINES_DEATH)
	if phase == 17:
		opening = false
		story_dead = true
		hero_wounded = true
		hero_seated = false
		hero_custom = ""
		hero_custom_z = -999.0
		hero_custom_y = 0.0
		woman_frame = "woman-dead-0"
		_say("Hao", "……他们是冲我来的。先看清楚留下了什么。", 4.2)
		_apply_level_visibility()
	if phase == 9:
		opening = false
		hero_seated = true
		hero_custom = "hero-sitface-0"
		woman_frame = "woman-sitface-0"
		_say("映月", "点我，或者先去走走。别装不认识。", 3.6)
		_apply_level_visibility()

func _start_stand() -> void:
	if hero_stand_t > 0.0:
		return
	hero_stand_t = 0.55
	hero_custom = "hero-sitface-0"

func _talk_woman() -> void:
	var lines := ["过来坐一会儿，茶还热着。", "茶自己倒，我懒得动——夜把人坐软了。",
		"你围巾又歪了，像心事没系好。", "别站着看我，有话就慢慢说。",
		"他快下班了，你最好快点决定，今晚留不留我。"]
	_say("映月", lines[woman_talk_idx % lines.size()], 3.4)
	woman_talk_idx += 1
	woman_talk_t = 3.2
	woman_armed = true

func _click_woman() -> void:
	# 点她白点：两段式走近站定，再点交流；并排坐着时直接交流
	if hero_seated:
		_talk_woman()
		return
	if woman_armed and absf(hero_x - (woman_x - 0.78)) < 0.45 and not nav_has:
		_talk_woman()
		return
	woman_armed = false
	pending_apt = -1
	armed_apt = -1
	_nav_to(woman_x - 0.78, 1)
	_show_marker(Vector3(woman_x - 0.78, 0.0, 0.9))

func _click_p13_dot(id: String) -> void:
	if battle_active:
		return  # 战斗中橙色线索点不可触发
	# 两段式：先走近站定转向，再点查看（黑框独白）
	if _p13_dot_done(id):
		if p13_armed == id: p13_armed = ""
		if p13_pending == id: p13_pending = ""
		return  # v24 处理完的橙点不可再点、不重复发奖励
	for pd in p13_dots:
		if String(pd["id"]) != id:
			continue
		if p13_armed == id and (absf(hero_x - float(pd["stand"])) < 0.45 or control_mode == "stick") and not nav_has:
			p13_armed = ""
			if id == "corpse" and clues_examined.has("corpse"):
				_corpse_interact()
				return
			if id == "phone":
				_start_call()
				return
			var first := not clues_examined.has(id)
			clues_examined[id] = true
			if first:
				_exam_reward(id)
			if id in ["bag", "drawer", "medcab", "fridge", "wardrobe"]:
				_start_action("search", 1.8, func() -> void:
					_p14_say(_exam_lines(id))
					_p14_refresh_stage()
					_p14_save())
			else:
				exam_active = true
				_start_open_lines(_exam_lines(id))
				_p14_refresh_stage()
				_p14_save()
			return
		if absf(hero_x - float(pd["stand"])) < 0.45 and not nav_has:
			p13_armed = id  # 首点高亮(只视觉), 再点查看
			p13_pending = ""
			hero_dir = int(pd["face"])
			return
		p13_armed = ""
		p13_pending = id
		pending_apt = -1
		armed_apt = -1
		_nav_to(float(pd["stand"]), int(pd["face"]))
		_show_marker(Vector3(float(pd["stand"]), 0.0, 0.9))
		return

func _exam_lines(id: String) -> Array:
	match id:
		"corpse":
			return [["Hao", "映月……身体还热着。像只是睡着了。"],
				["Hao", "三处枪伤，全在背上。她替我挡了。"],
				["Hao", "对不起。这句我这辈子没对谁说过。"],
				["Hao", "不能让她一直躺在这里。再点她，想办法处理——找阿May，或我自己来。"]]
		"token":
			return [["Hao", "黑色金属牌，环形徽记，中间一道竖线。没有字。"],
				["Hao", "她说别给任何人看。她从哪弄来的？"],
				["Hao", "先收起来。知道这牌子的人，就是知道今晚的人。"]]
		"bag":
			return [["Hao", "映月的包。口红、钥匙、€45 现金，手机锁着。"],
				["Hao", "她今晚本来没打算过夜。包都没放下，就……"],
				["Hao", "现金先拿着。活下去比体面重要。"]]
		"drawer":
			return [["Hao", "书桌抽屉：€35、旧收据、一张没写完的纸。"],
				["Hao", "纸上只有半句：别信穿制服的。谁写的？我不记得写过。"]]
		"medcab":
			return [["Hao", "药柜：绷带两卷，止痛药一板。"],
				["Hao", "够包肩膀了。背包里用，别站着流血发呆。"]]
		"fridge":
			return [["Hao", "冰箱：昨天的剩意面、一瓶饮料。"],
				["Hao", "意面拿去灶台热。饿着肚子，脑子转不动。"]]
		"wardrobe":
			return [["Hao", "衣柜里外套口袋有 €20。还有件干净衬衫。"],
				["Hao", "血衣换下来。出去见人，别像刚杀完人。"]]
		"shells":
			return [["Hao", "弹壳……口径不小，底火标记被磨掉了。"],
				["Hao", "专业的人干的，不是街头混混。"],
				["Hao", "对面楼顶。距离这么远还压得这么准。"]]
		"holes":
			return [["Hao", "弹孔全冲着椅子那个位置散开。"],
				["Hao", "他们要杀的是我。她正好并肩站在我旁边。"],
				["Hao", "串灯也打断了。整面墙都是他们的靶纸。"]]
		"tv":
			return [["Hao", "电视屏幕碎了，摇滚乐停了。"],
				["Hao", "屋里一下子安静得不像话。"],
				["Hao", "肩膀在流血，肋骨一呼吸就疼。得先处理伤，再想别的。"]]
	return [["Hao", "……"]]

func _hero_blood_texture(frame_name: String) -> Texture2D:
	# 肩伤血迹生成到人物帧同画布(96x84), alpha乘人物帧alpha并内缩边缘,
	# 血块只落在身体轮廓内部(Hao实玩: 旧版通用血块漂浮出肩外穿模)
	if hero_blood_cache.has(frame_name):
		return hero_blood_cache[frame_name]
	var hero_tex := load_tex(frame_name)
	if hero_tex == null:
		return null
	var him := hero_tex.get_image()
	var bim := load_tex("blood-splash").get_image()
	bim.resize(36, 46, Image.INTERPOLATE_BILINEAR)
	var out := Image.create(him.get_width(), him.get_height(), false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	out.blit_rect(bim, Rect2i(0, 0, 36, 46), Vector2i(42, 6))
	for y in out.get_height():
		for x in out.get_width():
			var c := out.get_pixel(x, y)
			if c.a <= 0.001:
				continue
			var ha := him.get_pixel(x, y).a
			var edge := 1.0
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx < 0 or ny < 0 or nx >= him.get_width() or ny >= him.get_height() or him.get_pixel(nx, ny).a < 0.5:
					edge = 0.25
					break
			c.a *= ha * edge
			out.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(out)
	hero_blood_cache[frame_name] = tex
	return tex

func _run_openingwalkdemo() -> void:
	# 开场行走段录制: 餐桌起身->走阳台(快速点完对话)->壁画对话->扫射开始
	# 每0.5秒模拟一次真实点击推进对话(重置防抖=间隔足够的人手点击)
	if demo_frame == 0:
		_restart_opening()
		_update_opening(0.01)
		hero_dist = 0.0
		_next_opening(11)
		_hero_prev_x = hero_x
		DirAccess.make_dir_recursive_absolute("res://capture")
	demo_frame += 1
	var f := demo_frame
	if f % 15 == 0 and opening_phase in [11, 21, 22, 16]:
		last_click_msec = 0
		_handle_click(Vector2(384, 200))
	_update_opening(1.0 / 30.0)
	cam_floor = 0.0
	_set_state(f / 30.0)
	if f % 2 == 0:
		get_viewport().get_texture().get_image().save_png(
			"res://capture/walk-%s_%04d.png" % [walkcap, f / 2])
	if f % 30 == 0:
		print("WALKCAP ", walkcap, " t=", snappedf(f / 30.0, 0.1),
			" phase=", opening_phase, " hero_x=", snappedf(hero_x - APT_X, 0.01),
			" hero_dist=", snappedf(hero_dist, 0.01),
			" line=", open_line_idx, "/", open_lines.size())
	if (opening_phase == 17 and opening_t > 1.0) or f > 1800:
		print("WALKCAP DONE ", walkcap, " phase=", opening_phase, " frames=", f)
		get_tree().quit()

func _run_openingdemo() -> void:
	if demo_frame == 0 and not dlg_auto:
		_toggle_auto()  # 演示用 AUTO 自动推进对话
	demo_frame += 1
	var f := demo_frame
	_update_opening(1.0 / 12.0)  # 演示时间加速，动作连续
	cam_floor = 0.0
	_set_state(f / 12.0)
	if f >= 4 and f % 3 == 1:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/%sframe_%03d.png" % ["p13" if p13demo else "open", f / 6])
	if v27demo and f == 3:
		get_viewport().get_texture().get_image().save_png("res://v27-version-firstline.png")
		print("V27DEMO phase=", opening_phase, " line=", open_line_idx)
		get_tree().quit()
	if healthydemo and opening_phase == 20 and open_line_idx >= 2 and not has_meta("eat_shot"):
		set_meta("eat_shot", true)
		get_viewport().get_texture().get_image().save_png("res://healthy-eat-ingame.png")
	if healthydemo and opening_phase == 21 and open_line_idx >= 2 and not has_meta("smoke_shot"):
		set_meta("smoke_shot", true)
		get_viewport().get_texture().get_image().save_png("res://healthy-smoke.png")
	if healthydemo and opening_phase == 22 and open_line_idx >= 2 and not has_meta("mural_shot"):
		set_meta("mural_shot", true)
		get_viewport().get_texture().get_image().save_png("res://opening-mural.png")
	if healthydemo and opening_phase == 14 and opening_t > 1.15 and not has_meta("hshoot_shot"):
		set_meta("hshoot_shot", true)
		get_viewport().get_texture().get_image().save_png("res://healthy-shooting.png")
	if healthydemo and opening_phase == 15 and opening_t > 2.0 and not has_meta("drag_shot"):
		set_meta("drag_shot", true)
		get_viewport().get_texture().get_image().save_png("res://healthy-drag.png")
	if p13demo and opening_phase == 14 and opening_t > 1.15 and not has_meta("shooting_shot"):
		set_meta("shooting_shot", true)
		get_viewport().get_texture().get_image().save_png("res://opening-p13-shooting.png")
	if p13demo and opening_phase == 16 and open_line_idx >= 3 and not has_meta("death_shot"):
		set_meta("death_shot", true)
		get_viewport().get_texture().get_image().save_png("res://opening-p13-death.png")
	if p13demo and not opening and story_dead and f > 99999 and not has_meta("free_shot"):
		set_meta("free_shot", true)
		get_viewport().get_texture().get_image().save_png("res://opening-p13-free.png")
	if not opening and f > 30 and story_dead:
		# P1-3 自由演示：带伤走近尸体白点，再点查看独白
		if not has_meta("p13_step"):
			set_meta("p13_step", 0)
		var pstep := int(get_meta("p13_step"))
		if pstep == 0:
			_click_p13_dot("corpse")
			set_meta("p13_step", 1)
		elif pstep == 1 and not nav_has:
			get_viewport().get_texture().get_image().save_png("res://opening-p13-free.png")
			_click_p13_dot("corpse")
			set_meta("p13_step", 2)
		elif pstep == 2 and exam_active:
			if _open_lines_tick(1.0 / 12.0, 0.4):
				exam_active = false
				set_meta("p13_step", 3)
		elif pstep == 3:
			print("P13DEMO DONE phase=", opening_phase, " x=", hero_x,
				" wounded=", hero_wounded, " damaged=", apt_damaged)
			get_tree().quit()
		_nav_step(1.0 / 12.0)
	elif healthydemo and not opening and f > 30 and story_dead:
		get_viewport().get_texture().get_image().save_png("res://healthy-free.png")
		print("HEALTHYDEMO DONE phase=", opening_phase, " wounded=", hero_wounded)
		get_tree().quit()
	elif not opening and f > 30:
		# 自由走动演示：点地起身走开，再点她走近交流
		if not has_meta("free_step"):
			set_meta("free_step", 0)
		var step := int(get_meta("free_step"))
		if step == 0:
			_click_ground_x(APT_X + 10.6)
			_start_stand()
			set_meta("free_step", 1)
		elif step == 1 and not nav_has and hero_stand_t <= 0.0:
			_click_woman()
			set_meta("free_step", 2)
		elif step == 2 and not nav_has:
			_click_woman()
			set_meta("free_step", 3)
		if hero_stand_t > 0.0:
			hero_stand_t -= 1.0 / 12.0
			var k := clampf(1.0 - hero_stand_t / 0.55, 0.0, 1.0)
			hero_custom_y = 0.10 * (1.0 - k)
			hero_custom_z = lerpf(-1.08, 0.9, k * k)
			if hero_stand_t <= 0.0:
				hero_seated = false
				hero_custom = ""
				hero_custom_z = -999.0
				hero_custom_y = 0.0
		elif not hero_seated:
			_nav_step(1.0 / 12.0)
	if f > 3600:
		print("OPENINGDEMO DONE phase=", opening_phase, " x=", hero_x,
			" seated=", hero_seated)
		get_tree().quit()

func _run_v15demo() -> void:
	# v15 截图演示：白点近显 / 双指缩放效果 / 琥珀线索+方向弱提示
	demo_frame += 1
	var f := demo_frame
	if f == 1:
		opening = false; opening_phase = 9; story_dead = false
		hero_level = 3; hero_x = APT_X + 7.45; hero_dir = 1
		woman_x = APT_X + OPEN_SOFA_W; woman_z = -1.40
		woman_frame = "woman-sitface-0"; woman_flip = true
		hero.shaded = true  # 常驻规矩: shaded+室内环境光, 暖压调制补偿
		_apply_level_visibility()
	if f == 20:
		zoom_target = 2.0  # 模拟双指放大（松手保持）
	if f == 45:
		zoom_target = 1.0
		story_dead = true; hero_wounded = true; opening_phase = 17
		_apply_damage()
		woman_frame = "woman-dead-0"; woman_flip = false
		woman_x = APT_X + P13_BODY_X; woman_z = 0.72
		hero_x = APT_X + 4.00  # 最近线索(电视)4.4m外，弱提示显示方向距离
	if f == 70:
		hero_x = APT_X + 10.55  # 走近尸体，琥珀点近显
	_set_state(f / 10.0)
	if f == 16:
		get_viewport().get_texture().get_image().save_png(
			"res://v15-dots-near.png")
	if f == 40:
		get_viewport().get_texture().get_image().save_png(
			"res://v15-zoom.png")
	if f == 64:
		get_viewport().get_texture().get_image().save_png(
			"res://v15-clue-hint.png")
	if f == 88:
		get_viewport().get_texture().get_image().save_png(
			"res://v15-clue-near.png")
		print("V15DEMO DONE zoom_cur=", zoom_cur)
		get_tree().quit()

func _run_audiotest() -> void:
	# 本地验证：解锁后逐场景跑混音，打印各音频节点 playing/音量/监听位置
	_unlock_audio()
	var fails := 0
	for scene in ["apt-opening", "apt-sofa", "street", "underground", "apt-post", "office-b1", "office-2f", "office-3f", "clinic-basement"]:
		match scene:
			"apt-opening":
				hero_level = 3; hero_x = _dine_seat_west().x
				hero_custom_z = _dine_seat_west().z; opening = true; opening_phase = 20
			"apt-sofa":
				hero_level = 3; hero_x = APT_X + OPEN_SOFA_H
				hero_custom_z = -1.08; opening = true; opening_phase = 20
			"street":
				hero_level = 0; hero_x = -13.6; hero_custom_z = -999.0
				opening = false; opening_phase = 17
			"underground":
				hero_level = 2; hero_x = 0.0; hero_custom_z = -999.0
			"apt-post":
				hero_level = 3; hero_x = APT_X + 11.0; hero_custom_z = -999.0
				story_dead = true; opening = false; opening_phase = 17
			"office-b1": hero_level = 4; office_floor = 0; hero_x = 215.0; opening = false
			"office-2f": hero_level = 4; office_floor = 2; hero_x = 215.0; opening = false
			"office-3f": hero_level = 4; office_floor = 3; hero_x = 215.0; opening = false
			"clinic-basement": hero_level = 7; hero_x = 0.0; opening = false
		for i in 240:  # 4秒混音淡入（街头曲3s延迟内起播）
			_update_audio_mix(1.0 / 60.0)
		var tv := amb_players.get("tv") as AudioStreamPlayer3D
		var sh := amb_players.get("shower") as AudioStreamPlayer3D
		print("AUDIOTEST ", scene,
			" listener=", audio_listener.position,
			" apt_music playing=", music_apt.playing, " db=", snappedf(music_apt.volume_db, 0.1),
			" street playing=", music_street.playing, " db=", snappedf(music_street.volume_db, 0.1),
			" restricted playing=", music_restricted.playing, " db=", snappedf(music_restricted.volume_db, 0.1),
			" tv playing=", tv.playing, " db=", snappedf(tv.volume_db, 0.1),
			" shower db=", snappedf(sh.volume_db, 0.1))
		match scene:
			"apt-opening":
				if not music_apt.playing or music_apt.volume_db < -21.0: fails += 1
				if not tv.playing or tv.volume_db < -42.0: fails += 1
				if sh.volume_db > -30.0: fails += 1  # 单一路线无淋浴段, 水声应静默
			"street":
				if not music_street.playing or music_street.volume_db < -16.0: fails += 1
			"underground":
				if not music_restricted.playing or music_restricted.volume_db < -21.0: fails += 1
			"apt-post":
				if not music_restricted.playing or music_restricted.volume_db < -24.0: fails += 1
	# v15 枪声逐发同步：模拟扫射阶段时间轴，22发曳光=22枪口/呼啸，
	# 弹着19 + 中弹3；电视受损立即停。
	gun_fired.clear(); gun_pending.clear()
	gun_shot_count = 0; gun_whiz_count = 0
	gun_impact_count = 0; gun_hit_count = 0
	woman_x = APT_X + 18.50; woman_z = 2.38
	var gt := 0.0
	while gt < 3.4:
		gt += 1.0 / 60.0
		_update_tracers(gt)
	print("AUDIOTEST gunfire shots=", gun_shot_count, " whiz=", gun_whiz_count,
		" impacts=", gun_impact_count, " body_hits=", gun_hit_count)
	if gun_shot_count != 22 or gun_whiz_count != 22 \
			or gun_impact_count != 19 or gun_hit_count != 3:
		fails += 1
	apt_damaged = false
	_apply_damage()
	var tv_after := amb_players.get("tv") as AudioStreamPlayer3D
	if tv_after and tv_after.playing:
		fails += 1; print("FAIL tv rock not cut")
	print("AUDIOTEST MASTER loaded=", master_audio_loaded, " events=", combat_sfx.size(),
		" buses=", AudioServer.bus_count,
		" missing_bgm=8")
	if master_audio_loaded != 164 or combat_sfx.size() != 77: fails += 1
	for b in ["Ambience", "Music", "DiegeticMusic", "SFX", "UI", "Dialogue/Voice"]:
		if AudioServer.get_bus_index(b) < 0: fails += 1
	print("AUDIOTEST ", "PASS" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit()

func _run_openingtest() -> void:
	var fails := 0
	_restart_opening()
	if opening_phase != 20: fails += 1; print("FAIL start phase=", opening_phase)
	var idx0 := open_line_idx
	_handle_click(Vector2(100, 100)); _handle_click(Vector2(100, 100))
	if open_line_idx != idx0 + 1:
		fails += 1; print("FAIL click debounce idx=", open_line_idx)
	_restart_opening()
	if not dlg_auto: _toggle_auto()
	var seen := {}
	var hug_seen := false
	var drag_dir_ok := true
	for i in 17000:
		if not opening: break
		seen[opening_phase] = true
		_update_opening(1.0 / 30.0)
		if hero_custom.begins_with("hero-hug") or woman_frame.begins_with("woman-hug"):
			hug_seen = true
		if opening_phase == 15 and (hero_dir != 1 or woman_flip or woman_x <= hero_x):
			drag_dir_ok = false  # 拖行: 他面朝东抓腋下倒退向西, 她头西脚东在东侧
		_set_state(i / 30.0)
	if hug_seen: fails += 1; print("FAIL hug frame used in opening")
	if not drag_dir_ok: fails += 1; print("FAIL drag orientation")
	for ph in [20, 11, 21, 22, 14, 15, 16]:
		if not seen.has(ph): fails += 1; print("FAIL phase missing ", ph)
	for ph in [0, 1, 2, 3, 10, 4, 5, 6, 7, 8, 12, 13]:
		if seen.has(ph): fails += 1; print("FAIL deleted phase seen ", ph)
	if opening or opening_phase != 17 or not story_dead or not hero_wounded:
		fails += 1; print("FAIL end phase=", opening_phase, " dead=", story_dead)
	if not apt_damaged or not damage_root.visible:
		fails += 1; print("FAIL apartment damage not applied")
	if absf(hero_x - (APT_X + P13_KNEEL_H)) > 0.05:
		fails += 1; print("FAIL kneel hero x=", hero_x)
	if absf(woman_x - (APT_X + P13_BODY_X)) > 0.05:
		fails += 1; print("FAIL body woman x=", woman_x)
	_click_p13_dot("corpse")
	_nav_until_done()
	if p13_armed != "corpse": fails += 1; print("FAIL corpse dot not armed x=", hero_x)
	_click_p13_dot("corpse")
	if not exam_active or open_lines.size() < 2: fails += 1; print("FAIL corpse exam not started")
	while exam_active:
		if _advance_open_line(): exam_active = false
	if not clues_examined.has("corpse"): fails += 1; print("FAIL clue examined not marked")
	var x0 := hero_x
	_nav_to(APT_X + 14.0, 1)
	for i in 30: _nav_step(1.0 / 30.0)
	if absf(absf(hero_x - x0) - 1.55) > 0.25: fails += 1; print("FAIL wounded speed dx=", hero_x - x0)
	# 回归(Hao实玩v33): 走阳台段快速点完对话不得卡死在不存在的phase12,
	# 且步伐距离只按实际位移累计(旧版手动叠加翻倍滑步)
	_restart_opening()
	_update_opening(0.01)
	hero_dist = 0.0
	_next_opening(11)
	_hero_prev_x = hero_x
	var walk_x0 := hero_x
	for i in 40:
		last_click_msec = 0
		_handle_click(Vector2(384, 200))
		_update_opening(1.0 / 30.0)
		_set_state(i / 30.0)
	if opening_phase != 11: fails += 1; print("FAIL walk-click phase=", opening_phase)
	for i in 900:
		if opening_phase != 11: break
		_update_opening(1.0 / 30.0)
		_set_state(i / 30.0)
	if opening_phase != 21: fails += 1; print("FAIL walk-arrive phase=", opening_phase)
	var walk_dx := hero_x - walk_x0
	if absf(hero_dist - walk_dx) > 0.05:
		fails += 1; print("FAIL walk-dist hero_dist=", hero_dist, " dx=", walk_dx)
	clues_examined["token"] = true
	clues_examined["shells"] = true
	clues_examined["bag"] = true
	_sync_pickup_nodes()
	if clue_token_node.visible: fails += 1; print("FAIL pickup token still visible")
	for n in clue_shell_nodes:
		if (n as Node3D).visible: fails += 1; print("FAIL pickup shell still visible")
	if apt_furn_refs.has("bag") and (apt_furn_refs["bag"] as Node3D).visible:
		fails += 1; print("FAIL pickup bag still visible")
	clues_examined.erase("token"); clues_examined.erase("shells"); clues_examined.erase("bag")
	_sync_pickup_nodes()
	print("OPENINGTEST ", "PASS single(eat12->terrace7->mural8->mural9->shooting->drag(head-west/face-east)->death8, no hug frames)" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit()

# ================= S1 环境音 + S2 音乐 =================
# 发射器（AudioStreamPlayer3D，距离衰减+声像随主角位置）：
# 中文为主：拉麵-21.3 market_cn_stall、煎餅-6.3 market_cn_dusk、
#   配鎖/东段8.3 street_mandarin_crowd（弱）；炒锅 stall_wok 同两摊。
# 意大利语为主：BAR-13.6 bar_it_ordering、RISTORANTE4.35 market_it_roma、
#   ALIMENTARI12.9 market_it_roma(错时)、FRUTTA20.6 street_it_piazza。
# 底声 city_traffic_bed 2D；公寓 roomtone+fridge(厨房3D)；
# 露台 balcony_distant_bilingual 随露台位置渐强、室内弱、街道关。
# 音乐：street_lights 进街延迟20s低音量-24dB、曲间沉默40s；
# bar_noir_piano BAR 处3D声源；restricted_zone 仅地下低音量。
# 对话：音乐再压-8dB、街声底-4dB。首次点击解锁。
func _ensure_bus(n: String) -> void:
	if AudioServer.get_bus_index(n) < 0:
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, n)

func _ogg(path: String, loop: bool) -> AudioStream:
	var st: AudioStream = load(path)
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = loop
	return st

func _amb3d(key: String, file: String, pos: Vector3, vol: float,
		unit := 7.0, maxd := 42.0) -> void:
	var pl := AudioStreamPlayer3D.new()
	pl.stream = _ogg("res://assets/audio/ambience/" + file, true)
	pl.bus = "Ambience"
	pl.position = pos
	pl.volume_db = vol
	pl.set_meta("base_db", vol)
	pl.unit_size = unit
	pl.max_distance = maxd
	pl.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(pl)
	amb_players[key] = pl

func _amb2d(key: String, file: String, vol: float, bus := "Ambience") -> AudioStreamPlayer:
	var pl := AudioStreamPlayer.new()
	pl.stream = _ogg("res://assets/audio/ambience/" + file, true)
	pl.bus = bus
	pl.volume_db = vol
	pl.set_meta("base_db", vol)
	add_child(pl)
	amb_players[key] = pl
	return pl

func _build_audio_s1s2() -> void:
	for b in ["Ambience", "Music", "DiegeticMusic", "SFX", "UI", "Dialogue", "Dialogue/Voice"]:
		_ensure_bus(b)
	# 中文区
	_amb3d("cn_ramen", "market_cn_stall_loop.ogg", Vector3(-21.3, 1.4, -2.2), -9.0)
	_amb3d("cn_jianbing", "market_cn_dusk_loop.ogg", Vector3(-6.3, 1.4, -2.2), -9.0)
	_amb3d("cn_crowd", "street_mandarin_crowd_loop.ogg", Vector3(8.3, 1.4, -2.0), -18.0)
	_amb3d("wok_ramen", "stall_wok_loop.ogg", Vector3(-21.3, 1.1, -2.2), -17.0, 3.5, 18.0)
	_amb3d("wok_jianbing", "stall_wok_loop.ogg", Vector3(-6.3, 1.1, -2.2), -17.0, 3.5, 18.0)
	# 意大利语区
	_amb3d("it_bar", "bar_it_ordering_loop.ogg", Vector3(-13.6, 1.4, -3.4), -9.0)
	_amb3d("it_risto", "market_it_roma_loop.ogg", Vector3(4.35, 1.4, -3.4), -10.0)
	_amb3d("it_alim", "market_it_roma_loop.ogg", Vector3(12.9, 1.4, -3.4), -12.0)
	_amb3d("it_frutta", "street_it_piazza_loop.ogg", Vector3(20.6, 1.4, -2.2), -10.0)
	# 底声/室内/露台
	_amb2d("traffic_bed", "city_traffic_bed_loop.ogg", -60.0)
	_amb2d("balcony", "balcony_distant_bilingual_loop.ogg", -60.0)
	_amb2d("roomtone", "apartment_roomtone_loop.ogg", -60.0)
	# 场所专属环境音(Hao 2026-12-24 23:18): 每场所自己的音效, 室内不再沙沙声
	# BAR=真实意语人声loop+杯碟蒸汽收银细节层; 诊所/杂货/维修=程序合成loop
	# (gen_place_ambience.py; 真实音源缺口见docs/13)
	_amb2d("place_bar_voice", "bar_it_ordering_loop.ogg", -60.0)
	_amb2d("place_bar_detail", "place_bar_detail_loop.ogg", -60.0)
	_amb2d("place_clinic", "place_clinic_loop.ogg", -60.0)
	_amb2d("place_grocery", "place_grocery_loop.ogg", -60.0)
	_amb2d("place_repair", "place_repair_loop.ogg", -60.0)
	# MASTER办公楼/诊所局部设备声: B1工业, 2F冷藏泵, 3F安静, 诊所地下泵
	for spec in [["office_machinery", "../s3/machinery_ambient/machinery_ambient_01.ogg"],
			["office_pump", "../s3/pump_ambient/pump_ambient_01.ogg"],
			["office_device", "../s3/device_hum/device_hum_01.ogg"],
			["clinic_pump", "../s3/pump_ambient/pump_ambient_02.ogg"],
			["rain_window_master", "../s3/rain_window/rain_window_01.ogg"],
			["rain_gutter_master", "../s3/rain_gutter/rain_gutter_01.ogg"]]:
		var mpl := AudioStreamPlayer.new()
		mpl.stream = _ogg("res://assets/audio/ambience/" + String(spec[1]), true)
		mpl.bus = "Ambience"; mpl.volume_db = -60.0; mpl.set_meta("base_db", -60.0)
		add_child(mpl); amb_players[String(spec[0])] = mpl
	_amb3d("fridge", "apartment_fridge_loop.ogg",
		Vector3(APT_X + 4.1, 1.1, -1.1), -10.0, 2.2, 9.0)
	# 淋浴水声：洗手池处空间声源（程序合成循环），生活淋浴动作时响
	_amb3d("shower", "bathroom_shower_loop.ogg",
		Vector3(APT_X + 3.30, 1.05, -1.05), -60.0, 2.4, 13.0)
	# 电视滑稽摇滚闷声：程序合成原创曲低通（gen_tv_rock.py，无版权），电视处空间声源
	_amb3d("tv", "apartment_tv_loop.ogg",
		Vector3(APT_X + 9.22, 0.95, -0.99), -60.0, 2.3, 12.0)
	# 车辆经过（立体声已含方向，不再做声像）
	veh_l2r = AudioStreamPlayer.new()
	veh_l2r.stream = _ogg("res://assets/audio/ambience/vehicle_pass_left_to_right.ogg", false)
	veh_l2r.bus = "Ambience"
	add_child(veh_l2r)
	veh_r2l = AudioStreamPlayer.new()
	veh_r2l.stream = _ogg("res://assets/audio/ambience/vehicle_pass_right_to_left.ogg", false)
	veh_r2l.bus = "Ambience"
	add_child(veh_r2l)
	# S2 音乐（低音量动态，不常驻满音量）
	music_street = AudioStreamPlayer.new()
	music_street.stream = _ogg("res://assets/audio/music/street_lights_at_night.ogg", false)
	music_street.bus = "Music"
	music_street.volume_db = -60.0
	add_child(music_street)
	music_restricted = AudioStreamPlayer.new()
	music_restricted.stream = _ogg("res://assets/audio/music/restricted_zone_lawar.ogg", true)
	music_restricted.bus = "Music"
	music_restricted.volume_db = -60.0
	add_child(music_restricted)
	music_apt = AudioStreamPlayer.new()
	music_apt.stream = _ogg("res://assets/audio/music/bar_noir_piano.ogg", true)
	music_apt.bus = "Music"
	music_apt.volume_db = -60.0
	add_child(music_apt)
	# 监听点跟主角：3D声源（电视/淋浴/街声/BAR钢琴）按主角距离衰减，
	# 不再按远在z~20的相机（旧版电视max12/淋浴max13直接静音=BGM没声根因）
	audio_listener = AudioListener3D.new()
	add_child(audio_listener)
	audio_listener.make_current()
	# P1-3 合成音效（无版权）：碎玻璃/心跳耳鸣 + v15 逐发枪声池
	# 枪口在对面楼顶（曳光起点），呼啸在弹道中段，弹着/中弹在落点，
	# 全部3D空间声源随监听（主角）方位衰减；样本含楼宇回声尾。
	for spec in [["gun_shot_a.ogg", muzzle_players, -3.0, 9.0],
			["gun_shot_b.ogg", muzzle_players, -3.0, 9.0],
			["gun_shot_c.ogg", muzzle_players, -3.0, 9.0],
			["gun_shot_a.ogg", muzzle_players, -3.0, 9.0],
			["gun_shot_b.ogg", muzzle_players, -3.0, 9.0],
			["gun_shot_c.ogg", muzzle_players, -3.0, 9.0],
			["bullet_whiz_a.ogg", whiz_players, -8.0, 4.0],
			["bullet_whiz_b.ogg", whiz_players, -8.0, 4.0],
			["bullet_whiz_a.ogg", whiz_players, -8.0, 4.0],
			["bullet_whiz_b.ogg", whiz_players, -8.0, 4.0],
			["impact_wall_a.ogg", impact_players, -7.0, 5.0],
			["impact_wall_b.ogg", impact_players, -7.0, 5.0],
			["impact_glass_a.ogg", impact_players, -9.0, 5.0],
			["impact_glass_b.ogg", impact_players, -9.0, 5.0],
			["impact_wall_a.ogg", impact_players, -7.0, 5.0],
			["impact_wall_b.ogg", impact_players, -7.0, 5.0],
			["body_hit_a.ogg", hit_players, -5.0, 3.5],
			["body_hit_b.ogg", hit_players, -5.0, 3.5],
			["body_hit_c.ogg", hit_players, -5.0, 3.5]]:
		var gp := AudioStreamPlayer3D.new()
		gp.stream = _ogg("res://assets/audio/ambience/" + String(spec[0]), false)
		gp.bus = "SFX"; gp.volume_db = float(spec[2])
		gp.unit_size = float(spec[3]); gp.max_distance = 60.0
		gp.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(gp)
		(spec[1] as Array).append(gp)
	gun_player = AudioStreamPlayer.new()
	gun_player.stream = _ogg("res://assets/audio/ambience/p13_gunfire.ogg", false)
	gun_player.bus = "SFX"; gun_player.volume_db = -4.0
	add_child(gun_player)
	glass_player = AudioStreamPlayer.new()
	glass_player.stream = _ogg("res://assets/audio/ambience/p13_glass.ogg", false)
	glass_player.bus = "SFX"; glass_player.volume_db = -9.0
	add_child(glass_player)
	heart_player = AudioStreamPlayer.new()
	heart_player.stream = _ogg("res://assets/audio/ambience/p13_heartbeat.ogg", false)
	heart_player.bus = "SFX"; heart_player.volume_db = -13.0
	add_child(heart_player)
	_amb3d("bar_piano", "../music/bar_noir_piano.ogg", Vector3(-13.6, 1.5, -3.8), -6.0, 5.0, 26.0)
	(amb_players["bar_piano"] as AudioStreamPlayer3D).bus = "DiegeticMusic"
	if caption_label:
		caption_label.text = "点击任意处开始 · 声音开启"

func _unlock_audio() -> void:
	if audio_unlocked:
		return
	audio_unlocked = true
	if rain_player and not rain_player.playing:
		rain_player.play()
	if bird_player and not bird_player.playing:
		bird_player.play()
	var offs := {"cn_ramen": 13.0, "cn_jianbing": 29.0, "cn_crowd": 7.0,
		"it_bar": 19.0, "it_risto": 41.0, "it_alim": 63.0, "it_frutta": 11.0,
		"wok_ramen": 3.0, "wok_jianbing": 9.0, "fridge": 17.0,
		"bar_piano": 23.0}
	for k in amb_players:
		var pl: Node = amb_players[k]
		if pl is AudioStreamPlayer3D:
			(pl as AudioStreamPlayer3D).play(float(offs.get(k, 0.0)))
		elif pl is AudioStreamPlayer:
			(pl as AudioStreamPlayer).play(float(offs.get(k, 0.0)))
	if caption_label:
		caption_label.text = "NIGHTINGALE · 点击移动 · 靠近物件标记才显，点物件互动 · 双指放大"
	print("AUDIO UNLOCKED")

func _fade_db(pl: Node, target: float, delta: float, speed := 1.6) -> void:
	if pl == null:
		return
	var cur: float = pl.get("volume_db")
	pl.set("volume_db", lerpf(cur, target, clampf(delta * speed, 0.0, 1.0)))

# 场所专属音效(Hao 2026-12-24): level->场所; 杂货8/维修9为后续室内预留
func _place_key() -> String:
	match hero_level:
		5: return "bar"
		6, 7: return "clinic"
		8, 10: return "grocery"
		9, 11: return "repair"
	return ""

func _place_targets() -> Dictionary:
	var key := _place_key()
	var t := {"place_bar_voice": -60.0, "place_bar_detail": -60.0,
		"place_clinic": -60.0, "place_grocery": -60.0, "place_repair": -60.0}
	if key == "bar":
		var dens := 0.3
		if bar_guests:
			dens = clampf(float(bar_guests.active_count()) / 8.0, 0.0, 1.0)
		# 意大利酒吧: 人声随客人密度热闹, 杯碟蒸汽细节常在
		t["place_bar_voice"] = lerpf(-21.0, -11.0, dens)
		t["place_bar_detail"] = lerpf(-19.0, -14.0, dens)
	elif key == "clinic":
		t["place_clinic"] = -15.0 if hero_level == 6 else -18.0  # 地下更静
	elif key == "grocery":
		t["place_grocery"] = -15.0 if hero_level == 8 else -18.0
	elif key == "repair":
		t["place_repair"] = -15.0 if hero_level == 9 else -18.0  # 工房更闷
	return t

func _update_place_ambience(delta: float, duck: float) -> void:
	var targets := _place_targets()
	for k in targets:
		var tgt := float(targets[k])
		if tgt > -59.0:
			tgt -= duck * 4.0
		_fade_db(amb_players.get(k), tgt, delta, 1.1)  # 进出门交叉淡化
	# BAR钢琴(DiegeticMusic): 店内低音量, 出店关
	if hero_level == 5:
		if not music_apt.playing:
			music_apt.play(23.0)
		_fade_db(music_apt, -21.0 - duck * 8.0, delta)


func _update_audio_mix(delta: float) -> void:
	if audio_listener:
		var hz := hero_custom_z if hero_custom_z > -100.0 else _hero_z()
		audio_listener.position = Vector3(hero_x, hero_floor + 1.35, hz)
	if not audio_unlocked or amb_players.is_empty():
		return
	var duck := 1.0 if (opening or (dlg_panel and dlg_panel.visible)) else 0.0
	# 战斗期环境音消掉(Hao 2026-12-24 22:51): 街声/雨声/市声/车辆/探索音乐
	# 全部淡出,只留战斗BGM+战斗音效(SFX总线不在此列);战后下方逻辑自然恢复,
	# 3D定位环境声按 base_db 恢复。
	if battle_active:
		for k in amb_players:
			_fade_db(amb_players[k], -60.0, delta, 3.2)
		_fade_db(rain_player, -60.0, delta, 3.2)
		_fade_db(bird_player, -60.0, delta, 3.2)
		_fade_db(room_player, -60.0, delta, 3.2)
		_fade_db(veh_l2r, -60.0, delta, 3.2)
		_fade_db(veh_r2l, -60.0, delta, 3.2)
		_fade_db(music_street, -60.0, delta, 3.2)
		_fade_db(music_restricted, -60.0, delta, 3.2)
		_fade_db(music_apt, -60.0, delta, 3.2)
		if bt_music and audio_unlocked and not bt_music.playing:
			bt_music.play()
		_fade_db(bt_music, -13.0, delta, 3.2)
		return
	_fade_db(bt_music, -60.0, delta)
	for k in amb_players:  # 非战斗: 定位环境声恢复基底(2D托管项下方逻辑再覆盖)
		var pl0: Node = amb_players[k]
		if pl0.has_meta("base_db"):
			_fade_db(pl0, float(pl0.get_meta("base_db")), delta)
	var in_apt := hero_level == 3
	var lx := hero_x - APT_X
	var terrace_k := clampf((lx - 12.2) / 2.6, 0.0, 1.0) if in_apt else 0.0
	# 淋浴水声：只在生活淋浴动作时响，其余静默
	var shower_target := -13.0 if act_kind == "shower" else -60.0
	_fade_db(amb_players.get("shower"), shower_target, delta)
	# 电视摇滚：源均值-10.6dB；监听跟主角后沙发近处可闻、卫生间远处
	# 弱背景，对话压-4不消失；露台-30，外出/打坏关
	var tv_target := -60.0
	if apt_damaged:
		tv_target = -60.0  # 电视被打坏，摇滚戛然而止（_apply_damage已停）
		var tv_now := amb_players.get("tv") as AudioStreamPlayer3D
		if tv_now and tv_now.playing:
			tv_now.stop()
	elif in_apt and terrace_k < 0.5:
		tv_target = -15.0 - duck * 3.0
	elif in_apt:
		tv_target = -30.0
	_fade_db(amb_players.get("tv"), tv_target, delta)
	# 城市底声：街道-17 / 地下-27 / 公寓室内-36 / 露台-24，对话压-4
	var bed := -20.0  # v15 城市底声压低，不与人声叠成沙沙
	if hero_level in [5, 6, 7, 8, 9, 10, 11]:  # 店铺室内: 街道底声只闷化极低, 让位场所音
		bed = -46.0
	if hero_level == 2:
		bed = -27.0
	elif in_apt:
		bed = lerpf(-36.0, -24.0, terrace_k)
	_fade_db(amb_players.get("traffic_bed"), bed - duck * 4.0, delta)
	# 露台远街中意声：室内-38 → 露台-19；街道/地下关
	_fade_db(amb_players.get("balcony"),
		(lerpf(-38.0, -19.0, terrace_k) if in_apt else -60.0) - duck * 3.0, delta)
	# 室内底噪：公寓-21（露台略弱），其余关
	_fade_db(amb_players.get("roomtone"),
		(lerpf(-21.0, -27.0, terrace_k) if in_apt else -60.0), delta)
	# 公寓氛围乐（bar钢琴，源均值-24dB）：开场首次点击后即低音量可闻，
	# 对话压-5不消失；露台更弱；突袭后让位压迫曲
	if in_apt and not story_dead and opening_phase in [20, 11, 21, 22]:  # 扫射前开场段
		if not music_apt.playing:
			music_apt.play(23.0)
		_fade_db(music_apt, lerpf(-11.0, -17.0, terrace_k) - duck * 8.0, delta)
	else:
		_fade_db(music_apt, -60.0, delta)
	# 街头音乐（源均值-32.5dB很轻）：进街3s起、-7dB、对话压-5、曲间15s
	# 旧版延迟20s/-25dB/沉默40s叠加源音量=实际-57dB，等于没音乐
	if hero_level == 0 and not opening and not battle_active:
		if not music_street.playing:
			street_music_wait -= delta
			if street_music_wait <= 0.0:
				music_street.play()
				street_music_wait = 15.0
		_fade_db(music_street, -6.0 - duck * 8.0, delta)
	else:
		_fade_db(music_street, -60.0, delta)
		if hero_level != 0:
			street_music_wait = 3.0
	# 压迫音乐（源均值-22dB）：地下-13；P1-3突袭后公寓-16，对话压-5
	if hero_level == 2 or (in_apt and (story_dead or opening_phase in [14, 15, 16])):
		if not music_restricted.playing:
			music_restricted.play()
		_fade_db(music_restricted, (-11.0 if hero_level == 2 else -14.0)
			- duck * 8.0, delta)
	else:
		_fade_db(music_restricted, -60.0, delta)

	# 天气声场交叉淡化: 雨声随雨势, 鸟鸣只晴天清晨/白天, 市声底随密度
	var rain_target := lerpf(-60.0, -17.0, wx_rain_f) if hero_level != 2 else -60.0
	if hero_level in [5, 6, 7, 8, 9, 10, 11]:  # 店铺室内雨声闷化极低(不再沙沙声)
		rain_target = -60.0 + wx_rain_f * 12.0
	if in_apt:
		rain_target = lerpf(-34.0, -60.0, wx_rain_f) if wx_rain_f > 0.05 else -60.0
		rain_target = -60.0 + wx_rain_f * 26.0  # 室内听雨闷而弱
	_fade_db(rain_player, rain_target, delta)
	var hour_a := fmod(float(p14_clock), 1440.0) / 60.0
	var bird_k := dn_day * (1.0 - wx_cloud_f) * (1.0 - wx_rain_f) \
		* (1.0 if hour_a < 11.0 else 0.35)
	_fade_db(bird_player, lerpf(-60.0, -24.0, bird_k) if hero_level == 0 else -60.0, delta)
	var off := hero_level == 4
	_fade_db(amb_players.get("office_machinery"), (-19.0 if office_floor == 0 else -27.0 if office_floor == 2 else -60.0) - duck * 4.0 if off else -60.0, delta, 1.1)
	_fade_db(amb_players.get("office_pump"), (-22.0 if office_floor == 2 else -30.0 if office_floor == 0 else -60.0) - duck * 4.0 if off else -60.0, delta, 1.1)
	_fade_db(amb_players.get("office_device"), (-30.0 if office_floor == 3 else -34.0 if office_floor == 1 else -60.0) - duck * 4.0 if off else -60.0, delta, 1.1)
	_fade_db(amb_players.get("clinic_pump"), -24.0 - duck * 4.0 if hero_level == 7 else -60.0, delta, 1.1)
	_fade_db(amb_players.get("rain_window_master"), lerpf(-60.0, -25.0, wx_rain_f) if in_apt else -60.0, delta, 1.1)
	_fade_db(amb_players.get("rain_gutter_master"), lerpf(-60.0, -27.0, wx_rain_f) if hero_level == 0 else -60.0, delta, 1.1)
	_update_place_ambience(delta, duck)  # 场所专属音交叉淡化

# ================= P1-4 调查与生存 =================
func _hero_speed() -> float:
	var sp := 2.3
	if hero_wounded:
		sp = 1.85 if p14_bandaged else 1.55  # 包扎后快一点，肋骨仍疼
		if p14_clock < p14_pain_until:
			sp = 2.05  # 止痛药压住肋骨痛
	if p14_hunger < 20.0 or p14_fatigue > 82.0:
		sp -= 0.25  # 饿/累真实拖慢
	return sp

func _p14_clock_text() -> String:
	return "%02d:%02d" % [(p14_clock / 60) % 24, p14_clock % 60]

func _p14_search_count() -> int:
	var n := 0
	for id in ["bag", "drawer", "medcab", "fridge", "wardrobe"]:
		if clues_examined.has(id):
			n += 1
	return n

func _p14_objective() -> String:
	match p14_stage:
		0:
			return "目标：搜查公寓（黄色圆点 %d/5，先看信物）" % _p14_search_count()
		1:
			if not p14_bandaged:
				return "目标：包扎肩伤（背包里用绷带）"
			if p14_hunger < 45.0 and not p14_ate:
				return "目标：吃点东西（冰箱食材→灶台烹饪→餐桌进食），再打电话"
			return "目标：用书桌旁手机联系阿May（黄色圆点）"
		2:
			return "目标：出门去西边 BAR（x≈-13.6）进店见阿May"
		3:
			return "目标：准备物资 %d/2（BAR柜台/診所/杂货/修理交易）" % mini(p14_purchases, 2)
		4:
			if not corpse_handled:
				return "目标：回公寓处理映月遗体（点尸体黄色圆点），再躺床休息"
			return "目标：回公寓（A楼入口），躺床休息存档"
		_:
			if not corpse_handled:
				return "目标：处理映月遗体（回公寓点尸体黄色圆点），不能一直留着"
			return "P1-4 完成：线索指向废弃办公楼（P2-2）。自由活动，右上读档/背包存档" if battle_done else "目标：去东街（x≈18.6）——落单清道夫在盯梢，先解决他"

func _p14_refresh_stage() -> void:
	if p14_stage == 0 and clues_examined.has("token") and _p14_search_count() >= 3:
		p14_stage = 1
	if p14_stage == 3 and p14_purchases >= 2:
		p14_stage = 4
	_update_p14_hud()


# ===== 角色卡片(Hao 2026-12-24): 左上用户图标 -> 多页卡片, 图标为主 =====
func _user_icon_tex() -> ImageTexture:
	var img := Image.create(36, 36, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col := Color(0.92, 0.95, 1.0)
	for y in 36:
		for x in 36:
			var dx := x - 17.5
			var head := dx * dx + (y - 12.0) * (y - 12.0) <= 36.0
			var sh := (dx * dx) / 130.0 + pow(y - 31.0, 2.0) / 64.0 <= 1.0 and y >= 21
			if head or sh:
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

var _char_tab_icon_cache := {}

# 页签图标(Hao 2026-12-24): 人=上圆下方实心小人 装=T恤 任=书本 增=上箭头, 纯绘制无文字
func _char_tab_icon(idx: int, selected: bool) -> ImageTexture:
	var key := "%d_%d" % [idx, 1 if selected else 0]
	if _char_tab_icon_cache.has(key):
		return _char_tab_icon_cache[key]
	var img := Image.create(36, 36, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col := Color(0.85, 0.97, 1.0) if selected else Color(0.52, 0.62, 0.78)
	var dark := Color(0.05, 0.35, 0.42) if selected else Color(0.06, 0.08, 0.13)
	for y in 36:
		for x in 36:
			var on := false
			var cut := false
			match idx:
				0:  # 小人: 圆头 + 方身
					var dx := x - 17.5
					on = dx * dx + (y - 10.5) * (y - 10.5) <= 30.0 \
						or (x >= 9 and x <= 26 and y >= 19 and y <= 30)
				1:  # T恤: 躯干 + 两袖, 领口挖空
					var torso := x >= 13 and x <= 22 and y >= 11 and y <= 29
					var sleeve_l := x >= 6 and x <= 13 \
						and y >= 11 + int((13 - x) * 0.55) and y <= 18 + int((13 - x) * 0.3)
					var sleeve_r := x >= 22 and x <= 29 \
						and y >= 11 + int((x - 22) * 0.55) and y <= 18 + int((x - 22) * 0.3)
					on = torso or sleeve_l or sleeve_r
					var ndx := x - 17.5
					cut = ndx * ndx / 16.0 + pow(y - 10.0, 2.0) / 12.0 <= 1.0 and y >= 10
				2:  # 书本: 展开双页 + 中缝 + 字行挖空
					var page_l := x >= 6 and x <= 16 and y >= 10 + int((16 - x) * 0.25) and y <= 28
					var page_r := x >= 19 and x <= 29 and y >= 10 + int((x - 19) * 0.25) and y <= 28
					on = page_l or page_r
					cut = (y == 16 or y == 20 or y == 24) and ((x >= 9 and x <= 14) or (x >= 21 and x <= 26))
				4:  # 齿轮: 外齿环 + 中孔
					var gd := Vector2(x - 17.5, y - 17.5).length()
					var ang := atan2(y - 17.5, x - 17.5)
					on = gd <= 10.5 + (3.0 if fmod(absf(ang), PI / 4.0) < 0.38 else 0.0)
					cut = gd <= 4.5
				_:  # 上箭头: 三角头 + 粗杆
					var head := y >= 6 and y <= 18 and absf(x - 17.5) <= (y - 6) * 0.95
					var shaft := x >= 14 and x <= 21 and y >= 17 and y <= 30
					on = head or shaft
			if on:
				img.set_pixel(x, y, dark if cut else col)
	var tex := ImageTexture.create_from_image(img)
	_char_tab_icon_cache[key] = tex
	return tex

func _load_control_mode() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://nightingale_settings.cfg") == OK:
		control_mode = String(cfg.get_value("control", "mode", "touch"))
	if control_mode not in ["touch", "stick"]:
		control_mode = "touch"

func _set_control_mode(mode: String) -> void:
	control_mode = mode
	joy_vec = Vector2.ZERO
	joy_touch_id = -1
	if mode == "touch":
		armed_dot = ""; armed_apt = -1; p13_armed = ""; hl_npc = {}
	var cfg := ConfigFile.new()
	cfg.set_value("control", "mode", mode)
	cfg.save("user://nightingale_settings.cfg")
	_update_stick_ui()

func _update_stick_ui() -> void:
	var on := control_mode == "stick" and not battle_active and not pano
	if joy_base: joy_base.visible = on
	if a_btn: a_btn.visible = on
	if joy_knob:
		joy_knob.visible = on
		joy_knob.position = Vector2(42, VIEW.y - 78) + joy_vec * 24.0

func _build_stick_ui(layer: CanvasLayer) -> void:
	_load_control_mode()
	joy_base = Panel.new()
	joy_base.position = Vector2(18, VIEW.y - 102)
	joy_base.size = Vector2(84, 84)
	joy_base.z_index = 118
	joy_base.mouse_filter = Control.MOUSE_FILTER_STOP
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(0.03, 0.05, 0.09, 0.42)
	bs.set_corner_radius_all(42)
	bs.border_color = Color(0.55, 0.85, 0.92, 0.55)
	bs.set_border_width_all(1)
	joy_base.add_theme_stylebox_override("panel", bs)
	joy_base.gui_input.connect(_joy_input)
	layer.add_child(joy_base)
	joy_knob = Panel.new()
	joy_knob.size = Vector2(36, 36)
	joy_knob.z_index = 119
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color(0.35, 0.85, 0.90, 0.55)
	ks.set_corner_radius_all(18)
	ks.border_color = Color(0.9, 0.98, 1.0, 0.7)
	ks.set_border_width_all(1)
	joy_knob.add_theme_stylebox_override("panel", ks)
	layer.add_child(joy_knob)
	a_btn = Button.new()
	a_btn.text = "A"
	a_btn.position = Vector2(VIEW.x - 82, VIEW.y - 96)
	a_btn.size = Vector2(58, 58)
	a_btn.z_index = 118
	a_btn.add_theme_font_size_override("font_size", 24)
	a_btn.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0))
	var as2 := StyleBoxFlat.new()
	as2.bg_color = Color(0.05, 0.30, 0.38, 0.62)
	as2.set_corner_radius_all(29)
	as2.border_color = Color(0.45, 0.95, 1.0, 0.8)
	as2.set_border_width_all(2)
	a_btn.add_theme_stylebox_override("normal", as2)
	a_btn.add_theme_stylebox_override("hover", as2)
	a_btn.add_theme_stylebox_override("pressed", as2)
	a_btn.pressed.connect(_stick_interact)
	layer.add_child(a_btn)
	_update_stick_ui()

func _joy_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			joy_touch_id = 0
			_joy_set(mb.position)
		else:
			joy_touch_id = -1
			joy_vec = Vector2.ZERO
			_update_stick_ui()
	elif event is InputEventMouseMotion and joy_touch_id == 0:
		_joy_set((event as InputEventMouseMotion).position)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			joy_touch_id = st.index
			_joy_set(st.position)
		elif st.index == joy_touch_id:
			joy_touch_id = -1
			joy_vec = Vector2.ZERO
			_update_stick_ui()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == joy_touch_id:
			_joy_set(sd.position)

func _joy_set(local_pos: Vector2) -> void:
	var v := (local_pos - Vector2(42, 42)) / 34.0
	if v.length() > 1.0:
		v = v.normalized()
	if v.length() < 0.18:
		v = Vector2.ZERO
	joy_vec = v
	_update_stick_ui()

func _stick_highlight() -> void:
	# 摇杆模式: 最近可交互物自动高亮(仅高亮), A 一次直接交互
	if control_mode != "stick" or battle_active or opening or act_kind != "":
		return
	var best_d := 1.55
	var best_kind := ""
	var best_id := ""
	var best_i := -1
	var best_npc: Dictionary = {}
	for cd in click_dots:
		if int(cd["level"]) != hero_level:
			continue
		if not _dot_floor_ok(cd):
			continue
		if String(cd["action"]) == "office_loot" and office_loot.has(String(cd["id"])):
			continue
		var d := absf(hero_x - float(cd["stand"]))
		if hero_level in [5, 6, 7, 8, 9, 10, 11]:
			var hz := hero_bar_z if hero_level == 5 else (hero_clinic_z if hero_level in [6, 7] else (hero_ali_z if hero_level in [8, 10] else hero_rep_z))
			d = Vector2(hero_x, hz).distance_to(Vector2(float(cd["stand"]), float(cd.get("stand_z", 0.85))))
		var prio := 0.45 if _dot_is_quest(String(cd["id"])) else 0.0
		if d - prio < best_d:
			best_d = d - prio; best_kind = "dot"; best_id = String(cd["id"])
	for cand in _npc_candidates():
		var spr: Sprite3D = cand["spr"]
		spr.render_priority = 2  # 关键NPC不被顾客遮
		var d2 := absf(spr.position.x - hero_x)
		if d2 < best_d:
			best_d = d2; best_kind = "npc"; best_npc = cand
	if hero_level == 3:
		for i in apt_dots.size():
			if _apt_dot_done(i):
				continue
			var d3 := absf(hero_x - float(apt_dots[i]["stand"]))
			if d3 < best_d:
				best_d = d3; best_kind = "apt"; best_i = i
		for pd in p13_dots:
			if _p13_dot_done(String(pd["id"])):
				continue
			var d4 := absf(hero_x - float(pd["stand"])) - 0.45
			if d4 < best_d:
				best_d = d4; best_kind = "p13"; best_id = String(pd["id"])
	armed_dot = best_id if best_kind == "dot" else ""
	armed_apt = best_i if best_kind == "apt" else -1
	p13_armed = best_id if best_kind == "p13" else ""
	hl_npc = best_npc if best_kind == "npc" else {}

func _stick_interact() -> void:
	if control_mode != "stick":
		return
	if exam_active:
		if _advance_open_line():
			exam_active = false
			if pending_choice != "":
				_show_choices()
		return
	if opening:
		_handle_click(VIEW / 2.0)
		return
	if battle_active or act_kind != "":
		return
	_stick_highlight()
	nav_has = false; nav_z_has = false
	if not hl_npc.is_empty():
		var info := hl_npc
		hl_npc = {}
		_npc_talk(info)
	elif armed_dot != "":
		_click_dot(armed_dot)
	elif armed_apt >= 0:
		_click_apt_dot(armed_apt)
	elif p13_armed != "":
		_click_p13_dot(p13_armed)
	else:
		_try_interact()

func _build_char_card(layer: CanvasLayer, ab_style: StyleBoxFlat) -> void:
	user_btn = Button.new()
	user_btn.icon = _user_icon_tex()
	user_btn.expand_icon = true
	user_btn.position = Vector2(10, 48)
	user_btn.size = Vector2(34, 34)
	user_btn.z_index = 120
	var ub := StyleBoxFlat.new()
	ub.bg_color = Color(0.03, 0.05, 0.09, 0.78)
	ub.set_corner_radius_all(17)
	ub.border_color = Color(0.35, 0.85, 0.90, 0.75)
	ub.set_border_width_all(1)
	user_btn.add_theme_stylebox_override("normal", ub)
	user_btn.add_theme_stylebox_override("hover", ub)
	user_btn.add_theme_stylebox_override("pressed", ub)
	user_btn.visible = false
	user_btn.pressed.connect(func() -> void:
		char_panel.visible = not char_panel.visible
		if char_panel.visible: _refresh_char_card())
	layer.add_child(user_btn)
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.02, 0.03, 0.06, 0.94)
	ps.set_corner_radius_all(3)
	ps.border_color = Color(0.35, 0.85, 0.90, 0.55)
	ps.set_border_width_all(1)
	ps.content_margin_left = 14; ps.content_margin_right = 14
	ps.content_margin_top = 10; ps.content_margin_bottom = 10
	char_panel = PanelContainer.new()
	char_panel.position = Vector2(214, 30)
	char_panel.size = Vector2(340, 268)
	char_panel.z_index = 135
	char_panel.add_theme_stylebox_override("panel", ps)
	char_box = VBoxContainer.new()
	char_box.add_theme_constant_override("separation", 6)
	char_panel.add_child(char_box)
	char_panel.visible = false
	layer.add_child(char_panel)

func _char_label(text: String, size := 13, col := Color(0.90, 0.94, 1.0)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

var _char_stat_icon_cache := {}

func _icon_seg_dist(x: float, y: float, x1: float, y1: float, x2: float, y2: float) -> float:
	var dx := x2 - x1
	var dy := y2 - y1
	var t := clampf(((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy), 0.0, 1.0)
	return Vector2(x - (x1 + t * dx), y - (y1 + t * dy)).length()

func _icon_ellipse(x: float, y: float, cx: float, cy: float, rx: float, ry: float, ang: float) -> bool:
	var c := cos(ang)
	var s := sin(ang)
	var ddx := x - cx
	var ddy := y - cy
	var u := ddx * c + ddy * s
	var v := -ddx * s + ddy * c
	return (u / rx) * (u / rx) + (v / ry) * (v / ry) <= 1.0

# 状态图标(Hao 2026-12-25): 饱=鸡腿 疲=月亮 力=肺, 与心形同为36px实心剪影纯绘制
func _char_stat_icon(kind: String, col: Color) -> ImageTexture:
	var key := kind + "_" + col.to_html()
	if _char_stat_icon_cache.has(key):
		return _char_stat_icon_cache[key]
	var img := Image.create(36, 36, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for yi in 36:
		for xi in 36:
			var x := xi + 0.5
			var y := yi + 0.5
			var on := false
			match kind:
				"heart":
					var u := (x - 18.0) / 11.8
					var v := (19.0 - y) / 12.2
					on = pow(u * u + v * v - 1.0, 3.0) - u * u * v * v * v <= 0.0
				"leg":  # 鸡腿: 左上肉块 + 斜骨 + 双骨节
					on = _icon_ellipse(x, y, 13.0, 13.0, 11.0, 9.0, deg_to_rad(42.0)) \
						or _icon_seg_dist(x, y, 19.0, 19.0, 26.5, 26.5) <= 2.8 \
						or Vector2(x - 24.5, y - 30.0).length() <= 4.0 \
						or Vector2(x - 30.0, y - 24.5).length() <= 4.0
				"moon":  # 月亮: 大圆挖去偏移圆的弯月
					on = Vector2(x - 17.0, y - 18.0).length() <= 13.2 \
						and Vector2(x - 24.0, y - 13.0).length() > 11.2
				"lungs":  # 肺: 气管 + 双肺叶, 支气管与中缝挖空
					var body := (x >= 16.0 and x <= 20.0 and y >= 3.5 and y <= 12.5) \
						or _icon_seg_dist(x, y, 17.5, 12.0, 12.0, 17.0) <= 2.4 \
						or _icon_seg_dist(x, y, 18.5, 12.0, 24.0, 17.0) <= 2.4 \
						or _icon_ellipse(x, y, 10.5, 22.0, 7.2, 10.8, deg_to_rad(-12.0)) \
						or _icon_ellipse(x, y, 25.5, 22.0, 7.2, 10.8, deg_to_rad(12.0))
					var cut := _icon_ellipse(x, y, 18.0, 27.0, 3.4, 7.0, 0.0) \
						or _icon_seg_dist(x, y, 16.5, 14.5, 11.0, 20.0) <= 0.9 \
						or _icon_seg_dist(x, y, 19.5, 14.5, 25.0, 20.0) <= 0.9
					on = body and not cut
			if on:
				img.set_pixel(xi, yi, col)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_char_stat_icon_cache[key] = tex
	return tex

func _char_icon_rect(kind: String, col: Color, px := 24.0) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = _char_stat_icon(kind, col)
	tr.custom_minimum_size = Vector2(26, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return tr

func _char_icon_label(kind: String, col: Color, text: String, size := 16) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(_char_icon_rect(kind, col))
	row.add_child(_char_label(text, size, col))
	return row

func _char_bar(icon: String, val: float, col: Color, display := -1.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	if icon in ["heart", "leg", "moon", "lungs"]:
		row.add_child(_char_icon_rect(icon, col))
	else:
		var ic := _char_label(icon, 15, col)
		ic.custom_minimum_size = Vector2(22, 20)
		row.add_child(ic)
	var bg := ColorRect.new()
	bg.color = Color(0.10, 0.13, 0.20)
	bg.custom_minimum_size = Vector2(200, 12)
	bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fg := ColorRect.new()
	fg.color = col
	fg.size = Vector2(200.0 * clampf(val, 0.0, 100.0) / 100.0, 12)
	bg.add_child(fg)
	row.add_child(bg)
	row.add_child(_char_label(str(int(round(display if display >= 0.0 else val))), 13, col))
	return row

func _refresh_char_card() -> void:
	for c in char_box.get_children():
		c.queue_free()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var tab_tips := ["状态", "装备", "任务", "增益", "设置"]
	for i in 5:
		var tb := Button.new()
		tb.icon = _char_tab_icon(i, i == char_page)
		tb.expand_icon = true
		tb.tooltip_text = tab_tips[i]
		tb.custom_minimum_size = Vector2(38, 34)
		var ts := StyleBoxFlat.new()
		ts.content_margin_left = 4; ts.content_margin_right = 4
		ts.content_margin_top = 2; ts.content_margin_bottom = 2
		ts.bg_color = Color(0.05, 0.35, 0.42, 0.95) if i == char_page else Color(0.06, 0.08, 0.13, 0.9)
		ts.set_corner_radius_all(2)
		ts.border_color = Color(0.35, 0.85, 0.90, 0.8 if i == char_page else 0.35)
		ts.set_border_width_all(1)
		tb.add_theme_stylebox_override("normal", ts)
		tb.add_theme_stylebox_override("hover", ts)
		tb.add_theme_stylebox_override("pressed", ts)
		var pi := i
		tb.pressed.connect(func() -> void: char_page = pi; _refresh_char_card())
		head.add_child(tb)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(_char_label(_p14_clock_text(), 13, Color(0.65, 0.85, 0.92)))
	var xb := Button.new()
	xb.text = "×"
	xb.custom_minimum_size = Vector2(30, 28)
	xb.add_theme_font_size_override("font_size", 16)
	xb.pressed.connect(func() -> void: char_panel.visible = false)
	head.add_child(xb)
	char_box.add_child(head)
	match char_page:
		0:
			char_box.add_child(_char_label("Hao  Lv%d" % hero_lv(), 20, Color(0.95, 0.97, 1.0)))
			var _nxt := "MAX" if hero_lv() >= 10 else str(int(XP_THRESHOLDS[hero_lv()]))
			char_box.add_child(_char_label("EXP %d / %s   刀熟练 %d   生命上限 %d" % [combat_xp_total, _nxt, int(weapon_mastery_blade), int(hero_max_hp())], 13, Color(0.65, 0.85, 0.92)))
			char_box.add_child(_char_bar("heart", p14_hp / hero_max_hp() * 100.0, Color(0.95, 0.30, 0.35)))
			char_box.add_child(_char_bar("leg", p14_hunger, Color(0.98, 0.72, 0.28)))
			char_box.add_child(_char_bar("moon", 100.0 - p14_fatigue, Color(0.45, 0.80, 0.95)))
			char_box.add_child(_char_bar("lungs", _explore_stam_cap() / 1.25, Color(0.40, 0.95, 0.65), _explore_stam_cap()))
			var debt_txt := ("   欠 €%d" % may_debt) if may_debt > 0 else ""
			char_box.add_child(_char_label("€ %d%s" % [p14_money, debt_txt], 18, Color(1.0, 0.85, 0.40)))
		1:
			char_box.add_child(_char_label("刀 " + GEAR_NAMES[0][p14_weapon_tier], 17))
			char_box.add_child(_char_bar("耐", p14_weapon_dur,
				Color(0.95, 0.35, 0.30) if p14_weapon_dur < 20 else (Color(0.98, 0.72, 0.28) if p14_weapon_dur < 50 else Color(0.40, 0.95, 0.65))))
			char_box.add_child(_char_label("甲 " + GEAR_NAMES[1][p14_armor_tier], 17))
			var names := {"bandage": "绷带", "painkiller": "止痛药", "raw_food": "生食材",
				"meal": "热饭", "drink": "饮料", "snack": "零食", "knife": "短刀",
				"tool": "工具", "token": "信物", "shells": "弹壳", "redbull": "红牛"}
			var inv_line := ""
			for k in names:
				var n := int(p14_inv.get(k, 0))
				if n > 0:
					inv_line += "%s×%d  " % [names[k], n]
			char_box.add_child(_char_label(inv_line if inv_line != "" else "—", 13, Color(0.75, 0.84, 0.95)))
		2:
			var cur := _char_label("◆ " + _p14_objective(), 13, Color(1.0, 0.80, 0.45))
			cur.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cur.custom_minimum_size = Vector2(306, 0)
			char_box.add_child(cur)
			var stages := ["搜查公寓", "包扎进食联系阿May", "BAR见阿May", "准备物资", "回家休息"]
			for i in stages.size():
				var mark := "✓" if i < p14_stage else ("◆" if i == p14_stage else "○")
				var col := Color(0.45, 0.85, 0.60) if i < p14_stage else (Color(1.0, 0.80, 0.45) if i == p14_stage else Color(0.55, 0.62, 0.75))
				char_box.add_child(_char_label("%s %s" % [mark, stages[i]], 13, col))
			var day := int(p14_clock / 1440)
			var jobs := ""
			for shop in JOB_DEFS:
				for job in JOB_DEFS[shop]:
					if p14_jobs_done.has("%s@%d" % [String(job[0]), day]):
						jobs += "✓%s  " % String(job[1]).split(" ")[1]
			if jobs != "":
				char_box.add_child(_char_label(jobs, 12, Color(0.65, 0.85, 0.92)))
			# 证据图标: 只展示已获得的既有证据, 映射替换不新增奖励/剧情
			var ev_map := [["token", clues_examined.has("token"), "black_authorization_token", "信物"],
				["manifest", office_node != null and office_node.evidence.has("manifest"), "shipment_manifest", "运货单"],
				["keycard", office_node != null and office_node.keycard, "employee_access_badge", "员工卡"],
				["cargo", office_node != null and office_node.evidence.has("office_inv_cargo"), "transfer_labels", "密封箱标签"],
				["personnel", office_node != null and office_node.evidence.has("office_inv_personnel"), "dispatch_file", "人员资料"],
				["cold", office_node != null and office_node.evidence.has("office_inv_cold"), "cold_storage_ledger", "冷藏编号"],
				["research", office_node != null and office_node.evidence.has("office_inv_research"), "prosthetic_build_record", "装配记录"],
				["mgmt", office_node != null and office_node.evidence.has("office_inv_mgmt"), "supervisor_record", "排班表"],
				["archive", office_node != null and office_node.evidence.has("office_inv_archive"), "archive_saved_copy", "注销记录"]]
			var ev_row := HBoxContainer.new()
			ev_row.add_theme_constant_override("separation", 6)
			for ev in ev_map:
				if bool(ev[1]):
					var tr := TextureRect.new()
					tr.texture = load("res://assets/ui/evidence/icon-%s.png" % String(ev[2]))
					tr.custom_minimum_size = Vector2(32, 32)
					tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					tr.tooltip_text = String(ev[3])
					ev_row.add_child(tr)
			if ev_row.get_child_count() > 0:
				char_box.add_child(ev_row)
		4:
			char_box.add_child(_char_label("操作模式", 17))
			var mrow := HBoxContainer.new()
			mrow.add_theme_constant_override("separation", 10)
			for mode in [["touch", "触摸"], ["stick", "摇杆"]]:
				var mb2 := Button.new()
				mb2.text = String(mode[1])
				mb2.custom_minimum_size = Vector2(110, 40)
				mb2.add_theme_font_size_override("font_size", 17)
				var ms := StyleBoxFlat.new()
				ms.bg_color = Color(0.05, 0.35, 0.42, 0.95) if control_mode == String(mode[0]) else Color(0.06, 0.08, 0.13, 0.9)
				ms.set_corner_radius_all(3)
				ms.border_color = Color(0.35, 0.85, 0.90, 0.9 if control_mode == String(mode[0]) else 0.35)
				ms.set_border_width_all(2 if control_mode == String(mode[0]) else 1)
				mb2.add_theme_stylebox_override("normal", ms)
				mb2.add_theme_stylebox_override("hover", ms)
				mb2.add_theme_stylebox_override("pressed", ms)
				var mmode := String(mode[0])
				mb2.pressed.connect(func() -> void:
					_set_control_mode(mmode)
					_refresh_char_card())
				mrow.add_child(mb2)
			char_box.add_child(mrow)
			char_box.add_child(_char_label("摇杆: 左摇杆上下左右移动, 右 A 对话/交互", 13, Color(0.65, 0.85, 0.92)))
			char_box.add_child(_char_label("靠近自动高亮, 按 A 直接交互", 13, Color(0.65, 0.85, 0.92)))
		_:
			if p14_stam_boost > 0.0:
				char_box.add_child(_char_icon_label("lungs", Color(0.40, 0.95, 0.65), "体力上限 +%d" % int(p14_stam_boost)))
			if p14_pain_until > p14_clock:
				char_box.add_child(_char_label("✚ 止痛 %d分" % (p14_pain_until - p14_clock), 16, Color(0.65, 0.85, 0.92)))
			if p14_bandaged:
				char_box.add_child(_char_label("✚ 肩伤已包扎", 16, Color(0.65, 0.85, 0.92)))
			elif hero_wounded:
				char_box.add_child(_char_icon_label("heart", Color(0.95, 0.35, 0.30), "肩伤流血"))
			if hero_wounded:
				char_box.add_child(_char_icon_label("heart", Color(0.98, 0.72, 0.28), "肋骨挫伤"))
			if p14_hunger < 30.0:
				char_box.add_child(_char_icon_label("leg", Color(0.98, 0.72, 0.28), "饿"))
			if p14_fatigue > 70.0:
				char_box.add_child(_char_icon_label("moon", Color(0.98, 0.72, 0.28), "困"))
			if char_box.get_child_count() <= 1:
				char_box.add_child(_char_label("—", 16, Color(0.55, 0.62, 0.75)))
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 10)
	for i in 5:
		foot.add_child(_char_label("●" if i == char_page else "○", 11,
			Color(0.35, 0.85, 0.90) if i == char_page else Color(0.40, 0.48, 0.62)))
	char_box.add_child(foot)

func _run_chartest() -> void:
	var fails := 0
	if user_btn == null or char_panel == null: fails += 1; print("FAIL char-ui-missing")
	story_dead = true
	_update_p14_hud()
	if not user_btn.visible: fails += 1; print("FAIL user-btn-hidden")
	if status_label.visible or objective_label.visible: fails += 1; print("FAIL hud-text-visible")
	for i in 5:
		char_page = i
		char_panel.visible = true
		_refresh_char_card()
		if char_box.get_child_count() < 3: fails += 1; print("FAIL char-page-", i)
		var head := char_box.get_child(0)
		for t in 5:
			var tb := head.get_child(t) as Button
			if tb == null or tb.text != "" or tb.icon == null:
				fails += 1; print("FAIL char-tab-icon-", i, "-", t)
	char_page = 0
	_refresh_char_card()
	for r in range(3, 7):  # 心/鸡腿/月亮/肺四条状态须为实心图标而非文字
		var bar_row := char_box.get_child(r) as HBoxContainer
		var ic := bar_row.get_child(0) as TextureRect if bar_row else null
		if ic == null or ic.texture == null:
			fails += 1; print("FAIL char-stat-icon-", r)
	# 摇杆模式: 设置切换/高亮/A一次直接交互无二次确认
	_set_control_mode("stick")
	if not joy_base.visible or not a_btn.visible: fails += 1; print("FAIL stick-ui-hidden")
	story_dead = true; opening = false; exam_active = false; hero_level = 0; hero_x = 10.4; hero_zoff = 0.0
	p14_money = 50
	_stick_highlight()
	if armed_dot != "stall_11.0": fails += 1; print("FAIL stick-highlight ", armed_dot)
	_stick_interact()
	if p14_money != 44: fails += 1; print("FAIL stick-A-interact money=", p14_money, " armed=", armed_dot, " exam=", exam_active, " act=", act_kind)
	_set_control_mode("touch")
	if joy_base.visible or a_btn.visible: fails += 1; print("FAIL stick-ui-not-hidden")
	print("CHARTEST ", "PASS" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit()

func _update_p14_hud() -> void:
	if not status_label:
		return
	var show := story_dead and not pano and not battle_active
	status_label.visible = false  # 状态/目标收进角色卡片, 左上不挡画面
	objective_label.visible = false
	if user_btn: user_btn.visible = show
	if char_panel and not show: char_panel.visible = false
	bag_btn.visible = show
	_refresh_load_btn()
	if not show:
		return
	var wound := "肩伤已包扎" if p14_bandaged else "肩伤流血"
	if hero_wounded:
		wound += "·肋骨挫伤"
	status_label.text = "%s  生命%d  饱腹%d  疲倦%d  战斗体力%d  刀耐久%d  €%d%s  %s" % [
		_p14_clock_text(), int(p14_hp), int(p14_hunger), int(p14_fatigue),
		int(_explore_stam_cap()), int(round(p14_weapon_dur)), p14_money,
		("  欠阿May€%d" % may_debt) if may_debt > 0 else "", wound]
	objective_label.text = _p14_objective()
	_update_may_placement()  # 阿May只在BAR室内一处(B01首遇/B04柜台)

func _damage_floor(hp: float, dmg: float, floor_hp: float) -> float:
	# 带保命下限的扣血: 下限只阻止继续掉, 绝不把已低于下限的血量补回去
	# (12血流血曾被 maxf(12-1,35) 补到35; 结算后必须 <= 结算前)
	return minf(hp, maxf(hp - dmg, floor_hp))

func _p14_tick(delta: float) -> void:
	# P2-FIX 世界时钟独立: p14_done 只代表阶段任务完成, 不停时间/饥饿/疲劳/伤势
	if not story_dead:
		return
	p14_clock_acc += delta
	if p14_clock_acc >= 2.0:  # 2秒=1游戏分钟
		p14_clock_acc -= 2.0
		p14_clock += 1
		if p14_clock % 6 == 0:
			p14_hunger = maxf(p14_hunger - 1.0, 0.0)
		if p14_clock % 8 == 0:
			p14_fatigue = minf(p14_fatigue + 1.0, 100.0)
		if hero_wounded and not p14_bandaged and p14_clock % 10 == 0:
			p14_hp = _damage_floor(p14_hp, 1.0, 35.0)  # 流血掉血, 下限保命不回血
		_update_p14_hud()

func _p14_say(lines: Array, choice := "") -> void:
	exam_active = true
	pending_choice = choice
	_start_open_lines(lines)
	if skip_btn:
		skip_btn.visible = true

func _show_choices() -> void:
	for c in choice_box.get_children():
		c.queue_free()
	var opts: Array = []
	if pending_choice.begins_with("ext_quest_"):
		opts = ext_pending_branches
	else:
		match pending_choice:
			"call":
				opts = [["直说：映月死了，有人冲我开枪", "call_honest"],
					["只说：我这边出事了，需要你帮忙", "call_vague"],
					["先问：你见过环形徽记的黑牌吗", "call_badge"]]
			"meet":
				opts = [["把信物给她看", "meet_show"],
					["只描述徽记，不拿出来", "meet_hide"]]
			"corpse":
				opts = [["打给阿May，让她找收尸人（€70，不够可欠账）", "corpse_may"],
					["自己用床单裹好，拖去露台储物柜藏匿（耗体力）", "corpse_self"],
					["先放着，等会儿再说", "corpse_later"]]
			"blood":
				opts = [["清理血迹（拖行血痕+血泊，耗时间体力）", "blood_clean"],
					["先不管血迹", "blood_later"]]
			"clinic_menu":
				opts = [["诊疗（€35）", "clinic_treat"],
					["买药", "clinic_buy"],
					["聊聊这条街", "clinic_chat"],
					["先走了", "clinic_bye"]]
			"clinic_help":
				opts = [["搬。门开着就行", "clinic_help_yes"],
					["我不下地下", "clinic_help_no"]]
			"clinic_confront":
				opts = [["揭发：补助退回死者家属", "clinic_reveal"],
					["隐瞒：这事我没看见", "clinic_hide"],
					["勒索：封口费，现金", "clinic_extort"]]
			"ali_menu":
				opts = [["买东西", "ali_buy"],
					["赊账 / 还账（欠€%d）" % ali_debt, "ali_credit"],
					["聊聊这条街", "ali_chat"],
					["先走了", "ali_bye"]]
			"ali_confront":
				opts = [["帮他离开这条街", "ali_help"],
					["替林姨追债", "ali_debt_collect"],
					["把情报卖给阿May", "ali_sell"]]
			"rep_menu":
				opts = [["维修 / 买二手零件", "rep_buy"],
					["聊聊这条街", "rep_chat"],
					["先走了", "rep_bye"]]
			"rep_confront":
				opts = [["把记录交给家属", "rep_family"],
					["把情报卖给阿May", "rep_sell"],
					["拿秘密勒索老周", "rep_extort"]]
			"clinic_night":
				opts = [["交谈：账可以对，人不能动", "clinic_night_talk"],
					["离开诊所", "clinic_night_leave"],
					["动手", "clinic_night_fight"]]
			_:
				pending_choice = ""
				return
	for o in opts:
		var b := Button.new()
		b.text = o[0]
		b.custom_minimum_size = Vector2(356, 30)
		b.add_theme_font_size_override("font_size", 13)
		var id := String(o[1])
		b.pressed.connect(func() -> void: _choice_picked(id))
		choice_box.add_child(b)
	choice_panel.visible = true

func _choice_picked(id: String) -> void:
	choice_panel.visible = false
	if pending_choice.begins_with("ext_quest_"):
		var qid := pending_choice.trim_prefix("ext_quest_")
		pending_choice = ""
		_ext_quest_finish(qid, id)
		return
	pending_choice = ""
	match id:
		"call_honest":
			p14_attitude += 2
			_p14_say([["阿May", "……你别挂。映月那丫头上周还来我这喝酒，"
				+ "还跟我打听你最近跟谁睡。"],
				["阿May", "听着，今晚别在家里待。来 BAR，我后门给你留着，"
				+ "跟以前一样，只给你一个人留。"],
				["阿May", "路上贴墙走。到了敲三下玻璃，我亲自给你开门。"
				+ "你要是敢死在半路，我做鬼都不放过你。"]])
			_finish_call()
		"call_vague":
			p14_attitude += 0
			_p14_say([["阿May", "出事了？你每次出事都这个语气，跟完事翻脸一个德行。"],
				["阿May", "行，来 BAR 说。别带尾巴，带了我就装不认识你——"
				+ "装得再像，我也认得出你。"]])
			_finish_call()
		"call_badge":
			p14_attitude -= 1
			_p14_say([["阿May", "……你从哪听的这个？电话里别说这个，乖，听我的。"],
				["阿May", "来 BAR。现在。别把那东西给任何人看，包括我——"
				+ "到了我怀里再说。"]])
			_finish_call()
		"meet_show":
			p14_attitude += 1
			_meet_may_lines(true)
		"meet_hide":
			_meet_may_lines(false)
		"corpse_may":
			_corpse_via_may()
		"corpse_self":
			_corpse_self()
		"corpse_later":
			_p14_say([["Hao", "……先放着。但睡之前必须处理，天亮之前也必须。"],
				["Hao", "她不能一直躺在我家地板上。"]])
		"blood_clean":
			_clean_blood()
		"blood_later":
			_p14_say([["Hao", "血先留着。弹孔都在墙上，擦了也擦不干净今晚。"]])
		"clinic_treat":
			_clinic_treat()
		"clinic_buy":
			_open_shop("1.9")
		"clinic_chat":
			_p14_say([["沈医生", "这条街的人，一半没医保，一半没身份。"
				+ "我这儿不问名字，只问哪儿疼。"],
				["沈医生", "执照？早吊销了。给公司的人装过不该装的东西，"
				+ "他们翻脸比翻病历快。"]])
		"clinic_bye":
			_p14_say([["沈医生", "走吧。伤口别沾雨水。"]])
		"clinic_help_yes":
			clinic_staff_door_open = true
			clinic_doctor_rel += 1
			_p14_say([["沈医生", "东边员工门开了。药箱放冷藏柜边上，"
				+ "别碰档案柜——我信你一次。"]])
			_p14_save()
		"clinic_help_no":
			_p14_say([["沈医生", "行。那就在上面坐着，"
				+ "别往东边那扇门看。"]])
		"clinic_reveal", "clinic_hide", "clinic_extort":
			clinic_choice = id.trim_prefix("clinic_")
			clinic_quest_stage = 3
			if id == "clinic_reveal":
				clinic_doctor_rel -= 3
				clinic_staff_door_open = true
				_p14_say([["Hao", "补助退回陈国强家属。阿婆的药，"
					+ "你自己想办法，别再借死人的名字。"],
					["沈医生", "……你这是要她的命。行，账我退。"
					+ "钥匙给你，地下随便你查，查完别再来。"]])
			elif id == "clinic_hide":
				clinic_doctor_rel += 2
				clinic_staff_door_open = true
				if not clinic_reward_done:
					clinic_reward_done = true
					p14_money += 40
				_p14_say([["Hao", "我什么都没看见。"],
					["沈医生", "……拿着，四十。不是封口费，"
					+ "是谢你让阿婆多活几年。地下门给你开着。"]])
			else:
				clinic_doctor_rel -= 2
				clinic_staff_door_open = true
				if not clinic_reward_done:
					clinic_reward_done = true
					p14_money += 120 + (80 if clinic_facts.has("archive")
						else 0)
				_p14_say([["Hao", "现金。补助的、义体的，一起算。"],
					["沈医生", "……你比讨债的还狠。拿去。"
					+ "今晚要是有人来讨病人，你最好在场。"]])
			_p14_save()
			_update_p14_hud()
		"ali_buy":
			_open_shop("12.9")
		"ali_credit":
			_ali_credit_talk()
		"ali_chat":
			_p14_say([["林姨", "这条街谁家断粮、谁家欠账，我都记着。"
				+ "记性好不是福气，是没办法。"]])
		"ali_bye":
			_p14_say([["林姨", "走吧。雨天路滑，面包别压扁了。"]])
		"ali_help", "ali_debt_collect", "ali_sell":
			_ali_settle_quest(id.trim_prefix("ali_"))
		"rep_buy":
			_open_shop("-23.8")
		"rep_chat":
			_p14_say([["老周", "这条街的电器，一半是我修的，"
				+ "另一半是我修好又坏的。欠账的别来，"
				+ "我记性比账本还好。"]])
		"rep_bye":
			_p14_say([["老周", "走吧。门带上，风扇吹得零件乱飞。"]])
		"rep_family", "rep_sell", "rep_extort":
			_rep_settle_quest(id.trim_prefix("rep_"))
		"clinic_night_talk":
			_clinic_settle_quest("talk")
		"clinic_night_leave":
			_clinic_settle_quest("leave")
			_exit_clinic()
		"clinic_night_fight":
			bt_return = {"level": 6, "x": CLINIC_X + 5.2,
				"clinic_quest": true}
			_start_group_battle("1v1", "", false, CLINIC_X + 5.2, 0.0,
				"clinic")

func _corpse_interact() -> void:
	if not corpse_handled:
		_p14_say([["Hao", "映月……再躺下去，邻居先闻见，警察后闻见。"],
			["Hao", "两条路：阿May认识收尸的人，要钱；或者我自己把她藏起来，要命。"]],
			"corpse")
	elif not blood_cleaned:
		_p14_say([["Hao", "人带走了，血还在。拖行的一路，从露台到卧室。"],
			["Hao", "擦不擦？擦了，屋里能像没死过人。"]], "blood")
	else:
		_p14_say([["Hao", "地板干净了。干净得像她从没来过。"],
			["Hao", "……我记得。她来过。"]])

func _apply_corpse_state() -> void:
	for d in blood_decals:
		(d as MeshInstance3D).visible = not blood_cleaned
	_apply_level_visibility()
	_update_p14_hud()

func _corpse_via_may() -> void:
	var cost := 70
	var pay := mini(p14_money, cost)
	p14_money -= pay
	may_debt += cost - pay
	p14_attitude += 1  # 她肯为他沾这种事
	_start_action("phone", 2.0, func() -> void:
		_start_action("search", 4.0, func() -> void:
			corpse_handled = true
			corpse_method = "may"
			p14_clock += 55
			p14_fatigue = minf(p14_fatigue + 6.0, 100.0)
			_apply_corpse_state()
			var debt_line := "钱我先替你垫，欠我的，拿你这个人慢慢还。" \
				if may_debt > 0 else "钱收了，人我带走，你什么都没看见。"
			dlg_phone = true
			_p14_say([["阿May", "人已经从后楼梯带走了，不登记、不问名字，"
				+ "天亮前她会躺在没人查得到的地方。"],
				["阿May", debt_line + "你给我活着回来，听见没？"
				+ "你要是出事，我守着这间酒吧给谁看。"],
				["Hao", "……谢了。这笔账，我记着。"],
				["Hao", "地板上还有血。擦不擦，再点那块地方想。"]])
			_p14_save()))

func _corpse_self() -> void:
	_start_action("corpse_self", 6.0, func() -> void:
		corpse_handled = true
		corpse_method = "self"
		p14_clock += 80
		p14_fatigue = minf(p14_fatigue + 24.0, 100.0)
		p14_hp = _damage_floor(p14_hp, 6.0, 20.0)  # 拖尸耗血同理不回血
		p14_hunger = maxf(p14_hunger - 8.0, 0.0)
		_apply_corpse_state()
		_p14_say([["Hao", "床单裹紧，拖进露台储物柜，锁上。肋骨疼得眼前发黑。"],
			["Hao", "对不起，映月。先委屈你在这儿，等我查清是谁干的，"
			+ "再风风光光送你走。"],
			["Hao", "血痕还在。擦不擦，再点那块地方想。"]])
		_p14_save())

func _clean_blood() -> void:
	_start_action("search", 4.0, func() -> void:
		blood_cleaned = true
		p14_clock += 30
		p14_fatigue = minf(p14_fatigue + 8.0, 100.0)
		_apply_corpse_state()
		_p14_say([["Hao", "漂白水、旧毛巾、一遍一遍擦。血泊淡了，拖痕没了。"],
			["Hao", "屋里只剩弹孔和碎玻璃。像一场没死人的枪战。"]])
		_p14_save())

func _finish_call() -> void:
	p14_called = true
	if p14_stage < 2:
		p14_stage = 2
	_p14_save()
	_update_p14_hud()

func _start_call() -> void:
	if p14_called:
		_p14_say([["Hao", "阿May在 BAR 等我。别在家里耗了。"]])
		return
	if p14_stage < 1:
		_p14_say([["Hao", "先搜查、先处理伤。脑子乱的时候打电话，只会说错话。"]])
		return
	if not p14_bandaged:
		_p14_say([["Hao", "肩膀还在流血。先包扎，再打电话。"]])
		return
	_start_action("phone", 1.2, func() -> void:
		dlg_phone = true
		_p14_say([["Hao", "阿May，是我。别问我在哪，先听我说。"],
			["阿May", "凌晨这个点打来……想我了？说吧，我听着呢。"]], "call"))

func _meet_may_lines(showed: bool) -> void:
	var lines: Array = []
	if showed:
		lines.append(["阿May", "……环形徽记，中间一道竖线。我见过。在送货的人身上。"])
		lines.append(["阿May", "他们给东边那栋封了三年的办公楼送东西，半夜，地下车库侧门。"])
	else:
		lines.append(["阿May", "不拿出来也行，描述够了。那徽记我见过——送货的人戴的。"])
		lines.append(["阿May", "东边封了三年的办公楼，半夜有人从地下车库侧门进出。"])
	lines.append(["Hao", "办公楼。映月死前让我别给任何人看这牌子。"])
	lines.append(["阿May", "那她就是知道自己惹上什么了。你今晚别去，听见没？别让我再守一夜空床等你消息。"])
	lines.append(["阿May", "先把伤养好、肚子填饱、手里有家伙。診所、杂货、修理都在这条街。"])
	lines.append(["阿May", "准备好了回家睡一觉。睡不着就来我这，天亮之前，我替你盯着街口，也盯着你。"])
	_p14_say(lines, "")
	p14_met_may = true
	if p14_stage < 3:
		p14_stage = 3
	_p14_save()
	_update_p14_hud()

# ---- 动作演出：走近-进入-持续-结束复位，不弹菜单冒充 ----
var _act_done: Callable
var act_from_x := 0.0
func _start_action(kind: String, dur: float, done: Callable) -> void:
	act_kind = kind
	act_t = 0.0
	act_dur = dur
	act_from_x = hero_x
	_act_done = done
	_cancel_nav()

func _update_action(delta: float) -> void:
	if act_kind == "":
		return
	act_t += delta
	var fr := int(act_t * 3.0) % 4
	match act_kind:
		"bandage": hero_custom = "hero-bandage-%d" % fr
		"cook":
			hero_custom = "hero-cook-%d" % fr
			hero_x = APT_X + 5.87; hero_dir = 1; hero_custom_z = -0.55
		"eat":
			hero_custom = "hero-eat2-%d" % fr
			hero_x = _dine_seat_west().x; hero_dir = 1; hero_custom_z = _dine_seat_west().z
		"smoke":
			hero_custom = "hero-smoke-%d" % fr
			hero_x = APT_X + 19.45; hero_dir = 1; hero_custom_z = 2.55
		"phone":
			hero_custom = "hero-phone-%d" % fr
			hero_x = APT_X + 11.34; hero_dir = 1; hero_custom_z = -0.35
		"search": hero_custom = "hero-search-%d" % fr
		"shower":
			hero_custom = "hero-shower-%d" % fr  # 专用淋浴帧(磨砂遮挡后)
			hero_x = APT_X + 2.05; hero_dir = 1; hero_custom_z = -1.30
			shower_water.position = Vector3(APT_X + 2.05, 2.05, -1.30)
			shower_water.emitting = true
		"toilet":
			hero_custom = "hero-toilet-%d" % fr
			hero_x = APT_X + 3.40; hero_dir = 1; hero_custom_z = -1.35
			hero_custom_y = -0.10
		"tv":
			hero_custom = "hero-tv-%d" % fr  # 坐沙发拿遥控器
			hero_x = APT_X + 7.25; hero_dir = 1; hero_custom_z = -0.99
		"lamp":
			hero_custom = "hero-lamp-%d" % fr  # 抬手开关灯
			hero_x = APT_X + 14.35; hero_dir = 1; hero_custom_z = -0.55
		"sleep":
			# v25 躺床可见：旧 y=-0.42 把睡帧沉到床下看不见。
			# 帧内容在下半部（头+被子），按床面 y0.58/枕头西端对齐：
			# 头落枕头、被子盖身、脚到床尾，z 在床面前半不被床沿全挡
			hero_custom = "hero-sleep-%d" % fr
			hero_x = APT_X + 13.63
			hero_dir = 1
			hero_custom_z = -1.08
			hero_custom_y = 0.13
		"sofa":
			# 坐沙发座面朝东看电视(旧版站位7.45朝西坐在扶手上)
			hero_custom = "hero-sofa-%d" % fr
			hero_x = APT_X + 7.25; hero_dir = 1; hero_custom_z = -0.99
		"corpse_self":
			hero_custom = "hero-drag-%d" % fr
			var k := clampf(act_t / act_dur, 0.0, 1.0)
			var e := k * k * (3.0 - 2.0 * k)
			hero_x = lerpf(act_from_x, APT_X + 15.15, e)
			hero_dir = -1  # 抓腋下倒退拖行: 面朝她(西)向东退
			woman_frame = "woman-drag-%d" % fr
			woman_x = hero_x + 0.98
			woman_z = lerpf(0.72, 2.30, e)
			hero_custom_z = lerpf(0.9, 2.30, e)
	if act_t >= act_dur:
		var cb := _act_done
		act_kind = ""
		hero_custom = ""
		hero_custom_z = -999.0
		hero_custom_y = 0.0
		shower_water.emitting = false
		if cb.is_valid():
			cb.call()

func _apt_action(i: int) -> void:
	# 16白点第二段：真实动作+状态后果（P1-4第二批）
	if _apt_dot_done(i):
		return  # v24 处理完不可再触发
	if i == 0:
		_try_interact()
		return
	if not story_dead:
		hero_dir = int(apt_dots[i]["face"])
		armed_apt = i
		return
	match i:
		0:
			_try_interact()  # 出门
		1:
			_start_action("search", 2.2, func() -> void:
				_p14_say([["Hao", "换件干净外套。血衣穿出去太扎眼。"]]))
		12:
			_start_action("search", 2.2, func() -> void: _ext_wardrobe())
		2:
			_start_action("shower", 3.0, func() -> void:
				p14_fatigue = maxf(p14_fatigue - 8.0, 0.0)
				hero_wounded = false  # 洗澡清洁外观血迹
				_p14_say([["Hao", "热水冲过伤口，疼得清醒。血污洗掉了，镜子里像个人了。"]])
				_update_p14_hud())
		3:
			_start_action("toilet", 3.0, func() -> void:
				_p14_say([["Hao", "……肋骨疼得坐不直。算了，忍着。"]]))
		4:
			_start_action("search", 2.0, func() -> void:
				_p14_say([["Hao", "镜子里的人像刚从坟里爬出来。洗把脸。"]]))
		5:
			if not clues_examined.has("fridge"):
				_click_p13_dot("fridge"); _click_p13_dot("fridge")
			else:
				_start_action("search", 2.0, func() -> void: _ext_fridge())
		6:
			_start_action("search", 2.0, func() -> void:
				_p14_say([["Hao", "水槽里还有她用过的杯子。……先不管。"]]))
		7:
			if _ext_cook_source():
				_start_action("cook", 4.0, func() -> void:
					p14_inv["raw_food"] = int(p14_inv["raw_food"]) - 1
					p14_inv["meal"] = int(p14_inv["meal"]) + 1
					p14_clock += 15
					_p14_say([["Hao", "剩意面加热，撒点辣椒。能吃就行。去餐桌吃。"]])
					_update_p14_hud())
			else:
				_p14_say([["Hao", "没食材。冰箱里找找，或者去杂货店买。"]])
		8:
			if int(p14_inv["meal"]) > 0 or int(p14_inv["snack"]) > 0:
				var is_meal := int(p14_inv["meal"]) > 0
				_start_action("eat", 4.0, func() -> void:
					if is_meal:
						p14_inv["meal"] = int(p14_inv["meal"]) - 1
						p14_hunger = minf(p14_hunger + 45.0, 100.0)
					else:
						p14_inv["snack"] = int(p14_inv["snack"]) - 1
						p14_hunger = minf(p14_hunger + 25.0, 100.0)
					p14_hp = minf(p14_hp + 4.0, hero_max_hp())
					p14_stam_boost = minf(p14_stam_boost + (10.0 if is_meal else 5.0), 25.0)
					_ext()["buff"] = "饱腹专注" if is_meal else "零食垫底"  # 限时单项增益, 不刷满HP
					_ext()["buff_until"] = p14_clock + 180
					p14_ate = true
					p14_clock += 12
					_p14_say([["Hao", "胃里有东西了，手不抖了。活人先吃饭，再报仇。"]])
					_p14_refresh_stage(); _p14_save())
			else:
				_p14_say([["Hao", "桌上什么都没有。先弄吃的。"]])
		9:
			_start_action("sofa", 3.5, func() -> void:
				p14_fatigue = maxf(p14_fatigue - 12.0, 0.0)
				p14_rested = true
				_p14_say([["Hao", "沙发上还有她的血。……坐一会儿，看会儿电视。疲劳降一点，脑子别停。"]])
				_ext_watch_tv()
				_update_p14_hud())
		10:
			_start_action("tv", 3.0, func() -> void:
				# 电视外壳碎了, 屏幕还能亮: 新闻播报+屏幕变化+环境反光
				_ext_watch_tv())
		11:
			_start_call()
		13:
			if not corpse_handled:
				_p14_say([["Hao", "睡不着。映月还躺在卧室地板上。"],
					["Hao", "先处理她——点尸体黄色圆点，找阿May收尸，或自己藏匿。"]])
				return
			_start_action("sleep", 5.0, func() -> void:
				p14_clock = (int(p14_clock / 1440) + 1) * 1440 + 420  # 睡眠推进到次日7点存档
				p14_fatigue = 8.0
				p14_hunger = maxf(p14_hunger - 15.0, 0.0)
				p14_hp = minf(p14_hp + 10.0, hero_max_hp())
				p14_rested = true
				if p14_stage >= 4 and not p14_done:
					p14_done = true
					p14_stage = 5
					_p14_say([["Hao", "睡了三个小时。伤口结痂，肋骨还是疼，但能动了。"],
						["Hao", "东边办公楼，地下车库侧门。映月，我会查清楚。"],
						["Hao", "（P1-4 完成。存档已保存，下一阶段 P2-1 战斗原型。）"]])
				else:
					_p14_say([["Hao", "眯了一会儿。不能睡死，还有事没查清。"]])
				_p14_save(); _update_p14_hud())
		14:
			_start_action("lamp", 2.0, func() -> void:
				_p14_say([["Hao", "床头灯开着。以前她怕黑，现在不用了。"]]))
		15:
			_start_action("smoke", 4.0, func() -> void:
				p14_fatigue = maxf(p14_fatigue - 5.0, 0.0)
				_ext_water_plants()  # 阳台浇水照料植物
				_p14_say([["Hao", "露台的风还是冷。对面楼顶黑着，像什么都没发生。"],
					["Hao", "我记得每一发子弹的方向。你们等着。"]])
				_update_p14_hud())

# ---- 背包 ----
func _toggle_bag() -> void:
	bag_panel.visible = not bag_panel.visible
	if bag_panel.visible:
		_refresh_bag()

func _bag_btn(text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(228, 26)
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(cb)
	bag_box.add_child(b)

func _refresh_bag() -> void:
	for c in bag_box.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = "背包  €%d  %s / %s" % [p14_money, GEAR_NAMES[0][p14_weapon_tier], GEAR_NAMES[1][p14_armor_tier]]
	title.add_theme_font_size_override("font_size", 14)
	bag_box.add_child(title)
	var dur_lab := Label.new()
	var dur_i := int(round(p14_weapon_dur))
	var bar := ""
	for i in 10:
		bar += "#" if i < dur_i / 10 else "-"
	dur_lab.text = "武器耐久 [%s] %d/100%s" % [bar, dur_i,
		"  钝了,去维修" if dur_i < 50 else ""]
	dur_lab.add_theme_font_size_override("font_size", 12)
	dur_lab.add_theme_color_override("font_color",
		Color(1.0, 0.35, 0.3) if dur_i < 20 else (Color(1.0, 0.75, 0.35) if dur_i < 50 else Color(0.75, 0.85, 0.75)))
	bag_box.add_child(dur_lab)
	var names := {"bandage": "绷带", "painkiller": "止痛药", "raw_food": "生食材",
		"meal": "热饭", "drink": "饮料", "snack": "零食", "knife": "廉价短刀",
		"tool": "多用工具", "token": "黑色信物牌", "shells": "弹壳",
		"redbull": "红牛(下场体力上限+20)"}
	for k in names:
		var n := int(p14_inv.get(k, 0))
		if n <= 0:
			continue
		var key := String(k)
		if key in ["bandage", "painkiller", "meal", "drink", "snack", "redbull"]:
			_bag_btn("%s x%d（使用）" % [names[k], n], func() -> void: _use_item(key))
		else:
			var l := Label.new()
			l.text = "%s x%d" % [names[k], n]
			l.add_theme_font_size_override("font_size", 12)
			bag_box.add_child(l)
	var save_info := Label.new()
	save_info.text = _save_info_text()
	save_info.add_theme_font_size_override("font_size", 11)
	save_info.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
	bag_box.add_child(save_info)
	_bag_btn("保存进度", func() -> void:
		_p14_save()
		_refresh_bag()
		_p14_say([["Hao", "记下了。今晚的事，一件都不能忘。"]]))
	_bag_btn("读取存档", func() -> void: _load_from_button())
	_bag_btn("重开（清除存档）", func() -> void:
		DirAccess.remove_absolute("user://nightingale_p14.cfg")
		get_tree().reload_current_scene())
	_bag_btn("关闭", func() -> void: bag_panel.visible = false)

func _use_item(key: String) -> void:
	if int(p14_inv.get(key, 0)) <= 0:
		return
	bag_panel.visible = false
	match key:
		"bandage":
			if p14_bandaged:
				_p14_say([["Hao", "已经包好了。绷带留着，下次受伤再用。"]])
				return
			_start_action("bandage", 4.0, func() -> void:
				p14_inv["bandage"] = int(p14_inv["bandage"]) - 1
				p14_bandaged = true
				p14_hp = minf(p14_hp + 8.0, hero_max_hp())
				p14_clock += 10
				_p14_say([["Hao", "咬着牙缠紧。血止住了，肩膀还能动。"],
					["Hao", "肋骨还是疼，但至少不会失血晕过去。"]])
				_p14_refresh_stage(); _p14_save())
		"painkiller":
			p14_inv["painkiller"] = int(p14_inv["painkiller"]) - 1
			p14_pain_until = p14_clock + 120
			_p14_say([["Hao", "止痛药下肚。肋骨的疼退到背景里了。"]])
			_update_p14_hud(); _p14_save()
		"meal", "snack":
			_p14_say([["Hao", "去餐桌坐下吃。站着扒拉不像活人。"]])
		"drink":
			p14_inv["drink"] = int(p14_inv["drink"]) - 1
			p14_hunger = minf(p14_hunger + 8.0, 100.0)
			p14_fatigue = maxf(p14_fatigue - 6.0, 0.0)
			p14_stam_boost = minf(p14_stam_boost + 5.0, 25.0)
			_p14_say([["Hao", "冰饮料灌下去，喉咙里的血腥味淡了点。"]])
			_update_p14_hud()
		"redbull":
			p14_inv["redbull"] = int(p14_inv["redbull"]) - 1
			p14_fatigue = maxf(p14_fatigue - 10.0, 0.0)
			p14_stam_boost = minf(p14_stam_boost + 20.0, 25.0)
			_p14_say([["Hao", "红牛灌下去，心跳擂鼓。下一场，体力上限拉满再打。"]])
			_update_p14_hud(); _p14_save()

# ---- 交易 ----
const SHOP_DEFS := {
	"-13.6": ["BAR", [["coffee", "咖啡", 5], ["snack", "三明治", 7]]],
	"1.9": ["診所", [["bandage", "绷带", 8], ["painkiller", "止痛药", 12]]],
	"12.9": ["ALIMENTARI 杂货", [["snack", "面包零食", 6], ["drink", "饮料", 4],
		["redbull", "红牛", 6], ["raw_food", "生食材", 9]]],
	"-23.8": ["RIPARAZIONI 维修铺", [["knife", "廉价短刀", 38], ["tool", "多用工具", 20],
		["part_motor", "二手伺服电机", 45], ["part_sensor", "二手传感器", 30],
		["weapon1", "像样太刀(武器2档)", 180], ["armor1", "防刺夹克(防具2档)", 140],
		["weapon2", "公司制式刃(武器3档)", 420], ["armor2", "公司防暴甲(防具3档)", 340]]],
}
# 打工/跑腿(Hao 2026-12-24 高难成长): 耗时间+疲倦换钱, 每日各一次;
# 日入上限约€118, 太刀€180约打工两日, 制式刃€420约四五日 (docs/12)
const JOB_DEFS := {
	"-13.6": [["job_bar_wash", "打工: BAR洗杯子 2小时", 18, 2, 10],
		["job_bar_deliver", "打工: BAR送货 3小时", 30, 3, 16]],
	"12.9": [["job_grocery", "跑腿: 杂货送货 2小时", 16, 2, 10],
		["job_grocery_carry", "打工: 杂货搬货 2小时", 20, 2, 12]],
	"-23.8": [["job_repair", "打工: 修理店帮工 3小时", 34, 3, 16]],
	"1.9": [["job_clinic", "跑腿: 诊所送药 2小时", 20, 2, 10]],
}
const GEAR_NAMES := [["廉价直刀", "像样太刀", "公司制式刃"], ["无防具", "防刺夹克", "公司防暴甲"]]
const GEAR_WEAPON_KEYS := ["cheapblade", "katana", "companyblade"]
const GEAR_ARMOR_MULT := [1.0, 0.82, 0.66]

func _gear_owned(key: String) -> bool:
	match key:
		"weapon1": return p14_weapon_tier >= 1
		"weapon2": return p14_weapon_tier >= 2
		"armor1": return p14_armor_tier >= 1
		"armor2": return p14_armor_tier >= 2
	return false

func _do_job(job: Array) -> void:
	var day := int(p14_clock / 1440)
	var jkey := "%s@%d" % [String(job[0]), day]
	if p14_jobs_done.has(jkey):
		_p14_say([["Hao", "今天这活已经干过了，明天再来。"]])
		return
	p14_jobs_done[jkey] = true
	p14_clock += int(job[3]) * 60
	p14_fatigue = clampf(p14_fatigue + float(job[4]), 0.0, 100.0)
	p14_hunger = clampf(p14_hunger - 6.0, 0.0, 100.0)
	p14_money += int(job[2])
	if String(job[0]) == "job_grocery" and ali_quest_stage == 0:
		ali_quest_stage = 1
		ali_facts["meal"] = true
		ali_staff_door_open = true
		_p14_say([["Hao", "送货单最后多出一份饭，没名字，只有后巷门牌。"
			+ "林姨说放下就走，别多问。"],
			["Hao", "（注销了身份的人，还得每天花钱买一口饭。"
			+ "储藏室的门，她让我搬货时顺手带上——没锁。）"]])
		_refresh_shop(); _update_p14_hud(); _p14_save()
		return
	if String(job[0]) == "job_grocery_carry":
		ali_staff_door_open = true
	if String(job[0]) == "job_repair" and rep_quest_stage == 0:
		rep_quest_stage = 1
		rep_facts["record"] = true
		rep_staff_door_open = true
		_p14_say([["Hao", "帮工拆到一只二手义手，手指自己敲了三下桌子。"
			+ "终端里还留着前任主人的个人记录——语音备忘、"
			+ "定位日志，最后一条停在三个月前。"],
			["老周", "……放下。东边铁门开着，零件搬进工房。"
			+ "那只手的事，别多问。货从哪来，我不会说。"]])
		_refresh_shop(); _update_p14_hud(); _p14_save()
		return
	_p14_say([["Hao", "%s，挣了€%d。手都麻了——钱难挣，刀更难买。" % [String(job[1]).split(" ")[1], int(job[2])]]])
	_refresh_shop()
	_update_p14_hud()
	_p14_save()

func _ali_restock() -> void:
	var day := int(p14_clock / 1440)
	if ali_stock_day == day:
		return
	ali_stock_day = day
	ali_stock = {"snack": 12, "drink": 10, "redbull": 6, "raw_food": 8}

func _rep_price_factor() -> float:
	# 《二手货》后果: 交家属老周让利/卖情报涨价/勒索被迫打折
	match rep_choice:
		"family": return 0.85
		"sell": return 1.15
		"extort": return 0.75
	return 1.0

func _shop_price(base: int) -> int:
	if cur_shop == "-23.8":
		return maxi(int(round(base * _rep_price_factor())), 1)
	if cur_shop == "12.9":
		# 价格随时间/剧情变: 晚市生食材+1, 帮人后林姨让利-1, 卖情报后涨价+2
		var adj := 0
		var hour := (p14_clock / 60) % 24
		if hour >= 18 and base >= 9:
			adj += 1
		if ali_choice == "help":
			adj -= 1
		elif ali_choice == "sell":
			adj += 2
		return maxi(base + adj, 1)
	if cur_shop == "-13.6" and p14_attitude >= 2:
		return 0  # 阿May请客
	if p14_attitude >= 2:
		return maxi(base - 2, 1)
	if p14_attitude < 0:
		return base + 2
	return base

func _open_shop(shop_id: String) -> void:
	cur_shop = shop_id
	_refresh_shop()
	shop_panel.visible = true
	if not p14_inquired.has(shop_id):
		p14_inquired[shop_id] = true
		match shop_id:
			"1.9":
				_p14_say([["诊所护士小鹿", "肩膀？自己包的吧，手法还是我教你的。"
					+ "绷带止痛药都在这，别逞强，肋骨伤要养——"
					+ "养好了再来找我，听见没？"]])
			"-23.8":
				_p14_say([["老周", "半夜买刀？你这脸色……刀是工具，"
					+ "别拿它干傻事。东边办公楼最近半夜有车进出，你别去。"]])
			"12.9":
				_p14_say([["林姨", "面包饮料都有。脸色这么差，先吃点热的。"
					+ "没钱可以赊，账记我本子上，别学街口那帮人赖账。"]])
			"-13.6":
				if not p14_met_may:
					_p14_say([["阿May", "坐我对面。先喝点热的，眼睛别乱飘，看着我说话。"]])

const REPAIR_RATE := [0.35, 0.55, 0.85]  # 每点磨损维修价(€): 好刀修起来更贵
func _repair_cost() -> int:
	var wear := 100.0 - p14_weapon_dur
	if wear < 1.0:
		return 0
	return maxi(5, int(ceil(wear * REPAIR_RATE[p14_weapon_tier]
		* _rep_price_factor())))

func _repair_weapon() -> void:
	var cost := _repair_cost()
	if cost <= 0 or p14_money < cost:
		return
	p14_money -= cost
	zhou_one_shot_t = 2.2
	p14_weapon_dur = 100.0
	_p14_say([["老周", "磨好了。刃口重新开过——下次别拿它劈盾，费刀。"]])
	_refresh_shop(); _update_p14_hud(); _p14_save()

func _refresh_shop() -> void:
	for c in shop_box.get_children():
		if c != shop_title:
			c.queue_free()
	var def: Array = SHOP_DEFS[cur_shop]
	if cur_shop == "12.9":
		_ali_restock()
	shop_title.text = "%s    €%d%s" % [def[0], p14_money,
		"  赊账欠€%d" % ali_debt if cur_shop == "12.9" and ali_debt > 0 else ""]
	for item in def[1]:
		var key := String(item[0])
		var price := _shop_price(int(item[2]))
		var b := Button.new()
		if key in ["weapon1", "weapon2", "armor1", "armor2"]:
			b.text = "%s  €%d%s" % [item[1], price, "（已装备）" if _gear_owned(key) else ""]
			b.disabled = p14_money < price or _gear_owned(key)
		else:
			var stock_txt := ""
			var out_stock := false
			if cur_shop == "12.9":
				var st := int(ali_stock.get(key, 0))
				stock_txt = "  库存%d" % st
				out_stock = st <= 0
			b.text = "%s  €%d（持有%d）%s" % [item[1], price,
				int(p14_inv.get(key, 0)), stock_txt]
			b.disabled = out_stock or (p14_money < price
				and not (cur_shop == "12.9" and ali_credit_mode
				and ali_debt + price <= 60))
		b.custom_minimum_size = Vector2(316, 26)
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func() -> void: _buy(key, price))
		shop_box.add_child(b)
	if cur_shop == "-23.8":
		var rc := _repair_cost()
		var rb := Button.new()
		rb.text = "维修武器（耐久%d/100）  €%d" % [int(round(p14_weapon_dur)), rc] if rc > 0 else "武器耐久完好，无需维修"
		rb.custom_minimum_size = Vector2(316, 26)
		rb.add_theme_font_size_override("font_size", 13)
		rb.disabled = rc <= 0 or p14_money < rc
		rb.pressed.connect(func() -> void: _repair_weapon())
		shop_box.add_child(rb)
		var sell_items := _ruin_unsettled()
		var sell_v := 0
		for sen in sell_items:
			sell_v += int(sen["value"])
		var plain_scrap := maxi(int(p14_inv.get("scrap", 0)) - sell_items.size(), 0)
		var sellb := Button.new()
		sellb.text = "卖废楼旧件: 标记%d件€%d%s" % [sell_items.size(), sell_v,
			" + 无标记%d件€%d" % [plain_scrap, plain_scrap * 5] if plain_scrap > 0 else ""]
		sellb.custom_minimum_size = Vector2(316, 26)
		sellb.add_theme_font_size_override("font_size", 13)
		sellb.disabled = sell_items.size() + plain_scrap <= 0
		sellb.pressed.connect(func() -> void: _sell_ruin_scrap())
		shop_box.add_child(sellb)
		# 表层服务: 修手机/电器/义肢(普通客件); 主角义肢维护改装
		# 第一章后开放, 提前不解锁(编号伏笔只预留接口)
		for svc in [["phone", "修手机", 25], ["appliance", "修电器", 40],
				["prosthetic", "修义肢（客件）", 60]]:
			var skey := String(svc[0])
			var sprice := maxi(int(round(int(svc[2])
				* _rep_price_factor())), 1)
			var sb := Button.new()
			sb.text = "%s  €%d%s" % [svc[1], sprice,
				"（已修）" if rep_services_done.has(skey) else ""]
			sb.custom_minimum_size = Vector2(316, 26)
			sb.add_theme_font_size_override("font_size", 13)
			sb.disabled = p14_money < sprice
			sb.pressed.connect(func() -> void:
				_rep_service(skey, sprice))
			shop_box.add_child(sb)
		var lb := Button.new()
		lb.text = "义肢维护 / 改装（第一章后开放）"
		lb.custom_minimum_size = Vector2(316, 26)
		lb.add_theme_font_size_override("font_size", 13)
		lb.disabled = true
		shop_box.add_child(lb)
	for job in JOB_DEFS.get(cur_shop, []):
		var jb := Button.new()
		var done_today: bool = p14_jobs_done.has("%s@%d" % [String(job[0]), int(p14_clock / 1440)])
		jb.text = "%s  +€%d%s" % [job[1], int(job[2]), "（今日已做）" if done_today else ""]
		jb.custom_minimum_size = Vector2(316, 26)
		jb.add_theme_font_size_override("font_size", 13)
		jb.disabled = done_today
		var job_copy: Array = job
		jb.pressed.connect(func() -> void: _do_job(job_copy))
		shop_box.add_child(jb)
	if cur_shop == "12.9":
		var cb := Button.new()
		cb.text = "赊账购买: %s（欠€%d/上限60）" % [
			"开" if ali_credit_mode else "关", ali_debt]
		cb.custom_minimum_size = Vector2(316, 26)
		cb.add_theme_font_size_override("font_size", 13)
		cb.pressed.connect(func() -> void:
			ali_credit_mode = not ali_credit_mode
			_refresh_shop())
		shop_box.add_child(cb)
		var rb2 := Button.new()
		rb2.text = "还账（欠€%d）" % ali_debt
		rb2.custom_minimum_size = Vector2(316, 26)
		rb2.add_theme_font_size_override("font_size", 13)
		rb2.disabled = ali_debt <= 0 or p14_money <= 0
		rb2.pressed.connect(func() -> void: _ali_repay())
		shop_box.add_child(rb2)
	var close := Button.new()
	close.text = "关闭"
	close.custom_minimum_size = Vector2(316, 30)
	close.add_theme_font_size_override("font_size", 13)
	close.pressed.connect(func() -> void: shop_panel.visible = false)
	shop_box.add_child(close)

func _ali_repay() -> void:
	var pay := mini(p14_money, ali_debt)
	if pay <= 0:
		return
	p14_money -= pay
	ali_debt -= pay
	ali_lin_rel += 1
	_p14_say([["林姨", "还了€%d，还欠€%d。账本我划掉一行——"
		% [pay, ali_debt] + "这条街肯还账的人不多了。"]])
	_refresh_shop(); _update_p14_hud(); _p14_save()

func _buy(key: String, price: int) -> void:
	if key in ["weapon1", "weapon2", "armor1", "armor2"] and _gear_owned(key):
		return  # 已持有不重复付款(C1)
	var on_credit := cur_shop == "12.9" and ali_credit_mode
	if cur_shop == "12.9":
		_ali_restock()
		if int(ali_stock.get(key, 0)) <= 0:
			return
	if on_credit:
		if ali_debt + price > 60:
			return
	elif p14_money < price:
		return
	if on_credit:
		ali_debt += price
	else:
		p14_money -= price
	if cur_shop == "12.9":
		ali_stock[key] = int(ali_stock.get(key, 0)) - 1
	_combat_sfx("cash_purchase", -12.0)
	if cur_shop == "1.9":  # 沈医生递药盒交易动作(单次, 不重复扣款)
		doctor_one_shot = "trade"
		doctor_one_shot_t = 2.2
	if cur_shop == "12.9":  # 林姨递纸袋(真实成交才播, 开面板不播)
		lin_one_shot_t = 2.2
	if cur_shop == "-23.8":  # 老周递零件(真实成交才播)
		zhou_one_shot_t = 2.2
	if key in ["weapon1", "weapon2", "armor1", "armor2"]:
		match key:
			"weapon1":
				p14_weapon_tier = maxi(p14_weapon_tier, 1)
				p14_weapon_dur = 100.0  # 新刀耐久满
			"weapon2":
				p14_weapon_tier = 2
				p14_weapon_dur = 100.0
			"armor1": p14_armor_tier = maxi(p14_armor_tier, 1)
			"armor2": p14_armor_tier = 2
		_p14_say([["Hao", "换上了。%s / %s——这回打架心里有底一点。" % [
			GEAR_NAMES[0][p14_weapon_tier], GEAR_NAMES[1][p14_armor_tier]]]])
	elif key == "coffee":
		p14_fatigue = maxf(p14_fatigue - 18.0, 0.0)
		p14_hunger = minf(p14_hunger + 5.0, 100.0)
		p14_stam_boost = minf(p14_stam_boost + 10.0, 25.0)  # 咖啡抬下场体力上限
	else:
		p14_inv[key] = int(p14_inv.get(key, 0)) + 1
	if not p14_bought.has(key):
		p14_bought[key] = true
		p14_purchases += 1
	_refresh_shop()
	_p14_refresh_stage()
	_p14_save()

# ---- 存档 ----
func _p14_save() -> void:
	if not story_dead:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("p14", "stage", p14_stage)
	cfg.set_value("p14", "hp", p14_hp)
	cfg.set_value("p14", "hunger", p14_hunger)
	cfg.set_value("p14", "fatigue", p14_fatigue)
	cfg.set_value("p14", "stam_boost", p14_stam_boost)
	cfg.set_value("p14", "money", p14_money)
	cfg.set_value("p14", "clock", p14_clock)
	cfg.set_value("p14", "inv", p14_inv)
	cfg.set_value("p14", "bandaged", p14_bandaged)
	cfg.set_value("p14", "pain_until", p14_pain_until)
	cfg.set_value("p14", "ate", p14_ate)
	cfg.set_value("p14", "called", p14_called)
	cfg.set_value("p14", "met_may", p14_met_may)
	cfg.set_value("p14", "attitude", p14_attitude)
	cfg.set_value("p14", "purchases", p14_purchases)
	cfg.set_value("p14", "bought", p14_bought)
	cfg.set_value("p14", "inquired", p14_inquired)
	cfg.set_value("p14", "done", p14_done)
	cfg.set_value("p14", "clues", clues_examined)
	cfg.set_value("p14", "hero_x", hero_x)
	cfg.set_value("p14", "hero_level", hero_level)
	cfg.set_value("p14", "hero_zoff", hero_zoff)
	cfg.set_value("p14", "hero_bar_z", hero_bar_z)
	cfg.set_value("p14", "hero_clinic_z", hero_clinic_z)
	cfg.set_value("p14", "clinic_stage", clinic_quest_stage)
	cfg.set_value("p14", "clinic_facts", clinic_facts)
	cfg.set_value("p14", "clinic_choice", clinic_choice)
	cfg.set_value("p14", "clinic_rel", clinic_doctor_rel)
	cfg.set_value("p14", "clinic_door", clinic_staff_door_open)
	cfg.set_value("p14", "clinic_night", clinic_night_done)
	cfg.set_value("p14", "clinic_reward", clinic_reward_done)
	cfg.set_value("p14", "clinic_hook", clinic_prosthetic_hook)
	cfg.set_value("p14", "hero_ali_z", hero_ali_z)
	cfg.set_value("p14", "ali_stage", ali_quest_stage)
	cfg.set_value("p14", "ali_facts", ali_facts)
	cfg.set_value("p14", "ali_choice", ali_choice)
	cfg.set_value("p14", "ali_rel", ali_lin_rel)
	cfg.set_value("p14", "ali_debt", ali_debt)
	cfg.set_value("p14", "ali_door", ali_staff_door_open)
	cfg.set_value("p14", "ali_stock", ali_stock)
	cfg.set_value("p14", "ali_stock_day", ali_stock_day)
	cfg.set_value("p14", "ali_reward", ali_reward_done)
	cfg.set_value("p14", "ali_back", ali_back_hook)
	cfg.set_value("p14", "hero_rep_z", hero_rep_z)
	cfg.set_value("p14", "rep_stage", rep_quest_stage)
	cfg.set_value("p14", "rep_facts", rep_facts)
	cfg.set_value("p14", "rep_choice", rep_choice)
	cfg.set_value("p14", "rep_rel", rep_zhou_rel)
	cfg.set_value("p14", "rep_door", rep_staff_door_open)
	cfg.set_value("p14", "rep_reward", rep_reward_done)
	cfg.set_value("p14", "rep_hook", rep_prosthetic_hook)
	cfg.set_value("p14", "rep_services", rep_services_done)
	cfg.set_value("p14", "rested", p14_rested)
	cfg.set_value("p14", "corpse_handled", corpse_handled)
	cfg.set_value("p14", "corpse_method", corpse_method)
	cfg.set_value("p14", "blood_cleaned", blood_cleaned)
	cfg.set_value("p14", "may_debt", may_debt)
	cfg.set_value("p14", "battle_done", battle_done)
	cfg.set_value("p14", "weapon_tier", p14_weapon_tier)
	cfg.set_value("p14", "armor_tier", p14_armor_tier)
	cfg.set_value("p14", "weapon_dur", p14_weapon_dur)
	cfg.set_value("p14", "jobs_done", p14_jobs_done)
	cfg.set_value("p14", "combat_xp", combat_xp_total)
	cfg.set_value("p14", "mastery_blade", weapon_mastery_blade)
	cfg.set_value("p14", "cleared_ids", cleared_ids)
	cfg.set_value("p14", "practice_log", practice_log)
	cfg.set_value("p14", "practice_day", practice_day)
	cfg.set_value("p14", "repeat_day", repeat_day)
	cfg.set_value("p14", "wx_state", wx_state)
	cfg.set_value("p14", "wx_until", wx_until)
	cfg.set_value("p14", "ground_wet", ground_wet)
	cfg.set_value("p14", "office", office_node.save_dict() if office_node else {})
	cfg.set_value("p14", "ext", _ext())
	cfg.set_value("p14", "ruin_floor", ruin_floor)
	cfg.set_value("p14", "version", SAVE_VERSION)
	cfg.save("user://nightingale_p14.cfg")
	_refresh_load_btn()

func _p14_load() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load("user://nightingale_p14.cfg") != OK:
		return false
	var save_ver := int(cfg.get_value("p14", "version", 0))
	if save_ver > SAVE_VERSION:
		push_warning("存档版本 %d 高于当前 %d, 按兼容默认值读取" % [save_ver, SAVE_VERSION])
	# 旧档(version<当前)缺字段由下方 get_value 默认值 + _ext() 迁移补齐, 不丢进度
	p14_stage = int(cfg.get_value("p14", "stage", 0))
	p14_hp = float(cfg.get_value("p14", "hp", 72.0))
	p14_hunger = float(cfg.get_value("p14", "hunger", 38.0))
	p14_fatigue = float(cfg.get_value("p14", "fatigue", 52.0))
	p14_stam_boost = float(cfg.get_value("p14", "stam_boost", 0.0))
	p14_money = int(cfg.get_value("p14", "money", 30))
	p14_clock = int(cfg.get_value("p14", "clock", 1415))
	p14_inv = cfg.get_value("p14", "inv", p14_inv)
	p14_bandaged = bool(cfg.get_value("p14", "bandaged", false))
	p14_pain_until = int(cfg.get_value("p14", "pain_until", -1))
	p14_ate = bool(cfg.get_value("p14", "ate", false))
	p14_called = bool(cfg.get_value("p14", "called", false))
	p14_met_may = bool(cfg.get_value("p14", "met_may", false))
	p14_attitude = int(cfg.get_value("p14", "attitude", 0))
	p14_purchases = int(cfg.get_value("p14", "purchases", 0))
	p14_bought = cfg.get_value("p14", "bought", {})
	p14_inquired = cfg.get_value("p14", "inquired", {})
	p14_done = bool(cfg.get_value("p14", "done", false))
	clues_examined = cfg.get_value("p14", "clues", {})
	hero_x = float(cfg.get_value("p14", "hero_x", APT_X + 10.55))
	hero_level = int(cfg.get_value("p14", "hero_level", 3))
	hero_zoff = float(cfg.get_value("p14", "hero_zoff", 0.0))
	hero_bar_z = clampf(float(cfg.get_value("p14", "hero_bar_z", 0.85)), 0.3, 3.2)
	hero_clinic_z = clampf(float(cfg.get_value("p14", "hero_clinic_z", 0.85)), 0.3, 4.2)
	clinic_quest_stage = int(cfg.get_value("p14", "clinic_stage", 0))
	clinic_facts = cfg.get_value("p14", "clinic_facts", {})
	clinic_choice = String(cfg.get_value("p14", "clinic_choice", ""))
	clinic_doctor_rel = int(cfg.get_value("p14", "clinic_rel", 0))
	clinic_staff_door_open = bool(cfg.get_value("p14", "clinic_door", false))
	clinic_night_done = bool(cfg.get_value("p14", "clinic_night", false))
	clinic_reward_done = bool(cfg.get_value("p14", "clinic_reward", false))
	clinic_prosthetic_hook = bool(cfg.get_value("p14", "clinic_hook", false))
	hero_ali_z = clampf(float(cfg.get_value("p14", "hero_ali_z", 0.85)), 0.3, 3.6)
	ali_quest_stage = int(cfg.get_value("p14", "ali_stage", 0))
	ali_facts = cfg.get_value("p14", "ali_facts", {})
	ali_choice = String(cfg.get_value("p14", "ali_choice", ""))
	ali_lin_rel = int(cfg.get_value("p14", "ali_rel", 0))
	ali_debt = int(cfg.get_value("p14", "ali_debt", 0))
	ali_staff_door_open = bool(cfg.get_value("p14", "ali_door", false))
	ali_stock = cfg.get_value("p14", "ali_stock", ali_stock)
	ali_stock_day = int(cfg.get_value("p14", "ali_stock_day", -1))
	ali_reward_done = bool(cfg.get_value("p14", "ali_reward", false))
	ali_back_hook = bool(cfg.get_value("p14", "ali_back", false))
	hero_rep_z = clampf(float(cfg.get_value("p14", "hero_rep_z", 0.85)), 0.3, 4.0)
	rep_quest_stage = int(cfg.get_value("p14", "rep_stage", 0))
	rep_facts = cfg.get_value("p14", "rep_facts", {})
	rep_choice = String(cfg.get_value("p14", "rep_choice", ""))
	rep_zhou_rel = int(cfg.get_value("p14", "rep_rel", 0))
	rep_staff_door_open = bool(cfg.get_value("p14", "rep_door", false))
	rep_reward_done = bool(cfg.get_value("p14", "rep_reward", false))
	rep_prosthetic_hook = bool(cfg.get_value("p14", "rep_hook", false))
	rep_services_done = cfg.get_value("p14", "rep_services", {})
	p14_rested = bool(cfg.get_value("p14", "rested", false))
	corpse_handled = bool(cfg.get_value("p14", "corpse_handled", false))
	corpse_method = String(cfg.get_value("p14", "corpse_method", ""))
	blood_cleaned = bool(cfg.get_value("p14", "blood_cleaned", false))
	may_debt = int(cfg.get_value("p14", "may_debt", 0))
	battle_done = bool(cfg.get_value("p14", "battle_done", false))
	ext = cfg.get_value("p14", "ext", {})
	_ext()  # 账本等新字段迁移
	ruin_floor = clampi(int(cfg.get_value("p14", "ruin_floor", 1)), 0, 3)
	ruin_stair_active = false
	ruin_hero_y = -999.0
	ruin_hero_z = 0.2
	if hero_level == 12 and ruin_root: ruin_root.visible = true
	if not (_ext()["ruin_enemies"] as Array).is_empty():
		_ruin_refresh_enemies()  # 已清敌人读档后不复活点/对象
	p14_weapon_tier = clampi(int(cfg.get_value("p14", "weapon_tier", 0)), 0, 2)
	p14_armor_tier = clampi(int(cfg.get_value("p14", "armor_tier", 0)), 0, 2)
	p14_weapon_dur = clampf(float(cfg.get_value("p14", "weapon_dur", 100.0)), 0.0, 100.0)
	p14_jobs_done = cfg.get_value("p14", "jobs_done", {})
	combat_xp_total = maxi(0, int(cfg.get_value("p14", "combat_xp", 0)))
	weapon_mastery_blade = clampf(float(cfg.get_value("p14", "mastery_blade", 28.0)), 0.0, 80.0)
	cleared_ids = cfg.get_value("p14", "cleared_ids", {})
	practice_log = cfg.get_value("p14", "practice_log", {})
	practice_day = cfg.get_value("p14", "practice_day", {})
	repeat_day = cfg.get_value("p14", "repeat_day", {})
	if battle_done and not cleared_ids.has("ST00"):
		cleared_ids["ST00"] = true  # 旧存档迁移: 街战已胜补记一次XP50, 不重发钱
		if combat_xp_total == 0: combat_xp_total = 50
	p14_hp = clampf(p14_hp, 0.0, hero_max_hp())
	wx_state = String(cfg.get_value("p14", "wx_state", "rain"))
	if wx_state not in ["clear", "cloudy", "rain"]:
		wx_state = "rain"
	wx_until = int(cfg.get_value("p14", "wx_until", p14_clock + 170))
	ground_wet = clampf(float(cfg.get_value("p14", "ground_wet", 1.0)), 0.0, 1.0)
	_wx_snap_blends()
	wx_last_clock = p14_clock
	battle_weather = wx_state
	if office_node:
		office_node.load_dict(cfg.get_value("p14", "office", {}))
	# 跳过开场，直接恢复突袭后状态
	opening = false
	opening_phase = 17
	exam_active = false
	pending_choice = ""
	act_kind = ""
	_cancel_nav()
	if bag_panel: bag_panel.visible = false
	if shop_panel: shop_panel.visible = false
	if choice_panel: choice_panel.visible = false
	story_dead = true
	hero_wounded = true
	apt_damaged = true
	_apply_damage()
	woman_frame = "woman-dead-0"
	woman_x = APT_X + 11.35
	woman_z = 0.72
	hero_custom = ""
	hero_custom_z = -999.0
	shower_water.emitting = false
	shower_steam.emitting = false
	_apply_corpse_state()
	_apply_level_visibility()
	_p14_say([["Hao", "……继续查。今晚的事还没完。"]])
	_update_p14_hud()
	return true

func _save_info_text() -> String:
	var cfg := ConfigFile.new()
	if cfg.load("user://nightingale_p14.cfg") != OK:
		return "存档：无（保存进度后可读档）"
	var clk := int(cfg.get_value("p14", "clock", 1415))
	return "存档：阶段%d  %02d:%02d  €%d" % [
		int(cfg.get_value("p14", "stage", 0)), (clk / 60) % 24, clk % 60,
		int(cfg.get_value("p14", "money", 0))]

func _refresh_load_btn() -> void:
	if load_btn:
		load_btn.visible = not pano and not battle_active and \
			FileAccess.file_exists("user://nightingale_p14.cfg")

func _load_from_button() -> void:
	# v22 明确读档：右上读档键/背包读取存档共用
	if not FileAccess.file_exists("user://nightingale_p14.cfg"):
		_p14_say([["Hao", "没有存档。先在背包里保存进度。"]])
		return
	if _p14_load():
		_p14_say([["Hao", "读档完成。%s，继续查。" % _save_info_text()]])
		_refresh_load_btn()

func _p14_setup_free() -> void:
	# 测试/演示直达突袭后自由状态
	opening = false
	story_dead = true
	hero_wounded = true
	apt_damaged = true
	_apply_damage()
	hero_level = 3
	hero_x = APT_X + 10.55
	woman_frame = "woman-dead-0"
	woman_x = APT_X + 11.35
	woman_z = 0.72
	shower_water.emitting = false
	shower_steam.emitting = false
	_apply_corpse_state()
	_update_p14_hud()

func _exam_reward(id: String) -> void:
	match id:
		"token":
			p14_inv["token"] = 1
			if clue_token_node: clue_token_node.visible = false
		"shells":
			p14_inv["shells"] = 3
			for n in clue_shell_nodes: (n as Node3D).visible = false
		"bag":
			p14_money += 45
			if apt_furn_refs.has("bag"):
				(apt_furn_refs["bag"] as Node3D).visible = false  # 搜完拿走, 不留红盒子
		"drawer":
			p14_money += 35
		"medcab":
			p14_inv["bandage"] = int(p14_inv["bandage"]) + 2
			p14_inv["painkiller"] = int(p14_inv["painkiller"]) + 1
		"fridge":
			p14_inv["raw_food"] = int(p14_inv["raw_food"]) + 1
			p14_inv["drink"] = int(p14_inv["drink"]) + 1
		"wardrobe":
			p14_money += 20
	_update_p14_hud()

func _p14_finish_dialogue() -> void:
	# 测试用：推进完当前对话并处理选择
	for i in 40:
		if not exam_active:
			break
		if _advance_open_line():
			exam_active = false
			if pending_choice != "":
				_show_choices()
			break

func _p14_act_until_done() -> void:
	for i in 400:
		if act_kind == "":
			break
		_update_action(0.05)

func _run_p14test() -> void:
	var fails := 0
	DirAccess.remove_absolute("user://nightingale_p14.cfg")
	_p14_setup_free()
	# 搜查：信物+包+药柜+冰箱（两段式真实走位）
	for id in ["token", "bag", "medcab", "fridge"]:
		_click_p13_dot(id)
		_nav_until_done()
		_click_p13_dot(id)
		_p14_act_until_done()
		_p14_finish_dialogue()
	if p14_stage != 1: fails += 1; print("FAIL stage after search ", p14_stage)
	if p14_money != 75: fails += 1; print("FAIL money ", p14_money)
	if int(p14_inv["bandage"]) != 2: fails += 1; print("FAIL bandage inv")
	# v24 处理完的橙点/重复白点消失且不可再点，未处理保留
	if not _p13_dot_done("token") or not _p13_dot_done("bag") \
			or not _p13_dot_done("medcab") or not _p13_dot_done("fridge") \
			or _p13_dot_done("drawer") or _p13_dot_done("wardrobe") \
			or _p13_dot_done("corpse") or _p13_dot_done("phone"):
		fails += 1; print("FAIL v24 p13 done flags")
	if not _apt_dot_done(5) or _apt_dot_done(7) or _apt_dot_done(11):
		fails += 1; print("FAIL v24 apt done flags after search")
	var money_no_repeat := p14_money
	_click_p13_dot("bag"); _click_p13_dot("bag")
	_click_apt_dot(5)
	if p14_money != money_no_repeat or p13_armed != "" or p13_pending != "" \
			or nav_has or armed_apt == 5:
		fails += 1; print("FAIL v24 done dot clickable money=", p14_money)
	# 包扎（背包使用，动作演出）
	_use_item("bandage")
	_p14_act_until_done()
	_p14_finish_dialogue()
	if not p14_bandaged or int(p14_inv["bandage"]) != 1:
		fails += 1; print("FAIL bandage use")
	if _hero_speed() < 1.8: fails += 1; print("FAIL speed after bandage ", _hero_speed())
	# 烹饪+进食（白点08/09两段式）
	_click_apt_dot(7); _nav_until_done(); _click_apt_dot(7)
	_p14_act_until_done(); _p14_finish_dialogue()
	if int(p14_inv["meal"]) != 1: fails += 1; print("FAIL cook")
	if not _apt_dot_done(7) or _apt_dot_done(8):
		fails += 1; print("FAIL v24 cook dot done / eat dot kept")
	_click_apt_dot(8); _nav_until_done(); _click_apt_dot(8)
	_p14_act_until_done(); _p14_finish_dialogue()
	if not p14_ate or p14_hunger < 70.0:
		fails += 1; print("FAIL eat hunger=", p14_hunger)
	if not _apt_dot_done(8):
		fails += 1; print("FAIL v24 eat dot done")
	# 电话联系+选择（直说）
	_click_p13_dot("phone"); _nav_until_done(); _click_p13_dot("phone")
	_p14_act_until_done(); _p14_finish_dialogue()
	if pending_choice != "call": fails += 1; print("FAIL call choice ", pending_choice)
	_choice_picked("call_honest")
	_p14_finish_dialogue()
	if not p14_called or p14_stage != 2 or p14_attitude != 2:
		fails += 1; print("FAIL call done stage=", p14_stage)
	if not _p13_dot_done("phone") or not _apt_dot_done(11):
		fails += 1; print("FAIL v24 phone dots done")
	_click_p13_dot("phone")
	if p13_armed != "" or p13_pending != "" or nav_has:
		fails += 1; print("FAIL v24 phone dot clickable")
	# 出门去BAR见阿May（真实走位+门廊+选择）
	_click_apt_dot(0); _nav_until_done(); _click_apt_dot(0)
	if hero_level != 0: fails += 1; print("FAIL exit apt")
	_click_dot("shop_-13.6"); _nav_until_done()
	_click_dot("shop_-13.6"); _nav_until_done()
	if hero_level != 5: fails += 1; print("FAIL bar enter level=", hero_level)
	_click_dot("bar_b01"); _nav_until_done()
	_click_dot("bar_b01")  # B01散桌见面
	_p14_finish_dialogue()
	if pending_choice != "meet": fails += 1; print("FAIL meet choice")
	_choice_picked("meet_show")
	_p14_finish_dialogue()
	if not p14_met_may or p14_stage != 3:
		fails += 1; print("FAIL meet done stage=", p14_stage)
	_click_dot("bar_exit"); _nav_until_done()
	_click_dot("bar_exit"); _nav_until_done()
	if hero_level != 0: fails += 1; print("FAIL bar exit level=", hero_level)
	# 交易：診所绷带（态度折扣€6）+修理短刀（€36）
	_click_ground_x(1.9); _nav_until_done()
	_click_dot("shop_1.9"); _nav_until_done()
	_click_dot("shop_1.9"); _nav_until_done()
	_click_dot("shop_1.9")
	_p14_finish_dialogue()
	if not shop_panel.visible: fails += 1; print("FAIL clinic shop open")
	var money_before := p14_money
	_buy("bandage", _shop_price(8))
	shop_panel.visible = false
	if p14_money != money_before - 6: fails += 1; print("FAIL clinic price money=", p14_money)
	_click_ground_x(-23.8); _nav_until_done()
	_click_dot("shop_-23.8"); _nav_until_done()
	_click_dot("shop_-23.8"); _nav_until_done()
	_click_dot("shop_-23.8")
	_p14_finish_dialogue()
	_buy("knife", _shop_price(38))
	shop_panel.visible = false
	if int(p14_inv["knife"]) != 1: fails += 1; print("FAIL knife buy")
	if p14_stage != 4: fails += 1; print("FAIL stage prepare ", p14_stage)
	# 回公寓躺床休息存档
	_click_ground_x(APT_DOOR_X); _nav_until_done()
	_click_dot("apt_door"); _nav_until_done(); _click_dot("apt_door")
	if hero_level != 3: fails += 1; print("FAIL return apt")
	# 睡前门槛：遗体未处理不能睡
	_click_apt_dot(13); _nav_until_done(); _click_apt_dot(13)
	_p14_finish_dialogue()
	if p14_done: fails += 1; print("FAIL sleep allowed with corpse")
	# 处理遗体：先查看尸体，再点出选择，找阿May收尸（€70，现金33欠账37）
	_click_p13_dot("corpse"); _nav_until_done(); _click_p13_dot("corpse")
	_p14_finish_dialogue()
	if not clues_examined.has("corpse"): fails += 1; print("FAIL corpse exam")
	_click_p13_dot("corpse"); _nav_until_done(); _click_p13_dot("corpse")
	_p14_finish_dialogue()
	if pending_choice != "corpse": fails += 1; print("FAIL corpse choice ", pending_choice)
	var money_pre_corpse := p14_money
	_choice_picked("corpse_may")
	_p14_act_until_done(); _p14_finish_dialogue()
	if not corpse_handled or corpse_method != "may":
		fails += 1; print("FAIL corpse handled ", corpse_method)
	if p14_money != 0 or may_debt != 70 - money_pre_corpse:
		fails += 1; print("FAIL corpse cost money=", p14_money, " debt=", may_debt)
	if woman.visible: fails += 1; print("FAIL corpse still visible")
	if _p13_dot_done("corpse"):
		fails += 1; print("FAIL v24 corpse dot gone before blood clean")
	# 清理血迹（可选分支）
	_click_p13_dot("corpse"); _nav_until_done(); _click_p13_dot("corpse")
	_p14_finish_dialogue()
	if pending_choice != "blood": fails += 1; print("FAIL blood choice ", pending_choice)
	_choice_picked("blood_clean")
	_p14_act_until_done(); _p14_finish_dialogue()
	if not blood_cleaned: fails += 1; print("FAIL blood cleaned")
	for d in blood_decals:
		if (d as MeshInstance3D).visible:
			fails += 1; print("FAIL blood decal visible"); break
	if not _p13_dot_done("corpse"):
		fails += 1; print("FAIL v24 corpse dot done after blood clean")
	_click_p13_dot("corpse")
	if p13_armed != "" or p13_pending != "" or nav_has or pending_choice != "":
		fails += 1; print("FAIL v24 corpse dot clickable after clean")
	_click_apt_dot(13); _nav_until_done(); _click_apt_dot(13)
	_p14_act_until_done(); _p14_finish_dialogue()
	if not p14_done or p14_stage != 5:
		fails += 1; print("FAIL sleep done stage=", p14_stage)
	if not FileAccess.file_exists("user://nightingale_p14.cfg"):
		fails += 1; print("FAIL save exists")
	# 读档恢复（v22：经读档按钮入口，状态全量准确）
	var money_saved := p14_money
	var clock_saved := p14_clock
	var knife_saved := int(p14_inv["knife"])
	if not load_btn or not load_btn.visible:
		fails += 1; print("FAIL load button visible")
	p14_money = 0; p14_stage = 0; p14_clock = 0
	p14_inv["knife"] = 0; p14_bandaged = false; hero_x = 0.0
	corpse_handled = false; corpse_method = ""; blood_cleaned = false; may_debt = 0
	_load_from_button()
	if p14_money != money_saved or p14_stage != 5 or p14_clock != clock_saved \
			or int(p14_inv["knife"]) != knife_saved or not p14_bandaged \
			or hero_level != 3 or not corpse_handled or corpse_method != "may" \
			or not blood_cleaned or may_debt != 37 or woman.visible:
		fails += 1; print("FAIL load restore money=", p14_money,
			" stage=", p14_stage, " clock=", p14_clock)
	_p14_finish_dialogue()
	# v24 读档后已处理点仍消失、未处理点仍在（节点可见性实测）
	if not _p13_dot_done("token") or not _p13_dot_done("phone") \
			or not _p13_dot_done("corpse") or _p13_dot_done("drawer") \
			or not _apt_dot_done(5) or not _apt_dot_done(7) \
			or not _apt_dot_done(8) or not _apt_dot_done(11):
		fails += 1; print("FAIL v24 done flags after load")
	hero_x = APT_X + 11.15
	_set_state(1.0)
	for pd in p13_dots:
		var vis := false
		for onode in pd["outlines"]:
			if (onode as Node3D).visible:
				vis = true
		if String(pd["id"]) in ["token", "corpse", "phone"] and vis:
			fails += 1; print("FAIL v24 done node visible ", pd["id"])
		if String(pd["id"]) == "drawer" and not vis:
			fails += 1; print("FAIL v24 pending node hidden drawer")
	DirAccess.remove_absolute("user://nightingale_p14.cfg")
	print("P14TEST ", "PASS search-bandage-cook-eat-call-meet-trade-corpse-blood-sleep-save" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit()

func _run_p14demo(delta: float) -> void:
	# 演示：搜查->包扎->烹饪进食->电话->BAR见面->交易->回家睡，截图+GIF帧
	demo_frame += 1
	var f := demo_frame * 2  # xvfb低帧率：虚拟帧加速2倍
	delta = 1.0 / 15.0
	if demo_frame == 1:
		DirAccess.remove_absolute("user://nightingale_p14.cfg")
		_p14_setup_free()
		hero_x = APT_X + 7.6
	var script := {
		10: func() -> void: _click_p13_dot("bag"),
		70: func() -> void: _click_p13_dot("bag"),
		150: func() -> void:
			p14_inv["bandage"] = 2
			_use_item("bandage"),
		260: func() -> void:
			p14_inv["raw_food"] = 1
			_click_apt_dot(7),
		340: func() -> void: _click_apt_dot(7),
		460: func() -> void: _click_apt_dot(8),
		540: func() -> void: _click_apt_dot(8),
		660: func() -> void:
			p14_stage = 1
			clues_examined["token"] = true
			_click_p13_dot("phone"),
		740: func() -> void: _click_p13_dot("phone"),
		860: func() -> void:
			_p14_finish_dialogue()
			_choice_picked("call_honest"),
		980: func() -> void:
			_p14_finish_dialogue()
			_click_apt_dot(0),
		1160: func() -> void: _click_apt_dot(0),
		1300: func() -> void: _click_dot("shop_-13.6"),
		1720: func() -> void: _click_dot("shop_-13.6"),
		1860: func() -> void: _click_dot("bar_b01"),
		2020: func() -> void: _click_dot("bar_b01"),
		2100: func() -> void:
			_p14_finish_dialogue()
			_choice_picked("meet_show"),
		2180: func() -> void:
			_p14_finish_dialogue()
			_open_shop("-13.6"),
		2320: func() -> void:
			shop_panel.visible = false
			hero_level = 0; hero_x = 1.9; hero_zoff = -3.6
			_apply_level_visibility()
			_open_shop("1.9"),
		2460: func() -> void:
			shop_panel.visible = false
			hero_level = 3; hero_x = APT_X + 13.40; hero_zoff = 0.0
			_apply_level_visibility()
			p14_stage = 4
			_click_apt_dot(13),
		2540: func() -> void: _click_apt_dot(13),
	}
	if script.has(f):
		(script[f] as Callable).call()
	if exam_active and f % 28 == 0:
		if _advance_open_line():
			exam_active = false
			if pending_choice != "":
				_show_choices()
	_update_action(delta)
	_nav_step(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(f / 30.0)
	DirAccess.make_dir_recursive_absolute("res://capture")
	if f >= 6 and f % 3 == 0:
		get_viewport().get_texture().get_image().save_png(
			"res://capture/p14frame_%04d.png" % f)
	var shots := {120: "p14-search", 220: "p14-bandage", 420: "p14-cook",
		620: "p14-eat", 820: "p14-phone", 1600: "p14-bar",
		1980: "p14-meet", 2260: "p14-shop-bar", 2400: "p14-shop-clinic",
		2640: "p14-sleep"}
	if shots.has(f):
		get_viewport().get_texture().get_image().save_png(
			"res://" + shots[f] + ".png")
	if f > 2760:
		print("P14DEMO DONE stage=", p14_stage)
		get_tree().quit()

func _run_v22demo() -> void:
	# v22 演示：存档后右上读档键+背包读取存档入口截图，再改乱状态读档恢复截图
	demo_frame += 1
	_set_state(demo_frame / 30.0)
	if demo_frame == 2:
		hero_x = APT_X + 7.6
		p14_stage = 3
		p14_money = 66
		p14_clock = 23 * 60 + 58
		p14_inv["bandage"] = 2
		p14_inv["knife"] = 1
		p14_bandaged = true
		_p14_save()
		_update_p14_hud()
		_toggle_bag()
	if demo_frame == 14:
		get_viewport().get_texture().get_image().save_png("res://v22-load-bag.png")
		bag_panel.visible = false
		# 改乱状态，证明读档真恢复
		p14_money = 0
		p14_stage = 0
		p14_clock = 600
		p14_inv["knife"] = 0
		hero_x = APT_X + 2.0
		_update_p14_hud()
	if demo_frame == 26:
		_load_from_button()
	if demo_frame == 40:
		get_viewport().get_texture().get_image().save_png("res://v22-loaded.png")
		print("V22DEMO money=", p14_money, " stage=", p14_stage,
			" clock=", _p14_clock_text(), " knife=", int(p14_inv["knife"]),
			" load_btn=", load_btn.visible)
	if demo_frame > 44:
		DirAccess.remove_absolute("user://nightingale_p14.cfg")
		get_tree().quit()

func _run_v23demo() -> void:
	# v23 演示：尸体处理选择 -> 阿May收尸后遗体移除 -> 血迹清理选择
	demo_frame += 1
	_update_action(1.0 / 15.0)
	_nav_step(1.0 / 15.0)
	_set_state(demo_frame / 30.0)
	if demo_frame == 2:
		clues_examined["corpse"] = true
		hero_x = APT_X + 10.55
		hero_dir = 1
		p14_money = 33
		p14_bandaged = true
		p14_stage = 4
		_update_p14_hud()
		_corpse_interact()
		_p14_finish_dialogue()
	if demo_frame == 14:
		get_viewport().get_texture().get_image().save_png("res://v23-corpse-choice.png")
		_choice_picked("corpse_may")
	if demo_frame == 120:
		_p14_finish_dialogue()
		get_viewport().get_texture().get_image().save_png("res://v23-corpse-gone.png")
		_corpse_interact()
		_p14_finish_dialogue()
	if demo_frame == 142:
		get_viewport().get_texture().get_image().save_png("res://v23-blood-choice.png")
		print("V23DEMO handled=", corpse_handled, " method=", corpse_method,
			" money=", p14_money, " debt=", may_debt,
			" woman_visible=", woman.visible)
	if demo_frame > 146:
		get_tree().quit()

func _run_v24demo() -> void:
	# v24 演示：同机位处理前/后对比（卧室橙点簇 + 厨房白橙点）
	demo_frame += 1
	_set_state(demo_frame / 30.0)
	if demo_frame == 2:
		hero_x = APT_X + 10.55
		hero_dir = 1
		p14_stage = 0
		p14_inv["raw_food"] = 1
		p14_inv["meal"] = 1
		p14_bandaged = true
		_update_p14_hud()
	if demo_frame == 16:
		get_viewport().get_texture().get_image().save_png(
			"res://v24-before-bedroom.png")
		# 全部处理完：搜查/线索/电话/遗体/血迹/烹饪进食
		for id in ["corpse", "token", "shells", "holes", "tv", "bag",
				"drawer", "medcab", "fridge", "wardrobe"]:
			clues_examined[id] = true
		corpse_handled = true
		corpse_method = "may"
		blood_cleaned = true
		p14_called = true
		p14_ate = true
		p14_done = true
		p14_stage = 5
		p14_inv["raw_food"] = 0
		p14_inv["meal"] = 0
		p14_inv["snack"] = 0
		_apply_corpse_state()
		_update_p14_hud()
	if demo_frame == 30:
		get_viewport().get_texture().get_image().save_png(
			"res://v24-after-bedroom.png")
		# 复位未处理，厨房机位处理前
		clues_examined.clear()
		corpse_handled = false
		corpse_method = ""
		blood_cleaned = false
		p14_called = false
		p14_ate = false
		p14_done = false
		p14_stage = 0
		p14_inv["raw_food"] = 1
		p14_inv["meal"] = 1
		_apply_corpse_state()
		_update_p14_hud()
		hero_x = APT_X + 6.28
		hero_dir = -1
	if demo_frame == 52:
		get_viewport().get_texture().get_image().save_png(
			"res://v24-before-kitchen.png")
		for id in ["corpse", "token", "shells", "holes", "tv", "bag",
				"drawer", "medcab", "fridge", "wardrobe"]:
			clues_examined[id] = true
		corpse_handled = true
		corpse_method = "may"
		blood_cleaned = true
		p14_called = true
		p14_ate = true
		p14_done = true
		p14_stage = 5
		p14_inv["raw_food"] = 0
		p14_inv["meal"] = 0
		p14_inv["snack"] = 0
		_apply_corpse_state()
		_update_p14_hud()
	if demo_frame == 66:
		get_viewport().get_texture().get_image().save_png(
			"res://v24-after-kitchen.png")
		print("V24DEMO token_done=", _p13_dot_done("token"),
			" corpse_done=", _p13_dot_done("corpse"),
			" phone_done=", _p13_dot_done("phone"),
			" apt_fridge=", _apt_dot_done(5),
			" apt_cook=", _apt_dot_done(7),
			" apt_eat=", _apt_dot_done(8),
			" apt_phone=", _apt_dot_done(11),
			" apt_bed_kept=", not _apt_dot_done(13))
	if demo_frame > 70:
		get_tree().quit()

func _run_v25demo() -> void:
	# v25 演示：安全屋白涟漪点慢闪（厨房/起居）+ 黄感叹号（卧室尸体/信物）
	# + 处理完描边消失（同机位对比）
	demo_frame += 1
	_update_action(1.0 / 30.0)
	_set_state(demo_frame / 30.0)
	if demo_frame == 2:
		hero_x = APT_X + 6.28
		hero_dir = -1
		p14_stage = 0
		p14_inv["raw_food"] = 1
		p14_inv["meal"] = 1
		p14_bandaged = true
		_update_p14_hud()
	if demo_frame == 16:
		get_viewport().get_texture().get_image().save_png(
			"res://v25-outline-kitchen.png")
		hero_x = APT_X + 10.55
		hero_dir = 1
	if demo_frame == 32:
		get_viewport().get_texture().get_image().save_png(
			"res://v25-outline-bedroom.png")
		for id in ["corpse", "token", "shells", "holes", "tv", "bag",
				"drawer", "medcab", "fridge", "wardrobe"]:
			clues_examined[id] = true
		corpse_handled = true
		corpse_method = "may"
		blood_cleaned = true
		p14_called = true
		p14_ate = true
		p14_stage = 5
		p14_inv["raw_food"] = 0
		p14_inv["meal"] = 0
		p14_inv["snack"] = 0
		_apply_corpse_state()
		_update_p14_hud()
	if demo_frame == 48:
		get_viewport().get_texture().get_image().save_png(
			"res://v25-outline-done.png")
		var vis_left := 0
		for pd in p13_dots:
			for onode in pd["outlines"]:
				if (onode as Node3D).visible:
					vis_left += 1
		print("V25DEMO orange_visible_after_done=", vis_left,
			" apt_outlines=", apt_dots.size(),
			" p13_outlines=", p13_dots.size())
	if demo_frame == 54:
		hero_x = APT_X + 13.40
		hero_dir = 1
		_apt_action(13)  # 躺床睡觉（遗体已处理状态）
	if demo_frame == 84:
		get_viewport().get_texture().get_image().save_png(
			"res://v25-sleep.png")
		print("V25SLEEP custom=", hero_custom, " pos=", hero.position,
			" visible=", hero.visible, " pixel=", hero.pixel_size)
	if demo_frame > 88:
		get_tree().quit()

# ================= P2-1 三拍战斗原型 =================
# Hao 定: 三拍规划(敌意第1/3拍可见、第2拍隐藏), 基础8招, 接触结算不用命中率,
# 每招动画+拼刀火花+喷血+打击感, 战斗音乐音效。单挑落单清道夫。
const BT_MOVES := {
	"slash": {"name": "袈裟斬", "cost": 14, "dmg": 1.0, "post": 16, "kind": "atk", "desc": "均衡斩击"},
	"low": {"name": "逆袈裟", "cost": 12, "dmg": 0.85, "post": 12, "kind": "atk", "desc": "扫腿·克闪避"},
	"thrust": {"name": "突刺", "cost": 13, "dmg": 0.9, "post": 10, "kind": "atk", "desc": "穿格挡·克反击"},
	"heavy": {"name": "破势重斬", "cost": 26, "dmg": 1.5, "post": 34, "kind": "atk", "desc": "破格挡·耗体大"},
	"guard": {"name": "格挡", "cost": 4, "dmg": 0.0, "post": 0, "kind": "def", "desc": "减伤·架势受压"},
	"dodge": {"name": "闪避", "cost": 10, "dmg": 0.0, "post": 0, "kind": "def", "desc": "避斩击·怕扫腿"},
	"counter": {"name": "反击", "cost": 12, "dmg": 0.0, "post": 0, "kind": "def", "desc": "弹反斩击回刺"},
	"breathe": {"name": "调息", "cost": -24, "dmg": 0.0, "post": 0, "kind": "def", "desc": "回体力·露破绽"},
}
const BT_ORDER := ["slash", "low", "thrust", "heavy", "guard", "dodge", "counter", "breathe"]
const BT_ARENA_X := 18.6  # 东街洗衣店前空地落单清道夫(避开25.9停泊SUV)

func _bt_weapon_stats() -> Dictionary:
	if bt_weapon == "knife":
		return {"name": "短刀", "dmg": 10.0, "cost_k": 0.6, "post_k": 0.7,
			"clash": 1.5, "counter_k": 1.6, "thrust_k": 1.35, "bleed": false}
	return {"name": "太刀", "dmg": 15.0, "cost_k": 1.0, "post_k": 1.0,
		"clash": 3.0, "counter_k": 1.0, "thrust_k": 1.0, "bleed": true}

func _build_battle() -> void:
	# 敌人精灵(战斗时才显示) + 刀光/火花/血粒子 + 伤害数字
	bt_enemy = sprite(self, ["btp-enemy-idle-0"], Vector3(BT_ARENA_X + 1.15, 1.152, 0.0),
		0.024, Color(1.46, 1.42, 1.38))  # 人物帧大包清道夫, 同战斗尺度
	bt_enemy.flip_h = true
	bt_enemy.visible = false
	bt_enemy_blob = blob(self, Vector3(BT_ARENA_X + 1.15, 0.02, 0.06), 0.95)
	bt_enemy_blob.visible = false
	_register_char_lighting(bt_enemy, Color(1.05, 1.02, 0.99), 1.0, bt_enemy_blob)  # 战斗敌人同主角光影
	bt_light = omni(self, Vector3(BT_ARENA_X, 3.2, 3.2), Color(0.85, 0.90, 1.0), 0.0, 9.0)
	bt_arc = Sprite3D.new()
	bt_arc.texture = load_tex("bt-arc-0")
	bt_arc.pixel_size = 0.012
	bt_arc.shaded = false  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
	bt_arc.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	bt_arc.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	bt_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bt_arc.layers = L_WORLD
	bt_arc.visible = false
	add_child(bt_arc)
	bt_spark_fx = _make_fx(Vector3(BT_ARENA_X, 1.2, 0.2), Color(1.0, 0.82, 0.42), 11, 0.34)  # 火星克制
	bt_blood_fx = _make_fx(Vector3(BT_ARENA_X, 1.2, 0.2), Color(0.40, 0.03, 0.05, 0.7), 36, 0.65)
	bt_dmg_label = Label3D.new()
	bt_dmg_label.font_size = 72
	bt_dmg_label.pixel_size = 0.004
	bt_dmg_label.modulate = Color(1.0, 0.45, 0.38)
	bt_dmg_label.outline_size = 12
	bt_dmg_label.outline_modulate = Color(0, 0, 0, 0.9)
	bt_dmg_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bt_dmg_label.layers = L_WORLD
	bt_dmg_label.visible = false
	add_child(bt_dmg_label)
	# 战斗音乐/音效(程序合成无版权, gen_battle_audio.py)
	bt_music = AudioStreamPlayer.new()
	bt_music.stream = _ogg("res://assets/audio/battle/battle_music.ogg", true)
	bt_music.bus = "Music"
	bt_music.volume_db = -60.0
	add_child(bt_music)
	for f in ["bt_whoosh", "bt_whoosh_heavy", "bt_dodge", "bt_clash", "bt_clash2",
			"bt_cut", "bt_cut2", "bt_guard", "bt_break", "bt_victory", "bt_defeat"]:
		var pl := AudioStreamPlayer.new()
		pl.stream = _ogg("res://assets/audio/battle/" + f + ".ogg", false)
		pl.bus = "SFX"
		pl.volume_db = -7.0
		add_child(pl)
		bt_sfx[f] = pl
	# 战斗音效包接入: 按 event_map.json 类别加载, 播放池限并发
	# MASTER registry为唯一事件表(77事件/164文件); 旧event_map仅作缺失fallback
	var reg := FileAccess.open("res://assets/audio/audio_registry.json", FileAccess.READ)
	if reg:
		var rp = JSON.parse_string(reg.get_as_text())
		if rp is Dictionary:
			for cat in rp.get("events", {}):
				var ev: Dictionary = rp["events"][cat]
				audio_event_bus[cat] = String(ev.get("bus", "SFX"))
				var streams := []
				for path in ev.get("files", []):
					var st := _ogg(String(path), bool(ev.get("loop", false)))
					if st:
						streams.append(st); master_audio_paths[String(path)] = true; master_audio_loaded = master_audio_paths.size()
				combat_sfx[cat] = streams
	if combat_sfx.is_empty():
		var em := FileAccess.open("res://assets/audio/combat/event_map.json", FileAccess.READ)
		if em:
			var parsed = JSON.parse_string(em.get_as_text())
			if parsed is Dictionary:
				for cat in parsed:
					var streams := []
					for rel in parsed[cat]:
						var st := _ogg("res://assets/audio/combat/" + String(rel).trim_prefix("audio/"), false)
						if st: streams.append(st)
					combat_sfx[cat] = streams
	for i in 14:
		var cpl := AudioStreamPlayer.new()
		cpl.bus = "SFX"
		add_child(cpl)
		combat_pool.append(cpl)
	# v28 残影池(复制当前帧, 青/橙染色淡出)
	for i in 16:
		var g := Sprite3D.new()
		g.pixel_size = 0.0145
		g.shaded = false  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
		g.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.layers = L_WORLD
		g.visible = false
		g.set_meta("life", 0.0)
		add_child(g)
		bt_ghosts.append(g)
	# v28 多重刀光池
	bt_arcs.append(bt_arc)
	for i in 5:
		var a := Sprite3D.new()
		a.texture = load_tex("bt-arc-%d" % (i % 3))
		a.pixel_size = 0.012
		a.shaded = false  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
		a.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		a.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.layers = L_WORLD
		a.visible = false
		add_child(a)
		bt_arcs.append(a)
	# v28 光条池(横贯画面的霓虹光带)
	for i in 6:
		var st := Sprite3D.new()
		st.texture = load_tex("bt-streak")
		st.pixel_size = 0.011
		st.shaded = false  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
		st.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		st.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st.layers = L_WORLD
		st.visible = false
		st.set_meta("life", 0.0)
		st.set_meta("vel", Vector3.ZERO)
		add_child(st)
		bt_streaks.append(st)
	# v28 地面霓虹光池(脚下, 湿地面反射感; 青=主角 品红=清道夫)
	for i in 2:
		var pm2 := PlaneMesh.new()
		pm2.size = Vector2(2.0, 0.85)
		var gm := StandardMaterial3D.new()
		gm.albedo_texture = load_tex("bt-glow")
		gm.albedo_color = Color(0.15, 0.75, 1.0, 0.24) if i == 0 else Color(1.0, 0.25, 0.55, 0.22)
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
		gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		pm2.material = gm
		var mi2 := MeshInstance3D.new()
		mi2.mesh = pm2
		mi2.position = Vector3(BT_ARENA_X + (-1.15 if i == 0 else 1.15), 0.03, 0.15)
		mi2.layers = L_WORLD
		mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi2.visible = false
		add_child(mi2)
		bt_pools.append(mi2)
		bt_pool_mats.append(gm)
	# v28 街道站桩敌人 + 红色描边(四向偏移红剪影, 街道与战斗都保留)
	bt_street_enemy = sprite(self, ["btp-enemy-idle-0"],
		Vector3(BT_ARENA_X + 1.15, 1.152, 0.0), 0.024, Color(1.46, 1.42, 1.38))
	bt_street_enemy.flip_h = true
	bt_street_enemy.visible = false
	_register_char_lighting(bt_street_enemy, Color(1.05, 1.02, 0.99), 1.0)  # 街道站桩敌人同主角光影
	for i in 4:
		var o := Sprite3D.new()
		o.pixel_size = 0.0145
		o.shaded = false  # 例外: 特效/UI/发光字, 非人物模型(19:23常驻规矩)
		o.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		o.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.layers = L_WORLD
		o.modulate = Color(1.0, 0.10, 0.12, 0.95)
		o.flip_h = true
		o.visible = false
		add_child(o)
		bt_enemy_outlines.append(o)
	_build_battle_ui()

func _bt_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(5)
	s.content_margin_left = 8; s.content_margin_right = 8
	s.content_margin_top = 4; s.content_margin_bottom = 4
	return s

func _build_battle_ui() -> void:
	# v28 极简 UI: 底部一条图标带(高52)不遮画面; 状态条贴顶角细条;
	# 敌意三小片悬在图标带上方中央; 已选三拍=图标带左端三小格。
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	bt_ui = Control.new()
	bt_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	bt_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bt_ui.visible = false
	layer.add_child(bt_ui)
	# 命中闪光层(最上, 不挡点击)
	bt_flash_rect = ColorRect.new()
	bt_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bt_flash_rect.color = Color(0.75, 0.92, 1.0, 0.0)
	bt_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bt_ui.add_child(bt_flash_rect)
	# 双方状态细条: 生命/架势/体力 贴左右上角
	for side in 2:
		var x0 := 10.0 if side == 0 else VIEW.x - 160.0
		var nm := Label.new()
		nm.text = "Hao" if side == 0 else "清道夫"
		nm.position = Vector2(x0, 26)
		nm.add_theme_font_size_override("font_size", 11)
		nm.add_theme_color_override("font_color",
			Color(0.55, 0.90, 1.0) if side == 0 else Color(1.0, 0.55, 0.70))
		nm.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		nm.add_theme_constant_override("outline_size", 5)
		bt_ui.add_child(nm)
		var cols := [Color(0.90, 0.25, 0.30), Color(0.25, 0.90, 0.95), Color(0.98, 0.80, 0.30)]
		for r in 3:
			var bg := ColorRect.new()
			bg.position = Vector2(x0, 42 + r * 7)
			bg.size = Vector2(150, 4)
			bg.color = Color(0, 0, 0, 0.55)
			bt_ui.add_child(bg)
			var fg := ColorRect.new()
			fg.position = bg.position
			fg.size = Vector2(150, 4)
			fg.color = cols[r]
			bt_ui.add_child(fg)
			bt_bars.append(fg)
	bt_log = Label.new()
	bt_log.position = Vector2(VIEW.x / 2.0 - 230, 28)
	bt_log.size = Vector2(460, 20)
	bt_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bt_log.add_theme_font_size_override("font_size", 13)
	bt_log.add_theme_color_override("font_color", Color(1.0, 0.94, 0.82))
	bt_log.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	bt_log.add_theme_constant_override("outline_size", 6)
	bt_ui.add_child(bt_log)
	# 敌意三小片(图标带上方中央, 半透明小片)
	bt_intent = Label.new()
	bt_intent.visible = false
	bt_ui.add_child(bt_intent)
	for i in 3:
		var chip := Label.new()
		chip.position = Vector2(VIEW.x / 2.0 - 108 + i * 74, VIEW.y - 78)
		chip.size = Vector2(68, 18)
		chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip.add_theme_font_size_override("font_size", 11)
		chip.add_theme_color_override("font_color", Color(1.0, 0.70, 0.60))
		chip.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
		chip.add_theme_constant_override("outline_size", 6)
		bt_ui.add_child(chip)
		bt_intent_chips.append(chip)
	# 一行小提示(敌意片上方, 极淡)
	bt_hint = Label.new()
	bt_hint.position = Vector2(54, VIEW.y - 96)
	bt_hint.size = Vector2(VIEW.x - 108, 16)
	bt_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bt_hint.add_theme_font_size_override("font_size", 10)
	bt_hint.add_theme_color_override("font_color", Color(0.80, 0.88, 0.98, 0.75))
	bt_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	bt_hint.add_theme_constant_override("outline_size", 5)
	bt_ui.add_child(bt_hint)
	# 底部图标带
	bt_panel = PanelContainer.new()
	bt_panel.position = Vector2(0, VIEW.y - 54)
	bt_panel.size = Vector2(VIEW.x, 54)
	bt_panel.add_theme_stylebox_override("panel",
		_bt_style(Color(0.01, 0.02, 0.05, 0.62), Color(0.20, 0.75, 0.95, 0.35)))
	bt_ui.add_child(bt_panel)
	var root := HBoxContainer.new()
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 6)
	bt_panel.add_child(root)
	# 已选三拍小格(点撤销到该拍)
	for i in 3:
		var b := Button.new()
		b.custom_minimum_size = Vector2(34, 42)
		b.text = "·"
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_stylebox_override("normal",
			_bt_style(Color(0.05, 0.10, 0.16, 0.75), Color(0.25, 0.85, 0.95, 0.55)))
		b.pressed.connect(_bt_slot_clicked.bind(i))
		root.add_child(b)
		bt_slot_btns.append(b)
	var sep := VSeparator.new()
	root.add_child(sep)
	# 8 招图标: 单字+耗体小字, 攻=青边 防=灰蓝边
	var glyph := {"slash": "斬", "low": "逆", "thrust": "刺", "heavy": "破",
		"guard": "守", "dodge": "闪", "counter": "反", "breathe": "息"}
	for id in BT_ORDER:
		var m: Dictionary = BT_MOVES[id]
		var b := Button.new()
		b.custom_minimum_size = Vector2(46, 42)
		b.text = "%s\n%d" % [glyph[id], int(m["cost"])]
		b.tooltip_text = "%s · %s" % [m["name"], m["desc"]]
		b.add_theme_font_size_override("font_size", 14)
		var edge := Color(0.20, 0.85, 1.0, 0.80) if m["kind"] == "atk" \
			else Color(0.55, 0.65, 0.85, 0.55)
		b.add_theme_stylebox_override("normal",
			_bt_style(Color(0.03, 0.06, 0.11, 0.72), edge))
		b.add_theme_stylebox_override("hover",
			_bt_style(Color(0.08, 0.16, 0.24, 0.85), edge))
		b.add_theme_stylebox_override("disabled",
			_bt_style(Color(0.02, 0.03, 0.05, 0.45), Color(0.3, 0.35, 0.45, 0.3)))
		b.pressed.connect(_bt_pick_move.bind(id))
		root.add_child(b)
		bt_move_btns[id] = b
	var sep2 := VSeparator.new()
	root.add_child(sep2)
	bt_weapon_btn = Button.new()
	bt_weapon_btn.custom_minimum_size = Vector2(52, 42)
	bt_weapon_btn.text = "太刀"
	bt_weapon_btn.add_theme_font_size_override("font_size", 12)
	bt_weapon_btn.pressed.connect(_bt_toggle_weapon)
	root.add_child(bt_weapon_btn)
	bt_start_btn = Button.new()
	bt_start_btn.custom_minimum_size = Vector2(64, 42)
	bt_start_btn.text = "交锋"
	bt_start_btn.add_theme_font_size_override("font_size", 15)
	bt_start_btn.add_theme_stylebox_override("normal",
		_bt_style(Color(0.30, 0.05, 0.14, 0.85), Color(1.0, 0.30, 0.60, 0.9)))
	bt_start_btn.pressed.connect(_bt_start_round)
	root.add_child(bt_start_btn)

func _bt_play_sfx(name: String, vol := -7.0, pitch := 1.0) -> void:
	if not audio_unlocked:
		return
	var pl := bt_sfx.get(name) as AudioStreamPlayer
	if pl:
		pl.volume_db = vol
		pl.pitch_scale = pitch
		pl.play()

func _combat_sfx(cat: String, vol := -10.0) -> void:
	# 类别内随机不紧接重复, pitch 0.96-1.04; vol 已含 SFX 约-4dB 基础, 不盖音乐/对话
	combat_played[cat] = int(combat_played.get(cat, 0)) + 1
	if not audio_unlocked:
		return
	var streams: Array = combat_sfx.get(cat, [])
	if streams.is_empty() or combat_pool.is_empty():
		return
	var idx := randi() % streams.size()
	if streams.size() > 1 and idx == int(combat_last.get(cat, -1)):
		idx = (idx + 1) % streams.size()
	combat_last[cat] = idx
	var pl := combat_pool[combat_pool_i % combat_pool.size()] as AudioStreamPlayer
	combat_pool_i += 1
	pl.stream = streams[idx]
	pl.bus = String(audio_event_bus.get(cat, "SFX"))
	pl.volume_db = vol
	pl.pitch_scale = randf_range(0.96, 1.04)
	pl.play()

func _bt_enemy_plan() -> Array:
	var plan: Array = []
	var stam := bt_stam_e
	for i in 3:
		var pool := ["slash", "slash", "slash", "thrust", "thrust",
			"guard", "guard", "dodge", "dodge", "counter"]
		if stam >= 26 and bt_post_e > 35:
			pool.append("heavy")
		if bt_post_e < 38 or stam < 30:
			pool += ["guard", "breathe", "dodge"]
		if bt_hp_e < 30:
			pool += ["heavy", "slash", "counter"]
		var mv := String(pool[rng.randi_range(0, pool.size() - 1)])
		if mv == "breathe" and plan.has("breathe"):
			mv = "guard"
		plan.append(mv)
		stam = clampf(stam - float(BT_MOVES[mv]["cost"]), 0, 100)
	return plan

func _toggle_battle_test(sc: String) -> void:
	if battle_active:
		if battle_test_mode:
			_leave_battle()  # 开发测试模式才可直接退出(不结算/恢复战前)
			return
		# P2-FIX 剧情战斗退出按钮走正式撤退流程, 不绕过 no_escape/交锋中限制
		if group_battle and group_battle.result != "":
			_leave_battle()  # 已判定胜负/撤退: 点击离开结算
			return
		if group_battle:
			group_battle.try_escape()
			if group_battle.result == "escape":
				_leave_battle()
			# 无法撤离/交锋中: try_escape 已给提示, 留在战斗
		return
	_unlock_audio()
	battle_test_mode = true
	battle_test_saved = {"hp": p14_hp, "money": p14_money,
		"clock": p14_clock, "done": battle_done}
	p14_hp = hero_max_hp()
	opening = false
	exam_active = false
	act_kind = ""
	if dlg_panel: dlg_panel.visible = false
	if choice_panel: choice_panel.visible = false
	_start_group_battle(sc)

func _explore_stam_cap() -> float:
	# 探索体力=战斗体力上限(V1.1): 睡饱(疲倦8)=100, 疲倦越高上限越低;
	# 红牛/咖啡/进食临时抬上限, 鼓励开战前休息进食
	return clampf(clampf(108.0 - p14_fatigue, 35.0, 100.0) + p14_stam_boost, 35.0, 125.0)

func _start_battle() -> void:
	_start_group_battle("1v1")

func _start_office_encounter(spec: Dictionary) -> void:
	# C2固定遭遇入口: 原地开打, 成员/奖励/返回位由office遭遇表给
	bt_return = {"guard_id": String(spec["id"]), "floor": int(spec["floor"]),
		"x": OFF_X + float(spec["arena"]) - float(spec["dir"]) * 1.8,
		"xp": int(spec["xp"]), "cash": int(spec["cash"]),
		"dir": int(spec["dir"]), "patrol": cleared_ids.has(String(spec["id"]))}
	_start_group_battle("encounter", "", false,
		OFF_X + float(spec["arena"]), OFF_FLOOR_Y[int(spec["floor"])],
		"office", spec["members"])

func _start_group_battle(sc: String, w := "", boss := false,
		arena_x := BT_ARENA_X, arena_y := 0.0, context := "street",
		members: Array = []) -> void:
	# P2 入口（剧情默认1V1；单对多1V2/1V3；多对多暂停，队友不参战）
	# P2-2: context=office 时在办公楼当前楼层原地开打, 战后回原位
	if not members.is_empty() and group_battle:
		var any_valid := false
		for mid in members:
			if group_battle.ENEMY_PROFILES.has(String(mid)):
				any_valid = true
		if not any_valid:
			push_error("battle entry: 敌人ID全部未知 %s, 拒绝开战" % str(members))
			return  # 调用方保证至少一有效; 全未知入口拒绝不进战斗
	battle_active = true
	bt_settled = false
	_hide_interact_dots()  # 战斗全程不显街道白点/橙点, 战后_set_state按原规则恢复
	bt_phase = "group"
	bt_result = ""
	bt_context = context
	bt_arena_x = arena_x
	bt_arena_y = arena_y
	_cancel_nav()
	if context == "office":
		hero_level = 4
		indoor_factor = 1.0
	elif context == "clinic":
		hero_level = 6
		indoor_factor = 1.0
	elif context == "ruin":
		hero_level = 12
		indoor_factor = 1.0
	elif context == "quest":
		hero_level = 0
		indoor_factor = 0.0
	else:
		hero_level = 0
		indoor_factor = 0.0
	hero_zoff = 0.0
	hero_floor = arena_y
	cam_floor = arena_y
	_apply_level_visibility()
	if status_label: status_label.visible = false
	if objective_label: objective_label.visible = false
	hero_x = arena_x
	hero_dir = 1
	hero_custom = "btp-hero-idle-0"
	hero_custom_z = 0.0
	hero_custom_y = 0.152  # btp脚底锚点
	if hero: hero.visible = false
	bt_enemy.visible = false
	bt_enemy_blob.visible = false
	if bt_ui: bt_ui.visible = false
	if bt_light: bt_light.light_energy = 0.0  # 不无故打白光，靠店铺侧光/轮廓光
	if caption_label: caption_label.visible = false
	if clue_hint_label: clue_hint_label.visible = false
	battle_cam_x = bt_arena_x
	battle_cam_z = CAM_Z
	if dlg_panel: dlg_panel.visible = false
	if bag_panel: bag_panel.visible = false
	if shop_panel: shop_panel.visible = false
	if skip_btn: skip_btn.visible = false
	if bag_btn: bag_btn.visible = false
	if load_btn: load_btn.visible = false
	if dlg_hint: dlg_hint.visible = false
	if zone_label: zone_label.visible = false
	if battle_test_btn:
		battle_test_btn.text = "退出战斗(测试)" if battle_test_mode else "撤退"
		battle_test_btn.visible = true
		# 战斗中避让左上玩家血条: 移到两血条中间下方小钮
		battle_test_btn.position = Vector2(344, 36)
		battle_test_btn.size = Vector2(80, 22)
		battle_test_btn.add_theme_font_size_override("font_size", 12)
	for sb in battle_test_btns:
		(sb as Button).visible = false
	if battle_test_menu: battle_test_menu.visible = false
	zoom_target = 1.0  # 推近靠摄影机位移（真实视差），不靠FOV裁切
	var stam := _explore_stam_cap()  # 开战体力=上限, 体力即攻击力
	group_battle.arena_x = bt_arena_x
	group_battle.arena_y = bt_arena_y
	group_battle.arena_indoor = context in ["office", "clinic", "ruin"]
	# 入战继承世界天气与地面湿润度(干路面不自动变雨夜湿地);
	# 显式指定天气为验收覆盖, 雨=湿透, 晴/阴保留当前湿润度(雨后未干)
	var bw := wx_state if w == "" else w
	var bwet := ground_wet
	if w == "rain":
		bwet = maxf(ground_wet, 0.92)
	bt_encounter_id = "" if battle_test_mode else (String(bt_return.get("guard_id", "guard")) if context == "office" else ("clinic_quest" if context == "clinic" else ("ruin_" + String(bt_return.get("ruin_id", "")) if context == "ruin" else ("quest_" + String(bt_return.get("quest_id", "")) if context == "quest" else "ST00"))))
	group_battle.start(sc, p14_hp, stam, bw, boss, bwet, hero_max_hp(), weapon_mastery_blade, hero_damage_mult(), hero_lv(), members)
	# 成长曲线: 当前武器/防具档位真实注入战斗(docs/12)
	group_battle.player()["weapon"] = GEAR_WEAPON_KEYS[p14_weapon_tier]
	group_battle.player()["armor_mult"] = GEAR_ARMOR_MULT[p14_armor_tier]
	group_battle.player()["weapon_dur"] = p14_weapon_dur  # 耐久带入战斗, 磨损真实结算
	if not battle_test_mode:
		p14_stam_boost = 0.0  # 临时上限加成已用于本场
	# 伤势接口: 肩伤/肋骨挫伤=臂伤(快攻/重攻变慢耗体力增), 包扎后减轻; 腿伤暂无来源留0
	if hero_wounded:
		group_battle.player()["inj_arm"] = 0.25 if p14_bandaged else 0.5
	if audio_unlocked and bt_music:
		bt_music.volume_db = -60.0  # 由 _update_audio_mix 淡入
		bt_music.play()
	_update_p14_hud()

func _settle_battle(res: String) -> void:
	# P2-FIX 统一结算(只一次): 血量真实继承/撤退带伤/战败濒死恢复/奖励扣钱/时钟/存档
	# 濒死恢复规则(2026-12-24 定, docs/09): 战败以生命上限12%(12点)濒死醒来,
	# 扣最多€20, 时钟推进; 不回滚战前血量, 不重复结算。胜利/撤退保留战斗结束时血量。
	if bt_settled or battle_test_mode or res == "":
		return
	bt_settled = true
	bt_phase = "end"
	bt_result = res
	var pu: Dictionary = group_battle.player() if group_battle else {}
	var battle_hp := float(pu["hp"]) if not pu.is_empty() else p14_hp
	# 战后剩余体力带回探索: 体力越低疲倦越高(打太狠回家走不动)
	if not pu.is_empty():
		p14_fatigue = clampf(108.0 - minf(float(pu["stam"]), 100.0), 0.0, 100.0)
		p14_weapon_dur = clampf(float(pu.get("weapon_dur", p14_weapon_dur)), 0.0, 100.0)  # 战后磨损带回
	if res == "lose":
		p14_fatigue = maxf(p14_fatigue, 85.0)
		p14_hp = hero_max_hp() * 0.12  # 濒死恢复: 12%新上限, 与战前血量无关
		p14_money -= mini(p14_money, 20)
	else:
		p14_hp = clampf(battle_hp, 1.0, hero_max_hp())  # 胜利/撤退: 带伤保留
	if bt_context == "clinic":
		p14_clock += 10 if res == "escape" else 20
	elif bt_context == "office":
		if res == "win":
			var gid := String(bt_return.get("guard_id", ""))
			var already := cleared_ids.has(gid)
			var cash := int(bt_return.get("cash", 0))
			if already:  # 巡逻收益递减: 每日第1次半额/第2次四分之一/超额0
				var rn := int(repeat_day.get(int(p14_clock / 1440), 0))
				cash = cash / 2 if rn == 0 else (cash / 4 if rn == 1 else 0)
			p14_money += cash
			for g in office_guards:
				if String(g["id"]) == gid:
					g["defeated"] = true
			# 胜利开对应门禁(不重建门): B02员工通道/F01隔离/F02消毒
			var gate_for := {"B02": "b1_staff", "F01": "f1_iso", "F02": "f2_decon"}
			if gate_for.has(gid) and office_node:
				office_node.gates[String(gate_for[gid])]["open"] = true
				office_node._apply_gates()
			if office_node: office_node.refresh_encounters()
		p14_clock += 10 if res == "escape" else 20
	else:
		if res == "win" and not battle_done:
			battle_done = true
			p14_money += 45
			p14_inv["shells"] = int(p14_inv["shells"]) + 2
		p14_clock += 10 if res == "escape" else 25
	if bt_context in ["ruin", "quest"]:
		_ext_settle_battle(res)
		p14_clock += 10 if res == "escape" else 20
	var xp_rw := 50 if bt_encounter_id == "ST00" else (int(bt_return.get("xp", 60)) if bt_context in ["office", "ruin", "quest"] else 40)
	var gr := _apply_battle_growth(res, bt_encounter_id, xp_rw, int(group_battle.valid_actions) if group_battle else 0)
	if int(gr["xp"]) > 0 or float(gr["mastery"]) > 0.0:
		_p14_say([["Hao", "+%d XP%s  刀熟练+%d（Lv%d）" % [int(gr["xp"]), " 升级！" if int(gr["levelup"]) > 0 else "", int(float(gr["mastery"])), hero_lv()]]])
	_p14_save()
	_update_p14_hud()

func _end_battle(win: bool) -> void:
	_settle_battle("win" if win else "lose")

func _leave_battle() -> void:
	if group_battle and group_battle.result in ["win", "lose", "escape"]:
		_settle_battle(group_battle.result)  # 含撤退带伤结算, bt_settled 防重复
	battle_active = false
	bt_phase = ""
	if battle_test_btn:  # 恢复左上测试入口(战斗中避让血条移走过)
		battle_test_btn.position = Vector2(10, 8)
		battle_test_btn.size = Vector2(52, 26)
		battle_test_btn.add_theme_font_size_override("font_size", 13)
	if group_battle: group_battle.stop()
	if bt_ui: bt_ui.visible = false
	bt_enemy.visible = false
	bt_enemy_blob.visible = false
	bt_arc.visible = false
	for pool in bt_pools:
		(pool as MeshInstance3D).visible = false
	if bt_light: bt_light.light_energy = 0.0
	bt_dmg_label.visible = false
	hero_custom = ""
	hero_custom_z = -999.0
	if bt_context in ["ruin", "quest"] and not bt_return.is_empty():
		_ext_leave_battle()
	elif bt_context == "clinic" and not bt_return.is_empty():
		# 战后恢复正常店铺状态, 保留剧情后果(支线结算)
		hero_level = 6
		hero_x = CLINIC_X + 5.2
		hero_clinic_z = 0.95
		hero_floor = 0.0
		cam_floor = 0.0
		indoor_factor = 1.0
		if bool(bt_return.get("clinic_quest", false)):
			var res2: String = group_battle.result if group_battle else ""
			_clinic_settle_quest("fight_win" if res2 == "win"
				else "fight_lose")
	elif bt_context == "office" and not bt_return.is_empty():
		# 回办公楼原楼层原位; 撤退则退开守卫并给冷却防立刻再触发
		var escaped: bool = group_battle != null and group_battle.result == "escape"
		var lost_b: bool = group_battle != null and group_battle.result == "lose"
		hero_level = 4
		office_floor = int(bt_return.get("floor", 0))
		hero_x = float(bt_return.get("x", OFF_X + 2.0))
		if escaped:
			hero_x = clampf(hero_x - float(bt_return.get("dir", 1)) * 3.2,
				OFF_X + 0.8, OFF_X + OFF_W - 0.8)
			if office_node: office_node.enc_cool = 5.0  # 撤退冷却防立刻再触发
		if lost_b:  # 战败被拖到车库侧门边醒来(不传送回家)
			office_floor = 0
			hero_x = OFF_X + 2.2
		hero_floor = _floor_y()
		cam_floor = hero_floor
		indoor_factor = 1.0
	else:
		hero_level = 0
		hero_x = BT_ARENA_X - 1.6
		hero_floor = 0.0
		cam_floor = 0.0
	bt_context = "street"
	bt_return = {}
	bt_arena_x = BT_ARENA_X
	bt_arena_y = 0.0
	if hero: hero.visible = true
	_apply_level_visibility()
	if bt_music and bt_music.playing:
		bt_music.stop()
	zoom_target = 1.0
	for pc in parked_cars:
		(pc as Node3D).visible = true
	if caption_label: caption_label.visible = true
	if zone_label: zone_label.visible = true
	if battle_test_mode and not battle_test_saved.is_empty():
		p14_hp = float(battle_test_saved["hp"])
		p14_money = int(battle_test_saved["money"])
		p14_clock = int(battle_test_saved["clock"])
		battle_done = bool(battle_test_saved["done"])
	var _was_test := battle_test_mode
	battle_test_mode = false
	battle_test_saved = {}
	if not _was_test: _p14_save()  # 最终位置与成长同事务落盘(C1)
	if battle_test_btn:
		battle_test_btn.text = "测试"
		battle_test_btn.visible = not pano
	for sb in battle_test_btns:
		(sb as Button).visible = true
	if battle_test_menu: battle_test_menu.visible = false
	_update_p14_hud()

func _bt_toggle_weapon() -> void:
	if bt_phase != "plan" or not bt_plan.is_empty():
		return
	if bt_weapon == "katana":
		if int(p14_inv["knife"]) < 1:
			bt_hint.text = "没有短刀——修理店有售（太刀重斩出血，短刀快、反击狠）。"
			return
		bt_weapon = "knife"
	else:
		bt_weapon = "katana"
	_bt_refresh_ui()

func _bt_projected_stam() -> float:
	var ws := _bt_weapon_stats()
	var s := bt_stam_p
	for mv in bt_plan:
		s = clampf(s - float(BT_MOVES[mv]["cost"]) * float(ws["cost_k"]), 0, 100)
	return s

func _bt_pick_move(id: String) -> void:
	if bt_phase != "plan" or bt_plan.size() >= 3:
		return
	var ws := _bt_weapon_stats()
	var cost := float(BT_MOVES[id]["cost"]) * float(ws["cost_k"])
	if cost > 0 and _bt_projected_stam() < cost:
		bt_hint.text = "体力不够排这一招——先调息，或换短刀（耗体六成）。"
		return
	bt_plan.append(id)
	bt_hint.text = "%s · %s" % [BT_MOVES[id]["name"], BT_MOVES[id]["desc"]]
	_bt_refresh_ui()

func _bt_slot_clicked(i: int) -> void:
	if bt_phase != "plan":
		return
	while bt_plan.size() > i:
		bt_plan.pop_back()
	_bt_refresh_ui()

func _bt_refresh_ui() -> void:
	if not bt_ui:
		return
	var ws := _bt_weapon_stats()
	var glyph := {"slash": "斬", "low": "逆", "thrust": "刺", "heavy": "破",
		"guard": "守", "dodge": "闪", "counter": "反", "breathe": "息"}
	for i in 3:
		var chip := bt_intent_chips[i] as Label
		chip.visible = bt_phase == "plan"
		chip.text = "？？？" if i == 1 else String(BT_MOVES[bt_enemy_plan[i]]["name"])
		var b := bt_slot_btns[i] as Button
		b.text = String(glyph[bt_plan[i]]) if i < bt_plan.size() else "·"
	bt_weapon_btn.text = String(ws["name"])
	bt_start_btn.disabled = bt_plan.size() < 3 or bt_phase != "plan"
	for id in BT_ORDER:
		var b := bt_move_btns[id] as Button
		var cost := float(BT_MOVES[id]["cost"]) * float(ws["cost_k"])
		b.disabled = bt_phase != "plan" or bt_plan.size() >= 3 \
			or (cost > 0 and _bt_projected_stam() < cost)
	var vals := [p14_hp / 100.0, bt_post_p / 100.0, bt_stam_p / 100.0,
		bt_hp_e / 95.0, bt_post_e / 100.0, bt_stam_e / 100.0]
	for i in 6:
		(bt_bars[i] as ColorRect).size.x = 150.0 * clampf(vals[i], 0.0, 1.0)

# 接触结算: 返回事件字典并直接改状态。无命中率, 结果由招式配对+武器决定。
func _bt_resolve(pm: String, em: String) -> Dictionary:
	var ws := _bt_weapon_stats()
	var ev := {"p_pose": pm, "e_pose": em, "fx": "", "dmg_p": 0.0, "dmg_e": 0.0,
		"text": "", "sfx": "", "shake": 0.0}
	if bt_stagger_p:
		pm = "stagger"; ev["p_pose"] = "stagger"
	if bt_stagger_e:
		em = "stagger"; ev["e_pose"] = "stagger"
	# 体力消耗
	bt_stam_p = clampf(bt_stam_p - float(BT_MOVES.get(pm, {"cost": 0})["cost"]) * float(ws["cost_k"]), 0, 100)
	bt_stam_e = clampf(bt_stam_e - float(BT_MOVES.get(em, {"cost": 0})["cost"]), 0, 100)
	var p_atk := String(BT_MOVES.get(pm, {"kind": "def"})["kind"]) == "atk"
	var e_atk := String(BT_MOVES.get(em, {"kind": "def"})["kind"]) == "atk"
	var p_dmg := float(ws["dmg"]) * float(BT_MOVES.get(pm, {"dmg": 0})["dmg"])
	if pm == "thrust":
		p_dmg *= float(ws["thrust_k"])
	var e_dmg := 11.0 * float(BT_MOVES.get(em, {"dmg": 0})["dmg"])
	var p_post := float(BT_MOVES.get(pm, {"post": 0})["post"]) * float(ws["post_k"])
	var e_post := float(BT_MOVES.get(em, {"post": 0})["post"]) * 1.15  # 电击棍压架势
	if pm == "stagger" and e_atk:
		ev["dmg_p"] = e_dmg * 1.8; ev["fx"] = "blood_p"; ev["sfx"] = "bt_cut"
		ev["text"] = "架势崩溃——清道夫重击得手！"
		bt_stagger_p = false; bt_post_p = 55.0
	elif em == "stagger" and p_atk:
		ev["dmg_e"] = p_dmg * 1.8; ev["fx"] = "blood_e"; ev["sfx"] = "bt_cut"
		ev["text"] = "破势追击——这一刀砍实了！"
		if bool(ws["bleed"]): bt_bleed_e = mini(bt_bleed_e + 1, 3)
		bt_stagger_e = false; bt_post_e = 55.0
	elif p_atk and e_atk:
		# 拼刀: 武器拼刀值+招式重量决定谁压过谁
		var p_pow := float(ws["clash"]) + (1.6 if pm == "heavy" else 0.0)
		var e_pow := 2.5 + (1.6 if em == "heavy" else 0.0)
		ev["fx"] = "spark"; ev["sfx"] = "bt_clash"; ev["shake"] = 0.5
		if p_pow > e_pow + 0.4:
			ev["dmg_e"] = p_dmg * 0.55; bt_post_e -= p_post * 0.9
			ev["text"] = "拼刀压过——火花里刀锋切进他肩头！"
			ev["fx"] = "spark_blood_e"
		elif e_pow > p_pow + 0.4:
			ev["dmg_p"] = e_dmg * 0.55; bt_post_p -= e_post * 0.9
			ev["text"] = "拼刀被压——电击棍擦过肋骨，半边身子发麻！"
			ev["fx"] = "spark_blood_p"
		else:
			bt_post_p -= e_post * 0.55; bt_post_e -= p_post * 0.55
			ev["text"] = "铛！双刃相撞，火花四溅，谁也没退！"
	elif p_atk and not e_atk:
		match em:
			"guard":
				if pm == "heavy":
					ev["dmg_e"] = p_dmg * 0.45; bt_post_e -= p_post * 1.5
					ev["fx"] = "spark"; ev["sfx"] = "bt_break"; ev["shake"] = 0.8
					ev["text"] = "重斬砸开格挡——他架势要崩了！"
				elif pm == "thrust":
					ev["dmg_e"] = p_dmg * 0.6; bt_post_e -= p_post * 0.8
					ev["fx"] = "blood_e"; ev["sfx"] = "bt_cut"
					ev["text"] = "突刺穿过格挡缝隙，刺中！"
				else:
					ev["dmg_e"] = p_dmg * 0.12; bt_post_e -= p_post
					ev["fx"] = "spark"; ev["sfx"] = "bt_guard"
					ev["text"] = "被格挡——架势被压。"
			"dodge":
				if pm == "low":
					ev["dmg_e"] = p_dmg; ev["fx"] = "blood_e"; ev["sfx"] = "bt_cut"
					ev["text"] = "逆袈裟扫腿——他闪身正撞上刀锋！"
					if bool(ws["bleed"]): bt_bleed_e = mini(bt_bleed_e + 1, 3)
				else:
					ev["fx"] = "miss_e"; ev["sfx"] = "bt_whoosh"
					ev["text"] = "他侧身闪开，刀锋只切到空气。"
					bt_post_p -= 6.0
			"counter":
				if pm == "thrust":
					ev["dmg_e"] = p_dmg; ev["fx"] = "blood_e"; ev["sfx"] = "bt_cut"
					ev["text"] = "突刺不吃弹反——正中他胸口！"
				else:
					ev["dmg_p"] = 10.0 * 0.9; bt_post_p -= 18.0
					ev["fx"] = "spark_blood_p"; ev["sfx"] = "bt_clash2"
					ev["text"] = "被弹反！电击棍顺势抽回你身上！"
			"breathe":
				ev["dmg_e"] = p_dmg; ev["fx"] = "blood_e"; ev["sfx"] = "bt_cut"
				ev["text"] = "他调息露了破绽——一刀砍实！"
				if bool(ws["bleed"]): bt_bleed_e = mini(bt_bleed_e + 1, 3)
			_:
				ev["dmg_e"] = p_dmg; ev["fx"] = "blood_e"; ev["sfx"] = "bt_cut"
				ev["text"] = "命中！"
	elif e_atk and not p_atk:
		match pm:
			"guard":
				if em == "heavy":
					ev["dmg_p"] = e_dmg * 0.45; bt_post_p -= e_post * 1.5
					ev["fx"] = "spark"; ev["sfx"] = "bt_break"; ev["shake"] = 0.8
					ev["text"] = "重击砸开你的格挡——架势要崩！"
				elif em == "thrust":
					ev["dmg_p"] = e_dmg * 0.6; bt_post_p -= e_post * 0.8
					ev["fx"] = "blood_p"; ev["sfx"] = "bt_cut2"
					ev["text"] = "电击棍穿过格挡，捅中你！"
				else:
					ev["dmg_p"] = e_dmg * 0.12; bt_post_p -= e_post
					ev["fx"] = "spark"; ev["sfx"] = "bt_guard"
					ev["text"] = "格挡住——手臂被震得发麻。"
			"dodge":
				if em == "low":
					ev["dmg_p"] = e_dmg; ev["fx"] = "blood_p"; ev["sfx"] = "bt_cut2"
					ev["text"] = "扫腿正中——闪避被克！"
					bt_bleed_p = mini(bt_bleed_p + 1, 3)
				else:
					ev["fx"] = "miss_p"; ev["sfx"] = "bt_dodge"
					ev["text"] = "闪开！棍风擦过耳边，他收势不及。"
					bt_post_e -= 8.0
			"counter":
				if em == "thrust":
					ev["dmg_p"] = e_dmg; ev["fx"] = "blood_p"; ev["sfx"] = "bt_cut2"
					ev["text"] = "突刺不吃弹反——你被捅中！"
				else:
					ev["dmg_e"] = 12.0 * float(ws["counter_k"])
					bt_post_e -= 20.0
					ev["fx"] = "spark_blood_e"; ev["sfx"] = "bt_clash2"
					ev["text"] = "弹反成功——回刺入肉！"
					if bool(ws["bleed"]): bt_bleed_e = mini(bt_bleed_e + 1, 3)
			"breathe":
				ev["dmg_p"] = e_dmg; ev["fx"] = "blood_p"; ev["sfx"] = "bt_cut2"
				ev["text"] = "调息被抓——电击棍砸实！"
				bt_bleed_p = mini(bt_bleed_p + 1, 3)
			_:
				ev["dmg_p"] = e_dmg; ev["fx"] = "blood_p"; ev["sfx"] = "bt_cut2"
				ev["text"] = "中招！"
	else:
		ev["text"] = "两人对峙，呼吸声压过雨声。"
		ev["sfx"] = ""
	# 架势崩溃判定
	if bt_post_p <= 0 and not bt_stagger_p:
		bt_stagger_p = true; bt_post_p = 0.0
		ev["text"] += " 你的架势崩了！"
	if bt_post_e <= 0 and not bt_stagger_e:
		bt_stagger_e = true; bt_post_e = 0.0
		ev["text"] += " 他架势崩了——下一拍追击！"
	bt_post_p = clampf(bt_post_p, 0, 100)
	bt_post_e = clampf(bt_post_e, 0, 100)
	p14_hp = clampf(p14_hp - float(ev["dmg_p"]), 0, 100)
	bt_hp_e = clampf(bt_hp_e - float(ev["dmg_e"]), 0, 95)
	return ev

func _bt_start_round() -> void:
	if bt_phase != "plan" or bt_plan.size() < 3:
		return
	bt_phase = "anim"
	bt_beat = 0
	bt_beat_t = 0.0
	bt_beat_applied = false
	bt_whooshed = false
	bt_panel.visible = false
	bt_hint.text = ""
	_bt_refresh_ui()

func _bt_pose_name(who: String, move: String, stage: int) -> String:
	# 旧三拍系统已停用; 帧名映射到Hao人物包新帧, 老帧冻结禁用不回退
	var act_map := {"slash": "slash", "low": "slash", "thrust": "thrust",
		"heavy": "heavy", "counter": "counter", "guard": "guard",
		"dodge": "sidestep", "breathe": "guard", "stagger": "break",
		"hit": "hit", "idle": "guard"}
	var act := String(act_map.get(move, "guard"))
	var idx: int = [1, 6, 10][clampi(stage, 0, 2)] if act in ["slash", "heavy"] else clampi(stage * 2, 0, 3)
	if act == "guard":
		idx = clampi(stage + 1, 0, 4)
	return "btp-%s-%s-%d" % [who, act, idx]

func _bt_seg(u: float, a: float, b: float) -> float:
	var t := clampf((u - a) / maxf(b - a, 0.001), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _bt_move_offset(move: String, u: float) -> Vector2:
	# 返回 (前冲距离, 上跳) —— 多段: 蓄势后撤 -> 突进 -> 命中定格 -> 收招回位带过冲
	var dash := {"slash": 0.88, "low": 0.98, "thrust": 1.22, "heavy": 0.82,
		"guard": 0.14, "dodge": -0.80, "counter": 0.95, "breathe": 0.0,
		"hit": -0.42, "stagger": -0.18, "idle": 0.0}
	var hop := {"slash": 0.14, "low": -0.07, "thrust": 0.03, "heavy": 0.40,
		"guard": -0.03, "dodge": 0.20, "counter": 0.10, "breathe": 0.0,
		"hit": 0.06, "stagger": 0.0, "idle": 0.0}
	var d := float(dash.get(move, 0.0))
	var h := float(hop.get(move, 0.0))
	var fwd := 0.0
	var up := 0.0
	if move in ["guard", "breathe", "idle"]:
		fwd = d * _bt_seg(u, 0.0, 0.3) * (1.0 - _bt_seg(u, 0.7, 1.0))
		up = h * sin(PI * clampf(u, 0.0, 1.0))
	elif move == "dodge":
		fwd = d * _bt_seg(u, 0.05, 0.32) * (1.0 - _bt_seg(u, 0.62, 0.98))
		up = h * sin(PI * _bt_seg(u, 0.05, 0.55))
	elif move == "counter":
		# 先退半步卸力, 命中瞬间弹反突进
		fwd = -0.30 * _bt_seg(u, 0.0, 0.30) + (d + 0.30) * _bt_seg(u, 0.34, 0.48)
		fwd *= 1.0 - _bt_seg(u, 0.70, 1.0)
		up = h * sin(PI * _bt_seg(u, 0.34, 0.75))
	elif move in ["hit", "stagger"]:
		fwd = d * _bt_seg(u, 0.36, 0.50) * (1.0 - _bt_seg(u, 0.72, 1.0))
		up = h * sin(PI * _bt_seg(u, 0.36, 0.8))
	else:
		# 攻击招: 蓄势后撤 -> 爆发突进 -> 定格微震 -> 收招过冲回位
		fwd = -0.22 * _bt_seg(u, 0.0, 0.26)
		fwd += (d + 0.22) * _bt_seg(u, 0.26, 0.42)
		if u > 0.42 and u < 0.62:
			fwd += sin((u - 0.42) * 60.0) * 0.012
		fwd *= 1.0 - _bt_seg(u, 0.66, 1.0)
		up = h * sin(PI * _bt_seg(u, 0.24, 0.72))
	return Vector2(fwd, up)

func _bt_spawn_ghost(tex_name: String, pos: Vector3, flip: bool, col: Color) -> void:
	for g in bt_ghosts:
		var gs := g as Sprite3D
		if not gs.visible:
			gs.texture = load_tex(tex_name)
			gs.position = pos
			gs.flip_h = flip
			gs.modulate = col
			gs.set_meta("life", 0.30)
			gs.visible = true
			return

func _bt_spawn_streak(pos: Vector3, dir: float, col: Color, tall := 1.0) -> void:
	for st in bt_streaks:
		var ss := st as Sprite3D
		if not ss.visible:
			ss.position = pos
			ss.scale = Vector3(dir * randf_range(0.8, 1.25), tall, 1.0)
			ss.modulate = col
			ss.set_meta("life", 0.26)
			ss.set_meta("vel", Vector3(dir * randf_range(5.0, 8.0), randf_range(-0.4, 0.4), 0.0))
			ss.visible = true
			return

func _bt_fx_update(delta: float) -> void:
	_bt_sync_enemy_outline()
	# 残影淡出 / 光条飞散 / 闪光衰减 / 光池呼吸跟随 / 战斗光衰减
	for g in bt_ghosts:
		var gs := g as Sprite3D
		if gs.visible:
			var life := float(gs.get_meta("life")) - delta
			gs.set_meta("life", life)
			var c := gs.modulate
			c.a = clampf(life / 0.30, 0.0, 1.0) * 0.55
			gs.modulate = c
			if life <= 0.0:
				gs.visible = false
	for st in bt_streaks:
		var ss := st as Sprite3D
		if ss.visible:
			var life2 := float(ss.get_meta("life")) - delta
			ss.set_meta("life", life2)
			ss.position += (ss.get_meta("vel") as Vector3) * delta
			var c2 := ss.modulate
			c2.a = clampf(life2 / 0.26, 0.0, 1.0) * 0.85
			ss.modulate = c2
			if life2 <= 0.0:
				ss.visible = false
	if bt_flash > 0.0:
		bt_flash = maxf(bt_flash - delta * 5.5, 0.0)
	if bt_flash_rect:
		bt_flash_rect.color.a = bt_flash * 0.30
	if bt_light and battle_active:
		bt_light.light_energy = lerpf(bt_light.light_energy, 1.15, clampf(delta * 7.0, 0, 1))  # 降强度防shaded人物被青光打成纯色
		bt_light.light_color = bt_light.light_color.lerp(
			Color(0.55, 0.80, 1.0), clampf(delta * 5.0, 0, 1))
	for i in bt_pools.size():
		var pool := bt_pools[i] as MeshInstance3D
		if not pool.visible:
			continue
		var px := bt_hero_x if i == 0 else bt_enemy_x
		pool.position.x = px
		var pulse := 1.0 + 0.10 * sin(t_now * 5.0 + float(i) * 2.4) + bt_flash * 0.7
		pool.scale = Vector3(pulse, 1.0, pulse)
		var gm := bt_pool_mats[i] as StandardMaterial3D
		var base_a := 0.24 if i == 0 else 0.22
		gm.albedo_color.a = base_a + bt_flash * 0.35

func _bt_sync_enemy_outline() -> void:
	# 人物描边已去掉(Hao最新): 敌人靠单边轮廓光+目标标记识别, 不再红描边
	var src: Sprite3D = bt_enemy if battle_active else bt_street_enemy
	var show := false
	var offs := [Vector2(0.035, 0), Vector2(-0.035, 0), Vector2(0, 0.035), Vector2(0, -0.035)]
	var pulse := 0.80 + 0.20 * sin(t_now * 4.5)
	for i in bt_enemy_outlines.size():
		var o := bt_enemy_outlines[i] as Sprite3D
		o.visible = show
		if show:
			o.texture = src.texture
			o.position = src.position + Vector3(offs[i].x, offs[i].y, -0.03)
			o.rotation.z = src.rotation.z
			o.modulate = Color(1.0, 0.10, 0.12, pulse)

func _bt_street_update() -> void:
	# P1-4 完成后清道夫在东街站桩盯梢(红描边), 打完消失
	if bt_street_enemy:
		var show := story_dead and p14_stage >= 5 and not battle_done \
			and not battle_active and hero_level == 0 and not opening
		bt_street_enemy.visible = show
		if show:
			bt_street_enemy.texture = load_tex(
				"btp-enemy-idle-%d" % (int(t_now * 2.2) % 2))
			bt_street_enemy.position = Vector3(BT_ARENA_X + 1.15, 1.152, 0.0)
	_bt_sync_enemy_outline()

func _update_battle(delta: float) -> void:
	# P2-1A：共享连续时间轴由 battle_group.gd 推进
	zoom_target = 1.0
	hero_x = BT_ARENA_X
	if hero: hero.visible = false
	if group_battle:
		group_battle.tick(delta)

func _bt_apply_fx(ev: Dictionary) -> void:
	var fx := String(ev["fx"])
	var mid := Vector3(BT_ARENA_X, 1.30, 0.30)
	var dmg := maxf(float(ev["dmg_p"]), float(ev["dmg_e"]))
	# 火星克制: 只在拼刀/格挡出现一小簇
	if fx.contains("spark"):
		bt_spark_fx.position = mid
		bt_spark_fx.restart()
	if fx.contains("blood_e"):
		bt_blood_fx.position = Vector3(bt_enemy_x - 0.2, 1.35 + bt_enemy_y, 0.30)
		bt_blood_fx.restart()
	if fx.contains("blood_p"):
		bt_blood_fx.position = Vector3(bt_hero_x + 0.2, 1.35 + bt_hero_y, 0.30)
		bt_blood_fx.restart()
	if float(ev["shake"]) > 0.0:
		cam_shake = maxf(cam_shake, float(ev["shake"]) * 0.45)
	elif dmg >= 10.0:
		cam_shake = maxf(cam_shake, 0.22)
	# 顿帧+闪光+光源爆发: 重击/破势最强, 普通命中轻点
	if dmg >= 16.0 or float(ev["shake"]) >= 0.8:
		bt_hitstop = 0.11
		bt_flash = 1.0
	elif dmg >= 8.0 or fx.contains("spark"):
		bt_hitstop = 0.065
		bt_flash = 0.55
	if bt_light:
		bt_light.light_energy = 1.35 + bt_flash * 1.15  # 挥砍光封顶, 不整人纯色
		bt_light.light_color = Color(0.62, 0.85, 0.95) if float(ev["dmg_e"]) >= float(ev["dmg_p"]) \
			else Color(1.0, 0.40, 0.65)
		bt_light.position = Vector3(BT_ARENA_X, 2.4, 2.6)
	# 光条: 命中方向飞散的霓虹光带
	if dmg >= 4.0:
		var dir := 1.0 if float(ev["dmg_e"]) >= float(ev["dmg_p"]) else -1.0
		var col := Color(0.40, 0.95, 1.0, 0.9) if dir > 0.0 else Color(1.0, 0.40, 0.70, 0.9)
		for i in 3:
			_bt_spawn_streak(mid + Vector3(0, randf_range(-0.45, 0.45), 0.05 * i),
				dir, col, randf_range(0.7, 1.6))
	elif fx.contains("spark"):
		_bt_spawn_streak(mid, 1.0, Color(1.0, 0.85, 0.45, 0.8), 0.8)
		_bt_spawn_streak(mid, -1.0, Color(1.0, 0.85, 0.45, 0.8), 0.8)
	if dmg >= 1.0:
		var on_enemy := float(ev["dmg_e"]) >= float(ev["dmg_p"])
		bt_dmg_label.text = "-%d" % int(round(dmg))
		bt_dmg_label.modulate = Color(0.55, 0.98, 1.0) if on_enemy else Color(1.0, 0.42, 0.55)
		bt_dmg_label.position = Vector3(
			(bt_enemy_x if on_enemy else bt_hero_x), 2.25, 0.35)
		bt_dmg_label.pixel_size = 0.0062
		bt_dmg_label.visible = true
		bt_dmg_t = 0.85
	if String(ev["sfx"]) != "":
		_bt_play_sfx(String(ev["sfx"]), -6.0, randf_range(0.95, 1.06))
	elif fx.begins_with("miss"):
		_bt_play_sfx("bt_whoosh", -10.0)

func _bt_round_end() -> void:
	# 出血结算 + 体力/架势恢复
	var notes: Array = []
	if bt_bleed_e > 0:
		bt_hp_e = clampf(bt_hp_e - bt_bleed_e * 3.0, 0, 95)
		notes.append("他伤口喷血 -%d" % (bt_bleed_e * 3))
	if bt_bleed_p > 0:
		p14_hp = clampf(p14_hp - bt_bleed_p * 3.0, 0, 100)
		notes.append("你伤口渗血 -%d" % (bt_bleed_p * 3))
	bt_stam_p = clampf(bt_stam_p + 14.0, 0, 100)
	bt_stam_e = clampf(bt_stam_e + 14.0, 0, 100)
	if not bt_stagger_p:
		bt_post_p = clampf(bt_post_p + 7.0, 0, 100)
	if not bt_stagger_e:
		bt_post_e = clampf(bt_post_e + 7.0, 0, 100)
	if bt_hp_e <= 0.0:
		bt_enemy.texture = load_tex("btp-enemy-down-3")
		hero_custom = "btp-hero-idle-0"
		_end_battle(true)
		return
	if p14_hp <= 0.0:
		hero_custom = "btp-hero-down-3"
		_end_battle(false)
		return
	bt_round += 1
	bt_plan = []
	bt_enemy_plan = _bt_enemy_plan()
	bt_phase = "plan"
	bt_panel.visible = true
	bt_log.text = "第%d回合%s" % [bt_round,
		(" · " + "，".join(notes)) if notes.size() > 0 else ""]
	bt_hint.text = "重新排三拍"
	_bt_refresh_ui()
	_update_p14_hud()

func _run_battletest() -> void:
	var fails := 0
	_p14_setup_free()
	p14_stage = 5; p14_done = true; p14_hp = 80.0
	p14_inv["knife"] = 1
	_start_battle()
	if not battle_active or bt_phase != "plan": fails += 1; print("FAIL bt start")
	# 接触矩阵逐项
	var cases := [
		# [玩家招, 敌招, 期望: dmg_e>0 / dmg_p>0 / spark]
		["slash", "breathe", "e"], ["slash", "dodge", "none"],
		["low", "dodge", "e"], ["thrust", "counter", "e"],
		["slash", "counter", "p"], ["counter", "slash", "e"],
		["counter", "thrust", "p"], ["dodge", "slash", "none"],
		["dodge", "low", "p"], ["breathe", "slash", "p"],
	]
	for c in cases:
		p14_hp = 80.0; bt_hp_e = 95.0; bt_post_p = 100; bt_post_e = 100
		bt_stam_p = 100; bt_stam_e = 100; bt_stagger_p = false; bt_stagger_e = false
		var ev := _bt_resolve(String(c[0]), String(c[1]))
		var got := "e" if float(ev["dmg_e"]) > 1.0 else ("p" if float(ev["dmg_p"]) > 1.0 else "none")
		if got != String(c[2]):
			fails += 1; print("FAIL bt matrix ", c, " got ", got, " ev=", ev)
	# 拼刀火花 + 太刀压电击棍
	p14_hp = 80.0; bt_hp_e = 95.0; bt_post_p = 100; bt_post_e = 100
	bt_weapon = "katana"
	var ev2 := _bt_resolve("slash", "slash")
	if not String(ev2["fx"]).contains("spark"): fails += 1; print("FAIL bt clash spark")
	if float(ev2["dmg_e"]) <= 0.0: fails += 1; print("FAIL bt katana clash win")
	# 短刀拼刀被压 + 反击更狠 + 耗体少
	bt_weapon = "knife"; bt_hp_e = 95.0; p14_hp = 80.0
	bt_post_p = 100; bt_post_e = 100; bt_stam_p = 100
	var ev3 := _bt_resolve("slash", "slash")
	if float(ev3["dmg_p"]) <= 0.0: fails += 1; print("FAIL bt knife clash lose")
	var stam_after_knife := bt_stam_p
	bt_weapon = "katana"; bt_stam_p = 100; bt_post_p = 100; bt_post_e = 100
	_bt_resolve("slash", "guard")
	if bt_stam_p >= stam_after_knife: fails += 1; print("FAIL bt weapon cost diff")
	# 重斬破格挡架势大损
	bt_post_e = 100; bt_hp_e = 95.0
	_bt_resolve("heavy", "guard")
	if bt_post_e > 55.0: fails += 1; print("FAIL bt heavy guardbreak post=", bt_post_e)
	# 架势崩 -> 下一拍追击暴击
	bt_post_e = 5.0; bt_hp_e = 95.0; bt_stagger_e = false
	_bt_resolve("slash", "guard")
	if not bt_stagger_e: fails += 1; print("FAIL bt stagger set")
	var ev4 := _bt_resolve("slash", "guard")
	if float(ev4["dmg_e"]) < 20.0: fails += 1; print("FAIL bt stagger crit ", ev4["dmg_e"])
	# 完整回合: 排三拍 -> 动画推进 -> 回到规划/结束
	bt_weapon = "katana"; p14_hp = 90.0; bt_hp_e = 95.0
	bt_post_p = 100; bt_post_e = 100; bt_stam_p = 100; bt_stam_e = 100
	bt_stagger_p = false; bt_stagger_e = false; bt_bleed_e = 0; bt_bleed_p = 0
	bt_phase = "plan"; bt_plan = []
	bt_enemy_plan = ["slash", "guard", "thrust"]
	_bt_pick_move("counter"); _bt_pick_move("heavy"); _bt_pick_move("low")
	if bt_plan.size() != 3: fails += 1; print("FAIL bt plan pick")
	_bt_start_round()
	for i in 200:
		if bt_phase != "anim": break
		_update_battle(0.05)
	if bt_phase != "plan" and bt_phase != "end":
		fails += 1; print("FAIL bt round flow phase=", bt_phase)
	# 胜利结算: 钱+存档+battle_done
	var money0 := p14_money
	bt_hp_e = 1.0; bt_phase = "plan"; bt_plan = []
	bt_enemy_plan = ["breathe", "breathe", "breathe"]
	bt_stagger_e = false; bt_post_e = 100
	_bt_pick_move("slash"); _bt_pick_move("slash"); _bt_pick_move("slash")
	_bt_start_round()
	for i in 200:
		if bt_phase != "anim": break
		_update_battle(0.05)
	if bt_result != "win" or not battle_done: fails += 1; print("FAIL bt win ", bt_result)
	if p14_money != money0 + 45: fails += 1; print("FAIL bt loot money=", p14_money)
	_leave_battle()
	if battle_active or hero_custom != "": fails += 1; print("FAIL bt leave")
	DirAccess.remove_absolute("user://nightingale_p14.cfg")
	print("BATTLETEST ", "PASS 3beat-matrix-clash-weapons-stagger-round-win" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit()

func _run_battledemo(delta: float) -> void:
	# 演示: 街道红描边敌人 -> 极简规划界面 -> 三拍交锋 -> 胜利, 截图+GIF帧
	demo_frame += 1
	delta = 1.0 / 15.0
	if demo_frame == 1:
		DirAccess.remove_absolute("user://nightingale_p14.cfg")
		_p14_setup_free()
		p14_stage = 5; p14_done = true; p14_hp = 86.0
		p14_inv["knife"] = 1
		audio_unlocked = true
		opening = false
		hero_level = 0
		hero_x = BT_ARENA_X - 1.4
		if dlg_panel: dlg_panel.visible = false
		if dlg_hint: dlg_hint.visible = false
		if skip_btn: skip_btn.visible = false
		_update_p14_hud()
		hero_dir = 1
		_apply_level_visibility()
	if demo_frame == 14:
		_start_battle()
		bt_enemy_plan = ["slash", "heavy", "guard"]
		_bt_refresh_ui()
	var script := {
		38: func() -> void: _bt_pick_move("counter"),
		53: func() -> void: _bt_pick_move("slash"),
		68: func() -> void: _bt_pick_move("heavy"),
		88: func() -> void: _bt_start_round(),
	}
	if script.has(demo_frame):
		(script[demo_frame] as Callable).call()
	_bt_street_update()
	if battle_active:
		_update_battle(delta)
	if demo_frame == 183 and bt_phase == "plan":
		bt_hp_e = 12.0
		bt_enemy_plan = ["breathe", "slash", "guard"]
		_bt_pick_move("slash"); _bt_pick_move("counter"); _bt_pick_move("thrust")
		_bt_refresh_ui()
	if demo_frame == 208 and bt_phase == "plan":
		_bt_start_round()
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	DirAccess.make_dir_recursive_absolute("res://capture")
	if demo_frame >= 16 and demo_frame % 2 == 0:
		get_viewport().get_texture().get_image().save_png(
			"res://capture/btframe_%03d.png" % (demo_frame / 2))
	if demo_frame == 10:
		get_viewport().get_texture().get_image().save_png("res://battle-street.png")
	if demo_frame == 79:
		get_viewport().get_texture().get_image().save_png("res://battle-plan.png")
	if demo_frame == 97:
		get_viewport().get_texture().get_image().save_png("res://battle-clash.png")
	if demo_frame == 133:
		get_viewport().get_texture().get_image().save_png("res://battle-heavy.png")
	if demo_frame >= 300:
		get_viewport().get_texture().get_image().save_png("res://battle-end.png")
		print("BATTLEDEMO DONE phase=", bt_phase, " result=", bt_result,
			" hp=", p14_hp, " enemy=", bt_hp_e)
		get_tree().quit()


func _run_interactdemo(delta: float) -> void:
	interact_t += delta
	var acts := ["shower", "toilet", "cook", "eat", "sofa", "tv", "phone", "lamp", "smoke", "sleep"]
	if interact_step == -1 and interact_t > 1.0:
		interact_step = 0
		interact_t = 0.0
		_p14_setup_free()
		hero_x = APT_X + 7.45
		_start_action(acts[0], 30.0, func() -> void: pass)
	elif interact_step >= 0 and interact_t > 1.2:
		get_viewport().get_texture().get_image().save_png(
			"res://interact-%s.png" % acts[interact_step])
		interact_step += 1
		interact_t = 0.0
		if interact_step >= acts.size():
			print("INTERACTDEMO DONE")
			get_tree().quit()
		else:
			_start_action(acts[interact_step], 30.0, func() -> void: pass)
	_update_action(delta)
	_set_state(t_now + delta)

func _run_rundemo(delta: float) -> void:
	rundemo_t += delta
	if rundemo_n == 0 and rundemo_t > 0.8 and not nav_has:
		_p14_setup_free()
		hero_level = 0
		_apply_level_visibility()
		hero_x = -16.0
		_nav_to(14.0, 1)
		hero_running = true
	if nav_has:
		_nav_step(delta)
	_set_state(t_now + delta)
	if rundemo_t > 1.0 and hero_running:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/runframe_%03d.png" % rundemo_n)
		rundemo_n += 1
		rundemo_t = 0.85
	if rundemo_n >= 36:
		print("RUNDEMO DONE frames=", rundemo_n, " x=", hero_x)
		get_tree().quit()

# ---------- P2-1A 群战验收 ----------
func _group_sim(sc: String, seconds: float) -> Dictionary:
	# 无头快进：玩家自动排指令链，验证时间轴/群战不卡死
	p14_hp = 90.0; p14_fatigue = 20.0  # 模拟隔离存档状态, 不受真机存档血量影响
	_start_group_battle(sc)
	var t := 0.0
	var guard_used := false
	while t < seconds and group_battle.result == "":
		if group_battle.window_open:
			group_battle.queue_player("quick")
			group_battle.queue_player("defend")  # 2张+空槽基础防御(V1.1无应急/无回合恢复)
			group_battle.execute_window()
		group_battle.tick(0.05)
		t += 0.05
		if not guard_used and t > 3.0 and int(group_battle.player()["reserve"]) >= 1:
			group_battle.queue_player("defend")  # 执行段选牌无效(应急已取消)
			guard_used = true
	var dmg_dealt := 0.0
	for u in group_battle.units:
		if u["side"] == 1:
			dmg_dealt += u["maxhp"] - u["hp"]
	return {"result": group_battle.result, "t": t, "dmg": dmg_dealt,
		"units": group_battle.units.size(), "guard": guard_used,
		"player_hp": group_battle.player()["hp"]}


# ---------- P2-FIX 独立回归(十项逐条, Hao 2026-12-24) ----------
func _run_p2fixtest() -> void:
	var fails := 0
	var check := func(name: String, ok: bool, detail := "") -> void:
		if ok:
			print("P2FIX ", name, " PASS ", detail)
		else:
			fails += 1
			print("P2FIX ", name, " FAIL ", detail)
	DirAccess.remove_absolute("user://nightingale_p14.cfg")
	_p14_setup_free()
	p14_stage = 5; p14_done = true; p14_money = 100; p14_clock = 1000
	p14_hunger = 50.0; p14_fatigue = 20.0; p14_bandaged = true
	battle_done = false; battle_test_mode = false; opening = false
	var gb = group_battle
	# 1 零体力: 排牌预估拒绝 + 执行取消, 禁零体力重斩
	gb.start("1v1", 80.0, 0.0, "clear")
	gb.queue_player("heavy")
	var q_empty: bool = gb.player()["queue"].is_empty()
	var began: bool = gb._begin_action(gb.player(), "heavy", 1)
	gb.player()["stam"] = 12.0
	gb.queue_player("quick")
	gb.queue_player("quick")  # 预估两张快攻(廉价直刀约12.9)>12 应拒绝第二张
	check.call("01-zero-stamina", q_empty and not began
		and gb.selected.size() == 1
		and float(gb.player()["stam"]) == 12.0,  # 排牌预估只拒绝不扣体力
		"selected=%d stam=%.0f log=%s" % [gb.selected.size(),
			float(gb.player()["stam"]), gb.log_line])
	gb.stop()
	# 2 应急防御取消(V1.1): 交锋中点反应不生效/不扣体力/无预留次数
	gb.start("1v1", 80.0, 100.0, "clear")
	gb.queue_player("quick")
	gb.execute_window()
	var stam_before_react := float(gb.player()["stam"])
	gb._reaction(gb.player(), "defend")
	check.call("02-emergency-cancelled", int(gb.player()["reserve"]) == 0
		and absf(float(gb.player()["stam"]) - stam_before_react) < 0.01,
		"reserve=%d stam=%.1f" % [int(gb.player()["reserve"]), float(gb.player()["stam"])])
	gb.stop()
	# 3 硬直中防御: hit/guardbreak/downfall/getup 均不可覆盖
	gb.start("1v1", 80.0, 100.0, "clear")
	gb.queue_player("quick"); gb.execute_window()
	var stun_ok := true
	for st in ["hit", "guardbreak", "downfall", "getup"]:
		gb.player()["state"] = st
		gb.player()["down"] = st == "downfall"
		gb._reaction(gb.player(), "defend")
		if String(gb.player()["state"]) != st or int(gb.player()["reserve"]) != 0:
			stun_ok = false
	check.call("03-stun-no-override", stun_ok, "reserve=%d" % int(gb.player()["reserve"]))
	gb.stop()
	# 4 暂时倒地 != 死亡
	gb.start("1v2", 80.0, 100.0, "clear")
	gb.units[1]["down"] = true; gb.units[1]["dead"] = false
	gb.units[1]["hp"] = 50.0; gb.units[1]["state"] = "downfall"
	gb.units[2]["down"] = true; gb.units[2]["dead"] = true; gb.units[2]["hp"] = 0.0
	gb._check_end()
	var temp_not_win: bool = gb.result == ""
	gb.units[1]["dead"] = true; gb.units[1]["hp"] = 0.0
	gb._check_end()
	var dead_win: bool = gb.result == "win"
	gb.stop()
	gb.start("1v1", 80.0, 100.0, "clear")
	gb.player()["down"] = true; gb.player()["hp"] = 50.0
	gb.player()["state"] = "downfall"
	gb._check_end()
	check.call("04-down-vs-dead", temp_not_win and dead_win and gb.result == "",
		"temp_win_blocked=%s dead_win=%s player_temp_result='%s'" % [
			temp_not_win, dead_win, gb.result])
	gb.stop()
	# 5 战斗结束后无额外伤害/指令
	gb.start("1v1", 80.0, 100.0, "clear")
	gb.queue_player("quick"); gb.execute_window()
	gb.units[1]["hp"] = 10.0
	gb.units[1]["dead"] = true; gb.units[1]["down"] = true; gb.units[1]["hp"] = 0.0
	gb._check_end()
	var hp_at_end := float(gb.player()["hp"])
	var queues_clear: bool = gb.player()["queue"].is_empty() \
		and gb.units[1]["queue"].is_empty()
	for i in 40: gb.tick(0.05)
	var began_after: bool = gb._begin_action(gb.units[1], "heavy", 0)
	gb._strike(gb.units[1])
	check.call("05-end-no-damage", gb.result == "win" and queues_clear
		and not began_after and absf(float(gb.player()["hp"]) - hp_at_end) < 0.01,
		"result=%s player_hp=%.0f" % [gb.result, float(gb.player()["hp"])])
	gb.stop()
	# 6 低血量入战严格继承 + 7 撤退带伤/正式流程
	p14_hp = 12.0; p14_money = 100; p14_clock = 1000; battle_done = false
	_start_group_battle("1v1", "clear")
	var entry_hp := float(gb.player()["hp"])
	var entry_max := float(gb.player()["maxhp"])
	gb.player()["hp"] = 7.0  # 战斗中受的伤
	_toggle_battle_test("1v1")  # 剧情退出钮 -> 正式撤退
	check.call("06-low-hp-entry", absf(entry_hp - 12.0) < 0.01
		and absf(entry_max - 100.0) < 0.01,
		"entry_hp=%.0f maxhp=%.0f" % [entry_hp, entry_max])
	check.call("07a-escape-wounded", not battle_active
		and absf(p14_hp - 7.0) < 0.01 and p14_money == 100 and p14_clock == 1010,
		"hp=%.0f money=%d clock=%d" % [p14_hp, p14_money, p14_clock])
	# 7b no_escape 与交锋中退出钮不能绕过; 开发模式可直接退
	p14_hp = 80.0
	_start_group_battle("1v1", "clear", true)  # BOSS no_escape
	_toggle_battle_test("1v1")
	var boss_blocked: bool = battle_active and gb.result == ""
	gb.no_escape = false
	gb.execute_window()
	_toggle_battle_test("1v1")
	var exec_blocked: bool = battle_active and gb.result == ""
	gb._open_window()
	_toggle_battle_test("1v1")
	var formal_left: bool = not battle_active
	_toggle_battle_test("1v1")  # 开发测试模式进
	var dev_in: bool = battle_active and battle_test_mode
	gb.no_escape = true
	_toggle_battle_test("1v1")  # 开发模式直接退
	check.call("07b-escape-consistency", boss_blocked and exec_blocked
		and formal_left and dev_in and not battle_active,
		"boss_blocked=%s exec_blocked=%s formal_left=%s dev=%s" % [
			boss_blocked, exec_blocked, formal_left, dev_in])
	# 8 战败结算: 濒死12/扣20/时钟+25/只结算一次
	p14_hp = 80.0; p14_money = 100; p14_clock = 2000; battle_done = false
	_start_group_battle("1v1", "clear")
	gb.player()["hp"] = 0.0; gb.player()["dead"] = true; gb.player()["down"] = true
	gb._check_end()
	_leave_battle()
	var lose_hp := p14_hp; var lose_money := p14_money; var lose_clock := p14_clock
	_settle_battle("lose")  # 重复结算应无变化
	check.call("08-lose-settlement", absf(lose_hp - 12.0) < 0.01
		and lose_money == 80 and lose_clock == 2025
		and p14_money == 80 and p14_clock == 2025,
		"hp=%.0f money=%d clock=%d" % [p14_hp, p14_money, p14_clock])
	# 9 任务结束后时钟/饥饿/疲劳/伤势持续
	p14_done = true; story_dead = true; hero_wounded = true; p14_bandaged = false
	p14_clock = 1000; p14_clock_acc = 0.0
	p14_hunger = 50.0; p14_fatigue = 50.0; p14_hp = 50.0
	for i in 120: _p14_tick(1.0)
	check.call("09-clock-after-done", p14_clock == 1060 and p14_hunger < 50.0
		and p14_fatigue > 50.0 and p14_hp < 50.0,
		"clock=%d hunger=%.0f fatigue=%.0f hp=%.0f" % [
			p14_clock, p14_hunger, p14_fatigue, p14_hp])
	# 11 流血不回血: 12血未包扎流血更新只能<=12(曾补到35); 正常扣血; 包扎停流血
	story_dead = true; hero_wounded = true; p14_bandaged = false
	p14_hp = 12.0; p14_clock = 1009; p14_clock_acc = 0.0
	_p14_tick(2.0)  # clock->1010, 流血结算点
	var bleed_low := p14_hp
	p14_hp = 50.0; p14_clock = 1009; p14_clock_acc = 0.0
	_p14_tick(2.0)
	var bleed_mid := p14_hp
	p14_bandaged = true; p14_hp = 50.0; p14_clock = 1009; p14_clock_acc = 0.0
	_p14_tick(2.0)
	check.call("11-bleed-no-heal", bleed_low <= 12.0 and bleed_mid == 49.0
		and p14_hp == 50.0 and _damage_floor(12.0, 6.0, 20.0) == 12.0,
		"low12->%.0f mid50->%.0f bandaged50->%.0f" % [bleed_low, bleed_mid, p14_hp])
	# 12 昼夜: 四阶段参数/招牌与室内灯白天收光/窗光白天强/睡觉推进/存读档时钟
	_wx_set("clear", true)
	var dn_at := func(clock_min: int) -> Dictionary:
		p14_clock = clock_min
		_apply_indoor_transition()
		var lamp_e := -1.0
		var win_e := -1.0
		for e in dn_lights:
			if String(e[2]) == "indoor" and lamp_e < 0.0:
				lamp_e = (e[0] as Light3D).light_energy / float(e[1])
			if String(e[2]) == "window" and win_e < 0.0:
				win_e = (e[0] as Light3D).light_energy / float(e[1])
		return {"day": dn_day, "warm": dn_warm, "sign": dn_sign_f,
			"lamp": lamp_e, "win": win_e}
	var dawn: Dictionary = dn_at.call(390)   # 06:30 清晨
	var noon: Dictionary = dn_at.call(720)   # 12:00 白天
	var dusk: Dictionary = dn_at.call(1110)  # 18:30 黄昏
	var night: Dictionary = dn_at.call(1410) # 23:30 夜晚
	p14_clock = 1410 + 180  # 睡觉推进3小时 -> 02:30 仍夜
	_apply_indoor_transition()
	var after_sleep_day := dn_day
	check.call("12-daynight", float(noon["day"]) > 0.95 and float(night["day"]) < 0.01
		and float(dawn["warm"]) > 0.9 and float(dusk["warm"]) > 0.9
		and float(noon["sign"]) < float(night["sign"]) * 0.3
		and float(noon["lamp"]) < float(night["lamp"]) * 0.4
		and float(noon["win"]) > float(night["win"]) * 1.8
		and after_sleep_day < 0.01 and dn_lights.size() > 10
		and dn_emissives.size() > 10,
		"dawn d=%.2f w=%.2f noon d=%.2f sign=%.2f lamp=%.2f win=%.2f dusk w=%.2f night sign=%.2f lights=%d emis=%d" % [
			float(dawn["day"]), float(dawn["warm"]), float(noon["day"]),
			float(noon["sign"]), float(noon["lamp"]), float(noon["win"]),
			float(dusk["warm"]), float(night["sign"]),
			dn_lights.size(), dn_emissives.size()])
	# 13 天气/湿润度: 雨中升/雨停保留渐干/晴天久干
	p14_clock = 720; wx_last_clock = 720
	_wx_set("rain", true); ground_wet = 0.2; wx_until = p14_clock + 10000
	_wx_advance(60.0); wx_last_clock = p14_clock
	var wet_rain := ground_wet
	_wx_set("cloudy"); wx_until = p14_clock + 10000
	_wx_advance(120.0); wx_last_clock = p14_clock
	var wet_after := ground_wet
	_wx_set("clear"); wx_until = p14_clock + 10000
	_wx_advance(600.0); wx_last_clock = p14_clock
	check.call("13-weather-wetness", wet_rain > 0.75 and wet_after < wet_rain
		and wet_after > 0.05 and ground_wet < 0.05,
		"rain60=%.2f after120=%.2f clear600=%.2f" % [wet_rain, wet_after, ground_wet])
	# 14 天气光感: 白天晴方向光强/阴漫射收光雾增/雨招牌点亮雨幕
	p14_clock = 720
	_wx_set("clear", true); _apply_indoor_transition()
	var sun_clear := sun_ref.light_energy; var sign_clear := dn_sign_f
	var fog_clear := env_ref.fog_density; var shadow_clear := sun_ref.shadow_opacity
	_wx_set("cloudy", true); _apply_indoor_transition()
	var sun_cloud := sun_ref.light_energy; var fog_cloud := env_ref.fog_density
	var shadow_cloud := sun_ref.shadow_opacity
	_wx_set("rain", true); _apply_indoor_transition()
	var sign_rain := dn_sign_f; var rain_vis := rain_ref.visible
	_wx_set("clear", true); _apply_indoor_transition()
	check.call("14-weather-light", sun_clear > sun_cloud * 1.6
		and shadow_clear > shadow_cloud * 2.0 and fog_cloud > fog_clear
		and sign_rain > sign_clear * 2.0 and rain_vis,
		"sun clear=%.2f cloud=%.2f shadow %.2f->%.2f fog %.3f->%.3f sign %.2f->%.2f rainvis=%s" % [
			sun_clear, sun_cloud, shadow_clear, shadow_cloud, fog_clear, fog_cloud,
			sign_clear, sign_rain, rain_vis])
	# 15 作息密度: 白天人车多/夜深少/雨天行人少
	_wx_set("clear", true)
	var dens_noon := _life_density(12.0, false)
	var dens_night := _life_density(3.0, false)
	var dens_car_noon := _life_density(12.0, true)
	_wx_set("rain", true)
	var dens_rain_noon := _life_density(12.0, false)
	_wx_set("clear", true)
	check.call("15-life-density", dens_noon > 0.9 and dens_night < 0.35
		and dens_car_noon > 0.9 and dens_rain_noon < dens_noon * 0.65,
		"noon=%.2f night=%.2f car=%.2f rain_noon=%.2f" % [
			dens_noon, dens_night, dens_car_noon, dens_rain_noon])
	# 16 战斗干路面无湿滑/雨后未干仍滑/雨中积水最滑
	gb.start("1v1", 80.0, 100.0, "clear", false, 0.0)
	gb.units[0]["x"] = -1.15; gb.units[0]["z"] = 0.0
	var dry_move: float = gb.move_speed_mult(gb.units[0])
	var dry_puddle_vis: bool = (gb.puddles[0]["node"] as MeshInstance3D).visible
	gb.set_weather("clear", false, 1.0)
	var after_move: float = gb.move_speed_mult(gb.units[0])
	gb.set_weather("rain", false, 1.0)
	var rain_puddle_move: float = gb.move_speed_mult(gb.units[0])
	gb.stop()
	check.call("16-battle-wetness", absf(dry_move - 1.0) < 0.01 and not dry_puddle_vis
		and after_move < 0.95 and rain_puddle_move < after_move,
		"dry=%.2f after=%.2f rain=%.2f puddlevis=%s" % [
			dry_move, after_move, rain_puddle_move, dry_puddle_vis])
	# 18 四指令/双数值/左右血条: 只有快攻重攻防御闪避, 无架势平衡字段
	gb.start("1v1", 80.0, 100.0, "clear", false, 0.0)
	var four_ok: bool = gb.cards.size() == 5 and gb.CARD_ACTS.size() == 4 \
		and not gb.ACT.has("slash") and not gb.ACT.has("thrust") \
		and not gb.ACT.has("guard") and not gb.ACT.has("parry") \
		and not gb.ACT.has("rest") and not gb.player().has("posture") \
		and not gb.player().has("balance") \
		and gb.status_ui.position.x < 100.0 and gb.enemy_status_ui.position.x > 400.0 \
		and gb.status_ui.position.y < 20.0 and gb.enemy_status_ui.position.y < 20.0
	check.call("18-four-commands", four_ok,
		"cards=%d acts=%s status_x=%.0f/%.0f" % [gb.cards.size(),
			str(gb.CARD_ACTS), gb.status_ui.position.x, gb.enemy_status_ui.position.x])
	gb.stop()
	# 19 克制环: 盾挡剑招架反击/锤挡盾破防(V1.1)
	gb.start("1v1", 80.0, 100.0, "clear", false, 0.0)
	gb.units[0]["x"] = -0.55; gb.units[1]["x"] = 0.55
	gb.units[1]["queue"] = []
	gb._begin_action(gb.units[0], "defend", 1)
	gb._begin_action(gb.units[1], "quick", 0)
	gb.units[0]["defend_start"] = gb.time - 0.20  # 防御挡快攻=招架反击
	gb._strike(gb.units[1])
	var precise_ok: bool = int(gb.stats["parries"]) == 1 \
		and not gb.units[0]["queue"].is_empty() \
		and String(gb.units[0]["queue"][0]["act"]) == "counter"
	gb.stop()
	gb.start("1v1", 80.0, 100.0, "clear", false, 0.0)
	gb.units[0]["x"] = -0.55; gb.units[1]["x"] = 0.55
	gb.units[1]["queue"] = []
	gb._begin_action(gb.units[0], "defend", 1)
	gb._begin_action(gb.units[1], "heavy", 0)
	gb._strike(gb.units[1])
	var guard_ok: bool = String(gb.units[0]["state"]) == "guardbreak"  # 锤克盾破防(V1.1)
	gb.stop()
	gb.start("1v1", 80.0, 100.0, "clear", false, 0.0)
	gb.units[0]["x"] = -0.55; gb.units[1]["x"] = 0.55
	gb.units[1]["queue"] = []
	gb._begin_action(gb.units[0], "defend", 1)
	gb._begin_action(gb.units[1], "heavy", 0)
	gb.units[0]["defend_start"] = gb.time - 0.65
	gb._strike(gb.units[1])
	var break_ok: bool = String(gb.units[0]["state"]) == "guardbreak" \
		and int(gb.stats["breaks"]) == 1
	check.call("19-defend-timing", precise_ok and guard_ok and break_ok,
		"precise=%s guard=%s break=%s" % [precise_ok, guard_ok, break_ok])
	gb.stop()
	# 20 无回合末恢复/决策不恢复(V1.1只靠击中招架闪避格挡回气)
	gb.start("1v1", 80.0, 50.0, "clear", false, 0.0)
	gb.units[1]["queue"] = []
	gb.queue_player("quick")  # 1槽, 留3空槽
	gb.execute_window()
	var guard20 := 0
	while not gb.window_open and guard20 < 200:
		gb.tick(0.05); guard20 += 1
	var regen_gain := float(gb.player()["last_regen"])
	var stam_after_regen := float(gb.player()["stam"])
	for i in 20: gb.tick(0.05)  # 决策阶段想牌不恢复
	var decision_no_regen: bool = absf(float(gb.player()["stam"]) - stam_after_regen) < 0.01
	gb.stop()
	gb.start("1v1", 80.0, 100.0, "clear", false, 0.0)
	gb.units[1]["queue"] = []
	gb.queue_player("heavy"); gb.queue_player("quick"); gb.queue_player("defend"); gb.queue_player("dodge")
	gb.execute_window()
	guard20 = 0
	while not gb.window_open and guard20 < 200:
		gb.tick(0.05); guard20 += 1
	check.call("20-no-round-regen", regen_gain == 0.0 \
		and decision_no_regen and float(gb.player()["last_regen"]) == 0.0,
		"round_regen=%.0f decision_no_regen=%s full_regen=%.0f" % [
			regen_gain, decision_no_regen, float(gb.player()["last_regen"])])
	gb.stop()
	# 21 晴天阳光反光开关: 白天晴有/阴收/雨收/夜无
	p14_clock = 720
	_wx_set("clear", true); _apply_indoor_transition()
	var gloss_clear := sun_gloss_f
	_wx_set("cloudy", true); _apply_indoor_transition()
	var gloss_cloud := sun_gloss_f
	_wx_set("rain", true); _apply_indoor_transition()
	var gloss_rain := sun_gloss_f
	p14_clock = 1410
	_wx_set("clear", true); _apply_indoor_transition()
	var gloss_night := sun_gloss_f
	p14_clock = 720; _wx_set("clear", true); _apply_indoor_transition()
	check.call("21-sun-gloss", gloss_clear > 0.5 and gloss_cloud < 0.05 \
		and gloss_rain < 0.05 and gloss_night < 0.01,
		"clear=%.2f cloud=%.2f rain=%.2f night=%.2f" % [
			gloss_clear, gloss_cloud, gloss_rain, gloss_night])
	# 22 城市光影生活: 阴影方向/阴天漫射/灯光时段/伞/晾衣/溅水/窗户
	battle_cam = 0.0; indoor_factor = 0.0; hero_level = 0
	p14_clock = 420; _wx_set("clear", true); _apply_indoor_transition()
	var yaw_morning := sun_ref.rotation_degrees.y
	var elev_morning := sun_ref.rotation_degrees.x
	var shd_clear := sun_ref.shadow_opacity
	p14_clock = 720; _apply_indoor_transition()
	var elev_noon := sun_ref.rotation_degrees.x
	var st_day := 0.0
	for e in dn_lights:
		if String(e[2]) == "street":
			st_day = maxf(st_day,
				(e[0] as Light3D).light_energy / maxf(float(e[1]), 0.01))
	_wx_set("cloudy", true); _apply_indoor_transition()
	var shd_cloud := sun_ref.shadow_opacity
	p14_clock = 1110; _wx_set("clear", true); _apply_indoor_transition()
	var yaw_dusk := sun_ref.rotation_degrees.y
	var lit_dk := 0
	var st_n := 0
	for e in dn_lights:
		if String(e[2]) == "street":
			st_n += 1
			if (e[0] as Light3D).light_energy > float(e[1]) * 0.4:
				lit_dk += 1
	# 伞已取消: 雨天无伞层 / 晾衣只晴天
	wx_rain_f = 1.0; _update_citylife(10.0, 0.016)
	var umb_rain := false  # 伞层已删除, 雨天不出现
	var laundry_rain := (laundry_items[0]["node"] as Node3D).visible
	wx_rain_f = 0.0; _update_citylife(10.0, 0.016)
	var umb_clear := false
	var laundry_clear := (laundry_items[0]["node"] as Node3D).visible
	# 溅水只湿路面
	ground_wet = 0.95; _update_traffic(10.0, 0.016)
	var splash_wet := ((traffic[0]["splash"][0] as MeshInstance3D) \
		.material_override as StandardMaterial3D).albedo_color.a
	ground_wet = 0.02; _update_traffic(10.0, 0.016)
	var splash_dry := ((traffic[0]["splash"][0] as MeshInstance3D) \
		.material_override as StandardMaterial3D).albedo_color.a
	var win_ok := _window_lit_frac(12.0) < 0.1 and _window_lit_frac(19.5) > 0.7 \
		and _window_lit_frac(3.0) < 0.2
	check.call("22-citylife", yaw_morning < -20.0 and yaw_dusk > 20.0 \
		and elev_morning > elev_noon + 15.0 and shd_clear > 0.5 \
		and shd_cloud < 0.15 and st_day < 0.1 \
		and lit_dk > 0 and lit_dk < st_n \
		and not umb_rain and not umb_clear and laundry_clear and not laundry_rain \
		and splash_wet > 0.1 and splash_dry < 0.01 and win_ok,
		"yaw=%.0f/%.0f elev=%.0f/%.0f shadow=%.2f/%.2f st_day=%.2f dusk_lit=%d/%d umb=%s/%s laundry=%s/%s splash=%.2f/%.2f" % [
			yaw_morning, yaw_dusk, elev_morning, elev_noon, shd_clear,
			shd_cloud, st_day, lit_dk, st_n, umb_rain, umb_clear,
			laundry_clear, laundry_rain, splash_wet, splash_dry])
	p14_clock = 720; _wx_set("clear", true); _apply_indoor_transition()
	# 10 存读档: 战败结算已存档, 读回一致(含天气/湿润度)
	p14_hp = 12.0; p14_money = 80; p14_clock = 2025; p14_done = true
	_wx_set("cloudy", true); ground_wet = 0.66
	_p14_save()
	p14_hp = 99.0; p14_money = 999; p14_clock = 1; p14_done = false
	_wx_set("clear", true); ground_wet = 0.0
	var loaded := _p14_load()
	check.call("10-save-load", loaded and absf(p14_hp - 12.0) < 0.01
		and p14_money == 80 and p14_clock == 2025 and p14_done
		and wx_state == "cloudy" and absf(ground_wet - 0.66) < 0.01,
		"hp=%.0f money=%d clock=%d done=%s wx=%s wet=%.2f" % [
			p14_hp, p14_money, p14_clock, p14_done, wx_state, ground_wet])
	DirAccess.remove_absolute("user://nightingale_p14.cfg")
	print("P2FIXTEST ", "PASS 22 checks" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit()

func _run_grouptest() -> void:
	var fails := 0
	# 像素四动作帧: 探索同款人物, 横斩/重劈三收招/招架/侧闪帧序不同且可加载
	var fake := {"side": 0, "state": "act", "act": "quick", "anim": "slash", "act_t": 0.58,
		"act_dur": 1.0, "id": 0, "anim_outcome": "miss", "hit_kind": "light",
		"impact_t": 0.0, "move_phase": 0.0, "dodge_lat": 1.0}
	_start_group_battle("1v1")
	var spr0 = group_battle.units[0].get("char")
	if spr0 == null or not (spr0 is Sprite3D): fails += 1; print("FAIL no-pixel-char")
	elif absf((spr0 as Sprite3D).pixel_size - 0.024) > 0.0001: fails += 1; print("FAIL pixel-size")
	if group_battle.frame_name(fake) != "btp-hero-slash-6": fails += 1; print("FAIL slash-frame ", group_battle.frame_name(fake))
	fake["act"] = "heavy"; fake["act_t"] = 0.80
	var rec := {}
	for oc in ["hit", "miss", "parried"]:
		fake["anim_outcome"] = oc
		rec[oc] = group_battle.frame_name(fake)
	if rec["hit"] == rec["miss"] or rec["miss"] == rec["parried"]: fails += 1; print("FAIL heavy-recoveries-same ", rec)
	fake["act"] = "defend"; fake["act_t"] = 0.20
	if not group_battle.frame_name(fake).begins_with("btp-hero-guard-"): fails += 1; print("FAIL guard-frame")
	fake["act"] = "dodge"; fake["act_t"] = 0.52
	if not group_battle.frame_name(fake).begins_with("btp-hero-sidestep-"): fails += 1; print("FAIL sidestep-frame")
	fake["side"] = 1; fake["act"] = "quick"; fake["act_t"] = 0.58
	if group_battle.frame_name(fake) != "btp-enemy-slash-6": fails += 1; print("FAIL enemy-frame")
	# 战斗中街道白点/橙点全藏且不可触发(Hao 2026-12-24); 战后按原规则恢复
	_set_state(t_now + 0.016)
	var vis_dots := 0
	for cd in click_dots:
		if (cd["node"] as MeshInstance3D).visible: vis_dots += 1
	for dd in apt_dots + p13_dots:
		for n in dd.get("outlines", []):
			if (n as Node3D).visible: vis_dots += 1
	if vis_dots != 0: fails += 1; print("FAIL battle-dots-visible ", vis_dots)
	_click_dot("stall_20.6")
	_click_apt_dot(0)
	if pending_dot != "" or armed_dot != "" or nav_has:
		fails += 1; print("FAIL battle-dot-clickable ", pending_dot, "/", armed_dot)
	print("BATTLE-DOTS hidden=", vis_dots == 0)
	_leave_battle()
	# 互动点精简后普通点不常显: 武装一个本层点验证战后恢复显示
	for cd in click_dots:
		if int(cd["level"]) == hero_level:
			armed_dot = String(cd["id"]); hero_x = float(cd["stand"]); break
	_set_state(t_now + 0.032)
	var vis_after := 0
	for cd in click_dots:
		if (cd["node"] as MeshInstance3D).visible: vis_after += 1
	if vis_after <= 0: fails += 1; print("FAIL dots-not-restored")
	print("BATTLE-DOTS restored=", vis_after)
	# 1V1：能造成伤害、时间轴推进
	var r1 := _group_sim("1v1", 40.0)
	print("GROUP 1v1 ", r1)
	if r1["units"] != 2 or r1["dmg"] <= 0.0: fails += 1; print("FAIL 1v1")
	# 1V2：两敌独立行动、自动接近
	var r2 := _group_sim("1v2", 40.0)
	print("GROUP 1v2 ", r2)
	if r2["units"] != 3 or r2["dmg"] <= 0.0: fails += 1; print("FAIL 1v2")
	# 1V3：三敌错落包夹、独立行动（多对多暂停，无队友）
	var r3 := _group_sim("1v3", 45.0)
	print("GROUP 1v3 ", r3, " stats=", group_battle.stats)
	if r3["units"] != 4 or r3["dmg"] <= 0.0: fails += 1; print("FAIL 1v3")
	for u in group_battle.units:
		if u["side"] == 0 and not u["is_player"]:
			fails += 1; print("FAIL ally-present")
	if int(group_battle.stats["hits"]) <= 0: fails += 1; print("FAIL no-hits")
	# 重击时间代价 > 轻击（去蓄势）
	if float(group_battle.ACT["heavy"]["dur"]) <= float(group_battle.ACT["quick"]["dur"]):
		fails += 1; print("FAIL heavy-time-cost")
	# 生死牌局V1: 五手牌/3行动槽/删七牌旧动作/自动接近/撤退
	_start_group_battle("1v1")
	if group_battle.cards.size() != 5: fails += 1; print("FAIL card-count ", group_battle.cards.size())
	for bad in ["advance", "retreat", "lane_up", "lane_dn", "slash", "thrust", "guard", "parry", "rest"]:
		if group_battle.ACT.has(bad): fails += 1; print("FAIL removed-act ", bad)
	for i in 5: group_battle.queue_player("quick")  # 3行动槽, 第4张应被拒
	if group_battle.selected.size() != 3:
		fails += 1; print("FAIL slots ", group_battle.selected)
	group_battle.undo_queue(); group_battle.undo_queue()
	# 远距选攻击自动接近占时
	group_battle.units[0]["x"] = -2.8
	group_battle.units[1]["x"] = 1.8
	var ap: float = group_battle.approach_time(group_battle.units[0], group_battle.units[1])
	group_battle.queue_player("quick")
	group_battle.execute_window()
	var saw_approach := false
	var guard_n := 0
	while guard_n < 80 and group_battle.result == "":
		group_battle.tick(0.05)
		guard_n += 1
		if float(group_battle.units[0].get("approach_t", 0.0)) > 0.0:
			saw_approach = true
		if group_battle.window_open:
			break
	print("SIMPLIFY approach_t=", ap, " saw=", saw_approach, " dist=", group_battle.dist_to(group_battle.units[0], group_battle.units[1]))
	if ap <= 0.0 or not saw_approach: fails += 1; print("FAIL auto-approach")
	# 撤退结束战斗 / BOSS无法撤离
	if not group_battle.window_open:
		group_battle._open_window()
	group_battle.try_escape()
	if group_battle.result != "escape": fails += 1; print("FAIL escape")
	_leave_battle()
	_start_group_battle("1v1")
	group_battle.no_escape = true
	group_battle.try_escape()
	if group_battle.result == "escape": fails += 1; print("FAIL boss-escape")
	_leave_battle()
	# 天气规则：雨天移速/视线/防御精准窗打折，积水更滑，积水滑倒事件，敌我同规
	_start_group_battle("1v1", "clear")
	group_battle.units[0]["x"] = -0.2; group_battle.units[0]["z"] = 0.0
	var clear_move: float = group_battle.move_speed_mult(group_battle.units[0])
	var clear_sight: float = group_battle.sight_mult()
	group_battle.set_weather("rain")
	var rain_move: float = group_battle.move_speed_mult(group_battle.units[0])
	var rain_sight: float = group_battle.sight_mult()
	group_battle.set_weather("clear", false, 0.0)
	group_battle.debug_set_env("")
	var dodge_clear: float = group_battle.act_cost(group_battle.units[0], "dodge")
	group_battle.set_weather("rain", false, 1.0)
	group_battle.debug_set_env("rain")  # 环境卡雨夜: 人形消耗翻倍(V1.1, 应急已取消)
	var dodge_rain: float = group_battle.act_cost(group_battle.units[0], "dodge")
	var rain_parry: float = dodge_rain - dodge_clear
	group_battle.debug_set_env("")
	group_battle.units[0]["x"] = -1.15; group_battle.units[0]["z"] = 0.0
	var puddle_move: float = group_battle.move_speed_mult(group_battle.units[0])
	print("WEATHER clear_move=", clear_move, " rain_move=", rain_move, " puddle_move=", puddle_move,
		" sight=", clear_sight, "->", rain_sight, " env_rain_dodge_extra=", rain_parry)
	if not (rain_move < clear_move and puddle_move < rain_move and rain_sight < clear_sight and rain_parry > 0.0):
		fails += 1; print("FAIL weather-rules")
	# 干路面: 无积水湿滑(湿润度联动)
	group_battle.set_weather("clear", false, 0.0)
	var dry_move2: float = group_battle.move_speed_mult(group_battle.units[0])
	print("WEATHER-DRY dry_move=", dry_move2)
	if absf(dry_move2 - 1.0) > 0.01:
		fails += 1; print("FAIL weather-dry")
	group_battle.set_weather("rain", false, 1.0)
	group_battle.units[1]["x"] = 0.85; group_battle.units[1]["z"] = -0.42
	group_battle._slip(group_battle.units[1], "test")
	if int(group_battle.stats["slips"]) <= 0 or group_battle.units[1]["state"] != "guardbreak":
		fails += 1; print("FAIL slip")
	if int(group_battle.stats["cards"]) <= 0: fails += 1; print("FAIL situation-card")
	_leave_battle()
	# 车轮战: 画面仅1V1, 后续画外等待零攻击, 暂时倒地不换人, 死亡后下一位进场,
	# 全部死亡才胜利, 换人玩家血量不回
	_start_group_battle("1v3", "clear")
	var gb2 = group_battle
	gb2.tick(0.016)
	var wait_hidden: bool = gb2.units[2]["waiting"] and gb2.units[3]["waiting"] \
		and not (gb2.units[2]["char"] as Sprite3D).visible \
		and not (gb2.units[3]["char"] as Sprite3D).visible \
		and gb2.player_target == 1 and int(gb2.bounds()["n"]) == 2
	var php0 := float(gb2.player()["hp"])
	gb2.units[2]["act"] = "quick"; gb2.units[2]["target"] = 0
	gb2._strike(gb2.units[2])  # 等待敌人零伤害
	var wait_no_dmg: bool = absf(float(gb2.player()["hp"]) - php0) < 0.01 \
		and not gb2._begin_action(gb2.units[2], "quick", 0) \
		and gb2.units[2]["queue"].is_empty()
	gb2.units[1]["down"] = true; gb2.units[1]["hp"] = 50.0
	gb2.units[1]["state"] = "downfall"
	gb2._check_end()  # 暂时倒地不换人
	var temp_no_swap: bool = gb2.gauntlet_current == 1 and gb2.units[2]["waiting"] \
		and gb2.result == ""
	gb2.player()["hp"] = 37.0
	gb2.units[1]["dead"] = true; gb2.units[1]["hp"] = 0.0
	gb2._check_end()  # 真正死亡 -> 下一位画外进场
	var entered2: bool = gb2.gauntlet_current == 2 and gb2.gauntlet_entering \
		and gb2.units[3]["waiting"] and gb2.result == "" \
		and absf(float(gb2.player()["hp"]) - 37.0) < 0.01
	var guard2 := 0
	while gb2.gauntlet_entering and guard2 < 300:
		gb2.tick(0.05); guard2 += 1
	var arrived2: bool = not gb2.gauntlet_entering and gb2.window_open \
		and absf(float(gb2.player()["hp"]) - 37.0) < 0.01 \
		and float(gb2.units[2]["hp"]) == 110.0  # 高难车轮战血量
	gb2.units[2]["dead"] = true; gb2.units[2]["hp"] = 0.0; gb2.units[2]["down"] = true
	gb2._check_end()
	guard2 = 0
	while gb2.gauntlet_entering and guard2 < 300:
		gb2.tick(0.05); guard2 += 1
	var arrived3: bool = gb2.gauntlet_current == 3 and not gb2.gauntlet_entering \
		and gb2.result == ""
	gb2.units[3]["dead"] = true; gb2.units[3]["hp"] = 0.0; gb2.units[3]["down"] = true
	gb2._check_end()
	print("GAUNTLET hidden=", wait_hidden, " no_dmg=", wait_no_dmg,
		" temp_no_swap=", temp_no_swap, " enter2=", entered2,
		" arrive2=", arrived2, " arrive3=", arrived3, " result=", gb2.result,
		" player_hp=", gb2.player()["hp"])
	if not (wait_hidden and wait_no_dmg and temp_no_swap and entered2
			and arrived2 and arrived3 and gb2.result == "win"):
		fails += 1; print("FAIL gauntlet")
	_leave_battle()
	print("GROUPTEST ", "PASS gauntlet1v1-1v2-1v3-pixel4actions-cardgame5hand3slots-approach-escape-weather" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit()

func _run_gauntletdemo(delta: float) -> void:
	# 车轮战演示: 1V2画面仅1V1 -> 重斩击杀 -> 下一位从街上进场 -> 新对峙
	gauntletdemo_t += delta
	if gauntletdemo_stage == 0:
		story_dead = true
		p14_stage = 5
		p14_hp = 90.0
		_start_group_battle("1v2", "clear")
		group_battle.units[1]["hp"] = 12.0  # 演示用残血, 一记重斩倒下
		group_battle.units[1]["queue"] = []
		gauntletdemo_stage = 1
		gauntletdemo_t = 0.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		return
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	if gauntletdemo_stage == 1 and gauntletdemo_t > 1.4 and group_battle.window_open:
		group_battle.units[1]["queue"] = [{"act": "defend", "target": 0}]
		group_battle.queue_player("heavy")
		group_battle.execute_window()
		gauntletdemo_stage = 2
	if int(gauntletdemo_t * 12.0) != int((gauntletdemo_t - delta) * 12.0):
		get_viewport().get_texture().get_image().save_png(
			"res://capture/gauntlet_%03d.png" % int(gauntletdemo_t * 12.0))
	for shot in [[1.2, "1v1"], [3.4, "enter"], [5.6, "arrive"]]:
		if absf(gauntletdemo_t - float(shot[0])) < delta * 0.6:
			get_viewport().get_texture().get_image().save_png(
				"res://gauntlet-%s.png" % String(shot[1]))
	if gauntletdemo_t > 6.2:
		print("GAUNTLETDEMO DONE current=", group_battle.gauntlet_current,
			" entering=", group_battle.gauntlet_entering,
			" result=", group_battle.result)
		get_tree().quit()

func _run_groupdemo(delta: float) -> void:
	# 三场景依次演示并截图：1V1→1V2→1V3，帧存 capture/group_*.png
	groupdemo_t += delta
	if groupdemo_stage == 0:
		story_dead = true
		p14_stage = 5
		_start_group_battle("1v1")
		groupdemo_stage = 1
		groupdemo_t = 0.0
		return
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	if group_battle.window_open and group_battle.result == "" and groupdemo_t > 1.15:
		# 四动作展示：逼近→横斩→重劈→招架（后续窗口侧闪/横斩）
		if groupdemo_t < 3.0:
			group_battle.queue_player("quick")
			group_battle.queue_player("heavy")
			group_battle.queue_player("defend")
		else:
			group_battle.queue_player("dodge")
			group_battle.queue_player("quick")
			group_battle.queue_player("heavy")
		group_battle.execute_window()
	var sc_name: String = ["", "1v1", "1v2", "1v3"][groupdemo_stage]
	if groupdemo_t > 0.95 and groupdemo_t < 1.0:
		get_viewport().get_texture().get_image().save_png("res://group-%s-plan.png" % sc_name)
	for shot in [[2.05, "slash"], [3.05, "heavy"], [4.35, "sidestep"], [5.6, "clash"]]:
		if absf(groupdemo_t - float(shot[0])) < delta * 0.6:
			get_viewport().get_texture().get_image().save_png(
				"res://battle-pixel-%s-%s.png" % [sc_name, String(shot[1])])
	DirAccess.make_dir_recursive_absolute("res://capture")
	if int(groupdemo_t * 12.0) != int((groupdemo_t - delta) * 12.0):
		get_viewport().get_texture().get_image().save_png(
			"res://capture/group_%s_%03d.png" % [sc_name, int(groupdemo_t * 12.0)])
	if groupdemo_t > 6.5:
		get_viewport().get_texture().get_image().save_png("res://group-%s.png" % sc_name)
		groupdemo_stage += 1
		groupdemo_t = 0.0
		if groupdemo_stage > 3:
			print("GROUPDEMO DONE")
			get_tree().quit()
		else:
			_start_group_battle(["", "1v1", "1v2", "1v3"][groupdemo_stage])


func _run_p2demo(delta: float) -> void:
	# P2-1B 深化验收：正式夜市 15 秒连续交锋（横斩/突刺/招架/重劈/侧闪/受击）
	# --p2demo 正常特效版 / --p2demo-nofx 关闭特效版，同脚本同动作对照
	if p2demo_stage == 0:
		story_dead = true
		p14_stage = 5
		_start_group_battle("1v1")
		group_battle.fx_enabled = not p2demo_nofx
		for u in group_battle.units:
			u["hp"] = 400.0
			u["maxhp"] = 400.0
		p2demo_stage = 1
		p2demo_t = 0.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		return
	p2demo_t += delta
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	var t := p2demo_t
	var script := [[1.2, ["quick", "quick"]],
		[4.6, ["defend", "quick"]],
		[8.0, ["heavy", "quick"]],
		[11.4, ["dodge", "quick", "heavy"]]]
	if p2demo_stage >= 1 and p2demo_stage <= 4:
		var row: Array = script[p2demo_stage - 1]
		if t >= float(row[0]) and group_battle.window_open:
			if p2demo_stage == 2:
				# 保证招架成立：清道夫迎面横斩，主角第一指令招架接触
				group_battle.units[1]["queue"] = [{"act": "quick", "target": 0}, {"act": "quick", "target": 0}]
			if p2demo_stage == 4:
				group_battle.units[1]["queue"] = [{"act": "quick", "target": 0},
					{"act": "heavy", "target": 0}]
			for a in row[1]:
				group_battle.queue_player(String(a))
			group_battle.execute_window()
			p2demo_stage += 1
	var tag := "p2nofx" if p2demo_nofx else "p2fx"
	if int(t * 12.0) != int((t - delta) * 12.0) and t <= 15.05:
		get_viewport().get_texture().get_image().save_png(
			"res://capture/%s_%03d.png" % [tag, int(t * 12.0)])
	for shot in [[2.6, "slash"], [6.2, "parry"], [9.6, "heavy"], [12.8, "dodge"]]:
		if absf(t - float(shot[0])) < delta * 0.6:
			get_viewport().get_texture().get_image().save_png(
				"res://battle-p2-%s-%s.png" % [tag, String(shot[1])])
	if t >= 15.05:
		print("P2DEMO DONE fx=", group_battle.fx_enabled, " stats=", group_battle.stats, " sfx=", combat_played)
		get_tree().quit()


func _run_statusdemo(delta: float) -> void:
	# 格斗式左右血条+四牌决策画面验收截图(只生命体力)
	if statusdemo_stage == 0:
		story_dead = true
		p14_stage = 5
		p14_hp = 72.0
		_start_group_battle("1v1")
		var pu: Dictionary = group_battle.units[0]
		var eu: Dictionary = group_battle.units[1]
		pu["stam"] = 64.0
		eu["hp"] = 52.0; eu["stam"] = 80.0
		group_battle.queue_player("heavy")  # 2槽
		group_battle.queue_player("quick")  # 共3槽, 留1空槽留力
		group_battle.log_line = "决策 · 四指令排入4槽, 空槽留力应急/回体力"
		group_battle._refresh_ui()
		statusdemo_stage = 1
		statusdemo_t = 0.0
		return
	statusdemo_t += delta
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	if statusdemo_t >= 2.8:  # 等战斗镜头推近到位再拍(1.4s时人物虚小)
		get_viewport().get_texture().get_image().save_png("res://battle-status-bars.png")
		print("STATUSDEMO DONE")
		get_tree().quit()

func _run_growtest() -> void:
	var fails := 0
	story_dead = true; opening = false
	combat_xp_total = 0; weapon_mastery_blade = 28.0; cleared_ids = {}; practice_log = {}; practice_day = {}; repeat_day = {}
	p14_hp = 72.0; p14_money = 30; p14_clock = 1440; p14_weapon_tier = 0; p14_armor_tier = 0; p14_weapon_dur = 55.0
	if hero_lv() != 1 or hero_max_hp() != 100.0 or hero_damage_mult() != 1.0: fails += 1; print("FAIL grow lv1")
	# 真实胜利结算: +50XP升Lv2, 不回血, 熟练+4
	var g1 := _apply_battle_growth("win", "ST00", 50, 5)
	if hero_lv() != 2 or hero_max_hp() != 102.0 or p14_hp != 72.0 or weapon_mastery_blade != 32.0: fails += 1; print("FAIL grow lv2 ", hero_lv(), " ", weapon_mastery_blade)
	# 同ID重复提交不刷: 重复胜利走巡逻额度25XP熟练+2, 第三次当日0
	_apply_battle_growth("win", "ST00", 25, 5); _apply_battle_growth("win", "ST00", 25, 5)
	var xp_before := combat_xp_total
	_apply_battle_growth("win", "ST00", 25, 5)
	if combat_xp_total != xp_before: fails += 1; print("FAIL grow repeat-cap")
	# 失败练习: 有效>=3首次+1, 同遭遇同日不重复, 无XP
	var m0 := weapon_mastery_blade; xp_before = combat_xp_total
	_apply_battle_growth("lose", "B01", 60, 3); _apply_battle_growth("escape", "B01", 60, 9)
	if weapon_mastery_blade != m0 + 1.0 or combat_xp_total != xp_before: fails += 1; print("FAIL grow practice")
	_apply_battle_growth("lose", "B02", 60, 2)
	if weapon_mastery_blade != m0 + 1.0: fails += 1; print("FAIL grow practice-min")
	# 打工现金不涨XP + 买装防重复扣款
	cur_shop = "-13.6"; _do_job(JOB_DEFS["-13.6"][0])
	if combat_xp_total != xp_before: fails += 1; print("FAIL grow job-xp")
	p14_money = 500; cur_shop = "-23.8"; _buy("weapon1", 180)
	var money_after := p14_money; _buy("weapon1", 180)
	if p14_weapon_tier != 1 or p14_money != money_after or p14_weapon_dur != 100.0: fails += 1; print("FAIL grow buy-gear")
	# Lv7/Lv10 数值
	combat_xp_total = 1060
	if hero_lv() != 8 or hero_max_hp() != 114.0: fails += 1; print("FAIL grow lv8")
	combat_xp_total = 790
	if hero_lv() != 7 or hero_max_hp() != 112.0 or absf(hero_damage_mult() - 1.12) > 0.001: fails += 1; print("FAIL grow lv7")
	combat_xp_total = 9999
	if hero_lv() != 10 or hero_max_hp() != 118.0: fails += 1; print("FAIL grow lv10")
	# 存档往返: 成长/装备/耐久/已清保留
	combat_xp_total = 130; p14_hp = 40.0; p14_weapon_dur = 61.0; _p14_save()
	combat_xp_total = 0; weapon_mastery_blade = 28.0; cleared_ids = {}; p14_weapon_tier = 0
	if not _p14_load() or combat_xp_total != 130 or hero_lv() != 3 or p14_weapon_tier != 1 or absf(p14_weapon_dur - 61.0) > 0.01 or not cleared_ids.has("ST00"): fails += 1; print("FAIL grow save-load ", combat_xp_total, " ", hero_lv())
	print("GROWTEST ", "PASS" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit()

func _run_cardtest() -> void:
	var fails := 0
	var gb = group_battle
	_start_group_battle("1v1", "rain", true)
	# 牌库36/手牌5/敌人意图不显示(V1.1)
	if gb.deck.size() + gb.hand.size() != 36: fails += 1; print("FAIL deck36 ", gb.deck.size(), "+", gb.hand.size())
	if gb.hand.size() != 5: fails += 1; print("FAIL hand5")
	if gb.get("enemy_intent") != null: fails += 1; print("FAIL intent-hidden")
	gb._refresh_ui()
	if String(gb.info_ui.title).contains("x") or not String(gb.info_ui.title).is_valid_float() or String(gb.info_ui.sub) != "": fails += 1; print("FAIL info-mult-number-only ", gb.info_ui.title)
	if gb.subtitle_ui.visible: fails += 1; print("FAIL subtitle-hidden")
	# 四牌型判定+优先级
	var cases := [
		[[["quick", 7], ["defend", 7], ["heavy", 8]], "对子"],
		[[["quick", 7], ["heavy", 8], ["quick", 9]], "顺子"],
		[[["quick", 2], ["quick", 5], ["quick", 9]], "同类"],
		[[["quick", 7], ["defend", 7], ["heavy", 7]], "三条"],
		[[["quick", 7], ["quick", 7], ["quick", 7]], "三条"],
	]
	for c in cases:
		var sel: Array = []
		for x in c[0]: sel.append({"act": x[0], "num": x[1]})
		var ht: Dictionary = gb.hand_type(sel)
		if not String(ht["name"]).begins_with(String(c[1])):
			fails += 1; print("FAIL handtype ", c[1], " got ", ht["name"])
	# 示例手牌三排法不同结果(消耗/牌型)
	gb.debug_set_hand([["quick", 7], ["defend", 7], ["heavy", 8], ["dodge", 4], ["quick", 9]])
	gb.toggle_card(0); gb.toggle_card(1); gb.toggle_card(2)
	var cost_pair: float = gb._sel_cost()
	var name_pair: String = gb.hand_type(gb.selected_cards())["name"]
	gb.selected.clear(); gb.toggle_card(0); gb.toggle_card(2); gb.toggle_card(4)
	var cost_straight: float = gb._sel_cost()
	var name_straight: String = gb.hand_type(gb.selected_cards())["name"]
	gb.selected.clear(); gb.toggle_card(1); gb.toggle_card(3); gb.toggle_card(4)
	var name_scatter: String = gb.hand_type(gb.selected_cards())["name"]
	if name_pair == name_straight or name_straight == name_scatter or absf(cost_pair - cost_straight) < 0.01:
		fails += 1; print("FAIL example-arrangements ", name_pair, "/", name_straight, "/", name_scatter)
	# 换牌: 最多2张一次, 进弃牌
	gb.selected.clear()
	var disc0: int = gb.discard.size()
	gb.toggle_swap(); gb.toggle_card(0); gb.toggle_card(1); gb.toggle_card(2)
	if gb.swap_marks.size() != 2: fails += 1; print("FAIL swap-max2")
	gb.toggle_swap()
	if not gb.swap_used or gb.discard.size() != disc0 + 2 or gb.hand.size() != 5:
		fails += 1; print("FAIL swap-discard")
	gb.toggle_swap()
	if gb.swap_armed: fails += 1; print("FAIL swap-once")
	# 只选2张: 第三槽基础防御; 交锋后手牌全进弃牌
	gb.toggle_card(0); gb.toggle_card(1)
	var disc1: int = gb.discard.size()
	gb.execute_window()
	var pq: Array = gb.player()["queue"]
	if pq.size() != 3 or not bool(pq[2].get("basic", false)):
		fails += 1; print("FAIL basic-defend-slot")
	if gb.discard.size() != disc1 + 5 or not gb.hand.is_empty():
		fails += 1; print("FAIL discard-all")
	# 洗牌: 牌库耗尽弃牌洗回
	gb.deck.clear(); gb.discard = [{"act": "quick", "num": 1}, {"act": "defend", "num": 2}, {"act": "heavy", "num": 3}, {"act": "dodge", "num": 4}, {"act": "quick", "num": 5}, {"act": "defend", "num": 6}]
	var drawn: Array = gb._draw_cards(5)
	if drawn.size() != 5 or gb.deck.size() != 1: fails += 1; print("FAIL reshuffle")
	# 体力不透支: 低体力选重击被拒
	_start_group_battle("1v1", "rain", true)
	gb.player()["stam"] = 10.0
	gb.debug_set_hand([["heavy", 8], ["defend", 7], ["quick", 7], ["dodge", 4], ["quick", 9]])
	gb.toggle_card(0)
	if not gb.selected.is_empty(): fails += 1; print("FAIL stam-guard")
	gb.toggle_card(1)
	if gb.selected.size() != 1: fails += 1; print("FAIL basic-defend-affordable")
	# 打断真实结算: 队列清空不凭空伤害
	gb.player()["queue"] = [{"act": "heavy", "target": 1, "dmg_mult": 1.8}]
	var ehp: float = gb.units[1]["hp"]
	gb._interrupt(gb.player(), 0.5, "light")
	gb.player()["queue"].clear()
	if gb.units[1]["hp"] != ehp: fails += 1; print("FAIL interrupt-no-free-dmg")
	# ---- V1.1: 体力=攻击力/回气/克制环只看牌/环境卡/探索上限(距离系统已取消) ----
	_start_group_battle("1v1", "clear", true)
	var pl: Dictionary = gb.player(); var en: Dictionary = gb.units[1]
	pl["stam"] = 60.0; pl["maxstam"] = 100.0
	if absf(gb.atk_mult(pl) - 0.6) > 0.001: fails += 1; print("FAIL atk-mult")
	# 无距离系统: 脉冲/电弧改牌面特性(脉冲命中额外回气/电弧命中麻痹硬直)
	en["weapon"] = "pulsegun"; en["x"] = 0.7; pl["x"] = -0.7; pl["facing"] = 1
	en["act"] = "quick"; en["target"] = pl["id"]; en["state"] = "act"; en["stam"] = 50.0; en["maxstam"] = 100.0
	pl["state"] = "stance"; pl["act"] = ""; pl["dodge_until"] = -1.0; pl["hp"] = 500.0; pl["maxhp"] = 500.0
	gb._strike(en)
	if absf(float(en["stam"]) - 62.0) > 0.01: fails += 1; print("FAIL pulse-trait-regen ", en["stam"])
	en["weapon"] = "arcspear"; en["x"] = 0.7; pl["x"] = -0.7
	pl["state"] = "act"; pl["act"] = "heavy"; pl["immune_until"] = -1.0; pl["hp"] = 500.0
	en["act"] = "quick"; en["target"] = pl["id"]; en["state"] = "act"; en["stam"] = 90.0
	gb._strike(en)
	if String(pl["state"]) != "hit": fails += 1; print("FAIL arc-trait-stun ", pl["state"])
	en["weapon"] = "tanto"
	# 击中回气+体力倍率伤害(无距离倍率)
	gb.debug_set_env("")
	pl["x"] = -0.7; en["x"] = 0.7; pl["facing"] = 1; en["facing"] = -1
	pl["act"] = "quick"; pl["target"] = en["id"]; pl["state"] = "act"
	en["state"] = "stance"; en["act"] = ""; en["dodge_until"] = -1.0; en["hp"] = 500.0; en["maxhp"] = 500.0
	var stam0: float = pl["stam"]
	gb._strike(pl)
	if absf(float(pl["stam"]) - (stam0 + 6.0)) > 0.01: fails += 1; print("FAIL hit-regen ", pl["stam"])
	var dmg60 := 500.0 - float(en["hp"])
	if dmg60 <= 0.0 or dmg60 > 13.0: fails += 1; print("FAIL stam-dmg ", dmg60)
	# 剑克人形: 躲剑蹭伤+闪避回气; 锤躲开零伤
	en["dodge_until"] = gb.time + 1.0; en["dodge_regen_done"] = false
	en["stam"] = 50.0; en["maxstam"] = 100.0; en["hp"] = 500.0
	gb._strike(pl)
	if float(en["hp"]) >= 500.0: fails += 1; print("FAIL dodge-chip")
	if absf(float(en["stam"]) - 56.0) > 0.01: fails += 1; print("FAIL dodge-regen ", en["stam"])
	pl["act"] = "heavy"; en["hp"] = 500.0
	gb._strike(pl)
	if float(en["hp"]) != 500.0: fails += 1; print("FAIL dodge-heavy-clean")
	en["dodge_until"] = -1.0
	# 盾克剑: 防御挡快攻招架回气+8; 锤克盾: 挡重击破防
	en["state"] = "act"; en["act"] = "defend"; en["defend_start"] = gb.time; en["act_dur"] = 0.82
	en["stam"] = 50.0; pl["act"] = "quick"
	gb._strike(pl)
	if float(en["stam"]) < 57.9: fails += 1; print("FAIL parry-regen ", en["stam"])
	en["state"] = "act"; en["act"] = "defend"; en["defend_start"] = gb.time; en["act_dur"] = 0.82
	pl["act"] = "heavy"; pl["stam"] = 100.0
	gb._strike(pl)
	# 破防两段: 先clash格挡接触, 0.30s后guardbreak
	if String(en["state"]) != "clash": fails += 1; print("FAIL hammer-guard-clash ", en["state"])
	gb._tick_unit(en, 0.35)
	if String(en["state"]) != "guardbreak": fails += 1; print("FAIL hammer-breaks-shield ", en["state"])
	# 环境卡: 雨夜盾+2凑对子/人形翻倍; 霓虹对子失效可换3; 旧伤锤翻倍; 积水攻强盾耗气; 失衡剑回气
	gb.debug_set_env("rain")
	gb._refresh_ui()
	if not gb.env_ui.visible or not String(gb.env_ui.title).contains("雨夜"):
		fails += 1; print("FAIL env-hint-persistent")
	var dmg_logged := false
	for ln in gb.battle_log:
		if String(ln).contains("对") and String(ln).contains("造成") and String(ln).contains("伤害"):
			dmg_logged = true
	if not dmg_logged: fails += 1; print("FAIL damage-log-format ", gb.battle_log)
	var ht_rain: Dictionary = gb.hand_type([{"act": "defend", "num": 5}, {"act": "quick", "num": 7}])
	if not String(ht_rain["name"]).begins_with("对子"): fails += 1; print("FAIL env-rain-pair ", ht_rain["name"])
	if gb.act_cost(pl, "dodge") < 11.0: fails += 1; print("FAIL env-rain-dodge-cost")
	gb.debug_set_env("neon")
	var ht_neon: Dictionary = gb.hand_type([{"act": "defend", "num": 7}, {"act": "quick", "num": 7}])
	if String(ht_neon["name"]).begins_with("对子"): fails += 1; print("FAIL env-neon-pair")
	if gb.swap_limit() != 3: fails += 1; print("FAIL env-neon-swap3")
	gb.debug_set_env("wound")
	if gb.act_cost(pl, "heavy") < 33.0: fails += 1; print("FAIL env-wound-hammer")
	gb.debug_set_env("puddle")
	pl["x"] = -0.7; en["x"] = 0.7; pl["facing"] = 1; pl["stam"] = 100.0; pl["maxstam"] = 100.0
	pl["act"] = "quick"; pl["target"] = en["id"]; pl["state"] = "act"; pl["cur_entry"] = {"ht_kind": "none"}
	en["state"] = "stance"; en["act"] = ""; en["dodge_until"] = -1.0; en["hp"] = 500.0; en["maxhp"] = 500.0
	gb._strike(pl)
	var pd_dmg := 500.0 - float(en["hp"])
	gb.debug_set_env("")
	en["hp"] = 500.0; en["state"] = "stance"; pl["x"] = -0.7; en["x"] = 0.7; pl["stam"] = 100.0; pl["state"] = "act"
	gb._strike(pl)
	var pd_dmg0 := 500.0 - float(en["hp"])
	if not (pd_dmg > pd_dmg0 * 1.2): fails += 1; print("FAIL env-puddle ", pd_dmg, " vs ", pd_dmg0)
	gb.debug_set_env("imbalance")
	en["hp"] = 500.0; en["state"] = "stance"; pl["x"] = -0.7; en["x"] = 0.7; pl["stam"] = 50.0; pl["state"] = "act"
	gb._strike(pl)
	if absf(float(pl["stam"]) - 62.0) > 0.01: fails += 1; print("FAIL env-imbalance-regen ", pl["stam"])
	gb.debug_set_env("")
	# 探索上限: 睡饱100/疲倦低上限/红牛抬上限
	p14_fatigue = 8.0; p14_stam_boost = 0.0
	if absf(_explore_stam_cap() - 100.0) > 0.01: fails += 1; print("FAIL cap-rested ", _explore_stam_cap())
	p14_fatigue = 68.0
	if absf(_explore_stam_cap() - 40.0) > 0.01: fails += 1; print("FAIL cap-tired ", _explore_stam_cap())
	p14_stam_boost = 20.0
	if absf(_explore_stam_cap() - 60.0) > 0.01: fails += 1; print("FAIL cap-redbull ", _explore_stam_cap())
	p14_stam_boost = 0.0; p14_fatigue = 20.0
	# 排牌预估: 每张后体力与下一张倍率
	_start_group_battle("1v1", "clear", true)
	gb.debug_set_hand([["quick", 7], ["defend", 7], ["heavy", 8], ["dodge", 4], ["quick", 9]])
	gb.toggle_card(0); gb.toggle_card(2)
	var pv: Array = gb.preview_selection()
	if pv.size() != 2 or float(pv[0]["next_mult"]) >= float(pv[0]["mult_at_hit"]) + 0.2:
		fails += 1; print("FAIL preview ", pv)
	# ---- 牌型重做(Hao 2026-12-24 21:55): 对子/顺子真衔接/同类质变/三条专属 ----
	_start_group_battle("1v1", "clear", true)
	pl = gb.player(); en = gb.units[1]
	gb.debug_set_hand([["quick", 7], ["heavy", 8], ["defend", 9], ["dodge", 4], ["quick", 2]])
	gb.toggle_card(0); gb.toggle_card(1); gb.toggle_card(2)  # 7-8-9 顺子
	gb.execute_window()
	if not gb.chain_active: fails += 1; print("FAIL straight-chain-lock")
	en["state"] = "idle"; en["queue"] = [{"act": "quick", "target": 0}]
	gb._tick_unit(en, 0.05)
	if String(en["state"]) == "act" or en["queue"].size() != 1:
		fails += 1; print("FAIL straight-no-insert ", en["state"])
	pl["queue"].clear(); pl["state"] = "idle"; gb._chain_check()
	if gb.chain_active: fails += 1; print("FAIL straight-chain-end")
	# 同类三剑: 每剑伤害递增+20%(queue dmg_mult 1.0/1.2/1.4)
	_start_group_battle("1v1", "clear", true)
	pl = gb.player(); en = gb.units[1]
	gb.debug_set_hand([["quick", 3], ["quick", 6], ["quick", 9], ["defend", 4], ["dodge", 5]])
	gb.toggle_card(0); gb.toggle_card(1); gb.toggle_card(2)
	gb.execute_window()
	var sq: Array = pl["queue"]
	if sq.size() != 3 or absf(float(sq[0]["dmg_mult"]) - 1.0) > 0.01 \
			or absf(float(sq[1]["dmg_mult"]) - 1.2) > 0.01 \
			or absf(float(sq[2]["dmg_mult"]) - 1.4) > 0.01:
		fails += 1; print("FAIL same-sword-ramp ", sq)
	# 同类三锤破防加深(seq2: 1.15+1.2=2.35)
	en["state"] = "act"; en["act"] = "defend"; en["defend_start"] = gb.time; en["act_dur"] = 0.82
	pl["x"] = -0.7; en["x"] = 0.7; pl["facing"] = 1; en["dodge_until"] = -1.0; en["hp"] = 500.0; en["down"] = false
	pl["act"] = "heavy"; pl["target"] = en["id"]; pl["state"] = "act"; pl["cur_entry"] = {"ht_kind": "same", "ht_seq": 2}; pl["stam"] = 100.0
	gb._strike(pl)
	gb._tick_unit(en, 0.35)
	if String(en["state"]) != "guardbreak" or float(en["act_dur"]) < 2.3:
		fails += 1; print("FAIL same-hammer-break ", en["state"], " ", en["act_dur"])
	# 同类三盾格挡回气翻倍(挡锤: -12+8)
	_start_group_battle("1v1", "clear", true)
	pl = gb.player(); en = gb.units[1]
	pl["poker"] = {"kind": "same", "same_act": "defend", "sure_parry": false, "guard_mult": 0.45}
	pl["state"] = "act"; pl["act"] = "defend"; pl["defend_start"] = gb.time; pl["act_dur"] = 0.82
	pl["stam"] = 50.0; pl["maxstam"] = 100.0; pl["x"] = -0.7; en["x"] = 0.7
	gb.wetness = 0.0; pl["hp"] = 100.0; pl["down"] = false
	en["act"] = "heavy"; en["target"] = pl["id"]; en["state"] = "act"; en["facing"] = -1
	en["cur_entry"] = {"ht_kind": "none"}
	gb._strike(en)
	if absf(float(pl["stam"]) - 46.0) > 0.01: fails += 1; print("FAIL same-shield-regen ", pl["stam"])
	# 同类三人形/三条闪避自动反击
	pl["poker"] = {"kind": "same", "same_act": "dodge", "sure_parry": false}
	pl["dodge_until"] = gb.time + 1.0; pl["dodge_regen_done"] = false; pl["queue"] = []
	pl["state"] = "act"; pl["act"] = "dodge"; pl["down"] = false; pl["hp"] = 100.0
	pl["x"] = -0.7; en["x"] = 0.7
	en["act"] = "quick"; en["target"] = pl["id"]; en["state"] = "act"; en["facing"] = -1
	gb._strike(en)
	if pl["queue"].is_empty() or String(pl["queue"][0]["act"]) != "counter":
		fails += 1; print("FAIL same-dodge-counter")
	pl["poker"] = {"kind": "triple", "sure_parry": true}
	pl["queue"] = []; pl["dodge_regen_done"] = false
	gb._strike(en)
	if pl["queue"].is_empty() or String(pl["queue"][0]["act"]) != "counter":
		fails += 1; print("FAIL triple-dodge-counter")
	# 三条满体力倍率: 体力20仍按100%结算
	_start_group_battle("1v1", "clear", true)
	pl = gb.player(); en = gb.units[1]
	pl["stam"] = 20.0; pl["maxstam"] = 100.0; pl["weapon_dur"] = 100.0
	pl["x"] = -0.7; en["x"] = 0.7; pl["facing"] = 1
	pl["act"] = "quick"; pl["target"] = en["id"]; pl["state"] = "act"
	pl["cur_entry"] = {"ht_kind": "triple", "ht_seq": 0}
	en["state"] = "stance"; en["act"] = ""; en["dodge_until"] = -1.0
	en["hp"] = 500.0; en["maxhp"] = 500.0
	gb._strike(pl)
	var triple_dmg := 500.0 - float(en["hp"])
	if triple_dmg < 7.5: fails += 1; print("FAIL triple-full-stam ", triple_dmg)  # 开局廉价直刀13*0.62
	# ---- Hao 2026-12-24 22:41: 日志小框/空交锋敌人必行动/流程顺畅 ----
	_start_group_battle("1v1", "clear", true)
	pl = gb.player(); en = gb.units[1]
	gb.debug_set_env("")
	pl["stam"] = 0.0; pl["hp"] = 100.0; pl["maxhp"] = 100.0
	en["stam"] = 90.0; en["hp"] = 500.0; en["maxhp"] = 500.0
	pl["x"] = -0.85; en["x"] = 0.85; pl["facing"] = 1; en["facing"] = -1
	gb.selected.clear()  # 0体力0选牌直接交锋
	var ea0: int = int(gb.stats.get("enemy_actions", 0))
	var guards0: int = int(gb.stats.get("guards", 0)) + int(gb.stats.get("parries", 0))
	var php0: float = pl["hp"]
	gb.execute_window()
	var saw_enemy_act := false
	var steps := 0
	while steps < 200 and not gb.window_open and gb.result == "":
		gb.tick(0.05); steps += 1
		if String(en["state"]) == "act":
			saw_enemy_act = true
	if not saw_enemy_act or int(gb.stats.get("enemy_actions", 0)) <= ea0:
		fails += 1; print("FAIL empty-clash-enemy-idle actions=", gb.stats.get("enemy_actions"))
	if float(pl["hp"]) >= php0 and int(gb.stats.get("guards", 0)) + int(gb.stats.get("parries", 0)) <= guards0:
		fails += 1; print("FAIL empty-clash-no-settlement hp=", pl["hp"], " guards=", gb.stats.get("guards"))
	if steps >= 84:  # 动态回合: 打完即开新决策(高难AI重攻队列略长, 上限4.8秒)
		fails += 1; print("FAIL idle-tail steps=", steps)
	# 双方0体力: 敌人保底攻击+玩家基础防御仍真实演出结算
	_start_group_battle("1v1", "clear", true)
	pl = gb.player(); en = gb.units[1]
	gb.debug_set_env("")
	pl["stam"] = 0.0; en["stam"] = 0.0
	en["queue"] = [{"act": "defend", "target": 0, "basic": true},
		{"act": "defend", "target": 0, "basic": true},
		{"act": "defend", "target": 0, "basic": true}]
	gb.selected.clear()
	ea0 = int(gb.stats.get("enemy_actions", 0))
	gb.execute_window()
	var has_atk := false
	for q in en["queue"]:
		if String(q["act"]) in ["quick", "heavy"]:
			has_atk = true
	steps = 0
	saw_enemy_act = false
	while steps < 200 and not gb.window_open and gb.result == "":
		gb.tick(0.05); steps += 1
		if String(en["state"]) == "act" and String(en["act"]) in ["quick", "heavy"]:
			saw_enemy_act = true
	if not has_atk or not saw_enemy_act:
		fails += 1; print("FAIL both-zero-enemy-attack has=", has_atk, " saw=", saw_enemy_act)
	# 战斗记录: 圆形感叹号/点击展开回滚+说明/再点收起(Hao 2026-12-24 22:55)
	if gb.battle_log.size() < 3:
		fails += 1; print("FAIL battle-log-lines ", gb.battle_log.size())
	gb._toggle_battle_log()
	if not gb.log_expanded or gb.battle_log_ui.phase != "open" or gb.battle_log_ui.cells.is_empty():
		fails += 1; print("FAIL battle-log-expand")
	var last_cell: String = String(gb.battle_log_ui.cells.back())
	gb.battle_log_ui.on_wheel.call(2)
	if gb.log_scroll < 1 or String(gb.battle_log_ui.cells.back()) == last_cell:  # 高难AI队列短日志行数随之变
		fails += 1; print("FAIL battle-log-scroll ", gb.log_scroll)
	gb._toggle_battle_log()
	if gb.log_expanded or gb.battle_log_ui.title != "!" or gb.battle_log_ui.size != Vector2(30, 30):
		fails += 1; print("FAIL battle-log-collapse")
	# 打断不清空剩余队列(硬直后继续, 不空转)
	pl["queue"] = [{"act": "quick", "target": 1}, {"act": "defend", "target": 1}]
	pl["state"] = "act"; pl["act"] = "quick"; pl["struck"] = false
	pl["immune_until"] = -1.0; pl["down"] = false
	en["x"] = float(pl["x"]) + 1.2; pl["facing"] = 1
	en["act"] = "quick"; en["target"] = 0; en["state"] = "act"; en["stam"] = 90.0
	gb._strike(en)
	if pl["queue"].size() != 2:
		fails += 1; print("FAIL interrupt-keeps-queue ", pl["queue"].size())
	# ---- 高难与成长曲线(Hao 2026-12-24 22:48): 不能割菜/打工换装 ----
	p14_weapon_tier = 0; p14_armor_tier = 0
	_start_group_battle("1v1", "clear", true)
	pl = gb.player(); en = gb.units[1]
	if float(en["hp"]) < 120.0 or float(en["prof"]) < 40.0:
		fails += 1; print("FAIL hard-enemy-stats hp=", en["hp"], " prof=", en["prof"])
	if String(pl["weapon"]) != "cheapblade":
		fails += 1; print("FAIL start-cheapblade ", pl["weapon"])
	# 开局弱装一刀 vs 换装后一刀(同体力)
	gb.debug_set_env("")
	pl["x"] = -0.7; en["x"] = 0.7; pl["facing"] = 1
	pl["stam"] = 100.0; pl["maxstam"] = 100.0
	pl["act"] = "quick"; pl["target"] = en["id"]; pl["state"] = "act"
	pl["cur_entry"] = {"ht_kind": "none"}
	en["state"] = "stance"; en["act"] = ""; en["dodge_until"] = -1.0
	en["hp"] = 500.0; en["maxhp"] = 500.0
	gb._strike(pl)
	var dmg_cheap := 500.0 - float(en["hp"])
	p14_weapon_tier = 2; p14_armor_tier = 2
	_start_group_battle("1v1", "clear", true)
	pl = gb.player(); en = gb.units[1]
	gb.debug_set_env("")
	pl["x"] = -0.7; en["x"] = 0.7; pl["facing"] = 1
	pl["stam"] = 100.0; pl["maxstam"] = 100.0
	pl["act"] = "quick"; pl["target"] = en["id"]; pl["state"] = "act"
	pl["cur_entry"] = {"ht_kind": "none"}
	en["state"] = "stance"; en["act"] = ""; en["dodge_until"] = -1.0
	en["hp"] = 500.0; en["maxhp"] = 500.0
	gb._strike(pl)
	var dmg_company := 500.0 - float(en["hp"])
	if dmg_company < dmg_cheap * 1.9:
		fails += 1; print("FAIL gear-growth ", dmg_cheap, " -> ", dmg_company)
	# 防具减伤: 公司防暴甲挨重攻明显少掉血; 无防具两三下重攻危险
	pl["hp"] = 100.0; pl["state"] = "stance"; pl["act"] = ""; pl["dodge_until"] = -1.0
	pl["x"] = -0.6; en["x"] = 0.6  # 敌人重攻射程内
	en["act"] = "heavy"; en["target"] = pl["id"]; en["state"] = "act"; en["facing"] = -1
	en["stam"] = 100.0; en["maxstam"] = 115.0; en["cur_entry"] = {"ht_kind": "none"}
	gb._strike(en)
	var taken_armored := 100.0 - float(pl["hp"])
	pl["armor_mult"] = 1.0; pl["hp"] = 100.0; pl["state"] = "stance"; pl["down"] = false; pl["act"] = ""; pl["dodge_until"] = -1.0; pl["immune_until"] = -1.0; en["stam"] = 100.0; pl["x"] = -0.6; en["x"] = 0.6  # 击退后复位
	gb._strike(en)
	var taken_bare := 100.0 - float(pl["hp"])
	if taken_bare < 24.0 or taken_armored > taken_bare * 0.75:
		fails += 1; print("FAIL armor-mult bare=", taken_bare, " armored=", taken_armored)
	# 打工闭环: 挣钱/耗时间/每日一次; 买太刀换档
	p14_weapon_tier = 0; p14_armor_tier = 0
	p14_clock = 1440 * 3 + 600  # 上午, 避免打工跨天误判每日一次
	p14_jobs_done.clear()
	var money0 := p14_money; var clock0 := p14_clock
	cur_shop = "-13.6"
	_do_job(JOB_DEFS["-13.6"][0])
	if p14_money != money0 + 18 or p14_clock != clock0 + 120:
		fails += 1; print("FAIL job-pay money=", p14_money, " clock=", p14_clock)
	_do_job(JOB_DEFS["-13.6"][0])
	if p14_money != money0 + 18:
		fails += 1; print("FAIL job-daily-once")
	p14_money = 200; cur_shop = "-23.8"
	_buy("weapon1", 180)
	if p14_weapon_tier != 1 or p14_money != 20:
		fails += 1; print("FAIL buy-katana tier=", p14_weapon_tier, " money=", p14_money)
	p14_weapon_tier = 0; p14_armor_tier = 0
	# ---- 武器耐久(Hao 2026-12-24 22:57): 磨损/阶梯衰减/维修/存档 ----
	p14_weapon_dur = 100.0
	_start_group_battle("1v1", "clear", true)
	pl = gb.player(); en = gb.units[1]
	gb.debug_set_env("")
	pl["x"] = -0.7; en["x"] = 0.7; pl["facing"] = 1
	pl["stam"] = 100.0; pl["maxstam"] = 100.0
	pl["act"] = "quick"; pl["target"] = en["id"]; pl["state"] = "act"
	pl["cur_entry"] = {"ht_kind": "none"}
	en["state"] = "stance"; en["act"] = ""; en["dodge_until"] = -1.0
	en["hp"] = 500.0; en["maxhp"] = 500.0
	gb._strike(pl)
	var dmg_sharp := 500.0 - float(en["hp"])
	if float(pl["weapon_dur"]) >= 99.0:
		fails += 1; print("FAIL dur-wear-on-hit ", pl["weapon_dur"])  # 廉价刀命中磨损1.92
	pl["weapon_dur"] = 10.0  # 钝刀: 攻击阶梯降到0.58
	en["hp"] = 500.0; en["state"] = "stance"; en["act"] = ""; en["down"] = false
	pl["x"] = -0.7; en["x"] = 0.7; pl["stam"] = 100.0; pl["state"] = "act"; pl["act"] = "quick"
	gb._strike(pl)
	var dmg_dull := 500.0 - float(en["hp"])
	if dmg_dull > dmg_sharp * 0.65 or dmg_dull <= 0.0:
		fails += 1; print("FAIL dur-dull-dmg sharp=", dmg_sharp, " dull=", dmg_dull)
	if gb.dur_mult({"weapon_dur": 0.0}) != 0.40 or gb.dur_mult({"weapon_dur": 60.0}) != 1.0:
		fails += 1; print("FAIL dur-tiers")
	# 被格挡磨损更狠 + 格挡方也磨
	pl["weapon_dur"] = 100.0; en["weapon_dur"] = 100.0
	en["hp"] = 500.0; en["down"] = false; en["state"] = "act"; en["act"] = "defend"
	en["defend_start"] = gb.time; en["immune_until"] = -1.0
	pl["x"] = -0.7; en["x"] = 0.7; pl["stam"] = 100.0; pl["state"] = "act"; pl["act"] = "heavy"
	gb._strike(pl)
	if float(pl["weapon_dur"]) > 100.0 - 2.5 * 1.6 * 1.6 + 0.01 or float(en["weapon_dur"]) >= 100.0:
		fails += 1; print("FAIL dur-block-wear pl=", pl["weapon_dur"], " en=", en["weapon_dur"])
	# 维修按磨损计价 + 存档保留
	p14_weapon_tier = 0; p14_weapon_dur = 40.0; p14_money = 100; rep_zhou_rel = 0; rep_choice = ""
	if _repair_cost() != 21:  # 60磨损*0.35
		fails += 1; print("FAIL repair-cost ", _repair_cost())
	cur_shop = "-23.8"; _repair_weapon()
	if p14_weapon_dur != 100.0 or p14_money != 79:
		fails += 1; print("FAIL repair-apply dur=", p14_weapon_dur, " money=", p14_money)
	p14_weapon_dur = 33.0; story_dead = true; _p14_save(); p14_weapon_dur = 100.0; _p14_load()
	if absf(p14_weapon_dur - 33.0) > 0.01:
		fails += 1; print("FAIL dur-save-load ", p14_weapon_dur)
	p14_weapon_tier = 0; p14_armor_tier = 0; p14_weapon_dur = 100.0
	print("CARDTEST ", "PASS" if fails == 0 else "FAIL %d" % fails,
		" deck/hand/no-intent/4types/swap/discard/reshuffle/stam/interrupt/example",
		" +V1.1 atk-mult/regen/no-bands/counter-ring/env-cards/explore-cap/preview",
		" +hands pair/straight-chain/same/triple +log/empty-clash/flow")
	get_tree().quit()

func _run_c2framedemo(delta: float) -> void:
	# V3验收: 两人各一场真实1V1连续交锋(每场三轮牌局), 覆盖敌人
	# 闪避/格挡/普通攻击/重攻击/受击/破防 + 终结倒地; 捕获12fps拼视频
	if carddemo_stage == 0:
		story_dead = true; p14_stage = 5; p14_hp = 100.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		if "--c2v3r09" in OS.get_cmdline_user_args():
			_start_group_battle("1v1", "rain", false, BT_ARENA_X, 0.0, "street", ["reclaimworker"])
			carddemo_stage = 101; carddemo_t = 15.0; demo_frame = 150; return
		_start_group_battle("1v1", "rain", false, BT_ARENA_X, 0.0, "street", ["contractguard"])
		carddemo_stage = 1; carddemo_t = 0.0; demo_frame = 0; return
	carddemo_t += delta
	var t := carddemo_t
	var seg := 0 if t < 15.0 else 1
	var lt := fmod(t, 15.0)
	if seg == 1 and carddemo_stage < 100:
		_start_group_battle("1v1", "rain", false, BT_ARENA_X, 0.0, "street", ["reclaimworker"])
		carddemo_stage = 101
	var base := 0 if seg == 0 else 100
	var rounds := [
		[1.0, ["defend", "quick", "heavy"], ["dodge", "defend", "quick"]],
		[4.8, ["quick", "defend", "heavy"], ["heavy", "quick", "defend"]],
		[8.6, ["heavy"], ["defend"]],
		[11.8, ["quick"], ["quick"]]]
	for ri in rounds.size():
		var r: Array = rounds[ri]
		if carddemo_stage == base + 1 + ri and lt >= float(r[0]) and group_battle.window_open:
			for u in group_battle.units:
				u["hp"] = 900.0; u["maxhp"] = 900.0; u["stam"] = 100.0; u["maxstam"] = 100.0
			if ri == 3:
				group_battle.units[1]["hp"] = 1.0
			for a in r[1]:
				group_battle.queue_player(a)
			group_battle.units[1]["queue"] = []
			for a in r[2]:
				group_battle.units[1]["queue"].append({"act": a, "target": 0})
			group_battle.execute_window(); carddemo_stage = base + 2 + ri
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	if int(t * 10.0) != int((t - delta) * 10.0) and t <= 30.0:
		demo_frame += 1
		get_viewport().get_texture().get_image().save_png("res://capture/c2v3_%03d.png" % demo_frame)
	if t >= 30.0:
		print("C2FRAMEDEMO DONE stage=", carddemo_stage, " stats=", group_battle.stats); get_tree().quit()

func _run_carddemo(delta: float) -> void:
	# 生死牌局V1.1演示: 对子/顺子真衔接/同类三剑/三条 各打一遍, 截帧拼视频;
	# 决策图含攻击倍率+环境卡+cel牌面(标杆V2, 无距离档)
	if carddemo_stage == 0:
		story_dead = true; p14_stage = 5; p14_hp = 100.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		_start_group_battle("1v1", "rain", true)
		group_battle.set_weather("rain", false, 0.50)
		carddemo_stage = 1; carddemo_t = 0.0
		return
	carddemo_t += delta
	var t := carddemo_t
	var segs := [
		{"hand": [["quick", 7], ["defend", 5], ["heavy", 8], ["dodge", 4], ["quick", 9]],
			"sel": [0, 1, 2], "stam": 82.0, "env": "rain"},   # 对子 PAIR(雨夜盾5+2=7)
		{"hand": [["quick", 7], ["defend", 7], ["heavy", 8], ["dodge", 4], ["quick", 9]],
			"sel": [0, 2, 4], "stam": 90.0, "env": ""},        # 顺子 STRAIGHT
		{"hand": [["quick", 3], ["quick", 6], ["quick", 9], ["defend", 4], ["dodge", 5]],
			"sel": [0, 1, 2], "stam": 56.0, "env": ""},        # 同类 SAME 三剑(体力链56→53→51→48验收)
		{"hand": [["quick", 7], ["heavy", 7], ["defend", 7], ["dodge", 4], ["quick", 9]],
			"sel": [0, 1, 2], "stam": 45.0, "env": ""},        # 三条 TRIPLE 低体力满倍率
	]
	var seg := int(t / 5.0)
	if seg < 4 and carddemo_stage == seg + 1:
		var cfg: Dictionary = segs[seg]
		group_battle.window_open = true
		group_battle.exec_t = 0.0
		group_battle.chain_active = false
		for u in group_battle.units:
			u["hp"] = 900.0; u["maxhp"] = 900.0
			u["stam"] = float(cfg["stam"]) if u["is_player"] else 90.0
			u["maxstam"] = 100.0; u["queue"] = []; u["state"] = "idle"; u["act"] = ""
		if seg == 2:  # 血条海报粗体验收值: 生命85/100 体力56/56
			group_battle.units[0]["hp"] = 85.0; group_battle.units[0]["maxhp"] = 100.0
			group_battle.units[0]["maxstam"] = 56.0
		group_battle.units[1]["queue"] = [{"act": "quick", "target": 0},
			{"act": "heavy", "target": 0}, {"act": "defend", "target": 0, "basic": true}]
		group_battle.debug_set_env(String(cfg["env"]))
		group_battle.card_queue.clear(); group_battle.card_t = 0.0
		group_battle.card_root.visible = false  # 演示不让天气卡遮敌人
		group_battle.menu_t = 1.0; group_battle.menu_root.position.y = 0.0
		group_battle.debug_set_hand(cfg["hand"])
		for i in cfg["sel"]:
			group_battle.toggle_card(int(i))
		group_battle._refresh_ui()
		carddemo_stage = 50 + seg
	if seg < 4 and carddemo_stage == 50 + seg and fmod(t, 5.0) >= 0.5:
		if seg == 0:
			get_viewport().get_texture().get_image().save_png("res://card-decision.png")
		elif seg == 1:
			get_viewport().get_texture().get_image().save_png("res://card-decision-straight.png")
		elif seg == 2:
			get_viewport().get_texture().get_image().save_png("res://card-decision-same.png")
		carddemo_stage = 60 + seg
	if seg < 4 and carddemo_stage == 60 + seg and fmod(t, 5.0) >= 1.4:
		group_battle.execute_window()
		carddemo_stage = seg + 2
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	if int(t * 12.0) != int((t - delta) * 12.0) and t <= 20.0:
		get_viewport().get_texture().get_image().save_png("res://capture/card_%03d.png" % int(t * 12.0))
	if t >= 20.0:
		print("CARDDEMO DONE")
		get_tree().quit()

func _run_battlecamdemo(delta: float) -> void:
	# Hao 2026-12-24 22:51 验收: 街道->入战推近(人物约1/3高)->背景降饱和压暗
	# +右上角轮廓光->环境音消掉只留BGM/音效; 截帧拼 battle-cam.gif/mp4
	if carddemo_stage == 0:
		story_dead = true; p14_stage = 5; p14_hp = 100.0
		hero_level = 0; hero_x = BT_ARENA_X - 1.6; indoor_factor = 0.0
		_wx_set("rain", true); p14_clock = 21 * 60 + 30
		_unlock_audio(); _apply_level_visibility()
		DirAccess.make_dir_recursive_absolute("res://capture")
		carddemo_stage = 1; carddemo_t = 0.0
		return
	carddemo_t += delta
	var t := carddemo_t
	if carddemo_stage == 1 and t >= 0.8:
		_start_group_battle("1v1", "rain", true)
		group_battle.set_weather("rain", false, 0.50)
		group_battle.debug_set_hand([["quick", 7], ["defend", 7], ["heavy", 8], ["dodge", 4], ["quick", 9]])
		for i in [0, 1, 2]:
			group_battle.toggle_card(i)
		group_battle.card_root.visible = false  # 演示不让环境卡遮敌人
		group_battle._refresh_ui()
		carddemo_stage = 2
	if carddemo_stage == 2 and t >= 2.6:
		get_viewport().get_texture().get_image().save_png("res://battle-cam.png")
		print("BATTLECAM decision cam_z=", battle_cam_z, " battle_cam=", battle_cam,
			" sat=", env_ref.adjustment_saturation if env_ref else -1,
			" traffic_db=", (amb_players["traffic_bed"] as Node).get("volume_db"),
			" rain_db=", rain_player.volume_db, " bgm_db=", bt_music.volume_db)
		carddemo_stage = 3
	if carddemo_stage == 3 and t >= 3.2:
		group_battle.execute_window()
		carddemo_stage = 4
	if carddemo_stage == 4 and t >= 6.4:
		get_viewport().get_texture().get_image().save_png("res://battle-cam-clash.png")
		print("BATTLECAM clash cam_z=", battle_cam_z,
			" traffic_db=", (amb_players["traffic_bed"] as Node).get("volume_db"),
			" rain_db=", rain_player.volume_db, " bgm_db=", bt_music.volume_db,
			" rim_r=", group_battle.units[0].get("rim_wr"), "/", group_battle.units[1].get("rim_wr"),
			" rim_l=", group_battle.units[0].get("rim_wl"), "/", group_battle.units[1].get("rim_wl"))
		carddemo_stage = 5
	if battle_active:
		_update_battle(delta)
		group_battle.card_root.visible = false
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	if int(t * 15.0) != int((t - delta) * 15.0) and t <= 7.2:
		get_viewport().get_texture().get_image().save_png("res://capture/bcam_%03d.png" % int(t * 15.0))
	if t >= 7.2:
		print("BATTLECAMDEMO DONE")
		get_tree().quit()

func _run_flowdemo(delta: float) -> void:
	# Hao 2026-12-24 22:41 验收演示: 正常三对三一轮 + 玩家0体力不出牌一轮
	# (敌人照常进攻) + 战斗日志展开滚轮回滚; 截帧拼 flow-demo.mp4
	if carddemo_stage == 0:
		story_dead = true; p14_stage = 5; p14_hp = 100.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		_start_group_battle("1v1", "rain", true)
		group_battle.set_weather("rain", false, 0.50)
		carddemo_stage = 1; carddemo_t = 0.0
		return
	carddemo_t += delta
	var t := carddemo_t
	var seg := int(t / 5.0)
	if seg < 2 and carddemo_stage == seg + 1:
		group_battle.window_open = true
		group_battle.exec_t = 0.0
		group_battle.chain_active = false
		for u in group_battle.units:
			u["hp"] = 900.0; u["maxhp"] = 900.0; u["maxstam"] = 100.0
			u["queue"] = []; u["state"] = "idle"; u["act"] = ""; u["down"] = false
		group_battle.player()["stam"] = 90.0 if seg == 0 else 0.0
		group_battle.units[1]["stam"] = 90.0
		group_battle.units[1]["queue"] = [{"act": "quick", "target": 0},
			{"act": "heavy", "target": 0}, {"act": "quick", "target": 0}]
		group_battle.debug_set_env("")
		group_battle.card_queue.clear(); group_battle.card_t = 0.0
		group_battle.card_root.visible = false
		group_battle.menu_t = 1.0; group_battle.menu_root.position.y = 0.0
		group_battle.debug_set_hand([["quick", 7], ["defend", 7], ["heavy", 8], ["dodge", 4], ["quick", 9]])
		if seg == 0:
			for i in [0, 1, 2]:
				group_battle.toggle_card(i)
		group_battle.log_line = "演示一: 正常三对三" if seg == 0 else "演示二: 玩家0体力不出牌, 敌人照常进攻"
		group_battle._refresh_ui()
		carddemo_stage = 50 + seg
	if seg < 2 and carddemo_stage == 50 + seg and fmod(t, 5.0) >= 1.0:
		group_battle.execute_window()
		carddemo_stage = seg + 2
	if seg == 2 and carddemo_stage == 3:
		group_battle._toggle_battle_log()
		group_battle.log_line = "演示三: 日志展开回滚"
		carddemo_stage = 4
	if seg == 2 and carddemo_stage == 4:
		var lt := fmod(t, 5.0)
		group_battle.log_scroll = clampi(int(lt * 1.6), 0, maxi(0, group_battle.battle_log.size() - 8))
		group_battle._refresh_battle_log()
		if lt >= 2.0 and lt < 2.0 + delta * 1.5:
			get_viewport().get_texture().get_image().save_png("res://battle-log-expanded.png")
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	if int(t * 12.0) != int((t - delta) * 12.0) and t <= 15.0:
		get_viewport().get_texture().get_image().save_png("res://capture/flow_%03d.png" % int(t * 12.0))
	if t >= 15.0:
		print("FLOWDEMO DONE log_lines=", group_battle.battle_log.size(),
			" enemy_actions=", group_battle.stats.get("enemy_actions"),
			" player_hp=", group_battle.player()["hp"])
		get_tree().quit()

func _run_geardemo(delta: float) -> void:
	# 高难成长演示(Hao 2026-12-24): 同手牌同敌人队列, 开局弱装 vs 换装后
	# 真实血量(玩家100/清道夫130), 截帧拼 gear-demo.mp4
	if carddemo_stage == 0:
		story_dead = true; p14_stage = 5; p14_hp = 100.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		carddemo_stage = 1; carddemo_t = 0.0
		return
	carddemo_t += delta
	var t := carddemo_t
	var seg := int(t / 6.0)
	if seg < 2 and carddemo_stage == seg + 1:
		if seg == 1:
			print("GEARDEMO WEAK player_hp=", group_battle.player()["hp"],
				" enemy_hp=", group_battle.units[1]["hp"])
		p14_weapon_tier = 0 if seg == 0 else 2
		p14_armor_tier = 0 if seg == 0 else 2
		p14_hp = 100.0
		_start_group_battle("1v1", "rain", true)
		group_battle.set_weather("rain", false, 0.50)
		group_battle.player()["stam"] = 90.0; group_battle.player()["maxstam"] = 100.0
		group_battle.units[1]["stam"] = 90.0
		group_battle.units[1]["queue"] = [{"act": "quick", "target": 0},
			{"act": "heavy", "target": 0}, {"act": "quick", "target": 0}]
		group_battle.debug_set_env("")
		group_battle.debug_set_hand([["quick", 7], ["defend", 7], ["heavy", 8], ["dodge", 4], ["quick", 9]])
		for i in [0, 1, 2]:
			group_battle.toggle_card(i)
		group_battle.log_line = "开局: 廉价直刀+无防具, 打清道夫吃力" if seg == 0 \
			else "换装后: 公司制式刃+防暴甲, 同一轮明显变强"
		group_battle._refresh_ui()
		carddemo_stage = 50 + seg
	if seg < 2 and carddemo_stage == 50 + seg and fmod(t, 6.0) >= 1.2:
		group_battle.execute_window()
		carddemo_stage = seg + 2
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	if int(t * 12.0) != int((t - delta) * 12.0) and t <= 12.0:
		get_viewport().get_texture().get_image().save_png("res://capture/gear_%03d.png" % int(t * 12.0))
	if t >= 12.0:
		print("GEARDEMO DONE player_hp=", group_battle.player()["hp"],
			" enemy_hp=", group_battle.units[1]["hp"])
		get_tree().quit()

func _run_scavdemo(delta: float) -> void:
	# 清道夫三型验收演示: 白甲盾/脉冲/电弧各一场脚本交锋, 截帧拼 GIF
	var scs := ["scavshield", "scavpulse", "scavarc"]
	if scavdemo_stage == 0:
		story_dead = true; p14_stage = 5; p14_hp = 100.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		scavdemo_stage = 1; scavdemo_t = 0.0
		return
	scavdemo_t += delta
	var seg := int(scavdemo_t / 6.0)
	if seg < 3 and scavdemo_stage == seg + 1:
		_start_group_battle(scs[seg], "rain", true)
		group_battle.set_weather("rain", false, 0.50)
		for u in group_battle.units:
			u["hp"] = 900.0; u["maxhp"] = 900.0; u["stam"] = 200.0
		# 扑克牌型演示: 玩家顺子 vs 敌人对子双快攻
		group_battle.units[0]["queue"] = [{"act": "quick", "target": 1},
			{"act": "defend", "target": 1}, {"act": "heavy", "target": 1},
			{"act": "dodge", "target": 1}]
		group_battle.units[1]["queue"] = [{"act": "quick", "target": 0},
			{"act": "quick", "target": 0}]
		group_battle._refresh_ui()
		scavdemo_stage += 1
	if seg < 3 and scavdemo_stage == seg + 2 and fmod(scavdemo_t, 6.0) >= 2.0 \
			and fmod(scavdemo_t, 6.0) < 2.0 + delta * 1.5:
		var pl2: Dictionary = group_battle.units[0]
		var en2: Dictionary = group_battle.units[1]
		en2["delay"] = 0.35
		group_battle.window_open = true
		group_battle.execute_window()
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	var t := scavdemo_t
	if int(t * 12.0) != int((t - delta) * 12.0) and t <= 18.0:
		get_viewport().get_texture().get_image().save_png(
			"res://capture/scav_%03d.png" % int(t * 12.0))
	for shot in [[0.6, "scav-shield-decision"], [6.6, "scav-pulse-decision"],
			[12.6, "scav-arc-decision"]]:
		if absf(t - float(shot[0])) < delta * 0.6:
			get_viewport().get_texture().get_image().save_png(
				"res://%s.png" % String(shot[1]))
	if t >= 18.0:
		print("SCAVDEMO DONE")
		get_tree().quit()

func _run_bossdemo(delta: float) -> void:
	# BOSS验收演示: 常服变身开场 -> 决策图 -> 连斩/齐劈/刃墙格挡/受击倒地
	if bossdemo_stage == 0:
		story_dead = true
		p14_stage = 5
		p14_hp = 100.0
		_start_group_battle("boss", "rain", true)
		group_battle.set_weather("rain", false, 0.50)
		for u in group_battle.units:
			u["hp"] = 900.0
			u["maxhp"] = 900.0
			u["stam"] = 200.0
		bossdemo_stage = 1
		bossdemo_t = 0.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		return
	bossdemo_t += delta
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	# 变身3.4s后进决策; 随后每3.2s一轮脚本交锋
	var phases := ["slash", "heavy", "block", "hitdown"]
	var idx := bossdemo_stage - 1
	if idx < phases.size() and bossdemo_t >= 4.6 + idx * 3.4:
		var kind: String = phases[idx]
		var pl: Dictionary = group_battle.units[0]
		var en: Dictionary = group_battle.units[1]
		for u in [pl, en]:
			u["state"] = "idle"; u["act"] = ""; u["act_t"] = 0.0
			u["queue"] = []; u["down"] = false; u["delay"] = 0.0
			u["z"] = 0.0; u["home_z"] = 0.0
			u["stam"] = 200.0; u["hp"] = 900.0; u["reserve"] = 0
		pl["x"] = -0.85; en["x"] = 0.85
		pl["facing"] = 1; en["facing"] = -1
		match kind:
			"slash":
				en["queue"] = [{"act": "quick", "target": 0}, {"act": "quick", "target": 0}]
				pl["queue"] = [{"act": "dodge", "target": 1}]
				pl["delay"] = 0.12
			"heavy":
				en["queue"] = [{"act": "heavy", "target": 0}]
				pl["queue"] = [{"act": "defend", "target": 1}]
				pl["delay"] = 0.55
			"block":
				pl["queue"] = [{"act": "quick", "target": 1}, {"act": "heavy", "target": 1}]
				en["queue"] = [{"act": "defend", "target": 0}]
			"hitdown":
				pl["queue"] = [{"act": "heavy", "target": 1}]
				en["queue"] = [{"act": "quick", "target": 0}]
				en["delay"] = 0.55
				en["hp"] = 20.0
				en["maxhp"] = 900.0
		group_battle.window_open = true
		group_battle.execute_window()
		group_battle.log_line = {"slash": "BOSS · 六臂连斩", "heavy": "BOSS · 六刃齐劈",
			"block": "BOSS · 刃墙格挡", "hitdown": "BOSS · 受击倒地"}[kind]
		group_battle._refresh_ui()
		bossdemo_stage += 1
	var t := bossdemo_t
	if int(t * 12.0) != int((t - delta) * 12.0) and t <= 19.0:
		get_viewport().get_texture().get_image().save_png(
			"res://capture/boss_%03d.png" % int(t * 12.0))
	for shot in [[1.2, "boss-transform-mid"], [3.0, "boss-transform-burst"],
			[4.2, "boss-decision"], [5.6, "boss-slash"], [9.2, "boss-heavy"],
			[12.4, "boss-block"], [15.8, "boss-hitdown"]]:
		if absf(t - float(shot[0])) < delta * 0.6:
			get_viewport().get_texture().get_image().save_png(
				"res://%s.png" % String(shot[1]))
	if t >= 19.0:
		print("BOSSDEMO DONE stats=", group_battle.stats,
			" no_escape=", group_battle.no_escape,
			" boss_frame=", group_battle.frame_name(group_battle.units[1]),
			" frozen_blocked=", frozen_old_blocked)
		get_tree().quit()

func _run_dodgedemo(delta: float) -> void:
	# 闪避展示(Hao 2026-12-24): 雨夜湿地, 清道夫重斩贴身, 主角闪避擦身
	# 多重残影/衣摆随动/水花/刀风线/落地刹停, 数值判定不变
	if dodgedemo_stage == 0:
		story_dead = true
		p14_stage = 5
		p14_hp = 90.0
		_start_group_battle("1v1", "rain")
		group_battle.set_weather("rain", false, 0.50)  # 湿地水花但不滑倒(>0.55才滑)
		for u in group_battle.units:
			u["hp"] = 400.0
			u["maxhp"] = 400.0
		group_battle.ui_log.visible = true
		group_battle.ui_log.position = Vector2(300, 58)
		group_battle.ui_log.add_theme_font_size_override("font_size", 15)
		dodgedemo_stage = 1
		dodgedemo_t = 0.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		return
	dodgedemo_t += delta
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	# 两轮: 重斩擦身闪避 -> 快攻连闪, 间隔重置站位
	for round_i in 2:
		var t0 := 1.0 + round_i * 3.2
		if dodgedemo_stage == 1 + round_i and dodgedemo_t >= t0:
			var pl: Dictionary = group_battle.units[0]
			var en: Dictionary = group_battle.units[1]
			for u in [pl, en]:
				u["state"] = "idle"; u["act"] = ""; u["act_t"] = 0.0
				u["queue"] = []; u["down"] = false; u["delay"] = 0.0
				u["z"] = 0.0; u["home_z"] = 0.0
				u["stam"] = 100.0; u["hp"] = 400.0; u["reserve"] = 0
			pl["x"] = -0.75; en["x"] = 0.75
			pl["facing"] = 1; en["facing"] = -1
			if round_i == 0:
				en["queue"] = [{"act": "heavy", "target": 0}]
				pl["queue"] = [{"act": "dodge", "target": 1},
					{"act": "quick", "target": 1}]
				pl["delay"] = 0.30  # 刀锋临身才闪, 擦身而过
			else:
				en["queue"] = [{"act": "quick", "target": 0},
					{"act": "quick", "target": 0}]
				pl["queue"] = [{"act": "dodge", "target": 1}]
				pl["delay"] = 0.10
			group_battle.window_open = true
			group_battle.execute_window()
			group_battle.log_line = "闪避 · 擦身" if round_i == 0 else "闪避 · 连闪"
			group_battle._refresh_ui()
			dodgedemo_stage += 1
	var t := dodgedemo_t
	if int(t * 20.0) != int((t - delta) * 20.0) and t <= 7.6:
		get_viewport().get_texture().get_image().save_png(
			"res://capture/dodge_%03d.png" % int(t * 20.0))
	if t >= 7.6:
		print("DODGEDEMO DONE stats=", group_battle.stats,
			" frozen_blocked=", frozen_old_blocked)
		get_tree().quit()

func _run_fourcmdemo(delta: float) -> void:
	# 四指令验收演示: 快攻/重攻破防/防御格挡/防御招架反击/闪避/空槽应急/留力回体力
	if fourcmdemo_stage == 0:
		story_dead = true
		p14_stage = 5
		p14_hp = 90.0
		_start_group_battle("1v1", "clear")
		group_battle.set_weather("clear", false, 0.0)  # 干地面演示, 不滑倒
		for u in group_battle.units:
			u["hp"] = 400.0
			u["maxhp"] = 400.0
		group_battle.ui_log.visible = true
		group_battle.ui_log.position = Vector2(300, 58)
		group_battle.ui_log.add_theme_font_size_override("font_size", 15)
		fourcmdemo_stage = 1
		fourcmdemo_t = 0.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		return
	fourcmdemo_t += delta
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	var phases := ["quick", "break", "guard", "parry", "dodge", "emerg", "regen"]
	var names := {"quick": "快攻", "break": "重攻破防", "guard": "防御 · 普通格挡",
		"parry": "防御 · 精准招架反击", "dodge": "闪避拉开",
		"emerg": "空槽应急防御", "regen": "留空槽回合末回体力"}
	var idx := fourcmdemo_stage - 1
	if idx < phases.size() and fourcmdemo_t >= 1.0 + idx * 2.9:
		var kind: String = phases[idx]
		var pl: Dictionary = group_battle.units[0]
		var en: Dictionary = group_battle.units[1]
		for u in [pl, en]:
			u["state"] = "idle"; u["act"] = ""; u["act_t"] = 0.0
			u["queue"] = []; u["down"] = false; u["delay"] = 0.0
			u["z"] = 0.0; u["home_z"] = 0.0
			u["stam"] = 100.0; u["hp"] = 400.0; u["reserve"] = 0
		pl["x"] = -0.75; en["x"] = 0.75
		pl["facing"] = 1; en["facing"] = -1
		match kind:
			"quick":
				pl["queue"] = [{"act": "quick", "target": 1}, {"act": "quick", "target": 1}]
				en["queue"] = [{"act": "quick", "target": 0}]
			"break":
				pl["queue"] = [{"act": "heavy", "target": 1}]
				en["queue"] = [{"act": "defend", "target": 0}]
				en["delay"] = 0.18  # 防御稍晚起: 重攻0.68s命中时elapsed~0.50
				# 已过精准窗(<=0.445)但防御未结束=普通格挡被砸开破防(粗帧率也稳)
				pl["delay"] = 0.0
			"guard":
				pl["queue"] = [{"act": "defend", "target": 1}]
				en["queue"] = [{"act": "quick", "target": 0}]
				en["delay"] = 0.42
			"parry":
				pl["queue"] = [{"act": "defend", "target": 1}]
				en["queue"] = [{"act": "quick", "target": 0}]
			"dodge":
				pl["queue"] = [{"act": "dodge", "target": 1}, {"act": "quick", "target": 1}]
				en["queue"] = [{"act": "heavy", "target": 0}]
			"emerg":
				pl["queue"] = [{"act": "quick", "target": 1}]  # 留3空槽
				en["queue"] = [{"act": "quick", "target": 0}, {"act": "quick", "target": 0}]
				en["delay"] = 0.8
				fourcmdemo_emerg_done = false
			"regen":
				pl["stam"] = 50.0
				pl["queue"] = [{"act": "quick", "target": 1}]  # 留3空槽回18
				en["queue"] = [{"act": "defend", "target": 0}]
		group_battle.window_open = true
		group_battle.execute_window()
		group_battle.log_line = names[kind]
		group_battle._refresh_ui()
		fourcmdemo_stage += 1
	# 应急阶段: 敌人第二刀来临前点应急防御
	if fourcmdemo_stage == 7 and not fourcmdemo_emerg_done \
			and fourcmdemo_t >= 1.0 + 5 * 2.9 + 1.05:
		group_battle.queue_player("defend")
		fourcmdemo_emerg_done = true
	var t := fourcmdemo_t
	if int(t * 10.0) != int((t - delta) * 10.0) and t <= 21.6:
		get_viewport().get_texture().get_image().save_png(
			"res://capture/fourcmdemo_%03d.png" % int(t * 10.0))
	for shot in [[1.35, "fourcmd-quick"], [4.9, "fourcmd-break"],
			[7.6, "fourcmd-guard"], [10.5, "fourcmd-parry"],
			[13.4, "fourcmd-dodge"], [16.9, "fourcmd-emerg"],
			[21.0, "fourcmd-regen"]]:
		if absf(t - float(shot[0])) < delta * 0.6:
			get_viewport().get_texture().get_image().save_png(
				"res://%s.png" % String(shot[1]))
	if t >= 21.6:
		print("FOURCMDEMO DONE stats=", group_battle.stats,
			" player_stam=", group_battle.player()["stam"],
			" last_regen=", group_battle.player()["last_regen"])
		get_tree().quit()

func _run_p21ddemo(delta: float) -> void:
	# 四指令验收: 四牌/4时间槽(重攻2槽)/远距自动接近/闪避拉开/留空槽/撤退
	if p21ddemo_stage == 0:
		story_dead = true
		p14_stage = 5
		_start_group_battle("1v1")
		for u in group_battle.units:
			u["hp"] = 400.0; u["maxhp"] = 400.0
		group_battle.units[0]["x"] = -2.8  # 远距开局
		group_battle.units[1]["x"] = 1.8
		group_battle.units[1]["queue"] = []
		group_battle.log_line = "决策 · 排牌或直接交锋"
		group_battle._refresh_ui()
		p21ddemo_stage = 1
		p21ddemo_t = 0.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		return
	p21ddemo_t += delta
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	var t := p21ddemo_t
	if p21ddemo_stage == 1 and t >= 1.6:
		group_battle.hover_act = "heavy"
		group_battle.queue_player("heavy")  # 2槽
		p21ddemo_stage = 2
	elif p21ddemo_stage == 2 and t >= 2.2:
		group_battle.queue_player("quick")
		group_battle.queue_player("defend")  # 2+1+1=4槽满
		p21ddemo_stage = 3
	elif p21ddemo_stage == 3 and t >= 3.4:
		group_battle.hover_act = ""
		group_battle.execute_window()  # 远距自动接近(占时)后重斩
		p21ddemo_stage = 4
	elif p21ddemo_stage == 4 and group_battle.window_open and t >= 6.6:
		group_battle.queue_player("dodge")  # 闪避拉开距离
		group_battle.queue_player("defend")
		group_battle.execute_window()
		p21ddemo_stage = 5
	elif p21ddemo_stage == 5 and group_battle.window_open and t >= 9.4:
		group_battle.queue_player("quick")  # 只排1槽, 留3空槽应对意外
		p21ddemo_stage = 6
	elif p21ddemo_stage == 6 and t >= 11.0:
		group_battle.try_escape()  # 主动撤退结束战斗
		p21ddemo_stage = 7
	if int(t * 12.0) != int((t - delta) * 12.0) and t <= 12.2:
		get_viewport().get_texture().get_image().save_png(
			"res://capture/p21ddemo_%03d.png" % int(t * 12.0))
	for shot in [[1.3, "battle-simple-decision"], [2.9, "battle-simple-slots"],
			[4.1, "battle-simple-approach"], [5.6, "battle-simple-clash"],
			[10.2, "battle-simple-empty"], [11.6, "battle-simple-escape"]]:
		if absf(t - float(shot[0])) < delta * 0.6:
			get_viewport().get_texture().get_image().save_png(
				"res://%s.png" % String(shot[1]))
	if t >= 12.2:
		print("P21DDEMO DONE stats=", group_battle.stats, " result=", group_battle.result,
			" slots=", group_battle.slots_used(group_battle.player()))
		get_tree().quit()

func _run_stancedemo(delta: float) -> void:
	# 对峙步法验收: 双方出招前慢速进退/呼吸/刀尖微晃, 末段主角出刀衔接
	if stancedemo_stage == 0:
		story_dead = true
		p14_stage = 5
		_start_group_battle("1v1")
		for u in group_battle.units:
			u["hp"] = 400.0
			u["maxhp"] = 400.0
		stancedemo_stage = 1
		stancedemo_t = 0.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		return
	stancedemo_t += delta
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	var t := stancedemo_t
	if stancedemo_stage == 1 and t >= 5.4:
		group_battle.queue_player("heavy")
		group_battle.execute_window()
		stancedemo_stage = 2
	if int(t * 12.0) != int((t - delta) * 12.0) and t <= 7.6:
		get_viewport().get_texture().get_image().save_png(
			"res://capture/stancedemo_%03d.png" % int(t * 12.0))
	if absf(t - 3.0) < delta * 0.6:
		get_viewport().get_texture().get_image().save_png("res://battle-stance.png")
	if t >= 7.6:
		print("STANCEDEMO DONE stats=", group_battle.stats, " cam_shake=", cam_shake)
		get_tree().quit()

func _run_guarddemo(delta: float) -> void:
	# P2-1B 格挡/招架/破防专项验收: 三种结果各两次, 正常速度连续演示
	# 参考 Meifumado: 灰半透明刀影/接触点小火花/双方分离; 入战侧逆光单面轮廓
	if guarddemo_stage == 0:
		story_dead = true
		p14_stage = 5
		_start_group_battle("1v1")
		for u in group_battle.units:
			u["hp"] = 400.0
			u["maxhp"] = 400.0
		group_battle.ui_log.visible = true
		group_battle.ui_log.position = Vector2(10, 6)
		group_battle.ui_log.add_theme_font_size_override("font_size", 16)
		guarddemo_stage = 1
		guarddemo_t = 0.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		return
	guarddemo_t += delta
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	var phases := ["guard", "guard", "parry", "parry", "break", "break"]
	var names := {"guard": "防御 · 普通格挡", "parry": "防御 · 精准招架反击", "break": "重攻破防踉跄"}
	var idx := guarddemo_stage - 1
	if idx < phases.size() and guarddemo_t >= 1.2 + idx * 2.8:
		var kind: String = phases[idx]
		var pl: Dictionary = group_battle.units[0]
		var en: Dictionary = group_battle.units[1]
		for u in [pl, en]:
			u["state"] = "idle"; u["act"] = ""; u["act_t"] = 0.0
			u["queue"] = []; u["down"] = false; u["delay"] = 0.0
			u["z"] = 0.0; u["home_z"] = 0.0
			u["stam"] = 100.0; u["hp"] = 400.0
		pl["x"] = -0.55; en["x"] = 0.55
		pl["facing"] = 1; en["facing"] = -1
		pl["queue"] = [{"act": "defend", "target": 1}]
		en["queue"] = [{"act": "heavy" if kind == "break" else "quick", "target": 0}]
		# 普通格挡: 敌人延迟出招, 命中落在精准窗外; 精准招架: 立即出招命中窗内
		en["delay"] = 0.55 if kind == "guard" else 0.0
		group_battle.window_open = true
		group_battle.execute_window()
		group_battle.log_line = "第%d次 · %s" % [idx % 2 + 1, names[kind]]
		group_battle._refresh_ui()
		guarddemo_stage += 1
	var t := guarddemo_t
	if int(t * 12.0) != int((t - delta) * 12.0) and t <= 18.4:
		get_viewport().get_texture().get_image().save_png(
			"res://capture/guarddemo_%03d.png" % int(t * 12.0))
	for shot in [[1.52, "battle-guard-contact"], [4.32, "battle-guard-recover"],
			[7.12, "battle-parry-contact"], [9.92, "battle-parry-counter"],
			[13.42, "battle-break-stagger"], [16.22, "battle-break-recover"]]:
		if absf(t - float(shot[0])) < delta * 0.6:
			get_viewport().get_texture().get_image().save_png(
				"res://%s.png" % String(shot[1]))
	if t >= 18.4:
		print("GUARDDEMO DONE stats=", group_battle.stats, " sfx=", combat_played, " loaded=", combat_sfx.values().reduce(func(a, v): return a + v.size(), 0))
		get_tree().quit()

func _run_battlevisualdemo(delta: float) -> void:
	# 10秒战斗视觉样片（现为1V2）：决策菜单出现→交锋菜单收起→再决策→再交锋
	if bvisual_stage == 0:
		story_dead = true
		p14_stage = 5
		_start_group_battle("1v2")
		for u in group_battle.units:
			u["hp"] = 170.0
			u["maxhp"] = 170.0
		pass  # 1V2 两敌错落带逼近
		bvisual_stage = 1
		bvisual_t = 0.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		return
	bvisual_t += delta
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	var t := bvisual_t
	if bvisual_stage == 1 and t >= 1.5:
		group_battle.queue_player("quick")
		group_battle.queue_player("quick")
		group_battle.execute_window()
		bvisual_stage = 2
	elif bvisual_stage == 2 and group_battle.window_open and t >= 5.0:
		group_battle.queue_player("quick")
		group_battle.queue_player("defend")
		group_battle.queue_player("quick")
		group_battle.execute_window()
		bvisual_stage = 3
	elif bvisual_stage == 3 and group_battle.window_open and t >= 8.3:
		group_battle.queue_player("heavy")
		group_battle.queue_player("quick")
		group_battle.execute_window()
		bvisual_stage = 4
	if int(t * 12.0) != int((t - delta) * 12.0) and t <= 10.05:
		get_viewport().get_texture().get_image().save_png(
			"res://capture/bvisual_%03d.png" % int(t * 12.0))
	for shot in [[1.25, "battle-visual-decision"], [3.4, "battle-visual-clash"],
			[4.8, "battle-visual-menu2"], [9.2, "battle-visual-late"]]:
		if absf(t - float(shot[0])) < delta * 0.6:
			get_viewport().get_texture().get_image().save_png(
				"res://%s.png" % String(shot[1]))
	if t >= 10.05:
		print("BATTLEVISUALDEMO DONE units=", group_battle.units.size(),
			" cam_z=", battle_cam_z, " cam_x=", battle_cam_x)
		get_tree().quit()


func _run_weatherdemo(delta: float) -> void:
	# 天气验收：晴天决策卡 -> 切雨 -> 湿滑滑倒/视线局势牌交锋触发
	if weatherdemo_stage == 0:
		story_dead = true
		p14_stage = 5
		_start_group_battle("1v2", "clear")
		for u in group_battle.units:
			u["hp"] = 400.0
			u["maxhp"] = 400.0
		group_battle.ui_log.visible = true
		group_battle.ui_log.position = Vector2(10, 6)
		group_battle.ui_log.add_theme_font_size_override("font_size", 15)
		weatherdemo_stage = 1
		weatherdemo_t = 0.0
		DirAccess.make_dir_recursive_absolute("res://capture")
		return
	weatherdemo_t += delta
	_update_battle(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t_now + delta)
	var t := weatherdemo_t
	if weatherdemo_stage == 1 and t >= 2.6:
		group_battle.set_weather("rain", true)
		group_battle.log_line = "切換雨夜：濕滑 + 視線受阻，敵我同規"
		weatherdemo_stage = 2
	elif weatherdemo_stage == 2 and t >= 5.2 and group_battle.window_open:
		# 主角站积水区重攻+闪避(落点积水滑倒)；敌人正面压上
		var pl: Dictionary = group_battle.units[0]
		pl["x"] = -1.15; pl["z"] = 0.0; pl["home_z"] = 0.0
		group_battle.units[1]["queue"] = [{"act": "quick", "target": 0}, {"act": "defend", "target": 0}]
		group_battle.queue_player("heavy")
		group_battle.queue_player("dodge")
		group_battle.queue_player("quick")  # 2+1+1=4槽
		group_battle.execute_window()
		weatherdemo_stage = 3
	elif weatherdemo_stage == 3 and t >= 9.2:
		# 阵风局势牌（交锋触发）+ 敌人积水区失衡演示
		group_battle.gust_t = 2.6
		group_battle.stats["gusts"] = int(group_battle.stats.get("gusts", 0)) + 1
		group_battle.show_card("視線受阻", "陣風捲起雨幕：看不清來勢，應急防御更費體力，敵我同規。",
			"局勢牌 · 交鋒觸發", Color(0.72, 0.16, 0.12))
		var en: Dictionary = group_battle.units[1]
		en["x"] = 0.85; en["z"] = -0.42; en["home_z"] = -0.42
		group_battle._slip(en, "積水區閃避")
		weatherdemo_stage = 4
	elif weatherdemo_stage == 4 and t >= 12.4:
		group_battle.lightning_t = 0.9  # 与真实触发一致, 平滑渐入
		group_battle.stats["lightning"] = int(group_battle.stats.get("lightning", 0)) + 1
		group_battle.show_card("雷電照亮", "閃電照亮街道一瞬：看得清了，應急防御體力回到正常。",
			"局勢牌 · 交鋒觸發", Color(0.92, 0.92, 0.88))
		weatherdemo_stage = 5
	if int(t * 12.0) != int((t - delta) * 12.0) and t <= 15.05:
		get_viewport().get_texture().get_image().save_png(
			"res://capture/weatherdemo_%03d.png" % int(t * 12.0))
	for shot in [[1.4, "battle-weather-clear"], [3.8, "battle-weather-rain-card"],
			[8.4, "battle-weather-slip"], [10.4, "battle-weather-gust"],
			[13.0, "battle-weather-lightning"]]:
		if absf(t - float(shot[0])) < delta * 0.6:
			get_viewport().get_texture().get_image().save_png(
				"res://%s.png" % String(shot[1]))
	if t >= 15.05:
		print("WEATHERDEMO DONE weather=", group_battle.weather, " stats=", group_battle.stats)
		get_tree().quit()

# P2-2A 办公楼灰盒（Hao 2026-12-25 恢复，docs/14）：逻辑在 scripts/office.gd
func _build_office() -> void:
	office_node = preload("res://scripts/office.gd").new()
	add_child(office_node)
	office_node.setup(self)
	office_node.build()

func _office_tick(delta: float) -> void:
	if office_node:
		office_node.tick(delta)

func _run_officetest() -> void:
	if office_node:
		office_node.run_test()

func _run_officedemo(delta: float) -> void:
	if office_node:
		office_node.run_demo(delta)

# ================= BAR 室内（I1 第一批 01_BAR，layout.json 坐标一一对应） =================
# 图纸: X=0左内墙向右, Z=0临街前墙向内, Y=0地面; Godot pos=(BAR_X+x, y, -z), 家具 rotY=180°
# 10.0x5.1x3.15m; 门中心x=0.8宽1.2; 主通道z=0.25-1.45; 左通道x=2.7-3.8通卡座;
# 吧台后员工区z=2.8-4.2玩家不进。阿May: 首遇在B01散桌, 见面后回B04柜台后交易。
const BAR_FOOTPRINTS := [
	[1.48, 2.03, 1.71, 0.72], [1.51, 3.83, 2.33, 0.80],
	[5.01, 2.14, 2.20, 0.75], [7.05, 2.14, 1.72, 0.75],
	[8.48, 2.14, 0.92, 0.75], [6.65, 4.76, 3.74, 0.48],
	[9.28, 4.55, 0.84, 0.849], [4.14, 4.50, 1.08, 0.651],
	[0.39, 4.73, 0.446, 0.458], [9.42, 2.04, 0.76, 0.49]]

func _bar_blocked(lx: float, lz: float) -> bool:
	if lx < 0.32 or lx > BAR_W - 0.32 or lz < 0.28 or lz > BAR_D - 0.32:
		return true
	if lz > 2.62 and lx > 3.85:
		return true  # 吧台后员工区
	for f in (bar_fp_dyn if not bar_fp_dyn.is_empty() else BAR_FOOTPRINTS):
		if absf(lx - float(f[0])) < float(f[2]) / 2.0 + 0.20 \
				and absf(lz - float(f[1])) < float(f[3]) / 2.0 + 0.20:
			return true
	return false

func _bar_path_to(tx: float, tz: float) -> Array:
	var cx := hero_x
	var cz := hero_bar_z
	var path: Array = []
	var cur_deep := cz > 1.55
	var tgt_deep := tz > 1.55
	if cur_deep == tgt_deep:
		if cur_deep and (cx - BAR_X > 3.85 or tx - BAR_X > 3.85):
			path.append(Vector2(BAR_X + 3.25, cz))
			path.append(Vector2(BAR_X + 3.25, tz))
		path.append(Vector2(tx, tz))
	elif tgt_deep:
		path.append(Vector2(BAR_X + 3.25, 0.95))
		path.append(Vector2(BAR_X + 3.25, tz))
		path.append(Vector2(tx, tz))
	else:
		path.append(Vector2(BAR_X + 3.25, cz))
		path.append(Vector2(BAR_X + 3.25, 0.95))
		path.append(Vector2(tx, tz))
	return path

func _bar_nav_step(delta: float) -> void:
	if bar_path.is_empty():
		nav_has = false
		hero_running = false
		if nav_face != 0:
			hero_dir = nav_face
		if pending_dot != "":
			armed_dot = pending_dot
			pending_dot = ""
		return
	var wp: Vector2 = bar_path[0]
	var d := wp - Vector2(hero_x, hero_bar_z)
	var dist := d.length()
	if dist < 0.06:
		bar_path.pop_front()
		if bar_path.is_empty():
			_bar_nav_step(delta)
		return
	var step := minf(dist, delta * _hero_speed() * (1.9 if hero_running else 1.0))
	var mv := d / dist * step
	if absf(mv.x) > 0.001:
		hero_dir = 1 if mv.x > 0.0 else -1
	var nx := clampf(hero_x + mv.x, BAR_X + 0.35, BAR_X + BAR_W - 0.35)
	if not _bar_blocked(nx - BAR_X, hero_bar_z):
		hero_x = nx
	var nz := clampf(hero_bar_z + mv.y, 0.30, BAR_D - 0.35)
	if not _bar_blocked(hero_x - BAR_X, nz):
		hero_bar_z = nz
	hero_floor = 0.0

func _bar_meeting_active() -> bool:
	return p14_called and not p14_met_may

func _enter_bar() -> void:
	_cancel_nav()
	hero_level = 5
	hero_x = BAR_X + 0.8
	hero_bar_z = 0.65
	hero_zoff = 0.0
	hero_floor = 0.0
	hero_dir = 1
	_apply_level_visibility()
	if bar_guests:
		bar_guests.populate_instant()  # 按时段已有客人就座
	_update_p14_hud()
	print("ENTER BAR interior")

func _exit_bar() -> void:
	_cancel_nav()
	hero_level = 0
	hero_x = -13.6
	hero_zoff = -3.6
	hero_floor = 0.0
	hero_dir = 1
	nav_z = 0.0
	nav_z_has = true
	pending_dot = "shop_-13.6"  # 走出门廊后站定, 可再点进店
	_apply_level_visibility()
	_update_p14_hud()
	print("EXIT BAR to street door")

func _update_may_placement() -> void:
	if not may_spr:
		return
	# 阿May只在BAR室内出现一处: 电话约定后未见面在B01散桌等, 其余在B04柜台后
	var show := hero_level == 5 and story_dead
	may_spr.visible = show
	may_blob.visible = show
	if not show:
		return
	if not may_path.is_empty() or may_act in ["getup", "walk"]:
		return  # 走动中不被站位逻辑拽回(不瞬移)
	if p14_called and not p14_met_may:
		may_spr.position = Vector3(BAR_X + 2.05, 1.00, -2.03) + furn_anchor_delta.get("bar_table_set", Vector3.ZERO)  # B01东侧椅坐姿(编辑锚点同步)
		may_spr.flip_h = true
		may_blob.position = Vector3(BAR_X + 2.05, 0.02, -1.97)
	elif may_act == "idle":
		may_spr.position = Vector3(BAR_X + may_patrol_x, 1.00, -3.05)
		may_spr.flip_h = hero_x < BAR_X + may_patrol_x
		may_blob.position = Vector3(BAR_X + may_patrol_x, 0.02, -2.99)

func _set_may_act(act: String) -> void:
	if may_act == act or not may_spr:
		return
	may_act = act
	may_act_t = 0.0
	var n := 8 if act in ["idle", "walk"] else 4
	var fr: Array = []
	for i in 8:
		fr.append("may-%s-%d" % [act, i % n])
	may_spr.set_meta("frames", fr)
	_anim_smooth(may_spr, 0.0)

func _update_may_anim(dt: float) -> void:
	# 阿May专有动作状态机(40帧包): 坐等/喝咖啡/起身/走回柜台/柜台待机巡走/
	# 对话talk/交易trade/偶尔看手机phone; 轮廓光走现行单边光影注册表
	if not may_spr or not may_spr.visible:
		return
	may_act_t += dt
	var waiting := p14_called and not p14_met_may
	if waiting and may_path.is_empty():
		_set_may_act("drink" if fmod(may_act_t, 9.0) > 6.0 else "sitface")
	elif p14_met_may and may_path.is_empty() and may_act in ["sitface", "drink"] \
			and not exam_active:
		_set_may_act("getup")  # 见面谈完起身, 再走回柜台后
		may_path = [Vector2(BAR_X + 3.25, 1.00), Vector2(BAR_X + 3.25, 3.05),
			Vector2(BAR_X + 7.05, 3.05)]
	elif may_act == "getup":
		if may_act_t > 1.1:
			_set_may_act("walk")
	elif not may_path.is_empty():
		_set_may_act("walk")
		var tgt: Vector2 = may_path[0]
		var cur := Vector2(may_spr.position.x, -may_spr.position.z)
		var step := 0.85 * dt
		var d := tgt - cur
		if d.length() <= step:
			cur = tgt
			may_path.pop_front()
			if may_path.is_empty():
				may_patrol_x = 7.05
				_set_may_act("idle")
		else:
			cur += d.normalized() * step
			may_phase += step / 0.14
			if absf(d.x) > 0.05:
				may_spr.flip_h = d.x < 0.0
		may_spr.position = Vector3(cur.x, 1.00, -cur.y)
		may_blob.position = Vector3(cur.x, 0.02, -cur.y + 0.06)
	elif shop_panel and shop_panel.visible and cur_shop == "-13.6":
		_set_may_act("trade")
	elif exam_active and hero_level == 5:
		_set_may_act("talk")
	elif fmod(may_act_t, 27.0) > 23.0 and may_act in ["idle", "phone"]:
		_set_may_act("phone")  # 柜台后偶尔看手机
	elif may_act in ["trade", "talk", "phone"]:
		_set_may_act("idle")
	elif may_act == "idle" and p14_met_may:
		# 吧台后小范围巡走(6.2<->7.9), 走帧按真实位移
		var tx := BAR_X + may_patrol_x
		if absf(may_spr.position.x - tx) > 0.03:
			var dir := signf(tx - may_spr.position.x)
			may_spr.position.x += dir * minf(0.45 * dt, absf(tx - may_spr.position.x))
			may_spr.flip_h = dir < 0.0
			may_phase += 0.45 * dt / 0.14
			may_blob.position.x = may_spr.position.x
			var keep := may_act
			may_act = "walk"
			var fr: Array = []
			for i in 8:
				fr.append("may-walk-%d" % i)
			may_spr.set_meta("frames", fr)
			_anim_smooth(may_spr, may_phase)
			may_act = keep
			return
		elif may_act_t > 7.0:
			may_act_t = 0.0
			may_patrol_x = 6.2 if may_patrol_x > 7.0 else 7.9
	var rate := 1.6 if may_act == "idle" else 3.2
	_anim_smooth(may_spr, may_act_t * rate)

func _bar_action(action: String) -> void:
	if not story_dead:
		return
	hero_dir = 1 if action in ["bar_b03", "bar_b04", "bar_b05"] else hero_dir
	match action:
		"bar_b01":
			if p14_called and not p14_met_may:
				hero_dir = 1
				_p14_say([["阿May", "来了。过来，让我看看你。脸色比电话里还难看，"
					+ "上次你半夜敲我后门，可不是这副样子。"],
					["Hao", "映月死了。冲我来的，她挡在前面。"],
					["阿May", "……先坐下。手给我，抖成这样还逞强。"
					+ "今晚你哪儿也不许去，先把话说完。"]], "meet")
			elif p14_met_may:
				_p14_say([["阿May", "这张桌子给你留着。想吃喝去柜台找我，"
					+ "想躲清静就坐这儿，我不吵你。"]])
			else:
				_p14_say([["Hao", "靠窗的散桌。杯垫还带着上一位客人的水印。"]])
		"bar_b02":
			_start_action("search", 2.5, func() -> void:
				p14_fatigue = maxf(p14_fatigue - 8.0, 0.0)
				p14_clock += 20
				_p14_say([["Hao", "卡座里眯了一会儿。店里的暖气和咖啡味，"
					+ "暂时把街上的冷雨挡在外面。"]])
				_update_p14_hud())
		"bar_b03":
			cur_shop = "-13.6"
			var price := _shop_price(5)
			if p14_money < price:
				_p14_say([["阿May", "咖啡钱都不够了？先欠着，命比账重要。"]])
			else:
				_buy("coffee", price)
				shop_panel.visible = false
				_p14_say([["阿May", "浓缩，双份。喝完手稳一点再跟我说话。"]])
				_update_p14_hud()
		"bar_b04", "bar_b05":
			_open_shop("-13.6")

func _bar_light(pos: Vector3, color: Color, energy: float, range_m: float,
		kind: String) -> OmniLight3D:
	var l := omni(bar_root, pos, color, energy, range_m)
	bar_lights.append([l, energy, kind])
	return l

func _build_bar() -> void:
	bar_root = Node3D.new()
	bar_root.name = "BARInterior"
	add_child(bar_root)
	var cream := _pbr_mat("interior_worn_plaster", Vector3(6.0, 2.0, 1),
		Color(1.18, 1.08, 0.92), 0.95)
	var cream_cool := _pbr_mat("interior_worn_plaster", Vector3(3.0, 2.0, 1),
		Color(0.62, 0.64, 0.60), 0.95)
	var green := mat_color(Color(0.13, 0.26, 0.22), 0.42, 0.08)
	var green_dark := mat_color(Color(0.09, 0.18, 0.16), 0.5, 0.05)
	var wood_dark := mat_color(Color(0.23, 0.16, 0.11), 0.72)
	var brass := mat_color(Color(0.55, 0.42, 0.22), 0.35, 0.75)
	var ceil_m := mat_color(Color(0.30, 0.27, 0.23), 0.95)
	# 地面: 20cm灰米水磨石(程序贴图, 旧接缝)
	var floor_m := StandardMaterial3D.new()
	floor_m.albedo_texture = load_tex("bar_terrazzo")
	floor_m.albedo_color = Color(0.78, 0.74, 0.68)
	floor_m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	floor_m.uv1_scale = Vector3(12.5, 6.4, 1)
	floor_m.roughness = 0.38
	floor_m.metallic = 0.04
	box(bar_root, Vector3(BAR_X + 5.0, -0.05, -2.55), Vector3(10.4, 0.1, 5.5), floor_m)
	# 后墙/侧墙: 上部褪色奶油灰, 0.9m以下暗绿釉面护墙+黄铜压条
	box(bar_root, Vector3(BAR_X + 5.0, 1.575, -5.19), Vector3(10.4, 3.15, 0.18), cream)
	box(bar_root, Vector3(BAR_X + 5.0, 0.45, -5.08), Vector3(10.0, 0.9, 0.05), green)
	box(bar_root, Vector3(BAR_X + 5.0, 0.92, -5.07), Vector3(10.0, 0.045, 0.06), brass)
	box(bar_root, Vector3(BAR_X - 0.09, 1.575, -2.55), Vector3(0.18, 3.15, 5.3), cream_cool)
	box(bar_root, Vector3(BAR_X + 10.09, 1.575, -2.55), Vector3(0.18, 3.15, 5.3), cream_cool)
	box(bar_root, Vector3(BAR_X + 0.03, 0.45, -2.55), Vector3(0.05, 0.9, 5.1), green)
	box(bar_root, Vector3(BAR_X + 9.97, 0.45, -2.55), Vector3(0.05, 0.9, 5.1), green)
	# 天花剖切: 只留后段顶, 横梁全删不挡画面(Hao 2026-12-24 23:33)
	box(bar_root, Vector3(BAR_X + 5.0, 3.23, -4.15), Vector3(10.4, 0.16, 2.1), ceil_m)
	# 前墙全删(Hao 2026-12-24 23:33): 上下挡墙/窗楣/窗台/框全不要,
	# 整个画面干净开阔的室内, 只在左边留一个门(门框+门扇, 白点点击出去)
	box(bar_root, Vector3(BAR_X + 0.2, 1.125, 0.0), Vector3(0.09, 2.25, 0.20), green_dark)
	box(bar_root, Vector3(BAR_X + 1.4, 1.125, 0.0), Vector3(0.09, 2.25, 0.20), green_dark)
	box(bar_root, Vector3(BAR_X + 0.8, 2.28, 0.0), Vector3(1.29, 0.09, 0.20), green_dark)
	# 门扇向内开贴左墙
	var leaf := box(bar_root, Vector3(BAR_X + 0.16, 1.10, -0.62),
		Vector3(0.05, 2.2, 1.08), green)
	box(bar_root, Vector3(BAR_X + 0.20, 1.55, -0.62), Vector3(0.03, 0.9, 0.8),
		wood_dark)  # 门扇实心嵌板无玻璃(Hao 2026-12-24)
	cyl(bar_root, Vector3(BAR_X + 0.24, 1.05, -1.08), 0.035, 0.16, brass,
		L_WORLD, Vector3(PI / 2, 0, 0))
	leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# (原窗楣内侧招牌随前墙一并删, 不悬空; 街道招牌不受影响)
	# 墙面少量旧海报/价目牌/挂钟(不遮家具)
	box(bar_root, Vector3(BAR_X + 2.9, 2.05, -5.06), Vector3(0.72, 0.98, 0.04), wood_dark)
	quad(bar_root, Vector3(BAR_X + 2.9, 2.05, -5.03), Vector2(0.64, 0.90),
		mat_albedo("apt_poster_city", 0.9))
	box(bar_root, Vector3(BAR_X + 9.35, 2.25, -5.06), Vector3(0.9, 0.62, 0.04),
		mat_color(Color(0.10, 0.12, 0.11), 0.8))
	var clock := cyl(bar_root, Vector3(BAR_X + 0.75, 2.45, -5.04), 0.21, 0.05,
		mat_color(Color(0.82, 0.78, 0.70), 0.6), L_WORLD, Vector3(PI / 2, 0, 0))
	clock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 家具 GLB: layout.json 原始米制坐标, 不缩放, rotY=180
	var items := [
		["table_set", 1.48, 2.03], ["booth_set", 1.51, 3.83],
		["coffee_counter", 5.01, 2.14], ["register_counter", 7.05, 2.14],
		["pastry_counter", 8.48, 2.14], ["bottle_wall", 6.65, 4.76],
		["drinks_fridge", 9.28, 4.55], ["sink_counter", 4.14, 4.50],
		["pedal_bin", 0.39, 4.73], ["menu_board", 9.42, 2.04]]
	for it in items:
		var inst := _glb_instance("res://nightingale_interiors_v1/01_BAR/models/"
			+ String(it[0]) + ".glb")
		inst.position = Vector3(BAR_X + float(it[1]), 0.0, -float(it[2]))
		inst.rotation.y = PI
		bar_root.add_child(inst)
		bar_furn_refs[String(it[0])] = inst
		_tune_glb(inst, L_WORLD, 0.42, 0.55, Color(0.74, 0.70, 0.66))
		var meshes: Array = []
		_collect_meshes(inst, meshes)
		for mi in meshes:
			(mi as MeshInstance3D).cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# 家具接触阴影(柜台/桌下压暗, 不靠平光)
	for f in BAR_FOOTPRINTS:
		var b := blob(bar_root, Vector3(BAR_X + float(f[0]), 0.015,
			-float(f[1]) + 0.10), float(f[2]) * 1.12)
		b.scale.z = float(f[3]) / maxf(float(f[2]), 0.1) * 1.4
	# 吊灯: 咖啡机/柜台/展示柜上方集中暖光, 散桌低照度, 后吧壁灯照瓶墙
	for spec in [[5.0, -2.14, 1.7], [7.05, -2.14, 1.5], [8.48, -2.14, 1.2],
			[1.5, -2.5, 1.0]]:
		var px := BAR_X + float(spec[0])
		cyl(bar_root, Vector3(px, 2.92, float(spec[1])), 0.012, 0.42, green_dark)
		cyl(bar_root, Vector3(px, 2.68, float(spec[1])), 0.19, 0.16, green,
			L_WORLD, Vector3.ZERO, 0.07)
		var bulb_m := _apt_emissive(Color(1.0, 0.72, 0.42), 1.5)
		bar_emissives.append([bulb_m, 1.5, "warm"])
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.045; sm.height = 0.09; sm.material = bulb_m
		bulb.mesh = sm
		bulb.position = Vector3(px, 2.58, float(spec[1]))
		bulb.layers = L_WORLD
		bar_root.add_child(bulb)
		_bar_light(Vector3(px, 2.45, float(spec[1])), Color(1.0, 0.74, 0.46),
			float(spec[2]), 4.6, "warm")
	_bar_light(Vector3(BAR_X + 6.65, 2.35, -4.25), Color(1.0, 0.66, 0.34),
		1.25, 4.2, "warm")
	# 窗光: 白天从橱窗方向进入(前层), 阴雨漫射收, 夜晚转街道霓虹冷反射
	_bar_light(Vector3(BAR_X + 5.7, 2.0, 0.9), Color(0.82, 0.88, 1.0),
		1.35, 8.5, "window")
	_bar_light(Vector3(BAR_X + 0.8, 1.8, 0.9), Color(1.0, 0.55, 0.38),
		0.75, 5.0, "neon")
	# 旧吊扇(散桌上方)
	bar_fan = Node3D.new()
	bar_fan.position = Vector3(BAR_X + 3.1, 2.96, -2.5)
	bar_root.add_child(bar_fan)
	cyl(bar_root, Vector3(BAR_X + 3.1, 3.08, -2.5), 0.02, 0.24, green_dark)
	for i in 3:
		var blade := box(bar_fan, Vector3(0.42, 0, 0), Vector3(0.84, 0.02, 0.20),
			wood_dark)
		blade.rotation.y = i * TAU / 3.0
		var holder := Node3D.new()
		holder.rotation.y = i * TAU / 3.0
		bar_fan.add_child(holder)
		blade.reparent(holder)
		blade.rotation.y = 0.0
	# 公共室内客人(Hao 2026-12-24): BAR曲线清晨少/午间中/傍晚夜晚高峰/深夜渐少;
	# 雨天躲雨略增(+25%); 见面时段避让B01; 座位避白点x与员工区
	bar_guests = preload("res://scripts/interior_guests.gd").new()
	bar_root.add_child(bar_guests)
	bar_guests.setup(self, {
		"origin_x": BAR_X, "door": Vector2(0.8, 0.55),
		"corridor_z": 0.95, "lane_x": 3.25, "max_guests": 8,
		"rain_factor": 0.25, "meeting_method": "_bar_meeting_active",
		"curve": [[0, 3], [2, 1], [4, 0], [6, 0], [8, 1], [11, 4],
			[14, 3], [17, 5], [19, 7], [21, 8], [23, 6], [24, 3]],
		"seats": [
			{"pos": Vector2(0.95, 3.83), "kind": "sit", "face": 1},
			{"pos": Vector2(2.05, 3.83), "kind": "sit", "face": -1},
			{"pos": Vector2(0.95, 2.03), "kind": "sit", "face": 1,
				"avoid_meeting": true},
			{"pos": Vector2(4.45, 1.52), "kind": "stool", "face": 1},
			{"pos": Vector2(5.55, 1.52), "kind": "stool", "face": -1},
			{"pos": Vector2(6.45, 1.52), "kind": "stool", "face": 1},
			{"pos": Vector2(7.65, 1.52), "kind": "stool", "face": -1},
			{"pos": Vector2(8.95, 1.52), "kind": "stool", "face": 1},
			{"pos": Vector2(2.95, 2.15), "kind": "stand", "face": -1},
			{"pos": Vector2(9.45, 2.30), "kind": "stand", "face": -1}]})
	bar_root.visible = false


func _run_lifedemo() -> void:
	# 人物帧大包生活动作对位验收: 安全屋逐项定格截图(家具旁真实站位)
	demo_frame += 1
	var acts := [["idle", "", 5.5], ["bandage", "hero-bandage-1", 5.5],
		["cook", "hero-cook-1", 6.6], ["eat", "hero-eat2-1", 5.8],
		["phone", "hero-phone-1", 8.6], ["search", "hero-search-1", 8.6],
		["sit", "hero-sitface-0", 9.2], ["sofa", "hero-sofa-0", 9.2],
		["tv", "hero-tv-0", 9.2], ["lamp", "hero-lamp-0", 7.6],
		["sleep", "hero-sleep-0", 13.9], ["shower", "hero-shower-0", 2.6],
		["toilet", "hero-toilet-0", 3.4], ["smoke", "hero-smoke-1", 16.5]]
	var idx := (demo_frame - 1) / 14
	if idx >= acts.size():
		print("LIFEDEMO DONE")
		get_tree().quit()
		return
	hero_level = 3
	hero_x = APT_X + float(acts[idx][2])
	hero_custom = String(acts[idx][1])
	hero_dir = 1
	if demo_frame == 1:
		_apply_level_visibility()
	_set_state(7.5)
	if demo_frame % 14 == 12:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/life-%s.png" % acts[idx][0])

func _run_bartest() -> void:
	var fails := 0
	DirAccess.remove_absolute("user://nightingale_p14.cfg")
	_p14_setup_free()
	p14_called = true
	p14_stage = 2
	p14_money = 60
	# 街道两段式进店: 点门走近站定不进, 再点走入室内
	hero_level = 0; hero_x = -18.0; hero_zoff = 0.0
	_apply_level_visibility()
	_click_dot("shop_-13.6")
	_click_dot("shop_-13.6")
	if hero_level != 0 or hero_zoff < -0.1:
		fails += 1; print("FAIL bar double-click teleport level=", hero_level)
	_nav_until_done()
	if hero_level != 0 or armed_dot != "shop_-13.6":
		fails += 1; print("FAIL bar door stand level=", hero_level, " armed=", armed_dot)
	_click_dot("shop_-13.6")
	_nav_until_done()
	if hero_level != 5 or absf(hero_x - (BAR_X + 0.8)) > 0.1 \
			or absf(hero_bar_z - 0.65) > 0.1:
		fails += 1; print("FAIL bar enter level=", hero_level, " x=", hero_x,
			" z=", hero_bar_z)
	if not bar_root.visible or not may_spr.visible:
		fails += 1; print("FAIL bar visible/may")
	# B01见面(阿May在散桌) -> 选择 -> 见面完成, 阿May回柜台后
	_click_dot("bar_b01"); _nav_until_done()
	if Vector2(hero_x, hero_bar_z).distance_to(Vector2(BAR_X + 1.48, 1.22)) > 0.15:
		fails += 1; print("FAIL bar b01 stand x=", hero_x, " z=", hero_bar_z)
	_click_dot("bar_b01")
	_p14_finish_dialogue()
	if pending_choice != "meet":
		fails += 1; print("FAIL bar meet choice ", pending_choice)
	_choice_picked("meet_show")
	_p14_finish_dialogue()
	if not p14_met_may or p14_stage != 3:
		fails += 1; print("FAIL bar meet done stage=", p14_stage)
	# 阿May起身->走回柜台后(不瞬移), 动作状态机推进
	var may_saw_getup := false
	for i in 300:
		_update_may_anim(0.1)
		if may_act == "getup":
			may_saw_getup = true
		if may_path.is_empty() and may_act == "idle":
			break
	if absf(may_spr.position.x - (BAR_X + 7.05)) > 0.15 or may_act != "idle":  # getup可能已在导航模拟中完成
		fails += 1; print("FAIL may getup/walk x=", may_spr.position.x,
			" act=", may_act, " getup=", may_saw_getup)
	# B02卡座经左通道可达 + 短休息
	var fat0 := p14_fatigue
	_click_dot("bar_b02"); _nav_until_done()
	if Vector2(hero_x, hero_bar_z).distance_to(Vector2(BAR_X + 1.51, 3.08)) > 0.15:
		fails += 1; print("FAIL bar b02 stand x=", hero_x, " z=", hero_bar_z)
	_click_dot("bar_b02")
	_p14_act_until_done(); _p14_finish_dialogue()
	if p14_fatigue >= fat0:
		fails += 1; print("FAIL bar booth rest fatigue=", p14_fatigue)
	# 家具碰撞: 向柜台深处走被挡, 不进员工区
	hero_x = BAR_X + 7.05; hero_bar_z = 1.22
	for i in 40:
		_move_hero_z(-0.1)
	if hero_bar_z > 1.62:
		fails += 1; print("FAIL bar counter collision z=", hero_bar_z)
	hero_x = BAR_X + 3.25; hero_bar_z = 3.08
	_click_ground_bar(BAR_X + 7.05, 3.05)
	_nav_until_done()
	if hero_bar_z > 1.6 and hero_x > BAR_X + 3.85:
		fails += 1; print("FAIL bar staff zone x=", hero_x, " z=", hero_bar_z)
	# B03咖啡扣款降疲倦; B04交易面板买三明治
	_click_dot("bar_b03"); _nav_until_done()
	var money0 := p14_money
	var fat1 := p14_fatigue
	_click_dot("bar_b03")
	_p14_finish_dialogue()
	if p14_money != money0 - _shop_price(5) or p14_fatigue >= fat1:
		fails += 1; print("FAIL bar coffee money=", p14_money, " fat=", p14_fatigue)
	_click_dot("bar_b04"); _nav_until_done()
	_click_dot("bar_b04")
	_p14_finish_dialogue()
	if not shop_panel.visible:
		fails += 1; print("FAIL bar shop open")
	_update_may_anim(0.1)
	if may_act != "trade":
		fails += 1; print("FAIL may trade act=", may_act)
	var money1 := p14_money
	_buy("snack", _shop_price(7))
	shop_panel.visible = false
	if p14_money != money1 - _shop_price(7) or int(p14_inv["snack"]) < 1:
		fails += 1; print("FAIL bar buy snack money=", p14_money)
	# 存档在室内 -> 读档位置一致, 不重复扣款
	_p14_save()
	var money_saved := p14_money
	hero_level = 0; hero_x = 0.0; p14_money = 0
	_p14_load()
	_p14_finish_dialogue()
	if hero_level != 5 or absf(hero_x - (BAR_X + 7.05)) > 0.2 \
			or p14_money != money_saved:
		fails += 1; print("FAIL bar save/load level=", hero_level, " x=", hero_x,
			" money=", p14_money)
	# 出口两段式回街道原门位
	_click_dot("bar_exit"); _nav_until_done()
	if hero_level != 5 or armed_dot != "bar_exit":
		fails += 1; print("FAIL bar exit stand level=", hero_level)
	_click_dot("bar_exit")
	_nav_until_done()
	if hero_level != 0 or absf(hero_x + 13.6) > 0.1 or hero_zoff < -0.1:
		fails += 1; print("FAIL bar exit street level=", hero_level, " x=", hero_x,
			" zoff=", hero_zoff)
	if may_spr.visible:
		fails += 1; print("FAIL may visible on street (duplicate)")
	# 客人系统: 时段曲线/雨天/见面避让B01/不进员工区
	var clock_keep := p14_clock
	var rain_keep := wx_rain_f
	wx_rain_f = 0.0
	p14_clock = 7 * 60
	var guests_morning: int = bar_guests.target_count()
	p14_clock = 12 * 60
	var guests_noon: int = bar_guests.target_count()
	p14_clock = 21 * 60
	var guests_night: int = bar_guests.target_count()
	wx_rain_f = 1.0
	var guests_rain: int = bar_guests.target_count()
	if not (guests_morning < guests_noon and guests_noon < guests_night
			and guests_rain >= guests_night):
		fails += 1; print("FAIL guests curve ", guests_morning, "/",
			guests_noon, "/", guests_night, "/rain", guests_rain)
	p14_called = true; p14_met_may = false
	if 2 in bar_guests._free_seats():
		fails += 1; print("FAIL guests meeting B01 not avoided")
	p14_met_may = true
	bar_guests.populate_instant()
	if bar_guests.active_count() < 5:
		fails += 1; print("FAIL guests populate ", bar_guests.active_count())
	for gg in bar_guests.guests:
		var gl := Vector2(gg["spr"].position.x - BAR_X, -gg["spr"].position.z)
		if gl.y > 2.62 and gl.x > 3.85:
			fails += 1; print("FAIL guest in staff zone ", gl)
	p14_clock = clock_keep; wx_rain_f = rain_keep
	# NPC互动点+比例(Hao 2026-12-24): 客人等高/白点近显/战斗隐藏/点击走近对话
	hero_level = 5; hero_bar_z = 2.2
	hero_x = BAR_X + 5.0
	_apply_level_visibility()
	hero_x = may_spr.position.x - 1.0
	_set_state(3.0)
	var guest_top := 0.0
	for gg2 in bar_guests.guests:
		var gs: Sprite3D = gg2["spr"]
		guest_top = maxf(guest_top, gs.position.y + 22.0 * gs.pixel_size * gs.scale.y)
	if guest_top < 1.30:
		fails += 1; print("FAIL guest scale top=", guest_top)
	var npc_vis := 0
	for slot in npc_dot_nodes:
		if (slot["node"] as MeshInstance3D).visible:
			npc_vis += 1
	if npc_vis == 0:
		fails += 1; print("FAIL npc dots not visible in BAR may=", may_spr.visible, may_spr.position, " hero=", hero_x, ",", hero_bar_z, " cands=", _npc_candidates().size(), " act=", act_kind, " exam=", exam_active)
	battle_active = true
	_update_npc_dots(3.1)
	for slot2 in npc_dot_nodes:
		if (slot2["node"] as MeshInstance3D).visible:
			fails += 1; print("FAIL npc dot visible in battle")
			break
	battle_active = false
	_update_npc_dots(3.2)
	for slot3 in npc_dot_nodes:
		if (slot3["node"] as MeshInstance3D).visible \
				and String(slot3["info"].get("kind", "")) == "guest":
			fails += 1; print("FAIL guest dot visible (key only)")
	# 顾客固定位置+气泡: update后座位不变, force_bubble可见
	if not bar_guests.guests.is_empty():
		var g0: Dictionary = bar_guests.guests[0]
		var gp0: Vector3 = (g0["spr"] as Sprite3D).position
		for i in 30:
			bar_guests.update_guests(0.1, 4.0 + float(i) * 0.1, Vector2(5, 0.95), true)
		if (g0["spr"] as Sprite3D).position.distance_to(gp0) > 0.01:
			fails += 1; print("FAIL guest moved from fixed seat")
		bar_guests.force_bubble(g0, "测试气泡", 3.0)
		bar_guests.update_guests(0.5, 8.0, Vector2(5, 0.95), true)
		if not (g0["bubble"] as Label3D).visible:
			fails += 1; print("FAIL guest bubble not visible")
	DirAccess.remove_absolute("user://nightingale_p14.cfg")
	# 场所音效+无玻璃窗框(Hao 2026-12-24)
	for pk in ["place_bar_voice", "place_bar_detail", "place_clinic",
			"place_grocery", "place_repair"]:
		if not amb_players.has(pk):
			fails += 1; print("FAIL place ambience missing ", pk)
	hero_level = 5
	var pt := _place_targets()
	if float(pt["place_bar_voice"]) < -22.0 or float(pt["place_clinic"]) > -59.0:
		fails += 1; print("FAIL place targets bar ", pt)
	hero_level = 6
	pt = _place_targets()
	if float(pt["place_clinic"]) < -20.0 or float(pt["place_bar_voice"]) > -59.0:
		fails += 1; print("FAIL place targets clinic ", pt)
	hero_level = 5
	var glass_meshes := 0
	var stack: Array = [bar_root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for ch in nd.get_children():
			stack.append(ch)
		if nd is MeshInstance3D:
			var mm := (nd as MeshInstance3D).mesh
			if mm and mm.get_surface_count() > 0:
				var mat := mm.surface_get_material(0)
				if mat is StandardMaterial3D and (mat as StandardMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					# 只查前墙/橱窗带(z>-0.1): 家具玻璃(冰箱/展示柜)不在此列
					if (nd as MeshInstance3D).global_position.z > -0.1:
						glass_meshes += 1
						print("BAR front glass at ", (nd as MeshInstance3D).global_position)
	if glass_meshes > 0:
		fails += 1; print("FAIL bar glass meshes ", glass_meshes)
	# 前墙全删(Hao 2026-12-24 23:33): z≈0平面只许左侧门框(x<1.5)
	var front_meshes := 0
	stack = [bar_root]
	while not stack.is_empty():
		var nd2: Node = stack.pop_back()
		for ch2 in nd2.get_children():
			stack.append(ch2)
		if nd2 is MeshInstance3D:
			var gp := (nd2 as MeshInstance3D).global_position
			if gp.z > -0.1 and gp.x > BAR_X + 1.5:
				front_meshes += 1
				print("BAR front wall mesh at ", gp)
	if front_meshes > 0:
		fails += 1; print("FAIL bar front wall meshes ", front_meshes)
	print("BARTEST ", "PASS enter-meet-booth-collision-coffee-trade-save-exit-guests"
		if fails == 0 else "FAIL %d" % fails)
	get_tree().quit()


func _run_bubbledemo(delta: float) -> void:
	# 对话气泡演示: BAR内Hao<->阿May轮流发言, 气泡头边浮动/三点依次亮/
	# 换发言人滑跟随, 说完消失; 捕获帧拼GIF(Hao 2026-12-25)
	bubbledemo_t += delta
	var t := bubbledemo_t
	if bubbledemo_stage == 0:
		DirAccess.remove_absolute("user://nightingale_p14.cfg")
		_p14_setup_free()
		p14_clock = 21 * 60 + 40
		p14_met_may = true
		hero_level = 5; hero_x = BAR_X + 4.7; hero_bar_z = 1.55
		hero_dir = 1
		_apply_level_visibility()
		bar_guests.populate_instant()
		bubbledemo_stage = 1
	elif bubbledemo_stage == 1 and t > 0.7:
		_p14_say([["Hao", "阿May，今晚这条街不太平。"],
			["阿May", "坐，咖啡还是酒？账先记着，命先留着。"],
			["Hao", "……先给我一杯热的。"]])
		bubbledemo_stage = 2
	elif bubbledemo_stage == 2 and t > 2.5:
		if _advance_open_line():
			exam_active = false
		bubbledemo_stage = 3
	elif bubbledemo_stage == 3 and t > 4.3:
		if _advance_open_line():
			exam_active = false
		bubbledemo_stage = 4
	elif bubbledemo_stage == 4 and t > 6.1:
		if _advance_open_line():
			exam_active = false
		bubbledemo_stage = 5
	elif bubbledemo_stage == 5 and t > 7.2:
		print("BUBBLEDEMO DONE bubble_visible=", dlg_bubble.visible,
			" alpha=", dlg_bubble_alpha)
		get_tree().quit()
		return
	_set_state(t)
	if int(t * 10.0) != int((t - delta) * 10.0) and t > 0.3:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/bubbleframe_%03d.png" % int(t * 10.0))

func _run_npcdemo(delta: float) -> void:
	# NPC互动演示: BAR内点客人白点->走近->对话, 捕获帧拼GIF
	npcdemo_t += delta
	var t := npcdemo_t
	if npcdemo_stage == 0:
		DirAccess.remove_absolute("user://nightingale_p14.cfg")
		_p14_setup_free()
		p14_clock = 21 * 60 + 40
		hero_level = 5; hero_x = BAR_X + 3.4; hero_bar_z = 0.95
		_apply_level_visibility()
		bar_guests.populate_instant()
		npcdemo_stage = 1
	elif npcdemo_stage == 1 and t > 0.8:
		for slot in npc_dot_nodes:
			if (slot["node"] as MeshInstance3D).visible \
					and String(slot["info"].get("kind", "")) == "guest":
				_click_npc_dot(cam.unproject_position(
					(slot["node"] as MeshInstance3D).position))
				break
		npcdemo_stage = 2
	elif npcdemo_stage == 2 and exam_active and t > 3.0:
		npcdemo_stage = 3
	elif npcdemo_stage == 3 and t > 6.5:
		print("NPCDEMO DONE exam=", exam_active)
		get_tree().quit()
		return
	_nav_step(delta)
	_set_state(t)
	if int(t * 10.0) != int((t - delta) * 10.0) and t > 0.3:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/npcframe_%03d.png" % int(t * 10.0))

func _run_markdemo(delta: float) -> void:
	# 户外涟漪+高亮演示: 点摊位走近到位高亮 -> 点地面取消 ->
	# 再点高亮 -> 再点对话; 捕获帧拼GIF(Hao 2026-12-25)
	markdemo_t += delta
	var t := markdemo_t
	if markdemo_stage == 0:
		DirAccess.remove_absolute("user://nightingale_p14.cfg")
		_p14_setup_free()
		story_dead = true; p14_stage = 5; battle_done = false
		p14_clock = 21 * 60 + 40; p14_money = 60
		hero_level = 0; hero_x = 9.6; hero_zoff = 0.0
		_apply_level_visibility()
		_unlock_audio()
		markdemo_stage = 1
	elif markdemo_stage == 1 and t > 0.7:
		_click_dot("stall_11.0")
		markdemo_stage = 2
	elif markdemo_stage == 2 and armed_dot == "stall_11.0" and t > 3.4:
		_click_ground_x(9.9)  # 点别处取消高亮
		markdemo_stage = 3
	elif markdemo_stage == 3 and t > 4.8:
		_click_dot("stall_11.0")
		markdemo_stage = 4
	elif markdemo_stage == 4 and armed_dot == "stall_11.0" and t > 6.6:
		_click_dot("stall_11.0")  # 已高亮再点才交互
		markdemo_stage = 5
	elif markdemo_stage == 5 and t > 9.0:
		print("MARKDEMO DONE exam=", exam_active)
		get_tree().quit()
		return
	_nav_step(delta)
	_set_state(t)
	if int(t * 10.0) != int((t - delta) * 10.0) and t > 0.3:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/markframe_%03d.png" % int(t * 10.0))

func _run_bardemo(delta: float) -> void:
	# 街道进门 -> 室内走到B01见阿May -> B04柜台 -> 出门回街道, 捕获帧拼GIF
	bardemo_t += delta
	var t := bardemo_t
	if bardemo_stage == 0:
		DirAccess.remove_absolute("user://nightingale_p14.cfg")
		_p14_setup_free()
		p14_called = true
		p14_stage = 2
		p14_money = 60
		p14_clock = 21 * 60 + 40
		hero_level = 0; hero_x = -17.5; hero_zoff = 0.0
		_apply_level_visibility()
		_update_p14_hud()
		_unlock_audio()  # 有声演示: 街道->BAR场所音交叉淡化
		bardemo_stage = 1
	elif bardemo_stage == 1 and t > 0.4:
		_click_dot("shop_-13.6")
		bardemo_stage = 2
	elif bardemo_stage == 2 and not nav_has and armed_dot == "shop_-13.6":
		_click_dot("shop_-13.6")
		bardemo_stage = 3
	elif bardemo_stage == 3 and hero_level == 5 and t > 4.2:
		_click_dot("bar_b01")
		bardemo_stage = 4
	elif bardemo_stage == 4 and not nav_has and armed_dot == "bar_b01":
		_click_dot("bar_b01")
		bardemo_stage = 5
	elif bardemo_stage == 5 and exam_active:
		if fmod(t, 1.4) < delta:
			if _advance_open_line():
				exam_active = false
				if pending_choice != "":
					_choice_picked("meet_show")
					bardemo_stage = 6
	elif bardemo_stage == 6 and exam_active:
		if fmod(t, 1.1) < delta:
			if _advance_open_line():
				exam_active = false
				bardemo_stage = 7
	elif bardemo_stage == 7:
		_update_may_placement()
		_click_dot("bar_b04")
		bardemo_stage = 8
	elif bardemo_stage == 8 and not nav_has and armed_dot == "bar_b04":
		_click_dot("bar_exit")
		bardemo_stage = 9
	elif bardemo_stage == 9 and not nav_has and armed_dot == "bar_exit":
		_click_dot("bar_exit")
		bardemo_stage = 10
	elif bardemo_stage == 10 and hero_level == 0 and not nav_z_has and t > 16.0:
		print("BARDEMO DONE level=", hero_level, " x=", hero_x)
		get_tree().quit()
		return
	_nav_step(delta)
	_update_audio_mix(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t)
	if int(t * 10.0) != int((t - delta) * 10.0) and t > 0.5:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/barframe_%03d.png" % int(t * 10.0))

# ================= I2 诊所（level 6 表层 / level 7 地下，docs/13）=================
# 表层 10.4x4.4 诊所9件GLB按layout.json原坐标; 员工门东端墙z=0.85初始锁闭;
# 地下独立场景冷白低照度+6件专属GLB; 老板沈医生128帧专属动作(Hao供包)。
const CLINIC_FOOTPRINTS := [
	[1.25, 2.10, 1.66, 0.78], [3.13, 2.05, 1.678, 0.58],
	[4.55, 3.87, 1.02, 0.60], [6.40, 2.20, 2.08, 0.85],
	[6.40, 3.19, 2.46, 0.31], [8.62, 3.87, 0.84, 0.59],
	[8.04, 2.15, 0.674, 0.515], [9.72, 3.87, 0.92, 0.44],
	[9.78, 2.15, 0.38, 0.445]]
const CLINIC_B_FOOTPRINTS := [  # 地下6GLB施工包(Hao 2026-12-24)
	[3.20, 1.55, 2.08, 0.85], [5.40, 3.90, 1.02, 0.64],
	[7.20, 3.90, 1.60, 0.56], [9.00, 2.20, 1.80, 0.80],
	[10.60, 3.90, 0.92, 0.44], [4.76, 2.55, 0.54, 0.44],
	[2.35, 2.45, 0.54, 0.44]]

func _in_clinic() -> bool:
	return hero_level in [6, 7]

func _clinic_origin() -> float:
	return CLINIC_B_X if hero_level == 7 else CLINIC_X

func _clinic_w() -> float:
	return CLINIC_B_W if hero_level == 7 else CLINIC_W

func _clinic_d() -> float:
	return CLINIC_B_D if hero_level == 7 else CLINIC_D

func _clinic_blocked(lx: float, lz: float) -> bool:
	if lx < 0.32 or lx > _clinic_w() - 0.32 or lz < 0.28 \
			or lz > _clinic_d() - 0.32:
		return true
	var fps: Array = CLINIC_B_FOOTPRINTS if hero_level == 7 \
		else CLINIC_FOOTPRINTS
	for f in fps:
		if absf(lx - float(f[0])) < float(f[2]) / 2.0 + 0.20 \
				and absf(lz - float(f[1])) < float(f[3]) / 2.0 + 0.20:
			return true
	return false

func _clinic_path_to(tx: float, tz: float) -> Array:
	# 0.2m网格BFS(家具footprint碰撞), 不穿家具/员工区; 结果抽稀
	var origin := _clinic_origin()
	var start := Vector2(hero_x - origin, hero_clinic_z)
	var goal := Vector2(tx - origin, tz)
	var step := 0.2
	var gw := int(_clinic_w() / step) + 1
	var gh := int(_clinic_d() / step) + 1
	var si := Vector2i(clampi(int(round(start.x / step)), 0, gw - 1),
		clampi(int(round(start.y / step)), 0, gh - 1))
	var gi := Vector2i(clampi(int(round(goal.x / step)), 0, gw - 1),
		clampi(int(round(goal.y / step)), 0, gh - 1))
	var prev := {}
	var queue: Array = [si]
	prev[si] = si
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1),
		Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1),
		Vector2i(-1, 1), Vector2i(-1, -1)]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if cur == gi:
			break
		for d in dirs:
			var n: Vector2i = cur + d
			if n.x < 0 or n.y < 0 or n.x >= gw or n.y >= gh \
					or prev.has(n):
				continue
			if n != gi and (_clinic_blocked(n.x * step, n.y * step)
					or _clinic_blocked(n.x * step + 0.07, n.y * step)
					or _clinic_blocked(n.x * step - 0.07, n.y * step)
					or _clinic_blocked(n.x * step, n.y * step + 0.07)
					or _clinic_blocked(n.x * step, n.y * step - 0.07)):
				continue
			prev[n] = cur
			queue.append(n)
	var path: Array = []
	if prev.has(gi):
		var cur2 := gi
		while cur2 != si:
			path.push_front(Vector2(origin + cur2.x * step, cur2.y * step))
			cur2 = prev[cur2]
	# 抽稀共线点 + 终点精确站位
	var slim: Array = []
	for i in path.size():
		if i == 0 or i == path.size() - 1:
			slim.append(path[i])
		else:
			var a: Vector2 = path[i - 1]
			var b: Vector2 = path[i]
			var c: Vector2 = path[i + 1]
			if absf((b - a).angle_to(c - b)) > 0.01:
				slim.append(b)
	slim.append(Vector2(tx, tz))
	return slim

func _clinic_nav_step(delta: float) -> void:
	if clinic_path.is_empty():
		nav_has = false
		hero_running = false
		if nav_face != 0:
			hero_dir = nav_face
		if pending_dot != "":
			armed_dot = pending_dot
			pending_dot = ""
		return
	var wp: Vector2 = clinic_path[0]
	var d := wp - Vector2(hero_x, hero_clinic_z)
	var dist := d.length()
	if dist < 0.06:
		clinic_path.pop_front()
		if clinic_path.is_empty():
			_clinic_nav_step(delta)
		return
	var step := minf(dist, delta * _hero_speed() \
		* (1.9 if hero_running else 1.0))
	var mv := d / dist * step
	if absf(mv.x) > 0.001:
		hero_dir = 1 if mv.x > 0.0 else -1
	var origin := _clinic_origin()
	var nx := clampf(hero_x + mv.x, origin + 0.35,
		origin + _clinic_w() - 0.35)
	if not _clinic_blocked(nx - origin, hero_clinic_z):
		hero_x = nx
	var nz := clampf(hero_clinic_z + mv.y, 0.30, _clinic_d() - 0.35)
	if not _clinic_blocked(hero_x - origin, nz):
		hero_clinic_z = nz
	hero_floor = 0.0

func _enter_clinic() -> void:
	_cancel_nav()
	hero_level = 6
	hero_x = CLINIC_X + 0.7
	hero_clinic_z = 0.65
	hero_zoff = 0.0
	hero_floor = 0.0
	hero_dir = 1
	_apply_level_visibility()
	if clinic_guests:
		clinic_guests.populate_instant()
	_update_doctor(0.016)
	_update_p14_hud()
	print("ENTER CLINIC interior")
	_clinic_maybe_night_event()

func _exit_clinic() -> void:
	_cancel_nav()
	hero_level = 0
	hero_x = 1.9
	hero_zoff = -3.6
	hero_floor = 0.0
	hero_dir = 1
	nav_z = 0.0
	nav_z_has = true
	pending_dot = "shop_1.9"
	_apply_level_visibility()
	_update_p14_hud()
	print("EXIT CLINIC to street door")

func _clinic_to_basement() -> void:
	_cancel_nav()
	hero_level = 7
	hero_x = CLINIC_B_X + 0.85
	hero_clinic_z = 0.85
	hero_floor = 0.0
	hero_dir = 1
	_apply_level_visibility()
	_update_p14_hud()
	print("ENTER CLINIC basement")

func _clinic_to_surface() -> void:
	_cancel_nav()
	hero_level = 6
	hero_x = CLINIC_X + 9.55
	hero_clinic_z = 0.85
	hero_floor = 0.0
	hero_dir = -1
	_apply_level_visibility()
	_update_p14_hud()
	print("EXIT CLINIC basement to surface")

func _clinic_light(parent: Node3D, pos: Vector3, color: Color,
		energy: float, range_m: float, kind: String) -> OmniLight3D:
	var l := omni(parent, pos, color, energy, range_m)
	clinic_lights.append([l, energy, kind])
	return l

func _clinic_glb(parent: Node3D, origin: float, model: String,
		lx: float, lz: float, tint: Color) -> void:
	var inst := _glb_instance(
		"res://nightingale_interiors_v1/02_CLINIC/models/" + model + ".glb")
	inst.position = Vector3(origin + lx, 0.0, -lz)
	inst.rotation.y = PI
	parent.add_child(inst)
	_tune_glb(inst, L_WORLD, 0.42, 0.55, tint)
	var meshes: Array = []
	_collect_meshes(inst, meshes)
	for mi in meshes:
		(mi as MeshInstance3D).cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	blob(parent, Vector3(origin + lx, 0.015, -lz + 0.08), 1.1)

func _build_clinic() -> void:
	clinic_root = Node3D.new()
	clinic_root.name = "ClinicInterior"
	add_child(clinic_root)
	# 表层: 脏白瓷砖/墨绿下半墙/深灰橡胶地板, 冷青荧光+挂号暖光
	var tile := mat_color(Color(0.58, 0.64, 0.62), 0.85)
	var tile_cool := mat_color(Color(0.44, 0.50, 0.48), 0.9)
	var green := mat_color(Color(0.11, 0.24, 0.20), 0.45, 0.08)
	var green_dark := mat_color(Color(0.08, 0.16, 0.14), 0.5, 0.05)
	var steel := mat_color(Color(0.42, 0.46, 0.48), 0.35, 0.7)
	var ceil_m := mat_color(Color(0.34, 0.36, 0.35), 0.95)
	var floor_m := mat_color(Color(0.16, 0.17, 0.17), 0.55, 0.05)
	box(clinic_root, Vector3(CLINIC_X + 5.2, -0.05, -2.2),
		Vector3(10.8, 0.1, 4.8), floor_m)
	box(clinic_root, Vector3(CLINIC_X + 5.2, 1.55, -4.49),
		Vector3(10.8, 3.1, 0.18), tile)
	box(clinic_root, Vector3(CLINIC_X + 5.2, 0.45, -4.38),
		Vector3(10.4, 0.9, 0.05), green)
	box(clinic_root, Vector3(CLINIC_X - 0.09, 1.55, -2.2),
		Vector3(0.18, 3.1, 4.6), tile_cool)
	# 东端墙: 员工门洞中心z=0.85净宽0.95高2.1, 墙分三段留洞
	box(clinic_root, Vector3(CLINIC_X + 10.49, 1.55, -0.19),
		Vector3(0.18, 3.1, 0.38), tile_cool)
	box(clinic_root, Vector3(CLINIC_X + 10.49, 1.55, -2.86),
		Vector3(0.18, 3.1, 3.08), tile_cool)
	box(clinic_root, Vector3(CLINIC_X + 10.49, 2.60, -0.85),
		Vector3(0.18, 1.0, 0.95), tile_cool)
	box(clinic_root, Vector3(CLINIC_X + 10.40, 0.45, -2.86),
		Vector3(0.05, 0.9, 3.08), green)
	# 员工门扇: 旧金属+磨砂玻璃+STAFF ONLY牌(锁闭时关, 开锁后贴墙开)
	clinic_staff_leaf = Node3D.new()
	clinic_staff_leaf.position = Vector3(CLINIC_X + 10.42, 0, -0.38)
	clinic_root.add_child(clinic_staff_leaf)
	box(clinic_staff_leaf, Vector3(0, 1.05, -0.47),
		Vector3(0.05, 2.1, 0.94), steel)
	var frost := StandardMaterial3D.new()
	frost.albedo_color = Color(0.62, 0.78, 0.80, 0.12)
	frost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	frost.roughness = 0.95  # 哑光磨砂无镜面反光(Hao 2026-12-24)
	frost.metallic = 0.0
	frost.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	frost.emission_enabled = true
	frost.emission = Color(0.55, 0.75, 0.78)
	frost.emission_energy_multiplier = 0.05
	clinic_emissives.append([frost, 0.05, "frost"])
	box(clinic_staff_leaf, Vector3(-0.035, 1.55, -0.47),
		Vector3(0.02, 0.8, 0.6), frost)
	box(clinic_staff_leaf, Vector3(-0.04, 1.02, -0.47),
		Vector3(0.02, 0.16, 0.62), mat_color(Color(0.75, 0.72, 0.62), 0.7))
	cyl(clinic_staff_leaf, Vector3(-0.08, 1.02, -0.82), 0.03, 0.14,
		steel, L_WORLD, Vector3(0, 0, PI / 2))
	# 天花后段+荧光灯管(冷白, 白天收夜晚亮)
	box(clinic_root, Vector3(CLINIC_X + 5.2, 3.18, -3.5),
		Vector3(10.8, 0.16, 2.0), ceil_m)
	for lx in [1.6, 4.2, 6.8, 9.2]:
		var tube_m := _apt_emissive(Color(0.82, 0.94, 0.96), 1.3)
		clinic_emissives.append([tube_m, 1.3, "fluor"])
		box(clinic_root, Vector3(CLINIC_X + lx, 3.02, -2.6),
			Vector3(1.5, 0.05, 0.18), tube_m)
	# 前墙全删(Hao 2026-12-24 23:33): 上下挡墙/窗楣/窗台/玻璃/窗框全不要,
	# 整个画面干净开阔的室内, 只在左边留一个门(门框+门扇, 白点点击出去)
	box(clinic_root, Vector3(CLINIC_X + 0.2, 1.05, 0.0),
		Vector3(0.09, 2.1, 0.2), green_dark)
	box(clinic_root, Vector3(CLINIC_X + 1.2, 1.05, 0.0),
		Vector3(0.09, 2.1, 0.2), green_dark)
	box(clinic_root, Vector3(CLINIC_X + 0.7, 2.13, 0.0),
		Vector3(1.09, 0.09, 0.2), green_dark)
	# 门扇向内开贴左墙(实心嵌板无玻璃, 同BAR口径)
	box(clinic_root, Vector3(CLINIC_X + 0.16, 1.05, -0.52),
		Vector3(0.05, 2.1, 0.96), green)
	box(clinic_root, Vector3(CLINIC_X + 0.20, 1.45, -0.52),
		Vector3(0.03, 0.85, 0.72), green_dark)
	cyl(clinic_root, Vector3(CLINIC_X + 0.24, 1.02, -0.92), 0.03, 0.14,
		steel, L_WORLD, Vector3(PI / 2, 0, 0))
	# 墙面: 眼科E字表/营业牌/付款纸(少量, 不贴满)
	box(clinic_root, Vector3(CLINIC_X + 3.2, 2.1, -4.37),
		Vector3(0.55, 0.8, 0.03), mat_color(Color(0.85, 0.84, 0.78), 0.8))
	box(clinic_root, Vector3(CLINIC_X + 1.9, 2.2, -4.37),
		Vector3(0.7, 0.45, 0.03), mat_color(Color(0.72, 0.68, 0.55), 0.8))
	# 9件GLB layout.json原坐标
	var items := [["reception_desk", 1.25, 2.10],
		["waiting_bench", 3.13, 2.05], ["medicine_cabinet", 4.55, 3.87],
		["exam_cot", 6.40, 2.20], ["privacy_screen", 6.40, 3.19],
		["handwash_sink", 8.62, 3.87], ["medical_trolley", 8.04, 2.15],
		["supply_shelf", 9.72, 3.87], ["medical_waste_bin", 9.78, 2.15]]
	for it in items:
		_clinic_glb(clinic_root, CLINIC_X, String(it[0]),
			float(it[1]), float(it[2]), Color(0.80, 0.84, 0.82))
	# 三灯区: 挂号暖白/候诊中性/诊疗冷白 + 窗光
	_clinic_light(clinic_root, Vector3(CLINIC_X + 1.4, 2.5, -2.2),
		Color(1.0, 0.82, 0.62), 1.25, 4.6, "warm")
	_clinic_light(clinic_root, Vector3(CLINIC_X + 3.4, 2.7, -3.2),
		Color(0.88, 0.94, 0.94), 0.75, 5.0, "fluor")
	_clinic_light(clinic_root, Vector3(CLINIC_X + 7.0, 2.7, -3.2),
		Color(0.82, 0.94, 0.98), 0.95, 5.2, "fluor")
	_clinic_light(clinic_root, Vector3(CLINIC_X + 5.4, 2.0, 0.9),
		Color(0.80, 0.88, 1.0), 1.15, 8.5, "window")
	# 客人(候诊): 清晨排队/午间中/傍晚少/深夜无, 雨天略增
	clinic_guests = preload("res://scripts/interior_guests.gd").new()
	clinic_root.add_child(clinic_guests)
	clinic_guests.setup(self, {
		"origin_x": CLINIC_X, "door": Vector2(0.7, 0.55),
		"corridor_z": 0.95, "lane_x": 4.55, "max_guests": 5,
		"rain_factor": 0.15, "seed": 20261225,
		"curve": [[0, 0], [5, 0], [7, 2], [9, 4], [12, 3],
			[15, 3], [18, 2], [20, 1], [22, 0], [24, 0]],
		"seats": [
			{"pos": Vector2(2.55, 2.05), "kind": "sit", "face": 1},
			{"pos": Vector2(3.70, 2.05), "kind": "sit", "face": -1},
			{"pos": Vector2(1.55, 2.65), "kind": "stand", "face": -1},
			{"pos": Vector2(5.30, 2.65), "kind": "stand", "face": 1},
			{"pos": Vector2(7.60, 0.85), "kind": "stand", "face": -1}]})
	# 老板沈医生专属帧(128PNG左右独立朝向, 与阿May同尺寸152x168,
	# pixel0.012/offset-4/Y0.99脚底基准, 不沿用旧占位0.045缩放与镜像)
	doctor_spr = sprite(self, _frames("shen-r-write"),
		Vector3(CLINIC_X + 2.45, 0.99, -2.75), 0.012,
		Color(0.94, 0.93, 0.90))
	doctor_spr.offset = Vector2(-4, 0)
	doctor_spr.flip_h = false
	doctor_spr.visible = false
	doctor_blob = blob(self, Vector3(CLINIC_X + 2.45, 0.02, -2.69), 0.85)
	doctor_blob.visible = false
	_register_char_lighting(doctor_spr, Color(0.94, 0.93, 0.90), 0.95,
		doctor_blob)
	_add_indoor_face_light(doctor_spr, 0.55)
	clinic_root.visible = false
	_build_clinic_basement()

func _build_clinic_basement() -> void:
	clinic_b_root = Node3D.new()
	clinic_b_root.name = "ClinicBasement"
	add_child(clinic_b_root)
	var conc := mat_color(Color(0.40, 0.45, 0.45), 0.95)
	var conc_dark := mat_color(Color(0.26, 0.29, 0.29), 0.9)
	var steel := mat_color(Color(0.40, 0.44, 0.46), 0.35, 0.7)
	var floor_m := mat_color(Color(0.13, 0.15, 0.15), 0.5, 0.05)
	box(clinic_b_root, Vector3(CLINIC_B_X + 6.0, -0.05, -2.3),
		Vector3(12.4, 0.1, 5.0), floor_m)
	box(clinic_b_root, Vector3(CLINIC_B_X + 6.0, 1.45, -4.69),
		Vector3(12.4, 2.9, 0.18), conc)
	box(clinic_b_root, Vector3(CLINIC_B_X - 0.09, 1.45, -2.3),
		Vector3(0.18, 2.9, 4.8), conc_dark)
	# 东端储藏间墙+锁门(接口预留, 本轮锁闭)
	box(clinic_b_root, Vector3(CLINIC_B_X + 11.55, 1.45, -2.3),
		Vector3(0.16, 2.9, 4.6), conc_dark)
	box(clinic_b_root, Vector3(CLINIC_B_X + 11.45, 1.05, -0.85),
		Vector3(0.06, 2.1, 0.95), steel)
	box(clinic_b_root, Vector3(CLINIC_B_X + 6.0, 2.98, -3.6),
		Vector3(12.4, 0.16, 2.2), conc_dark)
	# 入口楼梯(西端): 上行朝西端出口/表层员工门方向, 台阶西高东低
	# 向东下行进地下(Hao 2026-12-24 23:55 判原向东升高为反了);
	# 扶手同坡向东降低, 传送站位不变(西端门前)
	for i in 6:
		var step := box(clinic_b_root,
			Vector3(CLINIC_B_X + 0.35 + i * 0.28, 0.95 - i * 0.17, -3.9),
			Vector3(0.28, 0.08, 0.9), conc_dark)
		step.name = "ClinicBStair%d" % i
	var rail := cyl(clinic_b_root,
		Vector3(CLINIC_B_X + 1.05, 1.42, -3.42),
		0.025, 1.75, steel, L_WORLD, Vector3(0, 0, 1.05))
	rail.name = "ClinicBStairRail"
	# 设施: 地下专属6GLB施工包组合(Hao 2026-12-24, 观察床/冷藏/
	# 档案柜/义肢台/推车/监测仪), 组合原点CLINIC_B_X不旋转;
	# 原supply_shelf保留I1模型。材质保留PBR原色弱去饱和, 过场景光照。
	var furn := _glb_instance(
		"res://nightingale_clinic_basement_v1/basement_furniture.tscn")
	furn.position = Vector3(CLINIC_B_X, 0, 0)
	clinic_b_root.add_child(furn)
	_tune_glb(furn, L_WORLD, 0.12, 0.45, Color(0.88, 0.92, 0.92))
	var fmeshes: Array = []
	_collect_meshes(furn, fmeshes)
	for mi in fmeshes:
		(mi as MeshInstance3D).cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for bp in [[3.20, 1.55], [5.40, 3.90], [7.20, 3.90], [9.00, 2.20]]:
		blob(clinic_b_root, Vector3(CLINIC_B_X + float(bp[0]), 0.015,
			-float(bp[1]) + 0.08), 1.1)
	_clinic_glb(clinic_b_root, CLINIC_B_X, "supply_shelf", 10.60, 3.90,
		Color(0.66, 0.70, 0.68))
	# 冷白低照度: 两盏荧光+冷藏柜青光, 与表层反差
	for lx in [3.4, 8.6]:
		var tube_m := _apt_emissive(Color(0.80, 0.94, 0.97), 1.1)
		clinic_emissives.append([tube_m, 1.1, "fluor_b"])
		box(clinic_b_root, Vector3(CLINIC_B_X + lx, 2.82, -2.6),
			Vector3(1.5, 0.05, 0.18), tube_m)
	_clinic_light(clinic_b_root, Vector3(CLINIC_B_X + 3.4, 2.5, -3.0),
		Color(0.80, 0.93, 0.97), 1.35, 5.5, "fluor_b")
	_clinic_light(clinic_b_root, Vector3(CLINIC_B_X + 8.6, 2.5, -3.0),
		Color(0.80, 0.93, 0.97), 1.25, 5.5, "fluor_b")
	_clinic_light(clinic_b_root, Vector3(CLINIC_B_X + 6.0, 1.8, 0.8),
		Color(0.62, 0.74, 0.80), 0.5, 7.0, "fluor_b")
	_clinic_light(clinic_b_root, Vector3(CLINIC_B_X + 5.4, 1.4, -3.3),
		Color(0.45, 0.85, 0.90), 0.55, 2.6, "fluor_b")
	clinic_b_root.visible = false

func _set_doctor_act(act: String, dir: String) -> void:
	if doctor_act == act and doctor_dir == dir:
		return
	doctor_act = act
	doctor_dir = dir
	doctor_act_t = 0.0
	doctor_phase = 0.0
	doctor_spr.flip_h = false  # 左右独立帧, 永不镜像(机械左臂细节)
	doctor_spr.set_meta("frames", _frames("shen-" + dir + "-" + act))
	_anim_smooth(doctor_spr, 0.0)

func _doctor_go(points: Array) -> void:
	doctor_path = points.duplicate()

func _update_doctor(dt: float) -> void:
	if not doctor_spr:
		return
	var show := hero_level == 6 and story_dead
	doctor_spr.visible = show
	doctor_blob.visible = show
	if not show:
		return
	doctor_act_t += dt
	if doctor_one_shot_t > 0.0:
		doctor_one_shot_t -= dt
	# 优先级: 诊疗到位检查 > 交易递药 > 对话交谈 > 日常循环
	# 日常: 挂号台后坐写账本 -> 走廊去洗手池洗手 -> 回台电话 -> 待机
	var face_hero := "l" if hero_x < doctor_spr.position.x else "r"
	if clinic_treating:
		var tgt := Vector2(CLINIC_X + 5.45, -1.90)  # 诊疗床头前侧站位
		var cur0 := Vector2(doctor_spr.position.x, doctor_spr.position.z)
		if cur0.distance_to(tgt) > 0.08:
			_doctor_walk(dt, tgt, 1.45)
		else:
			_set_doctor_act("examine", "r")  # 面向诊疗床检查
			_anim_smooth(doctor_spr, doctor_act_t * 1.5)
	elif shop_panel and shop_panel.visible and cur_shop == "1.9":
		_set_doctor_act("trade", face_hero)
		_anim_smooth(doctor_spr, doctor_act_t * 1.8)
	elif doctor_one_shot_t > 0.0 and doctor_one_shot != "":
		_set_doctor_act(doctor_one_shot, face_hero)
		_anim_smooth(doctor_spr, doctor_act_t * 1.8)
	elif exam_active:
		_set_doctor_act("talk", face_hero)
		_anim_smooth(doctor_spr, doctor_act_t * 1.8)
	elif not doctor_path.is_empty():
		var tgt2: Vector2 = doctor_path[0]
		if _doctor_walk(dt, tgt2, 0.85):
			doctor_path.pop_front()
	else:
		match doctor_routine:
			0:  # 挂号台东侧坐写账本(全姿可见, 笔记本已绘入帧)
				_set_doctor_act("write", "r")
				_anim_smooth(doctor_spr, doctor_act_t * 1.2)
				if doctor_act_t > 11.0:
					doctor_routine = 1
					_doctor_go([Vector2(CLINIC_X + 2.45, -1.55),
						Vector2(CLINIC_X + 8.30, -1.55),
						Vector2(CLINIC_X + 8.30, -3.28)])
			1:
				doctor_routine = 2
			2:  # 洗手池前洗手(对准8.62,3.87水槽)
				_set_doctor_act("wash", "r")
				_anim_smooth(doctor_spr, doctor_act_t * 2.0)
				if doctor_act_t > 6.0:
					doctor_routine = 3
					_doctor_go([Vector2(CLINIC_X + 8.30, -1.55),
						Vector2(CLINIC_X + 2.45, -1.55),
						Vector2(CLINIC_X + 2.45, -2.75)])
			3:
				doctor_routine = 4
			4:  # 挂号台旁接电话
				_set_doctor_act("phone", "l")
				_anim_smooth(doctor_spr, doctor_act_t * 1.2)
				if doctor_act_t > 7.0:
					doctor_routine = 5
			5:  # 待机呼吸
				_set_doctor_act("idle", face_hero)
				_anim_smooth(doctor_spr, doctor_act_t * 0.9)
				if doctor_act_t > 6.0:
					doctor_routine = 0
	doctor_spr.position.y = 0.99
	doctor_blob.position = Vector3(doctor_spr.position.x, 0.02,
		doctor_spr.position.z + 0.06)

func _doctor_walk(dt: float, tgt: Vector2, speed: float) -> bool:
	var cur := Vector2(doctor_spr.position.x, doctor_spr.position.z)
	var d := tgt - cur
	if d.length() <= 0.04:
		doctor_spr.position.x = tgt.x
		doctor_spr.position.z = tgt.y
		return true
	var step := minf(d.length(), dt * speed)
	cur += d.normalized() * step
	var dir := doctor_dir
	if absf(d.x) > 0.08:
		dir = "l" if d.x < 0.0 else "r"
	_set_doctor_act("walk", dir)
	doctor_phase += step / 0.14
	_anim_smooth(doctor_spr, doctor_phase)
	doctor_spr.position.x = cur.x
	doctor_spr.position.z = cur.y
	return d.length() - step <= 0.04

func _clinic_fact_count() -> int:
	return clinic_facts.size()

func _clinic_maybe_night_event() -> void:
	if clinic_quest_stage != 3 or clinic_night_done or not story_dead:
		return
	var hour := (p14_clock / 60) % 24
	if hour >= 23 or hour < 5:
		_clinic_night_event()

func _clinic_night_event() -> void:
	_p14_say([["讨要病人的人", "沈医生。陈国强的家属托我带句话——"
		+ "人借了死人的名字活着，补助却进了死人户头。"],
		["沈医生", "……Hao，这事与你无关。你先走。"],
		["讨要病人的人", "无关？他查了三天了。今晚要么交人，"
		+ "要么把账算清。"]], "clinic_night")

func _clinic_settle_quest(how: String) -> void:
	if clinic_night_done:
		return
	clinic_night_done = true
	clinic_quest_stage = 5
	match how:
		"talk":
			clinic_doctor_rel += 1
			_p14_say([["Hao", "人还活着，补助的账我陪你们去对。"
				+ "今晚在这里动手，谁都拿不到钱。"],
				["讨要病人的人", "……三天。补助退回来，这事就翻篇。"],
				["沈医生", "谢了。这条街欠你的人情，我记在账本最后页。"]])
		"leave":
			clinic_doctor_rel -= 1
			_p14_say([["Hao", "（我转身出了诊所。身后玻璃门落锁，"
				+ "争吵声被雨声盖住。）"],
				["Hao", "第二天候诊椅空了一个位置。没人提昨晚。"]])
		"fight_win":
			clinic_doctor_rel += 2
			_p14_say([["沈医生", "下手真狠……行，病人我连夜转走，"
				+ "补助的账我自己去填。"],
				["沈医生", "地下那扇门，以后你随时能进。"]])
			clinic_staff_door_open = true
		"fight_lose":
			_p14_say([["Hao", "醒来时躺在候诊椅上，沈医生在给我缝针。"],
				["沈医生", "人被带走了。账也清了——用最难看的方式。"]])
	_p14_save()
	_update_p14_hud()

func _clinic_action(action: String) -> void:
	if not story_dead:
		return
	match action:
		"clinic_exit":
			_exit_clinic()
		"clinic_staff":
			if clinic_staff_door_open:
				_clinic_to_basement()
			else:
				_p14_say([["Hao", "员工门锁着。磨砂玻璃后是下行楼梯，"
					+ "冷气从门缝里渗出来。STAFF ONLY。"]])
		"clinic_b_exit":
			_clinic_to_surface()
		"clinic_b_storage":
			_p14_say([["Hao", "储藏间锁着。门缝里有冷藏柜的嗡鸣，"
				+ "还有消毒水压不住的铁锈味。"]])
		"clinic_c01":
			_clinic_doctor_talk()
		"clinic_c02":
			if clinic_quest_stage == 0:
				clinic_quest_stage = 1
				clinic_facts["letter"] = true
				_p14_say([["候诊的阿婆", "国强啊，你慢点……护士叫陈国强，"
					+ "我替他应一声，他耳背。"],
					["Hao", "（椅子下掉着一封补助复核信，收件人陈国强，"
					+ "三年前就该注销的户头。阿婆把信塞回了包里。）"]])
				_p14_save()
			else:
				_start_action("search", 2.0, func() -> void:
					p14_clock += 15
					_p14_say([["Hao", "候诊椅上坐了一会儿。荧光灯嗡嗡响，"
						+ "消毒水味里混着雨天的潮气。"]])
					_update_p14_hud())
		"clinic_c03":
			if clinic_quest_stage >= 1 and not clinic_facts.has("rx"):
				clinic_facts["rx"] = true
				if clinic_quest_stage < 2:
					clinic_quest_stage = 2
				_p14_say([["Hao", "药柜玻璃上贴着处方单：陈国强，"
					+ "胰岛素，每周三支。笔迹是沈医生的，"
					+ "日期从三年前排到上周。"]])
				_p14_save()
			else:
				_open_shop("1.9")
		"clinic_c04":
			_clinic_treat()
		"clinic_c06":
			_start_action("search", 1.5, func() -> void:
				_p14_say([["Hao", "洗了手。凉水冲掉街上的灰，"
					+ "也冲不掉今晚的事。"]]))
		"clinic_c07":
			_p14_say([["Hao", "医疗推车，器械排得整齐。沈医生不许外人碰——"
				+ "这条规矩他守得比执照还严。"]])
		"clinic_b_bed":
			_p14_say([["Hao", "观察病床，被单洗得发硬。床头卡片没有名字，"
				+ "只有编号和日期。"]])
		"clinic_b_fridge":
			_p14_say([["Hao", "冷藏柜里整排药剂和血袋，标签朝里。"
				+ "温度计停在四度，嗡鸣很稳。"]])
		"clinic_b_archive":
			if clinic_quest_stage >= 1 and not clinic_facts.has("archive"):
				clinic_facts["archive"] = true
				if clinic_quest_stage < 2:
					clinic_quest_stage = 2
				_p14_say([["Hao", "档案柜最下层：陈国强，死亡证明复印件，"
					+ "和一本补助代领记录。旁边还有义体进货单——"
					+ "没有批号，只有现金数。"]])
				_p14_save()
			else:
				_p14_say([["Hao", "档案柜锁着抽屉，标签全是编号。"]])
		"clinic_b_workbench":
			clinic_prosthetic_hook = true
			_p14_say([["Hao", "义肢工作台。拆开的机械手摊在台面上，"
				+ "指节里的线缆细得像血管。"],
				["沈医生", "（楼上传来他的声音）别碰那个。"
				+ "真到了要用的时候，我亲自给你装。"]])
			_p14_save()

func _clinic_doctor_talk() -> void:
	hero_dir = 1
	if clinic_quest_stage == 3:
		var hour := (p14_clock / 60) % 24
		if hour >= 23 or hour < 5:
			_clinic_night_event()
			return
	if clinic_quest_stage == 2 and _clinic_fact_count() >= 2:
		_p14_say([["Hao", "沈医生。陈国强三年前就死了，"
			+ "胰岛素却开到上周。补助还在领。"],
			["沈医生", "……你查得挺细。阿婆没医保，用她老伴的名字，"
			+ "能活。她死了，补助停，家属那边我每月补一半。"],
			["沈医生", "这事捅出去，她先死，家属也拿不回全款。"
			+ "你想怎么算，Hao？"]], "clinic_confront")
		return
	if clinic_quest_stage == 1 and not clinic_staff_door_open:
		_p14_say([["沈医生", "肩膀的伤自己包的？手法不错，就是线头留太长。"],
			["沈医生", "帮我个忙，药箱搬去地下。门我给你开——"
			+ "这条街上，我只让三个人下去过。"]], "clinic_help")
		return
	if clinic_quest_stage == 0:
		clinic_quest_stage = 1
		_p14_save()
	_p14_say([["沈医生", "挂号台这边。诊疗、买药，或者坐下说说"
		+ "你又惹上什么了。"]], "clinic_menu")

func _clinic_treat() -> void:
	if p14_hp >= 99.0 and p14_bandaged:
		_p14_say([["沈医生", "没伤别占床。出去淋雨都比躺这强。"]])
		return
	var cost := 35
	if p14_money < cost:
		_p14_say([["沈医生", "诊疗费三十五。没钱就先欠着？"
			+ "我这儿欠账的人已经排到地下了。"]])
		return
	p14_money -= cost
	clinic_treating = true
	_start_action("search", 3.0, func() -> void:
		clinic_treating = false
		p14_hp = minf(p14_hp + 45.0, hero_max_hp())
		p14_bandaged = true
		hero_wounded = false
		p14_clock += 40
		clinic_doctor_rel += 1
		_p14_say([["沈医生", "缝好了。肋骨是挫伤，养着。"
			+ "下次中枪记得先来我这，别自己逞强。"]])
		_update_p14_hud()
		_p14_save())

func _run_clinictest() -> void:
	if clinictest_done:
		return
	clinictest_done = true
	var fails := 0
	DirAccess.remove_absolute("user://nightingale_p14.cfg")
	_p14_setup_free()
	clinic_quest_stage = 0; clinic_facts = {}; clinic_choice = ""
	clinic_doctor_rel = 0; clinic_staff_door_open = false
	clinic_night_done = false; clinic_reward_done = false
	clinic_prosthetic_hook = false; clinic_treating = false
	p14_money = 200
	p14_clock = 10 * 60
	hero_level = 0; hero_x = -2.0; hero_zoff = 0.0
	_apply_level_visibility()
	# 街道两段式进诊所(入口x=1.9不变)
	_click_dot("shop_1.9"); _nav_until_done()
	if hero_level != 0 or armed_dot != "shop_1.9":
		fails += 1; print("FAIL clinic door stand level=", hero_level)
	_click_dot("shop_1.9"); _nav_until_done()
	if hero_level != 6 or absf(hero_x - (CLINIC_X + 0.7)) > 0.15:
		fails += 1; print("FAIL clinic enter level=", hero_level, " x=", hero_x)
	if not clinic_root.visible or not doctor_spr.visible:
		fails += 1; print("FAIL clinic visible/doctor")
	# 员工门初始锁闭
	_click_dot("clinic_staff"); _nav_until_done()
	if Vector2(hero_x, hero_clinic_z).distance_to(
			Vector2(CLINIC_X + 9.55, 0.85)) > 0.2:
		fails += 1; print("FAIL clinic staff stand x=", hero_x,
			" z=", hero_clinic_z)
	_click_dot("clinic_staff"); _p14_finish_dialogue()
	if hero_level != 6 or clinic_staff_door_open:
		fails += 1; print("FAIL clinic staff locked")
	# 支线: 候诊听闻 -> 医生开门 -> 地下档案 -> 药柜处方 -> 对质勒索
	_click_dot("clinic_c02"); _nav_until_done()
	_click_dot("clinic_c02"); _p14_finish_dialogue()
	if clinic_quest_stage != 1 or not clinic_facts.has("letter"):
		fails += 1; print("FAIL clinic quest stage1")
	_click_dot("clinic_c01"); _nav_until_done()
	_click_dot("clinic_c01"); _p14_finish_dialogue()
	if pending_choice != "clinic_help":
		fails += 1; print("FAIL clinic help choice ", pending_choice)
	_choice_picked("clinic_help_yes"); _p14_finish_dialogue()
	if not clinic_staff_door_open:
		fails += 1; print("FAIL clinic door opened by doctor")
	_click_dot("clinic_staff"); _nav_until_done()
	_click_dot("clinic_staff")
	if hero_level != 7:
		fails += 1; print("FAIL clinic basement level=", hero_level)
	_click_dot("clinic_b_archive"); _nav_until_done()
	_click_dot("clinic_b_archive"); _p14_finish_dialogue()
	if not clinic_facts.has("archive"):
		fails += 1; print("FAIL clinic archive fact")
	_click_dot("clinic_b_workbench"); _nav_until_done()
	_click_dot("clinic_b_workbench"); _p14_finish_dialogue()
	if not clinic_prosthetic_hook:
		fails += 1; print("FAIL clinic prosthetic hook x=", hero_x, " z=", hero_clinic_z, " armed=", armed_dot, " nav=", nav_has, " path=", clinic_path.size())
	_click_dot("clinic_b_storage"); _nav_until_done()
	_click_dot("clinic_b_storage"); _p14_finish_dialogue()
	if hero_level != 7:
		fails += 1; print("FAIL clinic storage locked")
	_click_dot("clinic_b_exit"); _nav_until_done()
	_click_dot("clinic_b_exit")
	if hero_level != 6:
		fails += 1; print("FAIL clinic back surface level=", hero_level)
	_click_dot("clinic_c03"); _nav_until_done()
	_click_dot("clinic_c03"); _p14_finish_dialogue()
	if not clinic_facts.has("rx") or clinic_quest_stage != 2:
		fails += 1; print("FAIL clinic rx fact stage=", clinic_quest_stage)
	var money0 := p14_money
	_click_dot("clinic_c01"); _nav_until_done()
	_click_dot("clinic_c01"); _p14_finish_dialogue()
	if pending_choice != "clinic_confront":
		fails += 1; print("FAIL clinic confront ", pending_choice)
	_choice_picked("clinic_extort"); _p14_finish_dialogue()
	if clinic_quest_stage != 3 or p14_money <= money0 \
			or clinic_choice != "extort":
		fails += 1; print("FAIL clinic extort money=", p14_money)
	# 深夜讨病人: 交谈解决, 防重复
	p14_clock = 23 * 60 + 30
	_clinic_maybe_night_event(); _p14_finish_dialogue()
	if pending_choice != "clinic_night":
		fails += 1; print("FAIL clinic night ", pending_choice)
	_choice_picked("clinic_night_talk"); _p14_finish_dialogue()
	if clinic_quest_stage != 5 or not clinic_night_done:
		fails += 1; print("FAIL clinic settle")
	var money1 := p14_money
	_clinic_settle_quest("talk"); _p14_finish_dialogue()
	if p14_money != money1:
		fails += 1; print("FAIL clinic repeat reward")
	# 诊疗扣款回血 + 交易买绷带
	p14_hp = 50.0; p14_bandaged = false; hero_wounded = true
	_click_dot("clinic_c04"); _nav_until_done()
	var money2 := p14_money
	_click_dot("clinic_c04"); _p14_act_until_done(); _p14_finish_dialogue()
	if p14_money != money2 - 35 or p14_hp <= 50.0:
		fails += 1; print("FAIL clinic treat money=", p14_money,
			" hp=", p14_hp)
	_click_dot("clinic_c01"); _nav_until_done()
	_click_dot("clinic_c01"); _p14_finish_dialogue()
	_choice_picked("clinic_buy"); _p14_finish_dialogue()
	if not shop_panel.visible:
		fails += 1; print("FAIL clinic shop open")
	var money3 := p14_money
	_buy("bandage", _shop_price(8))
	shop_panel.visible = false
	if p14_money != money3 - _shop_price(8):
		fails += 1; print("FAIL clinic buy bandage")
	# 存档在诊所 -> 读档位置/支线/门锁一致
	_p14_save()
	hero_level = 0; hero_x = 0.0
	if not _p14_load():
		fails += 1; print("FAIL clinic load")
	_p14_finish_dialogue()
	if hero_level != 6 or clinic_quest_stage != 5 \
			or not clinic_staff_door_open or clinic_choice != "extort":
		fails += 1; print("FAIL clinic load state level=", hero_level,
			" stage=", clinic_quest_stage)
	# 出门回街道
	_click_dot("clinic_exit"); _nav_until_done()
	_click_dot("clinic_exit"); _nav_until_done()
	if hero_level != 0 or absf(hero_x - 1.9) > 0.1:
		fails += 1; print("FAIL clinic exit level=", hero_level, " x=", hero_x)
	# 沈医生专属帧+地下6GLB(Hao 2026-12-24供包): 不镜像/同阿May尺寸
	var dfr: Array = doctor_spr.get_meta("frames")
	if not String(dfr[0]).begins_with("shen-") or doctor_spr.flip_h \
			or absf(doctor_spr.pixel_size - 0.012) > 0.0001:
		fails += 1; print("FAIL clinic shen frames ", dfr[0],
			" flip=", doctor_spr.flip_h, " px=", doctor_spr.pixel_size)
	_set_doctor_act("examine", "l")
	if not String((doctor_spr.get_meta("frames") as Array)[0]) \
			.begins_with("shen-l-examine") or doctor_spr.flip_h:
		fails += 1; print("FAIL clinic shen left examine")
	_set_doctor_act("write", "r")
	var furn_node := clinic_b_root.get_node_or_null("BasementFurnitureOnly")
	if furn_node == null or furn_node.get_child_count() < 6:
		fails += 1; print("FAIL clinic basement 6glb node")
	else:
		var bmeshes: Array = []
		_collect_meshes(furn_node, bmeshes)
		if bmeshes.size() < 6:
			fails += 1; print("FAIL clinic basement meshes ", bmeshes.size())
	# 前墙全删(Hao 2026-12-24 23:33): z≈0平面只许左侧门框(x<1.3)
	var front_meshes := 0
	var stack: Array = [clinic_root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for ch in nd.get_children():
			stack.append(ch)
		if nd is MeshInstance3D:
			var gp := (nd as MeshInstance3D).global_position
			if gp.z > -0.1 and gp.x > CLINIC_X + 1.3:
				front_meshes += 1
				print("CLINIC front wall mesh at ", gp)
	if front_meshes > 0:
		fails += 1; print("FAIL clinic front wall meshes ", front_meshes)
	# 地下楼梯方向(Hao 2026-12-24 23:55): 上行朝西端出口, 西高东低
	var stair_w := clinic_b_root.get_node_or_null("ClinicBStair0")
	var stair_e := clinic_b_root.get_node_or_null("ClinicBStair5")
	var stair_rail := clinic_b_root.get_node_or_null("ClinicBStairRail")
	if stair_w == null or stair_e == null or stair_rail == null \
			or (stair_w as Node3D).position.y \
				<= (stair_e as Node3D).position.y \
			or (stair_w as Node3D).position.x \
				>= (stair_e as Node3D).position.x \
			or (stair_rail as Node3D).rotation.z <= 0.0:
		fails += 1; print("FAIL clinic basement stair direction")
	# 观察床前移不挡楼梯(Hao 2026-12-24 23:58): 床z=1.55靠镜头,
	# 监测仪随床头z=2.45; 楼梯下行->通行带/床后道/床前道全通
	var bed_node := clinic_b_root.get_node_or_null(
		"BasementFurnitureOnly/B01_Bed")
	var mon_node := clinic_b_root.get_node_or_null(
		"BasementFurnitureOnly/B06_Monitor")
	if bed_node == null or mon_node == null \
			or absf((bed_node as Node3D).position.z + 1.55) > 0.01 \
			or absf((mon_node as Node3D).position.z + 2.45) > 0.01:
		fails += 1; print("FAIL clinic basement bed/monitor z")
	var lvl_keep := hero_level
	hero_level = 7
	var chan_blocked := false
	for i in 16:  # 楼梯下行口(x=1.8)南下到通行带
		if _clinic_blocked(1.8, 3.8 - i * 0.2):
			chan_blocked = true
	for i in 15:  # 床后道东行(z=3.1)
		if _clinic_blocked(1.8 + i * 0.2, 3.1):
			chan_blocked = true
	for i in 42:  # 床前通行带东行(z=0.6)
		if _clinic_blocked(0.85 + i * 0.2, 0.6):
			chan_blocked = true
	hero_level = lvl_keep
	if chan_blocked:
		fails += 1; print("FAIL clinic basement bed blocks channel")
	print("CLINICTEST ", "PASS enter-stafflock-quest-basement-confront-"
		+ "night-treat-trade-save-exit" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit()

func _run_clinicdemo(delta: float) -> void:
	clinicdemo_t += delta
	var t := clinicdemo_t
	if clinicdemo_stage == 0:
		DirAccess.remove_absolute("user://nightingale_p14.cfg")
		_p14_setup_free()
		p14_money = 120
		p14_clock = 21 * 60 + 20
		hero_level = 0; hero_x = -3.5; hero_zoff = 0.0
		clinic_staff_door_open = true
		_apply_level_visibility()
		_update_p14_hud()
		clinicdemo_stage = 1
	elif clinicdemo_stage == 1 and t > 0.4:
		_click_dot("shop_1.9")
		clinicdemo_stage = 2
	elif clinicdemo_stage == 2 and not nav_has and armed_dot == "shop_1.9":
		_click_dot("shop_1.9")
		clinicdemo_stage = 3
	elif clinicdemo_stage == 3 and hero_level == 6 and t > 5.0:
		_click_dot("clinic_c02")
		clinicdemo_stage = 4
	elif clinicdemo_stage == 4 and not nav_has and armed_dot == "clinic_c02":
		_click_dot("clinic_staff")
		clinicdemo_stage = 5
	elif clinicdemo_stage == 5 and not nav_has and armed_dot == "clinic_staff":
		_click_dot("clinic_staff")
		clinicdemo_stage = 6
	elif clinicdemo_stage == 6 and hero_level == 7 and t > 12.0:
		_click_dot("clinic_b_workbench")
		clinicdemo_stage = 7
	elif clinicdemo_stage == 7 and not nav_has \
			and armed_dot == "clinic_b_workbench":
		_click_dot("clinic_b_exit")
		clinicdemo_stage = 8
	elif clinicdemo_stage == 8 and not nav_has and armed_dot == "clinic_b_exit":
		_click_dot("clinic_b_exit")
		clinicdemo_stage = 9
	elif clinicdemo_stage == 9 and hero_level == 6 and t > 19.0:
		_click_dot("clinic_exit")
		clinicdemo_stage = 10
	elif clinicdemo_stage == 10 and not nav_has and armed_dot == "clinic_exit":
		_click_dot("clinic_exit")
		clinicdemo_stage = 11
	elif clinicdemo_stage == 11 and hero_level == 0 and t > 23.0:
		print("CLINICDEMO DONE level=", hero_level, " x=", hero_x)
		get_tree().quit()
		return
	_nav_step(delta)
	cam_floor = lerpf(cam_floor, hero_floor, min(delta * 3.0, 1.0))
	_set_state(t)
	if int(t * 10.0) != int((t - delta) * 10.0) and t > 0.5:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/clinicframe_%03d.png" % int(t * 10.0))

# ================= I3 ALIMENTARI杂货店(docs/13, Hao 2026-12-24) =================
# 表层原8GLB layout坐标9.6x3.95, 街道入口x=12.9不变, 前墙全删只留左门;
# 员工门入口对侧东端墙z=0.85净宽0.95, 门后独立储藏室4.5x3.5,
# 后巷卸货出口预留接口锁闭不扩街。老板娘林姨专属72PNG九动作已接入
# (Hao 2026-12-25供包, 与阿May/沈医生同152x168规格, 归档assets-lin-v1)。
const ALI_FOOTPRINTS := [
	[1.22, 2.50, 1.72, 0.726], [3.03, 3.35, 1.62, 0.564],
	[4.90, 3.35, 1.62, 0.564], [6.73, 3.27, 1.38, 0.761],
	[8.55, 3.04, 1.65, 0.861], [0.60, 3.51, 0.79, 0.493],
	[7.72, 1.76, 0.78, 0.53], [2.30, 1.83, 0.62, 0.55]]
const ALI_S_FOOTPRINTS := [  # 储藏室: 纸箱堆/货架/账本桌/锁柜
	[0.75, 3.05, 1.1, 0.7], [2.2, 3.05, 1.2, 0.7],
	[3.7, 3.0, 1.3, 0.8], [0.65, 1.95, 0.9, 0.6],
	[4.05, 1.95, 0.8, 0.6]]

func _ali_origin() -> float:
	return ALI_S_X if hero_level == 10 else ALI_X

func _ali_w() -> float:
	return ALI_S_W if hero_level == 10 else ALI_W

func _ali_d() -> float:
	return ALI_S_D if hero_level == 10 else ALI_D

func _ali_blocked(lx: float, lz: float) -> bool:
	if lx < 0.32 or lx > _ali_w() - 0.32 or lz < 0.28 \
			or lz > _ali_d() - 0.32:
		return true
	var fps: Array = ALI_S_FOOTPRINTS if hero_level == 10 \
		else ALI_FOOTPRINTS
	for f in fps:
		if absf(lx - float(f[0])) < float(f[2]) / 2.0 + 0.20 \
				and absf(lz - float(f[1])) < float(f[3]) / 2.0 + 0.20:
			return true
	return false

func _ali_path_to(tx: float, tz: float) -> Array:
	var origin := _ali_origin()
	var start := Vector2(hero_x - origin, hero_ali_z)
	var goal := Vector2(tx - origin, tz)
	var step := 0.2
	var gw := int(_ali_w() / step) + 1
	var gh := int(_ali_d() / step) + 1
	var si := Vector2i(clampi(int(round(start.x / step)), 0, gw - 1),
		clampi(int(round(start.y / step)), 0, gh - 1))
	var gi := Vector2i(clampi(int(round(goal.x / step)), 0, gw - 1),
		clampi(int(round(goal.y / step)), 0, gh - 1))
	var prev := {}
	var queue: Array = [si]
	prev[si] = si
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1),
		Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1),
		Vector2i(-1, 1), Vector2i(-1, -1)]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if cur == gi:
			break
		for d in dirs:
			var n: Vector2i = cur + d
			if n.x < 0 or n.y < 0 or n.x >= gw or n.y >= gh \
					or prev.has(n):
				continue
			if n != gi and (_ali_blocked(n.x * step, n.y * step)
					or _ali_blocked(n.x * step + 0.07, n.y * step)
					or _ali_blocked(n.x * step - 0.07, n.y * step)
					or _ali_blocked(n.x * step, n.y * step + 0.07)
					or _ali_blocked(n.x * step, n.y * step - 0.07)):
				continue
			prev[n] = cur
			queue.append(n)
	var path: Array = []
	if prev.has(gi):
		var cur2 := gi
		while cur2 != si:
			path.push_front(Vector2(origin + cur2.x * step, cur2.y * step))
			cur2 = prev[cur2]
	var slim: Array = []
	for i in path.size():
		if i == 0 or i == path.size() - 1:
			slim.append(path[i])
		else:
			var a: Vector2 = path[i - 1]
			var b: Vector2 = path[i]
			var c: Vector2 = path[i + 1]
			if absf((b - a).angle_to(c - b)) > 0.01:
				slim.append(b)
	slim.append(Vector2(tx, tz))
	return slim

func _ali_nav_step(delta: float) -> void:
	if ali_path.is_empty():
		nav_has = false
		hero_running = false
		if nav_face != 0:
			hero_dir = nav_face
		if pending_dot != "":
			armed_dot = pending_dot
			pending_dot = ""
		return
	var wp: Vector2 = ali_path[0]
	var d := wp - Vector2(hero_x, hero_ali_z)
	var dist := d.length()
	if dist < 0.06:
		ali_path.pop_front()
		if ali_path.is_empty():
			_ali_nav_step(delta)
		return
	var step := minf(dist, delta * _hero_speed()
		* (1.9 if hero_running else 1.0))
	var mv := d / dist * step
	if absf(mv.x) > 0.001:
		hero_dir = 1 if mv.x > 0.0 else -1
	var origin := _ali_origin()
	var nx := clampf(hero_x + mv.x, origin + 0.35,
		origin + _ali_w() - 0.35)
	if not _ali_blocked(nx - origin, hero_ali_z):
		hero_x = nx
	var nz := clampf(hero_ali_z + mv.y, 0.30, _ali_d() - 0.35)
	if not _ali_blocked(hero_x - origin, nz):
		hero_ali_z = nz
	hero_floor = 0.0

func _enter_ali() -> void:
	_cancel_nav()
	hero_level = 8
	hero_x = ALI_X + 0.7
	hero_ali_z = 0.65
	hero_zoff = 0.0
	hero_floor = 0.0
	hero_dir = 1
	_apply_level_visibility()
	if ali_guests:
		ali_guests.populate_instant()
	_update_lin(0.016)
	_update_p14_hud()
	print("ENTER ALIMENTARI interior")

func _exit_ali() -> void:
	_cancel_nav()
	hero_level = 0
	hero_x = 12.9
	hero_zoff = -3.6
	hero_floor = 0.0
	hero_dir = 1
	nav_z = 0.0
	nav_z_has = true
	pending_dot = "shop_12.9"
	_apply_level_visibility()
	_update_p14_hud()
	print("EXIT ALIMENTARI to street door")

func _ali_to_storage() -> void:
	_cancel_nav()
	hero_level = 10
	hero_x = ALI_S_X + 0.85
	hero_ali_z = 0.85
	hero_floor = 0.0
	hero_dir = 1
	_apply_level_visibility()
	_update_p14_hud()
	print("ENTER ALIMENTARI storage")

func _ali_to_surface() -> void:
	_cancel_nav()
	hero_level = 8
	hero_x = ALI_X + 8.75
	hero_ali_z = 0.85
	hero_floor = 0.0
	hero_dir = -1
	_apply_level_visibility()
	_update_p14_hud()
	print("EXIT ALIMENTARI storage to surface")

func _ali_light(parent: Node3D, pos: Vector3, color: Color,
		energy: float, range_m: float, kind: String) -> OmniLight3D:
	var l := omni(parent, pos, color, energy, range_m)
	ali_lights.append([l, energy, kind])
	return l

func _ali_glb(parent: Node3D, origin: float, model: String,
		lx: float, lz: float, tint: Color) -> void:
	var inst := _glb_instance(
		"res://nightingale_interiors_v1/03_ALIMENTARI/models/"
		+ model + ".glb")
	inst.position = Vector3(origin + lx, 0.0, -lz)
	inst.rotation.y = PI
	parent.add_child(inst)
	_tune_glb(inst, L_WORLD, 0.40, 0.55, tint)
	var meshes: Array = []
	_collect_meshes(inst, meshes)
	for mi in meshes:
		(mi as MeshInstance3D).cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	blob(parent, Vector3(origin + lx, 0.015, -lz + 0.08), 1.1)

func _build_ali() -> void:
	ali_root = Node3D.new()
	ali_root.name = "AlimentariInterior"
	add_child(ali_root)
	# 意大利华人杂货铺: 奶油墙/墨绿下半/暖荧光/中文手写价牌(程序色块)
	var cream := mat_color(Color(0.44, 0.40, 0.31), 0.9)
	var cream_cool := mat_color(Color(0.36, 0.33, 0.27), 0.9)
	var green := mat_color(Color(0.10, 0.22, 0.16), 0.45, 0.08)
	var green_dark := mat_color(Color(0.07, 0.15, 0.11), 0.5, 0.05)
	var steel := mat_color(Color(0.42, 0.44, 0.44), 0.35, 0.7)
	var ceil_m := mat_color(Color(0.36, 0.34, 0.30), 0.95)
	var floor_m := mat_color(Color(0.20, 0.18, 0.15), 0.55, 0.05)
	box(ali_root, Vector3(ALI_X + 4.8, -0.05, -1.98),
		Vector3(10.0, 0.1, 4.35), floor_m)
	box(ali_root, Vector3(ALI_X + 4.8, 1.58, -4.04),
		Vector3(10.0, 3.15, 0.18), cream)
	box(ali_root, Vector3(ALI_X + 4.8, 0.45, -3.93),
		Vector3(9.6, 0.9, 0.05), green)
	box(ali_root, Vector3(ALI_X - 0.09, 1.58, -1.98),
		Vector3(0.18, 3.15, 4.15), cream_cool)
	# 东端墙员工门洞: 中心z=0.85净宽0.95高2.1(入口对侧储货端)
	box(ali_root, Vector3(ALI_X + 9.69, 1.58, -0.19),
		Vector3(0.18, 3.15, 0.38), cream_cool)
	box(ali_root, Vector3(ALI_X + 9.69, 1.58, -2.64),
		Vector3(0.18, 3.15, 2.63), cream_cool)
	box(ali_root, Vector3(ALI_X + 9.69, 2.63, -0.85),
		Vector3(0.18, 1.05, 0.95), cream_cool)
	box(ali_root, Vector3(ALI_X + 9.60, 0.45, -2.64),
		Vector3(0.05, 0.9, 2.63), green)
	# 员工门扇: 普通旧木门可锁(无未来科技感), 开后贴墙
	ali_staff_leaf = Node3D.new()
	ali_staff_leaf.position = Vector3(ALI_X + 9.62, 0, -0.38)
	ali_root.add_child(ali_staff_leaf)
	var wood := mat_color(Color(0.32, 0.22, 0.14), 0.8)
	box(ali_staff_leaf, Vector3(0, 1.05, -0.47),
		Vector3(0.05, 2.1, 0.94), wood)
	box(ali_staff_leaf, Vector3(-0.035, 1.45, -0.47),
		Vector3(0.02, 0.9, 0.66), mat_color(Color(0.26, 0.18, 0.11), 0.8))
	box(ali_staff_leaf, Vector3(-0.04, 1.85, -0.47),
		Vector3(0.02, 0.14, 0.5), mat_color(Color(0.72, 0.66, 0.50), 0.7))
	cyl(ali_staff_leaf, Vector3(-0.08, 1.02, -0.82), 0.03, 0.14,
		steel, L_WORLD, Vector3(0, 0, PI / 2))
	# 天花后段+暖荧光灯管
	box(ali_root, Vector3(ALI_X + 4.8, 3.22, -3.1),
		Vector3(10.0, 0.16, 1.9), ceil_m)
	for lx in [1.8, 4.6, 7.4]:
		var tube_m := _apt_emissive(Color(1.0, 0.88, 0.68), 1.25)
		ali_emissives.append([tube_m, 1.25, "fluor"])
		box(ali_root, Vector3(ALI_X + lx, 3.05, -2.5),
			Vector3(1.6, 0.05, 0.18), tube_m)
	# 前墙全删只留左门(同BAR/诊所干净风格)
	box(ali_root, Vector3(ALI_X + 0.2, 1.05, 0.0),
		Vector3(0.09, 2.1, 0.2), green_dark)
	box(ali_root, Vector3(ALI_X + 1.2, 1.05, 0.0),
		Vector3(0.09, 2.1, 0.2), green_dark)
	box(ali_root, Vector3(ALI_X + 0.7, 2.13, 0.0),
		Vector3(1.09, 0.09, 0.2), green_dark)
	box(ali_root, Vector3(ALI_X + 0.16, 1.05, -0.52),
		Vector3(0.05, 2.1, 0.96), green)
	box(ali_root, Vector3(ALI_X + 0.20, 1.45, -0.52),
		Vector3(0.03, 0.85, 0.72), green_dark)
	cyl(ali_root, Vector3(ALI_X + 0.24, 1.02, -0.92), 0.03, 0.14,
		steel, L_WORLD, Vector3(PI / 2, 0, 0))
	# 中文手写价牌/赊账提示纸(程序色块, 真贴图列缺素材)
	for px in [2.2, 3.9, 5.7, 8.0]:
		box(ali_root, Vector3(ALI_X + px, 2.35, -3.92),
			Vector3(0.62, 0.42, 0.03),
			mat_color(Color(0.58, 0.52, 0.40), 0.85))
	# 原8GLB layout.json坐标
	var items := [["checkout_counter", 1.22, 2.50],
		["italian_food_shelf", 3.03, 3.35],
		["asian_food_shelf", 4.90, 3.35],
		["refrigerated_display", 6.73, 3.27],
		["produce_island", 8.55, 3.04],
		["stock_cartons", 0.60, 3.51],
		["water_pallet", 7.72, 1.76],
		["basket_stack", 2.30, 1.83]]
	for it in items:
		_ali_glb(ali_root, ALI_X, String(it[0]),
			float(it[1]), float(it[2]), Color(0.84, 0.80, 0.72))
	# 灯区: 柜台暖/货架暖荧光/冷柜冷绿白恒定+窗光
	_ali_light(ali_root, Vector3(ALI_X + 1.4, 2.5, -2.2),
		Color(1.0, 0.80, 0.58), 0.85, 4.6, "warm")
	_ali_light(ali_root, Vector3(ALI_X + 4.2, 2.7, -2.9),
		Color(1.0, 0.90, 0.72), 0.65, 5.2, "fluor")
	_ali_light(ali_root, Vector3(ALI_X + 7.6, 2.7, -2.9),
		Color(1.0, 0.90, 0.72), 0.65, 5.2, "fluor")
	_ali_light(ali_root, Vector3(ALI_X + 6.73, 1.8, -2.6),
		Color(0.72, 0.94, 0.82), 0.55, 2.6, "cold")
	_ali_light(ali_root, Vector3(ALI_X + 4.8, 2.0, 0.9),
		Color(0.82, 0.88, 1.0), 1.1, 8.5, "window")
	# 客人: 清晨/午间/傍晚买菜高峰, 深夜少, 雨天略减
	ali_guests = preload("res://scripts/interior_guests.gd").new()
	ali_root.add_child(ali_guests)
	ali_guests.setup(self, {
		"origin_x": ALI_X, "door": Vector2(0.7, 0.55),
		"corridor_z": 0.85, "lane_x": 4.9, "max_guests": 4,
		"rain_factor": -0.2, "seed": 20261226,
		"curve": [[0, 0], [6, 0], [7.5, 2], [9, 3], [12, 3],
			[15, 2], [18, 4], [20, 2], [22, 0], [24, 0]],
		"seats": [
			{"pos": Vector2(3.03, 2.55), "kind": "stand", "face": 1},
			{"pos": Vector2(4.90, 2.55), "kind": "stand", "face": -1},
			{"pos": Vector2(6.20, 2.30), "kind": "stand", "face": 1},
			{"pos": Vector2(1.50, 2.35), "kind": "stand", "face": -1}]})
	# 柜台后旧木凳: 林姨write/rest坐姿对座椅, 不凭空坐
	var stool_m := mat_color(Color(0.34, 0.25, 0.16), 0.85)
	cyl(ali_root, Vector3(ALI_X + 2.62, 0.54, -3.02), 0.21, 0.05,
		stool_m, L_WORLD)
	for sx in [-0.14, 0.14]:
		for sz in [-0.14, 0.14]:
			cyl(ali_root, Vector3(ALI_X + 2.62 + sx, 0.26, -3.02 + sz),
				0.025, 0.52, stool_m, L_WORLD)
	# 林姨专属帧(72PNG九动作右向源图flip_h, 与阿May同尺寸152x168,
	# pixel0.012/offset-4/Y0.984脚底基准, 不沿用旧占位0.045暗灰;
	# 柜台东端站位, 坐姿不被柜台挡只露头)
	lin_spr = sprite(self, _frames("lin-write"),
		Vector3(ALI_X + 2.80, 0.984, -2.95), 0.012,
		Color(0.94, 0.92, 0.88))
	lin_spr.offset = Vector2(-4, 0)
	lin_spr.shaded = true  # 常驻规矩: 经场景光照+环境光, 非unshaded
	lin_spr.visible = false
	lin_blob = blob(self, Vector3(ALI_X + 2.80, 0.02, -2.89), 0.85)
	lin_blob.visible = false
	_register_char_lighting(lin_spr, Color(0.94, 0.92, 0.88), 0.95,
		lin_blob)
	_add_indoor_face_light(lin_spr, 0.55)  # 室内脸部顺暖光同阿May口径
	ali_root.visible = false
	_build_ali_storage()

func _build_ali_storage() -> void:
	ali_s_root = Node3D.new()
	ali_s_root.name = "AlimentariStorage"
	add_child(ali_s_root)
	# 储藏室4.5x3.5: 暗拥挤纸箱货架, 保留前侧通道, 后巷门锁闭预留
	var wall := mat_color(Color(0.42, 0.40, 0.34), 0.95)
	var wall_dark := mat_color(Color(0.30, 0.29, 0.25), 0.95)
	var floor_m := mat_color(Color(0.20, 0.19, 0.17), 0.6, 0.05)
	var carton := mat_color(Color(0.42, 0.33, 0.22), 0.9)
	var carton2 := mat_color(Color(0.40, 0.31, 0.21), 0.9)
	var steel := mat_color(Color(0.38, 0.40, 0.42), 0.4, 0.65)
	box(ali_s_root, Vector3(ALI_S_X + 2.25, -0.05, -1.75),
		Vector3(4.9, 0.1, 3.9), floor_m)
	box(ali_s_root, Vector3(ALI_S_X + 2.25, 1.45, -3.59),
		Vector3(4.9, 2.9, 0.18), wall)
	box(ali_s_root, Vector3(ALI_S_X - 0.09, 1.45, -1.75),
		Vector3(0.18, 2.9, 3.7), wall_dark)
	# 东端墙后巷卸货门洞(z=0.85净宽0.95)门扇锁闭
	box(ali_s_root, Vector3(ALI_S_X + 4.59, 1.45, -0.19),
		Vector3(0.18, 2.9, 0.38), wall_dark)
	box(ali_s_root, Vector3(ALI_S_X + 4.59, 1.45, -2.41),
		Vector3(0.18, 2.9, 2.18), wall_dark)
	box(ali_s_root, Vector3(ALI_S_X + 4.59, 2.50, -0.85),
		Vector3(0.18, 0.8, 0.95), wall_dark)
	box(ali_s_root, Vector3(ALI_S_X + 4.52, 1.05, -0.85),
		Vector3(0.06, 2.1, 0.94), steel)
	box(ali_s_root, Vector3(ALI_S_X + 4.48, 1.55, -0.85),
		Vector3(0.03, 0.16, 0.6), mat_color(Color(0.70, 0.64, 0.48), 0.7))
	cyl(ali_s_root, Vector3(ALI_S_X + 4.44, 1.02, -0.50), 0.03, 0.14,
		steel, L_WORLD, Vector3(0, 0, PI / 2))
	# 纸箱堆/货架/账本桌/锁柜(程序件, 专属GLB列缺素材)
	for bx in [[0.75, 3.05, 0.55], [2.2, 3.05, 0.75], [3.7, 3.0, 0.65],
			[0.65, 1.95, 0.45], [4.05, 1.95, 0.5]]:
		box(ali_s_root, Vector3(ALI_S_X + float(bx[0]),
			float(bx[2]) / 2.0, -float(bx[1])),
			Vector3(1.0, float(bx[2]), 0.65), carton)
		box(ali_s_root, Vector3(ALI_S_X + float(bx[0]) + 0.08,
			float(bx[2]) + 0.22, -float(bx[1])),
			Vector3(0.8, 0.44, 0.55), carton2)
		box(ali_s_root, Vector3(ALI_S_X + float(bx[0]),
			float(bx[2]) + 0.01, -float(bx[1])),
			Vector3(1.02, 0.03, 0.14),
			mat_color(Color(0.58, 0.50, 0.36), 0.85))
		blob(ali_s_root, Vector3(ALI_S_X + float(bx[0]), 0.015,
			-float(bx[1]) + 0.08), 1.0)
	# 账本桌+旧账本+送货清单板
	box(ali_s_root, Vector3(ALI_S_X + 2.2, 0.78, -3.05),
		Vector3(1.1, 0.06, 0.6), mat_color(Color(0.34, 0.25, 0.16), 0.8))
	box(ali_s_root, Vector3(ALI_S_X + 2.2, 0.84, -3.05),
		Vector3(0.55, 0.05, 0.4), mat_color(Color(0.78, 0.72, 0.56), 0.85))
	box(ali_s_root, Vector3(ALI_S_X + 3.1, 1.9, -3.48),
		Vector3(0.8, 1.0, 0.04), mat_color(Color(0.50, 0.46, 0.36), 0.85))
	# 锁柜
	box(ali_s_root, Vector3(ALI_S_X + 0.75, 0.95, -3.15),
		Vector3(0.9, 1.9, 0.5), steel)
	cyl(ali_s_root, Vector3(ALI_S_X + 1.05, 1.0, -2.88), 0.05, 0.06,
		mat_color(Color(0.55, 0.48, 0.28), 0.35, 0.8),
		L_WORLD, Vector3(PI / 2, 0, 0))
	# 天花后段+一盏暗灯
	box(ali_s_root, Vector3(ALI_S_X + 2.25, 2.95, -2.7),
		Vector3(4.9, 0.14, 1.8), wall_dark)
	var bulb_m := _apt_emissive(Color(1.0, 0.82, 0.55), 0.9)
	ali_emissives.append([bulb_m, 0.9, "store"])
	box(ali_s_root, Vector3(ALI_S_X + 2.25, 2.78, -1.9),
		Vector3(0.9, 0.05, 0.16), bulb_m)
	_ali_light(ali_s_root, Vector3(ALI_S_X + 2.25, 2.5, -1.9),
		Color(1.0, 0.82, 0.58), 0.85, 4.5, "store")
	_ali_light(ali_s_root, Vector3(ALI_S_X + 2.25, 1.8, 0.9),
		Color(0.80, 0.86, 1.0), 0.55, 6.0, "window")
	ali_s_root.visible = false

func _set_lin_act(act: String) -> void:
	if lin_act == act or not lin_spr:
		return
	lin_act = act
	lin_act_t = 0.0
	lin_phase = 0.0
	lin_spr.set_meta("frames", _frames("lin-" + act))
	_anim_smooth(lin_spr, 0.0)

func _update_lin(dt: float) -> void:
	if not lin_spr:
		return
	var show := hero_level == 8 and story_dead
	lin_spr.visible = show
	lin_blob.visible = show
	if not show:
		return
	lin_act_t += dt
	if lin_one_shot_t > 0.0:
		lin_one_shot_t -= dt
	# 日常循环: 柜台坐记账 -> 走货架整理 -> 走称重台称重 ->
	# 回柜台接电话 -> 坐下休息 -> 站柜台待机 (walk帧无箱, 巡走搬货动线)
	var routine := [
		[Vector2(ALI_X + 2.80, -2.95), "write", 11.0],
		[Vector2(ALI_X + 4.35, -2.85), "stock", 9.0],
		[Vector2(ALI_X + 8.10, -2.75), "weigh", 8.0],
		[Vector2(ALI_X + 2.80, -2.95), "phone", 7.0],
		[Vector2(ALI_X + 2.80, -2.95), "rest", 9.0],
		[Vector2(ALI_X + 2.80, -2.95), "idle", 6.0]]
	var entry: Array = routine[lin_routine % routine.size()]
	var tgt: Vector2 = entry[0]
	var cur := Vector2(lin_spr.position.x, lin_spr.position.z)
	var d := tgt - cur
	# 优先级: 成交递商品 > 对话交谈 > 日常 (开商店面板不等于成交)
	if lin_one_shot_t > 0.0:
		_set_lin_act("trade")
		lin_spr.flip_h = hero_x < lin_spr.position.x
		_anim_smooth(lin_spr, lin_act_t * 1.8)
	elif exam_active and hero_level == 8:
		_set_lin_act("talk")
		lin_spr.flip_h = hero_x < lin_spr.position.x
		_anim_smooth(lin_spr, lin_act_t * 1.8)
	elif d.length() > 0.08:
		_set_lin_act("walk")
		var step := minf(d.length(), dt * 0.8)
		cur += d.normalized() * step
		lin_spr.position.x = cur.x
		lin_spr.position.z = cur.y
		if absf(d.x) > 0.05:
			lin_spr.flip_h = d.x < 0.0
		lin_phase += step / 0.14
		_anim_smooth(lin_spr, lin_phase)
	else:
		var act := String(entry[1])
		_set_lin_act(act)
		# 整理/称重/记账/休息面向家具(右), 电话/待机面向玩家
		lin_spr.flip_h = hero_x < lin_spr.position.x \
			if act in ["phone", "idle"] else false
		var rate := 0.7 if act == "rest" else (0.9 if act == "idle"
			else (1.2 if act in ["write", "phone"] else 1.4))
		_anim_smooth(lin_spr, lin_act_t * rate)
		if lin_act_t > float(entry[2]):
			lin_act_t = 0.0
			lin_routine = (lin_routine + 1) % routine.size()
	lin_spr.position.y = 0.984
	lin_blob.position = Vector3(lin_spr.position.x, 0.02,
		lin_spr.position.z + 0.06)

func _ali_fact_count() -> int:
	var n := 0
	for k in ["ledger", "goods", "witness"]:
		if ali_facts.has(k):
			n += 1
	return n

func _ali_lin_talk() -> void:
	hero_dir = -1
	if ali_quest_stage == 2 and _ali_fact_count() >= 2:
		_p14_say([["Hao", "林姨。账本上那份饭，收的不是饭钱。"
			+ "他没身份，你就按月收他一笔，名目写的是寄存费。"],
			["林姨", "……他躲在后巷那间没窗的屋里，公司查一次，"
			+ "他就得换个地方。我给他留饭、留门，收点钱怎么了？"],
			["林姨", "你想替他出头，还是想分一杯？说清楚。"]],
			"ali_confront")
		return
	if ali_quest_stage == 1:
		_p14_say([["林姨", "送货单你看见了？那份饭别多问。"
			+ "储藏室门开着，搬货的活在柜台接，干完给你结钱。"]],
			"ali_menu")
		return
	_p14_say([["林姨", "买什么自己拿，柜台结账。没钱能赊，"
		+ "账记本子上。搬货送货也有活，看你肯不肯干。"]], "ali_menu")

func _ali_credit_talk() -> void:
	if ali_debt > 0:
		_p14_say([["林姨", "你欠我€%d。柜台面板里能还，"
			% ali_debt + "也可以打开赊账继续拿——上限六十，"
			+ "别把我这小店吃垮。"]])
	else:
		_p14_say([["林姨", "没欠账。柜台面板打开赊账开关，"
			+ "没钱也能先拿吃的，上限六十，记得还。"]])

func _ali_settle_quest(how: String) -> void:
	if ali_reward_done or ali_quest_stage >= 5:
		return
	ali_reward_done = true
	ali_choice = how
	ali_quest_stage = 5
	match how:
		"help":
			ali_lin_rel += 3
			ali_staff_door_open = true
			_p14_say([["Hao", "后巷卸货门今晚开一条缝，他从那走。"
				+ "饭钱我补你，保护费到此为止。"],
				["林姨", "……你这人，穷得叮当响还替别人出头。"
				+ "行。以后你来买东西，我给你让一点。"]])
		"debt_collect":
			ali_lin_rel += 1
			p14_money += 50
			ali_staff_door_open = true
			_p14_say([["Hao", "我替你去收。他欠多少，我带回来多少，"
				+ "我的跑腿费另算。"],
				["林姨", "五十，先给你。收不回来，账算你头上——"
				+ "这条街的规矩，你懂。"]])
		"sell":
			ali_lin_rel -= 3
			p14_money += 80
			p14_attitude += 1
			_p14_say([["Hao", "（我把账本页码和后巷门牌，"
				+ "原样告诉了阿May。）"],
				["阿May", "八十。林姨那本账，够我在BAR用一阵了。"
				+ "你学坏了，Hao。"]])
	_p14_save()
	_update_p14_hud()

func _ali_action(action: String) -> void:
	if not story_dead:
		return
	match action:
		"ali_exit":
			_exit_ali()
		"ali_staff":
			if ali_staff_door_open:
				_ali_to_storage()
			else:
				_p14_say([["Hao", "员工门锁着。门后是储藏室，"
					+ "纸箱和冷柜的嗡鸣隔着木门。"]])
		"ali_s_exit":
			_ali_to_surface()
		"ali_s_backdoor":
			ali_back_hook = true
			_p14_say([["Hao", "后巷卸货门，铁锁锈死了。"
				+ "门缝里是后巷的雨味——现在还出不去。"]])
			_p14_save()
		"ali_g01":
			_ali_lin_talk()
		"ali_g02", "ali_g03", "ali_g04":
			_open_shop("12.9")
		"ali_g05":
			if ali_quest_stage >= 1 and not ali_facts.has("goods"):
				ali_facts["goods"] = true
				if ali_quest_stage < 2:
					ali_quest_stage = 2
				_p14_say([["Hao", "果蔬台下压着一袋分好的饭菜，"
					+ "标签只写门牌不写名字，份量比卖的都足。"]])
				_p14_save()
			else:
				_open_shop("12.9")
		"ali_g08":
			_p14_say([["Hao", "购物篮摞在门口。林姨说篮子丢一个，"
				+ "她就从谁的账上扣一个。"]])
		"ali_s_ledger":
			if ali_quest_stage >= 1 and not ali_facts.has("ledger"):
				ali_facts["ledger"] = true
				if ali_quest_stage < 2:
					ali_quest_stage = 2
				_p14_say([["Hao", "旧账本最后一页：后巷门牌，每月一笔"
					+ "寄存费，金额够买一个月的饭。没有名字。"]])
				_p14_save()
			else:
				_p14_say([["Hao", "送货清单和赊账簿摞在一起，"
					+ "字迹密密麻麻。林姨的记性全在这本子上。"]])
		"ali_s_goods":
			if ali_quest_stage >= 1 and not ali_facts.has("goods"):
				ali_facts["goods"] = true
				if ali_quest_stage < 2:
					ali_quest_stage = 2
				_p14_say([["Hao", "纸箱后藏着一箱没上架的罐头和米，"
					+ "箱面写着后巷门牌——留饭的存货。"]])
				_p14_save()
			else:
				_p14_say([["Hao", "纸箱摞到天花板，意面、罐头、油。"
					+ "通道只留一人宽，林姨说这叫会过日子。"]])
		"ali_s_lock":
			_p14_say([["Hao", "锁柜打不开。钥匙在林姨腰上，"
				+ "和零钱袋挂在一起。"]])

func _run_alitest() -> void:
	if alitest_done:
		return
	alitest_done = true
	var fails := 0
	DirAccess.remove_absolute("user://nightingale_p14.cfg")
	_p14_setup_free()
	ali_quest_stage = 0; ali_facts = {}; ali_choice = ""
	ali_lin_rel = 0; ali_debt = 0; ali_staff_door_open = false
	ali_reward_done = false; ali_back_hook = false
	ali_stock_day = -1; ali_credit_mode = false
	p14_jobs_done.clear()
	p14_money = 100
	p14_clock = 10 * 60
	hero_level = 0; hero_x = 8.0; hero_zoff = 0.0
	_apply_level_visibility()
	# 街道两段式进杂货(入口x=12.9不变)
	_click_dot("shop_12.9"); _nav_until_done()
	if hero_level != 0 or armed_dot != "shop_12.9":
		fails += 1; print("FAIL ali door stand level=", hero_level)
	_click_dot("shop_12.9"); _nav_until_done()
	if hero_level != 8 or absf(hero_x - (ALI_X + 0.7)) > 0.15:
		fails += 1; print("FAIL ali enter level=", hero_level, " x=", hero_x)
	if not ali_root.visible or not lin_spr.visible:
		fails += 1; print("FAIL ali visible/lin")
	# 林姨专属帧: lin-前缀/pixel0.012/offset-4/shaded, 九动作帧齐
	var lfr: Array = lin_spr.get_meta("frames")
	if not String(lfr[0]).begins_with("lin-") \
			or absf(lin_spr.pixel_size - 0.012) > 0.0001 \
			or lin_spr.offset != Vector2(-4, 0) or not lin_spr.shaded:
		fails += 1; print("FAIL ali lin frames ", lfr[0],
			" px=", lin_spr.pixel_size)
	for act in ["idle", "walk", "stock", "weigh", "talk", "trade",
			"write", "phone", "rest"]:
		_set_lin_act(act)
		var afr: Array = lin_spr.get_meta("frames")
		if lin_act != act or not String(afr[0]).begins_with("lin-") \
				or load_tex(afr[0]) == null:
			fails += 1; print("FAIL ali lin act/tex ", act, " ", afr[0])
	lin_one_shot_t = 0.0; lin_routine = 0; lin_act = ""
	_set_lin_act("write")
	# 员工门初始锁闭
	_click_dot("ali_staff"); _nav_until_done()
	_click_dot("ali_staff"); _p14_finish_dialogue()
	if hero_level != 8 or ali_staff_door_open:
		fails += 1; print("FAIL ali staff locked")
	# 购买入背包+库存减少+赊账+还账
	_click_dot("ali_g02"); _nav_until_done()
	_click_dot("ali_g02"); _p14_finish_dialogue()
	if not shop_panel.visible:
		fails += 1; print("FAIL ali shop open")
	var money0 := p14_money
	var inv0 := int(p14_inv.get("raw_food", 0))
	_buy("raw_food", _shop_price(9))
	if p14_money != money0 - _shop_price(9) \
			or int(p14_inv.get("raw_food", 0)) != inv0 + 1 \
			or int(ali_stock.get("raw_food", 0)) != 7:
		fails += 1; print("FAIL ali buy money=", p14_money,
			" stock=", ali_stock)
	# 真实成交播trade单次(开面板时不播已由上面顺序保证)
	_update_lin(0.016)
	if lin_one_shot_t <= 0.0 or lin_act != "trade":
		fails += 1; print("FAIL ali lin trade one-shot act=", lin_act)
	lin_one_shot_t = 0.0
	ali_credit_mode = true
	p14_money = 0
	_buy("snack", _shop_price(6))
	ali_credit_mode = false
	if ali_debt != _shop_price(6):
		fails += 1; print("FAIL ali credit debt=", ali_debt)
	p14_money = 50
	_ali_repay(); _p14_finish_dialogue()
	if ali_debt != 0 or p14_money != 50 - _shop_price(6):
		fails += 1; print("FAIL ali repay money=", p14_money)
	# 送货发现留饭 -> 开储藏门 -> 账本+货物调查 -> 摊牌帮助
	cur_shop = "12.9"
	_do_job(JOB_DEFS["12.9"][0]); _p14_finish_dialogue()
	if ali_quest_stage != 1 or not ali_staff_door_open:
		fails += 1; print("FAIL ali quest stage1")
	shop_panel.visible = false
	_click_dot("ali_staff"); _nav_until_done()
	_click_dot("ali_staff")
	if hero_level != 10:
		fails += 1; print("FAIL ali storage level=", hero_level)
	_click_dot("ali_s_ledger"); _nav_until_done()
	_click_dot("ali_s_ledger"); _p14_finish_dialogue()
	_click_dot("ali_s_goods"); _nav_until_done()
	_click_dot("ali_s_goods"); _p14_finish_dialogue()
	if not ali_facts.has("ledger") or not ali_facts.has("goods") \
			or ali_quest_stage != 2:
		fails += 1; print("FAIL ali facts ", ali_facts)
	_click_dot("ali_s_backdoor"); _nav_until_done()
	_click_dot("ali_s_backdoor"); _p14_finish_dialogue()
	if hero_level != 10 or not ali_back_hook:
		fails += 1; print("FAIL ali backdoor locked")
	_click_dot("ali_s_exit"); _nav_until_done()
	_click_dot("ali_s_exit")
	if hero_level != 8:
		fails += 1; print("FAIL ali back surface level=", hero_level)
	_click_dot("ali_g01"); _nav_until_done()
	_click_dot("ali_g01"); _p14_finish_dialogue()
	if pending_choice != "ali_confront":
		fails += 1; print("FAIL ali confront ", pending_choice)
	_choice_picked("ali_help"); _p14_finish_dialogue()
	if ali_quest_stage != 5 or ali_choice != "help" or ali_lin_rel < 3:
		fails += 1; print("FAIL ali settle stage=", ali_quest_stage)
	var money1 := p14_money
	_ali_settle_quest("sell"); _p14_finish_dialogue()
	if p14_money != money1 or ali_choice != "help":
		fails += 1; print("FAIL ali repeat reward")
	# 存档在杂货 -> 读档位置/支线/库存/门锁一致
	_p14_save()
	hero_level = 0; hero_x = 0.0
	if not _p14_load():
		fails += 1; print("FAIL ali load")
	_p14_finish_dialogue()
	if hero_level != 8 or ali_quest_stage != 5 \
			or not ali_staff_door_open \
			or int(ali_stock.get("raw_food", 0)) != 7:
		fails += 1; print("FAIL ali load state level=", hero_level,
			" stage=", ali_quest_stage, " stock=", ali_stock)
	# 出门回街道
	_click_dot("ali_exit"); _nav_until_done()
	_click_dot("ali_exit"); _nav_until_done()
	if hero_level != 0 or absf(hero_x - 12.9) > 0.1:
		fails += 1; print("FAIL ali exit level=", hero_level, " x=", hero_x)
	# 前墙全删: z≈0平面只许左侧门框(x<1.3)
	var front_meshes := 0
	var stack: Array = [ali_root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for ch in nd.get_children():
			stack.append(ch)
		if nd is MeshInstance3D:
			var gp := (nd as MeshInstance3D).global_position
			if gp.z > -0.1 and gp.x > ALI_X + 1.3:
				front_meshes += 1
				print("ALI front wall mesh at ", gp)
	if front_meshes > 0:
		fails += 1; print("FAIL ali front wall meshes ", front_meshes)
	print("ALITEST ", "PASS enter-stafflock-buy-credit-job-quest-"
		+ "storage-confront-save-exit" if fails == 0
		else "FAIL %d" % fails)
	get_tree().quit()

# ================= I4 维修铺 RIPARAZIONI(docs/13, Hao 2026-12-25) =================
# 表层原10GLB layout坐标8.6x4.4, 街道入口x=-23.8不改门面, 前墙全删
# 只留左门; 入口对侧东端墙旧铁门z=0.85净宽0.95, 门后独立封闭工房
# 5x3.8(旧终端/拆解义肢/零件柜/维修台/私人档案/监视器, 程序件)。
# 老板老周专属64PNG八动作已接入(Hao 2026-12-25供包, 同阿May/林姨
# 152x168规格, 归档assets-zhou-v1, 单眼放大镜flip_h会镜像眼侧)。
const REP_FOOTPRINTS := [
	[0.7, 3.68, 1.1, 0.55], [2.45, 3.6, 2.2, 0.85],
	[4.25, 3.6, 1.2, 0.8], [5.33, 3.65, 0.75, 0.68],
	[6.75, 3.68, 1.75, 0.62], [6.65, 2.15, 1.65, 0.7],
	[3.32, 2.35, 0.48, 0.48], [1.0, 2.35, 0.55, 0.45],
	[0.65, 1.82, 0.58, 0.48], [4.95, 2.25, 0.65, 0.5]]
const REP_W_FOOTPRINTS := [  # 工房: 终端/维修台/档案柜/零件柜/监视器
	[1.1, 3.2, 1.1, 0.7], [2.6, 3.25, 1.3, 0.8],
	[4.1, 3.2, 1.1, 0.7], [0.7, 1.95, 0.9, 0.6],
	[4.55, 1.9, 0.7, 0.6]]

func _rep_origin() -> float:
	return REP_W_X if hero_level == 11 else REP_X

func _rep_w() -> float:
	return REP_W_W if hero_level == 11 else REP_W

func _rep_d() -> float:
	return REP_W_D if hero_level == 11 else REP_D

func _rep_blocked(lx: float, lz: float) -> bool:
	if lx < 0.32 or lx > _rep_w() - 0.32 or lz < 0.28 \
			or lz > _rep_d() - 0.32:
		return true
	var fps: Array = REP_W_FOOTPRINTS if hero_level == 11 \
		else REP_FOOTPRINTS
	for f in fps:
		if absf(lx - float(f[0])) < float(f[2]) / 2.0 + 0.20 \
				and absf(lz - float(f[1])) < float(f[3]) / 2.0 + 0.20:
			return true
	return false

func _rep_path_to(tx: float, tz: float) -> Array:
	var origin := _rep_origin()
	var start := Vector2(hero_x - origin, hero_rep_z)
	var goal := Vector2(tx - origin, tz)
	var step := 0.2
	var gw := int(_rep_w() / step) + 1
	var gh := int(_rep_d() / step) + 1
	var si := Vector2i(clampi(int(round(start.x / step)), 0, gw - 1),
		clampi(int(round(start.y / step)), 0, gh - 1))
	var gi := Vector2i(clampi(int(round(goal.x / step)), 0, gw - 1),
		clampi(int(round(goal.y / step)), 0, gh - 1))
	var prev := {}
	var queue: Array = [si]
	prev[si] = si
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1),
		Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1),
		Vector2i(-1, 1), Vector2i(-1, -1)]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if cur == gi:
			break
		for d in dirs:
			var n: Vector2i = cur + d
			if n.x < 0 or n.y < 0 or n.x >= gw or n.y >= gh \
					or prev.has(n):
				continue
			if n != gi and (_rep_blocked(n.x * step, n.y * step)
					or _rep_blocked(n.x * step + 0.07, n.y * step)
					or _rep_blocked(n.x * step - 0.07, n.y * step)
					or _rep_blocked(n.x * step, n.y * step + 0.07)
					or _rep_blocked(n.x * step, n.y * step - 0.07)):
				continue
			prev[n] = cur
			queue.append(n)
	var path: Array = []
	if prev.has(gi):
		var cur2 := gi
		while cur2 != si:
			path.push_front(Vector2(origin + cur2.x * step, cur2.y * step))
			cur2 = prev[cur2]
	var slim: Array = []
	for i in path.size():
		if i == 0 or i == path.size() - 1:
			slim.append(path[i])
		else:
			var a: Vector2 = path[i - 1]
			var b: Vector2 = path[i]
			var c: Vector2 = path[i + 1]
			if absf((b - a).angle_to(c - b)) > 0.01:
				slim.append(b)
	slim.append(Vector2(tx, tz))
	return slim

func _rep_nav_step(delta: float) -> void:
	if rep_path.is_empty():
		nav_has = false
		hero_running = false
		if nav_face != 0:
			hero_dir = nav_face
		if pending_dot != "":
			armed_dot = pending_dot
			pending_dot = ""
		return
	var wp: Vector2 = rep_path[0]
	var d := wp - Vector2(hero_x, hero_rep_z)
	var dist := d.length()
	if dist < 0.06:
		rep_path.pop_front()
		if rep_path.is_empty():
			_rep_nav_step(delta)
		return
	var step := minf(dist, delta * _hero_speed()
		* (1.9 if hero_running else 1.0))
	var mv := d / dist * step
	if absf(mv.x) > 0.001:
		hero_dir = 1 if mv.x > 0.0 else -1
	var origin := _rep_origin()
	var nx := clampf(hero_x + mv.x, origin + 0.35,
		origin + _rep_w() - 0.35)
	if not _rep_blocked(nx - origin, hero_rep_z):
		hero_x = nx
	var nz := clampf(hero_rep_z + mv.y, 0.30, _rep_d() - 0.35)
	if not _rep_blocked(hero_x - origin, nz):
		hero_rep_z = nz
	hero_floor = 0.0

func _enter_rep() -> void:
	_cancel_nav()
	hero_level = 9
	hero_x = REP_X + 0.95
	hero_rep_z = 0.65
	hero_zoff = 0.0
	hero_floor = 0.0
	hero_dir = 1
	_apply_level_visibility()
	if rep_guests:
		rep_guests.populate_instant()
	_update_zhou(0.016)
	_update_p14_hud()
	print("ENTER RIPARAZIONI interior")

func _exit_rep() -> void:
	_cancel_nav()
	hero_level = 0
	hero_x = -23.8
	hero_zoff = -3.6
	hero_floor = 0.0
	hero_dir = 1
	nav_z = 0.0
	nav_z_has = true
	pending_dot = "shop_-23.8"
	_apply_level_visibility()
	_update_p14_hud()
	print("EXIT RIPARAZIONI to street door")

func _rep_to_workshop() -> void:
	_cancel_nav()
	hero_level = 11
	hero_x = REP_W_X + 0.85
	hero_rep_z = 0.85
	hero_floor = 0.0
	hero_dir = 1
	_apply_level_visibility()
	_update_p14_hud()
	print("ENTER RIPARAZIONI workshop")

func _rep_to_surface() -> void:
	_cancel_nav()
	hero_level = 9
	hero_x = REP_X + 7.85
	hero_rep_z = 0.85
	hero_floor = 0.0
	hero_dir = -1
	_apply_level_visibility()
	_update_p14_hud()
	print("EXIT RIPARAZIONI workshop to surface")

func _rep_light(parent: Node3D, pos: Vector3, color: Color,
		energy: float, range_m: float, kind: String) -> OmniLight3D:
	var l := omni(parent, pos, color, energy, range_m)
	rep_lights.append([l, energy, kind])
	return l

func _rep_glb(parent: Node3D, origin: float, model: String,
		lx: float, lz: float, tint: Color) -> void:
	var inst := _glb_instance(
		"res://nightingale_interiors_v1/04_REPAIR/models/"
		+ model + ".glb")
	inst.position = Vector3(origin + lx, 0.0, -lz)
	inst.rotation.y = PI
	parent.add_child(inst)
	_tune_glb(inst, L_WORLD, 0.40, 0.55, tint)
	var meshes: Array = []
	_collect_meshes(inst, meshes)
	for mi in meshes:
		(mi as MeshInstance3D).cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	blob(parent, Vector3(origin + lx, 0.015, -lz + 0.08), 1.1)

func _build_rep() -> void:
	rep_root = Node3D.new()
	rep_root.name = "RepairInterior"
	add_child(rep_root)
	# 老式意中社区修理铺: 旧米灰墙/深灰防污下缘/暗青工业/暖工作灯
	var wall := mat_color(Color(0.42, 0.40, 0.34), 0.92)
	var wall_cool := mat_color(Color(0.36, 0.36, 0.33), 0.92)
	var wains := mat_color(Color(0.16, 0.20, 0.19), 0.55, 0.08)
	var wains_dark := mat_color(Color(0.11, 0.15, 0.14), 0.6, 0.05)
	var steel := mat_color(Color(0.40, 0.42, 0.43), 0.38, 0.7)
	var ceil_m := mat_color(Color(0.33, 0.32, 0.29), 0.95)
	var floor_m := mat_color(Color(0.21, 0.22, 0.20), 0.6, 0.05)
	box(rep_root, Vector3(REP_X + 4.3, -0.05, -2.2),
		Vector3(9.0, 0.1, 4.8), floor_m)
	box(rep_root, Vector3(REP_X + 4.3, 1.58, -4.49),
		Vector3(9.0, 3.15, 0.18), wall)
	box(rep_root, Vector3(REP_X + 4.3, 0.52, -4.38),
		Vector3(8.6, 1.05, 0.05), wains)
	box(rep_root, Vector3(REP_X - 0.09, 1.58, -2.2),
		Vector3(0.18, 3.15, 4.6), wall_cool)
	# 东端墙旧铁门洞: 中心z=0.85净宽0.95高2.1(入口对侧维修端)
	box(rep_root, Vector3(REP_X + 8.69, 1.58, -0.19),
		Vector3(0.18, 3.15, 0.38), wall_cool)
	box(rep_root, Vector3(REP_X + 8.69, 1.58, -2.86),
		Vector3(0.18, 3.15, 3.08), wall_cool)
	box(rep_root, Vector3(REP_X + 8.69, 2.63, -0.85),
		Vector3(0.18, 1.05, 0.95), wall_cool)
	box(rep_root, Vector3(REP_X + 8.60, 0.52, -2.86),
		Vector3(0.05, 1.05, 3.08), wains)
	# 旧铁门扇: 铆钉嵌板+小窗哑光无镜面, 开后贴墙
	rep_staff_leaf = Node3D.new()
	rep_staff_leaf.position = Vector3(REP_X + 8.62, 0, -0.38)
	rep_root.add_child(rep_staff_leaf)
	var iron := mat_color(Color(0.24, 0.28, 0.28), 0.55, 0.6)
	box(rep_staff_leaf, Vector3(0, 1.05, -0.47),
		Vector3(0.06, 2.1, 0.94), iron)
	box(rep_staff_leaf, Vector3(-0.04, 1.50, -0.47),
		Vector3(0.02, 0.55, 0.60), mat_color(Color(0.19, 0.23, 0.23), 0.6, 0.5))
	box(rep_staff_leaf, Vector3(-0.04, 0.62, -0.47),
		Vector3(0.02, 0.75, 0.66), mat_color(Color(0.19, 0.23, 0.23), 0.6, 0.5))
	cyl(rep_staff_leaf, Vector3(-0.09, 1.02, -0.82), 0.03, 0.14,
		steel, L_WORLD, Vector3(0, 0, PI / 2))
	# 天花后段+顶灯管
	box(rep_root, Vector3(REP_X + 4.3, 3.22, -3.4),
		Vector3(9.0, 0.16, 2.1), ceil_m)
	for lx in [2.2, 5.6]:
		var tube_m := _apt_emissive(Color(0.92, 0.95, 0.88), 1.1)
		rep_emissives.append([tube_m, 1.1, "fluor"])
		box(rep_root, Vector3(REP_X + lx, 3.05, -2.9),
			Vector3(1.6, 0.05, 0.18), tube_m)
	# 前墙全删只留左门(干净风格同BAR/诊所/杂货, 门中心x=0.95)
	box(rep_root, Vector3(REP_X + 0.42, 1.05, 0.0),
		Vector3(0.09, 2.1, 0.2), wains_dark)
	box(rep_root, Vector3(REP_X + 1.48, 1.05, 0.0),
		Vector3(0.09, 2.1, 0.2), wains_dark)
	box(rep_root, Vector3(REP_X + 0.95, 2.13, 0.0),
		Vector3(1.15, 0.09, 0.2), wains_dark)
	box(rep_root, Vector3(REP_X + 0.41, 1.05, -0.52),
		Vector3(0.05, 2.1, 0.96), wains)
	box(rep_root, Vector3(REP_X + 0.45, 1.45, -0.52),
		Vector3(0.03, 0.85, 0.72), wains_dark)
	cyl(rep_root, Vector3(REP_X + 0.49, 1.02, -0.92), 0.03, 0.14,
		steel, L_WORLD, Vector3(PI / 2, 0, 0))
	# 墙面小品: 价目纸/工具板影(程序色块, 真贴图列缺素材)
	for px in [1.8, 5.2, 7.6]:
		box(rep_root, Vector3(REP_X + px, 2.35, -4.37),
			Vector3(0.58, 0.42, 0.03),
			mat_color(Color(0.56, 0.52, 0.42), 0.85))
	# 原10GLB layout.json坐标
	var items := [["R01_spare_parts_shelf", 0.7, 3.68],
		["R02_workbench_tools", 2.45, 3.6],
		["R03_diagnostics_table", 4.25, 3.6],
		["R04_tool_drawers", 5.33, 3.65],
		["R05_parts_bin_cabinet", 6.75, 3.68],
		["R06_receiving_counter", 6.65, 2.15],
		["R07_shop_stool", 3.32, 2.35],
		["R08_returns_crate", 1.0, 2.35],
		["R09_portable_fan", 0.65, 1.82],
		["R10_parts_trolley", 4.95, 2.25]]
	for it in items:
		_rep_glb(rep_root, REP_X, String(it[0]),
			float(it[1]), float(it[2]), Color(0.82, 0.84, 0.80))
	# 灯区: 工作台暖钨丝恒定/顶灯4000K/柜台暖/窗光
	_rep_light(rep_root, Vector3(REP_X + 2.9, 1.9, -3.1),
		Color(1.0, 0.78, 0.52), 0.85, 3.2, "warm")
	_rep_light(rep_root, Vector3(REP_X + 4.5, 2.85, -2.6),
		Color(0.95, 0.97, 0.90), 0.65, 5.5, "fluor")
	_rep_light(rep_root, Vector3(REP_X + 6.65, 2.4, -2.2),
		Color(1.0, 0.84, 0.62), 0.65, 4.2, "warm")
	_rep_light(rep_root, Vector3(REP_X + 4.3, 2.0, 0.9),
		Color(0.82, 0.88, 1.0), 1.1, 8.5, "window")
	# 客人: 白天取件维修高峰, 夜晚少
	rep_guests = preload("res://scripts/interior_guests.gd").new()
	rep_root.add_child(rep_guests)
	rep_guests.setup(self, {
		"origin_x": REP_X, "door": Vector2(0.95, 0.55),
		"corridor_z": 0.85, "lane_x": 2.45, "max_guests": 3,
		"rain_factor": -0.2, "seed": 20261227,
		"curve": [[0, 0], [7, 0], [9, 2], [12, 3], [15, 2],
			[18, 2], [20, 1], [22, 0], [24, 0]],
		"seats": [
			{"pos": Vector2(5.55, 2.35), "kind": "stand", "face": 1},
			{"pos": Vector2(4.36, 2.30), "kind": "stand", "face": -1},
			{"pos": Vector2(1.55, 2.35), "kind": "stand", "face": -1}]})
	# 老周专属帧(64PNG八动作右向源图flip_h, 152x168,
	# pixel0.012/offset-4/Y0.984脚底基准, 不沿用旧占位0.045暗灰)
	zhou_spr = sprite(self, _frames("zhou-repair"),
		Vector3(REP_X + 3.15, 0.984, -2.65), 0.012,
		Color(0.94, 0.92, 0.88))
	zhou_spr.offset = Vector2(-4, 0)
	zhou_spr.shaded = true  # 常驻规矩: 经场景光照+环境光, 非unshaded
	zhou_spr.visible = false
	zhou_blob = blob(self, Vector3(REP_X + 3.15, 0.02, -2.59), 0.85)
	zhou_blob.visible = false
	_register_char_lighting(zhou_spr, Color(0.94, 0.92, 0.88), 0.95,
		zhou_blob)
	_add_indoor_face_light(zhou_spr, 0.55)
	rep_root.visible = false
	_build_rep_workshop()

func _build_rep_workshop() -> void:
	rep_w_root = Node3D.new()
	rep_w_root.name = "RepairWorkshop"
	add_child(rep_w_root)
	# 封闭工房5x3.8: 暗拥挤, 旧终端/拆解义肢/零件柜/维修台/
	# 私人档案/旧监视器(程序件, 专属GLB列缺素材), 通道保留
	var wall := mat_color(Color(0.36, 0.36, 0.33), 0.95)
	var wall_dark := mat_color(Color(0.26, 0.27, 0.25), 0.95)
	var floor_m := mat_color(Color(0.19, 0.20, 0.19), 0.6, 0.05)
	var steel := mat_color(Color(0.36, 0.39, 0.40), 0.42, 0.65)
	var wood := mat_color(Color(0.32, 0.25, 0.17), 0.85)
	box(rep_w_root, Vector3(REP_W_X + 2.5, -0.05, -1.9),
		Vector3(5.4, 0.1, 4.2), floor_m)
	box(rep_w_root, Vector3(REP_W_X + 2.5, 1.45, -3.89),
		Vector3(5.4, 2.9, 0.18), wall)
	box(rep_w_root, Vector3(REP_W_X + 5.09, 1.45, -1.9),
		Vector3(0.18, 2.9, 4.0), wall_dark)
	# 西端墙回表层门洞(z=0.85净宽0.95)铁门扇贴墙开
	box(rep_w_root, Vector3(REP_W_X - 0.09, 1.45, -0.19),
		Vector3(0.18, 2.9, 0.38), wall_dark)
	box(rep_w_root, Vector3(REP_W_X - 0.09, 1.45, -2.61),
		Vector3(0.18, 2.9, 2.58), wall_dark)
	box(rep_w_root, Vector3(REP_W_X - 0.09, 2.50, -0.85),
		Vector3(0.18, 0.8, 0.95), wall_dark)
	box(rep_w_root, Vector3(REP_W_X + 0.06, 1.05, -1.42),
		Vector3(0.06, 2.1, 0.94), mat_color(Color(0.24, 0.28, 0.28), 0.55, 0.6))
	# 旧终端(屏幕微光)+维修台拆解义肢+档案柜+零件柜+监视器
	box(rep_w_root, Vector3(REP_W_X + 1.1, 0.78, -3.2),
		Vector3(1.1, 0.06, 0.7), wood)
	box(rep_w_root, Vector3(REP_W_X + 1.1, 1.15, -3.35),
		Vector3(0.72, 0.55, 0.45), steel)
	var scr_m := _apt_emissive(Color(0.45, 0.85, 0.70), 0.8)
	rep_emissives.append([scr_m, 0.8, "work"])
	box(rep_w_root, Vector3(REP_W_X + 1.1, 1.17, -3.11),
		Vector3(0.60, 0.42, 0.03), scr_m)
	box(rep_w_root, Vector3(REP_W_X + 2.6, 0.82, -3.25),
		Vector3(1.3, 0.08, 0.8), wood)
	for lx in [2.05, 3.15]:
		box(rep_w_root, Vector3(REP_W_X + lx, 0.40, -3.25),
			Vector3(0.08, 0.80, 0.70), steel)
	# 拆解的义肢: 金属节段+手指(程序件示意, 专属模型列缺素材)
	for i in 4:
		cyl(rep_w_root, Vector3(REP_W_X + 2.35 + i * 0.16, 0.92, -3.25),
			0.045, 0.14, steel, L_WORLD, Vector3(0, 0, PI / 2))
	for i in 3:
		cyl(rep_w_root, Vector3(REP_W_X + 3.02, 0.90, -3.36 + i * 0.11),
			0.02, 0.16, steel, L_WORLD, Vector3(0, 0, PI / 2))
	box(rep_w_root, Vector3(REP_W_X + 4.1, 0.95, -3.2),
		Vector3(1.1, 1.9, 0.7), steel)
	for i in 4:
		box(rep_w_root, Vector3(REP_W_X + 4.1, 0.35 + i * 0.45, -2.83),
			Vector3(0.92, 0.03, 0.03), wall_dark)
	box(rep_w_root, Vector3(REP_W_X + 0.7, 0.85, -1.95),
		Vector3(0.9, 1.7, 0.6), mat_color(Color(0.20, 0.30, 0.28), 0.55, 0.4))
	box(rep_w_root, Vector3(REP_W_X + 4.55, 1.55, -1.9),
		Vector3(0.7, 0.55, 0.6), steel)
	var mon_m := _apt_emissive(Color(0.55, 0.70, 0.90), 0.6)
	rep_emissives.append([mon_m, 0.6, "work"])
	box(rep_w_root, Vector3(REP_W_X + 4.55, 1.57, -1.58),
		Vector3(0.56, 0.40, 0.03), mon_m)
	for bx in [[1.1, 3.2], [2.6, 3.25], [4.1, 3.2], [0.7, 1.95],
			[4.55, 1.9]]:
		blob(rep_w_root, Vector3(REP_W_X + float(bx[0]), 0.015,
			-float(bx[1]) + 0.08), 1.0)
	# 天花后段+一盏工作灯
	box(rep_w_root, Vector3(REP_W_X + 2.5, 2.95, -2.9),
		Vector3(5.4, 0.14, 1.9), wall_dark)
	var bulb_m := _apt_emissive(Color(1.0, 0.82, 0.55), 0.9)
	rep_emissives.append([bulb_m, 0.9, "work"])
	box(rep_w_root, Vector3(REP_W_X + 2.5, 2.78, -2.2),
		Vector3(0.9, 0.05, 0.16), bulb_m)
	_rep_light(rep_w_root, Vector3(REP_W_X + 2.5, 2.5, -2.2),
		Color(1.0, 0.82, 0.58), 0.85, 4.5, "work")
	_rep_light(rep_w_root, Vector3(REP_W_X + 2.5, 1.8, 0.9),
		Color(0.80, 0.86, 1.0), 0.45, 6.0, "window")
	rep_w_root.visible = false

func _set_zhou_act(act: String) -> void:
	if zhou_act == act or not zhou_spr:
		return
	zhou_act = act
	zhou_act_t = 0.0
	zhou_phase = 0.0
	zhou_spr.set_meta("frames", _frames("zhou-" + act))
	_anim_smooth(zhou_spr, 0.0)

func _update_zhou(dt: float) -> void:
	if not zhou_spr:
		return
	var show := hero_level == 9 and story_dead
	zhou_spr.visible = show
	zhou_blob.visible = show
	if not show:
		return
	zhou_act_t += dt
	if zhou_one_shot_t > 0.0:
		zhou_one_shot_t -= dt
	# 日常循环: 工作台拆修 -> 检测台焊接 -> 柜台检查零件 ->
	# 柜台待机 -> 门边抽烟 (站位对家具, 不穿模)
	var routine := [
		[Vector2(REP_X + 3.15, -2.65), "repair", 11.0],
		[Vector2(REP_X + 4.36, -2.90), "weld", 9.0],
		[Vector2(REP_X + 6.65, -2.75), "inspect", 8.0],
		[Vector2(REP_X + 6.65, -2.75), "idle", 6.0],
		[Vector2(REP_X + 1.55, -1.15), "smoke", 9.0]]
	var entry: Array = routine[zhou_routine % routine.size()]
	var tgt: Vector2 = entry[0]
	var cur := Vector2(zhou_spr.position.x, zhou_spr.position.z)
	var d := tgt - cur
	# 优先级: 成交递件 > 对话交谈 > 日常 (开商店面板不等于成交)
	if zhou_one_shot_t > 0.0:
		_set_zhou_act("trade")
		zhou_spr.flip_h = hero_x < zhou_spr.position.x
		_anim_smooth(zhou_spr, zhou_act_t * 1.8)
	elif exam_active and hero_level == 9:
		_set_zhou_act("talk")
		zhou_spr.flip_h = hero_x < zhou_spr.position.x
		_anim_smooth(zhou_spr, zhou_act_t * 1.8)
	elif d.length() > 0.08:
		_set_zhou_act("walk")
		var step := minf(d.length(), dt * 0.75)
		cur += d.normalized() * step
		zhou_spr.position.x = cur.x
		zhou_spr.position.z = cur.y
		if absf(d.x) > 0.05:
			zhou_spr.flip_h = d.x < 0.0
		zhou_phase += step / 0.14
		_anim_smooth(zhou_spr, zhou_phase)
	else:
		var act := String(entry[1])
		_set_zhou_act(act)
		# 拆修/焊接/检查面向家具(右), 待机/抽烟面向玩家
		zhou_spr.flip_h = hero_x < zhou_spr.position.x \
			if act in ["idle", "smoke"] else false
		var rate := 0.8 if act in ["idle", "smoke"] else 1.3
		_anim_smooth(zhou_spr, zhou_act_t * rate)
		if zhou_act_t > float(entry[2]):
			zhou_act_t = 0.0
			zhou_routine = (zhou_routine + 1) % routine.size()
	zhou_spr.position.y = 0.984
	zhou_blob.position = Vector3(zhou_spr.position.x, 0.02,
		zhou_spr.position.z + 0.06)

func _rep_fact_count() -> int:
	var n := 0
	for k in ["record", "source", "witness"]:
		if rep_facts.has(k):
			n += 1
	return n

func _rep_zhou_talk() -> void:
	hero_dir = -1
	if rep_quest_stage == 2 and _rep_fact_count() >= 2:
		_p14_say([["Hao", "老周。那只二手义手，记录还在。"
			+ "前任主人三个月前失踪，货是你收的，来源你不说——"
			+ "这批货，是你这店活下去的命，对吧。"],
			["老周", "……知道得越多，死得越快。"
			+ "你想拿这事换什么，直说。别跟我绕。"]],
			"rep_confront")
		return
	if rep_quest_stage == 1:
		_p14_say([["老周", "工房门开着，搬零件进去。"
			+ "那只手别碰，终端也别碰。修东西柜台谈，"
			+ "欠账免谈。"]], "rep_menu")
		return
	_p14_say([["老周", "修手机、电器、义肢，柜台报价。"
		+ "二手零件货架上有。先说好：不赊账，"
		+ "谁的面子都不给。"]], "rep_menu")

func _rep_service(key: String, price: int) -> void:
	if p14_money < price:
		return
	p14_money -= price
	zhou_one_shot_t = 2.2  # 修好递回, 真实成交才播trade
	rep_services_done[key] = true
	p14_clock += 60
	match key:
		"phone":
			_p14_say([["老周", "屏幕换了，电池也给你换了块二手的。"
				+ "再摔，神仙也救不了。"]])
		"appliance":
			_p14_say([["老周", "电机碳刷磨没了，换了。回去别再"
				+ "拿它当工业机使。"]])
		"prosthetic":
			_p14_say([["老周", "客人的义肢，关节校准好了。"
				+ "二手货就这样，记录擦不干净，习惯也擦不干净。"]])
	_refresh_shop()
	_update_p14_hud()
	_p14_save()

func _rep_settle_quest(how: String) -> void:
	if rep_reward_done or rep_quest_stage >= 5:
		return
	rep_reward_done = true
	rep_choice = how
	rep_quest_stage = 5
	match how:
		"family":
			rep_zhou_rel += 3
			_p14_say([["Hao", "记录我交给家属了。人找不找得到，"
				+ "至少他们知道最后停在哪。货源我没提你。"],
				["老周", "……多事。以后来修东西，给你让一点。"
				+ "就一点，别得寸进尺。"]])
		"sell":
			rep_zhou_rel -= 3
			p14_money += 80
			p14_attitude += 1
			_p14_say([["Hao", "（义手的记录和老周的货源线，"
				+ "我原样告诉了阿May。）"],
				["阿May", "八十。失踪的人、公司的货、老周的店——"
				+ "这条线，够我挖一阵了。你越来越像这条街的人了。"]])
		"extort":
			rep_zhou_rel -= 3
			p14_money += 60
			_p14_say([["Hao", "现金六十，以后维修给我打折。"
				+ "这事烂在我肚子里。"],
				["老周", "……拿去。记住，老周的便宜不好占——"
				+ "下次你的刀断了，别指望我半夜开门。"]])
	_p14_save()
	_update_p14_hud()

func _rep_action(action: String) -> void:
	if not story_dead:
		return
	match action:
		"rep_exit":
			_exit_rep()
		"rep_staff":
			if rep_staff_door_open:
				_rep_to_workshop()
			else:
				_p14_say([["Hao", "旧铁门锁着。门后是老周的工房，"
					+ "风扇和终端的嗡鸣隔着铁门。"]])
		"rep_w_exit":
			_rep_to_surface()
		"rep_r02", "rep_r06":
			_rep_zhou_talk()
		"rep_r01", "rep_r05":
			_open_shop("-23.8")
		"rep_r03":
			if rep_quest_stage >= 1 and not rep_facts.has("record"):
				rep_facts["record"] = true
				if rep_quest_stage < 2:
					rep_quest_stage = 2
				_p14_say([["Hao", "检测台上那只二手义手，"
					+ "个人记录没擦干净：语音备忘、定位日志，"
					+ "最后一条停在三个月前。"]])
				_p14_save()
			else:
				_p14_say([["Hao", "电子检测台。老周说义肢维护和改装"
					+ "要等——现在只接客件维修。"]])
		"rep_r08":
			if rep_quest_stage >= 1 and not rep_facts.has("source"):
				rep_facts["source"] = true
				if rep_quest_stage < 2:
					rep_quest_stage = 2
				_p14_say([["Hao", "退件周转筐底压着收货单：同一批二手义肢，"
					+ "来源只写一个编号，没有名字。老周的命根子。"]])
				_p14_save()
			else:
				_p14_say([["Hao", "退件筐里全是修不好的小电器。"
					+ "老周说这叫学费。"]])
		"rep_w_terminal":
			if rep_quest_stage >= 1 and not rep_facts.has("record"):
				rep_facts["record"] = true
				if rep_quest_stage < 2:
					rep_quest_stage = 2
				_p14_say([["Hao", "旧终端里存着那只义手的完整记录。"
					+ "失踪的人，最后定位在办公楼那一带。"]])
				_p14_save()
			else:
				_p14_say([["Hao", "旧终端，屏幕泛绿。"
					+ "老周的账和货，全在这台机器里。"]])
		"rep_w_archive":
			if rep_quest_stage >= 1 and not rep_facts.has("source"):
				rep_facts["source"] = true
				if rep_quest_stage < 2:
					rep_quest_stage = 2
				_p14_say([["Hao", "私人档案柜：每批二手义肢的收货单都在，"
					+ "来源只有一个编号。老周靠这条线活着。"]])
				_p14_save()
			else:
				_p14_say([["Hao", "档案柜锁着一半。老周说，"
					+ "知道太多的人，修东西要加钱。"]])
		"rep_w_bench":
			rep_prosthetic_hook = true
			_p14_say([["Hao", "工房维修台，拆解的义肢摊了一桌。"
				+ "老周说，第一章的事了了，再来谈维护改装——"
				+ "现在不接。"]])
			_p14_save()
		"rep_w_monitor":
			_p14_say([["Hao", "旧监视器，画面是店门口和后巷。"
				+ "老周什么都看得见，什么都不说。"]])

func _run_reptest() -> void:
	if reptest_done:
		return
	reptest_done = true
	var fails := 0
	DirAccess.remove_absolute("user://nightingale_p14.cfg")
	_p14_setup_free()
	rep_quest_stage = 0; rep_facts = {}; rep_choice = ""
	rep_zhou_rel = 0; rep_staff_door_open = false
	rep_reward_done = false; rep_prosthetic_hook = false
	rep_services_done = {}
	p14_inv.erase("part_motor")  # 启动读档可能带入旧存档零件
	p14_jobs_done.clear()
	p14_money = 200
	p14_clock = 10 * 60
	p14_weapon_dur = 40.0
	hero_level = 0; hero_x = -20.0; hero_zoff = 0.0
	_apply_level_visibility()
	# 街道两段式进维修铺(入口x=-23.8不变)
	_click_dot("shop_-23.8"); _nav_until_done()
	if hero_level != 0 or armed_dot != "shop_-23.8":
		fails += 1; print("FAIL rep door stand level=", hero_level)
	_click_dot("shop_-23.8"); _nav_until_done()
	if hero_level != 9 or absf(hero_x - (REP_X + 0.95)) > 0.15:
		fails += 1; print("FAIL rep enter level=", hero_level, " x=", hero_x)
	if not rep_root.visible or not zhou_spr.visible:
		fails += 1; print("FAIL rep visible/zhou")
	# 老周专属帧: zhou-前缀/pixel0.012/offset-4/shaded, 八动作帧齐
	var zfr: Array = zhou_spr.get_meta("frames")
	if not String(zfr[0]).begins_with("zhou-") \
			or absf(zhou_spr.pixel_size - 0.012) > 0.0001 \
			or zhou_spr.offset != Vector2(-4, 0) \
			or not zhou_spr.shaded:
		fails += 1; print("FAIL rep zhou frames/pixel/shaded")
	for act in ["idle", "walk", "repair", "weld", "inspect",
			"trade", "talk", "smoke"]:
		_set_zhou_act(act)
		var afr: Array = zhou_spr.get_meta("frames")
		if zhou_act != act or afr.size() != 8 \
				or not String(afr[0]).begins_with("zhou-"):
			fails += 1; print("FAIL rep zhou act ", act)
	zhou_one_shot_t = 0.0; zhou_routine = 0; zhou_act = ""
	_set_zhou_act("repair")
	# 铁门初始锁闭
	_click_dot("rep_staff"); _nav_until_done()
	_click_dot("rep_staff"); _p14_finish_dialogue()
	if hero_level != 9 or rep_staff_door_open:
		fails += 1; print("FAIL rep staff locked")
	# 交易: 买二手零件+修手机服务+武器维修
	_click_dot("rep_r06"); _nav_until_done()
	_click_dot("rep_r06"); _p14_finish_dialogue()
	if pending_choice != "rep_menu":
		fails += 1; print("FAIL rep menu ", pending_choice)
	_choice_picked("rep_buy"); _p14_finish_dialogue()
	if not shop_panel.visible or cur_shop != "-23.8":
		fails += 1; print("FAIL rep shop open")
	var money0 := p14_money
	_buy("part_motor", _shop_price(45))
	if p14_money != money0 - 45 \
			or int(p14_inv.get("part_motor", 0)) != 1:
		fails += 1; print("FAIL rep buy part money=", p14_money)
	_update_zhou(0.016)
	if zhou_one_shot_t <= 0.0 or zhou_act != "trade":
		fails += 1; print("FAIL rep zhou trade one-shot act=", zhou_act)
	zhou_one_shot_t = 0.0
	_rep_service("phone", 25)
	if p14_money != money0 - 70 or not rep_services_done.has("phone"):
		fails += 1; print("FAIL rep service money=", p14_money)
	_repair_weapon(); _p14_finish_dialogue()
	if p14_weapon_dur != 100.0:
		fails += 1; print("FAIL rep weapon repair dur=", p14_weapon_dur)
	shop_panel.visible = false
	# 帮工触发支线 -> 开铁门 -> 工房调查 -> 摊牌交家属
	cur_shop = "-23.8"
	_do_job(JOB_DEFS["-23.8"][0]); _p14_finish_dialogue()
	if rep_quest_stage != 1 or not rep_staff_door_open:
		fails += 1; print("FAIL rep quest stage1")
	_click_dot("rep_staff"); _nav_until_done()
	_click_dot("rep_staff")
	if hero_level != 11:
		fails += 1; print("FAIL rep workshop level=", hero_level)
	_click_dot("rep_w_archive"); _nav_until_done()
	_click_dot("rep_w_archive"); _p14_finish_dialogue()
	_click_dot("rep_w_bench"); _nav_until_done()
	_click_dot("rep_w_bench"); _p14_finish_dialogue()
	if not rep_facts.has("source") or not rep_prosthetic_hook:
		fails += 1; print("FAIL rep facts/hook ", rep_facts)
	_click_dot("rep_w_exit"); _nav_until_done()
	_click_dot("rep_w_exit")
	if hero_level != 9:
		fails += 1; print("FAIL rep back surface level=", hero_level)
	_click_dot("rep_r06"); _nav_until_done()
	_click_dot("rep_r06"); _p14_finish_dialogue()
	if pending_choice != "rep_confront":
		fails += 1; print("FAIL rep confront ", pending_choice)
	_choice_picked("rep_family"); _p14_finish_dialogue()
	if rep_quest_stage != 5 or rep_choice != "family" \
			or rep_zhou_rel < 3:
		fails += 1; print("FAIL rep settle stage=", rep_quest_stage)
	if _shop_price(100) != 85:
		fails += 1; print("FAIL rep family discount ", _shop_price(100))
	var money1 := p14_money
	_rep_settle_quest("sell"); _p14_finish_dialogue()
	if p14_money != money1 or rep_choice != "family":
		fails += 1; print("FAIL rep repeat reward")
	# 存档在维修铺 -> 读档位置/支线/门锁/服务一致
	_p14_save()
	hero_level = 0; hero_x = 0.0
	if not _p14_load():
		fails += 1; print("FAIL rep load")
	_p14_finish_dialogue()
	if hero_level != 9 or rep_quest_stage != 5 \
			or not rep_staff_door_open \
			or not rep_services_done.has("phone"):
		fails += 1; print("FAIL rep load state level=", hero_level)
	# 出门回街道
	_click_dot("rep_exit"); _nav_until_done()
	_click_dot("rep_exit"); _nav_until_done()
	if hero_level != 0 or absf(hero_x + 23.8) > 0.2:
		fails += 1; print("FAIL rep exit level=", hero_level, " x=", hero_x)
	# 前墙全删: z≈0平面只许左侧门框(x<1.6)
	for n in rep_root.get_children():
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if absf(mi.position.z) < 0.15 \
					and mi.position.x > REP_X + 1.6:
				fails += 1; print("FAIL rep front wall ", mi.position)
	if fails == 0:
		print("REPTEST PASS")
	else:
		print("REPTEST FAIL ", fails)
	get_tree().quit()

# ================= 扩展批次: 六NPC/家中电视/废楼/24新闻支线 =================
# Hao 2026-12-25 队列顺序接入; 不重做办公楼/开场/BOSS/卡牌/已有店铺剧情。
const SAVE_VERSION := 29  # 存档结构版本: 旧档缺字段走默认值迁移, 未来变更在此递增
const RUIN_X := 600.0
const RUIN_W := 28.0
const RUIN_FLOOR_Y := [-3.4, 0.0, 3.4, 6.8]  # 地下室/1F/2F/3F
const RUIN_FLOOR_NAME := ["地下室 · 旧储藏间", "1F · 破旧商铺走廊", "2F · 废弃居民住所", "3F · 非法回收据点"]
var ext: Dictionary = {}
var ext_npcs: Array = []
var ruin_root: Node3D
var ruin_floor := 1
var ruin_enemy_sprs: Dictionary = {}  # id -> {spr, floor}
# 废楼灰盒修正(Hao 2026-12-25 11:00): 成对楼梯西/东/西, 上下同X真梯口
const RUIN_STAIR_Z := -1.5
const RUIN_STAIR_STEPS := 11
# pair: [下层, dir(+1向东上), 底平台x, 顶平台x] B1↔1F西 / 1F↔2F东 / 2F↔3F西
const RUIN_STAIR_PAIRS := [[0, 1.0, 1.1, 4.2], [1, 1.0, 23.8, 26.9], [2, 1.0, 1.1, 4.2]]
var ruin_floor_roots: Array = []
var ruin_dim_quads: Array = []
var ruin_lights: Array = []
var ruin_slab_openings: Dictionary = {}  # floor -> [x0,x1]
var ruin_stair_active := false
var ruin_stair_pts: Array = []
var ruin_stair_i := 0
var ruin_stair_from := 1
var ruin_stair_to := 1
var ruin_stair_say: Array = []
var ruin_stair_path_len := 0.0
var ruin_hero_y := -999.0
var ruin_hero_z := 0.2
var ruin_section := false  # 四层剖面截图机位
var ruin_alley_door: Node3D  # 后巷暗门外部真实入口(内部解锁后永久可用)
var ruin_alley_leaf: MeshInstance3D
var ruindemo := false
var ruindemo_frame := 0
var ruindemo_step := 0
var ruindemo_wait := 0
var chatterdemo := false
var chattertest := false
var ext_test := false
var npc6demo := false
var extdemo := false
# 24条: [news_id, 标题, 时段, 联系人, 调查地点x(街道), 奖励€, 前置, 分支数]
const NEWS24 := [
	["news01", "临时缺员", "city", "may", -13.6, 34, "", 2],
	["news02", "暴雨停运", "morning", "lin", 27.5, 30, "", 2],
	["news03", "高价回收", "morning", "zhou", 27.5, 26, "", 2],
	["news04", "停电名单", "city", "nightworker", 16.3, 28, "", 3],
	["news05", "过期日期", "morning", "lin", 12.9, 24, "", 3],
	["news06", "最后一班车", "city", "nightworker", 23.2, 32, "", 3],
	["news07", "无人认领", "morning", "elderwoman", 1.9, 22, "", 2],
	["news08", "优秀员工", "midnight", "informant", 26.8, 45, "office_archive", 2],
	["news09", "免费义肢", "city", "shen", 1.9, 36, "", 3],
	["news10", "不存在的楼层", "midnight", "elderwoman", 27.5, 30, "", 2],
	["news11", "昨日天气", "midnight", "informant", 8.3, 30, "", 2],
	["news12", "家庭套餐", "city", "elderwoman", 1.9, 28, "", 3],
	["news13", "夜间通缉", "city", "citypatrol", 27.5, 50, "", 2],
	["news14", "拒绝交货", "morning", "zhou", 27.5, 40, "", 2],
	["news15", "清场通知", "city", "citypatrol", 18.6, 34, "", 2],
	["news16", "废品之王", "midnight", "informant", 27.5, 55, "", 2],
	["news17", "两份悬赏", "city", "may", -6.3, 42, "", 2],
	["news18", "凌晨三点", "midnight", "informant", 27.5, 38, "", 3],
	["news19", "寻狗启事", "morning", "elderwoman", 20.6, 20, "", 3],
	["news20", "请勿敲门", "city", "elderwoman", 12.9, 26, "", 2],
	["news21", "旧衣捐赠", "morning", "nightworker", 1.9, 28, "", 2],
	["news22", "一个好人", "city", "citypatrol", -18.0, 32, "", 3],
	["news23", "明天的讣告", "midnight", "informant", -6.3, 60, "identity_reveal", 3],
	["news24", "观众来电", "midnight", "informant", -6.3, 0, "", 2],
]
const EXT_NPC_X := {"citypatrol": 24.0, "elderwoman": -18.0,
	"nightworker": 14.0, "informant": -6.0}
const EXT_NPC_NAME := {"citypatrol": "市政巡警", "elderwoman": "寻亲老妇",
	"nightworker": "夜班女工", "informant": "街头线人",
	"may": "阿May", "lin": "林姨", "zhou": "老周", "shen": "沈医生"}

func _ext() -> Dictionary:
	if ext.is_empty():
		ext = {"fridge": {}, "plant_day": -1, "plant_growth": 0,
			"appearance": "default", "news_seen": {}, "news_state": {},
			"npc_rel": {}, "ruin_day": -1, "ruin_seed": 0,
			"ruin_enemies": [], "ruin_cleared": {}, "ruin_looted": {},
			"ruin_budget": 70, "ruin_shortcut": false, "tv_last": "",
			"ruin_ledger": [], "ruin_ledger_seq": 0, "chatter_seen": {},
			"followup": {}, "buff": "", "buff_until": -1}
	# 旧存档迁移: 账本/闲聊证词缺字段补默认, 不丢已有进度
	if not ext.has("ruin_ledger"): ext["ruin_ledger"] = []
	if not ext.has("ruin_ledger_seq"): ext["ruin_ledger_seq"] = 0
	if not ext.has("chatter_seen"): ext["chatter_seen"] = {}
	return ext

func _ext_day() -> int:
	return int(p14_clock / 1440)

func _ext_build() -> void:
	_ext()
	# 六NPC探索放置: 巡警+三平民(独立画布152x168/pixel.012/根80,166)
	for id in EXT_NPC_X:
		var x := float(EXT_NPC_X[id])
		var frames: Array = []
		if id == "citypatrol":
			for i in 4: frames.append("citypatrol-idle-%d" % i)
		else:
			for i in 4: frames.append("civil-%s-idle-%d" % [id, i])
		var spr := sprite(self, frames, Vector3(x, 0.984, -0.85), 0.012,
			Color(0.94, 0.95, 0.98))
		_ghost_of(spr)
		var b := blob(self, Vector3(x, 0.02, -0.80), 0.8)
		_register_char_lighting(spr, Color(0.94, 0.95, 0.98), 0.85, b)
		ext_npcs.append({"id": id, "spr": spr, "blob": b, "x": x,
			"act": "idle", "act_t": 0.0, "flip": id != "informant"})
		_add_dot("ext_npc_" + id, 0, Vector3(x, 1.45, -0.85), x - 0.9,
			"ext_npc_" + id)
	# 店铺联系人支线接交点(阿May/林姨/老周/沈医生店内, 旁置不抢原店员点)
	_add_dot("ext_npc_may", 5, Vector3(BAR_X + 7.85, 1.55, -1.80), BAR_X + 7.85, "ext_npc_may", 0.0, -1, 1.22)
	_add_dot("ext_npc_lin", 8, Vector3(ALI_X + 2.02, 1.5, -2.50), ALI_X + 2.02, "ext_npc_lin", 0.0, -1, 1.83)
	_add_dot("ext_npc_zhou", 9, Vector3(REP_X + 7.45, 1.4, -2.15), REP_X + 7.45, "ext_npc_zhou", 0.0, -1, 1.28)
	_add_dot("ext_npc_shen", 6, Vector3(CLINIC_X + 2.05, 1.5, -2.1), CLINIC_X + 2.05, "ext_npc_shen", 0.0, -1, 1.35)
	# 废楼入口(街道最右侧现有外观旁) + 今日状态
	_add_dot("ext_ruin_in", 0, Vector3(27.5, 1.45, -1.4), 27.0, "ext_ruin_in")
	# 24支线调查点(街道真实地点, 激活才显任务点)
	for i in NEWS24.size():
		var q: Array = NEWS24[i]
		_add_dot("ext_q_" + String(q[0]), 0,
			Vector3(float(q[4]), 1.45, -1.2), float(q[4]) - 0.6,
			"ext_q_" + String(q[0]), float(i))
	# 地下暗门外部真实入口: 后巷东侧铁门, 内部首次解锁前锁闭, 解锁后永久双向
	ruin_alley_door = Node3D.new()
	ruin_alley_door.name = "RuinAlleyDoor"
	add_child(ruin_alley_door)
	box(ruin_alley_door, Vector3(7.35, 1.15, -4.32), Vector3(1.0, 2.3, 0.16),
		mat_color(Color(0.13, 0.14, 0.16), 0.55, 0.55))
	ruin_alley_leaf = box(ruin_alley_door, Vector3(7.35, 1.05, -4.20),
		Vector3(0.82, 2.1, 0.07), mat_color(Color(0.20, 0.22, 0.24), 0.45, 0.65))
	box(ruin_alley_door, Vector3(7.02, 1.05, -4.14), Vector3(0.07, 0.28, 0.05),
		mat_color(Color(0.55, 0.48, 0.30), 0.4, 0.7))
	_ruin_label(ruin_alley_door, "排水道", Vector3(7.35, 2.48, -4.18),
		Color(0.62, 0.66, 0.70))
	_add_dot("ext_ruin_alley_in", 0, Vector3(7.35, 1.45, -4.1), 7.35,
		"ext_ruin_alley_in")
	_chatter_build()
	_build_ruin()

func _ruin_label(parent: Node, text: String, pos: Vector3,
		col := Color(0.85, 0.87, 0.90)) -> void:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = 64
	l.pixel_size = 0.0048
	l.modulate = col
	l.outline_size = 8
	l.outline_modulate = Color(0.02, 0.02, 0.03, 0.9)
	l.no_depth_test = false
	l.render_priority = 10
	parent.add_child(l)

func _ruin_stair_run(pair: Array) -> Vector2:
	var dir := float(pair[1])
	return Vector2(float(pair[2]) + dir * 0.4, float(pair[3]) - dir * 0.25)

func _ruin_stairwell(pair: Array) -> void:
	# 成对楼梯实体: 底/顶平台+11级踏步+斜梁扶手+开口护栏边梁+方向牌
	# 上下层共享同一X区段, 梯口为上层楼板真开口(见 _build_ruin 分段楼板)
	var f := int(pair[0])
	var dir := float(pair[1])
	var bx := float(pair[2])
	var tx := float(pair[3])
	var run := _ruin_stair_run(pair)
	var y0 := float(RUIN_FLOOR_Y[f])
	var y1 := float(RUIN_FLOOR_Y[f + 1])
	var conc := mat_color(Color(0.34, 0.33, 0.32), 0.88)
	var conc_d := mat_color(Color(0.22, 0.22, 0.23), 0.9)
	var steel := mat_color(Color(0.48, 0.50, 0.52), 0.42, 0.65)
	var nosing := mat_color(Color(0.70, 0.60, 0.34), 0.65, 0.25)
	var g := Node3D.new()
	g.name = "RuinStairPair%d" % f
	ruin_floor_roots[f].add_child(g)
	box(g, Vector3(RUIN_X + bx, y0 - 0.09, -0.85), Vector3(0.85, 0.18, 2.5), conc)
	box(g, Vector3(RUIN_X + bx, y0 + 0.012, 0.32), Vector3(0.85, 0.025, 0.07), nosing)
	var rise := (y1 - y0) / float(RUIN_STAIR_STEPS)
	var tread := absf(run.y - run.x) / float(RUIN_STAIR_STEPS)
	for i in RUIN_STAIR_STEPS:
		var cx := run.x + dir * tread * (float(i) + 0.5)
		var top_y := y0 + rise * float(i + 1)
		var st := box(g, Vector3(RUIN_X + cx, top_y - 0.09, RUIN_STAIR_Z),
			Vector3(tread + 0.05, 0.18, 1.16), conc)
		st.name = "Step%d" % i
		box(g, Vector3(RUIN_X + cx - dir * tread * 0.42, top_y + 0.008, RUIN_STAIR_Z),
			Vector3(0.045, 0.016, 1.10), nosing)
	var ang := atan2(y1 - y0, absf(run.y - run.x))
	var blen := sqrt(pow(y1 - y0, 2.0) + pow(run.y - run.x, 2.0)) + 0.3
	var mid_x := (run.x + run.y) * 0.5
	for bz in [-0.94, -2.06]:
		box(g, Vector3(RUIN_X + mid_x, (y0 + y1) * 0.5 - 0.28, bz),
			Vector3(blen, 0.30, 0.09), conc_d, L_WORLD, Vector3(0, 0, dir * ang))
	box(g, Vector3(RUIN_X + mid_x, y0 + (y1 - y0) * 0.25 - 0.1, -0.94),
		Vector3(0.14, (y1 - y0) * 0.5, 0.14), conc_d)
	box(g, Vector3(RUIN_X + mid_x, (y0 + y1) * 0.5 + 0.82, -0.94),
		Vector3(blen, 0.07, 0.07), steel, L_WORLD, Vector3(0, 0, dir * ang))
	for i in [0, 3, 6, 10]:
		var px := run.x + dir * tread * (float(i) + 0.5)
		var py := y0 + rise * float(i + 1)
		box(g, Vector3(RUIN_X + px, py + 0.42, -0.94), Vector3(0.06, 0.85, 0.06), steel)
	var up_name: String = ["↑ 1F", "↑ 2F", "↑ 3F"][f]
	box(g, Vector3(RUIN_X + bx + dir * 0.30, y0 + 1.02, -0.92),
		Vector3(0.52, 0.30, 0.04), mat_color(Color(0.13, 0.14, 0.16), 0.45, 0.55))
	_ruin_label(g, up_name, Vector3(RUIN_X + bx + dir * 0.30, y0 + 1.02, -0.89),
		Color(0.88, 0.90, 0.92))
	# 上层顶平台+开口护栏+边梁+下行牌, 归上层根
	var gu := Node3D.new()
	gu.name = "RuinStairTop%d" % (f + 1)
	ruin_floor_roots[f + 1].add_child(gu)
	box(gu, Vector3(RUIN_X + tx, y1 - 0.09, -0.85), Vector3(0.95, 0.18, 2.5), conc)
	box(gu, Vector3(RUIN_X + tx, y1 + 0.012, 0.32), Vector3(0.95, 0.025, 0.07), nosing)
	for cz2 in [-1.95, 0.15]:
		box(gu, Vector3(RUIN_X + tx + dir * 0.38, (y0 + y1) * 0.5, cz2),
			Vector3(0.14, y1 - y0, 0.14), conc_d)
	var ox0 := minf(run.x, run.y)
	var ox1 := maxf(run.x, run.y)
	box(gu, Vector3(RUIN_X + (ox0 + ox1) * 0.5, y1 + 0.52, -0.92),
		Vector3(ox1 - ox0, 0.06, 0.06), steel)
	box(gu, Vector3(RUIN_X + (ox0 + ox1) * 0.5, y1 + 0.28, -0.92),
		Vector3(ox1 - ox0, 0.045, 0.045), steel)
	for i in 5:
		var px2 := ox0 + (ox1 - ox0) * float(i) / 4.0
		box(gu, Vector3(RUIN_X + px2, y1 + 0.26, -0.92),
			Vector3(0.06, 0.55, 0.06), steel)
	for ez in [-2.14, -0.88]:
		box(gu, Vector3(RUIN_X + (ox0 + ox1) * 0.5, y1 - 0.16, ez),
			Vector3(ox1 - ox0 + 0.15, 0.34, 0.10), conc_d)
	box(gu, Vector3(RUIN_X + run.x, y1 - 0.16, RUIN_STAIR_Z),
		Vector3(0.10, 0.34, 1.36), conc_d)
	var dn_name: String = ["↓ B1", "↓ 1F", "↓ 2F"][f]
	box(gu, Vector3(RUIN_X + tx - dir * 0.30, y1 + 1.02, -0.92),
		Vector3(0.52, 0.30, 0.04), mat_color(Color(0.13, 0.14, 0.16), 0.45, 0.55))
	_ruin_label(gu, dn_name, Vector3(RUIN_X + tx - dir * 0.30, y1 + 1.02, -0.89),
		Color(0.88, 0.90, 0.92))
	ruin_slab_openings[f + 1] = [ox0, ox1]

func _ruin_apply_dim() -> void:
	for fi in ruin_dim_quads.size():
		var on: bool = hero_level == 12 and not ruin_section and fi != ruin_floor
		if ruin_stair_active and fi in [ruin_stair_from, ruin_stair_to]:
			on = false  # 走梯中上下两层不压暗
		(ruin_dim_quads[fi] as MeshInstance3D).visible = on

func _build_ruin() -> void:
	# 废楼灰盒修正: 28m宽四层固定, 分层根+非当前层压暗, 楼板真开口,
	# 成对楼梯 B1↔1F西/1F↔2F东/2F↔3F西; 材质家具等Hao判通过再逐层装修
	ruin_root = Node3D.new()
	ruin_root.name = "RuinRoot"
	add_child(ruin_root)
	box(ruin_root, Vector3(RUIN_X + 14, 3.4, -6.5), Vector3(80, 34, 0.3),
		mat_color(Color(0.03, 0.035, 0.045), 1.0))
	var wall := mat_color(Color(0.30, 0.31, 0.34), 0.92)
	var floor_m := mat_color(Color(0.34, 0.32, 0.29), 0.9)
	var dark := mat_color(Color(0.10, 0.10, 0.12), 0.95)
	for fi in 4:
		var fr := Node3D.new()
		fr.name = "RuinFloor%d" % fi
		ruin_root.add_child(fr)
		ruin_floor_roots.append(fr)
		var y := float(RUIN_FLOOR_Y[fi])
		# 楼板: 梯段上方真开口(z梯道-2.15..-0.85), 后条承家具/前条通行带不断
		var opening: Array = []
		for pair in RUIN_STAIR_PAIRS:
			if int(pair[0]) + 1 == fi:
				var run := _ruin_stair_run(pair)
				opening = [minf(run.x, run.y), maxf(run.x, run.y)]
		if opening.is_empty():
			box(fr, Vector3(RUIN_X + RUIN_W / 2, y - 0.12, -1.2),
				Vector3(RUIN_W, 0.24, 5.2), floor_m)
		else:
			box(fr, Vector3(RUIN_X + RUIN_W / 2, y - 0.12, -2.98),
				Vector3(RUIN_W, 0.24, 1.65), floor_m)
			box(fr, Vector3(RUIN_X + RUIN_W / 2, y - 0.12, 0.28),
				Vector3(RUIN_W, 0.24, 2.25), floor_m)
			var ox0 := float(opening[0]); var ox1 := float(opening[1])
			if ox0 > 0.0:
				box(fr, Vector3(RUIN_X + ox0 * 0.5, y - 0.12, -1.5),
					Vector3(ox0, 0.24, 1.3), floor_m)
			if ox1 < RUIN_W:
				box(fr, Vector3(RUIN_X + (ox1 + RUIN_W) * 0.5, y - 0.12, -1.5),
					Vector3(RUIN_W - ox1, 0.24, 1.3), floor_m)
		box(fr, Vector3(RUIN_X + RUIN_W / 2, y + 1.7, -3.6),
			Vector3(RUIN_W, 3.4, 0.3), wall)
		box(fr, Vector3(RUIN_X + 0.15, y + 1.7, -1.2),
			Vector3(0.3, 3.4, 5.2), dark)
		box(fr, Vector3(RUIN_X + RUIN_W - 0.15, y + 1.7, -1.2),
			Vector3(0.3, 3.4, 5.2), dark)
		for wx in [9.0, 18.0]:
			box(fr, Vector3(RUIN_X + wx, y + 1.7, -2.6),
				Vector3(0.25, 3.4, 2.0), wall)
			box(fr, Vector3(RUIN_X + wx, y + 2.9, -1.15),
				Vector3(0.22, 1.0, 0.9), wall)
		for j in 4:
			box(fr, Vector3(RUIN_X + 3.5 + j * 6.5, y + 0.45, -2.9),
				Vector3(1.8, 0.9, 0.8), dark)
		ruin_lights.append([omni(fr, Vector3(RUIN_X + 7, y + 2.8, -0.6),
			Color(0.75, 0.82, 0.95), 2.4, 11.0, false, false), 2.4])
		ruin_lights.append([omni(fr, Vector3(RUIN_X + 21, y + 2.8, -0.6),
			Color(1.0, 0.78, 0.55), 2.0, 11.0, false, false), 2.0])
		for lx in [7.0, 21.0]:  # 可见灯具对应局部光池
			box(fr, Vector3(RUIN_X + lx, y + 3.24, -0.6), Vector3(2.2, 0.07, 0.32),
				mat_color(Color(0.20, 0.21, 0.23), 0.5, 0.5))
			var tube_m := mat_color(Color(0.92, 0.94, 0.96), 0.4)
			tube_m.emission_enabled = true
			tube_m.emission = Color(0.85, 0.90, 0.98) if lx < 14.0 else Color(1.0, 0.80, 0.58)
			tube_m.emission_energy_multiplier = 1.3
			box(fr, Vector3(RUIN_X + lx, y + 3.18, -0.6), Vector3(2.05, 0.035, 0.22), tube_m)
		box(fr, Vector3(RUIN_X + 14, y + 3.34, 1.05), Vector3(RUIN_W, 0.22, 0.5),
			mat_color(Color(0.10, 0.11, 0.13), 0.8))
		_ruin_label(fr, RUIN_FLOOR_NAME[fi], Vector3(RUIN_X + 14, y + 3.02, -3.42),
			Color(0.78, 0.80, 0.84))
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(0.015, 0.018, 0.025, 0.74)
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: 压暗罩非模型
		var dq := quad(fr, Vector3(RUIN_X + 14, y + 1.7, 1.42),
			Vector2(RUIN_W + 0.6, 3.55), dm)
		dq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dq.visible = false
		ruin_dim_quads.append(dq)
	for pair in RUIN_STAIR_PAIRS:
		_ruin_stairwell(pair)
	# 楼梯点击站位: 两端同X区段, floor限定当前层; arg=pair*10+(1上/0下)
	for pi in RUIN_STAIR_PAIRS.size():
		var pair: Array = RUIN_STAIR_PAIRS[pi]
		var f := int(pair[0])
		_add_dot("ext_ruin_stair_%d_up" % pi, 12,
			Vector3(RUIN_X + float(pair[2]), float(RUIN_FLOOR_Y[f]) + 1.5, -0.9),
			RUIN_X + float(pair[2]), "ext_ruin_stair", float(pi * 10 + 1), f)
		_add_dot("ext_ruin_stair_%d_down" % pi, 12,
			Vector3(RUIN_X + float(pair[3]), float(RUIN_FLOOR_Y[f + 1]) + 1.5, -0.9),
			RUIN_X + float(pair[3]), "ext_ruin_stair", float(pi * 10), f + 1)
	for fi in 4:
		var y := float(RUIN_FLOOR_Y[fi])
		for j in 2:
			_add_dot("ext_ruin_loot_%d_%d" % [fi, j], 12,
				Vector3(RUIN_X + 6.0 + j * 13.0, y + 1.1, -2.6),
				RUIN_X + 6.0 + j * 13.0, "ext_ruin_loot", float(fi * 2 + j), fi)
	# 正门出口(1F西) + 地下暗门(B1东, 接夜市后巷)
	box(ruin_floor_roots[1], Vector3(RUIN_X + 1.6, 1.15, -3.45),
		Vector3(1.1, 2.3, 0.14), mat_color(Color(0.18, 0.17, 0.16), 0.7, 0.3))
	_ruin_label(ruin_floor_roots[1], "出口 → 夜市", Vector3(RUIN_X + 1.6, 2.55, -3.36),
		Color(0.85, 0.82, 0.72))
	_add_dot("ext_ruin_exit", 12, Vector3(RUIN_X + 1.6, 1.45, -1.2),
		RUIN_X + 1.6, "ext_ruin_exit", 0.0, 1)
	box(ruin_floor_roots[0], Vector3(RUIN_X + 26.4, -3.4 + 1.15, -3.45),
		Vector3(1.1, 2.3, 0.14), mat_color(Color(0.14, 0.16, 0.17), 0.5, 0.6))
	_ruin_label(ruin_floor_roots[0], "暗门 → 后巷", Vector3(RUIN_X + 26.4, -3.4 + 2.55, -3.36),
		Color(0.70, 0.82, 0.80))
	_add_dot("ext_ruin_shortcut", 12,
		Vector3(RUIN_X + 26.4, -3.4 + 1.45, -1.2), RUIN_X + 25.8,
		"ext_ruin_shortcut", 0.0, 0)
	ruin_root.visible = false

func _ruin_ensure_day() -> void:
	# 首次进入生成当天种子; 存档记录生成列表/已消灭/已搜刮/剩余预算
	var e := _ext()
	var day := _ext_day()
	if int(e["ruin_day"]) == day:
		if ruin_enemy_sprs.is_empty() and not (e["ruin_enemies"] as Array).is_empty():
			_ruin_refresh_enemies()  # 读档后重建实体/点, 不刷新当日状态
		return
	e["ruin_day"] = day
	e["ruin_seed"] = 20261225 + day * 7919
	e["ruin_cleared"] = {}
	e["ruin_looted"] = {}
	e["ruin_budget"] = 70
	# ruin_ledger 不清: 带标记物资跨日保留来源/价值/结算状态, 防隔日绕过
	var r := RandomNumberGenerator.new()
	r.seed = int(e["ruin_seed"])
	var pool1 := ["ruinraider", "ruinraider", "enemy"]
	var enemies: Array = []
	# 1F普通2 / 2F普通1-2 / 3F精英1(小概率事件加普通) / 地下黑市人物(非战斗)
	enemies.append({"id": "r1a", "floor": 1, "x": 12.0, "who": pool1[r.randi() % 3]})
	enemies.append({"id": "r1b", "floor": 1, "x": 20.0, "who": "ruinraider"})
	enemies.append({"id": "r2a", "floor": 2, "x": 14.0, "who": pool1[r.randi() % 3]})
	if r.randf() < 0.6:
		enemies.append({"id": "r2b", "floor": 2, "x": 22.0, "who": "ruinraider"})
	enemies.append({"id": "r3a", "floor": 3, "x": 16.0, "who": "ruinforeman"})
	if r.randf() < 0.35:
		enemies.append({"id": "r3b", "floor": 3, "x": 21.0, "who": "ruinraider"})
	e["ruin_enemies"] = enemies
	_ruin_refresh_enemies()
	_p14_save()

func _ruin_remove_enemy_dot(eid: String) -> void:
	for i in range(click_dots.size() - 1, -1, -1):
		if String(click_dots[i]["id"]) == "ext_ruin_en_" + eid:
			(click_dots[i]["node"] as Node).queue_free()
			click_dots.remove_at(i)
	if armed_dot == "ext_ruin_en_" + eid: armed_dot = ""
	if pending_dot == "ext_ruin_en_" + eid: pending_dot = ""

func _ruin_refresh_enemies() -> void:
	# 清除敌人同步移除点与对象: 先全清旧点/旧精灵, 只重建未清敌人
	for k in ruin_enemy_sprs.keys():
		_ruin_remove_enemy_dot(String(k))
		((ruin_enemy_sprs[k] as Dictionary)["spr"] as Node).queue_free()
	ruin_enemy_sprs.clear()
	for en in _ext()["ruin_enemies"]:
		var eid := String(en["id"])
		if _ext()["ruin_cleared"].has(eid):
			_ruin_remove_enemy_dot(eid)
			continue
		var who := String(en["who"])
		var prefix := "btp-%s-key-idle" % who if who != "enemy" else "btp-enemy-idle"
		var frames := [prefix + "-0", prefix + "-1"]
		if who == "ruinforeman":
			frames = ["btp-ruinforeman-v2-idle-0", "btp-ruinforeman-v2-idle-1"]
		var ef := int(en["floor"])
		var y := float(RUIN_FLOOR_Y[ef]) + 1.152
		var spr := sprite(ruin_floor_roots[ef], frames,
			Vector3(RUIN_X + float(en["x"]), y, -0.85), 0.024,
			Color(0.92, 0.93, 0.96))
		spr.flip_h = true
		spr.visible = hero_level == 12 and ef == ruin_floor
		ruin_enemy_sprs[eid] = {"spr": spr, "floor": ef}
		_add_dot("ext_ruin_en_" + eid, 12,
			Vector3(RUIN_X + float(en["x"]), y + 0.6, -0.85),
			RUIN_X + float(en["x"]) - 1.6, "ext_ruin_en_" + eid, 0.0, ef)

func _ruin_pair_pts(pair: Array, up: bool) -> Array:
	var bx := float(pair[2]); var tx := float(pair[3])
	var run := _ruin_stair_run(pair)
	var y0 := float(RUIN_FLOOR_Y[int(pair[0])])
	var y1 := float(RUIN_FLOOR_Y[int(pair[0]) + 1])
	if up:
		return [Vector3(bx, y0, RUIN_STAIR_Z),
			Vector3(run.x, y0 + 0.06, RUIN_STAIR_Z),
			Vector3(run.y, y1 + 0.02, RUIN_STAIR_Z),
			Vector3(tx, y1, RUIN_STAIR_Z), Vector3(tx, y1, 0.2)]
	return [Vector3(tx, y1, RUIN_STAIR_Z),
		Vector3(run.y, y1 - 0.04, RUIN_STAIR_Z),
		Vector3(run.x, y0 + 0.10, RUIN_STAIR_Z),
		Vector3(bx, y0, RUIN_STAIR_Z), Vector3(bx, y0, 0.2)]

func _ruin_start_stair(pair_i: int, up: bool) -> void:
	if ruin_stair_active or hero_level != 12:
		return
	var pair: Array = RUIN_STAIR_PAIRS[pair_i]
	var from_f := int(pair[0]) if up else int(pair[0]) + 1
	if ruin_floor != from_f:
		return  # 交互点限定当前楼层
	ruin_stair_from = from_f
	ruin_stair_to = int(pair[0]) + 1 if up else int(pair[0])
	ruin_stair_pts = _ruin_pair_pts(pair, up)
	ruin_stair_i = 0
	ruin_stair_path_len = 0.0
	ruin_stair_say = [["Hao", RUIN_FLOOR_NAME[ruin_stair_to] + "。"]]
	ruin_hero_y = float(RUIN_FLOOR_Y[from_f])
	ruin_hero_z = 0.2
	_cancel_nav()
	ruin_stair_active = true
	_ruin_apply_dim()

func _ruin_stair_step(delta: float) -> void:
	if not ruin_stair_active or ruin_stair_i >= ruin_stair_pts.size():
		return
	var target: Vector3 = ruin_stair_pts[ruin_stair_i]
	var cur := Vector3(hero_x - RUIN_X,
		ruin_hero_y if ruin_hero_y > -100.0 else float(RUIN_FLOOR_Y[ruin_floor]),
		ruin_hero_z)
	var d := target - cur
	var horiz := Vector2(d.x, d.z).length()
	var speed := 3.4 if hero_running else 2.3
	var step := speed * delta
	if horiz <= step or horiz < 0.001:
		ruin_stair_path_len += horiz
		hero_dist += absf(d.z)
		cur = target
		ruin_stair_i += 1
	else:
		var k := step / horiz
		ruin_stair_path_len += step
		hero_dist += absf(d.z) * k
		cur += d * k
	if absf(d.x) > 0.01:
		hero_dir = 1 if d.x > 0.0 else -1
	hero_x = RUIN_X + cur.x
	ruin_hero_z = cur.z
	ruin_hero_y = cur.y
	hero_floor = cur.y
	var mid := (float(RUIN_FLOOR_Y[ruin_stair_from])
		+ float(RUIN_FLOOR_Y[ruin_stair_to])) * 0.5
	if (ruin_stair_to > ruin_stair_from and cur.y >= mid) or \
			(ruin_stair_to < ruin_stair_from and cur.y <= mid):
		if ruin_floor != ruin_stair_to:
			ruin_floor = ruin_stair_to
			_apply_level_visibility()
	if ruin_stair_i >= ruin_stair_pts.size():
		ruin_stair_active = false
		ruin_floor = ruin_stair_to
		ruin_hero_y = -999.0
		ruin_hero_z = 0.2
		hero_floor = float(RUIN_FLOOR_Y[ruin_floor])
		_ruin_apply_dim()
		_apply_level_visibility()
		_p14_save()
		if not ruin_stair_say.is_empty():
			_p14_say(ruin_stair_say)
			ruin_stair_say = []

# ---- €70共享预算账本: 现金+可售物资价值共同计入 ----
func _ruin_ledger_add(source: String, kind: String, value: int,
		settled: bool) -> void:
	var e := _ext()
	e["ruin_ledger_seq"] = int(e["ruin_ledger_seq"]) + 1
	(e["ruin_ledger"] as Array).append({
		"id": "RL%d" % int(e["ruin_ledger_seq"]), "day": _ext_day(),
		"source": source, "kind": kind, "value": value,
		"settled": settled, "sold_day": _ext_day() if settled else -1})

func _ruin_gain(source: String, total_want: int) -> Dictionary:
	# 总额先扣当日预算, 再拆现金(立即结算)+带标记旧件(售出才结算);
	# 旧件价值已在来源日计入预算, 隔日出售只兑现不重复占新日预算
	var e := _ext()
	var total := mini(maxi(int(e["ruin_budget"]), 0), total_want)
	if total <= 0:
		return {"total": 0, "cash": 0, "item": 0}
	e["ruin_budget"] = int(e["ruin_budget"]) - total
	var cash := total / 2
	var item := total - cash
	if cash > 0:
		p14_money += cash
		_ruin_ledger_add(source, "cash", cash, true)
	if item > 0:
		p14_inv["scrap"] = int(p14_inv.get("scrap", 0)) + 1
		_ruin_ledger_add(source, "item", item, false)
	return {"total": total, "cash": cash, "item": item}

func _ruin_unsettled() -> Array:
	var out: Array = []
	for en in _ext()["ruin_ledger"]:
		if String(en.get("kind", "")) == "item" and not bool(en.get("settled", true)):
			out.append(en)
	return out

func _sell_ruin_scrap() -> void:
	# 老周回收: 带标记旧件按账本价值兑现(来源日已扣预算, 今日预算不动);
	# 无标记旧件(旧存档)每件€5, 不占废楼预算
	var items := _ruin_unsettled()
	var tagged_n := items.size()
	var tagged_v := 0
	for en in items:
		tagged_v += int(en["value"])
		en["settled"] = true
		en["sold_day"] = _ext_day()
	var scrap_n := int(p14_inv.get("scrap", 0))
	var plain_n := maxi(scrap_n - tagged_n, 0)
	var plain_v := plain_n * 5
	if tagged_n + plain_n <= 0:
		_p14_say([["老周", "没货就别占我柜台。废楼旧件拿来，我按标记价收。"]])
		return
	p14_inv["scrap"] = 0
	p14_money += tagged_v + plain_v
	_p14_say([["老周", "标记货%d件€%d%s。账对得上——哪天出的货哪天算，别想隔日钻空子。" % [
		tagged_n, tagged_v, "，无标记%d件€%d" % [plain_n, plain_v] if plain_n > 0 else ""]]])
	_refresh_shop(); _update_p14_hud(); _p14_save()

func _ext_enter_ruin(via_alley := false) -> void:
	_ruin_ensure_day()
	var e := _ext()
	ruin_stair_active = false
	ruin_hero_y = -999.0
	ruin_hero_z = 0.2
	hero_level = 12
	if via_alley:
		ruin_floor = 0
		hero_x = RUIN_X + 25.8
		hero_floor = float(RUIN_FLOOR_Y[0])
		_p14_say([["Hao", "排水道进地下室。暗门从里面开过，外面就一直能走。今日预算还剩€%d。" % int(e["ruin_budget"])]])
	else:
		ruin_floor = 1
		hero_x = RUIN_X + 1.8
		hero_floor = 0.0
		_p14_say([["Hao", "废楼。今日预算还剩€%d，楼里什么样，进去才知道。随时能退，不用打完。" % int(e["ruin_budget"])]])
	cam_floor = hero_floor
	indoor_factor = 1.0
	ruin_root.visible = true
	_ruin_apply_dim()
	_apply_level_visibility()

func _ext_exit_ruin(to_street_x := 26.8) -> void:
	ruin_stair_active = false
	ruin_hero_y = -999.0
	ruin_hero_z = 0.2
	hero_level = 0
	hero_x = to_street_x
	hero_zoff = 0.0
	hero_floor = 0.0
	cam_floor = 0.0
	indoor_factor = 0.0
	ruin_root.visible = false
	_apply_level_visibility()
	_p14_save()

func _ext_dot_action(cd: Dictionary) -> void:
	var act := String(cd["action"])
	if act == "ext_ruin_in":
		if story_dead:
			_ext_enter_ruin()
		return
	if act == "ext_ruin_alley_in":
		if not story_dead:
			return
		if bool(_ext()["ruin_shortcut"]):
			_ext_enter_ruin(true)  # 内部解锁后外部永久双向
		else:
			_p14_say([["Hao", "铁门从里面闩死了。外面撬不开——得先从废楼里面打开。"]])
		return
	if act == "ext_ruin_exit":
		if ruin_floor == 1:
			_ext_exit_ruin()
		return
	if act == "ext_ruin_stair":
		var code := int(cd["arg"])
		_ruin_start_stair(code / 10, code % 10 == 1)
		return
	if act == "ext_ruin_shortcut":
		if ruin_floor != 0:
			return
		var e := _ext()
		if not bool(e["ruin_shortcut"]):
			e["ruin_shortcut"] = true
			_p14_say([["Hao", "暗门后是旧排水道，通夜市后巷。门闩开了——以后从后巷也能直接进来，永久通行。"]])
			_p14_save()
		else:
			_ext_exit_ruin(7.35)  # 捷径连回夜市后巷暗门外, 非办公楼
		return
	if act == "ext_ruin_loot":
		_ruin_loot(int(cd["arg"]))
		return
	if act.begins_with("ext_ruin_en_"):
		_ruin_fight(act.trim_prefix("ext_ruin_en_"))
		return
	if act.begins_with("ext_npc_"):
		_ext_npc_talk(act.trim_prefix("ext_npc_"))
		return
	if act.begins_with("ext_q_"):
		_ext_quest_target(act.trim_prefix("ext_q_"))
		return

func _ruin_loot(idx: int) -> void:
	if hero_level != 12 or idx / 2 != ruin_floor:
		return  # 交互点限定当前楼层
	var e := _ext()
	var key := "%d_%d" % [_ext_day(), idx]
	if e["ruin_looted"].has(key):
		_p14_say([["Hao", "翻过了。剩下的都是不值钱的。"]])
		return
	e["ruin_looted"][key] = true
	var g := _ruin_gain("loot_%d" % idx,
		[8, 12, 10, 14, 16, 18, 12, 20][idx % 8])
	if int(g["total"]) > 0:
		_p14_say([["Hao", "现金€%d，带标记旧件估值€%d。今日废楼预算还剩€%d——旧件明天卖也按今天算。" % [
			int(g["cash"]), int(g["item"]), int(e["ruin_budget"])]]])
	else:
		_p14_say([["Hao", "预算耗尽。今天再翻也只是练手，值钱的明天再来。"]])
	_p14_save()
	_update_p14_hud()

func _ruin_fight(eid: String) -> void:
	var e := _ext()
	if e["ruin_cleared"].has(eid):
		_ruin_remove_enemy_dot(eid)
		_p14_say([["Hao", "这层已经清过了。人不在了，别对着空气拔刀。"]])
		return  # 战斗入口拒绝已清除ID: 不开打不发奖
	for en in e["ruin_enemies"]:
		if String(en["id"]) == eid and int(en["floor"]) == ruin_floor:
			bt_return = {"ruin_id": eid, "floor": ruin_floor,
				"x": RUIN_X + float(en["x"]) - 1.8, "xp": 60, "cash": 0}
			_start_group_battle("encounter", "", false,
				RUIN_X + float(en["x"]) - 0.2,
				float(RUIN_FLOOR_Y[ruin_floor]), "ruin", [String(en["who"])])
			return

func _ext_settle_battle(res: String) -> void:
	# 废楼/支线战斗结算: 现金计入€70日预算, 已消灭存档, 失败撤退不刷新
	var e := _ext()
	if bt_context == "ruin" and res == "win":
		var eid := String(bt_return.get("ruin_id", ""))
		if not e["ruin_cleared"].has(eid):  # 防重复结算
			e["ruin_cleared"][eid] = true
			_ruin_gain("enemy_" + eid, 15)
		_ruin_refresh_enemies()  # 同步移除该敌人点与对象
	elif bt_context == "quest" and res == "win":
		var qid := String(bt_return.get("quest_id", ""))
		if qid != "":
			_ext_quest_advance(qid, "fight_win")

func _ext_leave_battle() -> void:
	if bt_context == "ruin":
		ruin_stair_active = false
		ruin_hero_y = -999.0
		ruin_hero_z = 0.2
		hero_level = 12
		ruin_floor = int(bt_return.get("floor", 1))
		hero_x = float(bt_return.get("x", RUIN_X + 2.0))
		hero_floor = float(RUIN_FLOOR_Y[ruin_floor])
		cam_floor = hero_floor
		indoor_factor = 1.0
		ruin_root.visible = true
	elif bt_context == "quest":
		hero_level = 0
		hero_x = float(bt_return.get("x", 0.0))
		hero_floor = 0.0
		cam_floor = 0.0
		indoor_factor = 0.0
	_apply_level_visibility()

# ---- 电视新闻与24支线 ----
func _news_slot() -> String:
	var h := int(fmod(float(p14_clock), 1440.0) / 60.0)
	if h >= 5 and h < 11: return "morning"
	if h >= 11 and h < 23: return "city"
	return "midnight"

func _news_available() -> Array:
	# 每天轮播2-3条: 按日种子从当前时段池取, 已完成生成后续报道
	var slot := _news_slot()
	var pool: Array = []
	for q in NEWS24:
		if String(q[2]) != slot:
			continue
		var st: Dictionary = _ext()["news_state"].get(String(q[0]), {})
		if bool(st.get("done", false)):
			continue
		if String(q[6]) == "office_archive" and office_evidence_count() < 3:
			continue  # 08只相关主线调查后开放
		if String(q[6]) == "identity_reveal" and office_evidence_count() < 5:
			continue  # 23必须身份阴谋揭露后开放
		pool.append(q)
	var r := RandomNumberGenerator.new()
	r.seed = 990001 + _ext_day() * 131 + slot.hash()
	pool.shuffle()
	# shuffle用全局rng会扰动; 用种子排序代替
	pool.sort_custom(func(a, b): return (String(a[0]).hash() + _ext_day() * 37) % 97 < (String(b[0]).hash() + _ext_day() * 37) % 97)
	return pool.slice(0, mini(3, pool.size()))

func office_evidence_count() -> int:
	var n := 0
	if office_node:
		n = office_node.evidence.size()
	return n

func _ext_watch_tv() -> void:
	var slot := _news_slot()
	var prog: String = {"morning": "早报", "city": "城市现场", "midnight": "午夜频道"}[slot]
	var avail := _news_available()
	var lines: Array = [["主播", "「%s」。本市今日秩序总体平稳。以下播报不构成官方结论。」" % prog]]
	var e := _ext()
	for q in avail:
		lines.append(["主播", "「%s」——%s。相关市民可自行前往了解。电视台不对后续负责。" % [String(q[1]), _news_brief(String(q[0]))]])
		if not e["news_seen"].has(String(q[0])):
			e["news_seen"][String(q[0])] = _ext_day()
	for fid in e["followup"]:
		if not bool(e["followup"][fid].get("aired", false)):
			e["followup"][fid]["aired"] = true
			lines.append(["主播", "「后续：%s一事已有结果。有关部门表示与此前报道无关。」" % String(e["followup"][fid].get("title", ""))])
	if avail.is_empty():
		lines.append(["主播", "「今日无新增播报。请市民保持冷静，照常生活。」"])
	lines.append(["Hao", "只开情报，不自动接活。去不去，我说了算。追踪只标地点和联系人。"])
	e["tv_last"] = "%d_%s" % [_ext_day(), slot]
	_p14_say(lines)
	_p14_save()

func _news_brief(qid: String) -> String:
	return {
		"news01": "酒吧临时缺员，今晚招人", "news02": "暴雨停运，杂货货压在废楼入口",
		"news03": "维修铺高价回收废楼旧件", "news04": "整栋楼停电，名单对不上",
		"news05": "杂货批次日期引争议", "news06": "末班车乘客遗失挎包",
		"news07": "无人认领物品待匹配", "news08": "已故员工仍在领工资",
		"news09": "免费义肢宣传单引质疑", "news10": "废楼居民称少了一层",
		"news11": "昨日天气记录与口供不符", "news12": "家庭套餐合同引纠纷",
		"news13": "夜间通缉，废楼附近", "news14": "维修零件遗失在废楼",
		"news15": "指定夜晚临时清场", "news16": "午夜频道曝废楼特殊货",
		"news17": "同一目标两份悬赏", "news18": "凌晨三点地下会合",
		"news19": "寻狗启事，项圈有芯片", "news20": "逝者账号仍在订餐",
		"news21": "未寄出的旧衣与信", "news22": "官方表彰与家属证词矛盾",
		"news23": "活人出现在次日名单", "news24": "观众来电称认识某位市民",
	}.get(qid, "详情未公布")

func _quest_def(qid: String) -> Array:
	for q in NEWS24:
		if String(q[0]) == qid:
			return q
	return []

func _ext_npc_talk(nid: String) -> void:
	# 平民/巡警专属动作: talk帧 + 人格对白; 有可接/可交支线优先
	for n in ext_npcs:
		if String(n["id"]) == nid:
			n["act"] = "talk"; n["act_t"] = 4.0
	var e := _ext()
	# 交任务: 已调查(stage2)且联系人匹配
	for qid in e["news_state"]:
		var st: Dictionary = e["news_state"][qid]
		var q := _quest_def(qid)
		if not q.is_empty() and String(q[3]) == nid and int(st.get("stage", 0)) == 2 and not bool(st.get("done", false)):
			_ext_quest_deliver(qid)
			return
	# 接任务: 已看新闻未接
	for q in NEWS24:
		var qid := String(q[0])
		if String(q[3]) == nid and e["news_seen"].has(qid) and not e["news_state"].has(qid):
			_ext_quest_accept(qid)
			return
	var rel := int(e["npc_rel"].get(nid, 0))
	var lines: Array = {
		"citypatrol": [["市政巡警", "证件。……算了，这条街没人有证件。别在废楼门口晃，出了事我写报告都嫌烦。"],
			["Hao", "你巡你的，我走我的。真出事，你跑得比我快。"],
			["市政巡警", "……知道就好。有些门，敲了没人开，不代表里面没人。"]],
		"elderwoman": [["寻亲老妇", "他穿灰外套。左袖口有补丁。补丁是蓝线，我缝的，针脚歪。你们都说没见过，可细节不会错。"],
			["Hao", "老太太，我找人收费。细节再准，也不能当饭吃。"],
			["寻亲老妇", "我记着呢。灰外套。蓝线。针脚歪。"]],
		"nightworker": [["夜班女工", "刚下夜班，眼睛都睁不开。你们这些白天的人，总觉得夜里发生的事是编的。"],
			["Hao", "夜里发生的事我见多了。你出多少，我听多少。"],
			["夜班女工", "实际点好。活着的人都实际。"]],
		"informant": [["街头线人", "哟，Hao。最近风声紧，消息涨价了。你买哪一档？便宜的听个响，贵的能救命。"],
			["Hao", "先说价。救命的要是假的，我先救你上路。"],
			["街头线人", "哈哈。跟你做生意省心——你从不装好人。"]],
	}.get(nid, [["Hao", "……"]])
	if rel != 0:
		lines.append(["Hao", "（上次的交易他记着。态度：%s）" % ("还算靠谱" if rel > 0 else "防着我")])
	_p14_say(lines)

func _ext_quest_accept(qid: String) -> void:
	var q := _quest_def(qid)
	var e := _ext()
	e["news_state"][qid] = {"stage": 1, "branch": "", "done": false}
	var npc := String(EXT_NPC_NAME.get(String(q[3]), "联系人"))
	_p14_say([[npc, "「%s」那事，你听说了？电视里说得轻巧，真麻烦都在街上。" % String(q[1])],
		["Hao", "他死不死关我屁事。你出多少？先说钱，再说事。"],
		[npc, "€%d。去%s看看，查清了回来找我。别把命搭进去，不值。" % [int(q[5]), _quest_place_name(qid)]],
		["Hao", "成交。查到什么算什么，撒谎另收费。"]])
	_p14_save()

func _quest_place_name(qid: String) -> String:
	var q := _quest_def(qid)
	var x := float(q[4])
	if x > 26.0: return "废楼入口"
	if x < -10.0: return "酒吧一带"
	if x > 10.0: return "杂货店一带"
	return "街区现场"

func _ext_quest_target(qid: String) -> void:
	var e := _ext()
	var st: Dictionary = e["news_state"].get(qid, {})
	if int(st.get("stage", 0)) != 1:
		_p14_say([["Hao", "这里暂时没我什么事。"]])
		return
	# 特定支线在现场触发战斗(真实走到地点)
	if qid in ["news01", "news02", "news06", "news13", "news14", "news16", "news18"]:
		var who := "ruinforeman" if qid in ["news14", "news16"] else "ruinraider"
		_p14_say([["Hao", "有人守着。谈不拢——那就打。打完再说钱。"]])
		bt_return = {"quest_id": qid, "x": hero_x, "xp": 55, "cash": 0}
		_start_group_battle("encounter", "", false, hero_x + 0.2, 0.0, "quest", [who])
		return
	_ext_quest_advance(qid, "investigate")

func _ext_quest_advance(qid: String, how: String) -> void:
	var e := _ext()
	var st: Dictionary = e["news_state"].get(qid, {})
	if st.is_empty() or bool(st.get("done", false)):
		return
	st["stage"] = 2
	e["news_state"][qid] = st
	var q := _quest_def(qid)
	var npc_name := String(EXT_NPC_NAME.get(String(q[3]), "联系人"))
	_p14_say([["Hao", "查清了。" + _quest_finding(qid) + "。回去找" + npc_name + "结账——证据在我手里，价钱可以再谈。"]])
	_p14_save()

func _quest_finding(qid: String) -> String:
	return {
		"news01": "闹事的打发了，酒吧今晚能开门", "news02": "货在废楼入口，完好程度我验过了",
		"news03": "旧件凑齐了，成色比老周想的好", "news04": "欠费记录被转嫁到没住人的户头",
		"news05": "批次单据日期是改过的", "news06": "挎包拿回来了，追债的也打发了",
		"news07": "照片和物品对上了，诊所与杂货店说法不同", "news08": "工资还在发，人早就不在了",
		"news09": "宣传单背后是终身债务合同", "news10": "旧楼层图上有一间被封死的房",
		"news11": "新闻、现场、店员口供三处对不上", "news12": "医药费抵押的是身份，不是房子",
		"news13": "通缉的人找到了，罪名和人对不上", "news14": "零件在精英手里，拿回来了",
		"news15": "清场那晚企业的人来过，逾时就撤了", "news16": "特殊货到手，只此一份",
		"news17": "两方找的是同一个人，原因不简单", "news18": "对方失约，只留了线索",
		"news19": "项圈芯片还在，狗的下落有眉目", "news20": "订餐账号用的是逝者的名字",
		"news21": "制服里缝着没寄出的求救信", "news22": "表彰是假的，家属证词是真的",
		"news23": "名单上的人还活着，他自己都不知道", "news24": "来电者知道我的经历，约在街区见面",
	}.get(qid, "事情和电视里说的不一样")

func _ext_quest_deliver(qid: String) -> void:
	var q := _quest_def(qid)
	# 分支选择(2-3分支, 状态保存, 一次性奖励)
	var branches: Array = {
		2: [["按约定交差，拿钱走人", "a"], ["加价：证据比你想的值钱", "b"]],
		3: [["帮人：按对得起良心的价", "a"], ["卖证据：谁出价高给谁", "b"], ["放弃：这事我不沾", "c"]],
	}[int(q[7])]
	pending_choice = "ext_quest_" + qid
	exam_active = true
	_start_open_lines([[String(EXT_NPC_NAME.get(String(q[3]), "联系人")), "查清了？说吧，怎么结。"],
		["Hao", "先说好，我不是来做好人的。三种结法，你选，我执行。"]])
	ext_pending_branches = branches

var ext_pending_branches: Array = []

func _ext_quest_finish(qid: String, branch: String) -> void:
	var e := _ext()
	var st: Dictionary = e["news_state"].get(qid, {})
	if st.is_empty() or bool(st.get("done", false)):
		return  # 一次性奖励防重复
	var q := _quest_def(qid)
	st["done"] = true
	st["branch"] = branch
	st["stage"] = 3
	e["news_state"][qid] = st
	var reward := int(q[5])
	if branch == "b":
		reward = int(reward * 1.4)
	elif branch == "c":
		reward = 0
	p14_money += reward
	var npc := String(q[3])
	e["npc_rel"][npc] = int(e["npc_rel"].get(npc, 0)) + (1 if branch == "a" else (-1 if branch == "b" else 0))
	e["followup"][qid] = {"title": String(q[1]), "aired": false}
	_p14_say([["Hao", "结了。€%d。后续电视爱怎么报怎么报，反正钱在我兜里。" % reward]])
	_p14_save()
	_update_p14_hud()

func _ext_tick(delta: float) -> void:
	_chatter_tick(delta)
	# NPC待机/交谈帧动画 + 可见性(街道) + 废楼根可见性
	for n in ext_npcs:
		var spr := n["spr"] as Sprite3D
		spr.visible = hero_level == 0 and not battle_active
		(n["blob"] as MeshInstance3D).visible = spr.visible
		if not spr.visible:
			continue
		if float(n["act_t"]) > 0.0:
			n["act_t"] = float(n["act_t"]) - delta
			if float(n["act_t"]) <= 0.0:
				n["act"] = "idle"
		var id := String(n["id"])
		var act := String(n["act"])
		var frame := ""
		if id == "citypatrol":
			frame = "citypatrol-%s-%d" % [act if act in ["idle", "talk"] else "idle", int(t_now * 2.0) % 4]
		else:
			frame = "civil-%s-%s-%d" % [id, act, int(t_now * 2.0) % 4]
		spr.texture = load_tex(frame)
		spr.flip_h = bool(n["flip"]) and hero_x < float(n["x"])
	if ruin_root:
		ruin_root.visible = hero_level == 12
		_ruin_apply_dim()
		for k in ruin_enemy_sprs:
			var rec: Dictionary = ruin_enemy_sprs[k]
			(rec["spr"] as Sprite3D).visible = hero_level == 12 and \
				(ruin_section or int(rec["floor"]) == ruin_floor or (ruin_stair_active and \
				int(rec["floor"]) in [ruin_stair_from, ruin_stair_to]))
	if ruin_alley_door:
		ruin_alley_door.visible = hero_level == 0
		if ruin_alley_leaf:
			ruin_alley_leaf.rotation.y = lerpf(ruin_alley_leaf.rotation.y,
				-0.55 if bool(_ext().get("ruin_shortcut", false)) else 0.0, 0.08)
	# 增益过期
	var e := _ext()
	if int(e.get("buff_until", -1)) >= 0 and p14_clock > int(e["buff_until"]):
		e["buff"] = ""
		e["buff_until"] = -1

# ---- 家中设施扩展(第一阶段) ----
func _ext_fridge() -> void:
	var e := _ext()
	var fridge: Dictionary = e["fridge"]
	var lines: Array = [["Hao", "冰箱库存：生食材%d、料理%d、零食%d。存取都记账，读档不复制。" % [
		int(fridge.get("raw_food", 0)), int(fridge.get("meal", 0)), int(fridge.get("snack", 0))]]]
	# 存入背包生食材 / 取出料理(真实库存转移)
	var raw := int(p14_inv.get("raw_food", 0))
	if raw > 0:
		fridge["raw_food"] = int(fridge.get("raw_food", 0)) + raw
		p14_inv["raw_food"] = 0
		lines.append(["Hao", "生食材%d份存进冰箱。灶台要用时从冰箱取。" % raw])
	elif int(fridge.get("meal", 0)) > 0:
		fridge["meal"] = int(fridge["meal"]) - 1
		p14_inv["meal"] = int(p14_inv.get("meal", 0)) + 1
		lines.append(["Hao", "取出一份料理。吃不吃随我，不刷状态。"])
	e["fridge"] = fridge
	_p14_say(lines)
	_p14_save()

func _ext_cook_source() -> bool:
	# 烹饪食材来源: 背包优先, 否则冰箱(消耗真实发生)
	if int(p14_inv.get("raw_food", 0)) > 0:
		return true
	var fridge: Dictionary = _ext()["fridge"]
	if int(fridge.get("raw_food", 0)) > 0:
		fridge["raw_food"] = int(fridge["raw_food"]) - 1
		p14_inv["raw_food"] = int(p14_inv.get("raw_food", 0)) + 1
		_ext()["fridge"] = fridge
		return true
	return false

func _ext_water_plants() -> void:
	var e := _ext()
	var day := _ext_day()
	if int(e["plant_day"]) == day:
		_p14_say([["Hao", "今天浇过了。再浇就是淹死它们——我没那么好心，也没那么蠢。"]])
		return
	e["plant_day"] = day
	e["plant_growth"] = int(e["plant_growth"]) + 1
	if int(e["plant_growth"]) >= 3:
		e["plant_growth"] = 0
		p14_inv["raw_food"] = int(p14_inv.get("raw_food", 0)) + 1
		_p14_say([["Hao", "长成了。摘一份食材——阳台这点绿，是这屋里少数不骗人的东西。"]])
	else:
		_p14_say([["Hao", "浇了。生长%d/3，明天再说。植物不催人，人也别催植物。" % int(e["plant_growth"])]])
	p14_fatigue = maxf(p14_fatigue - 3.0, 0.0)
	_p14_save()
	_update_p14_hud()

func _ext_wardrobe() -> void:
	# 衣柜切换已拥有外观: 当前仅default真实外观, 不自动换外观冒充
	_p14_say([["Hao", "衣柜里就这一身能打的。没有新外观之前，不换装、不冒充。缺整套帧，等素材。"]])

func _ext_desk_evidence() -> void:
	_p14_say([["Hao", "桌上摊开证据。图标在角色卡片任务页——已获得的才显示，没拿到的不提前剧透。"]])
	char_page = 2
	char_panel.visible = true
	_refresh_char_card()

func _run_exttest() -> void:
	# EXTTEST: 六NPC/家中/电视/废楼/24支线数据与状态机(真实函数, 无SKIP)
	story_dead = true
	p14_stage = 5
	var fails := 0
	var e := _ext()
	if NEWS24.size() != 24:
		fails += 1; print("FAIL news24 count")
	if ext_npcs.size() != 4:
		fails += 1; print("FAIL ext npcs ", ext_npcs.size())
	# 电视轮播2-3条且不重复发任务
	p14_clock = _ext_day() * 1440 + 8 * 60
	var avail := _news_available()
	if avail.size() < 1 or avail.size() > 3:
		fails += 1; print("FAIL tv avail ", avail.size())
	_ext_watch_tv()
	var seen_n: int = e["news_seen"].size()
	_ext_watch_tv()
	if e["news_seen"].size() != seen_n:
		fails += 1; print("FAIL tv repeat grants")
	# 支线全流程: 接->调查->交付分支->一次性奖励->后续报道
	var qid := String(avail[0][0]) if not avail.is_empty() else "news02"
	e["news_seen"][qid] = _ext_day()
	if e["news_state"].has(qid):
		e["news_state"].erase(qid)
	_ext_quest_accept(qid)
	if int(e["news_state"][qid]["stage"]) != 1:
		fails += 1; print("FAIL quest accept")
	_ext_quest_advance(qid, "investigate")
	var money0 := p14_money
	_ext_quest_finish(qid, "a")
	if p14_money <= money0 and int(_quest_def(qid)[5]) > 0:
		fails += 1; print("FAIL quest reward")
	var money1 := p14_money
	_ext_quest_finish(qid, "a")
	if p14_money != money1:
		fails += 1; print("FAIL quest double reward")
	if not e["followup"].has(qid):
		fails += 1; print("FAIL followup")
	# 废楼每日种子/预算/不刷新
	_ruin_ensure_day()
	var seed1 := int(e["ruin_seed"])
	var n_en: int = e["ruin_enemies"].size()
	e["ruin_cleared"]["r1a"] = true
	_ruin_ensure_day()
	if int(e["ruin_seed"]) != seed1 or not e["ruin_cleared"].has("r1a"):
		fails += 1; print("FAIL ruin refresh same day")
	if n_en < 4:
		fails += 1; print("FAIL ruin enemies ", n_en)
	for en in e["ruin_enemies"]:
		if String(en["who"]) in ["boss", "citypatrol"]:
			fails += 1; print("FAIL ruin pool ", en["who"])
	var bud0 := int(e["ruin_budget"])
	hero_level = 12; ruin_floor = 0; hero_x = RUIN_X + 6.0
	_ruin_loot(0)
	if int(e["ruin_budget"]) >= bud0:
		fails += 1; print("FAIL ruin budget")
	var bud1 := int(e["ruin_budget"])
	_ruin_loot(0)  # 同日同点不重复
	if int(e["ruin_budget"]) != bud1:
		fails += 1; print("FAIL ruin loot double")
	# ---- 废楼灰盒修正断言(Hao 11:00) ----
	# 成对楼梯西/东/西 + 上下同X + 真梯口
	if not (float(RUIN_STAIR_PAIRS[0][3]) < 7.0 and float(RUIN_STAIR_PAIRS[1][2]) > 21.0
			and float(RUIN_STAIR_PAIRS[2][3]) < 7.0):
		fails += 1; print("FAIL ruin stair sides")
	for pi in 3:
		var pr: Array = RUIN_STAIR_PAIRS[pi]
		var rn := _ruin_stair_run(pr)
		var op: Array = ruin_slab_openings.get(pi + 1, [])
		if op.size() != 2 or absf(float(op[0]) - minf(rn.x, rn.y)) > 0.01:
			fails += 1; print("FAIL ruin slab opening ", pi)
	# 交互点限定当前楼层
	ruin_floor = 1
	if _dot_floor_ok(_find_dot("ext_ruin_loot_2_0")):
		fails += 1; print("FAIL ruin dot other floor visible")
	if not _dot_floor_ok(_find_dot("ext_ruin_loot_1_0")):
		fails += 1; print("FAIL ruin dot same floor hidden")
	var loot_bud := int(e["ruin_budget"])
	_ruin_loot(4)  # 2F点在1F触发必须拒绝
	if int(e["ruin_budget"]) != loot_bud:
		fails += 1; print("FAIL ruin loot wrong floor")
	# 四层上下往返: 真实走梯步进(非传送), 路程与落点同侧
	var stair_route := [[0, false, 4.2, 0, 1.1], [0, true, 1.1, 1, 4.2],
		[1, true, 23.8, 2, 26.9], [2, true, 1.1, 3, 4.2],
		[2, false, 4.2, 2, 1.1], [1, false, 26.9, 1, 23.8]]
	ruin_floor = 1
	for sr in stair_route:
		hero_level = 12
		ruin_floor = int(sr[0]) if bool(sr[1]) else int(sr[0]) + 1
		hero_x = RUIN_X + float(sr[2])
		hero_floor = float(RUIN_FLOOR_Y[ruin_floor])
		_ruin_start_stair(int(sr[0]), bool(sr[1]))
		var guard := 0
		while ruin_stair_active and guard < 900:
			_ruin_stair_step(1.0 / 30.0)
			guard += 1
		if ruin_floor != int(sr[3]) or absf(hero_x - RUIN_X - float(sr[4])) > 0.05:
			fails += 1; print("FAIL ruin stair walk ", sr, " floor=", ruin_floor,
				" x=", hero_x - RUIN_X)
		if ruin_stair_path_len < 3.0:
			fails += 1; print("FAIL ruin stair path short ", ruin_stair_path_len)
	# 两端捷径: 正门进出 + 暗门内部解锁前外部锁闭/解锁后永久双向
	e["ruin_shortcut"] = false
	hero_level = 0; hero_x = 7.35
	_ext_dot_action(_find_dot("ext_ruin_alley_in"))
	if hero_level != 0:
		fails += 1; print("FAIL ruin alley locked")
	hero_level = 12; ruin_floor = 0; hero_x = RUIN_X + 25.8
	_ext_dot_action(_find_dot("ext_ruin_shortcut"))
	if not bool(e["ruin_shortcut"]) or hero_level != 12:
		fails += 1; print("FAIL ruin shortcut unlock")
	_ext_dot_action(_find_dot("ext_ruin_shortcut"))
	if hero_level != 0 or absf(hero_x - 7.35) > 0.01:
		fails += 1; print("FAIL ruin shortcut exit alley")
	_ext_dot_action(_find_dot("ext_ruin_alley_in"))
	if hero_level != 12 or ruin_floor != 0:
		fails += 1; print("FAIL ruin alley re-enter")
	_ext_dot_action(_find_dot("ext_ruin_shortcut"))
	if hero_level != 0:
		fails += 1; print("FAIL ruin shortcut exit2")
	hero_x = 27.0
	_ext_dot_action(_find_dot("ext_ruin_in"))
	if hero_level != 12 or ruin_floor != 1:
		fails += 1; print("FAIL ruin front enter")
	ruin_floor = 1; hero_x = RUIN_X + 1.6
	_ext_dot_action(_find_dot("ext_ruin_exit"))
	if hero_level != 0:
		fails += 1; print("FAIL ruin front exit")
	# 同日连续清怪: 点/对象同步移除 + 拒绝已清除ID + 账本
	p14_clock += 1440
	_ruin_ensure_day()
	if int(e["ruin_budget"]) != 70 or not e["ruin_cleared"].is_empty():
		fails += 1; print("FAIL ruin cross-day refresh")
	hero_level = 12; ruin_floor = 1
	var ledger0: int = (e["ruin_ledger"] as Array).size()
	for eid in ["r1a", "r1b"]:
		if _find_dot("ext_ruin_en_" + eid).is_empty() or not ruin_enemy_sprs.has(eid):
			fails += 1; print("FAIL ruin enemy present ", eid)
		bt_context = "ruin"
		bt_return = {"ruin_id": eid, "floor": 1, "x": RUIN_X + 10.0}
		_ext_settle_battle("win")
		if not _find_dot("ext_ruin_en_" + eid).is_empty() or ruin_enemy_sprs.has(eid):
			fails += 1; print("FAIL ruin enemy removed ", eid)
	var money_cleared := p14_money
	battle_active = false
	_ruin_fight("r1a")
	if battle_active or p14_money != money_cleared:
		fails += 1; print("FAIL ruin fight cleared id")
	if int(e["ruin_budget"]) != 40:
		fails += 1; print("FAIL ruin budget after 2 kills ", e["ruin_budget"])
	var led_sum := 0
	for li in range(ledger0, (e["ruin_ledger"] as Array).size()):
		var le: Dictionary = e["ruin_ledger"][li]
		led_sum += int(le["value"])
		if int(le["day"]) != _ext_day() or String(le["source"]) == "":
			fails += 1; print("FAIL ruin ledger fields ", le)
	if led_sum != 30:
		fails += 1; print("FAIL ruin ledger sum ", led_sum)
	# 重新进入同日不刷新已清/预算
	_ext_exit_ruin()
	_ext_enter_ruin()
	if not e["ruin_cleared"].has("r1a") or int(e["ruin_budget"]) != 40:
		fails += 1; print("FAIL ruin re-enter refresh")
	if not _find_dot("ext_ruin_en_r1a").is_empty():
		fails += 1; print("FAIL ruin re-enter enemy dot")
	# 售卖结算: 标记货兑现, 当日预算不动
	cur_shop = "-23.8"
	var unsettled_v := 0
	for ue in _ruin_unsettled():
		unsettled_v += int(ue["value"])
	var money_sell0 := p14_money
	_sell_ruin_scrap()
	if p14_money < money_sell0 + unsettled_v or not _ruin_unsettled().is_empty():
		fails += 1; print("FAIL ruin sell settle")
	if int(e["ruin_budget"]) != 40:
		fails += 1; print("FAIL ruin sell budget touched")
	# 隔日出售防绕过: 来源日扣预算, 次日卖只兑现不占新日预算
	hero_level = 12; ruin_floor = 1; hero_x = RUIN_X + 6.0
	_ruin_loot(2)
	var cross_items := _ruin_unsettled()
	if cross_items.is_empty():
		fails += 1; print("FAIL ruin cross-day item")
	var cross_v := 0
	var cross_src_day := _ext_day()
	for ce in cross_items:
		cross_v += int(ce["value"])
	p14_clock += 1440
	_ruin_ensure_day()
	if int(e["ruin_budget"]) != 70:
		fails += 1; print("FAIL ruin new day budget")
	var money_cross0 := p14_money
	_sell_ruin_scrap()
	if p14_money < money_cross0 + cross_v:
		fails += 1; print("FAIL ruin cross-day sell cash")
	if int(e["ruin_budget"]) != 70:
		fails += 1; print("FAIL ruin cross-day sell bypass")
	for ce2 in cross_items:
		if int(ce2["day"]) != cross_src_day or not bool(ce2["settled"]) \
				or int(ce2["sold_day"]) != _ext_day():
			fails += 1; print("FAIL ruin cross-day ledger ", ce2)
	hero_level = 0
	# 家中: 冰箱存取/浇水防重复
	p14_inv["raw_food"] = 2
	_ext_fridge()
	if int(p14_inv["raw_food"]) != 0:
		fails += 1; print("FAIL fridge store")
	_ext_water_plants()
	var g1 := int(e["plant_growth"])
	_ext_water_plants()
	if int(e["plant_growth"]) != g1 and g1 != 0:
		fails += 1; print("FAIL plant double water")
	# 存读档
	_p14_save()
	var saved_seed := int(e["ruin_seed"])
	ext = {}
	_p14_load()
	if int(_ext().get("ruin_seed", 0)) != saved_seed:
		fails += 1; print("FAIL ext save/load")
	print("EXTTEST ", "PASS" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit()

var ext_demo_frame := 0
func _run_npc6demo(delta: float) -> void:
	# 六NPC验收: 三战斗NPC真实牌局轮换 + 三平民街头交谈, 捕获帧拼视频
	ext_demo_frame += 1
	if ext_demo_frame == 1:
		story_dead = true; p14_stage = 5; opening = false
		hero_level = 0; hero_x = -19.2
		_apply_level_visibility()
	if ext_demo_frame == 30:
		_ext_npc_talk("elderwoman")
	if ext_demo_frame == 90:
		exam_active = false; dlg_panel.visible = false
		hero_x = 22.6
	if ext_demo_frame == 120:
		_ext_npc_talk("citypatrol")
	if ext_demo_frame == 180:
		exam_active = false; dlg_panel.visible = false
		battle_test_mode = true
		_start_group_battle("encounter", "", false, BT_ARENA_X, 0.0, "street", ["citypatrol"])
	if ext_demo_frame > 180 and battle_active:
		_update_battle(delta)
		if ext_demo_frame % 150 == 0 and group_battle and group_battle.window_open:
			for u in group_battle.units:
				u["hp"] = 900.0; u["maxhp"] = 900.0; u["stam"] = 100.0
			group_battle.queue_player("quick")
			group_battle.queue_player("defend")
			group_battle.queue_player("heavy")
			group_battle.units[1]["queue"] = [{"act": "quick", "target": 0},
				{"act": "defend", "target": 0}, {"act": "heavy", "target": 0}]
			group_battle.execute_window()
	if ext_demo_frame == 720 and battle_active:
		_leave_battle(); battle_test_mode = true
		_start_group_battle("encounter", "", false, BT_ARENA_X, 0.0, "street", ["ruinraider"])
	if ext_demo_frame == 1260 and battle_active:
		_leave_battle(); battle_test_mode = true
		_start_group_battle("encounter", "", false, BT_ARENA_X, 0.0, "street", ["ruinforeman"])
	if ext_demo_frame >= 30 and ext_demo_frame % 3 == 0:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/npc6_%04d.png" % (ext_demo_frame / 3))
	_set_state(t_now + delta)
	_ext_tick(delta)
	if ext_demo_frame > 1800:
		print("NPC6DEMO DONE stats=", group_battle.stats if group_battle else {})
		get_tree().quit()

func _run_extdemo(delta: float) -> void:
	# 扩展验收录像: 电视三时段->街头NPC->废楼进入上楼搜刮撤离
	ext_demo_frame += 1
	if ext_demo_frame == 1:
		story_dead = true; p14_stage = 5; battle_done = true; opening = false
		hero_level = 3; hero_x = APT_X + 8.2; indoor_factor = 1.0
		p14_clock = _ext_day() * 1440 + 8 * 60
		_ext_watch_tv()
	if ext_demo_frame == 150:
		exam_active = false
		p14_clock = _ext_day() * 1440 + 14 * 60
		_ext_watch_tv()
	if ext_demo_frame == 300:
		exam_active = false
		p14_clock = _ext_day() * 1440 + 23 * 60 + 30
		_ext_watch_tv()
	if ext_demo_frame == 450:
		exam_active = false; dlg_panel.visible = false
		hero_level = 0; hero_x = 25.5; indoor_factor = 0.0
		_apply_level_visibility()
	if ext_demo_frame == 510:
		_ext_enter_ruin()
	if ext_demo_frame == 570:
		hero_x = RUIN_X + 12.0
	if ext_demo_frame == 660:
		_ruin_loot(2)
	if ext_demo_frame == 750:
		exam_active = false
		ruin_floor = 2; hero_x = RUIN_X + 14.0
		hero_floor = float(RUIN_FLOOR_Y[2]); cam_floor = hero_floor
	if ext_demo_frame == 840:
		ruin_floor = 3; hero_x = RUIN_X + 13.0
		hero_floor = float(RUIN_FLOOR_Y[3]); cam_floor = hero_floor
	if ext_demo_frame == 930:
		ruin_floor = 0; hero_x = RUIN_X + 20.0
		hero_floor = float(RUIN_FLOOR_Y[0]); cam_floor = hero_floor
	if ext_demo_frame == 1020:
		_ext_exit_ruin(26.8)
	if ext_demo_frame >= 30 and ext_demo_frame % 3 == 0:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/ext_%04d.png" % (ext_demo_frame / 3))
	_set_state(t_now + delta)
	_ext_tick(delta)
	if ext_demo_frame > 1080:
		print("EXTDEMO DONE budget=", _ext()["ruin_budget"])
		get_tree().quit()


var ruindemo_targets: Array = []
func _run_ruindemo(delta: float) -> void:
	# 真实连续行走录像: 正门进->西梯下B1->暗门解锁出后巷->外部入口再进
	# ->西梯上1F->东梯上2F->西梯上3F->逐层下->正门出。全程点选两段式+
	# 导航走近+逐级走梯, 无传送/改楼层冒充。
	ruindemo_frame += 1
	if ruindemo_frame == 1:
		story_dead = true; p14_stage = 5; battle_done = true; opening = false
		hero_level = 0; hero_x = 25.5; indoor_factor = 0.0
		p14_clock = _ext_day() * 1440 + 20 * 60
		_ext()["ruin_shortcut"] = false
		_ruin_ensure_day()
		_apply_level_visibility()
		ruindemo_targets = ["ext_ruin_in", "ext_ruin_stair_0_down",
			"ext_ruin_shortcut", "ext_ruin_shortcut", "ext_ruin_alley_in",
			"ext_ruin_stair_0_up", "ext_ruin_stair_1_up", "ext_ruin_stair_2_up",
			"ext_ruin_stair_2_down", "ext_ruin_stair_1_down", "ext_ruin_exit"]
		ruindemo_step = 0
		ruindemo_wait = 0
	hero_running = true
	if exam_active:
		exam_active = false
	if dlg_panel and ruindemo_frame % 90 == 0:
		dlg_panel.visible = false
	if ruindemo_step < ruindemo_targets.size():
		var tid := String(ruindemo_targets[ruindemo_step])
		var cd := _find_dot(tid)
		if cd.is_empty():
			print("RUINDEMO FAIL missing dot ", tid)
			get_tree().quit()
			return
		if int(cd["level"]) == hero_level and _dot_floor_ok(cd):
			if armed_dot == tid and not nav_has and not ruin_stair_active:
				_click_dot(tid)
				ruindemo_step += 1
				ruindemo_wait = 0
			elif pending_dot != tid and not nav_has and not ruin_stair_active:
				_click_dot(tid)
		ruindemo_wait += 1
		if ruindemo_wait > 2400:
			print("RUINDEMO FAIL timeout step ", ruindemo_step, " ", tid,
				" level=", hero_level, " floor=", ruin_floor, " x=", hero_x)
			get_tree().quit()
			return
	_nav_step(delta)
	hero_floor = _floor_y()
	cam_floor = lerpf(cam_floor, hero_floor, minf(delta * 3.0, 1.0))
	if ruindemo_frame >= 20 and ruindemo_frame % 3 == 0:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/ruin_%04d.png" % (ruindemo_frame / 3))
	_set_state(t_now + delta)
	_ext_tick(delta)
	if ruindemo_step >= ruindemo_targets.size() and hero_level == 0 \
			and ruindemo_frame > 120:
		print("RUINDEMO DONE frames=", ruindemo_frame,
			" shortcut=", _ext()["ruin_shortcut"])
		get_tree().quit()

# ================= 轻量家具摆放编辑(Hao 2026-12-25) =================
# 开发者开关F9/--furnedit进入真实室内编辑; 草稿JSON重开保留, 确认才应用
# 正式(user://furn_applied.json启动加载), 可恢复默认。不改墙/拓扑/剧情/
# 战斗/存档。先酒吧+主角家, 通过后复用其余室内。
func _furn_editor_toggle(on: bool) -> void:
	if on and furn_editor == null:
		if bar_fp_dyn.is_empty():
			bar_fp_dyn = BAR_FOOTPRINTS.duplicate(true)
		furn_editor = preload("res://scripts/furn_editor.gd").new()
		add_child(furn_editor)
		furn_editor.setup(self)
		furn_editor.load_draft()
	elif not on and furn_editor:
		furn_editor.queue_free()
		furn_editor = null
		furn_top_view = false

func _furn_sync_item(rec: Dictionary, delta: Vector3) -> void:
	# 移动同步碰撞/交互点/站位/坐姿锚点
	var id := String(rec["id"])
	furn_anchor_delta[id] = furn_anchor_delta.get(id, Vector3.ZERO) + delta
	var node: Node3D = rec["node"]
	if String(rec["room"]) == "公寓":
		for d in apt_dots:
			var refs: Array = d.get("refs", [])
			if node in refs:
				d["stand"] = float(d["stand"]) + delta.x
				var r: Vector4 = d["rect"]
				r.x += delta.x
				d["rect"] = r
				d["z"] = float(d["z"]) + delta.z
				d["pos"] = (d["pos"] as Vector3) + delta
	else:
		if bar_fp_dyn.is_empty():
			bar_fp_dyn = BAR_FOOTPRINTS.duplicate(true)
		var keys := ["table_set", "booth_set", "coffee_counter",
			"register_counter", "pastry_counter", "bottle_wall",
			"drinks_fridge", "sink_counter", "pedal_bin", "menu_board"]
		var bare := id.trim_prefix("bar_")
		var idx := keys.find(bare)
		if idx >= 0 and idx < bar_fp_dyn.size():
			var f: Array = bar_fp_dyn[idx]
			f[0] = float(f[0]) + delta.x
			f[1] = float(f[1]) - delta.z  # 图纸z与Godot z反向
			bar_fp_dyn[idx] = f
		for cd in click_dots:
			if String(cd["id"]).begins_with("bar_"):
				pass  # 站位由碰撞footprint与导航决定, 点位保留原交互入口

func _furn_node(id: String) -> Node3D:
	if id.begins_with("apt_"):
		var k := id.trim_prefix("apt_")
		if k == "chair_e":
			return apt_chair_e
		if k == "chair_w":
			return apt_chair_w
		return apt_furn_refs.get(k)
	if id.begins_with("bar_"):
		return bar_furn_refs.get(id.trim_prefix("bar_"))
	return null

func _furn_anchor(id: String, local := Vector3.ZERO) -> Vector3:
	# 功能家具局部锚点: 互动/站位/坐姿/朝向随世界变换, 不读固定坐标
	var n := _furn_node(id)
	if n == null:
		return Vector3.ZERO
	return n.to_global(local)

func _dine_seat_west() -> Vector3:
	# Hao坐姿锚点(桌横放两端坐): 西椅footprint x[4.02,4.42]z[-0.32,0.08]
	# hero-eat2帧臀心在hero_x西0.26m => hero_x=椅原点+0.05, 臀心落椅面中心4.22
	# 背缘贴椅背西缘, 膝盖东伸入桌西端下。
	# z在椅靠镜头侧前沿外+0.02=0.10: 人物平面在椅z中心时
	# 椅面前半截挡在身体前, 看起来人站在椅后、椅子是空的(Hao判图)。
	if apt_chair_w:
		return apt_chair_w.position + Vector3(0.05, 0, 0.02)
	return Vector3(APT_X + 4.47, 0, 0.10)

func _dine_seat_east() -> Vector3:
	# 映月帧臀部在woman_x东0.09m, 东椅x[6.42,6.82]z[-0.32,0.08], woman_x=原点+0.10臀心6.61落椅面中心
	# 膝盖西伸入桌东端下; z同西椅靠镜头侧前沿外0.10, 身体压住椅面
	if apt_chair_e:
		return apt_chair_e.position + Vector3(0.10, 0, 0.42)
	return Vector3(APT_X + 6.52, 0, 0.10)

func _furn_load_applied() -> void:
	if not FileAccess.file_exists("user://furn_applied.json"):
		return
	_furn_editor_toggle(true)
	furn_editor.restore(FileAccess.get_file_as_string("user://furn_applied.json"))
	_furn_editor_toggle(false)

func _furn_find(ed: CanvasLayer, id: String) -> int:
	for i in ed.items.size():
		if String(ed.items[i]["id"]) == id:
			return i
	return -1

func _run_furntest() -> void:
	story_dead = true; p14_stage = 5; opening = false
	hero_level = 3; indoor_factor = 1.0
	_apply_level_visibility()
	_furn_editor_toggle(true)
	var ed := furn_editor
	var fails := 0
	# 公寓: 移沙发+餐桌, 交互点站位同步
	var sofa_i := _furn_find(ed, "apt_sofa")
	var sofa_dot_before := 0.0
	for d in apt_dots:
		if apt_furn_refs["sofa"] in (d.get("refs", []) as Array):
			sofa_dot_before = float(d["stand"])
	ed._select(sofa_i)
	var sofa_pos: Vector3 = (ed.items[sofa_i]["node"] as Node3D).position
	ed.move_sel_to(sofa_pos + Vector3(-0.45, 0, 0.30))
	var sofa_dot_after := 0.0
	for d in apt_dots:
		if apt_furn_refs["sofa"] in (d.get("refs", []) as Array):
			sofa_dot_after = float(d["stand"])
	if absf((sofa_dot_after - sofa_dot_before) + 0.45) > 0.01:
		fails += 1; print("FAIL furn sofa dot sync")
	var table_i := _furn_find(ed, "apt_table_dine")
	ed._select(table_i)
	var dine_keep: Vector3 = (ed.items[table_i]["node"] as Node3D).position
	ed.move_sel_to(dine_keep + Vector3(0.25, 0, 0.15))
	if (ed.items[table_i]["node"] as Node3D).position != dine_keep:
		fails += 1; print("FAIL furn story table locked in main test")
	# 酒吧: 移柜台, 碰撞footprint同步
	hero_level = 5
	_apply_level_visibility()
	var counter_i := _furn_find(ed, "bar_coffee_counter")
	ed._select(counter_i)
	var fp_before := float(bar_fp_dyn[2][0])
	ed.move_sel_to((ed.items[counter_i]["node"] as Node3D).position + Vector3(0.40, 0, 0))
	if absf(float(bar_fp_dyn[2][0]) - fp_before - 0.40) > 0.01:
		fails += 1; print("FAIL furn bar footprint sync")
	if not _bar_blocked(float(bar_fp_dyn[2][0]), float(bar_fp_dyn[2][1])):
		fails += 1; print("FAIL furn bar collision at new pos")
	# 复制/添加/撤销/重做
	ed.duplicate_sel()
	var n_items: int = ed.items.size()
	ed.undo()
	ed.redo()
	ed.add_furniture("chair")
	if ed.items.size() != n_items + 1:
		fails += 1; print("FAIL furn add/undo/redo")
	# 草稿保存->恢复默认->重开草稿保留->确认应用
	if not ed.save_draft():
		fails += 1; print("FAIL furn save draft")
	var saved_sofa_x: float = (ed.items[sofa_i]["node"] as Node3D).position.x
	ed.reset_default()
	if absf((ed.items[sofa_i]["node"] as Node3D).position.x - saved_sofa_x) < 0.01:
		fails += 1; print("FAIL furn reset default")
	if not ed.load_draft():
		fails += 1; print("FAIL furn load draft")
	if absf((ed.items[sofa_i]["node"] as Node3D).position.x - saved_sofa_x) > 0.01:
		fails += 1; print("FAIL furn draft reopen retain")
	if not ed.apply_formal():
		fails += 1; print("FAIL furn apply formal conflict=", ed.validate())
	_furn_editor_toggle(false)
	# 恢复游戏: 人物走到沙发新站位执行原交互(导航目标=同步后stand)
	hero_level = 3; indoor_factor = 1.0
	hero_x = APT_X + 4.0
	_apply_level_visibility()
	var stand := 0.0
	for d in apt_dots:
		if apt_furn_refs["sofa"] in (d.get("refs", []) as Array):
			stand = float(d["stand"])
	_nav_to(stand)
	for i in 240:
		_nav_step(0.05)
	if absf(hero_x - stand) > 0.35:
		fails += 1; print("FAIL furn hero walk to new sofa stand ", hero_x, " vs ", stand)
	# 安全: 剧情餐桌锁定禁移删; 功能家具旋转后锚点随变换; 冲突禁应用
	_furn_editor_toggle(true)
	var ed2 := furn_editor
	var dine_i := _furn_find(ed2, "apt_table_dine")
	ed2._select(dine_i)
	var dine_pos: Vector3 = (ed2.items[dine_i]["node"] as Node3D).position
	ed2.move_sel_to(dine_pos + Vector3(1, 0, 0))
	if (ed2.items[dine_i]["node"] as Node3D).position != dine_pos:
		fails += 1; print("FAIL furn story locked move")
	ed2.delete_sel()
	if not (ed2.items[dine_i]["node"] as Node3D).visible:
		fails += 1; print("FAIL furn story locked delete")
	var sofa2_i := _furn_find(ed2, "apt_sofa")
	ed2._select(sofa2_i)
	(ed2.items[sofa2_i]["node"] as Node3D).rotation.y += PI / 2.0
	var anch := _furn_anchor("apt_sofa", Vector3(0, 0, 0.5))
	var sofa_node: Node3D = ed2.items[sofa2_i]["node"]
	if absf(anch.z - sofa_node.position.z) < 0.1:
		fails += 1; print("FAIL furn anchor rotation follow anch=", anch, " sofa=", sofa_node.position, " rot=", sofa_node.rotation.y)
	(ed2.items[sofa2_i]["node"] as Node3D).rotation.y -= PI / 2.0
	# 椅子(装饰副本)移到另一侧: 点位随家具, 原位置无隐形交互
	ed2.add_furniture("chair")
	var chair_i: int = ed2.items.size() - 1
	var chair_node: Node3D = ed2.items[chair_i]["node"]
	var chair_old := chair_node.position
	ed2.move_sel_to(chair_old + Vector3(-1.6, 0, 0.2))
	if chair_node.position.x > chair_old.x - 1.5:
		fails += 1; print("FAIL furn chair move other side")
	# 冲突: 沙发堵通行带禁应用正式
	ed2._select(sofa2_i)
	var sofa_keep: Vector3 = sofa_node.position
	ed2.move_sel_to(Vector3(sofa_keep.x, sofa_keep.y, 1.40))
	if ed2.apply_formal():
		fails += 1; print("FAIL furn conflict apply blocked")
	ed2.move_sel_to(sofa_keep)
	_furn_editor_toggle(false)
	# 清理测试应用/草稿, 不污染正式布局
	DirAccess.remove_absolute("user://furn_applied.json")
	DirAccess.remove_absolute("user://furn_draft.json")
	print("FURNTEST ", "PASS" if fails == 0 else "FAIL %d" % fails,
		" items=", ed.items.size() if ed else 0)
	get_tree().quit()

func _run_furndemo(delta: float) -> void:
	furndemo_frame += 1
	var f := furndemo_frame
	if f == 1:
		story_dead = true; p14_stage = 5; opening = false
		hero_level = 3; indoor_factor = 1.0; hero_x = APT_X + 6.0
		if dlg_panel: dlg_panel.visible = false
		exam_active = false
		_apply_level_visibility()
		_furn_editor_toggle(true)
	if furn_editor:
		var ed := furn_editor
		if f == 25:
			ed._select(_furn_find(ed, "apt_sofa"))
		if f > 25 and f <= 70:
			var n: Node3D = ed.items[ed.sel]["node"]
			ed.move_sel_to(n.position + Vector3(-0.012, 0, 0.008), f == 26)
		if f == 85:
			ed._select(_furn_find(ed, "apt_table_dine"))
		if f > 85 and f <= 120:
			var n2: Node3D = ed.items[ed.sel]["node"]
			ed.move_sel_to(n2.position + Vector3(0.008, 0, 0.006), f == 86)
		if f == 135:
			ed.toggle_top()
		if f == 175:
			ed.toggle_top()
			hero_level = 5; hero_x = BAR_X + 4.6; hero_bar_z = 1.0
			_apply_level_visibility()
			ed._select(_furn_find(ed, "bar_coffee_counter"))
		if f > 175 and f <= 220:
			var n3: Node3D = ed.items[ed.sel]["node"]
			ed.move_sel_to(n3.position + Vector3(0.012, 0, 0), f == 176)
		if f == 235:
			ed.save_draft()
			ed.apply_formal()
			_furn_editor_toggle(false)
			hero_level = 3; indoor_factor = 1.0; hero_x = APT_X + 4.2
			_apply_level_visibility()
			for d in apt_dots:
				if apt_furn_refs["sofa"] in (d.get("refs", []) as Array):
					_nav_to(float(d["stand"]))
	if f > 235:
		_nav_step(delta)
	if f >= 15 and f % 3 == 0:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/furn_%04d.png" % (f / 3))
	if f in [60, 110, 160, 210, 300]:
		var names := {60: "furn-apt-sofa", 110: "furn-apt-table",
			160: "furn-topview", 210: "furn-bar-counter", 300: "furn-walk-sofa"}
		get_viewport().get_texture().get_image().save_png(
			"res://" + String(names[f]) + ".png")
	_set_state(t_now + delta)
	if f > 330:
		DirAccess.remove_absolute("user://furn_applied.json")
		DirAccess.remove_absolute("user://furn_draft.json")
		print("FURNDEMO DONE hero_x=", hero_x)
		get_tree().quit()

# ================= 街区动态闲聊与传闻(Hao 2026-12-25) =================
# 保留室内客人气泡/主线对白气泡; 新增街道自主闲聊+四店独立话题库。
# 规则: 距HAO 5m内显示/头顶贴合随人移动/半透明深灰底暖白小字;
# 一屏最多2组, 每句2.5-4s轮流, 全局间隔8-15s, 单NPC冷却45s, 近期不重复;
# 按时间天气场所任务进度关系筛选; 战斗剧情菜单重要对白暂停且不补发;
# 普通/传闻/真实后续三类, 传闻可误传不当事实, 关键证词首次靠近记录不重复奖励。
var chatter_topics: Array = []
var chatter_groups: Array = []
var chatter_bubbles: Array = []
var chatter_next := 6.0
var chatter_cooldown: Dictionary = {}
var chatter_recent: Array = []
var chatter_rng := RandomNumberGenerator.new()
var chatter_demo_frame := 0

func _chatter_parse() -> void:
	if not chatter_topics.is_empty():
		return
	chatter_rng.seed = 20261225
	var data = preload("res://scripts/chatter_data.gd").new()
	for raw in data.TOPICS:
		var parts := String(raw).split(";")
		var lines: Array = []
		for lr in String(parts[5]).split("~"):
			var seg := String(lr).split(":")
			# 单语言显示(Hao 2026-12-25): 意语只显示意语, 不带中文释义行
			var txt := String(seg[2]).split("|")[0]
			lines.append({"who": int(seg[0]), "lang": String(seg[1]),
				"text": txt})
		chatter_topics.append({"id": String(parts[0]), "place": String(parts[1]),
			"kind": String(parts[2]), "cond": String(parts[3]),
			"personas": String(parts[4]).split(","), "lines": lines})

func _chatter_build() -> void:
	_chatter_parse()
	for i in 2:
		var root := Node3D.new()
		root.name = "ChatterBubble%d" % i
		add_child(root)
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(0.10, 0.11, 0.13, 0.55)  # 无外框: 仅半透明深灰底, 尺寸按文字收紧
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 例外: UI气泡非模型
		bm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		bm.no_depth_test = false
		bm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		bm.render_priority = 14
		var bg := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.6, 0.42)
		qm.material = bm
		bg.mesh = qm
		bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bg.position = Vector3(0, 0, 0.01)
		root.add_child(bg)
		var lab := Label3D.new()
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.no_depth_test = true  # UI气泡例外: 不被底框/货架深度裁切
		lab.render_priority = 15
		lab.pixel_size = 0.0068
		lab.font_size = 48
		lab.width = 360.0  # 长句换行上限(约2.45m), 不再横贯画面
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.font = load("res://assets/fonts/noto_sc_subset.ttf")
		lab.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		lab.modulate = Color(0.96, 0.93, 0.86, 0.95)
		lab.outline_size = 0
		lab.outline_modulate = Color(0.05, 0.05, 0.06, 0.8)
		lab.position = Vector3(0, 0.05, 0.02)
		root.add_child(lab)
		root.visible = false
		chatter_bubbles.append({"root": root, "bg": bg, "label": lab})

func _chatter_cond_ok(cond: String) -> bool:
	var hour := fmod(float(p14_clock), 1440.0) / 60.0
	match cond:
		"": return true
		"rain": return wx_rain_f > 0.35
		"clear": return wx_rain_f <= 0.35
		"night": return hour >= 21.0 or hour < 5.0
		"morning": return hour >= 5.0 and hour < 11.0
		"evening": return hour >= 17.0 and hour < 21.0
		"news_seen": return not (_ext()["news_seen"] as Dictionary).is_empty()
		"office_evidence": return office_evidence_count() >= 1
		"ruin_shortcut": return bool(_ext().get("ruin_shortcut", false))
		_:
			if cond.ends_with("_done"):
				var qid := cond.trim_suffix("_done")
				var st: Dictionary = _ext()["news_state"].get(qid, {})
				return bool(st.get("done", false))
			return false
	return false

func _chatter_place() -> String:
	match hero_level:
		0: return "street"
		5: return "bar"
		6: return "clinic"
		8: return "grocery"
		9: return "repair"
	return ""

func _chatter_paused() -> bool:
	if battle_active or opening or exam_active or act_kind != "":
		return true
	if dlg_panel and dlg_panel.visible:
		return true
	if shop_panel and shop_panel.visible:
		return true
	if char_panel and char_panel.visible:
		return true
	if bag_panel and bag_panel.visible:
		return true
	if _chatter_place() == "":
		return true
	return false

func _chatter_guest_bubble_active() -> bool:
	# 室内客人原气泡发言时不新刷闲聊(不取消已在说的组)
	if hero_level not in [5, 6, 8, 9]:
		return false
	for g in [bar_guests, clinic_guests, ali_guests, rep_guests]:
		if g and float(g.get("bubble_left")) > 0.0:
			return true
	return false

func _chatter_candidates() -> Array:
	var out: Array = []
	var place := _chatter_place()
	if place == "street":
		for i in life_agents.size():
			var a: Dictionary = life_agents[i]
			var spr := a["spr"] as Sprite3D
			if not spr.visible or float(a.get("wait", 0.0)) > 0.0:
				continue
			out.append({"key": "life%d" % i, "spr": spr,
				"kind": String(a.get("kind", "man")),
				"paused": String(a["state"]) == "pause"})
			if String(a["state"]) == "pause" and float(a["tx"]) in [-21.3, -6.3, 8.3, 11.0, 20.6]:
				out.append({"key": "life%d" % i, "spr": spr,
					"kind": "clerk", "paused": true})
		for i in npcs.size():
			var n: Dictionary = npcs[i]
			var spr2 := n["spr"] as Sprite3D
			if spr2.visible:
				out.append({"key": "npc%d" % i, "spr": spr2,
					"kind": String(n.get("kind", "man")), "paused": false})
		for n2 in ext_npcs:
			var spr3 := n2["spr"] as Sprite3D
			if spr3.visible:
				out.append({"key": "ext_" + String(n2["id"]), "spr": spr3,
					"kind": String(n2["id"]), "paused": true})
	elif place in ["bar", "clinic", "grocery", "repair"]:
		var guests_node: Node3D = {"bar": bar_guests, "clinic": clinic_guests,
			"grocery": ali_guests, "repair": rep_guests}[place]
		var clerk_spr: Sprite3D = {"bar": may_spr, "clinic": doctor_spr,
			"grocery": lin_spr, "repair": zhou_spr}[place]
		if clerk_spr and clerk_spr.visible:
			out.append({"key": "clerk_" + place, "spr": clerk_spr,
				"kind": "clerk", "paused": true})
		if guests_node:
			for gi in guests_node.guests.size():
				var g: Dictionary = guests_node.guests[gi]
				var gspr := g["spr"] as Sprite3D
				if gspr.visible:
					out.append({"key": place + "_guest%d" % gi, "spr": gspr,
						"kind": "guest", "paused": true})
					out.append({"key": place + "_guest%d" % gi, "spr": gspr,
						"kind": String(g["kind"]).trim_prefix("amb_"),
						"paused": true})
	return out

func _chatter_eligible(place: String) -> Array:
	_chatter_parse()
	var out: Array = []
	for tp in chatter_topics:
		var tp_place := String(tp["place"])
		var place_ok := tp_place == place or (place == "street" and tp_place == "stall")
		if not place_ok:
			continue
		if not _chatter_cond_ok(String(tp["cond"])):
			continue
		if String(tp["id"]) in chatter_recent:
			continue
		out.append(tp)
	return out

func _chatter_persona_ok(want: String, cand: Dictionary) -> bool:
	return want == "any" or want == String(cand["kind"]) or \
		(want == "guest" and String(cand["kind"]) in ["man", "woman", "old", "teen", "guest"])

func _chatter_try_spawn() -> bool:
	var place := _chatter_place()
	var cands := _chatter_candidates()
	var topics := _chatter_eligible(place)
	if cands.is_empty() or topics.is_empty():
		return false
	# 两人相遇/驻足优先: 距离0.8-3.5m, 两人都在HAO 5m内, 冷却已过
	var pairs: Array = []
	for i in cands.size():
		for j in range(i + 1, cands.size()):
			var a: Dictionary = cands[i]
			var b: Dictionary = cands[j]
			if String(a["key"]) == String(b["key"]):
				continue
			var ax := (a["spr"] as Sprite3D).position.x
			var bx := (b["spr"] as Sprite3D).position.x
			if absf(ax - bx) < 0.8 or absf(ax - bx) > 3.5:
				continue
			if absf(ax - hero_x) > 5.0 or absf(bx - hero_x) > 5.0:
				continue
			if float(chatter_cooldown.get(String(a["key"]), 0.0)) > 0.0:
				continue
			if float(chatter_cooldown.get(String(b["key"]), 0.0)) > 0.0:
				continue
			pairs.append([a, b])
	pairs.shuffle()
	for pr in pairs:
		var a2: Dictionary = pr[0]
		var b2: Dictionary = pr[1]
		var matching: Array = []
		for tp in topics:
			var ps: Array = tp["personas"]
			if (_chatter_persona_ok(String(ps[0]), a2)
					and _chatter_persona_ok(String(ps[1]), b2)) or \
					(_chatter_persona_ok(String(ps[0]), b2)
					and _chatter_persona_ok(String(ps[1]), a2)):
				matching.append(tp)
		if matching.is_empty():
			continue
		var topic: Dictionary = matching[chatter_rng.randi() % matching.size()]
		var ps2: Array = topic["personas"]
		var speakers := [a2, b2]
		if not (_chatter_persona_ok(String(ps2[0]), a2)
				and _chatter_persona_ok(String(ps2[1]), b2)):
			speakers = [b2, a2]
		_chatter_start(topic, speakers)
		return true
	# 单人嘀咕: 驻足者低概率自言自语一句
	if chatter_rng.randf() < 0.35:
		for cand in cands:
			if not bool(cand["paused"]):
				continue
			var cx := (cand["spr"] as Sprite3D).position.x
			if absf(cx - hero_x) > 5.0:
				continue
			if float(chatter_cooldown.get(String(cand["key"]), 0.0)) > 0.0:
				continue
			for tp2 in topics:
				if _chatter_persona_ok(String(tp2["personas"][0]), cand):
					_chatter_start(tp2, [cand, cand], true)
					return true
	return false

func _chatter_start(topic: Dictionary, speakers: Array, mutter := false) -> void:
	var lines: Array = (topic["lines"] as Array).duplicate()
	if mutter:
		lines = [lines[0]]
	var grp := {"topic": topic, "lines": lines, "idx": 0, "t": 0.0,
		"dur": 0.0, "speakers": speakers, "place": _chatter_place()}
	chatter_groups.append(grp)
	chatter_recent.append(String(topic["id"]))
	while chatter_recent.size() > 24:
		chatter_recent.pop_front()
	for sp in speakers:
		chatter_cooldown[String(sp.get("key", sp.get("kind", "?")))] = 45.0
	_chatter_show_line(grp)

func _chatter_show_line(grp: Dictionary) -> void:
	var line: Dictionary = grp["lines"][int(grp["idx"])]
	grp["t"] = 0.0
	grp["dur"] = clampf(1.6 + float(String(line["text"]).length()) * 0.09, 2.5, 4.0)
	# 关键证词/传闻首次靠近记录, 重复不重复奖励(本系统不发奖励)
	var topic: Dictionary = grp["topic"]
	if String(topic["kind"]) in ["rumor", "followup"]:
		var seen: Dictionary = _ext()["chatter_seen"]
		if not seen.has(String(topic["id"])):
			seen[String(topic["id"])] = _ext_day()
			_ext()["chatter_seen"] = seen

func _chatter_force(topic_id: String, speakers: Array) -> bool:
	_chatter_parse()
	for tp in chatter_topics:
		if String(tp["id"]) == topic_id:
			chatter_groups.clear()
			_chatter_start(tp, speakers)
			return true
	return false

func _chatter_tick(delta: float) -> void:
	if chatter_bubbles.is_empty():
		return
	for k in chatter_cooldown.keys():
		chatter_cooldown[k] = maxf(float(chatter_cooldown[k]) - delta, 0.0)
	if _chatter_paused():
		# 战斗/剧情/菜单/重要对白暂停: 取消当前组, 恢复后重新计时不集中补发
		if not chatter_groups.is_empty():
			chatter_groups.clear()
			chatter_next = chatter_rng.randf_range(8.0, 15.0)
		for bb in chatter_bubbles:
			(bb["root"] as Node3D).visible = false
		return
	chatter_next -= delta
	if chatter_next <= 0.0 and chatter_groups.size() < 2 \
			and not _chatter_guest_bubble_active():
		if _chatter_try_spawn():
			chatter_next = chatter_rng.randf_range(8.0, 15.0)
		else:
			chatter_next = 2.0  # 无合适相遇时短重试, 不强行刷
	for gi in range(chatter_groups.size() - 1, -1, -1):
		var grp: Dictionary = chatter_groups[gi]
		grp["t"] = float(grp["t"]) + delta
		if float(grp["t"]) >= float(grp["dur"]):
			grp["idx"] = int(grp["idx"]) + 1
			if int(grp["idx"]) >= (grp["lines"] as Array).size():
				chatter_groups.remove_at(gi)
				continue
			_chatter_show_line(grp)
	# 气泡渲染: 头顶贴合随人移动, 距HAO>5.5m隐藏
	for bi in chatter_bubbles.size():
		var bb2: Dictionary = chatter_bubbles[bi]
		var root := bb2["root"] as Node3D
		if bi >= chatter_groups.size():
			root.visible = false
			continue
		var grp2: Dictionary = chatter_groups[bi]
		var line2: Dictionary = grp2["lines"][int(grp2["idx"])]
		var speaker: Dictionary = grp2["speakers"][int(line2["who"])]
		var spr := speaker["spr"] as Sprite3D
		if not is_instance_valid(spr) or not spr.visible:
			root.visible = false
			continue
		var dist := absf(spr.position.x - hero_x)
		root.visible = dist <= 5.5
		if not root.visible:
			continue
		root.position = spr.position + Vector3(0, 1.28, 0.10)
		var lab := bb2["label"] as Label3D
		if lab.text != String(line2["text"]):
			lab.text = String(line2["text"])  # 只在换句时写, 每帧写会重建字形网格致裁切
		# 底框按实际文字收紧(无外框), 长句换行后按行数定高; 单语言无释义行
		var fnt := lab.font
		var tw := fnt.get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lab.font_size).x * lab.pixel_size if fnt else 1.0
		var w := clampf(minf(tw, 2.45) + 0.18, 0.55, 2.63)
		var lines_n := maxi(1, int(ceil(tw / 2.45)))
		var h := 0.16 + float(lines_n) * 0.30
		lab.position.y = h * 0.5 - 0.16 - float(lines_n - 1) * 0.15
		((bb2["bg"] as MeshInstance3D).mesh as QuadMesh).size = Vector2(w, h)
		# 靠画面边缘钳制: 投影算像素半宽, 平移根节点不超屏
		if cam:
			var vp := get_viewport().get_visible_rect().size
			var c := cam.unproject_position(root.position)
			var cx := cam.unproject_position(root.position + Vector3(1, 0, 0))
			var px_per_m := maxf(absf(cx.x - c.x), 1.0)
			var half_px := w * 0.5 * px_per_m + 6.0
			var clamped_x := clampf(c.x, half_px, maxf(vp.x - half_px, half_px))
			root.position.x += (clamped_x - c.x) / px_per_m
			var c2 := cam.unproject_position(root.position)
			var cy := cam.unproject_position(root.position + Vector3(0, 1, 0))
			var py_per_m := maxf(absf(cy.y - c2.y), 1.0)
			var half_py := h * 0.5 * py_per_m + 6.0
			var clamped_y := clampf(c2.y, half_py, maxf(vp.y - half_py, half_py))
			root.position.y -= (clamped_y - c2.y) / py_per_m

func _run_chattertest() -> void:
	story_dead = true
	p14_stage = 5
	opening = false
	_chatter_parse()
	var fails := 0
	var counts := {"ambient": 0, "place": 0, "rumor": 0, "followup": 0}
	var lines_n := 0
	var it_n := 0
	var prof_n := 0
	var prof_words := ["他妈", "操", "狗日", "混蛋", "王八蛋", "屁", "该死",
		"cazzo", "merda", "porca", "stronzo", "vaffanculo", "che palle",
		"dannazione", "stronzate"]
	var persona_sets := {}
	for tp in chatter_topics:
		counts[String(tp["kind"])] = int(counts[String(tp["kind"])]) + 1
		persona_sets[String(tp["personas"][0]) + "," + String(tp["personas"][1])] = true
		for ln in tp["lines"]:
			lines_n += 1
			if String(ln["lang"]) == "it":
				it_n += 1
			if "|" in String(ln["text"]) or ln.has("gloss"):
				fails += 1; print("FAIL chatter gloss leak ", tp["id"])
			for pw in prof_words:
				if pw in String(ln["text"]):
					prof_n += 1
					break
	print("CHATTER topics=", chatter_topics.size(), " counts=", counts,
		" lines=", lines_n, " italian=", it_n, " profanity=", prof_n,
		" persona_sets=", persona_sets.size())
	if int(counts["ambient"]) < 60:
		fails += 1; print("FAIL chatter ambient <60")
	if int(counts["place"]) < 15:
		fails += 1; print("FAIL chatter place <15")
	if int(counts["followup"]) < 10:
		fails += 1; print("FAIL chatter followup <10")
	var it_ratio := float(it_n) / float(maxi(lines_n, 1))
	if it_ratio < 0.20 or it_ratio > 0.42:
		fails += 1; print("FAIL chatter italian ratio ", it_ratio)
	if float(prof_n) / float(maxi(lines_n, 1)) < 0.5:
		fails += 1; print("FAIL chatter profanity not majority")
	# 前置筛选: 只验证符合前置的台词会出现
	wx_rain_f = 0.0
	p14_clock = _ext_day() * 1440 + 14 * 60
	_ext()["news_state"].erase("news09")
	var elig := _chatter_eligible("street")
	for tp2 in elig:
		if String(tp2["cond"]) == "rain" or String(tp2["id"]) == "f01":
			fails += 1; print("FAIL chatter cond leak ", tp2["id"])
	wx_rain_f = 1.0
	var rain_found := false
	for tp3 in _chatter_eligible("street"):
		if String(tp3["id"]) == "w01":
			rain_found = true
	if not rain_found:
		fails += 1; print("FAIL chatter rain topic missing")
	wx_rain_f = 0.0
	_ext()["news_state"]["news09"] = {"stage": 3, "done": true, "branch": "a"}
	var f01_found := false
	for tp4 in _chatter_eligible("street"):
		if String(tp4["id"]) == "f01":
			f01_found = true
	if not f01_found:
		fails += 1; print("FAIL chatter followup after done missing")
	# 四店话题独立
	for place in ["bar", "clinic", "grocery", "repair"]:
		var pool := _chatter_eligible(place)
		if pool.size() < 3:
			fails += 1; print("FAIL chatter place pool ", place, pool.size())
		for tp5 in pool:
			if String(tp5["place"]) != place:
				fails += 1; print("FAIL chatter place leak ", place, tp5["id"])
	# 调度: 两人相遇触发/轮流/冷却/距离/暂停恢复
	hero_level = 0
	hero_x = 0.0
	indoor_factor = 0.0
	_apply_level_visibility()
	var a0: Dictionary = life_agents[0]
	var a1: Dictionary = life_agents[1]
	a0["x"] = -1.2; a0["state"] = "pause"; a0["pause_t"] = 999.0; a0["wait"] = 0.0
	a1["x"] = 0.9; a1["state"] = "pause"; a1["pause_t"] = 999.0; a1["wait"] = 0.0
	(a0["spr"] as Sprite3D).visible = true
	(a0["spr"] as Sprite3D).position.x = -1.2
	(a1["spr"] as Sprite3D).visible = true
	(a1["spr"] as Sprite3D).position.x = 0.9
	if dlg_panel: dlg_panel.visible = false
	exam_active = false
	chatter_groups.clear()
	chatter_cooldown.clear()
	chatter_recent.clear()
	chatter_next = 0.0
	_chatter_tick(0.016)
	if chatter_groups.is_empty():
		# 人物不匹配时单人嘀咕也算触发; 强制验证轮流逻辑
		var sp := [{"key": "life0", "spr": a0["spr"], "kind": "woman", "paused": true},
			{"key": "life1", "spr": a1["spr"], "kind": "man", "paused": true}]
		if not _chatter_force("s01", sp):
			fails += 1; print("FAIL chatter force")
	if chatter_groups.size() > 2:
		fails += 1; print("FAIL chatter max groups")
	var grp0: Dictionary = chatter_groups[0]
	if float(grp0["dur"]) < 2.5 or float(grp0["dur"]) > 4.0:
		fails += 1; print("FAIL chatter line dur ", grp0["dur"])
	chatter_next = 999.0
	_chatter_tick(float(grp0["dur"]) + 0.1)
	if not chatter_groups.is_empty() and int(chatter_groups[0]["idx"]) != 1:
		fails += 1; print("FAIL chatter turn taking")
	var any_cd := false
	for ck in chatter_cooldown:
		if float(chatter_cooldown[ck]) > 0.0:
			any_cd = true
	if not any_cd:
		fails += 1; print("FAIL chatter cooldown")
	# 距离>5.5隐藏
	hero_x = 30.0
	_chatter_tick(0.016)
	for bb in chatter_bubbles:
		if (bb["root"] as Node3D).visible:
			fails += 1; print("FAIL chatter distance hide")
	hero_x = 0.0
	# 战斗暂停+恢复不补发
	battle_active = true
	_chatter_tick(0.016)
	if not chatter_groups.is_empty():
		fails += 1; print("FAIL chatter battle pause")
	battle_active = false
	if chatter_next < 8.0:
		fails += 1; print("FAIL chatter resume burst ", chatter_next)
	# 证词首次记录/重复不重复
	_ext()["chatter_seen"].erase("u01")
	_ext()["news_seen"]["news01"] = _ext_day()
	var sp2 := [{"key": "life0", "spr": a0["spr"], "kind": "man", "paused": true},
		{"key": "life1", "spr": a1["spr"], "kind": "woman", "paused": true}]
	_chatter_force("u01", sp2)
	if not _ext()["chatter_seen"].has("u01"):
		fails += 1; print("FAIL chatter witness record")
	var seen_day := int(_ext()["chatter_seen"]["u01"])
	_chatter_force("u01", sp2)
	if int(_ext()["chatter_seen"]["u01"]) != seen_day:
		fails += 1; print("FAIL chatter witness repeat")
	print("CHATTERTEST ", "PASS" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit()

func _run_chatterdemo(delta: float) -> void:
	# 实机录像: 街道两人中文闲聊->意语单行->酒吧室内话题->战斗暂停
	delta = minf(delta, 0.05)
	chatter_demo_frame += 1
	exam_active = false
	if dlg_panel: dlg_panel.visible = false
	var f := chatter_demo_frame
	if f == 1:
		story_dead = true; p14_stage = 5; battle_done = true; opening = false
		hero_level = 0; hero_x = 0.0; indoor_factor = 0.0
		p14_clock = _ext_day() * 1440 + 20 * 60
		wx_rain_f = 0.0
		_apply_level_visibility()
	var a0: Dictionary = life_agents[0]
	var a1: Dictionary = life_agents[1]
	if f < 255:
		hero_level = 0; hero_x = 0.0
		a0["x"] = -1.3; a0["state"] = "pause"; a0["pause_t"] = 999.0; a0["wait"] = 0.0
		a1["x"] = 0.8; a1["state"] = "pause"; a1["pause_t"] = 999.0; a1["wait"] = 0.0
		(a0["spr"] as Sprite3D).visible = true
		(a1["spr"] as Sprite3D).visible = true
	if f == 20:
		_chatter_force("s01", [
			{"key": "life0", "spr": a0["spr"], "kind": "man", "paused": true},
			{"key": "life1", "spr": a1["spr"], "kind": "woman", "paused": true}])
	if f == 140:
		_chatter_force("s04", [
			{"key": "life0", "spr": a0["spr"], "kind": "woman", "paused": true},
			{"key": "life1", "spr": a1["spr"], "kind": "woman", "paused": true}])
	if f == 255:
		hero_level = 5; hero_x = BAR_X + 4.7; hero_bar_z = 0.95
		indoor_factor = 1.0
		if bar_guests:
			bar_guests.populate_instant()
		_apply_level_visibility()
	if f == 275 and bar_guests and bar_guests.guests.size() >= 2:
		var g0: Dictionary = bar_guests.guests[0]
		var g1: Dictionary = bar_guests.guests[1]
		hero_x = (g0["spr"] as Sprite3D).position.x + 1.5
		_chatter_force("b03", [
			{"key": "bar_guest0", "spr": g0["spr"], "kind": "guest", "paused": true},
			{"key": "bar_guest1", "spr": g1["spr"], "kind": "guest", "paused": true}])
	if f == 400:
		hero_level = 0; hero_x = 0.0; indoor_factor = 0.0
		_apply_level_visibility()
		battle_test_mode = true
		_chatter_force("s07", [
			{"key": "life0", "spr": a0["spr"], "kind": "man", "paused": true},
			{"key": "life1", "spr": a1["spr"], "kind": "man", "paused": true}])
		_start_group_battle("encounter", "", false, BT_ARENA_X, 0.0, "street",
			["ruinraider"])
	if f > 400 and battle_active:
		_update_battle(delta)
	_chatter_tick(delta)
	if f >= 20 and f % 3 == 0:
		DirAccess.make_dir_recursive_absolute("res://capture")
		get_viewport().get_texture().get_image().save_png(
			"res://capture/chat_%04d.png" % (f / 3))
	if f in [70, 190, 330, 520]:
		var names := {70: "chatter-street", 190: "chatter-italian",
			330: "chatter-bar", 520: "chatter-battle-pause"}
		get_viewport().get_texture().get_image().save_png(
			"res://%s.png" % names[f])
	_set_state(t_now + delta)
	_ext_tick(delta)
	if f > 560:
		print("CHATTERDEMO DONE groups=", chatter_groups.size(),
			" battle=", battle_active)
		get_tree().quit()
