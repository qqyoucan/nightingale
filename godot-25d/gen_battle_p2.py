#!/usr/bin/env python3
# [护栏 Hao 2026-12-24] 人物帧大包已接入, 禁止旧生成器覆盖新素材。
# 确需回滚旧帧时用 assets-characters-v1/backup-old-assets/ 备份, 不要重跑本脚本;
# 实在要跑须显式 NIGHTINGALE_ALLOW_OLD_CHAR_GEN=1 并先备份 assets/。
import os as _os
if _os.environ.get("NIGHTINGALE_ALLOW_OLD_CHAR_GEN") != "1":
    raise SystemExit("已拦截: 旧人物生成器禁止覆盖人物帧大包素材 (见 docs/10_人物帧接入.md)")
"""P2 动作帧: 太刀(主角长刀双手) + 单手刀(清道夫短刀单手)。
武士零式节奏姿态参考(极快出刀/翻滚旋转/命中定格姿/干脆收刀),原创绘制不抄素材。
128x168, 填充块面无骨骼线。攻击4帧: 蓄势-挥砍中-命中延伸-收刀。"""
import math, os
from PIL import Image, ImageDraw
W,H=128,168
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"assets")
HERO=dict(coat=(38,46,60),coat_d=(23,29,39),coat_l=(60,73,92),pants=(26,30,39),pants_d=(17,20,27),
 skin=(205,165,136),skin_d=(166,126,100),hair=(16,18,24),scarf=(52,120,228),scarf_d=(32,80,160),
 boot=(13,14,17),blade=(228,238,248),blade_d=(150,170,195),grip=(26,34,62),eye=(90,255,170),accent=(52,120,228),blade_len=62)
ENEMY=dict(coat=(48,51,56),coat_d=(30,32,36),coat_l=(74,80,88),pants=(34,36,39),pants_d=(21,22,25),
 skin=(150,120,96),skin_d=(116,90,70),hair=(30,30,32),scarf=(128,54,42),scarf_d=(88,38,30),
 boot=(15,15,16),blade=(205,216,228),blade_d=(130,145,165),grip=(20,20,22),eye=(255,64,48),accent=(205,95,42),blade_len=42)

def limb(d,a,b,w0,w1,col):
    ax,ay=a;bx,by=b;dx,dy=bx-ax,by-ay;L=max(math.hypot(dx,dy),1);nx,ny=-dy/L,dx/L
    d.polygon([(ax+nx*w0,ay+ny*w0),(ax-nx*w0,ay-ny*w0),(bx-nx*w1,by-ny*w1),(bx+nx*w1,by+ny*w1)],fill=col)
    d.ellipse([ax-w0,ay-w0,ax+w0,ay+w0],fill=col);d.ellipse([bx-w1,by-w1,bx+w1,by+w1],fill=col)

def blade(d,hand,ang,length,pal,smear=None):
    a=math.radians(ang);tip=(hand[0]+math.cos(a)*length,hand[1]+math.sin(a)*length)
    if smear is not None:  # 挥砍残像楔形,只在挥砍帧
        a0=math.radians(smear)
        pts=[hand]
        for i in range(9):
            t=i/8;aa=a0+(a-a0)*t
            pts.append((hand[0]+math.cos(aa)*length*0.96,hand[1]+math.sin(aa)*length*0.96))
        d.polygon(pts,fill=(150,205,255,34))
        pts2=[hand]+[(hand[0]+math.cos(a0+(a-a0)*(i/8))*length*0.8,hand[1]+math.sin(a0+(a-a0)*(i/8))*length*0.8) for i in range(9)]
        d.polygon(pts2,fill=(215,240,255,30))
    back=(hand[0]-math.cos(a)*11,hand[1]-math.sin(a)*11)
    limb(d,back,hand,3.4,3.4,pal['grip'])
    mx=hand[0]+math.cos(a)*length*0.55-math.sin(a)*3;my=hand[1]+math.sin(a)*length*0.55+math.cos(a)*3
    nx,ny=-math.sin(a),math.cos(a);th=2.7
    d.polygon([(hand[0]+nx*th,hand[1]+ny*th),(mx+nx*th*0.8,my+ny*th*0.8),tip,
               (mx-nx*th*0.8,my-ny*th*0.8),(hand[0]-nx*th,hand[1]-ny*th)],fill=pal['blade'])
    d.line([hand,tip],fill=(255,255,255),width=1)
    d.line([(hand[0]+nx*6,hand[1]+ny*6),(hand[0]-nx*6,hand[1]-ny*6)],fill=(95,84,62),width=3)
    return tip

# hip sh head kf ff kb fb ef hf eb hb ang coat [smear]
def P(hip,sh,head,kf,ff,kb,fb,ef,hf,eb,hb,ang,coat,smear=None):
    return dict(hip=hip,sh=sh,head=head,kf=kf,ff=ff,kb=kb,fb=fb,ef=ef,hf=hf,eb=eb,hb=hb,ang=ang,coat=coat,smear=smear)
POSES={
 'idle-0':P((56,92),(60,54),(64,36),(70,122),(80,158),(44,120),(34,158),(74,74),(84,88),(48,76),(58,90),-24,6),
 'idle-1':P((56,93),(60,55),(64,37),(70,122),(80,158),(44,120),(34,158),(74,75),(84,90),(48,77),(58,91),-19,7),
 'breathe-0':P((56,92),(59,53),(63,35),(69,122),(79,158),(44,120),(34,158),(70,80),(76,100),(48,78),(56,96),80,5),
 'breathe-1':P((56,91),(59,52),(63,34),(69,122),(79,158),(44,120),(34,158),(70,79),(76,99),(48,77),(56,95),78,5),
 # 斬: 高举蓄势(重心后沉)->中段横扫->命中低位延伸(腰肩转满)->收刀回腰
 'slash-0':P((52,94),(54,56),(58,38),(66,124),(76,158),(40,122),(28,158),(40,38),(46,22),(48,66),(42,40),-132,12),
 'slash-1':P((58,92),(63,55),(67,37),(74,122),(86,158),(44,120),(30,158),(82,50),(94,52),(54,74),(68,76),-18,18,-120),
 'slash-2':P((64,92),(70,56),(74,39),(80,122),(92,158),(46,120),(30,156),(88,72),(98,88),(56,80),(72,92),42,20,-30),
 'slash-3':P((58,93),(62,56),(66,38),(72,123),(82,158),(44,121),(32,158),(76,86),(82,104),(50,78),(62,94),72,10),
 # 刺: 收刀贴腰蓄势->弓步直刺->命中延伸前倾->抽刀后撤
 'thrust-0':P((52,94),(55,57),(59,39),(66,124),(76,158),(40,122),(28,158),(42,72),(44,86),(48,80),(42,96),168,10),
 'thrust-1':P((62,90),(72,55),(77,38),(84,118),(98,158),(46,116),(22,154),(88,58),(100,56),(58,72),(70,86),-6,22),
 'thrust-2':P((64,91),(74,56),(79,39),(86,119),(100,158),(46,117),(22,154),(90,60),(102,59),(60,74),(72,88),-2,22),
 'thrust-3':P((56,93),(60,56),(64,38),(70,123),(80,158),(42,121),(30,158),(74,76),(82,90),(50,78),(60,92),24,10),
 # 重斬: 大幅后仰举刀过头->下劈中段->砸地深蹲->拖刀起身(长后摇)
 'heavy-0':P((50,96),(52,58),(55,41),(64,126),(74,158),(38,124),(26,158),(44,32),(50,16),(40,42),(44,26),-104,14),
 'heavy-1':P((58,96),(66,60),(70,43),(76,126),(88,158),(42,124),(28,156),(84,64),(96,78),(54,82),(70,94),30,22,-95),
 'heavy-2':P((62,104),(70,70),(75,54),(82,132),(96,158),(46,128),(28,156),(88,104),(98,128),(58,92),(74,108),74,24,-10),
 'heavy-3':P((58,100),(64,66),(68,49),(76,128),(86,158),(44,126),(30,158),(82,112),(90,132),(54,86),(66,100),84,14),
 # 格挡: 刀竖身前双手顶住,重心压低
 'guard-0':P((54,95),(57,57),(61,39),(67,124),(77,158),(42,122),(31,158),(72,76),(80,88),(50,74),(62,84),-80,7),
 'guard-1':P((53,96),(56,58),(60,40),(66,125),(76,158),(41,123),(30,158),(71,78),(79,90),(49,76),(61,86),-74,8),
 # 招架: 刀斜迎接触点->拨开对方刀(火花位)->顺势反击起手
 'parry-0':P((55,93),(58,55),(62,37),(68,122),(78,158),(43,120),(32,158),(76,66),(86,62),(50,74),(63,80),-56,8),
 'parry-1':P((57,93),(61,55),(65,37),(70,122),(80,158),(44,120),(32,158),(84,58),(94,50),(52,72),(66,76),-30,12),
 'parry-2':P((62,91),(69,55),(73,38),(79,121),(90,158),(45,119),(29,156),(88,62),(98,72),(55,78),(71,88),26,18,-40),
 'counter-0':P((56,92),(60,54),(64,36),(70,122),(80,158),(44,120),(34,158),(78,64),(88,66),(50,74),(64,82),-52,8),
 'counter-1':P((64,90),(72,55),(77,38),(84,118),(98,158),(47,116),(25,154),(90,58),(102,54),(58,72),(70,86),-14,20,-70),
 'counter-2':P((60,92),(65,56),(69,39),(76,122),(88,158),(44,120),(30,158),(84,76),(90,94),(54,76),(66,90),34,12),
 # 受击: 头胸后仰->踉跄后退步->撑住
 'hit-0':P((50,94),(47,57),(43,39),(62,124),(72,158),(38,122),(24,156),(60,84),(66,104),(38,72),(34,88),66,18),
 'hit-1':P((47,95),(45,59),(42,42),(58,126),(66,158),(34,124),(20,156),(56,88),(62,108),(34,76),(30,92),78,16),
 'hit-2':P((52,95),(52,60),(49,43),(64,124),(74,158),(40,122),(26,158),(64,88),(70,106),(42,76),(40,92),54,12),
 'stagger-0':P((54,112),(56,76),(58,60),(72,136),(84,158),(46,142),(38,158),(72,108),(80,132),(46,96),(48,116),86,8),
 'stagger-1':P((54,114),(55,79),(56,64),(72,136),(84,158),(46,142),(38,158),(72,110),(80,134),(46,99),(48,119),88,8),
 # 逼近/后撤步伐(脚交替)
 'advance-0':P((56,92),(61,54),(65,36),(74,118),(88,150),(46,124),(36,158),(72,72),(82,86),(48,76),(58,90),-28,10),
 'advance-1':P((58,93),(62,55),(66,37),(70,126),(78,158),(42,118),(30,146),(74,74),(84,88),(48,77),(58,91),-22,12),
 'retreat-0':P((54,92),(58,54),(62,36),(68,124),(78,158),(40,118),(26,148),(72,72),(82,84),(47,75),(57,89),-34,12),
 'retreat-1':P((54,93),(58,55),(62,37),(70,120),(82,152),(43,124),(33,158),(72,74),(82,86),(47,76),(57,90),-30,10),
 'win-0':P((56,92),(60,54),(64,36),(69,122),(78,158),(45,120),(36,158),(72,66),(78,52),(48,78),(54,94),158,6),
}

def draw_figure(pal,pose,enemy=False):
    img=Image.new("RGBA",(W,H),(0,0,0,0));d=ImageDraw.Draw(img);p=POSES[pose]
    hip,sh,head=p['hip'],p['sh'],p['head']
    limb(d,hip,p['kb'],10,7.5,pal['pants_d']);limb(d,p['kb'],p['fb'],7.5,5.5,pal['pants_d'])
    limb(d,p['fb'],(p['fb'][0]+11,160),4.5,4,pal['boot'])
    flare=p['coat']
    d.polygon([(hip[0]-12,hip[1]-6),(hip[0]+12,hip[1]-4),(hip[0]+8,hip[1]+34),
               (hip[0]-16-flare,hip[1]+40),(hip[0]-14,hip[1]+8)],fill=pal['coat_d'])
    limb(d,hip,p['kf'],10.5,8,pal['pants']);limb(d,p['kf'],p['ff'],8,5.5,pal['pants'])
    limb(d,p['ff'],(p['ff'][0]+12,160),4.5,4,pal['boot'])
    d.polygon([(sh[0]-13,sh[1]-4),(sh[0]+13,sh[1]-2),(hip[0]+12,hip[1]+10),(hip[0]-12,hip[1]+12)],fill=pal['coat'])
    d.polygon([(sh[0]+2,sh[1]-3),(sh[0]+13,sh[1]-2),(hip[0]+12,hip[1]+10),(hip[0]+2,hip[1]+11)],fill=pal['coat_l'])
    d.line([(sh[0]+4,sh[1]+2),(hip[0]+2,hip[1]+6)],fill=pal['coat_d'],width=2)
    d.line([(hip[0]-12,hip[1]+2),(hip[0]+12,hip[1]+1)],fill=(16,17,20),width=4)
    d.rectangle([hip[0]+1,hip[1]-1,hip[0]+7,hip[1]+4],fill=pal['accent'])
    if enemy:
        d.polygon([(sh[0]-10,sh[1]+4),(sh[0]+11,sh[1]+5),(sh[0]+9,sh[1]+24),(sh[0]-8,sh[1]+23)],fill=pal['coat_l'])
        d.line([(sh[0]-9,sh[1]+14),(sh[0]+10,sh[1]+15)],fill=pal['coat_d'],width=2)
        d.line([(hip[0]-11,hip[1]+16),(hip[0]+11,hip[1]+15)],fill=pal['coat_d'],width=3)  # 裙甲
    limb(d,(sh[0]-6,sh[1]+4),p['eb'],7,5.5,pal['coat_d']);limb(d,p['eb'],p['hb'],5.5,4.5,pal['coat_d'])
    d.ellipse([p['hb'][0]-4,p['hb'][1]-4,p['hb'][0]+4,p['hb'][1]+4],fill=pal['skin_d'])
    hx,hy=head
    limb(d,(sh[0]+2,sh[1]-2),(hx,hy+9),5,5,pal['skin_d'])
    d.polygon([(hx-8,hy-11),(hx+7,hy-12),(hx+10,hy-2),(hx+8,hy+8),(hx+2,hy+13),(hx-5,hy+11),(hx-9,hy+2)],fill=pal['skin'])
    if enemy:
        d.polygon([(hx-10,hy-13),(hx+8,hy-14),(hx+12,hy-4),(hx+11,hy+6),(hx+4,hy+12),(hx-6,hy+11),(hx-11,hy+2)],fill=(38,40,44))
        d.polygon([(hx-10,hy-13),(hx+8,hy-14),(hx+11,hy-7),(hx-10,hy-6)],fill=(60,65,72))
        d.line([(hx-2,hy-1),(hx+10,hy-2)],fill=pal['eye'],width=3)
        d.line([(hx+2,hy+7),(hx+9,hy+6)],fill=(20,20,22),width=2)
        d.line([(hx-8,hy-12),(hx-10,hy+8)],fill=pal['accent'],width=2)
    else:
        d.polygon([(hx-9,hy-12),(hx+7,hy-13),(hx+10,hy-6),(hx+4,hy-8),(hx-2,hy-5),(hx-7,hy-8),
                   (hx-9,hy-2),(hx-10,hy+8),(hx-6,hy+6),(hx-7,hy-4)],fill=pal['hair'])
        d.point((hx+6,hy),fill=pal['eye']);d.point((hx+7,hy),fill=pal['eye'])
        d.line([(hx+8,hy+3),(hx+10,hy+5)],fill=pal['skin_d'],width=1)
    d.polygon([(sh[0]-9,sh[1]-6),(sh[0]+11,sh[1]-7),(sh[0]+12,sh[1]+1),(sh[0]-8,sh[1]+2)],fill=pal['scarf'])
    tail=8+flare//2
    d.polygon([(sh[0]-8,sh[1]-2),(sh[0]-8-tail,sh[1]+6+flare//3),(sh[0]-3-tail,sh[1]+12+flare//3),(sh[0]-2,sh[1]+4)],fill=pal['scarf_d'])
    limb(d,(sh[0]+7,sh[1]+4),p['ef'],7.5,6,pal['coat'])
    if enemy: d.line([p['ef'],(p['ef'][0]+3,p['ef'][1]+5)],fill=pal['accent'],width=4)
    limb(d,p['ef'],p['hf'],6,5,pal['coat'])
    blade(d,p['hf'],p['ang'],pal['blade_len'],pal,smear=p['smear'])
    d.ellipse([p['hf'][0]-4.5,p['hf'][1]-4.5,p['hf'][0]+4.5,p['hf'][1]+4.5],fill=pal['skin'])
    return img

def draw_roll(pal,stage,enemy=False):
    """翻滚闪避4帧: 下潜抱膝->团身滚动(头脚互换)->滚出->起身架势"""
    img=Image.new("RGBA",(W,H),(0,0,0,0));d=ImageDraw.Draw(img)
    if stage==0:  # 下潜前扑
        limb(d,(58,118),(78,138),10,8,pal['pants']);limb(d,(78,138),(90,158),8,5.5,pal['pants'])
        limb(d,(58,118),(42,140),10,7.5,pal['pants_d']);limb(d,(42,140),(30,158),7.5,5.5,pal['pants_d'])
        d.polygon([(44,86),(72,92),(66,124),(40,122)],fill=pal['coat'])
        d.polygon([(58,88),(72,92),(66,124),(54,122)],fill=pal['coat_l'])
        limb(d,(66,96),(86,116),7,5.5,pal['coat']);limb(d,(86,116),(96,132),5.5,4.5,pal['coat'])
        blade(d,(96,132),52,pal['blade_len']*0.8,pal)
        d.ellipse([66,70,90,94],fill=pal['skin'] if not enemy else (38,40,44))
        if enemy: d.line([(76,82),(88,81)],fill=pal['eye'],width=3)
        else: d.polygon([(66,72),(88,70),(90,80),(68,82)],fill=pal['hair'])
        d.polygon([(52,84),(74,88),(72,96),(50,94)],fill=pal['scarf'])
    elif stage==1:  # 团身: 背朝上,头 tucked,腿折叠
        d.ellipse([34,96,94,152],fill=pal['coat'])
        d.ellipse([40,100,92,148],fill=pal['coat'])
        d.arc([38,98,96,152],200,340,fill=pal['coat_l'],width=6)
        limb(d,(52,140),(76,146),9,7,pal['pants']);limb(d,(76,146),(92,138),7,5,pal['pants'])
        limb(d,(48,128),(66,142),8,6,pal['pants_d'])
        d.ellipse([78,116,100,138],fill=pal['skin'] if not enemy else (38,40,44))
        if enemy: d.line([(86,127),(98,126)],fill=pal['eye'],width=3)
        else: d.polygon([(78,118),(99,117),(100,128),(80,129)],fill=pal['hair'])
        d.polygon([(62,104),(84,110),(80,120),(58,116)],fill=pal['scarf'])
        blade(d,(88,140),18,pal['blade_len']*0.75,pal)
        for i in range(3): d.line([(26-i*6,150-i*4),(40-i*6,150-i*4)],fill=(160,200,230,120),width=2)
    elif stage==2:  # 滚出: 一手撑地一腿蹬出
        limb(d,(56,122),(80,140),10,8,pal['pants']);limb(d,(80,140),(98,156),8,5.5,pal['pants'])
        limb(d,(56,122),(40,144),10,7.5,pal['pants_d']);limb(d,(40,144),(52,158),7.5,5.5,pal['pants_d'])
        d.polygon([(42,92),(68,88),(64,128),(38,126)],fill=pal['coat'])
        limb(d,(60,96),(82,124),7,5.5,pal['coat']);limb(d,(82,124),(92,148),5.5,4.5,pal['coat'])  # 撑地手
        limb(d,(48,96),(34,116),6.5,5,pal['coat_d'])
        blade(d,(34,116),120,pal['blade_len']*0.8,pal)
        d.ellipse([56,68,80,92],fill=pal['skin'] if not enemy else (38,40,44))
        if enemy: d.line([(66,80),(78,79)],fill=pal['eye'],width=3)
        else: d.polygon([(56,70),(78,68),(80,78),(58,80)],fill=pal['hair'])
        d.polygon([(46,88),(68,86),(68,95),(44,97)],fill=pal['scarf'])
    else:  # 起身回架势(低位)
        return draw_figure(pal,'guard-0',enemy)
    return img

def draw_down(pal,stage,enemy=False):
    img=Image.new("RGBA",(W,H),(0,0,0,0));d=ImageDraw.Draw(img)
    if stage==0:  # 跪倒: 一膝着地手撑地头垂
        limb(d,(54,116),(76,140),10,8,pal['pants']);limb(d,(76,140),(92,158),8,5.5,pal['pants'])
        limb(d,(54,116),(44,142),10,7.5,pal['pants_d']);limb(d,(44,142),(58,158),7.5,5.5,pal['pants_d'])
        d.polygon([(40,74),(66,72),(62,122),(36,120)],fill=pal['coat'])
        limb(d,(60,82),(80,118),7,5.5,pal['coat']);limb(d,(80,118),(88,150),5.5,4.5,pal['coat'])
        blade(d,(88,150),84,pal['blade_len']*0.8,pal)
        d.ellipse([46,48,70,72],fill=pal['skin'] if not enemy else (38,40,44))
        if enemy: d.line([(56,60),(68,59)],fill=pal['eye'],width=3)
        else: d.polygon([(46,50),(68,48),(70,60),(48,62)],fill=pal['hair'])
        d.polygon([(40,70),(64,69),(64,78),(38,79)],fill=pal['scarf'])
    elif stage==1:  # 侧倒中
        limb(d,(48,132),(78,142),9,7,pal['pants']);limb(d,(78,142),(100,152),7,5,pal['pants'])
        limb(d,(46,140),(72,152),8.5,6.5,pal['pants_d']);limb(d,(72,152),(94,158),6.5,4.5,pal['pants_d'])
        d.polygon([(26,112),(56,122),(52,148),(24,142)],fill=pal['coat'])
        limb(d,(38,124),(58,146),6.5,5,pal['coat'])
        d.ellipse([14,104,38,128],fill=pal['skin'] if not enemy else (38,40,44))
        if enemy: d.line([(24,116),(36,115)],fill=pal['eye'],width=3)
        else: d.polygon([(14,106),(36,104),(38,116),(16,118)],fill=pal['hair'])
        d.polygon([(24,112),(44,118),(42,127),(22,122)],fill=pal['scarf'])
        blade(d,(62,154),10,pal['blade_len']*0.85,pal)
    else:  # 倒地不起,武器脱手
        limb(d,(52,146),(82,150),8,6,pal['pants_d']);limb(d,(82,150),(108,146),6,4.5,pal['pants_d'])
        limb(d,(50,140),(80,138),8.5,6.5,pal['pants']);limb(d,(80,138),(104,134),6.5,4.5,pal['pants'])
        d.polygon([(24,132),(56,130),(60,148),(26,152)],fill=pal['coat'])
        d.polygon([(24,132),(44,131),(46,150),(26,152)],fill=pal['coat_l'])
        limb(d,(34,138),(16,150),6,5,pal['coat_d'])
        d.ellipse([8,128,28,148],fill=pal['skin'] if not enemy else (38,40,44))
        if enemy: d.line([(12,136),(24,135)],fill=pal['eye'],width=3)
        else: d.polygon([(8,130),(26,128),(28,136),(10,138)],fill=pal['hair'])
        d.polygon([(22,130),(40,129),(40,136),(22,137)],fill=pal['scarf'])
        blade(d,(92,160),2,pal['blade_len']*0.85,pal)
    return img

def draw_getup(pal,stage,enemy=False):
    if stage==0: return draw_down(pal,1,enemy)   # 侧卧撑起
    if stage==1: return draw_down(pal,0,enemy)   # 跪撑
    return draw_figure(pal,'stagger-0',enemy)    # 摇晃站起

def wrap(im):
    c=Image.new("RGBA",(192,192),(0,0,0,0));c.paste(im,(16,16),im);return c
if __name__=="__main__":
    n=0
    for pose in POSES:
        wrap(draw_figure(HERO,pose)).save(os.path.join(OUT,f"bt2-hero-{pose}.png"))
        wrap(draw_figure(ENEMY,pose,True)).save(os.path.join(OUT,f"bt2-enemy-{pose}.png"));n+=2
    for i in range(4):
        wrap(draw_roll(HERO,i)).save(os.path.join(OUT,f"bt2-hero-dodge-{i}.png"))
        wrap(draw_roll(ENEMY,i,True)).save(os.path.join(OUT,f"bt2-enemy-dodge-{i}.png"));n+=2
    for i in range(3):
        wrap(draw_down(HERO,i)).save(os.path.join(OUT,f"bt2-hero-down-{i}.png"))
        wrap(draw_down(ENEMY,i,True)).save(os.path.join(OUT,f"bt2-enemy-down-{i}.png"))
        wrap(draw_getup(HERO,i)).save(os.path.join(OUT,f"bt2-hero-getup-{i}.png"))
        wrap(draw_getup(ENEMY,i,True)).save(os.path.join(OUT,f"bt2-enemy-getup-{i}.png"));n+=4
    names=list(POSES.keys())+[f"dodge-{i}" for i in range(4)]+[f"down-{i}" for i in range(3)]+[f"getup-{i}" for i in range(3)]
    cols=8;rows=(len(names)+cols-1)//cols
    sheet=Image.new("RGBA",(192*cols,192*rows*2),(22,26,36,255))
    for r,(pal,en) in enumerate([(HERO,False),(ENEMY,True)]):
        for i,name in enumerate(names):
            if name.startswith("dodge"): im=draw_roll(pal,int(name[-1]),en)
            elif name.startswith("down"): im=draw_down(pal,int(name[-1]),en)
            elif name.startswith("getup"): im=draw_getup(pal,int(name[-1]),en)
            else: im=draw_figure(pal,name,en)
            im=wrap(im);sheet.paste(im,((i%cols)*192,r*192*rows+(i//cols)*192),im)
    sheet.save(os.path.join(os.path.dirname(OUT),"battle-p2-sheet.png"))
    print("p2 frames",n,"sheet",sheet.size)
