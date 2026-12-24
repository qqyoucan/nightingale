#!/usr/bin/env python3
"""v12 餐桌传教士重绘：映月双腿搭 Hao 肩上、脚垂肩后、髋部抬起贴合；
Hao 站桌东端面朝西（脸/胸/髋同向对着她，帧本身朝西、游戏内不翻转）。
woman-table 76x84（头西髋东、背贴桌面 y=55、髋抬至 y≈46），
hero-table 60x84（髋 x≈17 对她髋、肩 x≈11、手扶她大腿）。"""
import math
from PIL import Image, ImageDraw
from gen_walk_v7 import limb, cleanup
from gen_opening_v9 import GROUND, HSKIN, HSKIN_D, HHAIR, WSKIN, WSKIN_D, WHAIR, WHAIR_L, head
from gen_opening_v10 import leg_to

TOP_Y = 55.0


def woman_table_frame(f):
    img = Image.new("RGBA", (76, 84), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ph = f / 8.0
    sway = math.sin(2 * math.pi * ph)
    slide = sway * 1.4
    hip = (52.0 + slide, TOP_Y - 9.0)          # 髋部抬起
    sh = (30.0 + slide * 0.7, TOP_Y - 7.0)
    # 远侧腿：大腿上举搭肩（膝在肩上方偏西）、小腿越肩垂到肩后（东）、脚尖下垂
    knee_f = (43.0 + slide, 24.0)
    limb(d, hip, knee_f, WSKIN_D, 5)
    limb(d, knee_f, (57.0 + slide, 27.0), WSKIN_D, 4)      # 胫骨压肩面
    limb(d, (57.0 + slide, 27.0), (58.5 + slide, 38.0), WSKIN_D, 3)  # 脚垂肩后
    d.polygon([(56.5 + slide, 37), (60 + slide, 37), (60 + slide, 40),
               (57 + slide, 40)], fill=WSKIN_D)
    # 躯干：背贴桌面、腰臀上拱抬髋
    d.polygon([(sh[0] - 3, TOP_Y - 1), (sh[0] - 2, sh[1] - 3),
               (38 + slide, TOP_Y - 10), (hip[0] - 3, hip[1] - 3),
               (hip[0] + 3, hip[1] + 1), (hip[0] + 1, TOP_Y - 1),
               (36 + slide, TOP_Y - 0.5)], fill=WSKIN)
    d.polygon([(sh[0] - 3, TOP_Y - 1), (36 + slide, TOP_Y - 0.5),
               (hip[0] + 1, TOP_Y - 1), (hip[0] - 1, hip[1] + 3),
               (36 + slide, TOP_Y - 3.5)], fill=WSKIN_D)
    bob = -0.7 * abs(math.sin(2 * math.pi * ph))
    d.ellipse([30 + slide, TOP_Y - 15 + bob, 38.5 + slide, TOP_Y - 7 + bob], fill=WSKIN)
    d.ellipse([35.5 + slide, TOP_Y - 12.5 + bob, 37 + slide, TOP_Y - 11 + bob], fill=WSKIN_D)
    head(d, 23.0 + slide * 0.6, TOP_Y - 10, WSKIN, WHAIR, True)
    for i, dx in enumerate((-3.0, -1.0, 1.0, 3.0)):
        limb(d, (19 + dx + slide * 0.6, TOP_Y - 9),
             (13 + dx * 1.6 + slide * 0.5, TOP_Y - 1.5 + (i % 2)), WHAIR, 2)
        limb(d, (20 + dx + slide * 0.6, TOP_Y - 10),
             (15 + dx * 1.4 + slide * 0.5, TOP_Y - 2.5), WHAIR_L, 1)
    # 远臂抓桌沿，近臂伸向东抓他手臂
    limb(d, (sh[0], sh[1]), (34 + slide, TOP_Y - 0.5), WSKIN_D, 4)
    d.ellipse([32.5 + slide, TOP_Y - 2, 36 + slide, TOP_Y + 0.5], fill=WSKIN_D)
    limb(d, (sh[0] + 2, sh[1] - 1), (46 + slide, 40.0 + bob), WSKIN, 4)
    d.ellipse([44.5 + slide, 38.5 + bob, 48 + slide, 41.5 + bob], fill=WSKIN)
    # 近侧腿：大腿上举、膝压肩前、小腿搭肩面、脚垂肩后（更靠前更亮）
    knee = (45.0 + slide, 20.0)
    limb(d, hip, knee, WSKIN_D, 7)
    limb(d, hip, knee, WSKIN, 5)
    limb(d, knee, (59.0 + slide, 24.0), WSKIN, 4)
    limb(d, (59.0 + slide, 24.0), (60.5 + slide, 36.0), WSKIN, 3)
    d.polygon([(58.5 + slide, 35), (62 + slide, 35), (62 + slide, 38.5),
               (59 + slide, 38.5)], fill=WSKIN)
    return cleanup(img)


def hero_table_frame(f):
    """面朝西绘制：鼻/胸/髋朝西对着映月，双手扶她搭肩的大腿。"""
    img = Image.new("RGBA", (60, 84), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ph = f / 8.0
    sway = math.sin(2 * math.pi * ph)
    bob = -0.9 * abs(math.sin(2 * math.pi * ph))
    hip = (17.0 - sway * 2.8, 44.0 + bob)   # 髋抬对她抬起的髋
    sh = (11.0 - sway * 1.6, 26.0 + bob)
    leg_to(d, (hip[0] + 1, hip[1]), (31.0, GROUND - 1), HSKIN_D, HSKIN_D, HSKIN_D, 5)
    leg_to(d, hip, (19.0, GROUND - 1), HSKIN, HSKIN, HSKIN_D, 5)
    # 远臂上举扶她远侧大腿
    limb(d, (sh[0] + 2, sh[1] + 1), (3.0 - sway, 30.0 + bob), HSKIN_D, 4)
    d.ellipse([1.0 - sway, 28.0 + bob, 5.0 - sway, 32.0 + bob], fill=HSKIN_D)
    # 躯干俯身朝西：胸面西、背东
    d.polygon([(sh[0] - 4, sh[1] - 2), (sh[0] + 5, sh[1] - 2),
               (hip[0] + 5, hip[1] + 1), (hip[0] - 4.5, hip[1] + 1),
               (sh[0] - 5, sh[1] + 7)], fill=HSKIN)
    d.polygon([(sh[0] + 1, sh[1] - 2), (sh[0] + 5, sh[1] - 2),
               (hip[0] + 5, hip[1] + 1), (hip[0] + 1, hip[1] + 1)], fill=HSKIN_D)
    # 头：脸朝西（鼻尖西、绿眼西侧、发在东/后）
    hx, hy = 8.0 - sway * 1.2, 18.0 + bob
    d.polygon([(hx + 4, hy - 5), (hx - 3, hy - 6), (hx - 5, hy - 2),
               (hx - 7, hy + 2), (hx - 5.5, hy + 3.5), (hx - 6, hy + 5.5),
               (hx - 3, hy + 8.5), (hx + 2, hy + 8), (hx + 4.5, hy + 3)], fill=HSKIN)
    d.polygon([(hx + 5, hy - 1), (hx + 4.5, hy - 6), (hx - 1, hy - 7.5),
               (hx - 5, hy - 5), (hx - 4, hy - 1), (hx - 1, hy - 2.5),
               (hx + 1, hy + 0), (hx + 2, hy + 6), (hx + 4.5, hy + 7)], fill=HHAIR)
    d.rectangle([hx - 5, hy + 0.5, hx - 4, hy + 1.2], fill=(70, 230, 150, 255))
    # 近臂扶她近侧大腿（向西上）
    hand = (2.0 - sway * 1.0, 34.0 + bob)
    limb(d, sh, hand, HSKIN, 5)
    d.ellipse([hand[0] - 2, hand[1] - 1.5, hand[0] + 1.8, hand[1] + 1.8], fill=HSKIN)
    return cleanup(img)


if __name__ == "__main__":
    for f in range(8):
        woman_table_frame(f).save(f"assets/woman-table-{f}.png")
        hero_table_frame(f).save(f"assets/hero-table-{f}.png")
    # 组合接触表（游戏内不翻转：她中心、他中心+28px）
    sheet = Image.new("RGBA", (160 * 2, 100 * 2), (24, 26, 34, 255))
    for i, f in enumerate((0, 2, 4, 6)):
        ox, oy = (i % 2) * 160, (i // 2) * 100
        dd = ImageDraw.Draw(sheet)
        dd.rectangle([ox + 5, oy + 8 + TOP_Y, ox + 95, oy + 11 + TOP_Y], fill=(90, 70, 50, 255))
        sheet.alpha_composite(woman_table_frame(f), (ox + 10, oy + 8))
        sheet.alpha_composite(hero_table_frame(f), (ox + 46, oy + 8))
    sheet.resize((160 * 2 * 3, 100 * 2 * 3), Image.NEAREST).save("opening-v12-table-sheet.png")
    print("v12 table frames written")
