#!/usr/bin/env python3
"""映月模型3候选（不接入游戏）：二次元像素块面，粗大腿/收细小腿/膝踝可辨，
无深色骨骼线，靠体积明暗读形。画布96x168（现版46x84的2倍）。"""
import math
from PIL import Image, ImageDraw, ImageFont

W,H=96,168
def C(r,g,b,a=255): return (r,g,b,a)

CANDS=[
 dict(name="A 柔润长波浪", hair=C(92,52,34), hair_l=C(140,86,52), hair_d=C(58,32,22),
      skin=C(238,190,158), skin_d=C(205,150,118), skin_l=C(252,216,186),
      top=C(168,42,52), top_d=C(120,28,38), bot=C(38,40,58), shoe=C(30,28,34),
      thigh=21, hipw=15, bust=13, hairlen=58, wave=1),
 dict(name="B 冷艳黑长直", hair=C(34,32,44), hair_l=C(74,72,96), hair_d=C(18,17,26),
      skin=C(244,202,172), skin_d=C(212,162,130), skin_l=C(255,226,198),
      top=C(28,96,104), top_d=C(18,64,72), bot=C(24,24,30), shoe=C(16,16,20),
      thigh=19, hipw=13, bust=11, hairlen=70, wave=0),
 dict(name="C 丰润红棕卷发", hair=C(128,58,36), hair_l=C(182,96,56), hair_d=C(84,36,24),
      skin=C(232,176,140), skin_d=C(196,138,104), skin_l=C(248,206,172),
      top=C(226,204,170), top_d=C(186,162,126), bot=C(96,52,44), shoe=C(52,34,28),
      thigh=23, hipw=17, bust=15, hairlen=46, wave=2),
]

def perp(p,q):
    dx,dy=q[0]-p[0],q[1]-p[1]; l=math.hypot(dx,dy) or 1
    return (-dy/l,dx/l)

def limb(d,p,q,w1,w2,col,shade=None):
    """ tapered filled limb, rounded joints, soft shade stripe on one side """
    nx,ny=perp(p,q)
    poly=[(p[0]+nx*w1/2,p[1]+ny*w1/2),(q[0]+nx*w2/2,q[1]+ny*w2/2),
          (q[0]-nx*w2/2,q[1]-ny*w2/2),(p[0]-nx*w1/2,p[1]-ny*w1/2)]
    d.polygon(poly,fill=col)
    d.ellipse([p[0]-w1/2,p[1]-w1/2,p[0]+w1/2,p[1]+w1/2],fill=col)
    d.ellipse([q[0]-w2/2,q[1]-w2/2,q[0]+w2/2,q[1]+w2/2],fill=col)
    if shade:  # volume shade along lower/back edge, no hard line
        s=[(p[0]-nx*w1/2,p[1]-ny*w1/2),(q[0]-nx*w2/2,q[1]-ny*w2/2),
           (q[0]-nx*w2*0.12,q[1]-ny*w2*0.12),(p[0]-nx*w1*0.12,p[1]-ny*w1*0.12)]
        d.polygon(s,fill=shade)

def leg(d,c,hip,knee,ankle,toe,far=False):
    skin=c['skin_d'] if far else c['skin']; sh=None if far else c['skin_d']
    t=c['thigh']*(0.88 if far else 1)
    limb(d,hip,knee,t,10,skin,sh)          # thigh thick -> knee
    limb(d,knee,ankle,11,5,skin,sh)     # calf bulge -> ankle thin
    # calf muscle extra volume upper third
    cx=knee[0]+(ankle[0]-knee[0])*0.28; cy=knee[1]+(ankle[1]-knee[1])*0.28
    d.ellipse([cx-5,cy-10,cx+5,cy+10],fill=skin)
    limb(d,ankle,toe,5.5,4.5,c['shoe'] if not far else c['bot'])

def arm(d,c,sh,el,wr,far=False,sleeve=True):
    skin=c['skin_d'] if far else c['skin']
    limb(d,sh,el,10,7.5,c['top'] if sleeve else skin, c['top_d'] if sleeve else (None if far else c['skin_d']))
    limb(d,el,wr,7.5,5,skin,None if far else c['skin_d'])
    d.ellipse([wr[0]-3.5,wr[1]-3,wr[0]+4,wr[1]+4],fill=skin)

def head(d,c,cx,cy,tilt=0):
    # hair back mass
    hl=c['hairlen']
    if c['wave']==2:  # curls: stacked circles
        for i in range(7):
            yy=cy-6+i*7; xx=cx-11+ (4 if i%2 else -2)
            d.ellipse([xx-8,yy-8,xx+8,yy+8],fill=c['hair'] if i%2 else c['hair_d'])
    else:
        wob=3 if c['wave'] else 0
        pts=[(cx-12,cy-12),(cx+6,cy-14),(cx+8,cy+2),(cx+2,cy+10)]
        for i in range(5):
            yy=cy+10+ (hl-20)*i/4; xx=cx-8+ (wob if i%2 else -wob)
            pts.append((xx+4,yy))
        pts.append((cx-13,cy+hl-14))
        for i in range(4,-1,-1):
            yy=cy+10+(hl-20)*i/4; xx=cx-14-(wob if i%2 else -wob)
            pts.append((xx,yy))
        d.polygon(pts,fill=c['hair'])
        d.polygon([(cx-11,cy-8),(cx-5,cy-12),(cx-6,cy+hl-22),(cx-12,cy+hl-18)],fill=c['hair_d'])
    # face (anime: pointed chin, side profile-ish 3/4)
    d.polygon([(cx-8,cy-11),(cx+7,cy-10),(cx+10,cy-2),(cx+9,cy+5),(cx+4,cy+12),(cx-3,cy+13),(cx-8,cy+7)],fill=c['skin'])
    d.ellipse([cx-9,cy-13,cx+9,cy+3],fill=c['skin'])
    # fringe / front hair sweep
    d.polygon([(cx-10,cy-6),(cx-8,cy-14),(cx+4,cy-15),(cx+10,cy-9),(cx+9,cy-4),(cx+2,cy-8),(cx-4,cy-5),(cx-8,cy-1)],fill=c['hair'])
    d.polygon([(cx-10,cy-4),(cx-6,cy-6),(cx-5,cy+16),(cx-9,cy+20)],fill=c['hair'])  # side lock
    if c['wave']==2:
        for i in range(3):
            d.ellipse([cx-13,cy-10+i*9,cx-3,cy+2+i*9],fill=c['hair_l'] if i==0 else c['hair'])
    # eye + brow + lips, small
    d.rectangle([cx+4,cy-1,cx+6,cy+3],fill=C(40,26,30))
    d.rectangle([cx+3,cy-4,cx+7,cy-3],fill=c['hair_d'])
    d.rectangle([cx+7,cy+7,cx+9,cy+8],fill=C(190,96,96))
    d.ellipse([cx+1,cy+4,cx+6,cy+7],fill=C(240,168,148))  # blush soft

def torso(d,c,neck,waist,hip,clothed=True):
    """side torso with bust curve, waist, hip"""
    b=c['bust']; hw=c['hipw']
    col=c['top'] if clothed else c['skin']; cold=c['top_d'] if clothed else c['skin_d']
    pts=[(neck[0]-7,neck[1]),(neck[0]+5,neck[1]+2),
         (neck[0]+5+b*0.55,neck[1]+14),(neck[0]+5+b*0.6,neck[1]+22),   # bust out
         (waist[0]+6,waist[1]),                                        # waist in
         (hip[0]+hw*0.62,hip[1]-4),(hip[0]+hw*0.55,hip[1]+8),
         (hip[0]-hw*0.6,hip[1]+9),(hip[0]-hw*0.72,hip[1]-6),           # butt back
         (waist[0]-7,waist[1]-2),(neck[0]-8,neck[1]+16)]
    d.polygon(pts,fill=col)
    # shade back side + under-bust soft shadow
    d.polygon([(neck[0]-7,neck[1]),(neck[0]-2,neck[1]+4),(waist[0]-2,waist[1]),
               (hip[0]-hw*0.6,hip[1]+9),(hip[0]-hw*0.72,hip[1]-6),(waist[0]-7,waist[1]-2),
               (neck[0]-8,neck[1]+16)],fill=cold)
    if not clothed:
        d.ellipse([neck[0]+2,neck[1]+12,neck[0]+4+b,neck[1]+12+b*1.15],fill=c['skin'])
        d.ellipse([neck[0]+3,neck[1]+18+b*0.5,neck[0]+4+b*0.9,neck[1]+14+b*1.15],fill=c['skin_d'])
    if clothed:  # shorts/skirt bottom
        d.polygon([(hip[0]-hw*0.72,hip[1]-8),(hip[0]+hw*0.62,hip[1]-6),
                   (hip[0]+hw*0.6,hip[1]+12),(hip[0]-hw*0.55,hip[1]+13)],fill=c['bot'])

def pose_stand(c):
    # 长腿: 髋y76 膝118 踝158, 腿长82/总高~160 过半
    im=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    leg(d,c,(40,78),(37,118),(38,156),(48,163),far=True)
    arm(d,c,(46,36),(40,58),(44,76),far=True)
    torso(d,c,(50,27),(48,58),(47,76))
    leg(d,c,(54,80),(57,120),(55,156),(66,163))
    arm(d,c,(52,36),(58,58),(54,78))
    head(d,c,52,14)
    return im

def pose_walk(c):
    im=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    leg(d,c,(43,78),(32,114),(22,150),(32,156),far=True)
    arm(d,c,(46,36),(54,56),(60,72),far=True)
    torso(d,c,(50,27),(48,58),(47,76))
    leg(d,c,(50,80),(64,112),(74,148),(86,152))
    arm(d,c,(52,36),(44,58),(38,76))
    head(d,c,53,14)
    return im

def pose_sink(c):
    im=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    leg(d,c,(29,72),(27,116),(29,156),(39,163),far=True)
    arm(d,c,(66,50),(76,78),(84,100),far=True,sleeve=False)
    limb(d,(33,68),(62,44),c['hipw']+6,20,c['skin'],c['skin_d'])
    d.ellipse([15,52,43,82],fill=c['skin'])
    d.ellipse([17,64,41,82],fill=c['skin_d'])
    b=c['bust']
    d.ellipse([58,50,58+b,50+b*1.5],fill=c['skin'])
    d.ellipse([60,50+b*0.8,58+b,50+b*1.5],fill=c['skin_d'])
    leg(d,c,(36,76),(38,118),(36,156),(47,163))
    arm(d,c,(62,48),(72,78),(80,102),sleeve=False)
    head(d,c,74,36)
    return im

def pose_cowgirl(c):
    # M腿: 正面3/4, 大腿抬起向两侧分开(膝高于髋), 膝弯小腿垂直朝下垂
    im=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    # far leg (left): hip->knee raised out, calf straight down
    leg(d,c,(40,106),(15,94),(17,146),(25,153),far=True)
    arm(d,c,(38,46),(28,74),(30,102),far=True,sleeve=False)
    # front torso: waist, hips, twin bust volume
    hw=c['hipw']; b=c['bust']
    d.polygon([(38,36),(58,36),(54,68),(48+hw*0.8,92),(48+hw*0.7,110),
               (48-hw*0.7,110),(48-hw*0.8,92),(42,68)],fill=c['skin'])
    d.polygon([(38,36),(45,36),(44,68),(48-hw*0.7,110),(48-hw*0.8,92),(42,68)],fill=c['skin_d'])
    d.ellipse([48-b-3,44,48-1,44+b*1.25],fill=c['skin'])
    d.ellipse([49,44,49+b+2,44+b*1.25],fill=c['skin'])
    d.ellipse([48-b-1,44+b*0.75,48-1,44+b*1.25],fill=c['skin_d'])
    d.ellipse([50,44+b*0.75,49+b,44+b*1.25],fill=c['skin_d'])
    d.ellipse([48-hw*0.75,88,48+hw*0.75,114],fill=c['skin'])  # hip/pelvis volume
    d.ellipse([48-hw*0.75,100,48+hw*0.75,114],fill=c['skin_d'])
    # near leg (right): thigh fuller, raised out, calf down
    leg(d,c,(56,106),(81,94),(79,146),(87,153))
    arm(d,c,(58,46),(68,74),(66,102),sleeve=False)
    head(d,c,50,22)
    return im

POSES=[("站姿",pose_stand),("行走",pose_walk),("扶池",pose_sink),("女上M腿",pose_cowgirl)]

if __name__=="__main__":
    font=ImageFont.truetype("/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",22)
    font_s=ImageFont.truetype("/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",15)
    cellw,cellh=300,392; head_h=44
    sheet=Image.new("RGBA",(cellw*4,head_h+cellh*3),(26,28,38,255))
    sd=ImageDraw.Draw(sheet)
    for j,(pname,_) in enumerate(POSES):
        sd.text((j*cellw+16,10),pname,fill=(226,232,244,255),font=font)
    for i,c in enumerate(CANDS):
        y0=head_h+i*cellh
        sd.text((16,y0+6),c['name'],fill=(255,214,150,255),font=font)
        for j,(pname,fn) in enumerate(POSES):
            im=fn(c)
            im.save(f"woman-cand2-{chr(97+i)}-{['stand','walk','sink','cowgirl'][j]}.png")
            x0=j*cellw
            sd.rectangle([x0+8,y0+38,x0+cellw-8,y0+cellh-8],fill=(38,42,56,255))
            big=im.resize((W*2,H*2),Image.NEAREST)
            sheet.alpha_composite(big,(x0+18,y0+44))
            small=im.resize((46,84),Image.NEAREST)  # 实机尺寸
            sheet.alpha_composite(small,(x0+228,y0+cellh-104))
            sd.text((x0+222,y0+cellh-122),"实机",fill=(170,180,200,255),font=font_s)
    sheet.save("woman-candidates-compare-v2.png")
    print("woman-candidates-compare-v2.png",sheet.size)
