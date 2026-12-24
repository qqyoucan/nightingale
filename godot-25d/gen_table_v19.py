#!/usr/bin/env python3
"""《夜莺》v19 餐桌传教士定版 C 前倾压近（Hao 01:48 选 C）。
- 女人侧脸朝上（额-鼻-唇-下巴轮廓在上缘，脸朝天花板不朝男人），
  黑长直不变；大腿朝上、小腿微弯搭肩、绷脚尖朝上。
- 男女比例对等：同 168 高画布同 pixel_size 0.012，四肢等长
  （大腿~44/小腿~34/上臂~24/前臂~20，男女同尺度）。
- Hao 裸体无蓝色围巾，脚尖朝向映月（西），前倾压近，
  双手扶她大腿、手指包裹（手画在女人帧前层保证完整可见）。
- 女双手完整可见：近手扶自己髋侧、远手抓桌沿，手指齐全。
- 女人髋部一体化：骨盆团块与躯干、大腿根重叠为一体。
- 无深色骨骼/关节线，体积靠明暗。
组合坐标：女人帧 152x168，男人帧 120x168；游戏内女人中心
OPEN_TABLE_W=5.72、男人 OPEN_TABLE_H=6.40，相差 0.68m=56.7px，
男人画布左缘 = 女人左缘 + 73px（同 offset -4）。
"""
import math
from PIL import Image, ImageDraw, ImageFont
from gen_woman_candidates_v2 import CANDS, limb, C
from gen_walk_v7 import cleanup

B = CANDS[1]
SK, SKD, SKL = B['skin'], B['skin_d'], B['skin_l']
HAIR, HAIRL, HAIRD = B['hair'], B['hair_l'], B['hair_d']
# Hao 肤色（与 hero-nude 一致，无围巾）
HSK, HSKD, HSKL = C(196, 148, 112), C(158, 112, 78), C(220, 176, 136)
HHAIR = C(22, 19, 22)
EYE = C(70, 230, 150)
HERO_DX = 73  # 男人画布左缘相对女人左缘（组合预览用）


def hand(d, wrist, ang, col, col_d, spread=1.0):
    """完整手掌+四指+拇指，ang 为手指指向（弧度）。"""
    x, y = wrist
    # 掌
    d.ellipse([x - 5, y - 4.5, x + 5.5, y + 4.5], fill=col)
    for i, off in enumerate((-3.6, -1.2, 1.2, 3.6)):
        a = ang + off * 0.055 * spread
        bx = x + math.cos(ang + math.pi / 2) * off
        by = y + math.sin(ang + math.pi / 2) * off
        ln = 8.5 - abs(off) * 0.55
        tx, ty = bx + math.cos(a) * ln, by + math.sin(a) * ln
        limb(d, (bx, by), (tx, ty), 2.6, 2.0, col, col_d)
    # 拇指（侧面）
    a = ang + 0.85 * spread
    limb(d, (x, y), (x + math.cos(a) * 6.5, y + math.sin(a) * 6.5),
         2.8, 2.1, col, col_d)


def wleg(d, hip, knee, ankle, far=False):
    """丰满大腿->膝->小腿肚收细脚踝->绷脚尖朝上。"""
    skin = SKD if far else SK
    sh = None if far else SKD
    limb(d, hip, knee, B['thigh'] * (0.88 if far else 1), 10, skin, sh)
    limb(d, knee, ankle, 11, 5, skin, sh)
    cx = knee[0] + (ankle[0] - knee[0]) * 0.28
    cy = knee[1] + (ankle[1] - knee[1]) * 0.28
    d.ellipse([cx - 5, cy - 9, cx + 5, cy + 9], fill=skin)  # 小腿肚
    # 绷脚尖朝上：脚背与小腿成一线向上延伸，脚尖指天
    dx, dy = ankle[0] - knee[0], ankle[1] - knee[1]
    ln = math.hypot(dx, dy) or 1
    # 脚向：小腿方向再向上折（绷直），最终朝上偏东
    toe = (ankle[0] + dx / ln * 4 + 2.5, ankle[1] - 11)
    limb(d, ankle, toe, 5.5, 3.2, skin, sh)
    d.ellipse([toe[0] - 2.2, toe[1] - 3.4, toe[0] + 2.2, toe[1] + 1.6],
              fill=skin)  # 脚尖


def woman_table(f):
    ph = f / 8.0 * math.tau
    slide = math.sin(ph) * 2.2          # 被顶动前后滑
    bob = -abs(math.sin(ph)) * 1.6
    bb = -abs(math.sin(ph - 0.7)) * 2.2  # 乳房滞后
    im = Image.new("RGBA", (152, 168), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    s = slide
    hip = (100 + s, 102 + bob * 0.4)
    # 远腿（大腿朝上->膝->小腿微弯搭肩->绷脚尖朝上）
    wleg(d, (96 + s, 106), (106 + s, 64 + bob), (130 + s, 78 + bob),
         far=True)
    # 远臂：伸向西抓桌沿，手完整可见（手指扣桌沿）
    limb(d, (46 + s, 104 + bob), (44 + s, 116), 9, 7, SKD)
    limb(d, (44 + s, 116), (42 + s, 122), 7, 5, SKD)
    hand(d, (41 + s, 124), math.pi * 0.95, SKD, None)
    # 躯干仰躺一体化：肩->胸->腹->骨盆一团块，背贴桌面 y~116
    d.polygon([(40 + s, 116), (42 + s, 100 + bob), (58 + s, 94 + bob),
               (80 + s, 95 + bob), (98 + s, 94 + bob),
               (110 + s, 100 + bob), (112 + s, 112), (104 + s, 117),
               (70 + s, 117), (48 + s, 117)], fill=SK)
    d.polygon([(42 + s, 116), (70 + s, 117), (104 + s, 117),
               (100 + s, 110), (60 + s, 110), (44 + s, 108)], fill=SKD)
    # 骨盆团块（与躯干/大腿根一体）
    d.ellipse([84 + s, 88 + bob, 116 + s, 118], fill=SK)
    d.ellipse([88 + s, 104, 114 + s, 118], fill=SKD)
    d.ellipse([90 + s, 90 + bob, 108 + s, 106 + bob], fill=SKL)
    # 乳房向上体积（滞后弹动）
    b = B['bust']
    d.ellipse([52 + s, 90 + bb, 52 + s + b + 3, 104 + bob], fill=SK)
    d.ellipse([55 + s, 95 + bb * 0.5, 52 + s + b + 2, 104 + bob],
              fill=SKD)
    d.ellipse([55 + s, 89 + bb, 61 + s, 95 + bb], fill=SKL)
    # 近臂：上臂贴身、前臂扶自己髋侧，手完整可见
    limb(d, (48 + s, 102 + bob), (62 + s, 112), 9.5, 7, SK, SKD)
    limb(d, (62 + s, 112), (82 + s, 108 + bob), 7, 5, SK, SKD)
    hand(d, (85 + s, 107 + bob), -0.25, SK, SKD)
    # 近腿：丰满大腿朝上、小腿微弯、绷脚尖朝上
    wleg(d, hip, (113 + s, 57 + bob), (139 + s, 71 + bob))
    # 头：侧脸朝上（脸朝天花板），黑长直散桌面西侧
    hx, hy = 30 + s, 102 + bob
    for i in range(6):  # 长发散开
        limb(d, (hx + 2, hy - 2), (6 + i * 4.5 + s * 0.5,
             124 + (i % 3) * 6), 7, 3, HAIR if i % 2 else HAIRD)
    limb(d, (hx + 8, hy + 2), (46 + s, 106 + bob), 13, 15, SK, SKD)  # 颈
    # 脸：仰躺侧面，额-鼻-唇-下巴轮廓在上缘
    d.polygon([(hx - 11, hy + 8), (hx - 12, hy - 4), (hx - 7, hy - 12),
               (hx - 1, hy - 15), (hx + 3, hy - 11), (hx + 1.5, hy - 8),
               (hx + 5, hy - 6), (hx + 2, hy - 3.5), (hx + 4.5, hy - 1),
               (hx + 1, hy + 1.5), (hx + 5, hy + 4), (hx + 7, hy + 9),
               (hx - 2, hy + 12)], fill=SK)
    d.ellipse([hx - 11, hy - 8, hx + 6, hy + 10], fill=SK)
    # 刘海/发顶（西侧与下侧，脸朝上不遮）
    d.polygon([(hx - 13, hy + 10), (hx - 14, hy - 6), (hx - 8, hy - 14),
               (hx - 2, hy - 13), (hx - 6, hy - 7), (hx - 8, hy + 2),
               (hx - 6, hy + 10)], fill=HAIR)
    d.polygon([(hx - 12, hy + 4), (hx - 4, hy + 8), (hx + 2, hy + 12),
               (hx - 6, hy + 14), (hx - 13, hy + 12)], fill=HAIRD)
    limb(d, (hx - 9, hy - 10), (hx - 11, hy + 16), 4, 3, HAIRL)
    # 闭眼（朝上的脸，眼在上侧）+ 张口
    d.rectangle([hx - 2, hy - 7, hx + 2, hy - 5.5], fill=C(70, 48, 44))
    d.ellipse([hx + 1.5, hy - 3, hx + 5.5, hy + 1], fill=C(150, 62, 62))
    d.ellipse([hx - 6, hy - 3, hx - 1, hy + 1], fill=C(240, 168, 148))
    # 男双手扶大腿（前层，手指包裹大腿外侧，随顶动同帧）
    # 远手扶远大腿中段
    fx, fy = 95 + s, 85 + bob
    limb(d, (fx + 26, fy + 13), (fx + 4, fy + 2), 7, 5.5, HSKD)
    hand(d, (fx, fy), -0.35, HSKD, None)
    # 近手扶近大腿中段，手指绕向内侧
    nx, ny = 101 + s, 79 + bob
    limb(d, (nx + 27, ny + 14), (nx + 4, ny + 2), 7.5, 6, HSKL, HSKD)
    hand(d, (nx, ny), -0.30, HSKL, HSKD)
    return cleanup(im)


def hero_table(f):
    """C 前倾压近：面朝西、躯干前倾、双手扶大腿（手在女人帧前层，
    本帧画上臂/前臂至腕）、裸体无围巾、脚尖朝西（朝她）。"""
    ph = f / 8.0 * math.tau
    thrust = math.sin(ph) * 3.0       # 髋前后顶动
    bob = -abs(math.sin(ph)) * 1.8
    im = Image.new("RGBA", (120, 168), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    pelvis = (36 - thrust, 88 + bob)
    shoulder = (24 - thrust * 0.55, 48 + bob)  # 前倾：肩在骨盆西
    # 远腿（脚尖朝西）
    limb(d, pelvis, (46, 124), 17, 10, HSKD)
    limb(d, (46, 124), (52, 158), 11, 5.5, HSKD)
    d.polygon([(58, 154), (59, 162), (42, 163), (40, 158), (50, 156)],
              fill=HSKD)  # 脚：趾西跟东
    # 远臂：肩->肘外展->腕至远大腿（组合坐标远手 104,88 -> 本帧 31,88）
    limb(d, (shoulder[0] + 3, shoulder[1] + 2), (42 - thrust * 0.4, 70),
         10, 7.5, HSKD)
    limb(d, (42 - thrust * 0.4, 70), (33, 86 + bob), 7.5, 5.5, HSKD)
    # 躯干前倾：胸宽腰收，背东胸西
    d.polygon([(shoulder[0] - 9, shoulder[1] - 4),
               (shoulder[0] + 11, shoulder[1] - 2),
               (shoulder[0] + 12, shoulder[1] + 22),
               (pelvis[0] + 11, pelvis[1] + 6),
               (pelvis[0] - 10, pelvis[1] + 7),
               (shoulder[0] - 10, shoulder[1] + 20)], fill=HSK)
    d.polygon([(shoulder[0] + 3, shoulder[1] - 3),
               (shoulder[0] + 11, shoulder[1] - 2),
               (shoulder[0] + 12, shoulder[1] + 22),
               (pelvis[0] + 11, pelvis[1] + 6),
               (pelvis[0] + 3, pelvis[1] + 6)], fill=HSKD)
    d.ellipse([shoulder[0] - 10, shoulder[1] - 8,
               shoulder[0] + 12, shoulder[1] + 18], fill=HSKL)  # 胸
    d.ellipse([pelvis[0] - 12, pelvis[1] - 8,
               pelvis[0] + 13, pelvis[1] + 12], fill=HSK)  # 骨盆
    # 近腿：膝微弯、脚尖朝西平踩
    limb(d, pelvis, (28 - thrust * 0.3, 124), 18, 10.5, HSK, HSKD)
    limb(d, (28 - thrust * 0.3, 124), (32, 158), 11.5, 5.5, HSK, HSKD)
    d.ellipse([24, 118, 36, 136], fill=HSK)  # 大腿下端体积
    d.polygon([(38, 154), (39, 162), (20, 163), (18, 157), (30, 155)],
              fill=HSK)  # 脚趾朝西
    # 近臂：肘外展东、前臂回扣至近大腿（组合近手 111,82 -> 本帧 38,82）
    limb(d, shoulder, (44 - thrust * 0.4, 66 + bob), 10.5, 8, HSK, HSKD)
    limb(d, (44 - thrust * 0.4, 66 + bob), (40, 80 + bob), 8, 6,
         HSK, HSKD)
    # 颈+头：低头看她，脸朝西，无围巾
    hx, hy = 17 - thrust * 0.5, 30 + bob
    limb(d, (shoulder[0] - 2, shoulder[1] - 4), (hx + 3, hy + 10),
         13, 11, HSK, HSKD)
    d.polygon([(hx + 9, hy + 12), (hx + 10, hy - 6), (hx + 2, hy - 14),
               (hx - 8, hy - 12), (hx - 11, hy - 3), (hx - 13, hy + 2),
               (hx - 10, hy + 4), (hx - 11, hy + 8), (hx - 6, hy + 13),
               (hx + 2, hy + 14)], fill=HSK)
    d.polygon([(hx + 11, hy + 8), (hx + 10, hy - 8), (hx + 1, hy - 15),
               (hx - 9, hy - 13), (hx - 12, hy - 6), (hx - 5, hy - 8),
               (hx + 2, hy - 6), (hx + 5, hy + 2), (hx + 7, hy + 12)],
              fill=HHAIR)
    d.rectangle([hx - 9, hy + 1, hx - 6.5, hy + 3.5], fill=EYE)
    return cleanup(im)


if __name__ == "__main__":
    for f in range(8):
        woman_table(f).save(f"assets/woman-table-{f}.png")
        hero_table(f).save(f"assets/hero-table-{f}.png")
    # 组合近景确认图（游戏相对位置：男人左缘=女人左缘+73，桌面y116）
    font = ImageFont.truetype(
        "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc", 22)
    cells = []
    for f in (0, 2, 4, 6):
        comp = Image.new("RGBA", (230, 176), (38, 42, 58, 255))
        cd = ImageDraw.Draw(comp)
        cd.rectangle([0, 164, 230, 176], fill=(74, 52, 38, 255))  # 地面
        cd.rectangle([8, 116, 150, 121], fill=(122, 84, 54, 255))  # 桌面
        cd.rectangle([16, 121, 22, 164], fill=(90, 60, 38, 255))
        cd.rectangle([132, 121, 138, 164], fill=(90, 60, 38, 255))
        comp.alpha_composite(hero_table(f), (HERO_DX, 0))   # 他在后层
        comp.alpha_composite(woman_table(f), (0, 0))        # 她在前层
        cells.append((f"frame{f}", comp))
    sheet = Image.new("RGBA", (230 * 2 * 2, (352 + 30) * 2),
                      (16, 18, 26, 255))
    sd = ImageDraw.Draw(sheet)
    for i, (name, im) in enumerate(cells):
        x, y = (i % 2) * 460, (i // 2) * 382
        big = im.resize((460, 352), Image.NEAREST)
        sheet.alpha_composite(big, (x, y + 30))
        sd.text((x + 12, y + 4), name + " C前倾·侧脸朝上·绷脚尖·双手完整", fill=(226, 232, 244, 255), font=font)
    sheet.save("v19-table-closeup.png")
    print("v19 table frames written", sheet.size)
