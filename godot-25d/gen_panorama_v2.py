#!/usr/bin/env python3
"""V2 全街坐标长图：2.5°锁定机位 x=-35..35 步距5m 共15机位同 t=7.5，
--pano 隐藏主角/前景/标签，中心条拼接+8px接缝渐变+坐标刻度。"""
import os, subprocess, sys
from PIL import Image, ImageDraw, ImageFont
ROOT = os.path.dirname(os.path.abspath(__file__))
GODOT = os.path.expanduser("~/workspace/tools/godot/Godot_v4.8-stable_linux.x86_64")
xs = list(range(-35, 36, 5))
if "--skip-shots" not in sys.argv:
    for x in xs:
        name = f"pano_v2_{x:+03d}"
        subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 1600x900x24", GODOT,
                        "--path", ROOT, "--", f"--shot={name}", f"--hero={x}",
                        "--t=7.5", "--pano"], check=True,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        print("shot", x)
imgs = [Image.open(os.path.join(ROOT, f"pano_v2_{x:+03d}.png")).convert("RGB") for x in xs]
# 每机位取中心条：5m 对应像素宽由全景标定（旧长图 4156 宽含两端半幅）
# 视图宽约25m/768px -> 5m≈154px；放大2倍拼接
strip = 154
scale = 2
H = imgs[0].height * scale
W = strip * scale * len(xs) + strip * scale  # 两端各补半条
canvas = Image.new("RGB", (W, H + 64), (8, 12, 18))
for i, im in enumerate(imgs):
    big = im.resize((im.width * scale, H), Image.NEAREST)
    cx = big.width // 2
    half = strip * scale // 2
    # 首尾机位多取半条补齐街端
    left = cx - half - (half if i == 0 else 0)
    right = cx + half + (half if i == len(xs) - 1 else 0)
    piece = big.crop((left, 0, right, H))
    px = i * strip * scale
    if i == 0:
        canvas.paste(piece, (0, 0))
    else:
        # 8px 接缝渐变
        base = canvas.crop((px, 0, px + piece.width, H))
        mask = Image.new("L", (piece.width, H), 255)
        md = ImageDraw.Draw(mask)
        for k in range(8):
            md.line([(k, 0), (k, H)], fill=int(255 * k / 8))
        canvas.paste(Image.composite(piece, base, mask), (px, 0))
d = ImageDraw.Draw(canvas)
font = ImageFont.truetype("/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc", 30)
for gx in range(-30, 31, 10):
    # x=-35 机位中心在 strip*scale 处，5m=strip*scale px
    px = strip * scale + (gx + 35) / 5.0 * strip * scale
    d.line([(px, H + 6), (px, H + 26)], fill=(240, 200, 130), width=3)
    d.text((px, H + 30), f"x={gx}", font=font, fill=(240, 200, 130), anchor="ma")
canvas.save(os.path.join(ROOT, "street-v2-panorama.png"))
print("street-v2-panorama.png", canvas.size)
