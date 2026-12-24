#!/usr/bin/env python3
"""16:35 前景/地面重做：湿沥青贴图重生成（根除雪花噪点）+ 去重招牌。
旧版根因：noise_fill 2px 块随机 + 2600 石子单点 + 积水掩模逐像素随机边缘
+ 单点高度法线，UV 0.14（贴图 7.1m 一平铺）最近邻采样 => 电视雪花。
新版：大尺度低频色块（明确尺度）+ 平滑积水椭圆（软边）+ 少量接缝/裂缝，
细微纹理只留在积水与反光区。程序生成，带结构信息，非噪点覆盖。
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

rng = random.Random(20261224)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "assets")
S = 256

def lowfreq(cells, lo, hi):
    g = Image.new("L", (cells, cells))
    g.putdata([rng.randrange(lo, hi) for _ in range(cells * cells)])
    return g.resize((S, S), Image.BICUBIC).filter(ImageFilter.GaussianBlur(6))

# 大尺度明暗斑块（约 1.5–3m 尺度）+ 中尺度补丁色差
patch = lowfreq(6, 0, 255)
patch2 = lowfreq(12, 0, 255)
alb = Image.new("RGB", (S, S))
rough = Image.new("RGB", (S, S))
hgt = Image.new("L", (S, S), 128)
pa, p2 = patch.load(), patch2.load()
aa, ra, ha = alb.load(), rough.load(), hgt.load()

# 积水洼：平滑椭圆，软边（确定性距离场，无逐像素随机）
puddles = []
for _ in range(7):
    puddles.append((rng.randrange(S), rng.randrange(S),
                    rng.randrange(26, 58), rng.randrange(13, 30)))

def puddle_q(x, y):
    best = 9.9
    for cx, cy, rx, ry in puddles:
        for ox in (-S, 0, S):
            for oy in (-S, 0, S):
                q = ((x - cx + ox) / rx) ** 2 + ((y - cy + oy) / ry) ** 2
                best = min(best, q)
    return best

for y in range(S):
    for x in range(S):
        v = (pa[x, y] - 128) / 128.0          # -1..1 大斑块
        v2 = (p2[x, y] - 128) / 128.0
        base = [58 + v * 8 + v2 * 3, 64 + v * 9 + v2 * 3, 76 + v * 10 + v2 * 4]
        q = puddle_q(x, y)
        pmask = max(0.0, min(1.0, (1.06 - q) / 0.35))  # 软边 0..1
        # 积水区略深、偏冷；非积水区保持连续沥青
        col = [base[0] * (1 - pmask * 0.17), base[1] * (1 - pmask * 0.15),
               base[2] * (1 - pmask * 0.16) + pmask * 6]
        aa[x, y] = tuple(int(max(0, min(255, c))) for c in col)
        r = 118 - pmask * 102 + v2 * 7        # 积水粗糙度 ~16，沥青 ~118
        ra[x, y] = (int(r),) * 3
        ha[x, y] = int(128 + v * 7 + v2 * 3 - pmask * 4)

d = ImageDraw.Draw(alb)
dh = ImageDraw.Draw(hgt)
# 伸缩缝：明确尺度的直缝（每平铺 2 条，约 3.5m 间距），宽 3px
for sx in (64, 192):
    d.line([sx, 0, sx, S], fill=(30, 34, 42), width=3)
    dh.line([sx, 0, sx, S], fill=104, width=3)
for sy in (128,):
    d.line([0, sy, S, sy], fill=(32, 36, 44), width=2)
    dh.line([0, sy, S, sy], fill=110, width=2)
# 裂缝：少量折线，宽 2px，连贯走向（非散点）
for _ in range(5):
    x, y = rng.randrange(S), rng.randrange(S)
    pts = [(x, y)]
    for _ in range(rng.randrange(4, 7)):
        x += rng.randrange(-34, 35); y += rng.randrange(8, 30)
        pts.append((x % S, y % S))
    d.line(pts, fill=(28, 31, 38), width=2)
    dh.line(pts, fill=108, width=2)
# 磨损车道线：大段虚线，边缘整齐磨损（整段缺失，非逐点）
for x0 in range(0, S, 64):
    if rng.random() < 0.8:
        d.rectangle([x0 + 4, 236, x0 + 40, 243], fill=(128, 124, 104))
# 补丁修补块：矩形色差 + 边缘压暗
for _ in range(3):
    x, y = rng.randrange(0, 180), rng.randrange(0, 180)
    w, h = rng.randrange(40, 76), rng.randrange(30, 60)
    d.rectangle([x, y, x + w, y + h], fill=(44, 49, 60))
    d.rectangle([x, y, x + w, y + h], outline=(30, 34, 42), width=2)

def height_to_normal(img, strength):
    px = img.load()
    out = Image.new("RGB", (S, S))
    op = out.load()
    for y in range(S):
        for x in range(S):
            dx = (px[(x + 1) % S, y] - px[(x - 1) % S, y]) / 255.0 * strength
            dy = (px[x, (y + 1) % S] - px[x, (y - 1) % S]) / 255.0 * strength
            inv = 1.0 / math.sqrt(dx * dx + dy * dy + 1.0)
            op[x, y] = (int((-dx * inv * 0.5 + 0.5) * 255),
                        int((-dy * inv * 0.5 + 0.5) * 255),
                        int(inv * 255))
    return out

alb.save(os.path.join(OUT, "asphalt_alb.png"))
rough.save(os.path.join(OUT, "asphalt_rough.png"))
height_to_normal(hgt.filter(ImageFilter.GaussianBlur(2)), 1.1).save(
    os.path.join(OUT, "asphalt_nrm.png"))

# 去重招牌：旅馆相邻电子摊改「手機維修」（繁体），与標杆電子維修区分
CJK = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
img = Image.new("RGB", (192, 64), (10, 16, 22))
dr = ImageDraw.Draw(img)
dr.rectangle([2, 2, 189, 61], outline=(70, 200, 220), width=3)
font = ImageFont.truetype(CJK, 36)
txt = "手機維修"
bb = dr.textbbox((0, 0), txt, font=font)
dr.text(((192 - (bb[2] - bb[0])) / 2 - bb[0], (64 - (bb[3] - bb[1])) / 2 - bb[1]),
        txt, font=font, fill=(150, 235, 255))
img.save(os.path.join(OUT, "sign_phone.png"))
print("asphalt + sign_phone regenerated")
