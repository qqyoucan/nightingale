#!/usr/bin/env python3
# [护栏 Hao 2026-12-24] 人物帧大包已接入, 禁止旧生成器覆盖新素材。
# 确需回滚旧帧时用 assets-characters-v1/backup-old-assets/ 备份, 不要重跑本脚本;
# 实在要跑须显式 NIGHTINGALE_ALLOW_OLD_CHAR_GEN=1 并先备份 assets/。
import os as _os
if _os.environ.get("NIGHTINGALE_ALLOW_OLD_CHAR_GEN") != "1":
    raise SystemExit("已拦截: 旧人物生成器禁止覆盖人物帧大包素材 (见 docs/10_人物帧接入.md)")
"""战斗像素人物帧: 与探索同款粗像素(hero2 46x84, pixel_size 0.024 同尺度)。
复用 gen_battle_p3 的全身关键姿态(横斩/重劈三收招/招架/侧闪), 低分辨率渲染,
配色取自探索 hero2 实测色(蓝围巾/深蓝长外套), 清道夫同风格灰甲红饰面罩。
脚: 踝关节在小腿末端, 小腿IK目标=踝, 靴顶接踝、鞋底接地, 不悬空不错位。
输出 assets/btp-{hero,enemy}-{act}-{n}.png (160x112, 地面y=104, 原点x=72)"""
import math, os
from PIL import Image, ImageDraw
import gen_battle_p3 as P3

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, "assets")
W, H, OX, GY, S = 160, 112, 72, 104, 0.52  # S: 姿态单位->像素, 人高约84px同探索

HERO = dict(coat=(56,64,82), coat_d=(25,31,43), coat_l=(70,82,104), pants=(33,38,52),
    pants_d=(22,25,34), skin=(166,126,100), skin_d=(126,92,70), hair=(22,19,22),
    scarf=(32,78,175), scarf_d=(21,50,118), scarf_l=(70,118,205), boot=(18,17,20),
    blade=(218,231,242), grip=(17,21,30), eye=(96,255,176), accent=(32,78,175),
    blade_len=98, bulk=1.0, crystal=True, thigh=43, shin=43, upper=30, fore=28, torso=46)
ENEMY = dict(coat=(44,47,51), coat_d=(28,30,33), coat_l=(66,72,78), pants=(38,40,44),
    pants_d=(26,27,30), skin=(150,120,96), skin_d=(112,88,68), hair=(20,21,23),
    scarf=(84,36,28), scarf_d=(58,24,18), scarf_l=(120,52,40), boot=(16,16,17),
    blade=(205,218,232), grip=(20,20,22), eye=(255,70,52), accent=(150,60,38),
    blade_len=80, bulk=1.22, crystal=False, thigh=41, shin=41, upper=31, fore=29, torso=44)
PALS = {"hero": HERO, "enemy": ENEMY}

def skeleton(pal, p):
    lean = math.radians(p['lean'])
    pelvis = (p['px'], p['py'])
    chest = (pelvis[0]+math.sin(lean)*pal['torso'], pelvis[1]+math.cos(lean)*pal['torso'])
    neck = (chest[0]+math.sin(lean)*10, chest[1]+math.cos(lean)*10)
    head = (neck[0]+math.sin(lean+math.radians(p['head']))*12,
            neck[1]+math.cos(lean+math.radians(p['head']))*12)
    tw = p['twist']
    sf = (chest[0]+9+11*tw, chest[1]-1-3*tw); sb = (chest[0]-9+11*tw, chest[1]+1+3*tw)
    hipf = (pelvis[0]+6+4*tw, pelvis[1]-2); hipb = (pelvis[0]-6+4*tw, pelvis[1]-2)
    ba = math.radians(p['ba']); bd = (math.cos(ba), math.sin(ba)); grip = (p['gx'], p['gy'])
    handf = (grip[0]+bd[0]*8, grip[1]+bd[1]*8); handb = (grip[0]-bd[0]*10, grip[1]-bd[1]*10)
    elbowf = P3.ik(sf, handf, pal['upper'], pal['fore'], -1)
    elbowb = P3.ik(sb, handb, pal['upper'], pal['fore'], -1)
    # 踝在小腿末端: 脚落点是鞋底, 踝在其上方9单位(脚跟抬起时踝随之抬高前移)
    def ankle(foot, heel):
        return (foot[0]+2+heel*0.35, foot[1]+9+heel*0.75)
    ankf, ankb = ankle(p['ff'], p['hf']), ankle(p['fb'], p['hb'])
    kneef = P3.ik(hipf, ankf, pal['thigh'], pal['shin'], +1)
    kneeb = P3.ik(hipb, ankb, pal['thigh'], pal['shin'], +1)
    _n = (-bd[1], bd[0]); _sori = 13.0 if pal.get('crystal') else 10.5
    tip = (grip[0]+bd[0]*(14+pal['blade_len'])+_n[0]*_sori,
           grip[1]+bd[1]*(14+pal['blade_len'])+_n[1]*_sori)
    return dict(pelvis=pelvis, chest=chest, neck=neck, head=head, sf=sf, sb=sb, hipf=hipf,
                hipb=hipb, handf=handf, handb=handb, elbowf=elbowf, elbowb=elbowb,
                kneef=kneef, kneeb=kneeb, ankf=ankf, ankb=ankb, grip=grip, bd=bd, tip=tip,
                ff=p['ff'], fb=p['fb'])

def draw(pal, p, enemy=False, down=0.0):
    """down 0..1 倒地: 整体绕脚底后倒压扁(破势/死亡)"""
    SS = 2
    img = Image.new("RGBA", (W*SS, H*SS), (0,0,0,0))
    d = ImageDraw.Draw(img)
    s = skeleton(pal, p)
    def T(pt):
        x, y = pt[0], pt[1]
        if down > 0:  # 向后倒: 高度压向地面, 身体沿地面展开
            x = x - y*0.85*down; y = y*(1-0.82*down)
        return ((OX + x*S)*SS, (GY - y*S)*SS)
    def Wd(v): return max(SS, int(round(v*S*SS)))
    bulk = pal['bulk']
    def limb(a, b, w, col):
        d.line([T(a), T(b)], fill=col+(255,), width=Wd(w))
        for pt in (a, b):
            r = w/2*S*SS; c = T(pt)
            d.ellipse([c[0]-r, c[1]-r, c[0]+r, c[1]+r], fill=col+(255,))
    def poly(pts, col):
        d.polygon([T(x) for x in pts], fill=col+(255,))
    def boot(foot, ank, heel):
        # 靴: 鞋底在 foot.y(接地), 靴筒顶接踝关节 ank, 脚尖朝敌
        toe = (foot[0]+16, foot[1]+0.5)
        poly([(foot[0]-6, foot[1]+heel*0.55), toe, (toe[0]-1, foot[1]+5),
              (ank[0]+4, ank[1]+2), (ank[0]-5, ank[1]+1)], pal['boot'])
    # 后腿(大腿->膝->小腿->踝)+靴
    limb(s['hipb'], s['kneeb'], 18*bulk, pal['pants_d'])
    limb(s['kneeb'], s['ankb'], 14*bulk, pal['pants_d'])
    boot(s['fb'], s['ankb'], p['hb'])
    sway = p['sway']  # 长外套下摆滞后
    poly([(s['pelvis'][0]-13, s['pelvis'][1]+6), (s['pelvis'][0]+13, s['pelvis'][1]+4),
          (s['pelvis'][0]+10-sway*0.4, s['pelvis'][1]-34), (s['pelvis'][0]-4-sway, s['pelvis'][1]-42),
          (s['pelvis'][0]-18-sway*0.7, s['pelvis'][1]-30)], pal['coat_d'])
    limb(s['sb'], s['elbowb'], 15*bulk, pal['coat_d'])
    limb(s['elbowb'], s['handb'], 12*bulk, pal['coat_d'])
    poly([(s['sb'][0]-10, s['sb'][1]+8), (s['sf'][0]+11, s['sf'][1]+7),
          (s['hipf'][0]+13, s['hipf'][1]-4), (s['hipb'][0]-13, s['hipb'][1]-4)], pal['coat'])
    poly([(s['chest'][0]-2, s['chest'][1]+8), (s['sf'][0]+7, s['sf'][1]+6),
          (s['hipf'][0]+9, s['hipf'][1]-4), (s['pelvis'][0]+2, s['pelvis'][1]-2)], pal['coat_l'])
    if enemy:
        for i in range(3):
            y = s['chest'][1]+2-i*11
            d.line([T((s['chest'][0]-13, y)), T((s['chest'][0]+15, y-2))],
                   fill=pal['coat_d']+(255,), width=Wd(2.4))
        d.line([T((s['pelvis'][0]-14, s['pelvis'][1]-12)), T((s['pelvis'][0]+14, s['pelvis'][1]-13))],
               fill=pal['accent']+(255,), width=Wd(3))
    d.line([T((s['pelvis'][0]-12, s['pelvis'][1]+3)), T((s['pelvis'][0]+12, s['pelvis'][1]+2))],
           fill=(14,15,18,255), width=Wd(5))
    limb(s['hipf'], s['kneef'], 18.5*bulk, pal['pants'])
    limb(s['kneef'], s['ankf'], 14.5*bulk, pal['pants'])
    boot(s['ff'], s['ankf'], p['hf'])
    limb(s['neck'], s['head'], 9, pal['skin_d'])
    hx, hy = s['head']; r = 13
    hc = T(s['head']); rr = r*S*SS
    d.ellipse([hc[0]-rr, hc[1]-rr, hc[0]+rr, hc[1]+rr],
              fill=((40,42,46) if enemy else pal['skin'])+(255,))
    if enemy:
        poly([(hx-11,hy+11),(hx+10,hy+12),(hx+12,hy+2),(hx-12,hy+1)], (62,67,74))
        d.line([T((hx+1,hy+1)), T((hx+11,hy+1))], fill=pal['eye']+(255,), width=Wd(3))
    else:
        poly([(hx-12,hy+4),(hx-11,hy+12),(hx+2,hy+14),(hx+11,hy+10),(hx+12,hy+3),
              (hx+5,hy+7),(hx-4,hy+5),(hx-10,hy+8)], pal['hair'])
        poly([(hx-12,hy+4),(hx-13,hy-8),(hx-7,hy-6),(hx-8,hy+3)], pal['hair'])
        ec = T((hx+8, hy+1)); er = max(SS, 2*S*SS)
        d.ellipse([ec[0]-er, ec[1]-er, ec[0]+er, ec[1]+er], fill=pal['eye']+(255,))
    poly([(s['neck'][0]-11,s['neck'][1]+3),(s['neck'][0]+12,s['neck'][1]+4),
          (s['neck'][0]+11,s['neck'][1]-4),(s['neck'][0]-10,s['neck'][1]-3)], pal['scarf'])
    d.line([T((s['neck'][0]-10,s['neck'][1]+2)), T((s['neck'][0]+11,s['neck'][1]+3))],
           fill=pal['scarf_l']+(255,), width=Wd(2.2))
    if not enemy:  # 蓝围巾飘尾(探索同款)
        poly([(s['neck'][0]-9, s['neck'][1]), (s['neck'][0]-16-sway*1.2, s['neck'][1]-8-sway*0.3),
              (s['neck'][0]-10-sway*1.5, s['neck'][1]-20-sway*0.4), (s['neck'][0]-3, s['neck'][1]-6)],
             pal['scarf_d'])
    bd, grip = s['bd'], s['grip']; n = (-bd[1], bd[0])
    h_back = (grip[0]-bd[0]*19, grip[1]-bd[1]*19); h_front = (grip[0]+bd[0]*13, grip[1]+bd[1]*13)
    # 深色柄 + 菱形缠绳
    limb(h_back, h_front, 5.4, pal['grip'])
    for i in range(4):
        c = (grip[0]+bd[0]*(-14+i*7), grip[1]+bd[1]*(-14+i*7))
        d.line([T((c[0]+n[0]*3.2, c[1]+n[1]*3.2)), T((c[0]-n[0]*3.2, c[1]-n[1]*3.2))],
               fill=(38,86,110) if pal.get('crystal') else pal['accent'], width=Wd(1.8))
    # 长弯刃(参考形态原创绘制): 刃身沿弧线弯曲, 银白底+青色反光+亮刃口+暗脊
    bl = pal['blade_len']
    def blade_pt(t, off):
        # 太刀反: 中心线向刃口侧(+n)单调上弯(sori), 弯幅自刀根向刀尖递增,
        # 刀尖上翘不下垂; 刃口(+n)凸面/刀脊(-n)凹面一致。off 正=刃口侧
        curve = (13.0 if pal.get('crystal') else 10.5) * t**1.35
        wdt = 4.6*(1-t)**0.65 + 0.4
        cx = h_front[0]+bd[0]*bl*t+n[0]*(curve+off*wdt)
        cy = h_front[1]+bd[1]*bl*t+n[1]*(curve+off*wdt)
        return (cx, cy)
    ts = [i/10 for i in range(11)]
    poly([blade_pt(t, 1) for t in ts] + [blade_pt(t, -1) for t in reversed(ts)], pal['blade'])
    # 暗脊(背侧)
    poly([blade_pt(t, -0.25) for t in ts] + [blade_pt(t, -1) for t in reversed(ts)],
         (138,158,178) if pal.get('crystal') else (120,132,146))
    # 青色反光带(刃身中段, 随弯弧)
    poly([blade_pt(t, 0.55) for t in ts[1:9]] + [blade_pt(t, 0.05) for t in reversed(ts[1:9])],
         (116,216,232) if pal.get('crystal') else (150,168,184))
    # 亮刃口
    poly([blade_pt(t, 1) for t in ts] + [blade_pt(t, 0.62) for t in reversed(ts)],
         (242,250,255))
    # 刃身青色闪点
    if pal.get('crystal'):
        for t in (0.3, 0.58, 0.8):
            c = T(blade_pt(t, 0.3)); r = 1.6*S*SS
            d.ellipse([c[0]-r, c[1]-r, c[0]+r, c[1]+r], fill=(170,240,255,255))
    # 护手: 深色角形锷
    poly([(h_front[0]+n[0]*9-bd[0]*2, h_front[1]+n[1]*9-bd[1]*2),
          (h_front[0]+n[0]*5+bd[0]*4, h_front[1]+n[1]*5+bd[1]*4),
          (h_front[0]-n[0]*5+bd[0]*4, h_front[1]-n[1]*5+bd[1]*4),
          (h_front[0]-n[0]*9-bd[0]*2, h_front[1]-n[1]*9-bd[1]*2)], (30,36,44))
    if pal.get('crystal'):
        # 护手蓝色晶体簇: 向柄后下方扇形伸出, 深蓝->亮青渐层+白芯+微光晕
        base = (h_front[0]-bd[0]*3, h_front[1]-bd[1]*3)
        glow = Image.new("RGBA", img.size, (0,0,0,0)); gd2 = ImageDraw.Draw(glow)
        gc = T(base); gr = 15*S*SS
        gd2.ellipse([gc[0]-gr, gc[1]-gr, gc[0]+gr, gc[1]+gr], fill=(50,130,255,64))
        img.alpha_composite(glow); d = ImageDraw.Draw(img)
        shards = [(-0.95, 23, (36,84,235)), (-0.55, 28, (52,140,255)),
                  (-0.12, 24, (84,190,255)), (0.32, 17, (140,225,255))]
        for ang_off, ln, col in shards:
            # 方向: 以 -n(柄下侧)为轴扇形展开, 略朝柄后
            ca, sa = math.cos(ang_off), math.sin(ang_off)
            dirx = -n[0]*ca - bd[0]*0.45 + (-n[1])*sa*0.0
            diry = -n[1]*ca - bd[1]*0.45
            # 绕轴旋转近似: 混合 -n 与 bd 两方向
            dirx = -n[0]*math.cos(ang_off) + bd[0]*math.sin(ang_off)*0.9 - bd[0]*0.35
            diry = -n[1]*math.cos(ang_off) + bd[1]*math.sin(ang_off)*0.9 - bd[1]*0.35
            dl = math.hypot(dirx, diry); dirx, diry = dirx/dl, diry/dl
            px_, py_ = -diry, dirx
            tipc = (base[0]+dirx*ln, base[1]+diry*ln)
            poly([(base[0]+px_*4.4, base[1]+py_*4.4), tipc,
                  (base[0]-px_*4.4, base[1]-py_*4.4)], col)
            c = T((base[0]+dirx*ln*0.45, base[1]+diry*ln*0.45)); r = 1.5*S*SS
            d.ellipse([c[0]-r, c[1]-r, c[0]+r, c[1]+r], fill=(225,248,255,255))
        c = T(base); r = 2.6*S*SS
        d.ellipse([c[0]-r, c[1]-r, c[0]+r, c[1]+r], fill=(120,220,255,255))
    limb(s['sf'], s['elbowf'], 15.5*bulk, pal['coat'])
    limb(s['elbowf'], s['handf'], 12.5*bulk, pal['coat'])
    for hand in (s['handb'], s['handf']):  # 双手握柄
        c = T(hand); hr = 4.2*S*SS
        d.ellipse([c[0]-hr, c[1]-hr, c[0]+hr, c[1]+hr], fill=pal['skin_d']+(255,))
    return img.resize((W, H), Image.NEAREST)

def save(char, act, frames):
    for i, im in enumerate(frames):
        im.save(os.path.join(ASSETS, "btp-%s-%s-%d.png" % (char, act, i)))
    print(char, act, len(frames))

def seq(char, act, n=12):
    return [draw(PALS[char], P3.sample(char, act, i/(n-1)), char == "enemy") for i in range(n)]

def K(*a, **kw): return P3.K(*a, **kw)

def main():
    for char in ("hero", "enemy"):
        pal, en = PALS[char], char == "enemy"
        idle = P3.ACTIONS[(char, "slash")][0][1]
        save(char, "idle", [draw(pal, dict(idle, py=idle['py']+dy), en) for dy in (0, 1.6)])
        # 对峙步法 12帧: 慢速小碎步, 不是滑步。支撑脚落点固定, 另一脚明确
        # 抬离地面(鞋底约4px)小步幅交替落脚: 前脚进->后脚跟进->前脚退->
        # 后脚退回。落脚瞬间身体轻微下沉, 抬脚时重心压向支撑脚; 呼吸/腰肩/
        # 刀尖只做小幅变化。主角步幅略大, 清道夫更小更沉(运行时周期也更慢)。
        # 表: (前脚dx, 前脚离地, 后脚dx, 后脚离地, 重心dx, 身高偏移)
        amp = 0.8 if en else 1.0
        steps = [
            (0, 0, 0, 0, 0, 0),        # 双脚落地
            (2, 9, 0, 0, -1, 0.8),     # 前脚抬起
            (5, 0, 0, 0, 1, -0.8),     # 前脚小步落下
            (5, 0, 1, 8, 2, 0.8),      # 后脚抬起
            (5, 0, 4, 0, 3, -0.8),     # 后脚跟进落下
            (5, 0, 4, 0, 2.5, 0.4),    # 双脚落地呼吸
            (3, 9, 4, 0, 1.5, 0.8),    # 前脚抬起回收
            (0, 0, 4, 0, 0, -0.8),     # 前脚退回落下
            (0, 0, 2, 8, -0.5, 0.8),   # 后脚抬起回收
            (0, 0, 0, 0, -1, -0.8),    # 后脚退回落下
            (0, 0, 0, 0, -0.5, 0.4),   # 双脚落地呼吸
            (1, 5, 0, 0, -0.5, 0.6),   # 前脚尖轻抬, 衔接下一轮
        ]
        stance = []
        for i, (fdx, flift, bdx, blift, cdx, dy) in enumerate(steps):
            ph = i / 12 * 2 * math.pi
            breath = math.sin(ph * 2 + 0.7)
            ff = (idle['ff'][0] + fdx * amp, flift * amp)
            fb = (idle['fb'][0] + bdx * amp, blift * amp)
            stance.append(dict(idle,
                px=idle['px'] + cdx * amp,
                py=idle['py'] - 1.2 + dy + 0.7 * breath,
                lean=idle['lean'] + 1.4 * amp * math.sin(ph - 0.4),
                twist=idle['twist'] + 0.045 * amp * math.sin(ph - 0.6),
                gx=idle['gx'] + 2.2 * amp * math.sin(ph - 0.3),
                gy=idle['gy'] + 1.6 * breath + 0.8 * amp * cdx,
                ba=idle['ba'] + 2.2 * amp * math.sin(ph + 0.6),
                ff=ff, fb=fb,
                hf=6.0 * amp if flift else 0.0,
                hb=6.0 * amp if blift else 0.0,
                sway=2.0 * amp * math.sin(ph - 0.9),
                head=1.4 * math.sin(ph - 0.5)))
        save(char, "stance", [draw(pal, q, en) for q in stance])
        for act in ("slash", "heavy", "heavyhit", "heavymiss", "heavyparried", "parry", "sidestep"):
            save(char, act, seq(char, act))
        # 突刺: 收刀蓄势->弓步前刺->收回(全身)
        th = [K(0,84,6,-0.6,8,96,10,(28,0),(-32,0),head=8),
              K(-6,78,2,-0.9,-8,92,4,(26,0),(-38,0),hf=5,sway=3,head=12),
              K(16,82,24,0.5,48,100,2,(58,0),(-34,0),hb=14,sway=15),
              K(20,80,26,0.6,52,98,0,(60,0),(-30,0),hb=12,sway=18),
              K(8,84,12,0.2,32,100,24,(44,0),(-26,0),sway=7),
              dict(idle)]
        save(char, "thrust", [draw(pal, p, en) for p in th])
        save(char, "counter", seq(char, "slash", 8))
        # 普通格挡 5 关键姿态: 对峙->提刀防御->同接触点相撞->后退下沉->恢复
        # (Meifumado 参考: 灰半透明刀影+接触点小火花+双方分离, 动作克制)
        lo = -3 if en else 0  # 清道夫更低更沉
        gd = [dict(idle),
              K(-2,81+lo,10,0.3,36,112,72,(34,0),(-30,0),sway=4),
              K(-7,76+lo,6,0.35,40,110,56,(32,0),(-36,0),hb=6,sway=10,head=-4),
              K(-13,72+lo,1,0.15,33,103,68,(27,0),(-41,0),hf=8,sway=13,head=6),
              K(-4,84+lo,8,0.15,28,103,40,(31,0),(-33,0),sway=5)]
        save(char, "guard", [draw(pal, p, en) for p in gd])
        # 破防 4 关键姿态(8帧): 防御->重击->武器偏离踉跄->无法行动->恢复
        br = [gd[2],
              K(-15,71+lo,-5,-0.2,29,117,94,(25,0),(-43,0),hf=10,sway=15,head=12),
              K(-23,67+lo,-15,-0.65,7,127,134,(17,0),(-49,0),hf=12,sway=21,head=17),
              K(-25,65+lo,-9,-0.4,1,90,-116,(19,0),(-47,0),hf=7,sway=17,head=19),
              K(-25,64+lo,-7,-0.35,3,88,-108,(20,0),(-46,0),sway=14,head=17),
              K(-20,70+lo,-2,-0.1,12,94,-62,(24,0),(-42,0),sway=10,head=10),
              K(-11,78+lo,5,0.1,22,101,48,(28,0),(-37,0),sway=6,head=4),
              dict(idle)]
        save(char, "break", [draw(pal, p, en) for p in br])
        # 步行逼近/后撤/换带: 双脚交替, 支撑脚接地
        walk = []
        for i in range(8):
            ph = i/8*2*math.pi
            ff = (30+20*math.sin(ph), max(0.0, 12*math.sin(ph+math.pi/2)) if math.sin(ph) > 0 else 0)
            fb = (-30+20*math.sin(ph+math.pi), max(0.0, 12*math.sin(ph+3*math.pi/2)) if math.sin(ph+math.pi) > 0 else 0)
            walk.append(K(0, 84-2*abs(math.cos(ph)), 10, 0.15*math.sin(ph), 24, 100, 34, ff, fb,
                          hf=6 if ff[1] > 2 else 0, hb=6 if fb[1] > 2 else 0, sway=5))
        save(char, "walk", [draw(pal, p, en) for p in walk])
        # 受击: 轻/重后仰踉跄
        hit = [K(-8,82,-6,-0.3,10,104,66,(30,0),(-34,0),hf=6,sway=8,head=10),
               K(-14,79,-12,-0.5,0,100,88,(26,0),(-42,0),hf=9,sway=12,head=14),
               K(-8,82,-4,-0.2,14,102,52,(30,0),(-36,0),sway=7,head=6), dict(idle)]
        save(char, "hit", [draw(pal, p, en) for p in hit])
        save(char, "down", [draw(pal, idle, en, down=t) for t in (0.25, 0.55, 0.85, 1.0)])
        save(char, "getup", [draw(pal, idle, en, down=t) for t in (0.85, 0.5, 0.2, 0.0)])

if __name__ == "__main__":
    main()
