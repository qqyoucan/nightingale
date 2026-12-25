#!/usr/bin/env python3
"""C2: contractguard/reclaimworker专属战斗帧。
以统筹包探索帧(本人外形)为底, 逐动作做全身姿态变换(倾斜/沉身/前冲/倒地)
+武器层动画(勤务员短警棍挥击弧 / R-09厚重机械前臂拳击), 不用其他角色帧。
输出 assets/btp-<who>-<act>-<i>.png 160x112 脚底104 + riml/rimr掩模。
"""
import math, os, shutil
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, "nightingale_ch01_assault_v1/assets")
OUT = os.path.join(ROOT, "assets")
FRAME_N = {"idle":2,"stance":12,"slash":12,"heavy":12,"heavyhit":12,"heavymiss":12,
 "heavyparried":12,"parry":12,"sidestep":12,"thrust":6,"counter":8,"guard":5,
 "break":8,"walk":8,"hit":4,"down":4,"getup":4}

def load(who, act, i):
    return Image.open(os.path.join(SRC, f"{who}-{act}-{i}.png")).convert("RGBA")

def body(who, pose="idle", idx=0):
    im = load(who, pose, idx % 8)
    bb = im.getbbox(); im = im.crop(bb)
    h = 78 if who == "contractguard" else 76
    w = max(1, round(im.width * h / im.height))
    return im.resize((w, h), Image.NEAREST)

def place(canvas, spr, cx=80, foot=104, rot=0.0, squash=1.0, dx=0, dy=0):
    s = spr
    if squash != 1.0:
        s = s.resize((s.width, max(1, round(s.height*squash))), Image.NEAREST)
    if rot:
        s = s.rotate(rot, resample=Image.NEAREST, expand=True)
    canvas.alpha_composite(s, (round(cx - s.width/2 + dx), round(foot - s.height + dy)))
    return canvas

def weapon(draw, who, hand, ang_deg, length=30):
    """ang: 0=向前水平, -90=上举, 70=下劈"""
    a = math.radians(ang_deg)
    tip = (hand[0] + length*math.cos(a), hand[1] + length*math.sin(a))
    if who == "contractguard":  # 短警棍: 深灰棍身+橙袖章色握把
        draw.line([hand, tip], fill=(38,40,46,255), width=5)
        draw.line([hand, tip], fill=(92,98,108,255), width=2)
        draw.ellipse([tip[0]-3,tip[1]-3,tip[0]+3,tip[1]+3], fill=(52,55,62,255))
        gx = hand[0]+6*math.cos(a); gy = hand[1]+6*math.sin(a)
        draw.line([hand,(gx,gy)], fill=(196,104,44,255), width=6)
    else:  # R-09机械前臂: 厚碳灰臂节+关节+拳
        length = round(length*0.82)
        tip = (hand[0] + length*math.cos(a), hand[1] + length*math.sin(a))
        shoulder = (hand[0]-7, hand[1]-13)
        draw.line([shoulder, hand], fill=(74,80,78,255), width=8)  # 上臂连肩
        mid = (hand[0]+length*0.55*math.cos(a), hand[1]+length*0.55*math.sin(a))
        draw.line([hand, mid], fill=(52,56,60,255), width=12)
        draw.line([hand, mid], fill=(96,104,108,255), width=4)
        draw.line([mid, tip], fill=(40,44,48,255), width=10)
        draw.ellipse([mid[0]-4,mid[1]-4,mid[0]+4,mid[1]+4], fill=(118,126,128,255))
        draw.ellipse([tip[0]-6,tip[1]-6,tip[0]+6,tip[1]+6], fill=(62,68,72,255))
        draw.ellipse([tip[0]-3,tip[1]-3,tip[0]+3,tip[1]+3], fill=(126,134,136,255))
    return tip

def frame(who, act, i, n):
    p = i / max(1, n-1)  # 0..1
    c = Image.new("RGBA", (160,112), (0,0,0,0))
    d = ImageDraw.Draw(c)
    spr = body(who, "walk" if act=="walk" else "idle", i)
    # 默认手部位置(胸前偏前)
    hand = (92, 62)
    if act in ("idle",):
        place(c, spr, dy=round(math.sin(p*math.pi)*1))
        weapon(d, who, (90,70), 65, 24)
    elif act == "stance":
        place(c, spr, squash=0.96, rot=-4+2*math.sin(p*math.pi*2))
        weapon(d, who, hand, -35+8*math.sin(p*math.pi*2), 28)
    elif act == "walk":
        place(c, spr)
        weapon(d, who, (90,70), 60, 24)
    elif act == "slash":  # 横挥: 上举->横扫->余势
        ang = -110 + 190*(p*p*(3-2*p))
        place(c, spr, rot=6-16*p, dx=round(10*math.sin(p*math.pi)), squash=0.97)
        weapon(d, who, (92+round(6*math.sin(p*math.pi)), 58), ang, 32)
    elif act == "thrust":  # 前戳/直拳
        ext = math.sin(min(1,p*1.15)*math.pi)
        place(c, spr, rot=-10*ext, dx=round(12*ext), squash=0.96)
        weapon(d, who, (92+round(10*ext), 60), -4, 22+round(14*ext))
    elif act == "counter":
        ang = 60 - 150*(p*p*(3-2*p))
        place(c, spr, rot=8-18*p, dx=round(12*math.sin(p*math.pi)))
        weapon(d, who, (92,58), ang, 32)
    elif act.startswith("heavy"):
        if act == "heavy":  # 蓄势上举->下劈(接触约p=0.88)
            if p < 0.55:
                q=p/0.55; ang=-30-85*q; rot=6*q; sq=1-0.05*q; dx=-4*q
            else:
                q=(p-0.55)/0.45; ang=-115+185*(q*q); rot=6-20*q; sq=0.95+0.03*q; dx=-4+16*q
            place(c, spr, rot=rot, squash=sq, dx=round(dx))
            weapon(d, who, (92+round(dx),56), ang, 34)
        elif act == "heavyhit":  # 砸中: 沉身压住
            place(c, spr, rot=-14+4*p, squash=0.93+0.03*p, dx=12-round(4*p))
            weapon(d, who, (100,62), 68-14*p, 34)
        elif act == "heavymiss":  # 落空: 前扑踉跄
            place(c, spr, rot=-18+10*p, squash=0.92, dx=14-round(8*p), dy=round(3*math.sin(p*math.pi)))
            weapon(d, who, (102,66), 78-30*p, 34)
        else:  # heavyparried: 被格开后仰
            place(c, spr, rot=14-8*p, dx=-10+round(6*p))
            weapon(d, who, (86,54), -70+40*p, 32)
    elif act == "guard":  # 武器竖在身前格挡, 沉降
        place(c, spr, squash=0.95, rot=-3, dx=-2)
        weapon(d, who, (96,74-round(6*math.sin(p*math.pi))), -82, 34)
    elif act == "parry":
        ang = -60 + 70*math.sin(p*math.pi)
        place(c, spr, rot=-6+8*p, dx=round(6*math.sin(p*math.pi)))
        weapon(d, who, (94,60), ang, 32)
    elif act == "sidestep":  # 侧闪: 降重心后撤
        ext = math.sin(p*math.pi)
        place(c, spr, rot=12*ext, squash=1-0.10*ext, dx=-round(16*ext), dy=round(2*ext))
        weapon(d, who, (90-round(12*ext),64), 40, 26)
    elif act == "hit":  # 受击后仰
        ext = math.sin(min(1,p*1.2)*math.pi)
        place(c, spr, rot=16*ext, dx=-round(10*ext))
        weapon(d, who, (88-round(8*ext),66), 75, 24)
    elif act == "break":  # 破防: 武器被荡开, 踉跄
        place(c, spr, rot=18-10*p, squash=0.94, dx=-12+round(6*p), dy=round(3*math.sin(p*math.pi)))
        weapon(d, who, (84,52), -120+50*p, 30)
    elif act == "down":  # 倒地: 旋转躺平
        rot = -82*(p*p*(3-2*p))
        place(c, spr, rot=rot, cx=80+round(14*p), foot=104, dy=round(6*p))
        if p < 0.6:
            weapon(d, who, (92,64), 80, 24)
    elif act == "getup":
        rot = -82*(1-p)*(1-p)
        place(c, spr, rot=rot, cx=94-round(14*p), squash=0.92+0.08*p)
        weapon(d, who, (90,68), 65, 24)
    else:
        place(c, spr); weapon(d, who, hand, 40, 28)
    return c

def rim(im, side):
    a = im.split()[3]
    out = Image.new("RGBA", im.size, (0,0,0,0))
    px = a.load(); op = out.load()
    for y in range(im.height):
        xs = [x for x in range(im.width) if px[x,y] > 40]
        if not xs: continue
        edge = xs[:2] if side=="l" else xs[-2:]
        for x in edge: op[x,y] = (255,255,255,255)
    return out

for who in ("contractguard","reclaimworker"):
    # 探索帧入assets(办公楼站位)
    for act in ("idle","walk"):
        for i in range(8):
            shutil.copy(os.path.join(SRC,f"{who}-{act}-{i}.png"),
                        os.path.join(OUT,f"{who}-{act}-{i}.png"))
    total=0
    for act,n in FRAME_N.items():
        for i in range(n):
            im = frame(who, act, i, n)
            base = os.path.join(OUT, f"btp-{who}-{act}-{i}")
            im.save(base+".png")
            rim(im,"l").save(base+"-riml.png"); rim(im,"r").save(base+"-rimr.png")
            total+=1
    # death 4帧(=down末段)
    for i in range(4):
        im = frame(who,"down",2+i,6)
        base = os.path.join(OUT, f"btp-{who}-death-{i}")
        im.save(base+".png"); rim(im,"l").save(base+"-riml.png"); rim(im,"r").save(base+"-rimr.png")
    print(who, total, "battle frames + death4")
print("done")
