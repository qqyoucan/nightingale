#!/usr/bin/env python3
# [护栏 Hao 2026-12-24] 人物帧大包已接入, 禁止旧生成器覆盖新素材。
# 确需回滚旧帧时用 assets-characters-v1/backup-old-assets/ 备份, 不要重跑本脚本;
# 实在要跑须显式 NIGHTINGALE_ALLOW_OLD_CHAR_GEN=1 并先备份 assets/。
import os as _os
if _os.environ.get("NIGHTINGALE_ALLOW_OLD_CHAR_GEN") != "1":
    raise SystemExit("已拦截: 旧人物生成器禁止覆盖人物帧大包素材 (见 docs/10_人物帧接入.md)")
"""P1-4 动作帧：基于现行主角/映月帧改绘（同规格同比例，无骨骼线）。
hero-bandage/cook/eat/smoke/phone/search 各4帧 46x84；
hero-sleep 4帧 92x84（躺卧宽画布）；may-idle 4帧 92x168（BAR老板娘阿May，
映月B体型换发型发色/红上衣/围裙——专属形象仍缺，见README缺口）。"""
from PIL import Image, ImageDraw
import os
A = os.path.join(os.path.dirname(__file__), "assets")
def load(n): return Image.open(os.path.join(A, n + ".png")).convert("RGBA")
def save(im, n): im.save(os.path.join(A, n + ".png")); print(n, im.size)
SKIN=(196,150,118,255); COAT=(24,28,38,255); BLUE=(38,92,180,255)
WHITE=(232,230,222,255); DARK=(12,14,20,255)

base = load("hero2-0"); sit = load("hero-sitface-0"); kneel = load("hero-kneel-0")

# 包扎：白绷带斜缠肩胸逐帧增多，右手按压
for i in range(4):
    im = base.copy(); d = ImageDraw.Draw(im)
    for k in range(1 + i):
        y = 26 + k * 4
        d.line([(23, y), (33, y + 5)], fill=WHITE, width=3)
    d.ellipse([30, 30 + (i % 2) * 2, 36, 37 + (i % 2) * 2], fill=SKIN)  # 按压手
    d.line([(33, 34), (27, 44)], fill=COAT, width=5)
    save(im, f"hero-bandage-{i}")

# 烹饪：手臂前伸搅锅，蒸汽
for i in range(4):
    im = base.copy(); d = ImageDraw.Draw(im)
    hx = 36 + (2 if i % 2 else -1)
    d.line([(28, 36), (hx, 46)], fill=COAT, width=5)
    d.ellipse([hx-3, 44, hx+3, 50], fill=SKIN)
    d.line([(hx, 47), (hx+4, 54)], fill=(150,120,80,255), width=2)  # 勺
    d.ellipse([34, 54, 45, 60], fill=(70,74,82,255))  # 锅
    for s in range(3):
        sx = 37 + s * 3; sy = 50 - ((i * 2 + s * 3) % 7)
        d.point([(sx, sy), (sx+1, sy-2)], fill=(200,215,230,200))
    save(im, f"hero-cook-{i}")

# 进食：坐姿端碗，勺到嘴边循环
for i in range(4):
    im = sit.copy(); d = ImageDraw.Draw(im)
    d.ellipse([30, 48, 42, 55], fill=(210,205,195,255))  # 碗
    d.ellipse([32, 49, 40, 53], fill=(196,120,52,255))   # 面
    my = [46, 38, 30, 38][i]
    d.line([(28, 40), (38, my)], fill=COAT, width=5)
    d.ellipse([36, my-3, 41, my+2], fill=SKIN)
    save(im, f"hero-eat-{i}")

# 抽烟：靠栏，手到嘴边，烟头火光+烟缕
for i in range(4):
    im = base.copy(); d = ImageDraw.Draw(im)
    hy = [44, 36, 28, 36][i]
    d.line([(28, 38), (36, hy)], fill=COAT, width=5)
    d.ellipse([34, hy-3, 39, hy+2], fill=SKIN)
    d.line([(38, hy-1), (42, hy-2)], fill=WHITE, width=2)
    d.point([(42, hy-2), (43, hy-2)], fill=(255,120,40,255))
    for s in range(4):
        d.point([(43 + (s % 2), hy - 4 - s * 3 - (i % 2))], fill=(190,200,215,170))
    save(im, f"hero-smoke-{i}")

# 打电话：手机贴耳，另一手垂
for i in range(4):
    im = base.copy(); d = ImageDraw.Draw(im)
    d.line([(28, 38), (34, 26)], fill=COAT, width=5)
    d.ellipse([32, 23, 37, 29], fill=SKIN)
    d.rectangle([31, 16, 36, 26], fill=DARK)
    d.rectangle([32, 17, 35, 23], fill=(90,170,220,255))
    if i % 2: d.point([(38, 18), (40, 16)], fill=(120,220,255,220))
    save(im, f"hero-phone-{i}")

# 搜查：跪姿前探翻找
for i in range(4):
    im = kneel.copy(); px = im.load()
    for yy in range(im.height):
        for xx in range(im.width):
            r,g,b,a = px[xx,yy]
            if a and r > 110 and g < 70 and b < 70: px[xx,yy] = (24,28,38,a)
    d = ImageDraw.Draw(im)
    hx = 38 + (2 if i % 2 else 0)
    d.line([(30, 42), (hx, 56)], fill=COAT, width=5)
    d.ellipse([hx-3, 54, hx+3, 60], fill=SKIN)
    save(im, f"hero-search-{i}")

# 睡觉：92x84 躺卧，头西脚东，毯子起伏呼吸
for i in range(4):
    im = Image.new("RGBA", (92, 84), (0,0,0,0)); d = ImageDraw.Draw(im)
    bob = 1 if i in (1, 2) else 0
    d.ellipse([6, 48, 26, 70], fill=SKIN)                 # 头
    d.pieslice([6, 48, 26, 68], 90, 300, fill=(18,16,22,255))  # 发
    d.line([(20, 62), (30, 64)], fill=BLUE, width=4)      # 围巾垂床边
    d.rounded_rectangle([22, 52-bob, 88, 76], 7, fill=(44,58,78,255))  # 毯
    d.rounded_rectangle([22, 56-bob, 52, 66-bob], 5, fill=(58,74,96,255))
    d.line([(30, 70), (84, 70)], fill=(34,44,60,255), width=3)
    d.ellipse([80, 66, 88, 72], fill=SKIN)                # 脚
    save(im, f"hero-sleep-{i}")

# 阿May：映月B帧换红棕发/酒红上衣/围裙（专属形象缺口，临时区分）
for i in range(4):
    im = load(f"woman-idle-{i}").copy(); px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0: continue
            if r < 60 and g < 60 and b < 80 and y < 95:      # 黑长直->红棕
                px[x, y] = (96 + r // 2, 38 + g // 3, 30, a)
            elif b > r + 25 and y > 35 and y < 105:          # 青上衣->酒红
                px[x, y] = (128, 34, 44, a)
    d = ImageDraw.Draw(im)
    d.rectangle([34, 92, 60, 128], fill=(30,30,38,255))  # 黑裙
    d.rectangle([38, 78, 56, 112], fill=(216,210,198,255))  # 围裙
    d.line([(38, 78), (56, 78)], fill=(180,172,158,255), width=2)
    save(im, f"may-idle-{i}")
print("P14 FRAMES DONE")
