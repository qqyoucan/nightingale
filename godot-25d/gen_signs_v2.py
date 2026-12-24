#!/usr/bin/env python3
"""V2 店铺/摊位招牌贴图：中意混居，意式拉丁字母 + 繁体中文，像素霓虹。"""
import os, random
from PIL import Image, ImageDraw, ImageFont
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "assets")
rng = random.Random(20261224)
CJK = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"

def grime(d, w, h, n=26):
    for _ in range(n):
        x = rng.randrange(w); y0 = rng.randrange(h // 2)
        ln = rng.randrange(8, h // 2); wd = rng.randrange(1, 3)
        d.line([x, y0, x, min(h - 1, y0 + ln)], fill=(8, 9, 12), width=wd)

def sign(name, text, fg, bg, w=256, h=56, size=34, sub=None):
    img = Image.new("RGB", (w, h), bg); d = ImageDraw.Draw(img)
    # 旧化底噪
    for _ in range(w * h // 90):
        x, y = rng.randrange(w), rng.randrange(h)
        d.point((x, y), fill=tuple(max(0, min(255, c + rng.randint(-14, 14))) for c in bg))
    d.rectangle([1, 1, w - 2, h - 2], outline=tuple(int(v * 0.65) for v in fg), width=2)
    font = ImageFont.truetype(CJK, size)
    bbox = d.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    yoff = -8 if sub else 0
    # 霓虹辉光（暗色描边扩散）
    for dx, dy in [(2,0),(-2,0),(0,2),(0,-2)]:
        d.text(((w - tw) / 2 - bbox[0] + dx, (h - th) / 2 - bbox[1] + dy + yoff),
               text, font=font, fill=tuple(int(v * 0.35) for v in fg))
    d.text(((w - tw) / 2 - bbox[0], (h - th) / 2 - bbox[1] + yoff), text, font=font, fill=fg)
    if sub:
        sf = ImageFont.truetype(CJK, 17)
        sb = d.textbbox((0, 0), sub, font=sf)
        d.text(((w - (sb[2]-sb[0])) / 2 - sb[0], h - 24 - sb[1]), sub, font=sf,
               fill=tuple(int(v * 0.8) for v in fg))
    grime(d, w, h)
    img.save(os.path.join(OUT, name + ".png")); print(name, img.size)

# 实体店（年代/配色各异：BAR 老铜字、RISTORANTE 暖红、ALIMENTARI 绿、
# LAVANDERIA 冷青、TABACCHI 蓝底白字意式烟草牌、診所青十字系、修理保留旧绿）
sign("v2_bar", "BAR", (255, 190, 110), (26, 16, 10), w=160, h=64, size=44, sub="CAFFÈ · 咖啡")
sign("v2_ristorante", "RISTORANTE", (255, 150, 105), (30, 12, 10), w=320, h=60, size=38, sub="家庭餐廳")
sign("v2_alimentari", "ALIMENTARI", (170, 255, 170), (10, 26, 16), w=320, h=60, size=38, sub="雜貨 · 食品")
sign("v2_lavanderia", "LAVANDERIA", (140, 230, 255), (10, 20, 30), w=320, h=60, size=38, sub="洗衣 · 修補")
sign("v2_tabacchi", "TABACCHI", (240, 245, 255), (14, 34, 84), w=288, h=60, size=40, sub="煙草 · 車票")
sign("v2_clinic", "診所", (140, 245, 255), (8, 22, 26), w=160, h=60, size=40, sub="就醫 · 藥物")
sign("v2_repair", "修理", (150, 255, 170), (10, 22, 14), w=160, h=60, size=40, sub="家電 · 自行車")
sign("v2_apt", "A", (255, 214, 150), (22, 18, 14), w=64, h=64, size=44)
sign("v2_reception", "接待", (255, 170, 200), (24, 12, 20), w=128, h=52, size=34)
# 摊位
sign("v2_ramen", "拉麵", (255, 205, 130), (34, 16, 10), w=160, h=56, size=38)
sign("v2_jianbing", "煎餅", (255, 220, 150), (36, 24, 8), w=160, h=56, size=38)
sign("v2_chiavi", "CHIAVI 配鎖", (190, 235, 255), (12, 20, 28), w=256, h=56, size=32)
sign("v2_castagne", "烤栗子", (255, 190, 120), (32, 18, 8), w=192, h=56, size=36, sub="CASTAGNE")
sign("v2_frutta", "FRUTTA E VERDURA", (190, 255, 170), (12, 28, 14), w=384, h=56, size=32, sub="蔬果")
