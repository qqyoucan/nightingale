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
      thigh=16, hipw=15, bust=13, hairlen=58, wave=1),
 dict(name="B 冷艳黑长直", hair=C(34,32,44), hair_l=C(74,72,96), hair_d=C(18,17,26),
      skin=C(244,202,172), skin_d=C(212,162,130), skin_l=C(255,226,198),
      top=C(28,96,104), top_d=C(18,64,72), bot=C(24,24,30), shoe=C(16,16,20),
      thigh=14, hipw=13, bust=11, hairlen=70, wave=0),
 dict(name="C 丰润红棕卷发", hair=C(128,58,36), hair_l=C(182,96,56), hair_d=C(84,36,24),
      skin=C(232,176,140), skin_d=C(196,138,104), skin_l=C(248,206,172),
      top=C(226,204,170), top_d=C(186,162,126), bot=C(96,52,44), shoe=C(52,34,28),
      thigh=18, hipw=17, bust=15, hairlen=46, wave=2),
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
    limb(d,hip,knee,t,9.5,skin,sh)          # thigh thick -> knee
    limb(d,knee,ankle,10.5,5.5,skin,sh)     # calf bulge -> ankle thin
    # calf muscle extra volume upper third
    cx=knee[0]+(ankle[0]-knee[0])*0.28; cy=knee[1]+(ankle[1]-knee[1])*0.28
    d.ellipse([cx-5.5,cy-9,cx+5.5,cy+9],fill=skin)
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
    im=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    leg(d,c,(41,92),(38,124),(39,156),(49,163),far=True)
    arm(d,c,(46,44),(40,66),(44,86),far=True)
    torso(d,c,(50,34),(48,72),(47,90))
    leg(d,c,(54,94),(57,126),(55,156),(66,163))
    arm(d,c,(52,44),(58,66),(54,88))
    head(d,c,52,20)
    return im

def pose_walk(c):
    im=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    leg(d,c,(44,92),(34,120),(26,150),(36,156),far=True)   # trailing
    arm(d,c,(46,44),(54,64),(60,82),far=True)
    torso(d,c,(50,34),(48,72),(47,90))
    leg(d,c,(50,94),(62,118),(70,148),(82,152))            # leading, knee bent
    arm(d,c,(52,44),(44,66),(38,86))
    head(d,c,53,20)
    return im

def pose_sink(c):
    im=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    # bent over facing right: hips left-high, head right, arms down-forward
    leg(d,c,(30,84),(28,122),(30,156),(40,163),far=True)
    arm(d,c,(66,58),(76,84),(84,104),far=True,sleeve=False)
    # torso diagonal
    limb(d,(34,80),(62,52),c['hipw']+4,20,c['skin'],c['skin_d'])
    d.ellipse([18,66,44,94],fill=c['skin'])                 # butt/hip volume
    d.ellipse([20,76,42,94],fill=c['skin_d'])
    # hanging bust
    b=c['bust']
    d.ellipse([58,58,58+b,58+b*1.5],fill=c['skin'])
    d.ellipse([60,58+b*0.8,58+b,58+b*1.5],fill=c['skin_d'])
    leg(d,c,(36,88),(38,124),(36,156),(47,163))
    arm(d,c,(62,56),(72,84),(80,106),sleeve=False)
    head(d,c,74,44)
    return im

def pose_cowgirl(c):
    im=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    # kneeling astride: hips low, knees down-out, calves folded back along ground
    leg(d,c,(42,102),(24,138),(38,158),(28,162),far=True)
    arm(d,c,(44,52),(36,78),(40,102),far=True,sleeve=False)
    torso(d,c,(50,40),(48,78),(47,98),clothed=False)
    leg(d,c,(53,104),(72,138),(58,158),(68,162))
    arm(d,c,(54,52),(62,78),(58,104),sleeve=False)
    head(d,c,52,26)
    return im

POSES=[("站姿",pose_stand),("行走",pose_walk),("扶池",pose_sink),("女上",pose_cowgirl)]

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
            im.save(f"woman-cand-{chr(97+i)}-{['stand','walk','sink','cowgirl'][j]}.png")
            x0=j*cellw
            sd.rectangle([x0+8,y0+38,x0+cellw-8,y0+cellh-8],fill=(38,42,56,255))
            big=im.resize((W*2,H*2),Image.NEAREST)
            sheet.alpha_composite(big,(x0+18,y0+44))
            small=im.resize((46,84),Image.NEAREST)  # 实机尺寸
            sheet.alpha_composite(small,(x0+228,y0+cellh-104))
            sd.text((x0+222,y0+cellh-122),"实机",fill=(170,180,200,255),font=font_s)
    sheet.save("woman-candidates-compare.png")
    print("woman-candidates-compare.png",sheet.size)
