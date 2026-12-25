#!/usr/bin/env python3
"""湿润血迹贴图: 暗红半透明浸染+重力流淌细痕+羽化边缘, 不结块(Hao判凝块假)。
blood-splash=衣物浸染(上浓下淌), blood-pool=地面血泊(不规则羽化+湿润高光 rim)。"""
import math, random
from PIL import Image, ImageFilter

random.seed(20261225)

def splash(path="assets/blood-splash.png", S=160):
    # alpha 场: 多个高斯浸染斑(上部) + 向下收窄的流淌细痕 + 细小飞溅点
    a = [[0.0]*S for _ in range(S)]
    def blob(cx, cy, rx, ry, amp):
        for y in range(S):
            for x in range(S):
                d = ((x-cx)/rx)**2 + ((y-cy)/ry)**2
                if d < 4.0:
                    a[y][x] += amp*math.exp(-d*1.6)
    # 主浸染区偏上(伤口), 大小不一叠出不规则边缘
    for cx, cy, r, amp in [(80,52,34,0.95),(58,66,22,0.7),(102,64,20,0.65),
                           (72,38,18,0.6),(92,44,15,0.55),(66,84,16,0.5),(96,86,13,0.45)]:
        blob(cx, cy, r, r*0.82, amp)
    # 流淌细痕: 从浸染区下缘向下, 宽度渐窄、末端圆珠, 轻微摆动
    for x0, length, w in [(62,72,3.2),(78,92,4.0),(94,64,2.6),(86,80,2.2),(70,52,2.0)]:
        for i in range(length):
            t = i/length
            cx = x0 + math.sin(t*5.0+x0)*2.0
            cy = 78 + i
            ww = w*(1.0-t*0.55)
            amp = 0.75*(1.0-t*0.45)
            blob(cx, cy, ww, ww*1.7, amp*0.16)
        blob(x0+math.sin(5.0+x0)*2.0, 78+length, w*0.95, w*1.25, 0.55)  # 末端液珠
    # 飞溅细点(大小不一, 稀疏)
    for _ in range(46):
        ang = random.uniform(0, 6.283); dist = random.uniform(30, 68)
        blob(80+math.cos(ang)*dist, 58+math.sin(ang)*dist*0.8,
             random.uniform(0.8, 2.6), random.uniform(0.8, 2.2), random.uniform(0.35, 0.8))
    img = Image.new("RGBA", (S, S))
    px = img.load()
    for y in range(S):
        for x in range(S):
            v = min(1.0, a[y][x])
            if v <= 0.015:
                px[x, y] = (0, 0, 0, 0); continue
            # 羽化: alpha 平滑曲线; 浓处暗沉近黑红, 薄处透出衣物底色的亮红
            alpha = int(235*(v**0.72))
            r = int(78 + 62*(1-v)); g = int(5 + 8*(1-v)); b = int(8 + 9*(1-v))
            px[x, y] = (r, g, b, alpha)
    img = img.filter(ImageFilter.GaussianBlur(0.7))
    img.save(path); print(path, img.size)

def pool(path="assets/blood-pool.png", W=256, H=128):
    # 不规则血泊: 噪声扰动半径 + 羽化 + 中心深暗 + 上缘湿润高光
    a = [[0.0]*W for _ in range(H)]
    lobes = [(128,64,86,40,1.0),(74,70,44,24,0.8),(182,58,48,26,0.85),
             (108,48,40,20,0.7),(158,82,42,20,0.75),(52,60,22,13,0.55),(206,72,24,13,0.5)]
    for y in range(H):
        for x in range(W):
            v = 0.0
            for cx, cy, rx, ry, amp in lobes:
                d = ((x-cx)/rx)**2 + ((y-cy)/ry)**2
                if d < 3.0:
                    v += amp*math.exp(-d*1.35)
            # 边缘细碎飞溅
            a[y][x] = v
    for _ in range(60):
        ang = random.uniform(0, 6.283); dist = random.uniform(0.85, 1.25)
        cx = 128+math.cos(ang)*104*dist; cy = 64+math.sin(ang)*50*dist
        r = random.uniform(1.0, 3.4)
        for y in range(max(0,int(cy-6)), min(H,int(cy+7))):
            for x in range(max(0,int(cx-6)), min(W,int(cx+7))):
                d = ((x-cx)/r)**2 + ((y-cy)/(r*0.6))**2
                if d < 3.0:
                    a[y][x] += 0.7*math.exp(-d*1.5)
    img = Image.new("RGBA", (W, H)); px = img.load()
    for y in range(H):
        for x in range(W):
            v = min(1.0, a[y][x])
            if v <= 0.02:
                px[x, y] = (0, 0, 0, 0); continue
            alpha = int(228*(v**0.8))
            r = int(40 + 58*(1-v)); g = int(2 + 7*(1-v)); b = int(5 + 8*(1-v))
            # 湿润高光: 中上部一条柔和亮带(反光), 只在浓区
            hl = math.exp(-((y-46)/9.0)**2) * math.exp(-((x-118)/62.0)**2) * v
            r = min(255, r + int(88*hl)); g += int(26*hl); b += int(24*hl)
            px[x, y] = (r, g, b, alpha)
    img = img.filter(ImageFilter.GaussianBlur(0.8))
    img.save(path); print(path, img.size)

if __name__ == "__main__":
    splash(); pool()
