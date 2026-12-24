# [护栏 Hao 2026-12-24] 人物帧大包已接入, 禁止旧生成器覆盖新素材。
# 确需回滚旧帧时用 assets-characters-v1/backup-old-assets/ 备份, 不要重跑本脚本;
# 实在要跑须显式 NIGHTINGALE_ALLOW_OLD_CHAR_GEN=1 并先备份 assets/。
import os as _os
if _os.environ.get("NIGHTINGALE_ALLOW_OLD_CHAR_GEN") != "1":
    raise SystemExit("已拦截: 旧人物生成器禁止覆盖人物帧大包素材 (见 docs/10_人物帧接入.md)")
# 双击跑动帧: 以hero2上身(前倾剪切)+重绘大步幅双腿交替+双臂反相摆动
from PIL import Image, ImageDraw
import math
W,H=64,84
COAT=(38,46,58,255); COAT_D=(26,32,42,255); PANTS=(52,62,76,255); PANTS_D=(36,44,56,255)
BOOT=(18,18,22,255); SKIN=(198,150,116,255); SCARF=(40,110,230,255)
def limb(d,p0,p1,p2,w,c):
    d.line([p0,p1],fill=c,width=w); d.line([p1,p2],fill=c,width=w-1)
    for p in (p0,p1):
        d.ellipse([p[0]-w//2,p[1]-w//2,p[0]+w//2,p[1]+w//2],fill=c)
for i in range(8):
    ph=i/8*2*math.pi
    im=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    src=Image.open(f'assets/hero2-{i}.png').convert('RGBA')
    # 上身: y<54, 前倾剪切(越靠上越向+x), 整体右移9给后蹬腿留位, 上下浮动
    bob=int(round(-1.5*abs(math.sin(ph))))  # 腾空最高
    upper=src.crop((0,0,46,54))
    for y in range(54):
        shift=9+int(round((54-y)/54*4))
        row=upper.crop((0,y,46,y+1))
        im.paste(row,(shift,y+bob),row)
    d=ImageDraw.Draw(im)
    hip=(9+24,50+bob)
    # 双腿: 相位相反; 前摆腿伸直前伸, 后蹬腿屈膝后摆脚尖离地
    for leg in range(2):
        a=ph+leg*math.pi
        swing=math.sin(a)            # >0 前摆
        lift=max(0.0,math.cos(a))    # 摆动期抬膝
        knee=(hip[0]+swing*13, hip[1]+15-lift*7)
        foot=(hip[0]+swing*19, 82-lift*10-max(0.0,-swing)*4)
        c=PANTS if leg==0 else PANTS_D
        limb(d,hip,knee,foot,6 if leg==0 else 5,c)
        d.line([foot,(foot[0]+5,foot[1])],fill=BOOT,width=3)  # 鞋
    # 外套下摆向后飘
    d.polygon([(hip[0]-7,hip[1]-6),(hip[0]+3,hip[1]-4),(hip[0]-10,hip[1]+9+int(2*math.sin(ph*2)))],fill=COAT_D)
    # 双臂反相: 近臂与对侧腿同相(即与同侧腿反相), 屈肘摆动
    sh=(9+27,26+bob)
    for arm in range(2):
        a=ph+math.pi+arm*math.pi
        swing=math.sin(a)
        elbow=(sh[0]+swing*6-3, sh[1]+12)
        hand=(elbow[0]+swing*4+5, elbow[1]-4)  # 屈肘手向前上, 前臂连通
        c=(62,76,96,255) if arm==0 else COAT_D
        limb(d,sh,elbow,hand,6 if arm==0 else 5,c)
        d.ellipse([hand[0]-2,hand[1]-2,hand[0]+1,hand[1]+1],fill=SKIN)
    # 围巾尾向后飘
    d.line([(9+22,20+bob),(9+12,23+bob+int(2*math.sin(ph*2+1)))],fill=SCARF,width=3)
    im.save(f'assets/hero-run-{i}.png')
sheet=Image.new('RGBA',(W*8*3,H*3),(20,20,30,255))
for i in range(8):
    f=Image.open(f'assets/hero-run-{i}.png').resize((W*3,H*3),Image.NEAREST)
    sheet.paste(f,(i*W*3,0),f)
sheet.save('run-sheet.png'); print('ok')
