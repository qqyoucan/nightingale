#!/usr/bin/env python3
"""《夜莺》环境路人剪影帧生成：男女老少/儿童/推车人/狗/猫。
暗色剪影 + 轮廓光，粗像素，与主角风格一致。全部面向右，8 帧行走循环。
"""
import math
from PIL import Image, ImageDraw

RIM = (168, 205, 225, 255)      # 冷轮廓光（背/顶缘）
RIM_W = (235, 190, 130, 255)    # 暖轮廓光（摊位侧）
SKIN = (96, 72, 58, 255)
HAIR = (10, 10, 14, 255)
SHOE = (8, 8, 10, 255)


def line(d, a, b, c, w=3):
    d.line([a, b], fill=c, width=w)


def leg(d, hip, phase, length, pants, swing=6.0, lift=2.2):
    s = math.sin(phase)
    fx = hip[0] + s * swing
    fy = hip[1] + length - max(0.0, -math.cos(phase)) * lift
    kx = (hip[0] + fx) / 2 + 1.2
    ky = (hip[1] + fy) / 2
    line(d, hip, (kx, ky), pants, 3)
    line(d, (kx, ky), (fx, fy), pants, 3)
    d.rectangle([fx - 1, fy - 1, fx + 2, fy], fill=SHOE)  # 鞋


def arm(d, sh, phase, coat, length=13, swing=4.5, hand=SKIN):
    s = math.sin(phase)
    hx = sh[0] + s * swing
    hy = sh[1] + length - abs(s) * 1.5
    ex = (sh[0] + hx) / 2 - 0.6
    ey = (sh[1] + hy) / 2
    line(d, sh, (ex, ey), coat, 3)
    line(d, (ex, ey), (hx, hy), coat, 2)
    d.point((hx, hy), fill=hand)


def head(d, cx, cy, r=4, hair=HAIR, rim=RIM):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=SKIN)
    # 头发：顶+后脑
    d.pieslice([cx - r, cy - r - 1, cx + r, cy + r], 90, 300, fill=hair)
    d.rectangle([cx - r, cy - r, cx - r + 2, cy + 1], fill=hair)
    # 轮廓光：后脑上缘
    d.arc([cx - r - 0.5, cy - r - 0.5, cx + r, cy + r], 110, 215, fill=rim, width=1)


def adult(kind, i):
    W, H = 26, 44
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ph = i / 8.0 * math.tau
    bob = -abs(math.cos(ph)) * 0.9
    coats = {"man": (34, 42, 58, 255), "woman": (66, 34, 44, 255),
             "old": (52, 44, 34, 255), "teen": (26, 58, 60, 255),
             "pusher": (48, 54, 36, 255)}
    pants = (36, 40, 54, 255)
    coat = coats[kind]
    if kind == "old":
        # 佝偻：躯干前倾、头低探、拄拐、碎步
        hip = (11, 25 + bob * 0.4)
        sh = (16, 15 + bob * 0.4)
        leg(d, hip, ph + math.pi, 17, pants, swing=3.2, lift=1.0)
        line(d, hip, sh, coat, 7)                      # 躯干
        d.polygon([(8, 20 + bob * .4), (15, 14 + bob * .4),
                   (17, 26 + bob * .4), (10, 28 + bob * .4)], fill=coat)  # 外套下摆
        leg(d, hip, ph, 17, pants, swing=3.2, lift=1.0)
        head(d, 19, 11 + bob * 0.4, 3.6)
        d.rectangle([15, 6.5 + bob * .4, 23, 8 + bob * .4], fill=HAIR)   # 帽檐
        d.rectangle([16.5, 4.5 + bob * .4, 21.5, 7 + bob * .4], fill=HAIR)
        # 手臂前伸扶拐 + 拐杖
        hand = (20, 22 + bob * 0.4)
        line(d, sh, hand, coat, 3)
        line(d, hand, (23.5, 42), (90, 70, 48, 255), 2)
        line(d, (9, 17 + bob * .4), (13, 13 + bob * .4), RIM_W, 1)  # 背轮廓
        return im
    lean = {"man": 1.0, "woman": 0.6, "teen": 1.6, "pusher": 3.2}[kind]
    hip = (13, 24 + bob)
    sh = (13 + lean, 12 + bob)
    swing = {"man": 6.0, "woman": 5.0, "teen": 7.0, "pusher": 5.5}[kind]
    leg(d, hip, ph + math.pi, 18, pants, swing=swing)
    if kind == "teen":  # 背包
        d.rectangle([5, 12 + bob, 11, 23 + bob], fill=(58, 40, 30, 255))
        d.rectangle([5, 15 + bob, 6, 22 + bob], fill=RIM_W)
    if kind == "woman":  # 长发
        d.rectangle([8.5, 4 + bob, 12, 19 + bob], fill=HAIR)
        d.rectangle([8.5, 5 + bob, 9.5, 18 + bob], fill=RIM)
    # 躯干/外套
    hem = 30 if kind in ("man", "woman") else 26
    flare = 5.5 if kind == "woman" else 4.2
    d.polygon([(sh[0] - 3.4, sh[1]), (sh[0] + 3.4, sh[1]),
               (hip[0] + flare, hem + bob), (hip[0] - flare, hem + bob)], fill=coat)
    line(d, (sh[0] - 3.4, sh[1] + 1), (hip[0] - flare, hem + bob - 1), RIM, 1)
    if kind == "woman":  # 挎包
        d.rectangle([16, 20 + bob, 21, 25 + bob], fill=(84, 62, 40, 255))
        line(d, (sh[0] + 2, sh[1] + 2), (18, 20 + bob), (60, 44, 30, 255), 1)
    leg(d, hip, ph, 18, pants, swing=swing)
    if kind == "pusher":
        # 双臂前伸下压扶手
        for dy in (0, 2.5):
            line(d, (sh[0], sh[1] + 1 + dy), (sh[0] + 8.5, 21 + dy + bob), coat, 3)
            d.point((sh[0] + 8.5, 21 + dy + bob), fill=SKIN)
    else:
        arm(d, sh, ph + math.pi, coat, length=13,
            swing=4.0 if kind == "woman" else 5.0)
    head(d, sh[0] + 0.8, 7 + bob, 4)
    if kind == "teen":  # 连帽/鸭舌帽
        d.pieslice([sh[0] - 3.5, 2 + bob, sh[0] + 5.5, 10 + bob], 180, 360,
                   fill=(20, 44, 46, 255))
        d.rectangle([sh[0] + 3, 5.5 + bob, sh[0] + 8, 7 + bob], fill=(20, 44, 46, 255))
    return im


def child(i):
    W, H = 20, 32
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ph = i / 8.0 * math.tau
    bob = -abs(math.cos(ph)) * 1.1
    coat = (110, 78, 30, 255)  # 芥末黄小外套，暗夜里一点辨识
    pants = (30, 34, 48, 255)
    hip = (10, 18 + bob)
    sh = (10.6, 11 + bob)
    leg(d, hip, ph + math.pi, 12, pants, swing=4.2, lift=2.0)
    d.polygon([(sh[0] - 3, sh[1]), (sh[0] + 3, sh[1]),
               (hip[0] + 3.8, 22 + bob), (hip[0] - 3.8, 22 + bob)], fill=coat)
    line(d, (sh[0] - 3, sh[1] + 1), (hip[0] - 3.8, 21 + bob), RIM_W, 1)
    leg(d, hip, ph, 12, pants, swing=4.2, lift=2.0)
    # 一臂上举牵大人手，一臂摆动
    line(d, sh, (5.5, 5.5 + bob), coat, 3)
    d.point((5.5, 5.5 + bob), fill=SKIN)
    arm(d, sh, ph, coat, length=8, swing=3.4)
    head(d, 11.2, 6 + bob, 3.8)
    d.rectangle([7.5, 1.8 + bob, 15, 3.4 + bob], fill=(70, 34, 40, 255))  # 小帽
    return im


def dog(i):
    W, H = 28, 16
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ph = i / 8.0 * math.tau
    bob = -abs(math.sin(ph)) * 0.7
    body = (62, 53, 46, 255)
    dark = (30, 26, 24, 255)
    # 四腿小跑（对角同步）
    for (lx, p) in [(7, ph), (10, ph + math.pi), (19, ph + math.pi), (22, ph)]:
        fx = lx + math.sin(p) * 3.2
        fy = 15 - max(0.0, -math.cos(p)) * 1.8
        line(d, (lx, 10 + bob), (fx, fy), dark, 2)
    # 身体
    d.rectangle([6, 5 + bob, 22, 11 + bob], fill=body)
    d.ellipse([4, 5 + bob, 10, 11 + bob], fill=body)
    d.ellipse([18, 5 + bob, 24, 11 + bob], fill=body)
    line(d, (6, 5.5 + bob), (22, 5.5 + bob), RIM, 1)          # 背轮廓光
    # 尾巴上翘摆动
    wag = math.sin(ph * 2) * 1.6
    line(d, (5.5, 6.5 + bob), (1.5, 2.5 + bob + wag * 0.4), body, 2)
    # 头+垂耳+口鼻
    d.ellipse([20, 2.5 + bob, 27, 9 + bob], fill=body)
    d.polygon([(21, 3 + bob), (24, 3 + bob), (22.5, 8 + bob)], fill=dark)
    d.rectangle([25, 5.5 + bob, 28, 7.5 + bob], fill=dark)
    d.point((24.5, 5 + bob), fill=(220, 200, 160, 255))       # 眼睛微光
    d.rectangle([19.5, 6 + bob, 21.5, 8 + bob], fill=(120, 40, 36, 255))  # 项圈
    return im


def cat(i):
    W, H = 24, 13
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ph = i / 8.0 * math.tau
    bob = -abs(math.sin(ph)) * 0.5
    body = (40, 44, 58, 255)
    for (lx, p) in [(6, ph), (8.5, ph + math.pi), (16, ph + math.pi), (18.5, ph)]:
        fx = lx + math.sin(p) * 2.8
        fy = 12 - max(0.0, -math.cos(p)) * 1.6
        line(d, (lx, 8.5 + bob), (fx, fy), body, 2)
    d.rectangle([6, 4.5 + bob, 18, 9.5 + bob], fill=body)
    d.ellipse([4, 4.5 + bob, 9, 9.5 + bob], fill=body)
    d.ellipse([15, 4.5 + bob, 20, 9.5 + bob], fill=body)
    line(d, (5.5, 5 + bob), (18.5, 5 + bob), RIM, 1)
    # 长尾上卷
    sway = math.sin(ph) * 1.2
    d.arc([-2 + sway, -1 + bob, 8 + sway, 9 + bob], 300, 90, fill=body, width=2)
    # 头+尖耳
    d.ellipse([17.5, 2.5 + bob, 23.5, 8.5 + bob], fill=body)
    d.polygon([(18.5, 3.5 + bob), (19.5, 0.5 + bob), (20.5, 3.5 + bob)], fill=body)
    d.polygon([(21, 3.5 + bob), (22, 0.5 + bob), (23, 3.5 + bob)], fill=body)
    d.point((22, 5.5 + bob), fill=(190, 230, 170, 255))       # 猫眼反光
    return im


KINDS = {"amb_man": lambda i: adult("man", i),
         "amb_woman": lambda i: adult("woman", i),
         "amb_old": lambda i: adult("old", i),
         "amb_teen": lambda i: adult("teen", i),
         "amb_pusher": lambda i: adult("pusher", i),
         "amb_child": child, "amb_dog": dog, "amb_cat": cat}

if __name__ == "__main__":
    import os
    os.chdir(os.path.dirname(os.path.abspath(__file__)))
    for name, fn in KINDS.items():
        for i in range(8):
            fn(i).save(f"assets/{name}-{i}.png")
    # 接触表自查
    sheet = Image.new("RGBA", (8 * 34, len(KINDS) * 52), (16, 20, 30, 255))
    for r, (name, fn) in enumerate(KINDS.items()):
        for c in range(8):
            im = fn(c)
            im = im.resize((im.width * 1, im.height * 1), Image.NEAREST)
            sheet.alpha_composite(im, (c * 34 + 4, r * 52 + 4))
    sheet = sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST)
    sheet.save("/tmp/ambient_sheet.png")
    print("frames written", list(KINDS))
