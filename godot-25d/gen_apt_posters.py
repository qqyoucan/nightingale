# 公寓海报/照片贴图：夜城海报（无脸）+ 山景照片，像素风程序生成
from PIL import Image, ImageDraw
import random
random.seed(7)
# 海报：深蓝夜空+月亮+楼群剪影+霓虹窗+底部色带
im = Image.new('RGB', (128, 172), (16, 24, 48)); d = ImageDraw.Draw(im)
for y in range(172):
    d.line([(0, y), (128, y)], fill=(16 + y // 12, 24 + y // 14, 48 + y // 10))
d.ellipse([88, 14, 112, 38], fill=(232, 226, 200))
d.ellipse([82, 10, 104, 32], fill=(22, 30, 56))
for _ in range(40):
    x, y = random.randrange(128), random.randrange(80)
    d.point((x, y), fill=(200, 210, 230))
x = 0
while x < 128:
    w = random.randrange(14, 30); h = random.randrange(45, 105)
    d.rectangle([x, 172 - 26 - h, x + w, 146], fill=(10, 14, 28))
    for _ in range(w * h // 90):
        wx, wy = x + random.randrange(2, w - 3), 172 - 26 - h + random.randrange(4, h - 6)
        d.rectangle([wx, wy, wx + 2, wy + 3],
                    fill=random.choice([(255, 190, 110), (140, 220, 255), (255, 130, 170)]))
    x += w + 2
d.rectangle([0, 146, 128, 172], fill=(150, 44, 52))
d.rectangle([10, 154, 74, 160], fill=(240, 230, 210))
d.rectangle([10, 164, 52, 168], fill=(220, 200, 180))
im.save('assets/apt_poster_city.png')
# 照片：黄昏山景+湖面倒影
im = Image.new('RGB', (128, 160), (240, 180, 120)); d = ImageDraw.Draw(im)
for y in range(160):
    t = y / 160
    d.line([(0, y), (128, y)], fill=(int(250 - 90 * t), int(190 - 70 * t), int(120 + 40 * t)))
d.ellipse([52, 58, 76, 82], fill=(255, 236, 190))
d.polygon([(0, 104), (38, 52), (72, 104)], fill=(70, 76, 96))
d.polygon([(44, 104), (88, 44), (128, 104)], fill=(52, 58, 80))
d.polygon([(80, 56), (88, 44), (97, 57), (90, 60), (84, 58)], fill=(238, 240, 244))
d.rectangle([0, 104, 128, 160], fill=(86, 96, 120))
for _ in range(60):
    x, y = random.randrange(128), random.randrange(108, 156)
    d.line([(x, y), (x + random.randrange(4, 14), y)],
           fill=random.choice([(255, 210, 150), (170, 190, 215)]))
im.save('assets/apt_photo_lake.png')
print('ok')
