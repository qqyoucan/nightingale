#!/usr/bin/env python3
# [护栏 Hao 2026-12-24] 人物帧大包已接入, 禁止旧生成器覆盖新素材。
# 确需回滚旧帧时用 assets-characters-v1/backup-old-assets/ 备份, 不要重跑本脚本;
# 实在要跑须显式 NIGHTINGALE_ALLOW_OLD_CHAR_GEN=1 并先备份 assets/。
import os as _os
if _os.environ.get("NIGHTINGALE_ALLOW_OLD_CHAR_GEN") != "1":
    raise SystemExit("已拦截: 旧人物生成器禁止覆盖人物帧大包素材 (见 docs/10_人物帧接入.md)")
"""P3 四动作全身骨骼动画: 横斩/重劈(命中·落空·被招架)/招架(双人同步)/侧闪。
骨骼: 骨盆-胸腔(倾斜+扭转)-头, 双手锁在太刀握柄上(武器跟手), 肘/膝两骨IK,
脚底落点在关键姿态间固定(迈步段才离地画弧), 外套/围巾带滞后摆动。
每动作>=5个轮廓差异关键姿态, 段间按节奏插值(预备慢/出刀加速/收招沉降)。
主角灵活(大幅扭转深余势) vs 清道夫沉重克制(低重心短步幅收势早), 姿态独立设计非换色。
输出: 分镜图 battle-p3-storyboard.png, 双人交锋 battle-p3-duel.gif(正常+慢动作, 无UI/刀光/粒子/数字),
      bt3-{hero,enemy}-{slash,heavy,heavyhit,heavymiss,heavyparried,parry,sidestep}-N.png 帧序列入 assets。"""
import math, os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, "assets")

HERO = dict(coat=(44,56,76), coat_d=(26,34,50), coat_l=(72,88,112), pants=(30,34,44), pants_d=(19,22,30),
    skin=(176,132,102), skin_d=(140,102,78), hair=(18,20,27), scarf=(56,128,235), scarf_d=(34,84,168),
    boot=(14,15,18), blade=(235,244,252), blade_d=(158,178,200), grip=(30,38,70), eye=(96,255,176),
    accent=(56,128,235), blade_len=82, bulk=1.0, thigh=43, shin=43, upper=30, fore=28, torso=46)
ENEMY = dict(coat=(56,59,64), coat_d=(34,36,40), coat_l=(88,94,102), pants=(38,40,44), pants_d=(24,25,29),
    skin=(158,126,100), skin_d=(120,94,72), hair=(34,34,36), scarf=(140,58,44), scarf_d=(96,40,32),
    boot=(16,16,17), blade=(214,226,238), blade_d=(138,154,174), grip=(22,22,24), eye=(255,70,52),
    accent=(214,102,46), blade_len=74, bulk=1.22, thigh=41, shin=41, upper=31, fore=29, torso=44)

# 姿态参数: px,py 骨盆; lean 躯干前倾deg; twist 躯干扭转(-1背对敌..1正对敌转满);
# gx,gy 握柄中心; ba 刀角deg(0指向敌方水平,90朝上,-90朝下,180指向身后);
# ff/fb 前/后脚落点; hf/hb 前/后脚跟抬起; sway 外套围巾滞后; head 头部朝向修正
def K(px,py,lean,twist,gx,gy,ba,ff,fb,hf=0,hb=0,sway=0,head=0):
    return dict(px=px,py=py,lean=lean,twist=twist,gx=gx,gy=gy,ba=ba,ff=ff,fb=fb,hf=hf,hb=hb,sway=sway,head=head)

# ---------------- 主角: 灵活, 大扭转, 深余势 ----------------
H_SLASH = [  # 横斩
 ("待机架势", K(0,86,8,0.1,26,104,38,(30,0),(-30,0))),
 ("转体预备", K(-8,80,-4,-1.0,-16,112,150,(28,0),(-34,0),hf=6,sway=4,head=14)),
 ("蹬地驱动", K(4,82,12,-0.2,16,112,118,(44,0),(-30,0),hb=8,sway=10)),
 ("刀刃掠过", K(18,84,20,0.9,44,102,4,(52,0),(-26,0),hb=14,sway=16)),
 ("余势过转", K(24,80,26,1.0,38,76,-52,(54,0),(-18,0),hb=10,sway=20,head=-6)),
 ("恢复架势", K(10,85,10,0.2,28,100,30,(38,0),(-24,0),sway=6)),
]
H_HEAVY = [  # 重劈 主干
 ("待机架势", K(0,86,8,0.1,26,104,38,(30,0),(-30,0))),
 ("沉重预备", K(-10,74,-8,-0.7,-6,128,118,(26,0),(-36,0),hf=8,sway=2,head=10)),
 ("蹬伸举刀", K(2,92,2,-0.3,16,140,84,(40,0),(-30,0),hb=10,sway=8)),
 ("下劈",     K(16,84,30,0.5,42,114,30,(54,0),(-24,0),hb=14,sway=14)),
 ("劈落下沉", K(22,72,42,0.7,52,72,-48,(56,0),(-20,0),hb=8,sway=18,head=-8)),
]
H_HEAVY_HIT = [  # 命中收招: 刀停在目标高度, 身体卸力后抽刀回架
 ("命中停刀", K(22,74,38,0.7,54,86,-26,(56,0),(-20,0),hb=8,sway=16)),
 ("卸力抽刀", K(14,80,22,0.4,40,92,-6,(50,0),(-24,0),sway=10)),
 ("恢复架势", K(4,86,9,0.15,27,103,34,(36,0),(-27,0),sway=4)),
]
H_HEAVY_MISS = [  # 落空: 劈到地面, 深蹲卸力, 拖刀起身(长后摇)
 ("劈空砸地", K(24,66,50,0.8,56,44,-72,(58,0),(-18,0),hb=6,sway=22,head=-14)),
 ("深蹲卸力", K(22,62,46,0.7,54,40,-80,(58,0),(-16,0),sway=18,head=-16)),
 ("拖刀起身", K(12,78,26,0.4,38,66,-40,(50,0),(-22,0),sway=8)),
 ("恢复架势", K(2,86,9,0.15,27,103,34,(36,0),(-27,0),sway=3)),
]
H_HEAVY_PARRIED = [  # 被招架: 刀被弹开上扬, 躯干后仰, 退步重整
 ("刀被弹开", K(14,84,6,0.2,40,126,96,(52,0),(-22,0),hb=6,sway=-8,head=8)),
 ("后仰退步", K(0,82,-10,-0.3,14,118,128,(34,0),(-38,0),hf=8,sway=-14,head=12)),
 ("重整架势", K(-2,86,6,0.0,24,104,44,(30,0),(-32,0),sway=-4)),
]
H_PARRY = [  # 招架(防方): 迎刀-接触受力-拨开-分开对峙
 ("待机架势", K(0,86,8,0.1,26,104,38,(30,0),(-30,0))),
 ("迎刀上提", K(2,82,12,0.3,36,112,62,(34,0),(-28,0),sway=4)),
 ("刃口接触", K(0,78,16,0.5,44,118,38,(36,0),(-30,0),hb=6,sway=8)),
 ("受力沉降", K(-8,74,8,0.2,30,112,70,(32,0),(-38,0),hf=8,sway=12,head=-6)),
 ("拨开对方", K(-4,80,14,0.6,42,104,26,(36,0),(-34,0),sway=14)),
 ("分开对峙", K(-8,85,9,0.15,27,103,36,(30,0),(-34,0),sway=5)),
]
H_SIDESTEP = [  # 侧闪: 降重心侧身让位, 交叉步, 结束重新面对敌人
 ("待机架势", K(0,86,8,0.1,26,104,38,(30,0),(-30,0))),
 ("降重心",   K(-4,74,14,-0.4,18,92,52,(30,0),(-30,0),sway=4)),
 ("侧身让位", K(-20,72,20,-0.9,-2,90,86,(18,0),(-44,0),hf=10,sway=14,head=16)),
 ("交叉步移", K(-34,76,16,-0.5,-12,94,64,(2,0),(-52,0),hb=10,sway=18,head=10)),
 ("落地转正", K(-40,82,10,0.0,6,100,42,(-8,0),(-64,0),sway=10)),
 ("面对敌人", K(-40,86,8,0.1,26-40,104,38,(-10,0),(-70,0),sway=3)),
]

# ---------------- 清道夫: 沉重克制, 低重心, 短步幅, 收势早 ----------------
E_SLASH = [
 ("待机架势", K(0,80,12,0.0,24,96,26,(34,0),(-34,0))),
 ("压低预备", K(-6,72,4,-0.6,-8,92,128,(32,0),(-38,0),sway=2,head=8)),
 ("沉步驱动", K(2,76,16,-0.1,12,94,72,(44,0),(-32,0),hb=6,sway=6)),
 ("横扫掠过", K(12,78,22,0.6,42,92,-2,(50,0),(-28,0),hb=10,sway=10)),
 ("克制余势", K(16,76,24,0.7,40,72,-38,(52,0),(-24,0),hb=6,sway=12)),
 ("恢复架势", K(6,80,13,0.1,25,95,28,(40,0),(-30,0),sway=4)),
]
E_HEAVY = [
 ("待机架势", K(0,80,12,0.0,24,96,26,(34,0),(-34,0))),
 ("深蹲蓄势", K(-8,66,-2,-0.5,-2,116,108,(30,0),(-40,0),sway=1,head=6)),
 ("挺身举刀", K(0,84,6,-0.2,14,132,80,(42,0),(-34,0),hb=6,sway=5)),
 ("重劈下压", K(12,78,34,0.4,40,108,28,(54,0),(-26,0),hb=10,sway=9)),
 ("砸落下沉", K(18,64,46,0.6,50,60,-58,(56,0),(-22,0),hb=5,sway=13,head=-10)),
]
E_HEAVY_HIT = [
 ("命中压停", K(18,66,42,0.6,52,76,-34,(56,0),(-22,0),hb=5,sway=12)),
 ("缓抽回刀", K(10,74,26,0.3,38,86,-12,(50,0),(-26,0),sway=7)),
 ("恢复架势", K(2,80,13,0.1,25,95,28,(38,0),(-30,0),sway=3)),
]
E_HEAVY_MISS = [
 ("劈空入地", K(20,58,54,0.7,54,34,-80,(58,0),(-20,0),sway=16,head=-16)),
 ("跪沉卸力", K(18,54,50,0.6,52,30,-86,(58,0),(-18,0),sway=13,head=-18)),
 ("撑刀起身", K(10,70,30,0.3,36,56,-48,(52,0),(-24,0),sway=6)),
 ("恢复架势", K(0,80,13,0.1,25,95,28,(38,0),(-30,0),sway=2)),
]
E_HEAVY_PARRIED = [
 ("刀被震开", K(10,78,10,0.1,36,118,92,(50,0),(-24,0),sway=-6,head=6)),
 ("踉跄后退", K(-4,76,-4,-0.2,10,108,120,(36,0),(-42,0),hf=6,sway=-10,head=8)),
 ("重整架势", K(-4,80,10,0.0,23,96,36,(32,0),(-36,0),sway=-3)),
]
E_PARRY = [
 ("待机架势", K(0,80,12,0.0,24,96,26,(34,0),(-34,0))),
 ("沉肩迎刀", K(2,76,16,0.2,32,108,64,(36,0),(-32,0),sway=3)),
 ("刃口接触", K(0,72,20,0.4,38,114,52,(38,0),(-34,0),hb=5,sway=6)),
 ("受力下沉", K(-8,68,12,0.1,28,104,64,(34,0),(-42,0),hf=6,sway=9,head=-5)),
 ("推拨分开", K(-4,74,18,0.5,40,96,20,(38,0),(-38,0),sway=10)),
 ("分开对峙", K(-8,80,13,0.1,25,95,28,(32,0),(-38,0),sway=4)),
]
E_SIDESTEP = [
 ("待机架势", K(0,80,12,0.0,24,96,26,(34,0),(-34,0))),
 ("压低重心", K(-4,68,18,-0.3,16,84,44,(34,0),(-34,0),sway=3)),
 ("侧身让位", K(-16,68,22,-0.7,0,84,74,(24,0),(-46,0),hf=6,sway=9,head=10)),
 ("拖步横移", K(-28,72,18,-0.4,-8,88,56,(10,0),(-54,0),hb=6,sway=12,head=6)),
 ("落地转正", K(-34,78,13,0.0,2,94,36,(0,0),(-62,0),sway=7)),
 ("面对敌人", K(-34,80,12,0.0,24-34,96,26,(-2,0),(-66,0),sway=2)),
]

ACTIONS = {
 ("hero","slash"): H_SLASH, ("hero","heavy"): H_HEAVY, ("hero","heavyhit"): H_HEAVY_HIT,
 ("hero","heavymiss"): H_HEAVY_MISS, ("hero","heavyparried"): H_HEAVY_PARRIED,
 ("hero","parry"): H_PARRY, ("hero","sidestep"): H_SIDESTEP,
 ("enemy","slash"): E_SLASH, ("enemy","heavy"): E_HEAVY, ("enemy","heavyhit"): E_HEAVY_HIT,
 ("enemy","heavymiss"): E_HEAVY_MISS, ("enemy","heavyparried"): E_HEAVY_PARRIED,
 ("enemy","parry"): E_PARRY, ("enemy","sidestep"): E_SIDESTEP,
}
# 段节奏: 每段缓动类型(预备慢起/出刀加速/收招沉降)
SEG_EASE = {
 "slash": ["inout","in","in","out","inout"],
 "heavy": ["inout","inout","in","out"],
 "heavyhit": ["out","inout"], "heavymiss": ["out","inout","inout"],
 "heavyparried": ["out","inout"],
 "parry": ["inout","in","out","in","inout"],
 "sidestep": ["inout","in","inout","out","inout"],
}
# 关键姿态在动作中的时刻(0..1), 出刀段短=速度反差
KEY_T = {
 "slash": [0,0.34,0.52,0.66,0.82,1.0],
 "heavy": [0,0.38,0.58,0.74,0.88],
 "heavyhit": [0,0.55,1.0], "heavymiss": [0,0.4,0.75,1.0], "heavyparried": [0,0.5,1.0],
 "parry": [0,0.3,0.45,0.6,0.78,1.0],
 "sidestep": [0,0.22,0.42,0.62,0.82,1.0],
}

def ease(kind, u):
    if kind == "in": return u*u*(0.4+0.6*u)          # 加速: 出刀越来越快
    if kind == "out": return 1-(1-u)**2.2             # 沉降: 快入慢停
    return u*u*(3-2*u)                               # smoothstep

def sample(char, act, t):
    keys = ACTIONS[(char, act)]; ts = KEY_T[act]; eases = SEG_EASE[act]
    t = max(0.0, min(1.0, t))
    if t >= ts[-1]: return dict(keys[-1][1])
    i = 0
    while i < len(ts)-2 and t > ts[i+1]: i += 1
    u = (t-ts[i])/(ts[i+1]-ts[i]); e = ease(eases[i], u)
    a, b = keys[i][1], keys[i+1][1]; out = {}
    for k in a:
        if isinstance(a[k], tuple):
            x = a[k][0]+(b[k][0]-a[k][0])*e; y = a[k][1]+(b[k][1]-a[k][1])*e
            if k in ("ff","fb") and abs(b[k][0]-a[k][0]) > 7:  # 迈步离地画弧, 落点固定不滑步
                y += math.sin(math.pi*u)*11
            out[k] = (x, y)
        elif k == "ba":  # 刀角走最短弧
            d = (b[k]-a[k]+180) % 360-180; out[k] = a[k]+d*e
        else:
            out[k] = a[k]+(b[k]-a[k])*e
    return out

def ik(a, b, l1, l2, pole):
    """两骨IK: 返回中间关节, pole=+1/-1 弯曲方向(叉积符号)"""
    dx, dy = b[0]-a[0], b[1]-a[1]; d = min(math.hypot(dx, dy), l1+l2-0.5)
    d = max(d, abs(l1-l2)+0.5)
    ang = math.atan2(dy, dx); cosv = max(-1, min(1, (l1*l1+d*d-l2*l2)/(2*l1*d)))
    off = math.acos(cosv)*pole
    return (a[0]+math.cos(ang+off)*l1, a[1]+math.sin(ang+off)*l1)

def rot(p, deg):
    a = math.radians(deg); return (p[0]*math.cos(a)-p[1]*math.sin(a), p[0]*math.sin(a)+p[1]*math.cos(a))

def skeleton(pal, p):
    """姿态参数 -> 全部关节(局部坐标, x朝敌, y朝上, 地面y=0)"""
    lean = math.radians(p['lean'])
    pelvis = (p['px'], p['py'])
    chest = (pelvis[0]+math.sin(lean)*pal['torso'], pelvis[1]+math.cos(lean)*pal['torso'])
    neck = (chest[0]+math.sin(lean)*10, chest[1]+math.cos(lean)*10)
    head = (neck[0]+math.sin(lean+math.radians(p['head']))*13, neck[1]+math.cos(lean+math.radians(p['head']))*13)
    tw = p['twist']
    # 肩线随扭转: 转满时前肩前送后肩后撤, 背身时相反; 肩宽投影随之变化
    sf = (chest[0]+9+11*tw, chest[1]-1-3*tw)
    sb = (chest[0]-9+11*tw, chest[1]+1+3*tw)
    hipf = (pelvis[0]+6+4*tw, pelvis[1]-2); hipb = (pelvis[0]-6+4*tw, pelvis[1]-2)
    ba = math.radians(p['ba']); bd = (math.cos(ba), math.sin(ba))
    grip = (p['gx'], p['gy'])
    handf = (grip[0]+bd[0]*8, grip[1]+bd[1]*8)     # 前手靠刀镡
    handb = (grip[0]-bd[0]*10, grip[1]-bd[1]*10)   # 后手握柄尾, 双手间距18
    elbowf = ik(sf, handf, pal['upper'], pal['fore'], -1)  # 肘朝下后
    elbowb = ik(sb, handb, pal['upper'], pal['fore'], -1)
    kneef = ik(hipf, p['ff'], pal['thigh'], pal['shin'], +1)  # 膝朝前
    kneeb = ik(hipb, p['fb'], pal['thigh'], pal['shin'], +1)
    tip = (grip[0]+bd[0]*(14+pal['blade_len']), grip[1]+bd[1]*(14+pal['blade_len']))
    return dict(pelvis=pelvis, chest=chest, neck=neck, head=head, sf=sf, sb=sb, hipf=hipf, hipb=hipb,
                handf=handf, handb=handb, elbowf=elbowf, elbowb=elbowb, kneef=kneef, kneeb=kneeb,
                grip=grip, bd=bd, tip=tip, ff=p['ff'], fb=p['fb'])

OUTLINE = (10, 11, 15)
def draw_char(img, pal, p, origin, scale=1.0, facing=1, enemy=False, shadow=True):
    """origin=地面原点像素; facing=-1 镜像朝左"""
    d = ImageDraw.Draw(img, "RGBA")
    s = skeleton(pal, p)
    def T(pt): return (origin[0]+facing*pt[0]*scale, origin[1]-pt[1]*scale)
    def W(v): return max(1, int(round(v*scale)))
    if shadow:
        cx = T((p['px'], 0))[0]; wdt = 52*scale
        d.ellipse([cx-wdt, origin[1]-5*scale, cx+wdt, origin[1]+6*scale], fill=(0,0,0,110))
    bulk = pal['bulk']
    def limb(a, b, w, col, outline=True):
        if outline: d.line([T(a), T(b)], fill=OUTLINE+(255,), width=W(w+3.4))
        d.line([T(a), T(b)], fill=col+(255,), width=W(w))
        for pt in (a, b):
            r = w/2*scale; c = T(pt)
            d.ellipse([c[0]-r, c[1]-r, c[0]+r, c[1]+r], fill=col+(255,))
    def poly(pts, col, outline=True):
        pp = [T(x) for x in pts]
        if outline: d.polygon(pp, fill=OUTLINE+(255,)); 
        if outline:  # 收缩一圈画本体(近似描边)
            cx = sum(x for x,_ in pp)/len(pp); cy = sum(y for _,y in pp)/len(pp)
            pp = [(cx+(x-cx)*0.90, cy+(y-cy)*0.94) for x,y in pp]
        d.polygon(pp, fill=col+(255,))
    # 后腿 -> 外套下摆(滞后) -> 后臂 -> 躯干 -> 前腿 -> 头 -> 围巾 -> 刀 -> 前臂 -> 双手
    limb(s['hipb'], s['kneeb'], 19*bulk, pal['pants_d']); limb(s['kneeb'], s['fb'], 15*bulk, pal['pants_d'])
    sway = p['sway']
    coat = [(s['pelvis'][0]-13, s['pelvis'][1]+6), (s['pelvis'][0]+13, s['pelvis'][1]+4),
            (s['pelvis'][0]+10-sway*0.4, s['pelvis'][1]-34), (s['pelvis'][0]-4-sway, s['pelvis'][1]-42),
            (s['pelvis'][0]-18-sway*0.7, s['pelvis'][1]-30)]
    poly(coat, pal['coat_d'])
    limb(s['sb'], s['elbowb'], 16*bulk, pal['coat_d']); limb(s['elbowb'], s['handb'], 13*bulk, pal['coat_d'])
    torso = [(s['sb'][0]-10, s['sb'][1]+8), (s['sf'][0]+11, s['sf'][1]+7),
             (s['hipf'][0]+13, s['hipf'][1]-4), (s['hipb'][0]-13, s['hipb'][1]-4)]
    poly(torso, pal['coat'])
    chest_hi = [(s['chest'][0]-2, s['chest'][1]+8), (s['sf'][0]+7, s['sf'][1]+6),
                (s['hipf'][0]+9, s['hipf'][1]-4), (s['pelvis'][0]+2, s['pelvis'][1]-2)]
    poly(chest_hi, pal['coat_l'], outline=False)
    if enemy:  # 胸甲横纹+裙甲, 与主角区分
        for i in range(3):
            y = s['chest'][1]+2-i*11
            d.line([T((s['chest'][0]-13, y)), T((s['chest'][0]+15, y-2))], fill=pal['coat_d']+(255,), width=W(2.4))
        d.line([T((s['pelvis'][0]-14, s['pelvis'][1]-12)), T((s['pelvis'][0]+14, s['pelvis'][1]-13))],
               fill=pal['accent']+(255,), width=W(3))
    d.line([T((s['pelvis'][0]-12, s['pelvis'][1]+3)), T((s['pelvis'][0]+12, s['pelvis'][1]+2))],
           fill=(15,16,19,255), width=W(5))
    limb(s['hipf'], s['kneef'], 19.5*bulk, pal['pants']); limb(s['kneef'], s['ff'], 15.5*bulk, pal['pants'])
    for foot, heel in ((s['fb'], p['hb']), (s['ff'], p['hf'])):  # 靴: 脚尖朝敌, 脚跟抬起
        toe = (foot[0]+15, foot[1]+1); ank = (foot[0]+1, foot[1]+9+heel)
        poly([(foot[0]-5, foot[1]+heel), toe, (toe[0]-2, foot[1]+6), ank], pal['boot'])
    # 头
    limb(s['neck'], s['head'], 9, pal['skin_d'])
    hx, hy = s['head']; r = 13.5
    hc = T(s['head'])
    d.ellipse([hc[0]-r*scale-1.5, hc[1]-r*scale-1.5, hc[0]+r*scale+1.5, hc[1]+r*scale+1.5], fill=OUTLINE+(255,))
    d.ellipse([hc[0]-r*scale, hc[1]-r*scale, hc[0]+r*scale, hc[1]+r*scale],
              fill=((40,42,46) if enemy else pal['skin'])+(255,))
    if enemy:  # 面罩+红眼缝
        poly([(hx-11,hy+11),(hx+10,hy+12),(hx+12,hy+2),(hx-12,hy+1)], (62,67,74))
        d.line([T((hx+1,hy+1)), T((hx+11,hy+1))], fill=pal['eye']+(255,), width=W(3))
        d.line([T((hx-9,hy+10)), T((hx-11,hy-8))], fill=pal['accent']+(255,), width=W(2.6))
    else:  # 黑发+绿眼
        poly([(hx-12,hy+4),(hx-11,hy+12),(hx+2,hy+14),(hx+11,hy+10),(hx+12,hy+3),(hx+5,hy+7),(hx-4,hy+5),(hx-10,hy+8)], pal['hair'])
        poly([(hx-12,hy+4),(hx-13,hy-8),(hx-7,hy-6),(hx-8,hy+3)], pal['hair'])
        ec = T((hx+8, hy+1)); d.ellipse([ec[0]-2*scale, ec[1]-2*scale, ec[0]+2*scale, ec[1]+2*scale], fill=pal['eye']+(255,))
    # 围巾/领巾: 绕颈+滞后飘带
    poly([(s['neck'][0]-11,s['neck'][1]+3),(s['neck'][0]+12,s['neck'][1]+4),(s['neck'][0]+11,s['neck'][1]-4),(s['neck'][0]-10,s['neck'][1]-3)], pal['scarf'])
    if not enemy:
        tail = [(s['neck'][0]-9, s['neck'][1]), (s['neck'][0]-16-sway*1.2, s['neck'][1]-8-sway*0.3),
                (s['neck'][0]-10-sway*1.5, s['neck'][1]-20-sway*0.4), (s['neck'][0]-3, s['neck'][1]-6)]
        poly(tail, pal['scarf_d'])
    # 太刀: 柄(双手之间)->刀镡->刃, 始终跟随手部
    bd = s['bd']; grip = s['grip']
    h_back = (grip[0]-bd[0]*17, grip[1]-bd[1]*17); h_front = (grip[0]+bd[0]*13, grip[1]+bd[1]*13)
    limb(h_back, h_front, 5.2, pal['grip'], outline=False)
    for i in range(4):  # 柄卷纹
        c = (grip[0]+bd[0]*(-13+i*7), grip[1]+bd[1]*(-13+i*7))
        n = (-bd[1], bd[0])
        d.line([T((c[0]+n[0]*3, c[1]+n[1]*3)), T((c[0]-n[0]*3, c[1]-n[1]*3))], fill=pal['accent']+(255,), width=W(1.8))
    n = (-bd[1], bd[0]); guard_c = h_front
    d.line([T((guard_c[0]+n[0]*8, guard_c[1]+n[1]*8)), T((guard_c[0]-n[0]*8, guard_c[1]-n[1]*8))],
           fill=(96,84,60,255), width=W(4))
    bl = pal['blade_len']; mid = (guard_c[0]+bd[0]*bl*0.55+n[0]*2.2, guard_c[1]+bd[1]*bl*0.55+n[1]*2.2)
    blade_poly = [(guard_c[0]+n[0]*4.4, guard_c[1]+n[1]*4.4), mid, s['tip'],
                  (guard_c[0]+bd[0]*bl*0.55-n[0]*2.4, guard_c[1]+bd[1]*bl*0.55-n[1]*2.4),
                  (guard_c[0]-n[0]*4.4, guard_c[1]-n[1]*4.4)]
    poly(blade_poly, pal['blade'])
    d.line([T(guard_c), T(s['tip'])], fill=(255,255,255,255), width=W(1.4))
    # 前臂压在柄上, 双手握柄(手指包裹)
    limb(s['sf'], s['elbowf'], 16.5*bulk, pal['coat']); limb(s['elbowf'], s['handf'], 13.5*bulk, pal['coat'])
    if enemy:
        d.line([T(s['elbowf']), T((s['elbowf'][0]+4, s['elbowf'][1]-7))], fill=pal['accent']+(255,), width=W(4))
    for hand in (s['handb'], s['handf']):
        c = T(hand); rr = 4.2*scale
        d.ellipse([c[0]-rr-1.2, c[1]-rr-1.2, c[0]+rr+1.2, c[1]+rr+1.2], fill=OUTLINE+(255,))
        d.ellipse([c[0]-rr, c[1]-rr, c[0]+rr, c[1]+rr], fill=pal['skin_d']+(255,))
        for i in range(3):  # 指节线
            off = -3+i*3
            d.line([T((hand[0]+bd[0]*off+n[0]*4, hand[1]+bd[1]*off+n[1]*4)),
                    T((hand[0]+bd[0]*off-n[0]*1, hand[1]+bd[1]*off-n[1]*1))], fill=pal['skin_d']+(255,), width=W(1.5))
    return s

# ---------------- 分镜图 ----------------
def font(sz, bold=False):
    path = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc" if bold else "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
    if not os.path.exists(path): path = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
    return ImageFont.truetype(path, sz)

def storyboard():
    rows = [
        ("① 横斩 · 主角(灵活大扭转)", "hero", "slash"),
        ("① 横斩 · 清道夫(沉重克制)", "enemy", "slash"),
        ("② 重劈 · 主角", "hero", "heavy"),
        ("② 重劈 · 清道夫", "enemy", "heavy"),
        ("② 重劈三种收招 · 主角", "hero", "endings"),
        ("③ 招架 · 双人同步(左主角防 / 右清道夫攻)", "pair", "parry"),
        ("④ 侧闪 · 主角", "hero", "sidestep"),
        ("④ 侧闪 · 清道夫", "enemy", "sidestep"),
    ]
    CW, CH, HDR = 330, 372, 46
    img = Image.new("RGB", (CW*6, (CH+HDR)*len(rows)+70), (16,19,27))
    d = ImageDraw.Draw(img)
    d.text((24, 16), "《夜莺》P3 四动作分镜 — 全身骨骼 · 双手握太刀 · 每动作≥5关键姿态", font=font(30, True), fill=(238,234,222))
    for r, (title, char, act) in enumerate(rows):
        y0 = 70 + r*(CH+HDR)
        d.rectangle([0, y0, CW*6, y0+HDR], fill=(28,33,46))
        d.text((20, y0+7), title, font=font(27, True), fill=(255,205,120))
        cells = []
        if act == "endings":
            for name, a in (("命中","heavyhit"),("落空","heavymiss"),("被招架","heavyparried")):
                for lbl, pose in ACTIONS[("hero", a)][:2]:
                    cells.append((f"{name}·{lbl}", "hero", pose, 1))
        elif act == "parry":
            # 防方 parry 与攻方 heavy 同步: 攻方时刻映射
            atk = [sample("enemy","heavy",t) for t in (0, 0.55, 0.74)] + \
                  [sample("enemy","heavyparried",t) for t in (0.15, 0.55, 1.0)]
            for i, (lbl, pose) in enumerate(ACTIONS[("hero","parry")]):
                cells.append((lbl, "pair", (pose, atk[i]), 1))
        else:
            for lbl, pose in ACTIONS[(char, act)]:
                cells.append((lbl, char, pose, 1))
            while len(cells) < 6: cells.append(None)
        for c in range(6):
            x0 = c*CW; cy = y0+HDR
            d.rectangle([x0+3, cy+3, x0+CW-3, cy+CH-3], outline=(52,60,78), width=2)
            d.line([(x0+14, cy+CH-58), (x0+CW-14, cy+CH-58)], fill=(70,80,100), width=2)  # 地面线
            cell = cells[c] if c < len(cells) else None
            if not cell: continue
            lbl, ch, pose, _ = cell
            if ch == "pair":
                draw_char(img, HERO, pose[0], (x0+82, cy+CH-58), scale=1.12, facing=1)
                draw_char(img, ENEMY, pose[1], (x0+252, cy+CH-58), scale=1.12, facing=-1, enemy=True)
            else:
                pal = HERO if ch == "hero" else ENEMY
                draw_char(img, pal, pose, (x0+CW//2-18, cy+CH-58), scale=1.62, facing=1, enemy=(ch=="enemy"))
            d.ellipse([x0+14, cy+12, x0+48, cy+46], fill=(178,44,36))
            d.text((x0+24, cy+16), str(c+1), font=font(24, True), fill=(255,255,255))
            tw = d.textlength(lbl, font=font(23))
            d.text((x0+(CW-tw)/2, cy+CH-44), lbl, font=font(23), fill=(225,228,235))
    out = os.path.join(HERE, "battle-p3-storyboard.png"); img.save(out); print(out, img.size)

# ---------------- 双人交锋录像 ----------------
def street_bg(w=960, h=540):
    src = Image.open(os.path.join(HERE, "battle-visual-clash.png")).convert("RGB")
    bg = src.resize((w, int(w*src.height/src.width)))
    bg = bg.crop((0, max(0, bg.height-h), w, max(0, bg.height-h)+h)) if bg.height >= h else bg.resize((w, h))
    bg = bg.filter(ImageFilter.GaussianBlur(3.2))
    dark = Image.new("RGB", (w, h), (10, 13, 22))
    bg = Image.blend(bg, dark, 0.42)
    d = ImageDraw.Draw(bg, "RGBA")
    d.rectangle([0, h-118, w, h], fill=(8,10,16,120))          # 地面压暗
    d.line([0, h-118, w, h-118], fill=(120,150,180,60), width=2)
    return bg

# 编排: (时长, 主角动作, 清道夫动作, 主角根x, 清道夫根x, 说明)
# 动作可为 (act, t0, t1) 采样区间或 ('pose', pose)
def duel():
    IDLE_H = ("pose", H_SLASH[0][1]); IDLE_E = ("pose", E_SLASH[0][1])
    # 正常速度段 ~7.2s
    seq = [
        (0.9, IDLE_H, IDLE_E, 335, 625, ""),
        (0.85, ("slash",0,1), ("sidestep",0,1), 335, 625, "横斩 → 侧闪"),
        (0.5, IDLE_H, IDLE_E, 335, 625, ""),
        (0.85, ("parry",0,0.45), ("heavy",0,0.74), 335, 625, "重劈 → 招架(双人同步)"),
        (0.95, ("parry",0.45,1), ("heavyparried",0,1), 335, 625, "受力沉降 · 拨开分开"),
        (1.15, ("heavy",0,0.88), ("sidestep",0,1), 335, 625, "重劈落空"),
        (0.85, ("heavymiss",0,1), IDLE_E, 368, 578, "深蹲卸力 · 拖刀起身"),
        (0.85, ("sidestep",0,1), ("slash",0,1), 368, 578, "横斩 → 侧闪"),
        (0.8, IDLE_H, IDLE_E, 335, 625, ""),
    ]
    # 慢动作重放招架+横斩 ~5s
    slow = [
        (1.5, ("parry",0,0.45), ("heavy",0,0.74), 335, 625, "慢动作 · 招架"),
        (1.6, ("parry",0.45,1), ("heavyparried",0,1), 335, 625, "慢动作 · 受力与拨开"),
        (0.5, IDLE_H, IDLE_E, 335, 625, "慢动作"),
        (2.2, ("slash",0,1), ("sidestep",0,1), 335, 625, "慢动作 · 横斩与侧闪"),
    ]
    bg = street_bg(); GY = 540-86; SC = 1.86; FPS = 20
    frames = []
    def pose_of(spec, char, u):
        if spec[0] == "pose": return spec[1]
        return sample(char, spec[0], spec[1]+(spec[2]-spec[1])*u)
    for si, part in enumerate([seq, slow]):
        for dur, hs, es, hx, ex, cap in part:
            n = max(2, int(dur*FPS))
            for i in range(n):
                u = i/(n-1) if n > 1 else 0
                # 根位移平滑: 段内不变, 靠姿态本身步幅; 段间由编排跳变需过渡 -> 用呼吸微动掩盖
                img = bg.copy()
                draw_char(img, ENEMY, pose_of(es, "enemy", u), (ex, GY), scale=SC, facing=-1, enemy=True)
                draw_char(img, HERO, pose_of(hs, "hero", u), (hx, GY), scale=SC, facing=1)
                if cap:
                    dd = ImageDraw.Draw(img, "RGBA")
                    dd.rectangle([18, 16, 18+dd.textlength(cap, font=font(24, True))+26, 58], fill=(8,10,16,165))
                    dd.text((31, 23), cap, font=font(24, True), fill=(240,236,226))
                frames.append(img.convert("P", palette=Image.ADAPTIVE, colors=128))
    out = os.path.join(HERE, "battle-p3-duel.gif")
    frames[0].save(out, save_all=True, append_images=frames[1:], duration=int(1000/FPS), loop=0)
    total = sum(s[0] for s in seq)+sum(s[0] for s in slow)
    print(out, "frames", len(frames), "dur", round(total,1), "s")
    # 抽关键帧单图
    for name, idx in (("battle-p3-duel-slash.png", 29), ("battle-p3-duel-parry.png", 56),
                      ("battle-p3-duel-miss.png", 104), ("battle-p3-duel-slow.png", 180)):
        frames[min(idx, len(frames)-1)].convert("RGB").save(os.path.join(HERE, name))

# ---------------- 帧序列入 assets(供游戏接入) ----------------
def export_frames():
    n = 0
    for (char, act), keys in ACTIONS.items():
        pal = HERO if char == "hero" else ENEMY
        nf = 12
        for i in range(nf):
            pose = sample(char, act, i/(nf-1))
            img = Image.new("RGBA", (256, 256), (0,0,0,0))
            draw_char(img, pal, pose, (104, 238), scale=1.18, facing=1, enemy=(char=="enemy"), shadow=False)
            img.save(os.path.join(ASSETS, f"bt3-{char}-{act}-{i}.png")); n += 1
    print("bt3 frames", n)

if __name__ == "__main__":
    storyboard(); duel(); export_frames()
