#!/usr/bin/env python3
"""《夜莺》v11 开场加长：餐桌传教士帧。
woman-table-0..7（76x84）：映月躺餐桌，背贴桌面 y=55px（世界0.62m
桌高），头西髋东，腿屈起张开、脚 flex，身体随顶动沿桌滑动，
手抓桌沿/抱头。woman-table-sit：坐桌沿过渡帧（46x84）。
hero-table-0..7（60x84）：Hao 站桌东端朝左，髋部顶动、俯身撑桌/
抓她大腿、双脚 staggered 贴地。像素 0.024m，ground=81。
"""
import math
from PIL import Image, ImageDraw
from gen_walk_v7 import limb, cleanup
from gen_opening_v9 import (GROUND, HSKIN, HSKIN_D, HHAIR, WSKIN, WSKIN_D,
                            WHAIR, WHAIR_L, head)
from gen_opening_v10 import leg_to

TOP_Y = 55.0  # 餐桌桌面


def woman_table_frame(f):
    img = Image.new("RGBA", (76, 84), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ph = f / 8.0
    sway = math.sin(2 * math.pi * ph)
    slide = sway * 1.6                      # 被顶得沿桌滑动
    hip = (52.0 + slide, TOP_Y - 4.0)
    sh = (30.0 + slide * 0.7, TOP_Y - 7.0)
    # 远侧腿：大腿屈起、小腿垂向桌东端外、脚尖绷
    knee_f = (60.0 + slide, 34.0)
    limb(d, hip, knee_f, WSKIN_D, 5)
    limb(d, knee_f, (66.0 + slide, 52.0), WSKIN_D, 4)
    limb(d, (66.0 + slide, 52.0), (70.0 + slide, 57.0), WSKIN_D, 3)
    # 躯干平躺：背贴桌面，腰臀曲线，胸部朝上起伏
    d.polygon([(sh[0] - 3, TOP_Y - 1), (sh[0] - 2, sh[1] - 3),
               (38 + slide, TOP_Y - 10), (hip[0] - 2, TOP_Y - 8),
               (hip[0] + 3, TOP_Y - 4), (hip[0] + 2, TOP_Y - 0.5),
               (36 + slide, TOP_Y - 0.5)], fill=WSKIN)
    d.polygon([(sh[0] - 3, TOP_Y - 1), (36 + slide, TOP_Y - 0.5),
               (hip[0] + 2, TOP_Y - 0.5), (hip[0], TOP_Y - 3),
               (36 + slide, TOP_Y - 3.5)], fill=WSKIN_D)
    # 胸部
    bob = -0.7 * abs(math.sin(2 * math.pi * ph))
    d.ellipse([30 + slide, TOP_Y - 15 + bob, 38.5 + slide, TOP_Y - 7 + bob],
              fill=WSKIN)
    d.ellipse([35.5 + slide, TOP_Y - 12.5 + bob, 37 + slide,
               TOP_Y - 11 + bob], fill=WSKIN_D)
    # 头枕桌西端、仰面，长发铺散桌面
    head(d, 23.0 + slide * 0.6, TOP_Y - 10, WSKIN, WHAIR, True)
    for i, dx in enumerate((-3.0, -1.0, 1.0, 3.0)):
        limb(d, (19 + dx + slide * 0.6, TOP_Y - 9),
             (13 + dx * 1.6 + slide * 0.5, TOP_Y - 1.5 + (i % 2)),
             WHAIR, 2)
        limb(d, (20 + dx + slide * 0.6, TOP_Y - 10),
             (15 + dx * 1.4 + slide * 0.5, TOP_Y - 2.5), WHAIR_L, 1)
    # 远臂抓桌沿，近臂抱他脖子方向伸向东
    limb(d, (sh[0], sh[1]), (34 + slide, TOP_Y - 0.5), WSKIN_D, 4)
    d.ellipse([32.5 + slide, TOP_Y - 2, 36 + slide, TOP_Y + 0.5],
              fill=WSKIN_D)
    limb(d, (sh[0] + 2, sh[1] - 1), (48 + slide, 38.0 + bob), WSKIN, 4)
    d.ellipse([46.5 + slide, 36.5 + bob, 50 + slide, 39.5 + bob],
              fill=WSKIN)
    # 近侧腿：屈膝张开、脚跟抵桌沿
    knee = (62.0 + slide, 30.0)
    limb(d, hip, knee, WSKIN, 5)
    limb(d, knee, (68.0 + slide, 48.0), WSKIN, 4)
    limb(d, (68.0 + slide, 48.0), (72.5 + slide, 52.0), WSKIN_D, 3)
    return cleanup(img)


def woman_table_sit():
    """坐桌沿：臀贴桌面 y=55，小腿垂下脚不着地，手撑桌面。"""
    img = Image.new("RGBA", (46, 84), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    hip = (20.0, TOP_Y - 2)
    sh = (22.0, 34.0)
    limb(d, hip, (33.0, TOP_Y - 1), WSKIN_D, 5)
    limb(d, (33.0, TOP_Y - 1), (34.0, 74.0), WSKIN_D, 4)
    limb(d, (32.0, 75.0), (38.0, 77.0), WSKIN_D, 3)
    d.polygon([(sh[0] - 4, sh[1] - 2), (sh[0] + 3, sh[1] - 2),
               (sh[0] + 5.5, sh[1] + 6), (hip[0] + 3.4, hip[1] - 6),
               (hip[0] + 4.4, hip[1] + 1), (hip[0] - 4.6, hip[1] + 1),
               (sh[0] - 4.4, sh[1] + 4)], fill=WSKIN)
    d.ellipse([23.5, 39.5, 28.5, 45.5], fill=WSKIN)
    head(d, 24.0, 26.0, WSKIN, WHAIR, True)
    limb(d, (sh[0] - 2, sh[1] + 1), (15.0, TOP_Y - 0.5), WSKIN_D, 4)
    limb(d, sh, (30.0, TOP_Y - 0.5), WSKIN, 4)
    d.ellipse([28.5, TOP_Y - 2, 32.0, TOP_Y + 0.5], fill=WSKIN)
    limb(d, hip, (35.0, TOP_Y - 1), WSKIN, 6)
    limb(d, (35.0, TOP_Y - 1), (36.0, 76.0), WSKIN, 4)
    limb(d, (34.0, 77.0), (40.5, 79.0), WSKIN_D, 3)
    return cleanup(img)


def hero_table_frame(f):
    """朝左绘制：髋在 x≈16 顶动，俯身向西，双脚 staggered 贴地。"""
    img = Image.new("RGBA", (60, 84), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ph = f / 8.0
    sway = math.sin(2 * math.pi * ph)
    bob = -0.9 * abs(math.sin(2 * math.pi * ph))
    hip = (17.0 - sway * 2.8, 47.0 + bob)
    sh = (11.0 - sway * 1.6, 26.0 + bob)
    leg_to(d, (hip[0] + 1, hip[1]), (31.0, GROUND - 1), HSKIN_D, HSKIN_D,
           HSKIN_D, 5)
    leg_to(d, hip, (19.0, GROUND - 1), HSKIN, HSKIN, HSKIN_D, 5)
    # 远臂撑桌面（手掌压桌东端 y=55）
    limb(d, (sh[0] + 2, sh[1] + 1), (4.0, TOP_Y - 0.5), HSKIN_D, 4)
    d.polygon([(1.0, TOP_Y - 1.5), (7.0, TOP_Y - 1.5), (7.0, TOP_Y + 0.8),
               (1.0, TOP_Y + 0.8)], fill=HSKIN_D)
    # 躯干俯身
    d.polygon([(sh[0] - 4, sh[1] - 2), (sh[0] + 5, sh[1] - 2),
               (hip[0] + 5, hip[1] + 1), (hip[0] - 4.5, hip[1] + 1),
               (sh[0] - 5, sh[1] + 7)], fill=HSKIN)
    d.polygon([(sh[0] + 1, sh[1] - 2), (sh[0] + 5, sh[1] - 2),
               (hip[0] + 5, hip[1] + 1), (hip[0] + 1, hip[1] + 1)],
              fill=HSKIN_D)
    hx, hy = 8.0 - sway * 1.2, 18.0 + bob
    d.polygon([(hx + 4, hy - 5), (hx - 3, hy - 6), (hx - 5, hy - 2),
               (hx - 7, hy + 2), (hx - 5.5, hy + 3.5), (hx - 6, hy + 5.5),
               (hx - 3, hy + 8.5), (hx + 2, hy + 8), (hx + 4.5, hy + 3)],
              fill=HSKIN)
    d.polygon([(hx + 5, hy - 1), (hx + 4.5, hy - 6), (hx - 1, hy - 7.5),
               (hx - 5, hy - 5), (hx - 4, hy - 1), (hx - 1, hy - 2.5),
               (hx + 1, hy + 0), (hx + 2, hy + 6), (hx + 4.5, hy + 7)],
              fill=HHAIR)
    d.rectangle([hx - 5, hy + 0.5, hx - 4, hy + 1.2],
                fill=(70, 230, 150, 255))
    # 近臂抓她大腿（向西下方）
    hand = (3.0 - sway * 1.0, 38.0 + bob)
    limb(d, sh, hand, HSKIN, 5)
    d.ellipse([hand[0] - 2, hand[1] - 1.5, hand[0] + 1.8, hand[1] + 1.8],
              fill=HSKIN)
    return cleanup(img)


if __name__ == "__main__":
    for f in range(8):
        woman_table_frame(f).save(f"assets/woman-table-{f}.png")
        hero_table_frame(f).save(f"assets/hero-table-{f}.png")
    woman_table_sit().save("assets/woman-table-sit.png")
    # 接触表：餐桌组合（她中心偏移、他髋对她髋）+ 坐桌沿
    sheet = Image.new("RGBA", (76 * 4, 84 * 2), (24, 26, 34, 255))
    for f in range(4):
        # 桌面线
        dd = ImageDraw.Draw(sheet)
        dd.rectangle([f * 76, TOP_Y, f * 76 + 75, TOP_Y + 3],
                     fill=(90, 70, 50, 255))
        sheet.alpha_composite(woman_table_frame(f * 2), (f * 76, 0))
        # hero 中心 = woman 中心 +28px（0.68m），帧宽60 → 左缘 +28-30+38
        sheet.alpha_composite(hero_table_frame(f * 2), (f * 76 + 36, 0))
        sheet.alpha_composite(woman_table_sit(), (f * 76 + 15, 84))
    sheet.resize((76 * 4 * 3, 84 * 2 * 3), Image.NEAREST).save(
        "opening-v11-sheet.png")
    print("v11 table frames written")
