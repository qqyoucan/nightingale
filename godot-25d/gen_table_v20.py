#!/usr/bin/env python3
"""v20 餐桌传教士：Hao 定回 v3 样图 C 体位（pose-study v3），
只保证女人头部朝向正确后进下一 part。
- 几何按 v3 C：女人仰躺、丰满大腿对角朝上、小腿微弯垂向男人身后、
  髋与躯干一体化；男人站桌端前倾压近、双手扶大腿。
- 女人头部：侧脸朝上（额-鼻-唇-下巴轮廓在上缘、脸朝天花板，
  不朝男人），黑长直垂向桌面西侧。
- 男女同比例同尺度、Hao 裸体无蓝色围巾、脚尖朝她；
  男女双手完整（手指可见）；女人绷脚尖朝上；无骨骼/关节线。
组合坐标 230x168：女人帧裁 0..152，男人帧裁 73..193（120 宽），
与 v19 画布/相对位置一致，main.gd 不改。
"""
import math
from PIL import Image, ImageDraw, ImageFont

SS = 3  # 超采样后 NEAREST 缩回，保持像素块面
SK, SKD, SKL = (233,192,163,255), (201,143,111,255), (246,212,186,255)
MSK, MSKD, MSKL = (198,150,110,255), (160,110,76,255), (218,174,134,255)
HAIR, HAIRD, HAIRL = (18,18,28,255), (10,10,16,255), (44,44,62,255)
EYE = (80,255,190,255)
HERO_DX = 73

def S(p): return (p[0]*SS, p[1]*SS)
def limb(d, pts, widths, col):
    pts = [S(p) for p in pts]; widths = [w*SS for w in widths]
    for i in range(len(pts)-1):
        (x1,y1),(x2,y2) = pts[i], pts[i+1]; w1,w2 = widths[i], widths[i+1]
        a = math.atan2(y2-y1, x2-x1); px,py = -math.sin(a), math.cos(a)
        d.polygon([(x1+px*w1/2,y1+py*w1/2),(x2+px*w2/2,y2+py*w2/2),
                   (x2-px*w2/2,y2-py*w2/2),(x1-px*w1/2,y1-py*w1/2)], fill=col)
    for (x,y),w in zip(pts,widths):
        d.ellipse([x-w/2,y-w/2,x+w/2,y+w/2], fill=col)
def poly(d, pts, col): d.polygon([S(p) for p in pts], fill=col)
def ell(d, box, col): d.ellipse([box[0]*SS,box[1]*SS,box[2]*SS,box[3]*SS], fill=col)
def hand(d, x, y, col, ang):
    """完整手掌+四指+拇指。"""
    ell(d, [x-5,y-4,x+5,y+4], col)
    for off in (-3.6,-1.2,1.2,3.6):
        a = ang + off*0.05
        bx, by = x+math.cos(ang+math.pi/2)*off, y+math.sin(ang+math.pi/2)*off
        ln = 8 - abs(off)*0.5
        limb(d, [(bx,by),(bx+math.cos(a)*ln, by+math.sin(a)*ln)], [2.6,1.9], col)
    a = ang + 0.9
    limb(d, [(x,y),(x+math.cos(a)*6, y+math.sin(a)*6)], [2.8,2.0], col)
def mfoot(d, ankle, col):
    ax, ay = ankle  # 脚尖朝西（朝她），脚跟东，平踩
    poly(d, [(ax+6,ay-4),(ax+7,ay+3),(ax-13,ay+4),(ax-14,ay),(ax-5,ay-3)], col)

def combined(f):
    """返回 (woman_img, hero_img, comp_img) 均为目标尺寸。"""
    ph = f/8.0*math.tau
    thrust = math.sin(ph)*2.6          # 男人髋前后
    slide = math.sin(ph)*1.8           # 她被推动
    bob = -abs(math.sin(ph))*1.2
    bb = -abs(math.sin(ph-0.7))*1.6    # 乳房滞后
    W = Image.new("RGBA", (230*SS,168*SS), (0,0,0,0)); dw = ImageDraw.Draw(W)
    H = Image.new("RGBA", (230*SS,168*SS), (0,0,0,0)); dh = ImageDraw.Draw(H)
    s, t = slide, thrust
    hip = (102+s, 104+bob*0.4)
    # ---- 男人（后层）C 前倾压近：肩在骨盆东侧上方、头低看她 ----
    pelvis = (130-t, 90+bob); shoulder = (146-t*0.5, 44+bob)
    limb(dh, [pelvis,(142,126),(150,158)], [17,12,8], MSKD); mfoot(dh,(150,158),MSKD)  # 远腿
    # 远臂 -> 远大腿
    limb(dh, [(shoulder[0]-3,shoulder[1]+3),(126-t*0.3,68+bob),(114+s,76+bob)], [10,8,6], MSKD)
    # 躯干：胸宽腰收，无围巾
    poly(dh, [(shoulder[0]-13,shoulder[1]-3),(shoulder[0]+12,shoulder[1]+1),
              (shoulder[0]+11,shoulder[1]+30),(pelvis[0]+11,pelvis[1]+7),
              (pelvis[0]+2,pelvis[1]+12),(pelvis[0]-11,pelvis[1]+8),
              (shoulder[0]-13,shoulder[1]+28)], MSK)
    ell(dh, [shoulder[0]-13,shoulder[1]-7,shoulder[0]+13,shoulder[1]+17], MSKL)  # 胸
    ell(dh, [pelvis[0]-12,pelvis[1]-8,pelvis[0]+13,pelvis[1]+12], MSK)           # 骨盆
    limb(dh, [pelvis,(124-t*0.3,126),(130,158)], [18,12,8], MSK); mfoot(dh,(130,158),MSK)  # 近腿
    # 近臂肘外展 -> 近大腿
    limb(dh, [(shoulder[0]+1,shoulder[1]+5),(164-t*0.3,70+bob),(124+s,82+bob)], [11,9,6.5], MSKD)
    limb(dh, [(shoulder[0]+1,shoulder[1]+5),(164-t*0.3,70+bob),(124+s,82+bob)], [9,7,5.5], MSK)
    # 颈+头面朝西低头，绿眼，无围巾
    hx, hy = 142-t*0.5, 26+bob
    limb(dh, [(shoulder[0]-2,shoulder[1]-2),(hx+2,hy+12)], [11,10], MSK)
    poly(dh, [(hx+11,hy+13),(hx+12,hy-5),(hx+3,hy-15),(hx-8,hy-13),
              (hx-12,hy-4),(hx-14,hy+1),(hx-11,hy+3),(hx-12,hy+8),
              (hx-6,hy+14),(hx+3,hy+15)], MSK)
    poly(dh, [(hx+13,hy+9),(hx+12,hy-9),(hx+1,hy-16),(hx-10,hy-14),
              (hx-13,hy-7),(hx-5,hy-9),(hx+3,hy-7),(hx+6,hy+2),(hx+8,hy+13)], HAIR)
    ell(dh, [hx-10,hy+1,hx-6.5,hy+4.5], EYE)
    # ---- 女人（前层）----
    # 远腿：大腿对角朝上、小腿微弯垂向身后、绷脚尖朝上
    limb(dw, [(98+s,106+bob*0.4),(122+s,56+bob),(146+s,76+bob)], [19,12,7.5], SKD)
    limb(dw, [(146+s,76+bob),(150+s,64+bob)], [6,3.4], SKD)  # 脚尖朝上
    # 远臂抓桌沿，手完整
    limb(dw, [(48+s,104+bob),(42+s,114),(40+s,120)], [8.5,6.5,5], SKD)
    hand(dw, 39+s, 122, SKD, math.pi*0.95)
    # 躯干仰躺一体化：肩-胸-腹-骨盆一团块，背贴桌面 y116
    poly(dw, [(42+s,116),(44+s,101+bob),(60+s,95+bob),(82+s,96+bob),
              (100+s,95+bob),(112+s,101+bob),(113+s,112),(104+s,117),
              (66+s,117),(48+s,117)], SK)
    ell(dw, [84+s,89+bob,116+s,118], SK)        # 骨盆与躯干/大腿根一体
    ell(dw, [90+s,91+bob,108+s,107+bob], SKL)
    ell(dw, [53+s,89+bb,74+s,104+bob], SK)      # 乳房向上体积
    ell(dw, [56+s,88+bb,64+s,95+bb], SKL)
    # 近臂扶髋，手完整
    limb(dw, [(50+s,103+bob),(66+s,113),(86+s,109+bob)], [9,7,5], SK)
    hand(dw, 89+s, 108+bob, SK, -0.25)
    # 近腿：丰满大腿对角朝上、小腿微弯、绷脚尖朝上
    limb(dw, [hip,(130+s,60+bob),(150+s,82+bob)], [21,13,8], SK)
    limb(dw, [(108+s,96+bob),(126+s,66+bob)], [6,3], SKL)  # 大腿体积光，非骨骼线
    limb(dw, [(150+s,82+bob),(151+s,68+bob)], [6.5,3.6], SK)  # 脚尖朝上
    # 头部：侧脸朝上。颈连肩，脸轮廓在上缘：额(西高)->鼻尖(最高)->唇->下巴(东)
    limb(dw, [(44+s,104+bob),(36+s,102+bob)], [13,14], SK)  # 颈
    # 黑长直：发团在头西/下侧，垂向桌面，不遮朝上的脸
    poly(dw, [(14+s,116),(15+s,94+bob),(24+s,84+bob),(34+s,86+bob),
              (30+s,98+bob),(26+s,112),(20+s,124)], HAIR)
    for i,dx in enumerate((-2,4,10)):
        limb(dw, [(22+s+dx,108),(14+s+dx*1.4,130+(i%2)*5)], [6,2.6], HAIR if i%2 else HAIRD)
    # 脸：仰躺侧面朝天花板（不朝男人/东）
    poly(dw, [(22+s,108+bob),(21+s,96+bob),(25+s,87+bob),   # 后脑->额
              (30+s,85+bob),(34+s,83+bob),                  # 额->鼻梁
              (37+s,85+bob),(36+s,88+bob),(40+s,89+bob),    # 鼻尖圆润->唇
              (38+s,91+bob),(43+s,93+bob),                  # 唇->下巴
              (42+s,97+bob),(46+s,104+bob),(38+s,110+bob),(27+s,111+bob)], SK)
    ell(dw, [24+s,88+bob,44+s,108+bob], SK)
    # 刘海压额西侧，脸朝上不遮
    poly(dw, [(20+s,104+bob),(21+s,90+bob),(27+s,84+bob),(31+s,86+bob),
              (26+s,92+bob),(25+s,102+bob)], HAIR)
    limb(dw, [(24+s,88+bob),(22+s,106+bob)], [3.6,2.6], HAIRL)
    # 闭眼（朝上脸的上侧）+ 张口 + 腮红
    limb(dw, [(30+s,90+bob),(35+s,89+bob)], [1.8,1.8], (70,48,44,255))
    ell(dw, [38.5+s,89+bob,41.5+s,91.5+bob], (150,62,62,255))
    ell(dw, [27+s,94+bob,33+s,98+bob], (240,168,148,255))
    # 男双手扶大腿（前层，手指包裹）
    hand(dw, 112+s, 78+bob, MSKD, -0.5)   # 远手扶远大腿
    hand(dw, 120+s, 84+bob, MSKL, -0.45)  # 近手扶近大腿
    def down(im): return im.resize((230,168), Image.NEAREST)
    Wd, Hd = down(W), down(H)
    comp = Image.new("RGBA",(230,168),(38,42,58,255))
    cd = ImageDraw.Draw(comp)
    cd.rectangle([0,164,230,168], fill=(74,52,38,255))
    cd.rectangle([8,116,150,121], fill=(122,84,54,255))
    cd.rectangle([16,121,22,164], fill=(90,60,38,255))
    cd.rectangle([132,121,138,164], fill=(90,60,38,255))
    comp.alpha_composite(Hd); comp.alpha_composite(Wd)
    return Wd.crop((0,0,152,168)), Hd.crop((HERO_DX,0,HERO_DX+120,168)), comp

if __name__ == "__main__":
    comps = []
    for f in range(8):
        w,h,c = combined(f)
        w.save(f"assets/woman-table-{f}.png"); h.save(f"assets/hero-table-{f}.png")
        comps.append(c)
    font = ImageFont.truetype("/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc", 22)
    sheet = Image.new("RGBA",(920,764),(16,18,26,255)); sd = ImageDraw.Draw(sheet)
    for i,f in enumerate((0,2,4,6)):
        x,y = (i%2)*460,(i//2)*382
        sheet.alpha_composite(comps[f].resize((460,336),Image.NEAREST),(x,y+30))
        sd.text((x+12,y+4),f"frame{f} v3-C 侧脸朝上",
                fill=(226,232,244,255),font=font)
    sheet.save("v20-table-closeup.png")
    # 头部朝向放大确认（frame0 头部裁切 x8）
    head = comps[0].crop((0,64,76,140)).resize((608,608),Image.NEAREST)
    head.save("v20-head-zoom.png")
    comps[0].save("v20-table-comp.png")
    print("v20 table frames written")
