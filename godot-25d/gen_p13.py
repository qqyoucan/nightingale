#!/usr/bin/env python3
"""P1-3 露台女上/中弹瘫倒/拖行/跪地止血/尸体帧 + 血迹弹孔信物贴图。
46x84 与 hero2 同规格（拖行/尸体宽幅），硬 alpha，脚底 ground=81。"""
import math, random
from PIL import Image, ImageDraw
from gen_walk_v7 import C, limb, cleanup
from gen_opening_v9 import (GROUND, HSKIN, HSKIN_D, HHAIR, COAT, COAT_D,
    COAT_L, SCARF, SCARF_D, TROU, TROU_F, WSKIN, WSKIN_D, WHAIR, WHAIR_L,
    TOP, TOP_D, TOP_L, SKIRT, SKIRT_D, BOOT, head)
from gen_xsection_v11 import frame as xsec_frame

BLOOD = C(150, 18, 22)
BLOOD_D = C(96, 8, 14)
BLOOD_L = C(205, 42, 38)


def blood_blob(d, cx, cy, r, seed=1):
    rnd = random.Random(seed)
    for i in range(9):
        a = i / 9 * math.tau
        rr = r * rnd.uniform(0.45, 1.0)
        x, y = cx + math.cos(a) * rr, cy + math.sin(a) * rr * 0.8
        d.ellipse([x - r * .42, y - r * .34, x + r * .42, y + r * .34],
                  fill=BLOOD if i % 3 else BLOOD_D)
    d.ellipse([cx - r * .55, cy - r * .45, cx + r * .55, cy + r * .45],
              fill=BLOOD)
    for i in range(6):  # 喷溅点
        a = rnd.uniform(0, math.tau); rr = r * rnd.uniform(1.1, 1.9)
        x, y = cx + math.cos(a) * rr, cy + math.sin(a) * rr * .75
        d.rectangle([x, y, x + 1.4, y + 1.4], fill=BLOOD_L)


def hero_cowgirl(f):
    """Hao 坐露台椅面朝东（右）后仰，裤子褪到膝、双手扶她髋。"""
    img = Image.new("RGBA", (46, 84), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    ph = f / 8.0; bounce = -abs(math.sin(math.pi * ph)) * 1.2
    hip = (22.0, 58.0); sh = (17.0, 34.0 + bounce)
    # 远腿：大腿向东、膝弯、脚踩地；裤子堆膝下
    limb(d, (hip[0] - 1, hip[1]), (31, 59), HSKIN_D, 6)
    limb(d, (31, 59), (28, GROUND - 4), TROU_F, 6)
    d.polygon([(24, GROUND - 2), (34, GROUND - 2), (34, GROUND + 1),
               (24, GROUND + 1)], fill=BOOT)
    # 远臂扶她远髋
    limb(d, (sh[0] + 1, sh[1] + 2), (30, 47 + bounce), COAT_D, 5)
    d.ellipse([28, 45 + bounce, 32, 49 + bounce], fill=HSKIN_D)
    # 躯干：外套敞开、胸腹裸露后仰
    d.polygon([(sh[0] - 5, sh[1] - 2), (sh[0] + 5, sh[1] - 1),
               (hip[0] + 5, hip[1] + 2), (hip[0] - 5, hip[1] + 2),
               (sh[0] - 6, sh[1] + 8)], fill=HSKIN)
    d.polygon([(sh[0] - 5, sh[1] - 2), (sh[0] - 1, sh[1] - 2),
               (hip[0] - 1, hip[1] + 2), (hip[0] - 5, hip[1] + 2),
               (sh[0] - 6, sh[1] + 8)], fill=COAT)
    d.polygon([(sh[0] + 3, sh[1] - 1), (sh[0] + 6, sh[1] + 2),
               (hip[0] + 5, hip[1] + 2), (hip[0] + 2, hip[1] + 2)],
              fill=COAT_L)
    # 近腿
    limb(d, hip, (35, 58), HSKIN, 7)
    limb(d, (35, 58), (34, GROUND - 4), TROU, 6)
    d.polygon([(30, GROUND - 2), (41, GROUND - 2), (41, GROUND + 1),
               (30, GROUND + 1)], fill=BOOT)
    head(d, 15, 23 + bounce, HSKIN, HHAIR, False)
    d.polygon([(11, 30 + bounce), (21, 29 + bounce), (22, 35 + bounce),
               (11, 36 + bounce)], fill=SCARF)
    d.polygon([(12, 35 + bounce), (17, 35 + bounce), (16, 46 + bounce),
               (11, 44 + bounce)], fill=SCARF_D)
    # 近臂扶她近髋/大腿根
    limb(d, sh, (32, 50 + bounce), COAT_L, 5)
    d.ellipse([30, 48 + bounce, 34.5, 52 + bounce], fill=HSKIN)
    return cleanup(img)


def woman_cowgirl(f, shot=0):
    """映月面朝西（左）跨坐，裙摆堆腰、上衣敞开，双手撑他胸口起伏。
    shot>0 中弹：身体抽动、背/侧喷血（血在东侧出口）。"""
    img = Image.new("RGBA", (46, 84), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    ph = f / 8.0
    bounce = -abs(math.sin(math.pi * ph)) * 4.2
    jerk = (2.2 if f % 2 else -1.2) * shot
    hip = (24.0 + jerk * .4, 51.0 + bounce)
    sh = (27.0 + jerk, 28.0 + bounce * .62)
    # 远腿（东侧膝）脚踩椅边
    limb(d, (hip[0] + 2, hip[1]), (36, 60 + bounce * .3), WSKIN_D, 6)
    limb(d, (36, 60 + bounce * .3), (37, GROUND - 3), WSKIN_D, 5)
    d.polygon([(34, GROUND - 3), (43, GROUND - 3), (43, GROUND),
               (34, GROUND)], fill=BOOT)
    # 远臂撑他肩
    limb(d, (sh[0] - 1, sh[1] + 2), (15, 38 + bounce * .4), TOP_D, 5)
    d.ellipse([13, 36 + bounce * .4, 17, 40 + bounce * .4], fill=WSKIN_D)
    # 躯干：上衣敞开挂肩、胸腹裸露，面朝西胸向西
    d.polygon([(sh[0] - 4, sh[1] - 2), (sh[0] + 5, sh[1] - 2),
               (hip[0] + 5, hip[1] + 2), (hip[0] - 5, hip[1] + 2),
               (sh[0] - 5, sh[1] + 8)], fill=WSKIN)
    d.polygon([(sh[0] + 2, sh[1] - 2), (sh[0] + 6, sh[1] - 1),
               (hip[0] + 5, hip[1] + 2), (hip[0] + 1, hip[1] + 2)],
              fill=TOP)  # 背后衣片
    d.ellipse([sh[0] - 7, sh[1] + 4, sh[0] - 1.5, sh[1] + 10], fill=WSKIN)
    d.ellipse([sh[0] - 6.4, sh[1] + 7.4, sh[0] - 5.2, sh[1] + 8.6],
              fill=WSKIN_D)
    # 裙摆堆在腰胯
    d.polygon([(hip[0] - 7, hip[1] - 4), (hip[0] + 7, hip[1] - 4),
               (hip[0] + 9, hip[1] + 5), (hip[0] - 9, hip[1] + 5)],
              fill=SKIRT)
    d.polygon([(hip[0] - 7, hip[1] - 4), (hip[0], hip[1] - 4),
               (hip[0] - 2, hip[1] + 5), (hip[0] - 9, hip[1] + 5)],
              fill=SKIRT_D)
    # 近腿（西侧膝）跨在他腿外侧，脚踩地
    limb(d, hip, (13, 59 + bounce * .3), WSKIN, 7)
    limb(d, (13, 59 + bounce * .3), (14, GROUND - 3), WSKIN, 5)
    d.polygon([(9, GROUND - 3), (19, GROUND - 3), (19, GROUND),
               (9, GROUND)], fill=BOOT)
    # 头朝西：脸西、长发垂东背
    hx, hy = 25.0 + jerk, 17.0 + bounce * .62
    d.polygon([(hx + 4, hy - 5), (hx - 3, hy - 6), (hx - 5, hy - 2),
               (hx - 7, hy + 2), (hx - 5.5, hy + 3.5), (hx - 6, hy + 5.5),
               (hx - 3, hy + 8.5), (hx + 2, hy + 8), (hx + 4.5, hy + 3)],
              fill=WSKIN)
    d.polygon([(hx + 5, hy - 1), (hx + 4.5, hy - 6), (hx - 1, hy - 7.5),
               (hx - 5, hy - 5), (hx - 4, hy - 1), (hx - 1, hy - 2.5),
               (hx + 1, hy + 1), (hx + 3, hy + 18), (hx + 6, hy + 20),
               (hx + 6, hy + 3)], fill=WHAIR)
    limb(d, (hx + 3, hy - 5), (hx + 5, hy + 16), WHAIR_L, 1)
    d.rectangle([hx - 5, hy + .5, hx - 4, hy + 1.2], fill=C(40, 26, 22))
    # 近臂撑他胸口
    limb(d, sh, (13, 42 + bounce * .4), TOP_L, 5)
    d.ellipse([11, 40 + bounce * .4, 15.5, 44.5 + bounce * .4], fill=WSKIN)
    if shot:
        blood_blob(d, sh[0] + 5, sh[1] + 7, 3.6, 3 + f)
        blood_blob(d, hip[0] + 6, hip[1] - 3, 3.4, 8 + f)
        limb(d, (sh[0] + 6, sh[1] + 9), (sh[0] + 8, hip[1] + 6), BLOOD, 2)
    return cleanup(img)


def woman_slump(f):
    """中弹后瘫倒在他胸前：头垂他肩、双臂垂落、背部血迹扩散。"""
    img = Image.new("RGBA", (46, 84), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    trem = math.sin(f * 2.4) * .7
    hip = (24.0, 54.0); sh = (19.0 + trem, 36.0)
    limb(d, (hip[0] + 2, hip[1]), (36, 61), WSKIN_D, 6)
    limb(d, (36, 61), (37, GROUND - 3), WSKIN_D, 5)
    d.polygon([(34, GROUND - 3), (43, GROUND - 3), (43, GROUND),
               (34, GROUND)], fill=BOOT)
    d.polygon([(sh[0] - 4, sh[1] - 2), (sh[0] + 7, sh[1] - 3),
               (hip[0] + 6, hip[1] + 2), (hip[0] - 5, hip[1] + 2),
               (sh[0] - 5, sh[1] + 8)], fill=WSKIN)
    d.polygon([(sh[0] + 3, sh[1] - 3), (sh[0] + 7, sh[1] - 3),
               (hip[0] + 6, hip[1] + 2), (hip[0] + 1, hip[1] + 2)], fill=TOP_D)
    d.polygon([(hip[0] - 7, hip[1] - 4), (hip[0] + 7, hip[1] - 4),
               (hip[0] + 9, hip[1] + 5), (hip[0] - 9, hip[1] + 5)], fill=SKIRT)
    limb(d, hip, (13, 60), WSKIN, 7)
    limb(d, (13, 60), (14, GROUND - 3), WSKIN, 5)
    d.polygon([(9, GROUND - 3), (19, GROUND - 3), (19, GROUND),
               (9, GROUND)], fill=BOOT)
    # 头垂向西、长发盖脸垂到他胸前
    hx, hy = 15.0 + trem, 28.0
    d.polygon([(hx + 4, hy - 4), (hx - 3, hy - 5), (hx - 6, hy),
               (hx - 4, hy + 6), (hx + 2, hy + 7), (hx + 5, hy + 2)],
              fill=WSKIN)
    d.polygon([(hx + 5, hy - 5), (hx - 2, hy - 7), (hx - 6, hy - 3),
               (hx - 5, hy + 8), (hx - 1, hy + 20), (hx + 3, hy + 19),
               (hx + 4, hy + 4)], fill=WHAIR)
    limb(d, (hx + 1, hy - 5), (hx, hy + 17), WHAIR_L, 1)
    # 双臂无力垂落
    limb(d, sh, (12 + trem, 58), TOP_L, 5)
    d.ellipse([10 + trem, 56, 14.5 + trem, 60.5], fill=WSKIN)
    limb(d, (sh[0] + 3, sh[1] + 2), (29, 62), TOP_D, 4)
    d.ellipse([27, 60, 31, 64], fill=WSKIN_D)
    blood_blob(d, sh[0] + 7, sh[1] + 6, 3.9, 21 + f)
    blood_blob(d, hip[0] + 6, hip[1] - 4, 3.8, 31 + f)
    limb(d, (sh[0] + 8, sh[1] + 10), (sh[0] + 10, hip[1] + 8), BLOOD, 2)
    return cleanup(img)


def hero_hold(f):
    """Hao 抱住瘫倒的她、扭头看向东侧枪火方向，肩部擦伤流血。"""
    img = hero_cowgirl(2); d = ImageDraw.Draw(img)
    trem = math.sin(f * 3.1) * .6
    # 双臂环抱向东托住她背
    limb(d, (17, 36), (33 + trem, 44), COAT_L, 5)
    d.ellipse([31 + trem, 42, 35.5 + trem, 46.5], fill=HSKIN)
    limb(d, (18, 38), (31, 54 + trem), COAT_D, 5)
    d.ellipse([29, 52 + trem, 33.5, 56.5 + trem], fill=HSKIN_D)
    # 肩擦伤+血顺外套流
    blood_blob(d, 20, 33, 3.2, 41 + f)
    limb(d, (21, 36), (23, 52), BLOOD_D, 2)
    return cleanup(img)


def hero_drag(f):
    """面朝西后退拖行：身体后倾、双臂向东拉住她腋下、肩伤流血。"""
    img = Image.new("RGBA", (46, 84), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    ph = f / 8.0; bob = -abs(math.sin(math.pi * ph)) * 1.4
    hip = (20.0, 48.0 + bob); sh = (16.0, 27.0 + bob)
    # 双腿交替后退（朝西走，脚向西迈）
    for side, (col, col_d) in enumerate(((TROU_F, TROU_F), (TROU, TROU))):
        s = math.cos(2 * math.pi * (ph + side * .5))
        knee = (hip[0] + s * 5 - 2, 64 + bob)
        foot = (hip[0] + s * 11 - 3, GROUND - 1)
        limb(d, (hip[0] - side, hip[1]), knee, col, 6)
        limb(d, knee, foot, col, 5)
        d.polygon([(foot[0] - 6, GROUND - 2), (foot[0] + 3, GROUND - 2),
                   (foot[0] + 3, GROUND + 1), (foot[0] - 6, GROUND + 1)],
                  fill=BOOT)
    # 躯干后倾（肩西髋东），外套+围巾
    d.polygon([(sh[0] - 5, sh[1] - 2), (sh[0] + 5, sh[1] - 2),
               (hip[0] + 5, hip[1] + 2), (hip[0] - 5, hip[1] + 2),
               (sh[0] - 6, sh[1] + 8)], fill=COAT)
    d.polygon([(sh[0] + 1, sh[1] - 2), (sh[0] + 5, sh[1] - 2),
               (hip[0] + 5, hip[1] + 2), (hip[0] + 1, hip[1] + 2)],
              fill=COAT_D)
    d.polygon([(hip[0] - 6, hip[1]), (hip[0] + 6, hip[1]),
               (hip[0] + 7, hip[1] + 12), (hip[0] - 7, hip[1] + 12)],
              fill=COAT_D)  # 外套下摆
    head(d, 14, 16 + bob, HSKIN, HHAIR, False)  # 脸朝东看她（绘制朝右）
    # 翻转头部观感：发盖东侧、绿眼东——head 本就朝右
    d.polygon([(10, 23 + bob), (20, 22 + bob), (21, 28 + bob),
               (10, 29 + bob)], fill=SCARF)
    # 双臂向东伸直拉人
    limb(d, (sh[0] + 2, sh[1] + 3), (38, 40 + bob), COAT_D, 5)
    d.ellipse([36, 38 + bob, 40, 42 + bob], fill=HSKIN_D)
    limb(d, sh, (40, 46 + bob), COAT_L, 5)
    d.ellipse([38, 44 + bob, 42.5, 48.5 + bob], fill=HSKIN)
    blood_blob(d, sh[0] + 4, sh[1] + 4, 3.0, 51 + f)
    limb(d, (sh[0] + 5, sh[1] + 7), (sh[0] + 7, hip[1] + 8), BLOOD_D, 2)
    return cleanup(img)


def woman_drag(f):
    """被拖行：头肩西端被托起、身体向东拖在地上、脚跟拖地、血迹。76x84。"""
    img = Image.new("RGBA", (76, 84), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    bump = abs(math.sin(f * 1.7)) * 1.6
    # 躯干斜躺：肩(18,52) 髋(42,66)
    d.polygon([(14, 50 - bump), (24, 47 - bump), (46, 62), (44, 70),
               (18, 60)], fill=TOP)
    d.polygon([(14, 50 - bump), (20, 48 - bump), (30, 58), (18, 60)],
              fill=TOP_D)
    # 裙摆+双腿拖地向东，脚跟拖
    d.polygon([(40, 60), (52, 63), (54, 72), (42, 72)], fill=SKIRT)
    limb(d, (48, 66), (68, 76), WSKIN_D, 5)
    limb(d, (47, 69), (70, 79), WSKIN, 5)
    d.polygon([(66, 73), (74, 75), (74, 79), (67, 78)], fill=BOOT)
    d.polygon([(68, 77), (76, 78), (76, 82), (69, 82)], fill=BOOT)
    # 头垂西端、长发拖地
    hx, hy = 13.0, 45.0 - bump
    d.polygon([(hx + 4, hy - 4), (hx - 3, hy - 5), (hx - 6, hy),
               (hx - 4, hy + 6), (hx + 2, hy + 7), (hx + 5, hy + 2)],
              fill=WSKIN)
    d.polygon([(hx + 5, hy - 5), (hx - 2, hy - 7), (hx - 6, hy - 3),
               (hx - 4, hy + 10), (hx + 1, hy + 24), (hx + 5, hy + 20),
               (hx + 5, hy + 3)], fill=WHAIR)
    # 双臂被拉向西上（腋下被托）+ 一臂垂地拖
    limb(d, (20, 52 - bump), (6, 42 - bump), TOP_L, 5)
    d.ellipse([4, 40 - bump, 8.5, 44.5 - bump], fill=WSKIN)
    limb(d, (22, 56 - bump), (30, 76), WSKIN_D, 4)
    d.ellipse([28, 74, 32, 78], fill=WSKIN_D)
    blood_blob(d, 30, 56 - bump, 4.6, 61 + f)
    blood_blob(d, 44, 64, 3.4, 71 + f)
    return cleanup(img)


def hero_kneel(f):
    """跪地双手压她伤口止血，身体随按压起伏。"""
    img = Image.new("RGBA", (46, 84), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    press = abs(math.sin(f * 1.9)) * 2.0
    hip = (18.0, 56.0); sh = (24.0, 34.0 + press)
    # 跪姿：近腿跪地（膝西、脚东拖）、远腿屈起脚踩地
    limb(d, hip, (12, GROUND - 4), TROU, 7)
    limb(d, (12, GROUND - 4), (24, GROUND - 2), TROU_F, 5)
    d.polygon([(20, GROUND - 4), (30, GROUND - 4), (30, GROUND - 1),
               (20, GROUND - 1)], fill=BOOT)
    limb(d, (hip[0] + 2, hip[1]), (32, 62), TROU_F, 6)
    limb(d, (32, 62), (32, GROUND - 3), TROU_F, 5)
    d.polygon([(28, GROUND - 3), (39, GROUND - 3), (39, GROUND),
               (28, GROUND)], fill=BOOT)
    d.polygon([(sh[0] - 5, sh[1] - 2), (sh[0] + 5, sh[1] - 2),
               (hip[0] + 5, hip[1] + 2), (hip[0] - 5, hip[1] + 2),
               (sh[0] - 6, sh[1] + 8)], fill=COAT)
    d.polygon([(hip[0] - 6, hip[1]), (hip[0] + 6, hip[1]),
               (hip[0] + 7, hip[1] + 11), (hip[0] - 7, hip[1] + 11)],
              fill=COAT_D)
    head(d, 27, 23 + press, HSKIN, HHAIR, False)
    d.polygon([(21, 30 + press), (31, 29 + press), (32, 35 + press),
               (21, 36 + press)], fill=SCARF)
    # 双臂向东下压伤口，手沾血
    limb(d, (sh[0] + 1, sh[1] + 3), (40, 58 + press), COAT_D, 5)
    limb(d, sh, (42, 62 + press), COAT_L, 5)
    d.ellipse([38, 56 + press, 44, 64 + press], fill=BLOOD)
    d.ellipse([39, 57 + press, 43, 61 + press], fill=HSKIN)
    blood_blob(d, sh[0] + 4, sh[1] + 5, 2.8, 81 + f)
    return cleanup(img)


def woman_dead():
    """尸体仰躺：头西脚东、长发散开、衣衫凌乱、血泊。84x84。"""
    img = Image.new("RGBA", (84, 84), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    # 血泊先铺
    for cx, cy, r in ((34, 76, 15), (52, 78, 11), (20, 78, 9)):
        d.ellipse([cx - r, cy - r * .28, cx + r, cy + r * .28], fill=BLOOD_D)
    d.ellipse([24, 72, 52, 81], fill=BLOOD)
    # 双腿向东伸直微分
    limb(d, (48, 68), (76, 74), WSKIN_D, 6)
    limb(d, (48, 71), (78, 79), WSKIN, 6)
    d.polygon([(73, 71), (82, 72), (82, 76), (74, 76)], fill=BOOT)
    d.polygon([(75, 77), (84, 78), (84, 82), (76, 82)], fill=BOOT)
    # 躯干仰躺，裙摆凌乱、上衣敞开
    d.polygon([(20, 62), (34, 58), (52, 64), (52, 73), (24, 74)], fill=WSKIN)
    d.polygon([(38, 60), (54, 63), (56, 73), (40, 74)], fill=SKIRT)
    d.polygon([(20, 62), (28, 59), (30, 74), (22, 74)], fill=TOP_D)
    d.ellipse([27, 57, 35, 64], fill=WSKIN)
    # 头西侧仰、长发散铺
    for i in range(7):
        limb(d, (16, 62), (4 + i * 2.2, 72 + (i % 3) * 3), WHAIR, 3)
    d.ellipse([9, 56, 21, 67], fill=WSKIN)
    d.polygon([(9, 58), (14, 54), (21, 57), (20, 62), (11, 63)], fill=WHAIR)
    d.rectangle([13, 60, 14.4, 60.8], fill=C(40, 26, 22))  # 闭眼
    # 双臂摊开
    limb(d, (24, 64), (10, 76), WSKIN_D, 5)
    d.ellipse([7, 74, 12, 79], fill=WSKIN_D)
    limb(d, (28, 66), (42, 78), WSKIN, 5)
    d.ellipse([40, 76, 45, 81], fill=WSKIN)
    blood_blob(d, 33, 65, 5.0, 91)
    blood_blob(d, 47, 68, 3.6, 97)
    return cleanup(img)


def decal(name, size, draw_fn):
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(img))
    cleanup(img).save(f"assets/{name}.png")


if __name__ == "__main__":
    for f in range(8):
        hero_cowgirl(f).save(f"assets/hero-cowgirl-{f}.png")
        woman_cowgirl(f).save(f"assets/woman-cowgirl-{f}.png")
        woman_cowgirl(f, shot=1).save(f"assets/woman-shot-{f}.png")
        hero_drag(f).save(f"assets/hero-drag-{f}.png")
        xsec_frame(f, 58).save(f"assets/xsec-cowgirl-{f}.png")
    for f in range(4):
        woman_slump(f).save(f"assets/woman-slump-{f}.png")
        hero_hold(f).save(f"assets/hero-hold-{f}.png")
        woman_drag(f).save(f"assets/woman-drag-{f}.png")
        hero_kneel(f).save(f"assets/hero-kneel-{f}.png")
    woman_dead().save("assets/woman-dead-0.png")
    # 血迹/弹孔/弹壳/信物/碎玻璃贴图
    decal("blood-pool", (64, 32), lambda d: (
        d.ellipse([4, 8, 60, 26], fill=BLOOD_D),
        d.ellipse([12, 6, 52, 24], fill=BLOOD),
        d.ellipse([22, 9, 42, 20], fill=BLOOD_L)))
    decal("blood-splash", (48, 48), lambda d: blood_blob(d, 24, 24, 11, 7))
    def _hole(d):
        d.ellipse([10, 10, 22, 22], fill=C(12, 10, 10))
        d.ellipse([13, 13, 19, 19], fill=C(0, 0, 0))
        for a in range(8):
            ang = a / 8 * math.tau
            d.line([(16, 16), (16 + math.cos(ang) * 14,
                    16 + math.sin(ang) * 14)], fill=C(70, 66, 62), width=1)
    decal("bullet-hole", (32, 32), _hole)
    def _shell(d):
        d.polygon([(4, 12), (20, 8), (22, 13), (6, 17)], fill=C(196, 150, 62))
        d.polygon([(4, 12), (8, 11), (9, 16), (6, 17)], fill=C(140, 100, 40))
        d.rectangle([19, 8, 22, 13], fill=C(90, 70, 40))
    decal("shell-casing", (26, 22), _shell)
    def _token(d):
        # 黑色金属牌+无字徽记（环+竖线），不揭底
        d.rounded_rectangle([6, 4, 42, 28], 4, fill=C(24, 26, 32),
                            outline=C(120, 128, 140), width=2)
        d.ellipse([17, 8, 31, 24], outline=C(210, 216, 228), width=2)
        d.line([(24, 8), (24, 24)], fill=C(210, 216, 228), width=2)
        d.ellipse([21, 13, 27, 19], fill=C(170, 30, 36))
    decal("clue-token", (48, 32), _token)
    def _glass(d):
        rnd = random.Random(5)
        for i in range(26):
            x, y = rnd.uniform(4, 58), rnd.uniform(4, 26)
            s = rnd.uniform(2, 6)
            d.polygon([(x, y), (x + s, y + s * .4), (x + s * .3, y + s)],
                      fill=C(170, 205, 230))
    decal("glass-shards", (64, 32), _glass)
    def _crack(d):
        rnd = random.Random(9)
        cx, cy = 48, 36
        for a in range(11):
            ang = a / 11 * math.tau + rnd.uniform(-.15, .15)
            r = rnd.uniform(22, 44)
            d.line([(cx, cy), (cx + math.cos(ang) * r,
                    cy + math.sin(ang) * r * .75)],
                   fill=C(205, 228, 245), width=1)
        for rr in (10, 19, 29):
            d.ellipse([cx - rr, cy - rr * .75, cx + rr, cy + rr * .75],
                      outline=C(180, 210, 235), width=1)
        d.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=C(10, 10, 12))
    decal("glass-crack", (96, 72), _crack)
    # 组合接触表
    sheet = Image.new("RGBA", (220 * 2, 110 * 3), (24, 26, 34, 255))
    cells = []
    for f in (0, 2):
        c = Image.new("RGBA", (110, 100), (0, 0, 0, 0))
        c.alpha_composite(hero_cowgirl(f), (32, 8))
        c.alpha_composite(woman_cowgirl(f), (32, 8))
        cells.append(c)
    c = Image.new("RGBA", (110, 100), (0, 0, 0, 0))
    c.alpha_composite(hero_hold(0), (32, 8)); c.alpha_composite(woman_slump(0), (32, 8))
    cells.append(c)
    c = Image.new("RGBA", (140, 100), (0, 0, 0, 0))
    c.alpha_composite(woman_drag(0), (52, 8)); c.alpha_composite(hero_drag(0), (8, 8))
    cells.append(c)
    c = Image.new("RGBA", (150, 100), (0, 0, 0, 0))
    c.alpha_composite(woman_dead(), (52, 8)); c.alpha_composite(hero_kneel(0), (8, 8))
    cells.append(c)
    for i, c in enumerate(cells):
        sheet.alpha_composite(c, ((i % 2) * 220 + 20, (i // 2) * 110 + 5))
    sheet.resize((220 * 2 * 2, 110 * 3 * 2), Image.NEAREST).save(
        "opening-p13-sheet.png")
    print("p13 frames written")
