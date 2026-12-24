#!/usr/bin/env python3
# [护栏 Hao 2026-12-24] 人物帧大包已接入, 禁止旧生成器覆盖新素材。
# 确需回滚旧帧时用 assets-characters-v1/backup-old-assets/ 备份, 不要重跑本脚本;
# 实在要跑须显式 NIGHTINGALE_ALLOW_OLD_CHAR_GEN=1 并先备份 assets/。
import os as _os
if _os.environ.get("NIGHTINGALE_ALLOW_OLD_CHAR_GEN") != "1":
    raise SystemExit("已拦截: 旧人物生成器禁止覆盖人物帧大包素材 (见 docs/10_人物帧接入.md)")
"""P2-1 战斗帧生成：主角(长外套蓝围巾太刀) + 清道夫(头盔面甲电击棍)
128x168 画布, pixel_size 0.012, 全招式姿势参数化绘制(填充块面,非骨骼线)。
招式: idle/slash(袈裟)/low(逆袈裟)/thrust(突刺)/heavy(破势)/guard/dodge/
counter(反击)/breathe/hit/stagger/down/win, 攻击招 3 帧(蓄势/命中/收招)。
"""
import math, os
from PIL import Image, ImageDraw

W, H = 128, 168
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "assets")

HERO = dict(coat=(35,42,54), coat_d=(22,27,36), coat_l=(52,63,80),
    pants=(24,28,36), pants_d=(16,19,25), skin=(201,161,134), skin_d=(164,124,98),
    hair=(18,20,26), scarf=(46,111,216), scarf_d=(30,74,150),
    boot=(14,15,18), blade=(223,232,242), blade_d=(150,168,190),
    grip=(24,32,58), eye=(90,255,170), accent=(46,111,216))
ENEMY = dict(coat=(44,47,51), coat_d=(28,30,33), coat_l=(66,72,78),
    pants=(32,34,36), pants_d=(20,21,23), skin=(150,120,96), skin_d=(116,90,70),
    hair=(30,30,32), scarf=(120,52,40), scarf_d=(84,36,28),
    boot=(16,16,17), blade=(52,54,58), blade_d=(30,31,34),
    grip=(18,18,20), eye=(255,64,48), accent=(200,90,40))

def limb(d, a, b, w0, w1, col):
    ax, ay = a; bx, by = b
    dx, dy = bx-ax, by-ay; L = max(math.hypot(dx, dy), 1)
    nx, ny = -dy/L, dx/L
    d.polygon([(ax+nx*w0, ay+ny*w0), (ax-nx*w0, ay-ny*w0),
               (bx-nx*w1, by-ny*w1), (bx+nx*w1, by+ny*w1)], fill=col)
    d.ellipse([ax-w0, ay-w0, ax+w0, ay+w0], fill=col)
    d.ellipse([bx-w1, by-w1, bx+w1, by+w1], fill=col)

def blade(d, hand, ang_deg, length, pal, thick=2.6, baton=False):
    a = math.radians(ang_deg)
    tip = (hand[0]+math.cos(a)*length, hand[1]+math.sin(a)*length)
    # 柄
    back = (hand[0]-math.cos(a)*10, hand[1]-math.sin(a)*10)
    limb(d, back, hand, 3.2, 3.2, pal['grip'])
    if baton:
        limb(d, hand, tip, 4.2, 3.4, pal['blade'])
        d.ellipse([tip[0]-4, tip[1]-4, tip[0]+4, tip[1]+4], fill=(120,220,255))
        d.ellipse([tip[0]-2, tip[1]-2, tip[0]+2, tip[1]+2], fill=(230,250,255))
    else:
        # 刀身: 带弧度双边
        mx = hand[0]+math.cos(a)*length*0.55 - math.sin(a)*3
        my = hand[1]+math.sin(a)*length*0.55 + math.cos(a)*3
        nx, ny = -math.sin(a), math.cos(a)
        d.polygon([(hand[0]+nx*thick, hand[1]+ny*thick),
                   (mx+nx*thick*0.8, my+ny*thick*0.8), tip,
                   (mx-nx*thick*0.8, my-ny*thick*0.8),
                   (hand[0]-nx*thick, hand[1]-ny*thick)], fill=pal['blade'])
        d.line([hand, tip], fill=(255,255,255), width=1)
        # 护手
        d.line([(hand[0]+nx*6, hand[1]+ny*6), (hand[0]-nx*6, hand[1]-ny*6)],
               fill=(90,80,60), width=3)
    return tip

# 姿势: hip,sh(肩),head,kf,ff(前膝/脚),kb,fb,ef,hf(前肘/手),eb,hb,ang(刀角,0=右,-90=上),coat(外套摆),lean
POSES = {
 'idle-0': dict(hip=(56,92),sh=(60,54),head=(64,36),kf=(70,122),ff=(80,158),kb=(44,120),fb=(34,158),ef=(74,74),hf=(84,88),eb=(48,76),hb=(58,90),ang=-24,coat=6),
 'idle-1': dict(hip=(56,93),sh=(60,55),head=(64,37),kf=(70,122),ff=(80,158),kb=(44,120),fb=(34,158),ef=(74,75),hf=(84,90),eb=(48,77),hb=(58,91),ang=-20,coat=7),
 'slash-0': dict(hip=(54,92),sh=(56,54),head=(60,36),kf=(68,122),ff=(78,158),kb=(42,120),fb=(30,158),ef=(44,40),hf=(50,26),eb=(52,70),hb=(46,44),ang=-128,coat=10),
 'slash-1': dict(hip=(62,90),sh=(68,54),head=(72,37),kf=(78,120),ff=(90,158),kb=(46,118),fb=(30,156),ef=(86,62),hf=(96,74),eb=(56,72),hb=(70,84),ang=38,coat=16),
 'slash-2': dict(hip=(60,92),sh=(64,56),head=(68,39),kf=(74,122),ff=(86,158),kb=(44,120),fb=(30,158),ef=(80,84),hf=(88,104),eb=(52,76),hb=(64,92),ang=66,coat=12),
 'low-0': dict(hip=(54,94),sh=(56,56),head=(60,38),kf=(68,124),ff=(78,158),kb=(42,122),fb=(30,158),ef=(44,88),hf=(40,104),eb=(50,78),hb=(48,98),ang=150,coat=8),
 'low-1': dict(hip=(60,100),sh=(66,64),head=(70,47),kf=(80,128),ff=(94,158),kb=(44,124),fb=(28,156),ef=(86,106),hf=(98,122),eb=(54,86),hb=(68,102),ang=14,coat=18),
 'low-2': dict(hip=(58,96),sh=(62,60),head=(66,43),kf=(74,124),ff=(86,158),kb=(44,122),fb=(30,158),ef=(82,96),hf=(92,86),eb=(52,80),hb=(64,94),ang=-38,coat=12),
 'thrust-0': dict(hip=(54,92),sh=(57,55),head=(61,37),kf=(68,122),ff=(78,158),kb=(42,120),fb=(30,158),ef=(44,68),hf=(48,80),eb=(50,74),hb=(44,90),ang=172,coat=8),
 'thrust-1': dict(hip=(66,90),sh=(74,56),head=(79,39),kf=(86,118),ff=(100,158),kb=(48,116),fb=(24,154),ef=(90,60),hf=(102,58),eb=(60,74),hb=(72,88),ang=-4,coat=20),
 'thrust-2': dict(hip=(60,92),sh=(65,56),head=(69,39),kf=(76,122),ff=(88,158),kb=(44,120),fb=(30,158),ef=(84,72),hf=(92,84),eb=(54,76),hb=(66,90),ang=18,coat=12),
 'heavy-0': dict(hip=(54,94),sh=(56,56),head=(59,40),kf=(68,124),ff=(78,158),kb=(42,122),fb=(28,158),ef=(48,34),hf=(54,20),eb=(44,44),hb=(48,28),ang=-96,coat=10),
 'heavy-1': dict(hip=(62,102),sh=(70,68),head=(75,52),kf=(82,130),ff=(96,158),kb=(46,126),fb=(28,156),ef=(88,102),hf=(98,126),eb=(58,90),hb=(74,106),ang=72,coat=22),
 'heavy-2': dict(hip=(60,98),sh=(65,64),head=(69,48),kf=(76,126),ff=(88,158),kb=(44,124),fb=(30,158),ef=(84,112),hf=(92,134),eb=(54,84),hb=(66,98),ang=84,coat=14),
 'guard-0': dict(hip=(55,93),sh=(58,55),head=(62,37),kf=(68,122),ff=(78,158),kb=(43,120),fb=(32,158),ef=(72,76),hf=(80,88),eb=(50,74),hb=(62,84),ang=-78,coat=6),
 'guard-1': dict(hip=(55,94),sh=(58,56),head=(62,38),kf=(68,122),ff=(78,158),kb=(43,120),fb=(32,158),ef=(72,77),hf=(80,90),eb=(50,75),hb=(62,86),ang=-72,coat=7),
 'dodge-0': dict(hip=(46,94),sh=(44,58),head=(42,40),kf=(58,124),ff=(66,158),kb=(34,122),fb=(20,156),ef=(58,78),hf=(64,96),eb=(36,80),hb=(44,96),ang=58,coat=14),
 'dodge-1': dict(hip=(42,96),sh=(38,62),head=(35,45),kf=(54,126),ff=(64,158),kb=(30,124),fb=(16,154),ef=(52,84),hf=(56,104),eb=(30,86),hb=(38,102),ang=76,coat=18),
 'counter-0': dict(hip=(56,92),sh=(60,54),head=(64,36),kf=(70,122),ff=(80,158),kb=(44,120),fb=(34,158),ef=(78,64),hf=(88,66),eb=(50,74),hb=(64,82),ang=-52,coat=8),
 'counter-1': dict(hip=(64,90),sh=(72,55),head=(77,38),kf=(84,118),ff=(98,158),kb=(47,116),fb=(25,154),ef=(90,58),hf=(102,54),eb=(58,72),hb=(70,86),ang=-14,coat=20),
 'counter-2': dict(hip=(60,92),sh=(65,56),head=(69,39),kf=(76,122),ff=(88,158),kb=(44,120),fb=(30,158),ef=(84,76),hf=(90,94),eb=(54,76),hb=(66,90),ang=30,coat=12),
 'breathe-0': dict(hip=(56,92),sh=(59,53),head=(63,35),kf=(69,122),ff=(79,158),kb=(44,120),fb=(34,158),ef=(70,80),hf=(76,100),eb=(48,78),hb=(56,96),ang=82,coat=5),
 'breathe-1': dict(hip=(56,91),sh=(59,52),head=(63,34),kf=(69,122),ff=(79,158),kb=(44,120),fb=(34,158),ef=(70,79),hf=(76,99),eb=(48,77),hb=(56,95),ang=80,coat=5),
 'hit-0': dict(hip=(50,94),sh=(48,58),head=(44,40),kf=(62,124),ff=(72,158),kb=(38,122),fb=(24,156),ef=(60,84),hf=(66,104),eb=(38,72),hb=(34,88),ang=64,coat=16),
 'hit-1': dict(hip=(52,95),sh=(52,60),head=(49,43),kf=(64,124),ff=(74,158),kb=(40,122),fb=(26,158),ef=(64,88),hf=(70,106),eb=(42,76),hb=(40,92),ang=52,coat=12),
 'stagger-0': dict(hip=(54,112),sh=(56,76),head=(58,60),kf=(72,136),ff=(84,158),kb=(46,142),fb=(38,158),ef=(72,108),hf=(80,132),eb=(46,96),hb=(48,116),ang=86,coat=8),
 'stagger-1': dict(hip=(54,114),sh=(55,79),head=(56,64),kf=(72,136),ff=(84,158),kb=(46,142),fb=(38,158),ef=(72,110),hf=(80,134),eb=(46,99),hb=(48,119),ang=88,coat=8),
 'win-0': dict(hip=(56,92),sh=(60,54),head=(64,36),kf=(69,122),ff=(78,158),kb=(45,120),fb=(36,158),ef=(72,66),hf=(78,52),eb=(48,78),hb=(54,94),ang=158,coat=6),
}

def draw_figure(pal, pose, enemy=False):
    img = Image.new("RGBA", (W, H), (0,0,0,0))
    d = ImageDraw.Draw(img)
    p = POSES[pose]
    hip, sh, head = p['hip'], p['sh'], p['head']
    # 后腿/后臂
    limb(d, hip, p['kb'], 10, 7.5, pal['pants_d']); limb(d, p['kb'], p['fb'], 7.5, 5.5, pal['pants_d'])
    limb(d, p['fb'], (p['fb'][0]+11, 160), 4.5, 4, pal['boot'])
    # 外套下摆(身后飘)
    flare = p['coat']
    d.polygon([(hip[0]-12, hip[1]-6), (hip[0]+12, hip[1]-4),
               (hip[0]+8, hip[1]+34), (hip[0]-16-flare, hip[1]+40),
               (hip[0]-14, hip[1]+8)], fill=pal['coat_d'])
    # 前腿
    limb(d, hip, p['kf'], 10.5, 8, pal['pants']); limb(d, p['kf'], p['ff'], 8, 5.5, pal['pants'])
    limb(d, p['ff'], (p['ff'][0]+12, 160), 4.5, 4, pal['boot'])
    d.line([p['kf'], p['ff']], fill=pal['coat_l'], width=1)
    # 躯干外套
    d.polygon([(sh[0]-13, sh[1]-4), (sh[0]+13, sh[1]-2), (hip[0]+12, hip[1]+10),
               (hip[0]-12, hip[1]+12)], fill=pal['coat'])
    d.polygon([(sh[0]+2, sh[1]-3), (sh[0]+13, sh[1]-2), (hip[0]+12, hip[1]+10),
               (hip[0]+2, hip[1]+11)], fill=pal['coat_l'])
    # 胸甲/衣襟线 + 腰带
    d.line([(sh[0]+4, sh[1]+2), (hip[0]+2, hip[1]+6)], fill=pal['coat_d'], width=2)
    d.line([(hip[0]-12, hip[1]+2), (hip[0]+12, hip[1]+1)], fill=(16,17,20), width=4)
    d.rectangle([hip[0]+1, hip[1]-1, hip[0]+7, hip[1]+4], fill=pal['accent'])
    if enemy:  # 胸甲板 + 橙臂章
        d.polygon([(sh[0]-10, sh[1]+4), (sh[0]+11, sh[1]+5), (sh[0]+9, sh[1]+24),
                   (sh[0]-8, sh[1]+23)], fill=pal['coat_l'])
        d.line([(sh[0]-9, sh[1]+14), (sh[0]+10, sh[1]+15)], fill=pal['coat_d'], width=2)
    # 后臂
    limb(d, (sh[0]-6, sh[1]+4), p['eb'], 7, 5.5, pal['coat_d'])
    limb(d, p['eb'], p['hb'], 5.5, 4.5, pal['coat_d'])
    d.ellipse([p['hb'][0]-4, p['hb'][1]-4, p['hb'][0]+4, p['hb'][1]+4], fill=pal['skin_d'])
    # 头
    hx, hy = head
    limb(d, (sh[0]+2, sh[1]-2), (hx, hy+9), 5, 5, pal['skin_d'])  # 颈
    d.polygon([(hx-8, hy-11), (hx+7, hy-12), (hx+10, hy-2), (hx+8, hy+8),
               (hx+2, hy+13), (hx-5, hy+11), (hx-9, hy+2)], fill=pal['skin'])
    if enemy:  # 头盔+面甲+红目镜
        d.polygon([(hx-10, hy-13), (hx+8, hy-14), (hx+12, hy-4), (hx+11, hy+6),
                   (hx+4, hy+12), (hx-6, hy+11), (hx-11, hy+2)], fill=(38,40,44))
        d.polygon([(hx-10, hy-13), (hx+8, hy-14), (hx+11, hy-7), (hx-10, hy-6)], fill=(58,63,70))
        d.line([(hx-2, hy-1), (hx+10, hy-2)], fill=pal['eye'], width=3)
        d.line([(hx+2, hy+7), (hx+9, hy+6)], fill=(20,20,22), width=2)
        d.line([(hx-8, hy-12), (hx-10, hy+8)], fill=pal['accent'], width=2)
    else:  # 黑发+侧脸+绿眼微光
        d.polygon([(hx-9, hy-12), (hx+7, hy-13), (hx+10, hy-6), (hx+4, hy-8),
                   (hx-2, hy-5), (hx-7, hy-8), (hx-9, hy-2), (hx-10, hy+8),
                   (hx-6, hy+6), (hx-7, hy-4)], fill=pal['hair'])
        d.point((hx+6, hy), fill=pal['eye']); d.point((hx+7, hy), fill=pal['eye'])
        d.line([(hx+8, hy+3), (hx+10, hy+5)], fill=pal['skin_d'], width=1)  # 鼻
    # 围巾(主角蓝/敌人暗红领巾)
    d.polygon([(sh[0]-9, sh[1]-6), (sh[0]+11, sh[1]-7), (sh[0]+12, sh[1]+1),
               (sh[0]-8, sh[1]+2)], fill=pal['scarf'])
    tail = 8 + flare//2
    d.polygon([(sh[0]-8, sh[1]-2), (sh[0]-8-tail, sh[1]+6+flare//3),
               (sh[0]-3-tail, sh[1]+12+flare//3), (sh[0]-2, sh[1]+4)], fill=pal['scarf_d'])
    d.line([(sh[0]-8, sh[1]-4), (sh[0]+11, sh[1]-5)], fill=pal['scarf'], width=2)
    # 前臂+武器
    limb(d, (sh[0]+7, sh[1]+4), p['ef'], 7.5, 6, pal['coat'])
    if enemy:
        d.line([p['ef'], (p['ef'][0]+3, p['ef'][1]+5)], fill=pal['accent'], width=4)
    limb(d, p['ef'], p['hf'], 6, 5, pal['coat'])
    blade(d, p['hf'], p['ang'], 34 if enemy else 60, pal, baton=enemy)
    d.ellipse([p['hf'][0]-4.5, p['hf'][1]-4.5, p['hf'][0]+4.5, p['hf'][1]+4.5], fill=pal['skin'])
    return img

def draw_down(pal, enemy=False):
    img = Image.new("RGBA", (W, H), (0,0,0,0)); d = ImageDraw.Draw(img)
    # 倒地: 身体横躺, 头在左, 腿向右微弯, 武器脱手
    limb(d, (52,146), (82,150), 8, 6, pal['pants_d']); limb(d, (82,150), (108,146), 6, 4.5, pal['pants_d'])
    limb(d, (50,140), (80,138), 8.5, 6.5, pal['pants']); limb(d, (80,138), (104,134), 6.5, 4.5, pal['pants'])
    d.polygon([(24,132), (56,130), (60,148), (26,152)], fill=pal['coat'])
    d.polygon([(24,132), (44,131), (46,150), (26,152)], fill=pal['coat_l'])
    limb(d, (34,138), (16,150), 6, 5, pal['coat_d'])
    d.ellipse([8,128,28,148], fill=pal['skin'] if not enemy else (38,40,44))
    if enemy:
        d.line([(12,136),(24,135)], fill=pal['eye'], width=3)
    else:
        d.polygon([(8,130),(26,128),(28,136),(10,138)], fill=pal['hair'])
    d.polygon([(22,130),(40,129),(40,136),(22,137)], fill=pal['scarf'])
    blade(d, (96,158), 4, 34 if enemy else 50, pal, baton=enemy)
    return img

def fx_arc():
    for i, (r0, a0, a1, alpha) in enumerate([(52,-70,50,200),(58,-55,65,150),(46,-85,35,110)]):
        img = Image.new("RGBA", (128,128), (0,0,0,0)); d = ImageDraw.Draw(img)
        for r in range(r0-16, r0):
            t = (r-(r0-16))/16
            col = (190,225,255,int(alpha*(1-abs(t-0.5)*1.6)))
            d.arc([64-r,64-r,64+r,64+r], a0, a1, fill=col, width=2)
        img.save(os.path.join(OUT, f"bt-arc-{i}.png"))

def fx_misc():
    img = Image.new("RGBA", (32,32), (0,0,0,0)); d = ImageDraw.Draw(img)
    d.ellipse([12,12,20,20], fill=(255,240,200,255))
    for ang in range(0,360,30):
        a=math.radians(ang); L=15 if ang%60==0 else 10
        d.line([(16,16),(16+math.cos(a)*L,16+math.sin(a)*L)], fill=(255,210,110,230), width=2)
    img.save(os.path.join(OUT,"bt-spark.png"))
    img = Image.new("RGBA", (16,16), (0,0,0,0)); d = ImageDraw.Draw(img)
    d.ellipse([4,4,12,12], fill=(190,24,28,255)); d.ellipse([6,5,9,8], fill=(230,70,60,255))
    img.save(os.path.join(OUT,"bt-blood.png"))

if __name__ == "__main__":
    for pose in POSES:
        draw_figure(HERO, pose).save(os.path.join(OUT, f"bt-hero-{pose}.png"))
        draw_figure(ENEMY, pose, enemy=True).save(os.path.join(OUT, f"bt-enemy-{pose}.png"))
    draw_down(HERO).save(os.path.join(OUT,"bt-hero-down-0.png"))
    draw_down(ENEMY, True).save(os.path.join(OUT,"bt-enemy-down-0.png"))
    fx_arc(); fx_misc()
    # 帧表预览
    names = list(POSES.keys())
    sheet = Image.new("RGBA", (128*6, 168*5), (24,28,38,255))
    for i, n in enumerate(names):
        sheet.paste(draw_figure(HERO, n), ((i%6)*128, (i//6)*168), draw_figure(HERO, n))
    sheet.save(os.path.join(os.path.dirname(OUT), "battle-hero-sheet.png"))
    sheet2 = Image.new("RGBA", (128*6, 168*5), (24,28,38,255))
    for i, n in enumerate(names):
        sheet2.paste(draw_figure(ENEMY, n, True), ((i%6)*128, (i//6)*168), draw_figure(ENEMY, n, True))
    sheet2.save(os.path.join(os.path.dirname(OUT), "battle-enemy-sheet.png"))
    print("battle frames:", len(names)*2+2)
