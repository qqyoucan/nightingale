#!/usr/bin/env python3
"""《夜莺》v18 映月定版 B 冷艳黑长直（woman-candidates v2 B，Hao 选定）。
全姿势接入：站/走/裸走/淋浴/扶池/餐桌腿搭肩/穿衣/沙发/女上M腿/
中弹/瘫倒/拖行瘫软/尸体。长腿（腿长过半身）、丰满大腿收细小腿、
膝/小腿肚/脚踝靠体积明暗读形，无深色骨骼/关节/脊背/膝骨线。
画布为旧版 2 倍（92x168，宽姿势 152/168x168），游戏内 pixel_size
减半（0.024->0.012）保持世界尺寸不变。"""
import math, random
from PIL import Image, ImageDraw, ImageFont
from gen_woman_candidates_v2 import CANDS, limb, head, torso, C
from gen_walk_v7 import cleanup
from gen_p13 import blood_blob, BLOOD, BLOOD_D, BLOOD_L

B = CANDS[1]  # B 冷艳黑长直
W, H = 92, 168
SK, SKD, SKL = B['skin'], B['skin_d'], B['skin_l']
HAIR, HAIRL, HAIRD = B['hair'], B['hair_l'], B['hair_d']
TOP, TOPD, BOT, SHOE = B['top'], B['top_d'], B['bot'], B['shoe']


def leg(d, hip, knee, ankle, toe, far=False, shoe=True):
    """丰满大腿(19)->膝(10)->小腿肚->细脚踝(5)，体积明暗无骨线。"""
    skin = SKD if far else SK
    sh = None if far else SKD
    t = B['thigh'] * (0.88 if far else 1)
    limb(d, hip, knee, t, 10, skin, sh)
    limb(d, knee, ankle, 11, 5, skin, sh)
    cx = knee[0] + (ankle[0] - knee[0]) * 0.28
    cy = knee[1] + (ankle[1] - knee[1]) * 0.28
    d.ellipse([cx - 5, cy - 10, cx + 5, cy + 10], fill=skin)  # 小腿肚体积
    limb(d, ankle, toe, 5.5, 4.5, (SHOE if shoe else skin) if not far
         else (BOT if shoe else SKD))


def arm(d, sh, el, wr, far=False, sleeve=True):
    skin = SKD if far else SK
    limb(d, sh, el, 10, 7.5, TOP if sleeve else skin,
         TOPD if sleeve else (None if far else SKD))
    limb(d, el, wr, 7.5, 5, skin, None if far else SKD)
    # 完整手掌+四指（沿前臂方向伸展，逐帧可见）
    import math as _m
    ang = _m.atan2(wr[1] - el[1], wr[0] - el[0])
    d.ellipse([wr[0] - 4, wr[1] - 3.5, wr[0] + 4.5, wr[1] + 3.5], fill=skin)
    for off in (-2.7, -0.9, 0.9, 2.7):
        bx = wr[0] + _m.cos(ang + _m.pi / 2) * off
        by = wr[1] + _m.sin(ang + _m.pi / 2) * off
        ln = 6.5 - abs(off) * 0.5
        limb(d, (bx, by), (bx + _m.cos(ang + off * 0.05) * ln,
             by + _m.sin(ang + off * 0.05) * ln), 2.1, 1.6, skin)


def hair_back(d, cx, cy, length=70, sway=0):
    """黑长直垂背发幕（侧面），发尾齐整微收。"""
    pts = [(cx - 12, cy - 12), (cx + 5, cy - 14), (cx + 7, cy),
           (cx + 1, cy + 12), (cx - 3 + sway, cy + length - 16),
           (cx - 8 + sway, cy + length), (cx - 14 + sway, cy + length - 4),
           (cx - 14, cy + 8)]
    d.polygon(pts, fill=HAIR)
    d.polygon([(cx - 11, cy - 8), (cx - 6, cy - 12),
               (cx - 7 + sway, cy + length - 10),
               (cx - 12 + sway, cy + length - 6)], fill=HAIRD)
    d.polygon([(cx - 4, cy - 12), (cx - 1, cy - 12),
               (cx - 4 + sway, cy + length - 18),
               (cx - 6 + sway, cy + length - 18)], fill=HAIRL)  # 发光泽带


def face(d, cx, cy, eyes_closed=False, mouth_open=False):
    d.polygon([(cx - 8, cy - 11), (cx + 7, cy - 10), (cx + 10, cy - 2),
               (cx + 9, cy + 5), (cx + 4, cy + 12), (cx - 3, cy + 13),
               (cx - 8, cy + 7)], fill=SK)
    d.ellipse([cx - 9, cy - 13, cx + 9, cy + 3], fill=SK)
    d.polygon([(cx - 10, cy - 6), (cx - 8, cy - 14), (cx + 4, cy - 15),
               (cx + 10, cy - 9), (cx + 9, cy - 4), (cx + 2, cy - 8),
               (cx - 4, cy - 5), (cx - 8, cy - 1)], fill=HAIR)  # 刘海
    d.polygon([(cx - 10, cy - 4), (cx - 6, cy - 6), (cx - 5, cy + 18),
               (cx - 9, cy + 22)], fill=HAIR)  # 侧发束
    if eyes_closed:
        d.rectangle([cx + 3, cy + 2, cx + 7, cy + 3], fill=C(70, 48, 44))
    else:
        d.rectangle([cx + 4, cy - 1, cx + 6, cy + 3], fill=C(40, 26, 30))
    d.rectangle([cx + 3, cy - 4, cx + 7, cy - 3], fill=HAIRD)
    if mouth_open:
        d.ellipse([cx + 6, cy + 6, cx + 10, cy + 10], fill=C(150, 62, 62))
    else:
        d.rectangle([cx + 7, cy + 7, cx + 9, cy + 8], fill=C(190, 96, 96))
    d.ellipse([cx + 1, cy + 4, cx + 6, cy + 7], fill=C(240, 168, 148))


def head_b(d, cx, cy, sway=0, **kw):
    hair_back(d, cx, cy, sway=sway)
    face(d, cx, cy, **kw)


def canvas(w=W):
    im = Image.new("RGBA", (w, H), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


# ---------- 站 / 走 ----------
def stand(f=0, clothed=True):
    bob = [0, -1, -2, -1][f % 4]
    im, d = canvas()
    leg(d, (38, 78 + bob), (35, 118), (36, 156), (46, 163), far=True,
        shoe=clothed)
    arm(d, (44, 36 + bob), (38, 58 + bob), (42, 76 + bob), far=True,
        sleeve=clothed)
    torso(d, B, (48, 27 + bob), (46, 58 + bob), (45, 76 + bob),
          clothed=clothed)
    leg(d, (52, 80 + bob), (55, 120), (53, 156), (64, 163), shoe=clothed)
    arm(d, (50, 36 + bob), (56, 58 + bob), (52, 78 + bob), sleeve=clothed)
    head_b(d, 50, 14 + bob)
    return cleanup(im)


def walk(f, clothed=True):
    ph = f / 8.0 * math.tau
    bob = -abs(math.sin(ph)) * 3
    im, d = canvas()
    hip = (45, 78 + bob)
    legs = []
    for side in (0, 1):
        s = math.sin(ph + side * math.pi)
        lift = max(0.0, math.cos(ph + side * math.pi)) * 10
        foot = (46 + s * 27, 161 - lift)
        knee = ((hip[0] + foot[0]) / 2 + 7 + lift * 0.5,
                (hip[1] + foot[1]) / 2)
        legs.append((knee, (foot[0] - 3, foot[1] - 5),
                     (foot[0] + 7, foot[1] + 2)))
    # 远腿先画
    leg(d, (hip[0] - 3, hip[1]), legs[1][0], legs[1][1], legs[1][2],
        far=True, shoe=clothed)
    arm(d, (44, 36 + bob), (44 + math.sin(ph) * 10, 58 + bob),
        (42 + math.sin(ph) * 15, 76 + bob), far=True, sleeve=clothed)
    torso(d, B, (48, 27 + bob), (46, 58 + bob), (45, 76 + bob),
          clothed=clothed)
    leg(d, (hip[0] + 4, hip[1] + 2), legs[0][0], legs[0][1], legs[0][2],
        shoe=clothed)
    arm(d, (50, 36 + bob), (50 - math.sin(ph) * 10, 58 + bob),
        (52 - math.sin(ph) * 15, 78 + bob), sleeve=clothed)
    head_b(d, 51, 14 + bob, sway=math.sin(ph) * 2)
    return cleanup(im)


def shower(f):
    sway = math.sin(f / 8.0 * math.tau) * 2
    im, d = canvas()
    leg(d, (38, 78), (35, 118), (36, 156), (46, 163), far=True, shoe=False)
    arm(d, (44, 36), (34, 22), (42 + sway, 8), far=True, sleeve=False)
    torso(d, B, (48, 27), (46, 58), (45, 76), clothed=False)
    leg(d, (52, 80), (55, 120), (53, 156), (64, 163), shoe=False)
    arm(d, (50, 36), (62, 50 + sway), (54, 70 + sway), sleeve=False)
    head_b(d, 50, 14)
    return cleanup(im)


def dress(f):
    """0裸持衣 -> 套上衣 -> 拉裙 -> 穿好整理（背对 Hao 朝右）。"""
    im, d = canvas()
    leg(d, (38, 78), (35, 118), (36, 156), (46, 163), far=True,
        shoe=f >= 5)
    if f <= 2:  # 双臂上举套衣
        arm(d, (44, 36), (36, 18), (44, 4), far=True, sleeve=False)
    else:
        arm(d, (44, 36), (38, 58), (42, 76), far=True, sleeve=f >= 3)
    torso(d, B, (48, 27), (46, 58), (45, 76), clothed=f >= 3)
    if f == 1:  # 上衣套到胸口
        d.polygon([(40, 24), (58, 26), (60, 44), (40, 46)], fill=TOP)
    if f == 2:  # 上衣拉到腰
        d.polygon([(40, 26), (58, 28), (57, 58), (41, 58)], fill=TOP)
    if f == 0:  # 手里团着衣服
        d.ellipse([52, 66, 72, 86], fill=TOP)
        d.ellipse([56, 70, 68, 82], fill=TOPD)
    if f == 4:  # 裙摆拉到大腿中段
        d.polygon([(36, 70), (56, 70), (58, 98), (38, 100)], fill=BOT)
    leg(d, (52, 80), (55, 120), (53, 156), (64, 163), shoe=f >= 5)
    if f <= 2:
        arm(d, (50, 36), (60, 18), (54, 4), sleeve=False)
    elif f <= 4:  # 双手拉裙摆
        arm(d, (50, 36), (58, 62), (54, 88), sleeve=True)
    else:
        arm(d, (50, 36), (56, 58), (52, 78), sleeve=True)
    head_b(d, 50, 14)
    return cleanup(im)


# ---------- 扶池 ----------
def sink(f):
    ph = f / 8.0 * math.tau
    sway = math.sin(ph) * 3
    bob = -abs(math.sin(ph)) * 2
    im, d = canvas()
    leg(d, (27, 74), (25, 118), (27, 156), (37, 163), far=True, shoe=False)
    arm(d, (62, 52 + bob), (72, 80), (82, 102), far=True, sleeve=False)
    # 弯腰躯干：臀西高、肩东低，背部弧线体积
    limb(d, (30 + sway, 70 + bob), (60, 46 + bob), B['hipw'] + 8, 21,
         SK, SKD)
    d.ellipse([12 + sway, 52 + bob, 44 + sway, 86 + bob], fill=SK)  # 臀
    d.ellipse([14 + sway, 68 + bob, 42 + sway, 86 + bob], fill=SKD)
    b = B['bust']
    d.ellipse([54, 52 + bob, 54 + b, 52 + bob + b * 1.6], fill=SK)  # 垂乳
    d.ellipse([56, 52 + bob + b * 0.9, 54 + b, 52 + bob + b * 1.6],
              fill=SKD)
    leg(d, (34 + sway * 0.5, 78), (36, 120), (34, 156), (45, 163),
        shoe=False)
    arm(d, (58, 50 + bob), (68, 80), (78, 104), sleeve=False)
    # 长发垂向地面（弯腰）
    for i in range(5):
        limb(d, (66, 30 + bob), (60 + i * 3, 96 + (i % 2) * 6),
             6, 3, HAIR if i % 2 else HAIRD)
    face(d, 72, 38 + bob, eyes_closed=(f % 4 == 2), mouth_open=(f % 2 == 0))
    return cleanup(im)


# ---------- 餐桌 ----------
def table_sit():
    im, d = canvas()
    leg(d, (44, 92), (72, 96), (74, 136), (84, 140), far=True, shoe=False)
    arm(d, (40, 48), (30, 74), (28, 100), far=True, sleeve=False)
    torso(d, B, (46, 36), (44, 66), (43, 90), clothed=False)
    leg(d, (50, 94), (80, 98), (82, 140), (92, 144), shoe=False)
    arm(d, (48, 48), (56, 74), (62, 96), sleeve=False)
    head_b(d, 48, 23)
    return cleanup(im)


def table(f):
    """仰躺桌面头西髋东，双腿搭 Hao 肩上：丰满大腿上抬、小腿垂东。"""
    ph = f / 8.0 * math.tau
    slide = math.sin(ph) * 3
    bob = -abs(math.sin(ph)) * 1.5
    im, d = canvas(152)
    # 远腿先画（大腿朝上 -> 膝 -> 小腿搭肩略弯，不过度折叠）
    leg(d, (98 + slide, 104), (106 + slide, 52), (132 + slide, 64),
        (140 + slide, 76), far=True, shoe=False)
    # 躯干仰躺：肩西、髋东，腰腹微拱
    limb(d, (44 + slide, 104 + bob), (100 + slide, 102), 24, 27, SK, SKD)
    d.ellipse([38 + slide, 90 + bob, 66 + slide, 116 + bob], fill=SK)
    b = B['bust']
    d.ellipse([48 + slide, 78 + bob, 48 + slide + b + 4, 104 + bob],
              fill=SK)  # 乳房向上体积
    d.ellipse([52 + slide, 92 + bob, 48 + slide + b + 2, 104 + bob],
              fill=SKD)
    d.ellipse([88 + slide, 88, 118 + slide, 118], fill=SK)  # 髋/臀抬起
    d.ellipse([92 + slide, 104, 116 + slide, 118], fill=SKD)
    # 近腿：大腿更丰满朝上，小腿搭肩略弯垂脚
    leg(d, (104 + slide, 100), (114 + slide, 44), (140 + slide, 56),
        (148 + slide, 68), shoe=False)
    # 手臂抓桌沿/撑腹
    arm(d, (50 + slide, 100 + bob), (66 + slide, 118), (84 + slide, 114),
        sleeve=False)
    # 头西仰、长发散在桌面西侧
    for i in range(6):
        limb(d, (34 + slide, 96 + bob), (8 + i * 4, 122 + (i % 3) * 7),
             7, 3, HAIR if i % 2 else HAIRD)
    d.ellipse([24 + slide, 86 + bob, 46 + slide, 110 + bob], fill=SK)
    d.polygon([(24 + slide, 88 + bob), (36 + slide, 84 + bob),
               (44 + slide, 92 + bob), (34 + slide, 96 + bob),
               (25 + slide, 98 + bob)], fill=HAIR)  # 刘海
    d.rectangle([30 + slide, 98 + bob, 34 + slide, 100 + bob],
                fill=C(70, 48, 44))  # 闭眼
    d.ellipse([26 + slide, 102 + bob, 31 + slide, 107 + bob],
              fill=C(150, 62, 62))  # 张口
    return cleanup(im)


# ---------- 沙发坐姿（朝右，游戏内 flip 朝左对 Hao） ----------
def sitface(f):
    br = math.sin(f / 4.0 * math.tau) * 1.5
    im, d = canvas()
    # 远腿
    leg(d, (42, 96), (68, 100), (70, 142), (80, 146), far=True)
    arm(d, (40, 48 + br), (34, 72 + br), (44, 92), far=True)
    torso(d, B, (46, 36 + br), (44, 66 + br), (43, 92), clothed=True)
    # 近腿：大腿水平丰满 -> 膝 -> 小腿垂下收细
    leg(d, (48, 98), (78, 102), (80, 146), (90, 150))
    if f in (1, 2):  # 说话手势
        arm(d, (48, 48 + br), (62, 66 + br), (74, 52 + br - f * 3))
    else:
        arm(d, (48, 48 + br), (58, 74 + br), (68, 94))
    head_b(d, 48, 23 + br, mouth_open=(f in (1, 2)))
    return cleanup(im)


# ---------- 女上 M 腿 / 中弹 / 瘫倒 ----------
def cowgirl(f, shot=False):
    ph = f / 8.0 * math.tau
    bounce = -abs(math.sin(ph / 2)) * 7 if not shot else [0, -4, 2, -5, 1, -3, 0, -2][f]
    jerk = ([3, -2, 4, -3, 2, -1, 1, 0][f] if shot else math.sin(ph) * 1.5)
    im, d = canvas()
    cx = 46 + jerk
    hip_y = 108 + bounce
    # M腿：大腿抬起向两侧分开（膝高于髋）、小腿垂直朝下
    leg(d, (cx - 8, hip_y), (cx - 33, hip_y - 14), (cx - 31, hip_y + 40),
        (cx - 22, hip_y + 47), far=True)
    arm(d, (cx - 10, 50 + bounce * 0.7), (cx - 20, 80 + bounce * 0.4),
        (cx - 24, hip_y - 12), far=True, sleeve=False)
    # 正面躯干
    hw, b = B['hipw'], B['bust']
    top_y = 40 + bounce * 0.7
    d.polygon([(cx - 11, top_y), (cx + 11, top_y), (cx + 8, 74 + bounce * 0.5),
               (cx + hw * 0.85, hip_y - 16), (cx + hw * 0.75, hip_y + 6),
               (cx - hw * 0.75, hip_y + 6), (cx - hw * 0.85, hip_y - 16),
               (cx - 8, 74 + bounce * 0.5)], fill=SK)
    d.polygon([(cx - 11, top_y), (cx - 4, top_y), (cx - 5, 74 + bounce * 0.5),
               (cx - hw * 0.75, hip_y + 6), (cx - hw * 0.85, hip_y - 16),
               (cx - 8, 74 + bounce * 0.5)], fill=SKD)
    bb = bounce * 0.7 + (2 if f % 4 == 2 else 0)  # 乳房滞后弹动
    d.ellipse([cx - b - 5, top_y + 8 + bb * 0.3, cx - 1,
               top_y + 8 + b * 1.3 + bb * 0.3], fill=SK)
    d.ellipse([cx + 1, top_y + 8 + bb * 0.3, cx + b + 5,
               top_y + 8 + b * 1.3 + bb * 0.3], fill=SK)
    d.ellipse([cx - b - 3, top_y + 8 + b * 0.8, cx - 1,
               top_y + 8 + b * 1.3], fill=SKD)
    d.ellipse([cx + 2, top_y + 8 + b * 0.8, cx + b + 3,
               top_y + 8 + b * 1.3], fill=SKD)
    # 敞开上衣两侧 + 裙摆堆腰
    d.polygon([(cx - 13, top_y - 2), (cx - 8, top_y), (cx - 9, 76),
               (cx - 15, 84)], fill=TOP)
    d.polygon([(cx + 13, top_y - 2), (cx + 8, top_y), (cx + 9, 76),
               (cx + 15, 84)], fill=TOPD)
    d.polygon([(cx - hw - 3, hip_y - 14), (cx + hw + 3, hip_y - 14),
               (cx + hw + 5, hip_y + 4), (cx - hw - 5, hip_y + 4)], fill=BOT)
    d.ellipse([cx - hw * 0.8, hip_y - 18, cx + hw * 0.8, hip_y + 8],
              fill=SK)  # 髋体积（裙摆下缘内）
    leg(d, (cx + 8, hip_y), (cx + 33, hip_y - 14), (cx + 31, hip_y + 40),
        (cx + 40, hip_y + 47))
    arm(d, (cx + 10, 50 + bounce * 0.7), (cx + 20, 80 + bounce * 0.4),
        (cx + 24, hip_y - 12), sleeve=False)
    # 黑长直垂两侧
    for sx in (-1, 1):
        d.polygon([(cx + sx * 13, 14 + bounce * 0.7),
                   (cx + sx * 6, 10 + bounce * 0.7),
                   (cx + sx * 8, 66 + bounce * 0.5),
                   (cx + sx * 14, 78 + bounce * 0.5)], fill=HAIR)
    face(d, cx + 2, 26 + bounce * 0.7, eyes_closed=shot,
         mouth_open=True)
    if shot:
        blood_blob(d, cx + 6, top_y + 20, 9, 31 + f)
        blood_blob(d, cx - 4, hip_y - 24, 7, 47 + f)
        for i in range(7):  # 喷溅
            rnd = random.Random(90 + f * 7 + i)
            x = cx + rnd.uniform(8, 30); y = top_y + rnd.uniform(4, 44)
            d.ellipse([x, y, x + 3, y + 3], fill=BLOOD_L if i % 2 else BLOOD)
    return cleanup(im)


def slump(f):
    """瘫倒他身上：头垂、臂垂、M腿无力塌下，背血扩散。"""
    trem = math.sin(f * 2.4) * 1.5
    im, d = canvas()
    cx = 44 + trem
    leg(d, (cx - 8, 112), (cx - 30, 104), (cx - 28, 150), (cx - 19, 157),
        far=True)
    arm(d, (cx - 10, 62), (cx - 22, 96), (cx - 18, 128), far=True,
        sleeve=False)
    hw = B['hipw']
    d.polygon([(cx - 12, 52), (cx + 10, 56), (cx + 8, 88),
               (cx + hw * 0.8, 108), (cx - hw * 0.8, 110), (cx - 10, 84)],
              fill=SK)
    d.polygon([(cx - 14, 50), (cx - 8, 52), (cx - 10, 88), (cx - 16, 96)],
              fill=TOP)
    d.polygon([(cx - hw - 3, 96), (cx + hw + 3, 98), (cx + hw + 4, 114),
               (cx - hw - 4, 114)], fill=BOT)
    leg(d, (cx + 8, 112), (cx + 30, 104), (cx + 28, 150), (cx + 37, 157))
    arm(d, (cx + 10, 64), (cx + 20, 98), (cx + 15, 130), sleeve=False)
    for sx in (-1, 1):  # 长发垂落遮脸侧
        d.polygon([(cx + sx * 12, 30), (cx + sx * 5, 26),
                   (cx + sx * 7, 92), (cx + sx * 13, 102)], fill=HAIR)
    face(d, cx, 42, eyes_closed=True)
    blood_blob(d, cx + 4, 70, 11, 61 + f)
    blood_blob(d, cx - 3, 94, 8, 73 + f)
    limb(d, (cx + 8, 76), (cx + 12, 112), 5, 3, BLOOD_D)  # 血流下
    return cleanup(im)


# ---------- 拖行瘫软 / 尸体 ----------
def drag(f):
    bump = [0.0, 3.5, 1.2, 4.5][f]
    sway = [0.0, 2.5, -1.5, 3.0][f]
    im, d = canvas(152)
    d.ellipse([30, 152, 132, 164], fill=BLOOD_D)  # 血拖痕
    d.ellipse([48, 154, 112, 162], fill=BLOOD)
    # 远腿无力弯折脚尖拖东
    leg(d, (88, 128), (114, 140 + sway), (140, 158), (150, 161), far=True)
    # 躯干斜躺扭转
    limb(d, (40, 100 - bump), (88, 128), 26, 28, SK, SKD)
    d.polygon([(34, 92 - bump), (52, 88 - bump), (66, 112), (42, 118)],
              fill=TOPD)  # 滑落上衣
    d.polygon([(60, 104 - bump * 0.5), (80, 116), (76, 132), (56, 122)],
              fill=TOP)
    d.ellipse([48, 98 - bump, 62, 110 - bump], fill=SK)  # 侧垂乳房
    d.polygon([(80, 116), (108, 122), (112, 140), (84, 142)], fill=BOT)
    # 近腿大腿拖地小腿折侧
    leg(d, (92, 132), (120, 146), (144, 154 + sway * 0.4), (152, 158))
    # 瘫腹手臂
    arm(d, (48, 106 - bump), (66, 124), (58, 136), far=True, sleeve=False)
    # 头垂西下长发拖地
    hx, hy = 26 + sway, 94 - bump
    for i in range(6):
        limb(d, (hx + 4, hy - 4), (hx - 12 + i * 5, 152 + (i % 3) * 4),
             7, 3, HAIR if i % 2 else HAIRD)
    d.ellipse([hx - 12, hy - 12, hx + 12, hy + 14], fill=SK)
    d.polygon([(hx + 10, hy - 10), (hx - 4, hy - 14), (hx - 12, hy - 6),
               (hx - 8, hy + 6), (hx + 2, hy + 2), (hx + 8, hy + 8)],
              fill=HAIR)
    d.rectangle([hx - 8, hy + 2, hx - 4, hy + 4], fill=C(70, 48, 44))
    # 拖地手臂掌心翻
    arm(d, (44, 108 - bump), (54 + sway, 136), (62 + sway, 156),
        sleeve=False)
    blood_blob(d, 60, 108 - bump, 9, 61 + f)
    blood_blob(d, 88, 124, 7, 71 + f)
    return cleanup(im)


def dead():
    im, d = canvas(168)
    for cx, cy, r in ((68, 152, 30), (104, 156, 22), (40, 156, 18)):
        d.ellipse([cx - r, cy - r * 0.28, cx + r, cy + r * 0.28],
                  fill=BLOOD_D)
    d.ellipse([48, 144, 104, 162], fill=BLOOD)
    # 双腿向东伸直微分：丰满大腿->膝->小腿
    leg(d, (96, 136), (128, 144), (152, 148), (162, 152), far=True)
    # 躯干仰躺衣衫凌乱
    limb(d, (52, 132), (98, 138), 27, 29, SK, SKD)
    d.polygon([(44, 122), (66, 120), (78, 140), (50, 146)], fill=TOPD)
    d.polygon([(62, 128), (84, 134), (80, 150), (58, 144)], fill=TOP)
    d.ellipse([52, 118, 68, 134], fill=SK)  # 乳房
    d.polygon([(84, 128), (108, 132), (110, 148), (86, 150)], fill=BOT)
    leg(d, (98, 142), (130, 152), (154, 158), (164, 162))
    # 手臂摊开
    arm(d, (56, 138), (38, 150), (20, 156), sleeve=False)
    arm(d, (62, 132), (80, 146), (72, 158), far=True, sleeve=False)
    # 头西长发散开
    for i in range(7):
        limb(d, (36, 124), (6 + i * 5, 146 + (i % 3) * 6), 7, 3,
             HAIR if i % 2 else HAIRD)
    d.ellipse([24, 114, 50, 140], fill=SK)
    d.polygon([(46, 116), (30, 112), (22, 122), (28, 134), (40, 130),
               (46, 136)], fill=HAIR)
    d.rectangle([28, 128, 33, 130], fill=C(70, 48, 44))  # 闭眼
    d.ellipse([26, 133, 31, 137], fill=C(150, 62, 62))
    blood_blob(d, 66, 132, 10, 81)
    blood_blob(d, 90, 140, 7, 83)
    return cleanup(im)


if __name__ == "__main__":
    for f in range(8):
        walk(f, clothed=False).save(f"assets/woman-nude-{f}.png")
        walk(f, clothed=True).save(f"assets/woman-walk-{f}.png")
        shower(f).save(f"assets/woman-shower-{f}.png")
        dress(f).save(f"assets/woman-dress-{f}.png")
        sink(f).save(f"assets/woman-sink-{f}.png")
        table(f).save(f"assets/woman-table-{f}.png")
        cowgirl(f).save(f"assets/woman-cowgirl-{f}.png")
        cowgirl(f, shot=True).save(f"assets/woman-shot-{f}.png")
    for f in range(4):
        sitface(f).save(f"assets/woman-sitface-{f}.png")
        sitface(f).save(f"assets/woman-sit-{f}.png")
        stand(f).save(f"assets/woman-idle-{f}.png")
        slump(f).save(f"assets/woman-slump-{f}.png")
        drag(f).save(f"assets/woman-drag-{f}.png")
    table_sit().save("assets/woman-table-sit.png")
    dead().save("assets/woman-dead-0.png")
    # 近景帧表自查（无骨骼线）：全姿势放大
    cells = [("stand", stand(0)), ("walk", walk(1)), ("nude", walk(1, False)),
             ("sink", sink(2)), ("table", table(2)), ("table-sit", table_sit()),
             ("dress", dress(6)), ("sofa", sitface(1)),
             ("cowgirl-M", cowgirl(2)), ("shot", cowgirl(1, shot=True)),
             ("slump", slump(1)), ("drag", drag(1)), ("dead", dead()),
             ("shower", shower(2))]
    font = ImageFont.truetype(
        "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc", 20)
    cols, cw, ch = 4, 360, 400
    rows = (len(cells) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cw, rows * ch), (24, 26, 34, 255))
    sd = ImageDraw.Draw(sheet)
    for i, (name, im) in enumerate(cells):
        x, y = (i % cols) * cw, (i // cols) * ch
        sd.rectangle([x + 6, y + 34, x + cw - 6, y + ch - 6],
                     fill=(38, 42, 56, 255))
        scale = min((cw - 24) / im.width, (ch - 52) / im.height)
        big = im.resize((int(im.width * scale), int(im.height * scale)),
                        Image.NEAREST)
        sheet.alpha_composite(big, (x + (cw - big.width) // 2, y + 40))
        sd.text((x + 14, y + 6), name, fill=(226, 232, 244, 255), font=font)
    sheet.save("opening-v18-woman-sheet.png")
    print("v18 woman B frames written", sheet.size)
