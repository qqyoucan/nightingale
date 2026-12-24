#!/usr/bin/env python3
"""《夜莺》2.5D 样板像素贴图生成：立面/沥青( albedo+normal+rough )/招牌/篷布/道具。
全部程序绘制低分辨率像素贴图，确定性种子。"""
import math, os, random
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "assets")
os.makedirs(OUT, exist_ok=True)
rng = random.Random(20261223)
CJK = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"

def save(img, name):
    img.save(os.path.join(OUT, name + ".png"))
    print(name, img.size)

def jitter(c, amt):
    return tuple(max(0, min(255, int(v + rng.uniform(-amt, amt)))) for v in c)

def noise_fill(img, base, amt=10, block=2):
    d = ImageDraw.Draw(img)
    w, h = img.size
    for y in range(0, h, block):
        for x in range(0, w, block):
            d.rectangle([x, y, x + block - 1, y + block - 1], fill=jitter(base, amt))
    return d

def grime(d, w, h, n=40, dark=(10, 12, 16)):
    for _ in range(n):
        x = rng.randrange(w); y0 = rng.randrange(h // 2); ln = rng.randrange(15, h // 2)
        wd = rng.randrange(1, 4)
        for y in range(y0, min(h, y0 + ln)):
            a = 1.0 - (y - y0) / max(1, ln)
            if rng.random() < a:
                d.rectangle([x, y, x + wd, y], fill=dark)

def height_to_normal(height, strength=2.0):
    w, h = height.size
    px = height.load()
    out = Image.new("RGB", (w, h))
    op = out.load()
    for y in range(h):
        for x in range(w):
            dx = (px[(x + 1) % w, y][0] - px[(x - 1) % w, y][0]) / 255.0 * strength
            dy = (px[x, (y + 1) % h][0] - px[x, (y - 1) % h][0]) / 255.0 * strength
            inv = 1.0 / math.sqrt(dx * dx + dy * dy + 1.0)
            op[x, y] = (int((-dx * inv * 0.5 + 0.5) * 255),
                        int((dy * inv * 0.5 + 0.5) * 255),
                        int((inv * 0.5 + 0.5) * 255))
    return out

# ---------------- 建筑立面 ----------------
def facade(name, w, h, base, trim, cols, rows, lit_ratio, lit_colors,
           shopfront=True, panel=False):
    alb = Image.new("RGB", (w, h)); emi = Image.new("RGB", (w, h), (0, 0, 0))
    hgt = Image.new("RGB", (w, h), (128, 128, 128))
    d = noise_fill(alb, base, 9)
    de, dh = ImageDraw.Draw(emi), ImageDraw.Draw(hgt)
    # 砖缝/板缝
    step = 16 if panel else 8
    for y in range(0, h, step):
        d.line([0, y, w, y], fill=jitter(tuple(int(v * 0.72) for v in base), 5))
        dh.line([0, y, w, y], fill=(100, 100, 100))
    if panel:
        for x in range(0, w, 32):
            d.line([x, 0, x, h], fill=jitter(tuple(int(v * 0.72) for v in base), 5))
            dh.line([x, 0, x, h], fill=(100, 100, 100))
    shop_h = int(h * 0.22) if shopfront else 0
    top = 14
    cell_w = w / cols; cell_h = (h - shop_h - top) / rows
    for r in range(rows):
        for c in range(cols):
            x0 = int(c * cell_w + cell_w * 0.22); x1 = int((c + 1) * cell_w - cell_w * 0.22)
            y0 = int(top + r * cell_h + cell_h * 0.18); y1 = int(top + (r + 1) * cell_h - cell_h * 0.22)
            d.rectangle([x0 - 2, y0 - 2, x1 + 2, y1 + 2], fill=jitter(trim, 6))
            dh.rectangle([x0 - 2, y0 - 2, x1 + 2, y1 + 2], fill=(150, 150, 150))
            dh.rectangle([x0, y0, x1, y1], fill=(70, 70, 70))
            if rng.random() < lit_ratio:
                col = rng.choice(lit_colors)
                # 室内纵深：上暗下亮渐变 + 侧墙阴影，非纯色自发光
                for yy in range(y0, y1 + 1):
                    f = 0.34 + 0.5 * (yy - y0) / max(1, y1 - y0)
                    de.line([x0, yy, x1, yy], fill=tuple(int(v * f) for v in col))
                    d.line([x0, yy, x1, yy], fill=tuple(int(v * f * 0.55) for v in col))
                de.rectangle([x0, y0, x0 + 3, y1], fill=tuple(int(v * 0.22) for v in col))
                de.rectangle([x1 - 2, y0, x1, y1], fill=tuple(int(v * 0.3) for v in col))
                # 窗帘/人影剪影
                if rng.random() < 0.75:
                    cx = rng.randrange(x0, max(x0 + 1, x1 - 4))
                    de.rectangle([cx, y0, cx + rng.randrange(2, 6), y1], fill=(18, 12, 9))
                    d.rectangle([cx, y0, cx + 3, y1], fill=(22, 16, 12))
                if rng.random() < 0.5:  # 室内家具横影
                    fy = rng.randrange((y0 + y1) // 2, y1 - 2)
                    de.rectangle([x0 + 2, fy, x1 - 2, fy + 2], fill=(26, 18, 12))
            else:
                d.rectangle([x0, y0, x1, y1], fill=jitter((16, 22, 30), 6))
                if rng.random() < 0.3:  # 玻璃反光斜纹
                    d.line([x0 + 2, y1 - 2, x1 - 3, y0 + 2], fill=(52, 68, 84))
            d.line([(x0 + x1) // 2, y0, (x0 + x1) // 2, y1], fill=jitter(trim, 6))
            d.line([x0, (y0 + y1) // 2, x1, (y0 + y1) // 2], fill=jitter(trim, 6))
            de.line([(x0 + x1) // 2, y0, (x0 + x1) // 2, y1], fill=(12, 10, 10))
            de.line([x0, (y0 + y1) // 2, x1, (y0 + y1) // 2], fill=(12, 10, 10))
            de.rectangle([x0 - 2, y0 - 2, x1 + 2, y0 - 1], fill=(8, 8, 8))  # 窗框上沿压暗
    if shopfront:
        y0 = h - shop_h
        d.rectangle([0, y0 - 4, w, y0], fill=jitter(trim, 5))
        dh.rectangle([0, y0 - 4, w, y0], fill=(160, 160, 160))
        # 店面玻璃 + 门
        n = max(2, cols - 1)
        for i in range(n):
            x0 = int(i * w / n + 6); x1 = int((i + 1) * w / n - 6)
            warm = rng.random() < 0.75
            col = (255, 176, 96) if warm else (120, 220, 230)
            # 店面玻璃内部分层：顶部暗带/中部货架区/底部柜台影
            for yy in range(y0 + 8, h - 3):
                f = 0.16 + 0.34 * (yy - y0 - 8) / max(1, h - y0 - 12)
                de.line([x0, yy, x1, yy], fill=tuple(int(v * f) for v in col))
                d.line([x0, yy, x1, yy], fill=tuple(int(v * f * 0.7) for v in col))
            de.rectangle([x0, h - 14, x1, h - 4], fill=(24, 16, 12))  # 柜台剪影
            for _ in range(22):  # 货架剪影
                sx = rng.randrange(x0 + 2, max(x0 + 3, x1 - 6)); sy = rng.randrange(y0 + 14, h - 10)
                de.rectangle([sx, sy, sx + rng.randrange(2, 6), sy + rng.randrange(3, 9)], fill=(30, 20, 14))
            dh.rectangle([x0, y0 + 8, x1, h - 4], fill=(80, 80, 80))
    grime(d, w, h, 46)
    # 海报
    for _ in range(5):
        x = rng.randrange(4, w - 20); y = rng.randrange(h - shop_h - 30, h - shop_h - 4) if shopfront else rng.randrange(h - 40, h - 16)
        col = rng.choice([(150, 60, 50), (60, 110, 130), (160, 140, 80), (90, 80, 120)])
        d.rectangle([x, y, x + rng.randrange(8, 16), y + rng.randrange(12, 22)], fill=jitter(col, 14))
    save(alb, name + "_alb"); save(emi, name + "_emi")
    save(height_to_normal(hgt, 1.6), name + "_nrm")

facade("facade_a", 256, 320, (84, 72, 66), (50, 44, 42), 6, 7, 0.34,
       [(255, 180, 100), (255, 200, 130), (150, 220, 230)])
facade("facade_b", 256, 288, (68, 76, 86), (40, 46, 54), 5, 6, 0.40,
       [(255, 170, 90), (140, 230, 240), (255, 210, 150)])
facade("facade_c", 288, 256, (76, 68, 60), (44, 40, 38), 7, 5, 0.28,
       [(170, 230, 235), (255, 190, 110)], panel=True)

# 通用墙面（建筑侧面/屋顶）
wall = Image.new("RGB", (128, 128)); dw = noise_fill(wall, (52, 50, 52), 9)
for y in range(0, 128, 8):
    dw.line([0, y, 128, y], fill=(38, 37, 39))
grime(dw, 128, 128, 26)
save(wall, "wall_alb")

# ---------------- 湿沥青 ----------------
S = 256
alb = Image.new("RGB", (S, S)); d = noise_fill(alb, (46, 52, 62), 9, block=2)
hgt = Image.new("RGB", (S, S), (128, 128, 128)); dh = ImageDraw.Draw(hgt)
rough = Image.new("RGB", (S, S), (104, 104, 104)); dr = ImageDraw.Draw(rough)
for _ in range(2600):  # 石子颗粒
    x, y = rng.randrange(S), rng.randrange(S)
    v = rng.randrange(70, 190)
    dh.point((x, y), fill=(v, v, v))
    if rng.random() < 0.5:
        d.point((x, y), fill=jitter((58, 64, 74), 16))
for _ in range(7):  # 裂缝
    x, y = rng.randrange(S), rng.randrange(S)
    for _ in range(rng.randrange(14, 40)):
        x = (x + rng.choice([-2, -1, 0, 1, 2])) % S; y = (y + rng.choice([0, 1, 1, 2])) % S
        d.point((x, y), fill=(14, 16, 20)); dh.point((x, y), fill=(60, 60, 60))
# 积水洼：低粗糙度 + 略深色 + 平滑高度
for _ in range(15):
    cx, cy = rng.randrange(S), rng.randrange(S)
    rx, ry = rng.randrange(34, 78), rng.randrange(16, 38)
    for yy in range(cy - ry, cy + ry):
        for xx in range(cx - rx, cx + rx):
            q = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2
            if q < 1.0 and rng.random() > q * 0.55:
                px, py = xx % S, yy % S
                dr.point((px, py), fill=(16, 16, 16))
                dh.point((px, py), fill=(126, 126, 126))
                if rng.random() < 0.7:
                    d.point((px, py), fill=jitter((32, 40, 52), 6))
# 磨损车道线
for x in range(0, S, 4):
    if rng.random() < 0.72:
        for yy in range(122, 128):
            d.point((x, yy), fill=jitter((150, 148, 128), 22))
save(alb, "asphalt_alb"); save(rough, "asphalt_rough")
save(height_to_normal(hgt, 2.4), "asphalt_nrm")

# ---------------- 招牌 ----------------
def sign(name, text, fg, bg=(12, 10, 14), vertical=False, w=64, h=192, size=34):
    img = Image.new("RGB", (w, h), bg); d = ImageDraw.Draw(img)
    d.rectangle([1, 1, w - 2, h - 2], outline=tuple(int(v * 0.7) for v in fg), width=2)
    font = ImageFont.truetype(CJK, size)
    if vertical:
        step = h / max(1, len(text))
        for i, ch in enumerate(text):
            bbox = d.textbbox((0, 0), ch, font=font)
            tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
            d.text(((w - tw) / 2 - bbox[0], i * step + (step - th) / 2 - bbox[1]), ch, font=font, fill=fg)
    else:
        bbox = d.textbbox((0, 0), text, font=font)
        tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
        d.text(((w - tw) / 2 - bbox[0], (h - th) / 2 - bbox[1]), text, font=font, fill=fg)
    save(img, name)

sign("sign_hotel", "夜莺旅馆", (255, 92, 150), vertical=True)
sign("sign_bar", "酒馆", (255, 166, 66), vertical=True, h=128)
sign("sign_noodle", "面馆", (255, 196, 110), vertical=False, w=128, h=48, size=32)
sign("sign_elec", "电子", (110, 235, 245), vertical=False, w=128, h=48, size=32)
sign("sign_repair", "修理", (150, 255, 170), vertical=True, h=128)
# 诊所十字
img = Image.new("RGB", (64, 64), (10, 16, 18)); d = ImageDraw.Draw(img)
d.rectangle([1, 1, 62, 62], outline=(60, 200, 210), width=2)
d.rectangle([26, 12, 38, 52], fill=(120, 240, 250))
d.rectangle([12, 26, 52, 38], fill=(120, 240, 250))
save(img, "sign_clinic")

# ---------------- 篷布 / 货箱 / 卷帘门 ----------------
def canopy(name, c1, c2):
    img = Image.new("RGB", (128, 64)); d = ImageDraw.Draw(img)
    for x in range(128):
        col = c1 if (x // 16) % 2 == 0 else c2
        for y in range(64):
            d.point((x, y), fill=jitter(col, 8))
    grime(d, 128, 64, 14)
    save(img, name)
canopy("canopy_food", (146, 64, 44), (196, 168, 128))
canopy("canopy_elec", (34, 92, 104), (120, 150, 152))

img = Image.new("RGB", (64, 64)); d = noise_fill(img, (104, 82, 54), 10)
d.rectangle([0, 0, 63, 63], outline=(64, 48, 30), width=3)
d.line([0, 0, 63, 63], fill=(70, 54, 34), width=3); d.line([63, 0, 0, 63], fill=(70, 54, 34), width=3)
save(img, "crate")

img = Image.new("RGB", (96, 96)); d = noise_fill(img, (84, 92, 100), 7)
for y in range(0, 96, 6):
    d.line([0, y, 96, y], fill=(52, 58, 66)); d.line([0, y + 3, 96, y + 3], fill=(112, 120, 130))
grime(d, 96, 96, 20)
save(img, "shutter")

# 远景塔楼窗点
img = Image.new("RGB", (128, 256), (14, 18, 26)); d = ImageDraw.Draw(img)
for _ in range(240):
    x, y = rng.randrange(4, 122), rng.randrange(6, 248)
    col = rng.choice([(255, 190, 110), (150, 220, 235), (255, 220, 170)])
    d.rectangle([x, y, x + 2, y + 3], fill=tuple(int(v * rng.uniform(0.35, 0.9)) for v in col))
save(img, "skyline")

# 接触阴影 / 蒸汽 / 光晕 / 雨丝
img = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
for y in range(32):
    for x in range(64):
        q = ((x - 32) / 30) ** 2 + ((y - 16) / 14) ** 2
        if q < 1:
            img.putpixel((x, y), (0, 0, 0, int(210 * (1 - q) ** 1.5)))
save(img, "blob")

img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
for y in range(48):
    for x in range(48):
        q = ((x - 24) / 22) ** 2 + ((y - 24) / 22) ** 2
        if q < 1:
            img.putpixel((x, y), (210, 220, 230, int(90 * (1 - q) ** 2)))
save(img, "puff")

img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
for y in range(32):
    for x in range(32):
        q = ((x - 16) / 15) ** 2 + ((y - 16) / 15) ** 2
        if q < 1:
            img.putpixel((x, y), (255, 255, 255, int(255 * (1 - q) ** 2.5)))
save(img, "glowdot")

img = Image.new("RGBA", (4, 24), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
d.line([2, 0, 1, 23], fill=(170, 200, 225, 150), width=1)
save(img, "rain")
print("done")
