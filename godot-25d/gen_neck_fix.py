#!/usr/bin/env python3
"""裸体去围巾后补脖颈：hero-nude/dress/table 全24帧逐帧。
小帧(46x84)头与躯干间原有3-4px空档（围巾遮挡处），补颈柱+喉结+
锁骨线+斜方肌肩颈斜坡；table帧(120x168)加宽颈前缘/喉结/锁骨。"""
from PIL import Image, ImageDraw
import os
A = os.path.join(os.path.dirname(__file__), "assets")
SKIN = (178, 132, 96, 255); SKIN_L = (205, 160, 120, 255)
SKIN_D = (140, 100, 70, 255); LINE = (105, 72, 48, 255)
TSKIN = (212, 164, 124, 255); TSKIN_D = (172, 124, 88, 255)
TLINE = (138, 96, 64, 255)

def small_neck(im, x0=23, x1=30, y0=19, y1=25):
    d = ImageDraw.Draw(im)
    # 斜方肌：后颈斜坡连到肩（x0-4, y1+1）
    d.polygon([(x0, y0), (x1, y0), (x1, y1), (x0 - 4, y1 + 1)], fill=SKIN)
    d.polygon([(x0, y0), (x0 + 2, y0), (x0, y1), (x0 - 4, y1 + 1)], fill=SKIN_D)
    # 颈前高光 + 喉结凸起（前缘 x1+1）
    d.line([(x1 - 1, y0 + 1), (x1 - 1, y1 - 1)], fill=SKIN_L, width=1)
    d.rectangle([x1, y0 + 2, x1 + 1, y0 + 3], fill=SKIN_L)
    d.point([(x1 + 1, y0 + 4)], fill=SKIN_D)
    # 锁骨：暗线+上方高光，从颈根斜向肩
    d.line([(x0 + 2, y1), (x1, y1 - 1)], fill=LINE, width=1)
    d.line([(x0 + 2, y1 - 1), (x1 - 1, y1 - 2)], fill=SKIN_L, width=1)
    return im

for i in range(8):
    p = os.path.join(A, f"hero-nude-{i}.png")
    small_neck(Image.open(p).convert("RGBA")).save(p)
    print("nude", i)
# dress: 0/1 头前倾右移，2/3/6/7 同 nude 位，4/5 颈已连只补锁骨喉结
specs = {0: (27, 34, 26, 31), 1: (27, 34, 24, 29), 2: (23, 30, 19, 25),
         3: (23, 30, 19, 25), 6: (23, 30, 19, 25), 7: (23, 30, 19, 25)}
for i, (x0, x1, y0, y1) in specs.items():
    p = os.path.join(A, f"hero-dress-{i}.png")
    small_neck(Image.open(p).convert("RGBA"), x0, x1, y0, y1).save(p)
    print("dress", i)
for i in (4, 5):
    p = os.path.join(A, f"hero-dress-{i}.png")
    im = Image.open(p).convert("RGBA"); d = ImageDraw.Draw(im)
    d.rectangle([27, 21, 28, 22], fill=SKIN_L)          # 喉结
    d.line([(21, 25), (28, 24)], fill=LINE, width=1)    # 锁骨
    d.line([(21, 24), (27, 23)], fill=SKIN_L, width=1)
    im.save(p); print("dress-clav", i)

for i in range(8):
    p = os.path.join(A, f"hero-table-{i}.png")
    im = Image.open(p).convert("RGBA"); d = ImageDraw.Draw(im)
    dx = [0, -1, -1, -1, 0, 2, 3, 2][i]  # 逐帧头位微差
    # 颈前缘加宽（朝左为正面）+ 喉结
    d.polygon([(58 + dx, 32), (66 + dx, 32), (64 + dx, 50), (56 + dx, 50)],
              fill=TSKIN)
    d.polygon([(56 + dx, 36), (53 + dx, 39), (56 + dx, 42)], fill=TSKIN)
    d.line([(57 + dx, 34), (56 + dx, 48)], fill=(226, 182, 140, 255), width=2)
    # 斜方肌后颈斜坡连肩
    d.polygon([(66 + dx, 34), (84 + dx, 52), (70 + dx, 54), (62 + dx, 44)],
              fill=TSKIN_D)
    # 锁骨线：颈根斜向肩头，暗线+高光
    d.line([(58 + dx, 50), (78 + dx, 56)], fill=TLINE, width=2)
    d.line([(58 + dx, 47), (76 + dx, 53)], fill=(226, 182, 140, 255), width=2)
    im.save(p); print("table", i)
print("NECK FIX DONE 24 frames")
