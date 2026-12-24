#!/usr/bin/env python3
# [护栏 Hao 2026-12-24] 人物帧大包已接入, 禁止旧生成器覆盖新素材。
# 确需回滚旧帧时用 assets-characters-v1/backup-old-assets/ 备份, 不要重跑本脚本;
# 实在要跑须显式 NIGHTINGALE_ALLOW_OLD_CHAR_GEN=1 并先备份 assets/。
import os as _os
if _os.environ.get("NIGHTINGALE_ALLOW_OLD_CHAR_GEN") != "1":
    raise SystemExit("已拦截: 旧人物生成器禁止覆盖人物帧大包素材 (见 docs/10_人物帧接入.md)")
"""健康版开场帧 + 拖行手修正。
- hero-drag/woman-drag: Hao 面朝映月倒退拖行, 双手抓她腋下(手与腋下同点对位),
  她头垂、双臂瘫软、脚跟拖地。hero 128x168 / woman 152x168, 同 pixel_size 0.012,
  woman_x = hero_x + 0.98 时手正落在腋下。
- hero-eat2/woman-eat: 餐桌对坐吃饭(碗+筷子周期)。
- hero-hug/woman-hug(+shot/slump): 露台她从身后抱他聊天, 中弹瘫倒在他背上。
"""
import math, os
from PIL import Image, ImageDraw
from gen_battle import limb, HERO, OUT

# 肤色三阶(Hao 2026-12-24: 室内高光收住/脸手明暗层次, 不整体调亮度):
# 受光面 SKIN_H / 中间 SKIN / 背光 SKIN_D / 深阴影 SKIN_S
SKIN=(204,158,124); SKIN_D=(166,122,92); SKIN_H=(226,184,150); SKIN_S=(136,98,72)
HERO_SKIN=(188,146,116); HERO_SKIN_H=(210,170,138); HERO_SKIN_D=(144,106,80)
HAIR=(22,20,26)
TOP=(38,110,104); TOP_D=(26,78,74); SKIRT=(52,44,58)
COAT=(35,42,54); COAT_D=(22,27,36); COAT_L=(52,63,80)
PANTS=(24,28,36); SCARF=(46,111,216); SCARF_D=(30,74,150)
BLOOD=(168,26,30)

def hero_head(d, hx, hy, flip=False):
    s = -1 if flip else 1
    d.polygon([(hx-8*s,hy-11),(hx+7*s,hy-12),(hx+10*s,hy-2),(hx+8*s,hy+8),
               (hx+2*s,hy+13),(hx-5*s,hy+11),(hx-9*s,hy+2)], fill=HERO_SKIN)
    # 背光侧(后脑/耳后)阴影 + 下颌阴影, 受光侧额头颧骨小高光
    d.polygon([(hx-8*s,hy-9),(hx-3*s,hy-8),(hx-3*s,hy+6),(hx-5*s,hy+11),
               (hx-9*s,hy+2)], fill=HERO_SKIN_D)
    d.polygon([(hx-3*s,hy+7),(hx+6*s,hy+6),(hx+2*s,hy+13),(hx-5*s,hy+11)],
              fill=HERO_SKIN_D)
    d.polygon([(hx+2*s,hy-9),(hx+7*s,hy-10),(hx+9*s,hy-3),(hx+5*s,hy-1),
               (hx+2*s,hy-4)], fill=HERO_SKIN_H)
    d.line([(hx+8*s,hy+1),(hx+6*s,hy+5)], fill=HERO_SKIN_D, width=2)  # 鼻侧影
    d.line([(hx+3*s,hy-3),(hx+7*s,hy-3)], fill=(70,52,40), width=2)  # 眉
    d.polygon([(hx-9*s,hy-12),(hx+7*s,hy-13),(hx+10*s,hy-6),(hx+4*s,hy-8),
               (hx-2*s,hy-5),(hx-7*s,hy-8),(hx-9*s,hy-2),(hx-10*s,hy+8),
               (hx-6*s,hy+6),(hx-7*s,hy-4)], fill=HAIR)
    d.point((hx+6*s,hy), fill=(90,255,170)); d.point((hx+7*s,hy), fill=(90,255,170))

def woman_head(d, hx, hy, flip=False, loll=0):
    s = -1 if flip else 1
    # 长黑发垂背
    d.polygon([(hx-9*s,hy-12),(hx+6*s,hy-13),(hx+9*s,hy-4),(hx+6*s,hy+8),
               (hx-2*s,hy+12),(hx-11*s,hy+34+loll),(hx-15*s,hy+36+loll),
               (hx-12*s,hy-2)], fill=HAIR)
    d.polygon([(hx-6*s,hy-10),(hx+7*s,hy-11),(hx+10*s,hy-2),(hx+8*s,hy+8),
               (hx+2*s,hy+13),(hx-4*s,hy+11),(hx-7*s,hy+2)], fill=SKIN)
    # 背光侧阴影+下颌阴影, 受光侧额头颧骨高光(与hero同口径)
    d.polygon([(hx-6*s,hy-8),(hx-2*s,hy-7),(hx-2*s,hy+6),(hx-4*s,hy+11),
               (hx-7*s,hy+2)], fill=SKIN_D)
    d.polygon([(hx-2*s,hy+7),(hx+6*s,hy+6),(hx+2*s,hy+13),(hx-4*s,hy+11)],
              fill=SKIN_D)
    d.polygon([(hx+2*s,hy-8),(hx+7*s,hy-9),(hx+9*s,hy-3),(hx+5*s,hy-1),
               (hx+2*s,hy-3)], fill=SKIN_H)
    d.line([(hx+8*s,hy+1),(hx+6*s,hy+5)], fill=SKIN_D, width=2)  # 鼻侧影
    d.line([(hx+3*s,hy-3),(hx+7*s,hy-3)], fill=(70,52,40), width=2)  # 眉
    d.line([(hx+4*s,hy+8),(hx+7*s,hy+8)], fill=(150,84,80), width=2)  # 唇
    d.polygon([(hx-7*s,hy-11),(hx+7*s,hy-12),(hx+9*s,hy-6),(hx+2*s,hy-8),
               (hx-5*s,hy-7)], fill=HAIR)
    d.point((hx+6*s,hy), fill=(40,30,28))

def scarf(d, sh, tail=16):
    d.polygon([(sh[0]-9,sh[1]-6),(sh[0]+11,sh[1]-7),(sh[0]+12,sh[1]+1),
               (sh[0]-8,sh[1]+2)], fill=SCARF)
    d.polygon([(sh[0]-8,sh[1]-2),(sh[0]-8-tail,sh[1]+8),
               (sh[0]-3-tail,sh[1]+15),(sh[0]-2,sh[1]+4)], fill=SCARF_D)

# ---------- 拖行: Hao ----------
def hero_drag(i):
    img=Image.new("RGBA",(128,168),(0,0,0,0)); d=ImageDraw.Draw(img)
    ph=i/8*2*math.pi
    hip=(52,94); sh=(47,56); head=(45,38)
    # 腿: 倒退步伐交替(向西迈步)
    for k,(ph_off,col) in enumerate([(0,PANTS),(math.pi,(16,19,25))]):
        fx=44+math.sin(ph+ph_off)*17; fy=158-max(0,math.cos(ph+ph_off))*7
        knee=((hip[0]+fx)//2+5,126)
        limb(d,hip,knee,10,7.5,col); limb(d,knee,(fx,fy),7.5,5,col)
        limb(d,(fx,fy),(fx-11,160),5,4.5,(14,15,18))
    # 外套下摆向东飘(拖行方向反)
    d.polygon([(hip[0]-12,hip[1]-6),(hip[0]+13,hip[1]-4),(hip[0]+20,hip[1]+36),
               (hip[0]-8,hip[1]+40),(hip[0]-14,hip[1]+8)], fill=COAT_D)
    # 躯干后仰
    d.polygon([(sh[0]-13,sh[1]-4),(sh[0]+13,sh[1]-2),(hip[0]+12,hip[1]+10),
               (hip[0]-12,hip[1]+12)], fill=COAT)
    d.polygon([(sh[0]+2,sh[1]-3),(sh[0]+13,sh[1]-2),(hip[0]+12,hip[1]+10),
               (hip[0]+2,hip[1]+11)], fill=COAT_L)
    d.line([(hip[0]-12,hip[1]+2),(hip[0]+12,hip[1]+1)], fill=(16,17,20), width=4)
    # 双臂伸向东下抓腋下: 远臂先画, 手落在 (102,92)/(98,100)
    bob=math.sin(ph*2)*1.5
    limb(d,(sh[0]+2,sh[1]+6),(74,84+bob),7,5.5,COAT_D)
    limb(d,(74,84+bob),(98,100+bob),5.5,4.5,COAT_D)
    limb(d,(sh[0]+8,sh[1]+4),(80,74+bob),7.5,6,COAT)
    limb(d,(80,74+bob),(102,92+bob),6,5,COAT)
    # 手掌扣住腋下(手指包裹)
    for hx,hy in [(102,92+bob),(98,100+bob)]:
        d.ellipse([hx-5,hy-5,hx+5,hy+5], fill=HERO_SKIN)
        for f in range(3):
            d.line([(hx+2,hy-3+f*3),(hx+7,hy-2+f*3)], fill=HERO_SKIN_D, width=2)
    limb(d,(sh[0]+2,sh[1]-2),(head[0],head[1]+9),5,5,(164,124,98))
    hero_head(d,*head)
    scarf(d,sh,14)
    return img

def woman_drag(i):
    img=Image.new("RGBA",(152,168),(0,0,0,0)); d=ImageDraw.Draw(img)
    sway=math.sin(i/4*2*math.pi)*2
    armpit=(38,94+sway); hip=(86,124+sway*0.5)
    # 腿拖地: 大腿丰满小腿收细, 脚跟拖
    limb(d,hip,(114,140),11,8,SKIN_D); limb(d,(114,140),(140,154),8,5,SKIN_D)
    limb(d,(140,154),(148,158),5,4,(90,40,44))
    limb(d,(hip[0]-4,hip[1]+4),(108,146),11.5,8.5,SKIN)
    limb(d,(108,146),(134,158),8.5,5,SKIN)
    limb(d,(134,158),(143,160),5,4,(110,48,52))
    # 裙+躯干斜抬
    d.polygon([(hip[0]-16,hip[1]-14),(hip[0]+14,hip[1]-2),(hip[0]+16,hip[1]+14),
               (hip[0]-8,hip[1]+16)], fill=SKIRT)
    d.polygon([(armpit[0]-8,armpit[1]-12),(armpit[0]+16,armpit[1]-6),
               (hip[0]+8,hip[1]-6),(hip[0]-14,hip[1]-12)], fill=TOP)
    d.polygon([(armpit[0]+2,armpit[1]-10),(armpit[0]+16,armpit[1]-6),
               (hip[0]+8,hip[1]-6),(hip[0]-2,hip[1]-10)], fill=TOP_D)
    # 胸口血迹
    d.ellipse([armpit[0]+6,armpit[1]-8,armpit[0]+24,armpit[1]+8], fill=BLOOD)
    d.line([(armpit[0]+14,armpit[1]+6),(hip[0]-4,hip[1]-4)], fill=BLOOD, width=4)
    # 双臂瘫软垂下(腋下被抓, 手臂无力搭着)
    limb(d,(armpit[0]+2,armpit[1]-2),(56,112+sway),6.5,5,SKIN_D)
    limb(d,(56,112+sway),(66,130+sway),5,4,SKIN_D)
    limb(d,(armpit[0]+6,armpit[1]+2),(62,118+sway),7,5.5,SKIN)
    limb(d,(62,118+sway),(74,134+sway),5.5,4,SKIN)
    d.ellipse([70,130+sway,79,139+sway], fill=SKIN)
    # 头垂向西, 长发拖向地面
    woman_head(d,26,72+sway,flip=False,loll=16)
    d.polygon([(14,84+sway),(24,86+sway),(20,132),(12,130)], fill=HAIR)
    return img

# ---------- 餐桌吃饭 ----------
def hero_eat(i):
    img=Image.new("RGBA",(92,168),(0,0,0,0)); d=ImageDraw.Draw(img)
    hip=(38,104); sh=(42,64); head=(46,46)
    limb(d,hip,(58,112),10,8,PANTS); limb(d,(58,112),(58,150),8,5.5,PANTS)
    limb(d,(58,150),(70,152),5.5,5,(14,15,18))
    limb(d,(hip[0]-4,hip[1]+4),(50,118),9,7,(16,19,25))
    limb(d,(50,118),(50,150),7,5,(16,19,25))
    d.polygon([(sh[0]-13,sh[1]-4),(sh[0]+13,sh[1]-2),(hip[0]+12,hip[1]+12),
               (hip[0]-14,hip[1]+26),(hip[0]-13,hip[1]+4)], fill=COAT)
    d.polygon([(sh[0]+2,sh[1]-3),(sh[0]+13,sh[1]-2),(hip[0]+12,hip[1]+12),
               (hip[0]+2,hip[1]+12)], fill=COAT_L)
    # 左手扶碗 右手筷子周期送口
    limb(d,(sh[0]+4,sh[1]+8),(58,92),7,5.5,COAT_D)
    d.ellipse([54,86,74,98], fill=(220,224,230)); d.ellipse([56,85,72,93], fill=(240,200,140))
    cyc=[(64,84),(58,66),(52,54),(60,74)][i%4]
    limb(d,(sh[0]+9,sh[1]+6),(62,80),7.5,6,COAT)
    limb(d,(62,80),cyc,6,5,COAT)
    d.ellipse([cyc[0]-4,cyc[1]-4,cyc[0]+4,cyc[1]+4], fill=HERO_SKIN)
    d.pieslice([cyc[0]-4,cyc[1]-4,cyc[0]+4,cyc[1]+4], 20, 160, fill=HERO_SKIN_D)
    d.line([(cyc[0]-2,cyc[1]+1),(cyc[0]+3,cyc[1]+1)], fill=HERO_SKIN_D, width=1)
    d.line([cyc,(cyc[0]+13,cyc[1]-8)], fill=(150,110,70), width=2)
    d.line([(cyc[0],cyc[1]+2),(cyc[0]+13,cyc[1]-4)], fill=(150,110,70), width=2)
    limb(d,(sh[0]+2,sh[1]-2),(head[0],head[1]+9),5,5,(164,124,98))
    hero_head(d,*head); scarf(d,sh,10)
    return img

def woman_eat(i):
    img=Image.new("RGBA",(92,168),(0,0,0,0)); d=ImageDraw.Draw(img)
    hip=(54,104); sh=(50,64); head=(46,46)
    limb(d,hip,(34,112),10.5,8,SKIN_D); limb(d,(34,112),(34,150),8,5,SKIN_D)
    d.line([(38,114),(38,146)], fill=SKIN_S, width=3)  # 远腿内侧深影
    limb(d,(34,150),(22,152),5,4.5,(90,40,44))
    limb(d,(hip[0]+4,hip[1]+4),(42,118),11,8.5,SKIN)
    limb(d,(42,118),(42,150),8.5,5,SKIN)
    d.line([(47,110),(46,148)], fill=SKIN_D, width=4)  # 近腿背光侧
    d.line([(39,112),(39,146)], fill=SKIN_H, width=3)  # 近腿受光面
    limb(d,(42,150),(30,152),5,4.5,(110,48,52))
    d.polygon([(hip[0]-14,hip[1]-8),(hip[0]+14,hip[1]-6),(hip[0]+16,hip[1]+20),
               (hip[0]-12,hip[1]+18)], fill=SKIRT)
    d.polygon([(sh[0]-12,sh[1]-4),(sh[0]+12,sh[1]-2),(hip[0]+12,hip[1]-4),
               (hip[0]-12,hip[1]-4)], fill=TOP)
    d.ellipse([sh[0]-13,sh[1]+14,sh[0]-1,sh[1]+30], fill=TOP_D)  # 胸
    limb(d,(sh[0]-4,sh[1]+8),(34,92),6.5,5,SKIN_D)
    d.ellipse([18,86,38,98], fill=(220,224,230)); d.ellipse([20,85,36,93], fill=(240,200,140))
    cyc=[(28,84),(34,66),(40,54),(32,74)][i%4]
    limb(d,(sh[0]-9,sh[1]+6),(30,80),7,5.5,SKIN)
    limb(d,(30,80),cyc,5.5,4.5,SKIN)
    d.line([(sh[0]-8,sh[1]+10),(31,83)], fill=SKIN_D, width=3)  # 上臂下侧影
    d.line([(30,83),(cyc[0]+1,cyc[1]+3)], fill=SKIN_D, width=3)  # 前臂下侧影
    d.ellipse([cyc[0]-4,cyc[1]-4,cyc[0]+4,cyc[1]+4], fill=SKIN)
    d.pieslice([cyc[0]-4,cyc[1]-4,cyc[0]+4,cyc[1]+4], 20, 160, fill=SKIN_D)
    d.line([(cyc[0]-3,cyc[1]+1),(cyc[0]+2,cyc[1]+1)], fill=SKIN_S, width=1)
    d.line([cyc,(cyc[0]-13,cyc[1]-8)], fill=(150,110,70), width=2)
    d.line([(cyc[0],cyc[1]+2),(cyc[0]-13,cyc[1]-4)], fill=(150,110,70), width=2)
    woman_head(d,*head,flip=True,loll=26)
    return img

# ---------- 露台抱抱(她从身后抱他) ----------
def hero_hug(i, shot=False):
    img=Image.new("RGBA",(92,168),(0,0,0,0)); d=ImageDraw.Draw(img)
    lean=4 if shot else 0
    hip=(42,94); sh=(46+lean,56); head=(50+lean,38)
    limb(d,hip,(54,124),10,7.5,PANTS); limb(d,(54,124),(60,158),7.5,5.5,PANTS)
    limb(d,(60,158),(72,160),5.5,5,(14,15,18))
    limb(d,hip,(32,122),10,7.5,(16,19,25)); limb(d,(32,122),(24,158),7.5,5.5,(16,19,25))
    limb(d,(24,158),(13,160),5.5,5,(14,15,18))
    d.polygon([(hip[0]-12,hip[1]-6),(hip[0]+13,hip[1]-4),(hip[0]+10,hip[1]+38),
               (hip[0]-16,hip[1]+40),(hip[0]-14,hip[1]+8)], fill=COAT_D)
    d.polygon([(sh[0]-13,sh[1]-4),(sh[0]+13,sh[1]-2),(hip[0]+12,hip[1]+10),
               (hip[0]-12,hip[1]+12)], fill=COAT)
    d.polygon([(sh[0]+2,sh[1]-3),(sh[0]+13,sh[1]-2),(hip[0]+12,hip[1]+10),
               (hip[0]+2,hip[1]+11)], fill=COAT_L)
    # 双手扶栏杆(向前伸)
    limb(d,(sh[0]+8,sh[1]+6),(72,72),7.5,6,COAT)
    limb(d,(72,72),(84,78),6,5,COAT)
    d.ellipse([80,73,89,82], fill=HERO_SKIN)
    limb(d,(sh[0]+2,sh[1]-2),(head[0],head[1]+9),5,5,(164,124,98))
    hero_head(d,*head); scarf(d,sh,12)
    if shot:
        d.ellipse([sh[0]+4,sh[1]+2,sh[0]+18,sh[1]+16], fill=BLOOD)
    return img

def woman_hug(i, shot=False, slump=False):
    img=Image.new("RGBA",(92,168),(0,0,0,0)); d=ImageDraw.Draw(img)
    drop=10 if slump else (4 if shot else 0)
    hip=(38,96+drop); sh=(42,60+drop); head=(46,44+drop)
    limb(d,hip,(50,126),11,8.5,SKIN); limb(d,(50,126),(56,158),8.5,5,SKIN)
    limb(d,(56,158),(67,160),5,4.5,(110,48,52))
    limb(d,hip,(28,124),10.5,8,SKIN_D); limb(d,(28,124),(20,158),8,5,SKIN_D)
    limb(d,(20,158),(9,160),5,4.5,(90,40,44))
    d.polygon([(hip[0]-14,hip[1]-12),(hip[0]+14,hip[1]-8),(hip[0]+15,hip[1]+22),
               (hip[0]-13,hip[1]+20)], fill=SKIRT)
    d.polygon([(sh[0]-12,sh[1]-4),(sh[0]+12,sh[1]-2),(hip[0]+12,hip[1]-8),
               (hip[0]-12,hip[1]-8)], fill=TOP)
    d.ellipse([sh[0]+2,sh[1]+12,sh[0]+15,sh[1]+28], fill=TOP_D)
    if shot or slump:
        d.ellipse([sh[0]+2,sh[1]+4,sh[0]+22,sh[1]+24], fill=BLOOD)
        d.line([(sh[0]+12,sh[1]+22),(hip[0]+8,hip[1]-6)], fill=BLOOD, width=4)
    # 双臂环抱他腰腹(向前伸出画面右侧, 扣手)
    reach=76 if not slump else 66
    limb(d,(sh[0]+8,sh[1]+8),(62,84+drop),7,5.5,SKIN)
    limb(d,(62,84+drop),(reach,92+drop),5.5,4.5,SKIN)
    d.ellipse([reach-4,87+drop,reach+5,96+drop], fill=SKIN)
    limb(d,(sh[0]+4,sh[1]+14),(58,96+drop),6.5,5,SKIN_D)
    limb(d,(58,96+drop),(reach-4,100+drop),5,4,SKIN_D)
    woman_head(d,*head,flip=False,loll=30 if slump else 24)
    return img

if __name__=="__main__":
    for i in range(8): hero_drag(i).save(os.path.join(OUT,f"hero-drag-{i}.png"))
    for i in range(4): woman_drag(i).save(os.path.join(OUT,f"woman-drag-{i}.png"))
    for i in range(4):
        hero_eat(i).save(os.path.join(OUT,f"hero-eat2-{i}.png"))
        woman_eat(i).save(os.path.join(OUT,f"woman-eat-{i}.png"))
        hero_hug(i).save(os.path.join(OUT,f"hero-hug-{i}.png"))
        woman_hug(i).save(os.path.join(OUT,f"woman-hug-{i}.png"))
        hero_hug(i,shot=True).save(os.path.join(OUT,f"hero-hugshot-{i}.png"))
        woman_hug(i,shot=True).save(os.path.join(OUT,f"woman-hugshot-{i}.png"))
        woman_hug(i,slump=True).save(os.path.join(OUT,f"woman-hugslump-{i}.png"))
    # 对位预览: 拖行合成(hero中心x=110, woman中心+82px)
    bg=Image.new("RGBA",(340,190),(30,34,44,255))
    w=woman_drag(0); bg.paste(w,(110+82-76,11),w)
    h=hero_drag(0); bg.paste(h,(110-64,11),h)
    bg.save(os.path.join(os.path.dirname(OUT),"drag-fixed.png"))
    bg2=Image.new("RGBA",(300,190),(30,34,44,255))
    we=woman_eat(2); bg2.paste(we,(160,11),we)
    he=hero_eat(2); bg2.paste(he,(40,11),he)
    bg2.save(os.path.join(os.path.dirname(OUT),"healthy-eat.png"))
    bg3=Image.new("RGBA",(300,190),(30,34,44,255))
    wh=woman_hug(0); bg3.paste(wh,(96,11),wh)
    hh=hero_hug(0); bg3.paste(hh,(120,11),hh)
    bg3.save(os.path.join(os.path.dirname(OUT),"healthy-hug.png"))
    print("healthy frames done")
