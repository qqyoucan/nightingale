#!/usr/bin/env python3
"""闭环结构剖面图（16:35 更新：安全屋独立室内+门、后巷第二路线）。"""
from PIL import Image, ImageDraw, ImageFont
import os
CJK = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
W, H = 1536, 658
img = Image.new("RGB", (W, H), (10, 14, 22))
d = ImageDraw.Draw(img)
f = ImageFont.truetype(CJK, 30)
fs = ImageFont.truetype(CJK, 22)
def X(x): return 90 + (x + 48) * 12.4
def Y(y): return 330 - y * 52
# 地面线与地下层
d.line([40, Y(0), W - 40, Y(0)], fill=(90, 100, 120), width=3)
d.rectangle([X(-46), Y(-0.6), X(56), Y(-3.9)], fill=(16, 22, 32), outline=(70, 84, 108), width=2)
d.text((X(8), Y(-2.2)), "地下通道（排水渠 · 吊灯 · 天窗红光）", font=fs, fill=(170, 185, 205))
# 安全屋室内
d.rectangle([X(-46), Y(3.6), X(-37), Y(0)], fill=(58, 40, 26), outline=(230, 180, 110), width=3)
d.text((X(-45.6), Y(3.3)), "安全屋（独立室内）", font=f, fill=(255, 214, 160))
d.text((X(-45.6), Y(2.55)), "床 · 桌 · 灯 · 储物", font=fs, fill=(225, 200, 170))
d.line([X(-37), Y(0), X(-37), Y(2.5)], fill=(255, 190, 110), width=6)
d.text((X(-36.8), Y(2.9)), "门 E", font=fs, fill=(255, 205, 140))
# 夜市
d.rectangle([X(-33), Y(7.5), X(28), Y(0)], outline=(120, 140, 175), width=2)
d.text((X(-20), Y(6.6)), "夜市（三屏街道 · 标杆段）", font=f, fill=(190, 210, 240))
# 后巷
d.line([X(6.2), Y(2.9), X(6.2), Y(-3.6)], fill=(255, 170, 90), width=5)
d.text((X(7.0), Y(3.6)), "後巷（第二路线）", font=fs, fill=(255, 190, 130))
d.text((X(7.0), Y(3.05)), "无招牌 · 杂物半遮", font=fs, fill=(220, 180, 150))
# 废楼+天桥+下行
d.rectangle([X(28), Y(6.9), X(40), Y(0)], outline=(150, 170, 205), width=2)
d.text((X(29), Y(6.3)), "廢樓 +3.4m", font=f, fill=(190, 210, 240))
d.line([X(30), Y(0), X(38), Y(3.4)], fill=(150, 170, 205), width=4)
d.line([X(40), Y(3.4), X(48), Y(3.4)], fill=(150, 170, 205), width=5)
d.text((X(40.5), Y(4.1)), "天橋", font=fs, fill=(190, 210, 240))
d.line([X(48), Y(3.4), X(56), Y(-3.6)], fill=(150, 170, 205), width=4)
d.text((X(49), Y(1.2)), "下行", font=fs, fill=(190, 210, 240))
# 铁门捷径
d.line([X(-39.6), Y(-3.6), X(-44.5), Y(0)], fill=(255, 150, 80), width=5)
d.line([X(-39.6), Y(-3.6), X(-39.6), Y(-0.9)], fill=(255, 120, 70), width=7)
d.text((X(-46), Y(-1.4)), "鐵門：只能地下侧开启 → 永久捷径", font=fs, fill=(255, 180, 120))
# 地标塔
d.rectangle([X(43), Y(15), X(49), Y(6.9)], outline=(120, 90, 100), width=2)
d.line([X(46), Y(14), X(46), Y(8)], fill=(255, 80, 60), width=5)
d.text((X(42.6), Y(15.6)), "地標塔紅光", font=fs, fill=(255, 150, 135))
d.text((40, 24), "《夜莺》五场景闭环 + 後巷第二路线（剖面示意，非比例图）",
       font=f, fill=(235, 240, 248))
img.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "loop-map.png"))
print("loop-map updated")
