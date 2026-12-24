#!/usr/bin/env python3
"""《夜莺》v6 涂鸦墙：涂鸦融进砖墙，而非照片贴墙。
- 砖纹/砂浆缝透过喷漆（漆面乘砖面明暗）
- 喷漆褪色、剥落露砖、污渍、水痕、流挂、喷雾毛边
- 整体压暗夜景色，靠场景真实彩灯打亮（贴图本身无自发光）
输出 assets/graffiti_wall.png + graffiti_wall_n.png（法线）
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

rng = np.random.default_rng(20261223)
W, H = 1024, 1280  # 墙面 10m x 12.5m

def tile(path, tx, ty, size=(W, H)):
    im = Image.open(path).convert('RGB')
    tw, th = size[0] // tx, size[1] // ty
    im = im.resize((tw, th), Image.LANCZOS)
    out = Image.new('RGB', size)
    for j in range(ty):
        for i in range(tx):
            out.paste(im, (i * tw, j * th))
    return np.asarray(out).astype(np.float32) / 255.0

def fbm(w, h, octaves=(4, 8, 16, 32, 64, 128), seed=1):
    r = np.random.default_rng(seed)
    acc = np.zeros((h, w), np.float32); amp = 1.0; tot = 0.0
    for o in octaves:
        small = r.random((max(2, o * h // w), o)).astype(np.float32)
        up = np.asarray(Image.fromarray((small * 255).astype(np.uint8))
                        .resize((w, h), Image.BICUBIC)).astype(np.float32) / 255.0
        acc += up * amp; tot += amp; amp *= 0.55
    return acc / tot

# ---------- 墙体基底：红砖去饱和压暗 + 灰泥残片 ----------
brick = tile('assets_p0/materials/facade_red_brick/albedo.png', 2, 3)
lum = brick.mean(axis=2, keepdims=True)
brick = (lum * 0.62 + brick * 0.38) * np.array([0.58, 0.50, 0.55])  # 冷灰褐、夜景压暗
plaster = tile('assets_p0/materials/facade_grey_plaster/albedo.png', 2, 3)
plaster = (plaster.mean(axis=2, keepdims=True) * 0.7 + plaster * 0.3) * np.array([0.66, 0.67, 0.70])
pn = fbm(W, H, seed=7)
pmask = np.clip((pn - 0.52) * 6.0, 0, 1)[..., None]          # 灰泥残片不规则边缘
pmask = np.asarray(Image.fromarray((pmask[..., 0] * 255).astype(np.uint8))
                   .filter(ImageFilter.GaussianBlur(3))).astype(np.float32)[..., None] / 255.0
wall = brick * (1 - pmask * 0.85) + plaster * (pmask * 0.85)
# 大尺度脏污明暗
wall *= (0.72 + 0.55 * fbm(W, H, (3, 6, 12), seed=11))[..., None]

# ---------- 涂鸦头像（独立漆层，之后做风化） ----------
paint = Image.new('RGBA', (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(paint)
# 坐标：头像居中偏上，约占墙宽 62%
cx, cy = 520, 470
# 肩颈剪影（下部渐隐进墙，靠风化收尾）
d.polygon([(cx-300, 980), (cx-210, 800), (cx-70, 730), (cx+90, 730),
           (cx+230, 820), (cx+320, 990)], fill=(38, 44, 66, 235))
# 脖子
d.rectangle([cx-62, 640, cx+58, 790], fill=(122, 88, 66, 255))
d.rectangle([cx-62, 640, cx+6, 790], fill=(96, 66, 50, 255))
# 头发大色块（深蓝，侧分长发垂左）
d.ellipse([cx-315, cy-330, cx+300, cy+300], fill=(24, 42, 96, 255))
d.polygon([(cx-315, cy-60), (cx-330, cy+430), (cx-190, cy+470),
           (cx-150, cy+120), (cx-210, cy-160)], fill=(20, 36, 84, 255))
d.polygon([(cx+170, cy-260), (cx+305, cy-40), (cx+275, cy+330),
           (cx+165, cy+300), (cx+150, cy-60)], fill=(28, 50, 110, 255))
# 脸（ muted 肤色，右侧受光面/左侧阴影面）
d.ellipse([cx-185, cy-215, cx+195, cy+255], fill=(158, 116, 86, 255))
d.pieslice([cx-185, cy-215, cx+195, cy+255], 95, 265, fill=(128, 92, 66, 255))
# 刘海斜切盖额
d.polygon([(cx-215, cy-235), (cx+215, cy-300), (cx+230, cy-120),
           (cx+40, cy-165), (cx-120, cy-95), (cx-205, cy-60)], fill=(30, 54, 118, 255))
# 发丝喷绘笔触（深浅蓝条纹，顺发向）
r2 = np.random.default_rng(5)
for i in range(95):
    x0 = cx + r2.normal(0, 200); y0 = cy - 300 + abs(r2.normal(0, 130))
    ln = r2.uniform(55, 185); drift = r2.normal(-14, 22)
    col = [(16, 30, 72), (38, 66, 138), (52, 84, 158), (24, 44, 104)][i % 4]
    d.line([(x0, y0), (x0 + drift, y0 + ln)], fill=col + (105,), width=int(r2.uniform(3, 9)))
# 发丝裁剪：只留在头发轮廓内，不溢到墙上
_hm = Image.new('L', (W, H), 0); _hd = ImageDraw.Draw(_hm)
_hd.ellipse([cx-315, cy-330, cx+300, cy+300], fill=255)
_hd.polygon([(cx-315, cy-60), (cx-330, cy+430), (cx-190, cy+470),
             (cx-150, cy+120), (cx-210, cy-160)], fill=255)
_hd.polygon([(cx+170, cy-260), (cx+305, cy-40), (cx+275, cy+330),
             (cx+165, cy+300), (cx+150, cy-60)], fill=255)
_hd.polygon([(cx-215, cy-235), (cx+215, cy-300), (cx+230, cy-120),
             (cx+40, cy-165), (cx-120, cy-95), (cx-205, cy-60)], fill=255)
_pa = np.asarray(paint).astype(np.float32)
_hmask = np.asarray(_hm.filter(ImageFilter.GaussianBlur(2))).astype(np.float32) / 255.0
# 刘海以下脸部区域的发丝保留（垂发），轮廓外清零
_rows = np.arange(H)[:, None]
_pa[..., 3] = np.where((_hmask > 0.03) | (_rows > 985), _pa[..., 3], 0)
paint = Image.fromarray(_pa.astype(np.uint8)); d = ImageDraw.Draw(paint)
# 眉 / 粉眼影 / 眼（单眼凝视，保留原头像识别点）
d.arc([cx+18, cy-78, cx+168, cy-6], 195, 345, fill=(24, 20, 22, 255), width=15)
d.ellipse([cx+34, cy-38, cx+162, cy+42], fill=(168, 62, 102, 235))   # 粉眼影（压暗）
d.ellipse([cx+52, cy-16, cx+146, cy+34], fill=(196, 182, 168, 255))
d.ellipse([cx+82, cy-14, cx+120, cy+32], fill=(18, 16, 20, 255))
d.arc([cx+40, cy-26, cx+158, cy+48], 8, 172, fill=(16, 14, 18, 255), width=10)
# 另一侧眼被发影压住，只留暗影
d.ellipse([cx-150, cy-30, cx-62, cy+30], fill=(110, 78, 58, 200))
d.arc([cx-146, cy-34, cx-66, cy+34], 15, 165, fill=(30, 24, 26, 220), width=8)
# 鼻影 / 腮红污色 / 唇
d.line([(cx+16, cy+30), (cx+2, cy+112), (cx+30, cy+122)], fill=(110, 78, 56, 255), width=11)
d.ellipse([cx+96, cy+86, cx+196, cy+150], fill=(150, 82, 78, 110))
d.ellipse([cx+22, cy+158, cx+158, cy+206], fill=(138, 44, 52, 255))
d.line([(cx+26, cy+182), (cx+154, cy+180)], fill=(70, 22, 30, 255), width=7)
d.ellipse([cx+52, cy+162, cx+120, cy+178], fill=(168, 72, 78, 200))
# 绿耳环
d.ellipse([cx-238, cy+96, cx-168, cy+196], outline=(44, 168, 110, 255), width=17)
d.ellipse([cx-238, cy+96, cx-168, cy+196], outline=(28, 120, 80, 160), width=6)
# 旧标签字残迹（墙下部，褪色小字块）
for i, (tx, ty, tw) in enumerate([(120, 1060, 150), (300, 1095, 110), (700, 1045, 170)]):
    d.rectangle([tx, ty, tx + tw, ty + 34],
                fill=[(150, 60, 92), (52, 130, 96), (60, 90, 150)][i] + (150,))

pa = np.asarray(paint).astype(np.float32) / 255.0
rgb, alpha = pa[..., :3], pa[..., 3]

# 漆色整体褪色降饱和
pl = rgb.mean(axis=2, keepdims=True)
rgb = (pl * 0.26 + rgb * 0.74) * 1.02

# 砖纹透漆：漆面乘砖面明暗，砂浆缝（暗线）穿透更强
blum = brick.mean(axis=2)
blum_n = np.clip(blum / max(blum.mean(), 1e-4), 0.35, 1.7)
rgb *= (0.58 + 0.42 * blum_n)[..., None]
mortar = np.clip(1.0 - blum_n, 0, 1) ** 1.5
alpha *= (1.0 - mortar * 0.45)

# 剥落：fbm 阈值斑块露砖（边缘+下部更重），斑点细剥
peel = fbm(W, H, (6, 12, 24, 48, 96), seed=23)
yy = np.linspace(0, 1, H)[:, None]
peel_thr = 0.55 - 0.12 * yy
alpha *= np.clip((peel_thr + 0.09 - peel) * 9.0, 0.06, 1.0)
speck = rng.random((H, W))
alpha *= np.where(speck > 0.965, 0.25, 1.0)
# 褪色不均：大块明暗
rgb *= (0.78 + 0.42 * fbm(W, H, (4, 8, 16), seed=31))[..., None]

alpha *= np.clip(1.15 - np.clip((yy - 0.62) / 0.30, 0, 1) * 0.85, 0.15, 1.0)
# 喷雾毛边：alpha 模糊 + 轮廓外过喷雾点
a_img = Image.fromarray((np.clip(alpha, 0, 1) * 255).astype(np.uint8))
a_soft = np.asarray(a_img.filter(ImageFilter.GaussianBlur(2.2))).astype(np.float32) / 255.0
halo = np.asarray(a_img.filter(ImageFilter.GaussianBlur(16))).astype(np.float32) / 255.0
overspray = np.clip(halo - a_soft, 0, 1) * (rng.random((H, W)) > 0.72) * 0.5
alpha = np.clip(a_soft + overspray, 0, 1)

out = wall * (1 - alpha[..., None]) + rgb * alpha[..., None]

# ---------- 墙面污渍覆盖全墙（含涂鸦之上） ----------
# 竖向水痕（自顶部/管线位下淌，暗+微亮边）
for sx, sw, ln, dark in [(235, 26, 900, 0.30), (742, 18, 760, 0.26), (880, 40, 1050, 0.22),
                          (90, 14, 620, 0.24), (560, 12, 520, 0.18)]:
    xs = np.arange(W)[None, :]
    band = np.exp(-((xs - sx) ** 2) / (2 * (sw / 2) ** 2))
    fade = np.clip(1 - np.arange(H)[:, None] / ln, 0, 1) ** 0.7
    wob = 0.75 + 0.5 * fbm(W, H, (32, 64), seed=sx)
    out *= (1 - dark * band * fade * wob)[..., None]
# 漆流挂（自唇/发下缘细流）
for sx, sy, ln, col in [(600, 660, 150, (0.36, 0.12, 0.14)), (300, 900, 190, (0.10, 0.16, 0.36)),
                         (790, 760, 130, (0.12, 0.20, 0.40))]:
    for k in range(ln):
        a = 0.20 * (1 - k / ln)
        out[sy + k, sx:sx + 3] = out[sy + k, sx:sx + 3] * (1 - a) + np.array(col) * a
# 底部返潮发黑 + 顶部积灰
out *= (1 - 0.42 * np.clip((yy - 0.78) / 0.22, 0, 1) ** 1.6)[..., None]
out *= (1 - 0.20 * np.clip((0.10 - yy) / 0.10, 0, 1))[..., None]
# 白华/盐析斑
eff = np.clip((fbm(W, H, (8, 16, 32), seed=41) - 0.66) * 5, 0, 1) * 0.16
out += eff[..., None] * np.array([0.10, 0.11, 0.11])
# 裂缝
cr = Image.new('L', (W, H), 0); cd = ImageDraw.Draw(cr)
for pts in [[(150, 0), (176, 240), (158, 470), (196, 720)],
            [(905, 180), (868, 430), (896, 700), (860, 980)],
            [(420, 1280), (452, 1050), (430, 880)]]:
    cd.line(pts, fill=140, width=3)
crack = np.asarray(cr.filter(ImageFilter.GaussianBlur(1))).astype(np.float32) / 255.0
out *= (1 - crack * 0.55)[..., None]
# 全墙颗粒
out *= (0.94 + 0.12 * rng.random((H, W)))[..., None]

Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).resize((768, 960), Image.LANCZOS).quantize(256, dither=Image.Dither.FLOYDSTEINBERG).save('assets/graffiti_wall.png', optimize=True)

# 法线：砖法线同铺，灰泥处压平
nrm = tile('assets_p0/materials/facade_red_brick/normal_gl.png', 2, 3)
flat = np.array([0.5, 0.5, 1.0])
nrm = nrm * (1 - pmask * 0.7) + flat * (pmask * 0.7)
Image.fromarray((np.clip(nrm, 0, 1) * 255).astype(np.uint8)).resize((512, 640), Image.LANCZOS).save('assets/graffiti_wall_n.png', optimize=True)
print('graffiti_wall.png / graffiti_wall_n.png', W, H,
      'mean', float(out.mean()), 'max', float(out.max()))
