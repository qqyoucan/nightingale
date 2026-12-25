#!/usr/bin/env python3
"""C2 enemy battle frames v2: articulated pixel bodies.

No whole-sprite rotation, no pasted exploration sprite, no detached weapon
layer. Every frame is drawn from character-specific joint poses; the baton is
gripped by the guard's hand and R-09's metal forearm is socketed into the
sleeved upper arm. Exploration appearance/palette is frozen as reference.
Output: 17 FRAME_N groups / 145 frames + death4 + rim masks + motion anchors.
"""
import json, math, os
from PIL import Image, ImageDraw

ROOT=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(ROOT,"assets")
FRAME_N={"idle":2,"stance":12,"slash":12,"heavy":12,"heavyhit":12,"heavymiss":12,
 "heavyparried":12,"parry":12,"sidestep":12,"thrust":6,"counter":8,"guard":5,
 "break":8,"walk":8,"hit":4,"down":4,"getup":4}
assert sum(FRAME_N.values())==145

# Frozen exploration palettes: guard tan shirt/black vest/orange armband;
# R-09 grey work jacket, dark teal trousers, grey hair, dark metal forearm.
PAL={
 "contractguard":dict(skin=(190,145,112),skin_d=(128,88,64),hair=(35,31,29),
  shirt=(151,116,82),shirt_d=(101,76,55),vest=(43,42,43),vest_l=(72,68,64),
  pants=(48,45,43),pants_d=(29,28,27),shoe=(24,22,21),accent=(205,105,38),
  metal=(55,59,66),metal_l=(112,120,130),outline=(18,16,15)),
 "reclaimworker":dict(skin=(181,139,111),skin_d=(119,84,62),hair=(128,126,120),
  shirt=(105,108,102),shirt_d=(68,72,68),vest=(82,86,80),vest_l=(126,130,120),
  pants=(45,58,58),pants_d=(27,38,39),shoe=(25,25,24),accent=(128,52,43),
  metal=(48,54,58),metal_l=(132,142,146),outline=(17,18,18))}

def P(x,y): return (float(x),float(y))
def lerp(a,b,t): return a+(b-a)*t
def lp(a,b,t): return (lerp(a[0],b[0],t),lerp(a[1],b[1],t))
def smooth(t): return t*t*(3-2*t)

# Joint pose: hip, neck, head, front/back elbow+wrist, front/back knee+foot.
# Facing right. Feet are explicit so weight/footwork changes every action.
BASE={
 # Guard: stocky, shoulders raised, knees soft, baton kept close and high.
 "contractguard":dict(hip=P(76,67),neck=P(79,40),head=P(84,31),
  ef=P(90,50),wf=P(91,39),eb=P(68,52),wb=P(76,62),
  kf=P(84,85),ff=P(89,103),kb=P(67,84),fb=P(61,103)),
 # R-09: leaner, head lowered, heavy metal arm hangs forward, other arm back.
 "reclaimworker":dict(hip=P(75,66),neck=P(80,39),head=P(85,31),
  ef=P(91,53),wf=P(101,67),eb=P(66,51),wb=P(61,64),
  kf=P(83,84),ff=P(88,103),kb=P(66,85),fb=P(60,103))}

def pose(who,**kw):
 p={k:v for k,v in BASE[who].items()}
 for k,v in kw.items(): p[k]=P(*v)
 return p

def keys(who,act):
 g=who=="contractguard"
 # Character-specific timing/weight: guard overcommits late and stumbles;
 # R-09 winds through hips and lets the heavy forearm drag the torso.
 if act=="idle":
  return [(0,pose(who)),(1,pose(who,hip=(76,68),neck=(79,41),head=(84,32),
   wf=(91,41) if g else (101,69),wb=(76,63) if g else (61,65)))]
 if act=="stance":
  a=pose(who); b=pose(who,hip=(74,69),neck=(78,42),head=(84,33),
   ef=(91,52) if g else (92,55),wf=(90,40) if g else (103,69),
   eb=(67,54) if g else (65,53),wb=(74,63) if g else (59,66),
   kf=(88,86),ff=(94,103),kb=(64,86),fb=(56,103))
  c=pose(who,hip=(77,67),neck=(80,40),head=(85,31),ff=(93,103),fb=(59,103))
  return [(0,a),(.35,b),(.7,c),(1,a)]
 if act=="walk":
  out=[]
  for i in range(5):
   ph=i/4*math.tau; s=math.sin(ph); c=math.cos(ph)
   out.append((i/4,pose(who,hip=(76,67+abs(c)),neck=(80,40+abs(c)),head=(85,32+abs(c)),
    ef=(88-4*s,51),wf=(91-5*s,42) if g else (99-4*s,66),
    eb=(69+4*s,52),wb=(72+5*s,62) if g else (63+4*s,64),
    kf=(80+11*s,84-4*max(c,0)),ff=(76+17*s,103-5*max(c,0)),
    kb=(72-11*s,84-4*max(-c,0)),fb=(76-17*s,103-5*max(-c,0)))))
  return out
 if act=="slash": # contact near frame 6
  return [(0,pose(who)),(.25,pose(who,hip=(72,68),neck=(75,41),head=(80,32),
    ef=(84,42),wf=(82,27) if g else (88,34),eb=(62,53),wb=(70,64),
    kf=(84,86),ff=(90,103),kb=(60,85),fb=(49,103))),
   (.52,pose(who,hip=(82,66),neck=(88,40),head=(93,31),
    ef=(100,45),wf=(116,43) if g else (121,51),eb=(72,53),wb=(66,65),
    kf=(94,84),ff=(105,103),kb=(70,87),fb=(58,103))),
   (.78,pose(who,hip=(84,68),neck=(89,43),head=(94,34),
    ef=(101,55),wf=(112,68) if g else (116,76),eb=(74,55),wb=(70,66),
    kf=(96,86),ff=(104,103),kb=(72,88),fb=(63,103))),
   (1,pose(who,hip=(79,68),neck=(82,42),head=(87,33),ef=(93,53),
    wf=(98,50) if g else (106,69),ff=(98,103),fb=(58,103)))]
 if act=="thrust": # contact frame 3
  return [(0,pose(who)),(.3,pose(who,hip=(71,68),neck=(74,41),head=(79,32),
    ef=(83,52),wf=(84,46) if g else (91,61),kf=(83,86),ff=(89,103),fb=(50,103))),
   (.58,pose(who,hip=(83,66),neck=(90,40),head=(95,31),
    ef=(104,45),wf=(121,42) if g else (126,49),eb=(73,54),wb=(65,66),
    kf=(96,84),ff=(107,103),kb=(71,87),fb=(59,103))),
   (1,pose(who,hip=(79,68),neck=(83,42),head=(88,33),ef=(94,52),
    wf=(101,49) if g else (108,67),ff=(99,103),fb=(58,103)))]
 if act=="counter":
  return [(0,pose(who,hip=(73,68),neck=(76,42),head=(81,33),ef=(89,55),
    wf=(99,62) if g else (105,72),ff=(91,103),fb=(52,103))),
   (.42,pose(who,hip=(82,66),neck=(88,40),head=(93,31),ef=(101,43),
    wf=(117,35) if g else (121,43),eb=(72,53),wb=(65,65),ff=(105,103),fb=(59,103))),
   (1,pose(who))]
 if act=="heavy": # contact frame 8 (p=.88 in battle mapping)
  return [(0,pose(who)),(.45,pose(who,hip=(70,70),neck=(72,43),head=(77,34),
    ef=(79,39),wf=(72,20) if g else (80,27),eb=(60,55),wb=(68,66),
    kf=(82,87),ff=(88,103),kb=(58,86),fb=(46,103))),
   (.72,pose(who,hip=(76,68),neck=(80,41),head=(85,32),ef=(91,38),
    wf=(94,18) if g else (101,25),ff=(96,103),fb=(52,103))),
   (.88,pose(who,hip=(84,69),neck=(91,44),head=(96,35),
    ef=(104,54),wf=(119,72) if g else (124,80),eb=(74,56),wb=(67,67),
    kf=(97,86),ff=(108,103),kb=(73,88),fb=(62,103))),
   (1,pose(who,hip=(85,70),neck=(91,46),head=(96,37),ef=(103,58),
    wf=(114,76) if g else (119,84),ff=(106,103),fb=(64,103)))]
 if act=="heavyhit":
  return [(0,pose(who,hip=(84,69),neck=(91,44),head=(96,35),ef=(104,54),
    wf=(119,72) if g else (124,80),ff=(108,103),fb=(62,103))),
   (.55,pose(who,hip=(83,71),neck=(89,47),head=(94,38),ef=(102,59),
    wf=(115,79) if g else (120,86),kf=(96,88),ff=(106,103),fb=(64,103))),
   (1,pose(who,hip=(80,69),neck=(85,43),head=(90,34),ef=(97,54),
    wf=(106,64) if g else (112,74),ff=(101,103),fb=(59,103)))]
 if act=="heavymiss":
  return [(0,pose(who,hip=(84,69),neck=(91,44),head=(96,35),ef=(104,54),
    wf=(119,72) if g else (124,80),ff=(108,103),fb=(62,103))),
   (.45,pose(who,hip=(89,72),neck=(98,50),head=(104,41),ef=(110,63),
    wf=(124,84) if g else (128,91),eb=(78,58),wb=(72,70),
    kf=(101,89),ff=(112,103),kb=(78,90),fb=(70,103))),
   (1,pose(who,hip=(82,70),neck=(87,45),head=(92,36),ef=(99,56),
    wf=(108,69) if g else (114,78),ff=(103,103),fb=(61,103)))]
 if act=="heavyparried":
  return [(0,pose(who,hip=(84,69),neck=(91,44),head=(96,35),ef=(104,54),
    wf=(119,72) if g else (124,80),ff=(108,103),fb=(62,103))),
   (.4,pose(who,hip=(72,68),neck=(72,40),head=(75,31),ef=(84,39),
    wf=(78,22) if g else (84,30),eb=(61,52),wb=(67,64),
    kf=(83,86),ff=(90,103),kb=(61,86),fb=(48,103))),
   (1,pose(who))]
 if act=="parry":
  return [(0,pose(who)),(.45,pose(who,hip=(78,69),neck=(82,42),head=(87,33),
    ef=(96,48),wf=(108,35) if g else (113,48),eb=(69,54),wb=(74,64),
    kf=(91,86),ff=(99,103),fb=(56,103))),(1,pose(who))]
 if act=="guard":
  return [(0,pose(who)),(.45,pose(who,hip=(73,70),neck=(76,43),head=(81,34),
    ef=(88,55),wf=(94,34) if g else (102,55),eb=(64,55),wb=(73,65),
    kf=(88,87),ff=(96,103),kb=(62,87),fb=(51,103))),
   (1,pose(who,hip=(75,69),neck=(78,42),head=(83,33),ef=(89,53),
    wf=(92,38) if g else (101,62),ff=(95,103),fb=(55,103)))]
 if act=="sidestep":
  return [(0,pose(who)),(.45,pose(who,hip=(62,71),neck=(64,44),head=(68,35),
    ef=(76,54),wf=(82,43) if g else (88,66),eb=(52,56),wb=(58,67),
    kf=(73,88),ff=(80,103),kb=(52,89),fb=(39,103))),
   (1,pose(who,hip=(70,69),neck=(73,42),head=(78,33),ef=(84,52),
    wf=(86,42) if g else (94,67),ff=(88,103),fb=(48,103)))]
 if act=="hit":
  return [(0,pose(who)),(.35,pose(who,hip=(70,69),neck=(68,41),head=(66,31),
    ef=(82,43),wf=(91,29) if g else (96,43),eb=(56,49),wb=(49,61),
    kf=(83,87),ff=(91,103),kb=(59,88),fb=(46,103))),
   (.75,pose(who,hip=(72,70),neck=(72,44),head=(74,35),ef=(85,54),
    wf=(91,48) if g else (98,68),ff=(92,103),fb=(50,103))),(1,pose(who))]
 if act=="break":
  return [(0,pose(who,hip=(73,70),neck=(76,43),head=(81,34),ef=(88,55),
    wf=(94,34) if g else (102,55),ff=(96,103),fb=(51,103))),
   (.4,pose(who,hip=(66,70),neck=(63,42),head=(61,32),ef=(76,38),
    wf=(65,20) if g else (72,34),eb=(54,52),wb=(47,64),
    kf=(78,88),ff=(86,103),kb=(55,89),fb=(41,103))),
   (1,pose(who,hip=(71,70),neck=(72,44),head=(76,35),ef=(83,55),
    wf=(88,50) if g else (94,70),ff=(90,103),fb=(49,103)))]
 if act in ("down","death"):
  # Kneel -> hip drops/hand catches -> side-lying with bent legs. Joint pose,
  # never a rotated standing sprite.
  return [(0,pose(who)),(.34,pose(who,hip=(72,76),neck=(76,51),head=(81,42),
    ef=(88,66),wf=(97,82) if g else (104,88),eb=(62,62),wb=(57,76),
    kf=(84,91),ff=(91,103),kb=(61,94),fb=(49,103))),
   (.68,pose(who,hip=(67,88),neck=(76,72),head=(84,64),
    ef=(90,84),wf=(104,99) if g else (111,101),eb=(58,80),wb=(50,94),
    kf=(79,96),ff=(91,103),kb=(57,98),fb=(43,103))),
   (1,pose(who,hip=(61,96),neck=(82,91),head=(94,89),
    ef=(91,95),wf=(108,101) if g else (115,102),eb=(70,98),wb=(58,102),
    kf=(48,94),ff=(35,101),kb=(51,99),fb=(39,104)))]
 if act=="getup":
  d=keys(who,"down"); return [(0,d[-1][1]),(.38,d[2][1]),(.72,d[1][1]),(1,pose(who))]
 raise KeyError(act)

def sample(who,act,p):
 ks=keys(who,act)
 for (t0,a),(t1,b) in zip(ks,ks[1:]):
  if p<=t1:
   t=smooth((p-t0)/max(t1-t0,1e-6))
   return {k:lp(a[k],b[k],t) for k in a}
 return ks[-1][1]

def seg(d,a,b,w,col,outline,hi=None):
 dx,dy=b[0]-a[0],b[1]-a[1]; L=max(math.hypot(dx,dy),1); nx,ny=-dy/L,dx/L
 for ww,cc in [(w+2,outline),(w,col)]:
  d.polygon([(a[0]+nx*ww/2,a[1]+ny*ww/2),(b[0]+nx*ww/2,b[1]+ny*ww/2),
             (b[0]-nx*ww/2,b[1]-ny*ww/2),(a[0]-nx*ww/2,a[1]-ny*ww/2)],fill=cc+(255,))
 if hi:
  d.line([(a[0]+nx*w*.22,a[1]+ny*w*.22),(b[0]+nx*w*.22,b[1]+ny*w*.22)],fill=hi+(255,),width=2)
 d.ellipse([a[0]-w/2,a[1]-w/2,a[0]+w/2,a[1]+w/2],fill=col+(255,))
 d.ellipse([b[0]-w/2,b[1]-w/2,b[0]+w/2,b[1]+w/2],fill=col+(255,))

def shoe(d,foot,pal,back=False):
 x,y=foot; col=pal["shoe"]
 d.polygon([(x-5,y-4),(x+3,y-4),(x+9,y-1),(x+9,y+1),(x-5,y+1)],fill=col+(255,))
 d.line([(x-4,y-3),(x+7,y-1)],fill=(70,64,58,255),width=1)

def hand(d,p,pal,metal=False):
 col=pal["metal"] if metal else pal["skin"]
 d.ellipse([p[0]-4,p[1]-4,p[0]+4,p[1]+4],fill=col+(255,),outline=pal["outline"]+(255,))
 if metal:
  for i in range(3): d.line([(p[0]+1,p[1]-3+i*3),(p[0]+7,p[1]-3+i*3)],fill=pal["metal_l"]+(255,),width=2)

def draw(who,act,p):
 pal=PAL[who]; q=sample(who,act,p); im=Image.new("RGBA",(160,112),(0,0,0,0)); d=ImageDraw.Draw(im)
 g=who=="contractguard"; lying=p>.65 if act in ("down","death") else False
 # back limbs
 seg(d,q["hip"],q["kb"],9,pal["pants_d"],pal["outline"])
 seg(d,q["kb"],q["fb"],7,pal["pants_d"],pal["outline"],pal["pants"]); shoe(d,q["fb"],pal,True)
 seg(d,q["neck"],q["eb"],8,pal["shirt_d"],pal["outline"])
 seg(d,q["eb"],q["wb"],7,pal["shirt_d"] if g else pal["skin_d"],pal["outline"]); hand(d,q["wb"],pal)
 # torso: tapered jacket/vest with panels, belt and folds
 hip,neck=q["hip"],q["neck"]; dx,dy=neck[0]-hip[0],neck[1]-hip[1]; L=max(math.hypot(dx,dy),1); nx,ny=-dy/L,dx/L
 hw=11 if g else 10; sw=10 if g else 9
 torso=[(hip[0]+nx*hw,hip[1]+ny*hw),(neck[0]+nx*sw,neck[1]+ny*sw),
        (neck[0]-nx*sw,neck[1]-ny*sw),(hip[0]-nx*hw,hip[1]-ny*hw)]
 d.polygon(torso,fill=pal["vest"]+(255,),outline=pal["outline"]+(255,))
 # shirt chest V / jacket opening and side light
 chest=lp(neck,hip,.48)
 d.polygon([(neck[0]+nx*5,neck[1]+ny*5),(neck[0]-nx*5,neck[1]-ny*5),chest],fill=pal["shirt"]+(255,))
 d.line([torso[1],torso[0]],fill=pal["vest_l"]+(255,),width=3)
 d.line([lp(neck,hip,.72),lp(neck,hip,.96)],fill=pal["outline"]+(255,),width=3) # belt/placket
 for t in (.35,.58,.8):
  a=lp(neck,hip,t); d.line([(a[0]+nx*6,a[1]+ny*6),(a[0]+nx*2,a[1]+ny*2)],fill=pal["vest_l"]+(255,),width=1)
 if g: d.rectangle([neck[0]+3,neck[1]+7,neck[0]+7,neck[1]+11],fill=pal["accent"]+(255,)) # badge
 else: d.line([(neck[0]-6,neck[1]+8),(neck[0]+5,neck[1]+13)],fill=pal["accent"]+(255,),width=2)
 # front leg
 seg(d,q["hip"],q["kf"],10,pal["pants"],pal["outline"],pal["pants_d"])
 seg(d,q["kf"],q["ff"],8,pal["pants"],pal["outline"],pal["pants_d"]); shoe(d,q["ff"],pal)
 # neck/head profile, hair/cap, eye and jaw; head follows neck pose
 seg(d,neck,q["head"],7,pal["skin_d"],pal["outline"])
 hx,hy=q["head"]; down=act in ("down","death") and p>.65
 d.polygon([(hx-7,hy-7),(hx+4,hy-8),(hx+8,hy-3),(hx+10,hy+1),(hx+7,hy+3),
            (hx+7,hy+7),(hx+1,hy+9),(hx-5,hy+7),(hx-8,hy+1)],fill=pal["skin"]+(255,),outline=pal["outline"]+(255,))
 if g:
  d.polygon([(hx-8,hy-5),(hx-5,hy-10),(hx+5,hy-10),(hx+8,hy-6),(hx+11,hy-5),(hx+4,hy-3),(hx-6,hy-3)],fill=pal["hair"]+(255,))
 else:
  d.polygon([(hx-8,hy-4),(hx-6,hy-10),(hx+4,hy-10),(hx+7,hy-6),(hx+2,hy-4),(hx-5,hy-2)],fill=pal["hair"]+(255,))
  d.line([(hx-6,hy-2),(hx-7,hy+5)],fill=pal["hair"]+(255,),width=3)
 d.point((hx+5,hy),fill=pal["outline"]+(255,)); d.line([(hx+3,hy+5),(hx+7,hy+5)],fill=pal["skin_d"]+(255,),width=1)
 # front arm. Guard sleeve + armband; R-09 sleeve ends in a socket ring.
 seg(d,neck,q["ef"],9,pal["shirt"],pal["outline"],pal["shirt_d"])
 if g:
  a=lp(neck,q["ef"],.45); seg(d,a,lp(neck,q["ef"],.62),9,pal["accent"],pal["outline"])
  seg(d,q["ef"],q["wf"],7,pal["skin"],pal["outline"],pal["skin_d"])
  # baton gripped through fist: butt behind hand, shaft follows forearm line
  vx,vy=q["wf"][0]-q["ef"][0],q["wf"][1]-q["ef"][1]; ll=max(math.hypot(vx,vy),1); ux,uy=vx/ll,vy/ll
  butt=(q["wf"][0]-ux*5,q["wf"][1]-uy*5); tip=(q["wf"][0]+ux*24,q["wf"][1]+uy*24)
  seg(d,butt,tip,5,pal["metal"],pal["outline"],pal["metal_l"]); hand(d,q["wf"],pal)
  anchor=(butt,tip)
 else:
  # socket, segmented forearm, cable and fist are one connected limb
  seg(d,q["ef"],lp(q["ef"],q["wf"],.18),11,pal["metal"],pal["outline"],pal["metal_l"])
  seg(d,lp(q["ef"],q["wf"],.15),lp(q["ef"],q["wf"],.58),10,pal["metal"],pal["outline"],pal["metal_l"])
  seg(d,lp(q["ef"],q["wf"],.58),q["wf"],9,(38,43,47),pal["outline"],pal["metal_l"])
  for t in (.25,.45,.68):
   a=lp(q["ef"],q["wf"],t); d.ellipse([a[0]-3,a[1]-3,a[0]+3,a[1]+3],fill=pal["metal_l"]+(255,))
  cable=[lp(neck,q["ef"],.75),(q["ef"][0]-5,q["ef"][1]+8),lp(q["ef"],q["wf"],.45)]
  d.line(cable,fill=(25,28,30,255),width=2)
  hand(d,q["wf"],pal,True); anchor=(q["ef"],(q["wf"][0]+7,q["wf"][1]))
 # coat/jacket hem and deterministic pixel dither (material, not flat vector)
 if not lying:
  d.polygon([(hip[0]-11,hip[1]-2),(hip[0]+10,hip[1]-2),(hip[0]+7,hip[1]+13),(hip[0]-13,hip[1]+11)],fill=pal["vest"]+(255,),outline=pal["outline"]+(255,))
 px=im.load()
 for y in range(im.height):
  for x in range(im.width):
   r,g,b,a=px[x,y]
   if a and (x*17+y*29)%13==0: px[x,y]=(max(r-18,0),max(g-18,0),max(b-18,0),a)
   elif a and (x*11+y*7)%17==0: px[x,y]=(min(r+14,255),min(g+14,255),min(b+14,255),a)
 return im,anchor

def rim(im,side):
 a=im.split()[3]; out=Image.new("RGBA",im.size,(0,0,0,0)); px=a.load(); op=out.load()
 for y in range(im.height):
  xs=[x for x in range(im.width) if px[x,y]>40]
  if xs:
   for x in (xs[:2] if side=="l" else xs[-2:]): op[x,y]=(255,255,255,255)
 return out

def main():
 anchors={}
 for who in PAL:
  total=0
  for act,n in FRAME_N.items():
   for i in range(n):
    p=i/max(1,n-1); im,(root,tip)=draw(who,act,p); base=os.path.join(OUT,f"btp-{who}-{act}-{i}")
    im.save(base+".png"); rim(im,"l").save(base+"-riml.png"); rim(im,"r").save(base+"-rimr.png")
    anchors[f"btp-{who}-{act}-{i}"]={"base_px":[round(root[0],1),round(root[1],1)],"tip_px":[round(tip[0],1),round(tip[1],1)]}
    total+=1
  for i in range(4):
   im,(root,tip)=draw(who,"death",.55+.15*i); base=os.path.join(OUT,f"btp-{who}-death-{i}")
   im.save(base+".png"); rim(im,"l").save(base+"-riml.png"); rim(im,"r").save(base+"-rimr.png")
   anchors[f"btp-{who}-death-{i}"]={"base_px":[round(root[0],1),round(root[1],1)],"tip_px":[round(tip[0],1),round(tip[1],1)]}
  print(who,total,"+ death4")
 with open(os.path.join(OUT,"c2_enemy_motion_anchors.json"),"w") as f:
  json.dump({"anchors":anchors},f,indent=1)
 # key-pose sheets: stance / attack / hit / down, enlarged nearest
 for who in PAL:
  sheet=Image.new("RGBA",(160*4,112*4),(16,19,24,255))
  rows=[("stance",12),("slash",12),("hit",4),("down",4)]
  for r,(act,n) in enumerate(rows):
   for c in range(4):
    i=round(c/3*(n-1)); im,_=draw(who,act,i/max(1,n-1))
    sheet.alpha_composite(im,(c*160,r*112))
  sheet.resize((1280,896),Image.NEAREST).save(os.path.join(ROOT,f"c2-{who}-keyposes-v2.png"))
 print("anchors",len(anchors))

if __name__=="__main__": main()
