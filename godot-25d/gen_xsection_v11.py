#!/usr/bin/env python3
"""剖面小窗帧（66x48 像素，克制示意）：阴道剖面+阴茎进出摩擦肉壁，
与主画面顶动同相位。sink=后入斜角（入口左下、深处右上），
table=传教士近水平角。肉壁随进出形变、湿润高光。"""
import math
from PIL import Image, ImageDraw

W, H = 66, 48
TISSUE = (148, 92, 84, 255)
TISSUE_D = (112, 64, 60, 255)
WALL = (196, 128, 116, 255)
WALL_L = (226, 168, 150, 255)
CAVITY = (84, 40, 42, 255)
PENIS = (188, 138, 104, 255)
PENIS_D = (150, 104, 76, 255)
GLANS = (206, 140, 128, 255)
WET = (240, 220, 210, 255)


def frame(f, angle_deg):
    img = Image.new("RGBA", (W, H), (10, 12, 18, 255))
    d = ImageDraw.Draw(img)
    ph = f / 8.0
    thrust = (math.sin(2 * math.pi * ph) + 1) / 2  # 0抽出 1顶入
    a = math.radians(angle_deg)
    # 轴线：入口在左，深处向右（sink 上斜 / table 近水平）
    ex, ey = 12.0, 30.0
    dx, dy = math.cos(a), -math.sin(a)
    px, py = -dy, dx  # 法向
    L = 40.0
    tip = (ex + dx * L, ey + dy * L)
    # 组织块（剖面轮廓）
    d.polygon([(ex - 8, ey + 12), (ex + 6, ey - 14),
               (tip[0] + 10, tip[1] - 12), (tip[0] + 12, tip[1] + 10),
               (ex + 10, ey + 14)], fill=TISSUE)
    d.polygon([(ex - 8, ey + 12), (ex + 10, ey + 14),
               (tip[0] + 12, tip[1] + 10), (tip[0] + 6, tip[1] + 4),
               (ex + 2, ey + 8)], fill=TISSUE_D)
    # 阴道腔：随顶入被撑开，肉壁褶皱
    half = 3.2 + thrust * 2.2
    wall_pts_top, wall_pts_bot = [], []
    for i in range(11):
        k = i / 10.0
        cx, cy = ex + dx * L * k, ey + dy * L * k
        wob = math.sin(k * 18 + ph * 6.28) * 0.8 * (1 - thrust * 0.5)
        wall_pts_top.append((cx + px * (half + wob), cy + py * (half + wob)))
        wall_pts_bot.append((cx - px * (half - wob), cy - py * (half - wob)))
    d.polygon(wall_pts_top + wall_pts_bot[::-1], fill=CAVITY)
    # 肉壁内衬高光（摩擦面）
    for pts, col in ((wall_pts_top, WALL_L), (wall_pts_bot, WALL)):
        d.line(pts, fill=col, width=2)
    # 子宫/深处圆腔
    d.ellipse([tip[0] - 4, tip[1] - 6, tip[0] + 7, tip[1] + 5], fill=WALL)
    d.ellipse([tip[0] - 1, tip[1] - 3, tip[0] + 5, tip[1] + 3], fill=CAVITY)
    # 阴茎：自左下进入，顶入深度随 thrust，龟头冠状沟
    depth = 14 + thrust * 22
    base = (ex - dx * 16, ey - dy * 16)
    head_c = (ex + dx * depth, ey + dy * depth)
    pw = 3.4
    d.polygon([(base[0] + px * pw, base[1] + py * pw),
               (head_c[0] + px * (pw - 0.6), head_c[1] + py * (pw - 0.6)),
               (head_c[0] - px * (pw - 0.6), head_c[1] - py * (pw - 0.6)),
               (base[0] - px * pw, base[1] - py * pw)], fill=PENIS)
    d.line([(base[0] - px * 1.2, base[1] - py * 1.2),
            (head_c[0] - px * 1.2, head_c[1] - py * 1.2)],
           fill=PENIS_D, width=2)
    # 龟头
    gx, gy = head_c[0] + dx * 2.5, head_c[1] + dy * 2.5
    d.ellipse([gx - 4.2, gy - 3.6, gx + 4.2, gy + 3.6], fill=GLANS)
    d.arc([gx - 4.2, gy - 3.6, gx + 4.2, gy + 3.6], 90, 270, fill=PENIS_D)
    # 湿润高光点（沿摩擦面）
    for k in (0.25, 0.45, 0.65):
        cx, cy = ex + dx * L * k, ey + dy * L * k
        d.point((cx + px * half, cy + py * half), fill=WET)
        d.point((cx - px * half + 1, cy - py * half), fill=WET)
    # 入口唇瓣
    d.ellipse([ex - 5, ey - 6, ex + 3, ey + 1], fill=WALL)
    d.ellipse([ex - 5, ey - 1, ex + 3, ey + 6], fill=TISSUE)
    return img


if __name__ == "__main__":
    for f in range(8):
        frame(f, 24).save(f"assets/xsec-sink-{f}.png")
        frame(f, 20).save(f"assets/xsec-table-{f}.png")
    sheet = Image.new("RGBA", (66 * 4, 48 * 2), (24, 26, 34, 255))
    for f in range(4):
        sheet.alpha_composite(frame(f * 2, 24), (f * 66, 0))
        sheet.alpha_composite(frame(f * 2, 20), (f * 66, 48))
    sheet.resize((66 * 4 * 3, 48 * 2 * 3), Image.NEAREST).save(
        "opening-xsec-sheet.png")
    print("xsection frames written")
