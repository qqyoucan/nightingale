#!/usr/bin/env python3
# [护栏 Hao 2026-12-24] 人物帧大包已接入, 禁止旧生成器覆盖新素材。
# 确需回滚旧帧时用 assets-characters-v1/backup-old-assets/ 备份, 不要重跑本脚本;
# 实在要跑须显式 NIGHTINGALE_ALLOW_OLD_CHAR_GEN=1 并先备份 assets/。
import os as _os
if _os.environ.get("NIGHTINGALE_ALLOW_OLD_CHAR_GEN") != "1":
    raise SystemExit("已拦截: 旧人物生成器禁止覆盖人物帧大包素材 (见 docs/10_人物帧接入.md)")
"""《夜莺》主角 v5：特征明确版精灵（2x 分辨率 46x84，pixel_size 0.024）。
以旧 hero-*.png 剪影为形体基准重绘：面部/发型/外套结构/腰带/背包/武器可读，
蓝色围巾（逐帧摆动）+ 蓝色点缀 + 眼睛霓虹绿微光层。
另生成 hero2-riml / hero2-rimr 左右轮廓掩模（白色，运行时按真实光源方向/颜色/强度染色）。
"""
import math
from PIL import Image

W, H, OX = 46, 84, 6  # 旧剪影 19x42 放大2x=38x84，左留6px给围巾尾

# 调色（暗色长外套基调，特征靠明暗面区分，不再纯黑）
COAT_D = (26, 32, 44)      # 外套暗面
COAT_M = (38, 47, 64)      # 外套中间面
COAT_L = (56, 68, 90)      # 外套受光面（前襟/肩）
COAT_EDGE = (20, 25, 36)
INNER = (30, 52, 58)       # 内搭深青
SKIN = (168, 128, 102)
SKIN_D = (128, 94, 72)
HAIR = (24, 20, 22)
HAIR_L = (52, 44, 48)
SCARF = (38, 92, 205)      # 蓝围巾
SCARF_D = (24, 60, 140)
SCARF_L = (86, 140, 235)
BELT = (74, 52, 34)
BUCKLE = (150, 140, 110)
PACK = (52, 58, 50)
PACK_D = (36, 42, 36)
TROUSER = (34, 38, 50)
TROUSER_L = (50, 56, 72)
BOOT = (18, 18, 22)
SHEATH = (30, 30, 38)
WRAP = (30, 70, 160)       # 刀柄蓝缠绳
EYE = (90, 255, 170)       # 霓虹绿眼


def mask_of(frame):
    im = Image.open(f"assets/hero-{frame}.png").convert("RGBA")
    m = [[False] * W for _ in range(H)]
    for y in range(42):
        for x in range(19):
            if im.getpixel((x, y))[3] > 10:
                for dy in (0, 1):
                    for dx in (0, 1):
                        m[y * 2 + dy][OX + x * 2 + dx] = True
    return m


def head_box(m):
    # 头部：顶部 16 行内的包围盒
    xs = [x for y in range(16) for x in range(W) if m[y][x]]
    ys = [y for y in range(16) for x in range(W) if m[y][x]]
    return min(xs), min(ys), max(xs), max(ys)


def build(frame):
    m = mask_of(frame)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()
    hx0, hy0, hx1, hy1 = head_box(m)
    cx = (hx0 + hx1) / 2.0

    def row_span(y):
        xs = [x for x in range(W) if m[y][x]]
        return (min(xs), max(xs)) if xs else (None, None)

    for y in range(H):
        x0, x1 = row_span(y)
        if x0 is None:
            continue
        for x in range(x0, x1 + 1):
            if not m[y][x]:
                continue
            t = (x - x0) / max(1, x1 - x0)  # 行内横向位置 0左..1右
            if y <= hy1 + 1:  # 头部
                if y <= hy0 + 5 or x <= hx0 + 4:
                    c = HAIR_L if (y == hy0 + 2 and x > cx) else HAIR
                elif x >= hx1 - 5:  # 面部（朝右）
                    c = SKIN if x >= hx1 - 3 else SKIN_D
                    if y >= hy1 - 1:
                        c = SKIN_D  # 下颌阴影
                else:
                    c = HAIR
            elif y < 34:  # 躯干/外套上身
                if t < 0.30:
                    c = COAT_D
                elif t < 0.62:
                    c = COAT_M
                elif t < 0.80:
                    c = INNER if y < 30 else COAT_M  # 内搭 V 区
                else:
                    c = COAT_L  # 前襟受光
                if abs(x - (x0 + (x1 - x0) * 0.62)) < 1.0 and y > 20:
                    c = COAT_EDGE  # 门襟线
            elif y < 40:  # 腰带区
                c = BELT if y in (36, 37, 38) else COAT_M
                if y in (36, 37, 38) and abs(x - cx - 4) <= 2:
                    c = BUCKLE
            elif y < 66:  # 外套下摆
                c = COAT_D if t < 0.35 else (COAT_M if t < 0.78 else COAT_L)
                if (x - x0) % 9 == 0:
                    c = COAT_EDGE  # 褶皱线
            elif y < 79:  # 腿
                c = TROUSER_L if t > 0.45 else TROUSER
            else:  # 靴
                c = BOOT
                if y == H - 1:
                    c = (44, 44, 52)  # 鞋底线
            px[x, y] = c + (255,)

    # 背包：背部（左侧）矩形 + 盖 + 蓝色补丁 + 肩带
    bx0, by0, bx1, by1 = int(cx) - 13, 24, int(cx) - 6, 44
    for y in range(by0, by1):
        for x in range(bx0, bx1):
            if 0 <= x < W and m[y][x]:
                c = PACK_D if y > by1 - 5 else PACK
                if y == by0 + 3:
                    c = PACK_D
                px[x, y] = c + (255,)
    for y in range(34, 39):
        for x in range(bx0 + 2, bx0 + 5):
            if m[y][x]:
                px[x, y] = SCARF_D + (255,)  # 背包蓝补丁
    for i in range(10):  # 斜肩带
        x, y = int(cx) - 6 + i, 22 + i
        if m[y][x]:
            px[x, y] = BELT + (255,)

    # 手臂：肩→手斜线袖 + 蓝袖口 + 手
    ax0, ay0, ax1, ay1 = int(cx) + 3, 26, int(cx) + 9, 42
    for i in range(17):
        t = i / 16
        x, y = int(ax0 + (ax1 - ax0) * t), int(ay0 + (ay1 - ay0) * t)
        for dx in (-1, 0, 1):
            if 0 <= x + dx < W and m[y][x + dx]:
                c = SCARF if i >= 14 else (COAT_L if dx == 1 else COAT_M)
                px[x + dx, y] = c + (255,)
    for dy in (0, 1):
        for dx in (0, 1):
            if m[ay1 + 1 + dy][ax1 + dx]:
                px[ax1 + dx, ay1 + 1 + dy] = SKIN + (255,)

    # 武器：腰间太刀，刀柄蓝缠绳在前、鞘向后下斜
    wx, wy = int(cx) + 8, 38
    for i in range(5):  # 柄
        x, y = wx + i, wy - i // 2
        if 0 <= x < W:
            px[x, y] = WRAP + (255,)
            px[x, y + 1] = SCARF_D + (255,)
    px[wx - 1, wy] = BUCKLE + (255,)  # 镡
    for i in range(16):  # 鞘
        x, y = wx - 2 - i, wy + 1 + i // 3
        if 0 <= x < W and y < H:
            px[x, y] = SHEATH + (255,)
            if i % 5 == 4:
                px[x, y] = WRAP + (255,)  # 鞘上蓝绳结

    # 蓝围巾：颈部环绕两层 + 尾巴垂背后逐帧摆动（可超出剪影）
    ny = hy1 + 2
    for y in range(ny, ny + 5):
        x0, x1 = row_span(min(y, H - 1))
        if x0 is None:
            continue
        for x in range(x0 + 1, x1):
            if m[y][x]:
                c = SCARF_L if y == ny else (SCARF if y < ny + 3 else SCARF_D)
                if (x + frame) % 6 == 0:
                    c = SCARF_D  # 织纹
                px[x, y] = c + (255,)
    sway = math.sin(frame / 8.0 * math.tau)  # 走动摆动相位
    tail_x = hx0 + 1
    for i in range(17):
        y = ny + 4 + i
        off = int(round(math.sin(frame / 8.0 * math.tau + i * 0.32) * (1 + i * 0.14)))
        wdt = 5 if i < 13 else 4
        for dx in range(wdt):
            x = tail_x - 2 + off + dx
            if 0 <= x < W and y < H:
                c = SCARF if dx > 0 else SCARF_D
                if i >= 15 and dx % 2 == 0:
                    continue  # 流苏
                px[x, y] = c + (255,)
                m[y][x] = True
    # 前襟小垂片
    for i in range(7):
        y = ny + 5 + i
        x = int(cx) + 5 + int(round(sway * i * 0.2))
        for dx in (0, 1, 2):
            if m[y][x + dx]:
                px[x + dx, y] = (SCARF if dx else SCARF_D) + (255,)

    # 眼睛层（单独不打光精灵，霓虹绿微光）
    eye = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ep = eye.load()
    ex, ey = hx1 - 2, hy0 + 7
    ep[ex, ey] = EYE + (255,)
    ep[ex + 1, ey] = EYE + (200,)
    ep[ex, ey - 1] = EYE + (70,)   # 微光晕
    ep[ex, ey + 1] = EYE + (70,)
    ep[ex - 1, ey] = EYE + (50,)
    # 本体也点眼，避免层错位时无眼
    px[ex, ey] = EYE + (255,)

    # 左右轮廓掩模：剪影边缘像素按中心分左右，内侧一格半透
    riml = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rimr = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    final = [[px[x, y][3] > 10 for x in range(W)] for y in range(H)]
    for y in range(H):
        xs = [x for x in range(W) if final[y][x]]
        if not xs:
            continue
        for x in xs:
            edge_l = x == xs[0] or not final[y][x - 1]
            edge_r = x == xs[-1] or not final[y][x + 1]
            edge_t = y == 0 or not final[y - 1][x]
            if edge_l or (edge_t and x < cx):
                riml.load()[x, y] = (255, 255, 255, 255)
            if edge_r or (edge_t and x >= cx):
                rimr.load()[x, y] = (255, 255, 255, 255)
    return img, riml, rimr, eye


if __name__ == "__main__":
    for f in range(8):
        img, riml, rimr, eye = build(f)
        img.save(f"assets/hero2-{f}.png")
        riml.save(f"assets/hero2-riml-{f}.png")
        rimr.save(f"assets/hero2-rimr-{f}.png")
        eye.save(f"assets/hero2-eye-{f}.png")
    print("hero2 frames written")
