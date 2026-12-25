#!/usr/bin/env python3
"""标杆段材质：结构化像素纹理（墙皮脱落/水渍/锈铁/旧混凝土/布料/繁体招牌），禁止均匀噪点。"""
import random
from PIL import Image, ImageDraw, ImageFont

random.seed(20261223)
CJK = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
OUT = "assets/"

def save(img, name):
    img.save(OUT + name + ".png")
    print(name, img.size)

def blocks(d, w, h, base, amt=8, block=4):
    for y in range(0, h, block):
        for x in range(0, w, block):
            v = random.randint(-amt, amt)
            d.rectangle([x, y, x + block - 1, y + block - 1],
                        fill=tuple(max(0, min(255, c + v)) for c in base))

def stain(d, x, y, length, width, col, alpha_steps=5):
    for i in range(length):
        t = i / max(length - 1, 1)
        wdt = width * (1 - t * 0.55) * (0.8 + 0.4 * random.random())
        c = tuple(int(col[k] * (1 - t * 0.35)) for k in range(3))
        d.rectangle([x - wdt / 2, y + i, x + wdt / 2, y + i], fill=c)

# ---- 旅馆墙面：旧混凝土+墙皮脱落露砖+水渍+裂缝（结构信息） ----
W, H = 512, 512
img = Image.new("RGB", (W, H)); d = ImageDraw.Draw(img)
blocks(d, W, H, (74, 72, 70), 7)
# 混凝土板缝（横竖结构线）
for y in range(0, H, 86):
    d.line([(0, y), (W, y)], fill=(48, 48, 50), width=3)
    d.line([(0, y + 3), (W, y + 3)], fill=(96, 94, 90), width=1)
for x in range(64, W, 128):
    d.line([(x, 0), (x, H)], fill=(52, 52, 54), width=2)
# 墙皮脱落斑块：少量小斑块(旧版16个大斑+22条粗黑水渍, 上墙像巨型黑条)
for _ in range(7):
    cx, cy = random.randint(20, W - 20), random.randint(20, H - 20)
    r = random.randint(10, 30)
    pts = []
    for a in range(9):
        ang = a / 9 * 6.283
        rr = r * random.uniform(0.55, 1.15)
        pts.append((cx + rr * __import__("math").cos(ang), cy + rr * 0.7 * __import__("math").sin(ang)))
    d.polygon(pts, fill=(96, 58, 44))
    # 砖缝
    for yy in range(int(cy - r * 0.6), int(cy + r * 0.6), 9):
        d.line([(cx - r, yy), (cx + r, yy)], fill=(70, 40, 30), width=2)
    for xx in range(int(cx - r), int(cx + r), 22):
        d.line([(xx, cy - r * 0.6), (xx, cy + r * 0.6)], fill=(70, 40, 30), width=2)
    d.polygon(pts, outline=(120, 116, 108), width=3)  # 脱落边缘高光
# 水渍自上而下: 细而淡, 不画粗黑竖条
for _ in range(14):
    stain(d, random.randint(0, W), random.randint(0, H // 2),
          random.randint(40, 130), random.randint(3, 8), (56, 58, 58))
# 裂缝折线
for _ in range(6):
    x, y = random.randint(0, W), random.randint(0, H // 2)
    for _ in range(random.randint(5, 11)):
        nx, ny = x + random.randint(-16, 16), y + random.randint(14, 34)
        d.line([(x, y), (nx, ny)], fill=(30, 30, 32), width=2)
        x, y = nx, ny
# 底部返潮带
for y in range(H - 70, H):
    t = (y - (H - 70)) / 70
    d.line([(0, y), (W, y)], fill=(int(52 - 22 * t), int(56 - 20 * t), int(50 - 16 * t)))
save(img, "bench_wall")

# ---- 锈铁（卷帘门/电表箱/排气管）：锈斑+划痕+铆钉行 ----
img = Image.new("RGB", (256, 256)); d = ImageDraw.Draw(img)
blocks(d, 256, 256, (82, 84, 88), 6)
for _ in range(46):  # 锈斑团簇
    cx, cy = random.randint(0, 256), random.randint(0, 256)
    for _ in range(random.randint(6, 20)):
        r = random.randint(2, 9)
        ex, ey = cx + random.randint(-16, 16), cy + random.randint(-12, 12)
        d.ellipse([ex - r, ey - r, ex + r, ey + r],
                  fill=random.choice([(122, 66, 34), (96, 50, 28), (140, 82, 40), (70, 42, 26)]))
for _ in range(14):  # 划痕露亮金属
    x, y = random.randint(0, 256), random.randint(0, 256)
    d.line([(x, y), (x + random.randint(-50, 50), y + random.randint(-8, 8))],
           fill=(150, 154, 158), width=1)
for x in range(16, 256, 48):  # 铆钉
    for y in (14, 242):
        d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(52, 54, 58))
        d.ellipse([x - 1, y - 2, x + 1, y], fill=(140, 144, 148))
save(img, "bench_rust")

# ---- 旧混凝土台阶/路沿：骨料点+边角磨损+青苔 ----
img = Image.new("RGB", (256, 128)); d = ImageDraw.Draw(img)
blocks(d, 256, 128, (96, 96, 94), 6)
for _ in range(420):
    x, y = random.randint(0, 255), random.randint(0, 127)
    d.point((x, y), fill=random.choice([(130, 128, 120), (66, 66, 64), (110, 104, 92)]))
for _ in range(12):
    stain(d, random.randint(0, 256), 0, random.randint(30, 90), random.randint(8, 26), (52, 66, 48))
d.line([(0, 2), (256, 2)], fill=(140, 138, 130), width=3)
save(img, "bench_concrete")

# ---- 布料篷布：条纹+缝线+污渍+补丁 ----
img = Image.new("RGB", (256, 128)); d = ImageDraw.Draw(img)
for x in range(0, 256, 32):
    d.rectangle([x, 0, x + 15, 128], fill=(112, 44, 38))
    d.rectangle([x + 16, 0, x + 31, 128], fill=(150, 132, 104))
    d.line([(x + 16, 0), (x + 16, 128)], fill=(70, 60, 46), width=2)
for _ in range(18):
    stain(d, random.randint(0, 256), random.randint(0, 60), random.randint(24, 70),
          random.randint(6, 18), (66, 54, 40))
d.rectangle([170, 60, 214, 96], fill=(88, 96, 84))  # 补丁
for x in range(172, 214, 6):
    d.point((x, 62), fill=(200, 196, 180)); d.point((x, 94), fill=(200, 196, 180))
save(img, "bench_cloth")

# ---- 塑料帘：半透明竖条+底部磨损（alpha） ----
img = Image.new("RGBA", (256, 256), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
for x in range(0, 256, 26):
    a = random.randint(120, 175)
    d.rectangle([x + 2, 0, x + 23, 256], fill=(168, 186, 180, a))
    d.line([(x + 2, 0), (x + 2, 256)], fill=(220, 232, 226, 200), width=2)
    d.line([(x + 23, 0), (x + 23, 256)], fill=(90, 104, 100, 190), width=2)
    for _ in range(5):
        yy = random.randint(150, 250)
        d.line([(x + 4, yy), (x + 21, yy + random.randint(-4, 4))], fill=(70, 80, 76, 160))
save(img, "bench_curtain")

# ---- 海报/贴纸墙（原创小广告，磨损撕角） ----
img = Image.new("RGB", (256, 256)); d = ImageDraw.Draw(img)
blocks(d, 256, 256, (60, 58, 56), 5)
font_s = ImageFont.truetype(CJK, 17)
for _ in range(11):
    x, y = random.randint(4, 180), random.randint(4, 190)
    w, h = random.randint(46, 74), random.randint(56, 88)
    col = random.choice([(196, 188, 164), (178, 164, 140), (160, 176, 178), (196, 160, 140)])
    d.rectangle([x, y, x + w, y + h], fill=col)
    d.rectangle([x, y, x + w, y + 14], fill=random.choice([(150, 52, 44), (44, 84, 110), (52, 104, 72)]))
    txt = random.choice(["招租", "維修", "通渠", "搬屋", "貸款", "回收", "夜班", "尋人"])
    d.text((x + 6, y + 18), txt, font=font_s, fill=(40, 38, 36))
    for ly in range(y + 44, y + h - 6, 9):
        d.line([(x + 6, ly), (x + w - random.randint(6, 22), ly)], fill=(110, 104, 94), width=2)
    if random.random() < 0.6:  # 撕角
        d.polygon([(x + w, y + h), (x + w - 16, y + h), (x + w, y + h - 20)], fill=(60, 58, 56))
save(img, "bench_poster")

# ---- 繁体招牌：新旧/年代感各异 ----
def sign(name, text, fg, bg, vertical=False, w=64, h=256, size=40, aged=0.0, border=None):
    img = Image.new("RGB", (w, h)); d = ImageDraw.Draw(img)
    blocks(d, w, h, bg, 5, block=4)
    if border:
        d.rectangle([3, 3, w - 4, h - 4], outline=border, width=3)
    font = ImageFont.truetype(CJK, size)
    if vertical:
        step = h // len(text)
        for i, ch in enumerate(text):
            bb = d.textbbox((0, 0), ch, font=font)
            tw, th = bb[2] - bb[0], bb[3] - bb[1]
            # 霓虹辉光两层
            for off, col in [(2, tuple(c // 3 for c in fg)), (0, fg)]:
                d.text(((w - tw) / 2 - bb[0] + off, i * step + (step - th) / 2 - bb[1]),
                       ch, font=font, fill=col)
    else:
        bb = d.textbbox((0, 0), text, font=font)
        tw, th = bb[2] - bb[0], bb[3] - bb[1]
        for off, col in [(2, tuple(c // 3 for c in fg)), (0, fg)]:
            d.text(((w - tw) / 2 - bb[0] + off, (h - th) / 2 - bb[1]), text, font=font, fill=col)
    if aged > 0:  # 锈蚀/污渍/掉漆
        for _ in range(int(90 * aged)):
            x, y = random.randint(0, w - 4), random.randint(0, h - 4)
            r = random.randint(1, 5)
            d.ellipse([x - r, y - r, x + r, y + r],
                      fill=random.choice([(96, 54, 30), (60, 44, 32), bg]))
        for _ in range(int(10 * aged)):
            stain(d, random.randint(0, w), 0, random.randint(20, max(24, h // 2)),
                  random.randint(4, 12), (44, 38, 34))
    save(img, name)

sign("bench_sign_hotel", "夜鶯旅館", (255, 110, 168), (26, 16, 26), vertical=True,
     w=72, h=288, size=46, aged=0.55, border=(150, 60, 96))
sign("bench_sign_noodle", "麵館", (255, 206, 128), (44, 26, 16), w=160, h=64, size=40, aged=0.35)
sign("bench_sign_elec", "電子維修", (130, 238, 250), (10, 26, 34), w=224, h=56, size=36, aged=0.12)
sign("bench_sign_grocery", "雜貨", (240, 226, 180), (52, 44, 30), vertical=True,
     w=56, h=144, size=40, aged=0.8)
sign("bench_sign_pawn", "當舖", (255, 190, 90), (30, 22, 14), vertical=True,
     w=64, h=160, size=44, aged=0.45, border=(170, 128, 60))
sign("bench_sign_open", "營業中", (150, 255, 190), (12, 30, 22), w=128, h=48, size=30, aged=0.2)
print("done")
