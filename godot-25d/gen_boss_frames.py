#!/usr/bin/env python3
"""办公楼 BOSS 帧生成(Hao 2026-12-24 确认设计/肤色压暗/常服爆衣变身)。

来源: boss-design-sheet.png(13 战斗关键姿态) + boss-transform-sheet.png
(常服/整理领带/转身/膨胀/爆衣/抓刀/架势 7 格)。
流程: 切格 -> 去底(洪泛+封闭背景色清除) -> 肤色压暗(苍白粉肉->暗沉灰褐尸蜡)
-> 水平翻转(文件内朝右, 同 btp-enemy 口径, 运行时 flip_h 朝左)
-> 归一化到 192x128 画布, 脚锚点 (88,118)
-> 按主角 manifest 帧数编排序列(关键姿态+位移/倾斜/挤压微变换,
   主角帧本身每动作 3-4 独特姿态重复占位, BOSS 同标准)
-> 轮廓光掩模 -riml/-rimr + 刀影锚点写入 assets/boss_blade_anchors.json
输出: assets/btp-boss-<act>-<i>.png(+掩模), assets/btp-boss-suit-*.png,
      assets/btp-boss-transform-*.png, boss-skin-compare.png, boss-frames-sheet.png
"""
import json, math, os
from collections import deque
import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(ROOT, "assets")
W, H = 192, 128
ANCHOR_X, GROUND_Y = 88, 118

# ---------- 去底 ----------
def cutout(cell: Image.Image, label_h: int) -> Image.Image:
    a = np.array(cell.convert("RGB")).astype(int)
    h, w, _ = a.shape
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    bgcand = ((b > r + 6) & (b >= g - 2) & (b < 125)) | ((r < 28) & (g < 34) & (b < 48))
    seen = np.zeros((h, w), bool)
    dq = deque()
    for x in range(w):
        for y in (0, h - 1):
            if bgcand[y, x] and not seen[y, x]:
                seen[y, x] = True; dq.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if bgcand[y, x] and not seen[y, x]:
                seen[y, x] = True; dq.append((y, x))
    while dq:
        y, x = dq.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not seen[ny, nx] and bgcand[ny, nx]:
                seen[ny, nx] = True; dq.append((ny, nx))
    alpha = np.where(seen, 0, 255).astype(np.uint8)
    # 封闭背景块(如重攻臂间面板): 严格背景色全清(蓝灰低饱和, 不伤裤子/皮肤)
    strict = (b > r + 14) & (b > g + 4) & (b > 38) & (b < 105) & ((b - r) < 42)
    alpha[strict] = 0
    alpha[:label_h, :] = 0  # 顶部中文标签条
    # 地面参考线: 底部区域细长灰线行清除
    for y in range(h - 40, h):
        row = alpha[y] > 0
        if row.sum() > w * 0.55:
            alpha[y, :] = 0
    # 去孤立噪点: 小连通域清除
    alpha = _despeckle(alpha, 90)
    out = np.dstack([a.astype(np.uint8), alpha])
    return Image.fromarray(out, "RGBA")

def _despeckle(alpha, min_area):
    h, w = alpha.shape
    seen = np.zeros((h, w), bool)
    for sy in range(h):
        for sx in range(w):
            if alpha[sy, sx] == 0 or seen[sy, sx]:
                continue
            dq = deque([(sy, sx)]); seen[sy, sx] = True; comp = []
            while dq:
                y, x = dq.popleft(); comp.append((y, x))
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = y + dy, x + dx
                    if 0 <= ny < h and 0 <= nx < w and not seen[ny, nx] and alpha[ny, nx] > 0:
                        seen[ny, nx] = True; dq.append((ny, nx))
            if len(comp) < min_area:
                for y, x in comp:
                    alpha[y, x] = 0
    return alpha

# ---------- 肤色压暗 ----------
def darken_skin(im: Image.Image, strength=1.0) -> Image.Image:
    a = np.array(im).astype(np.float32)
    r, g, b, al = a[:, :, 0], a[:, :, 1], a[:, :, 2], a[:, :, 3]
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    # 皮肤: 暖色 r>g>b, 中高明度, 非奶油衬衫(高明度低色差), 非红领带(r>>g)
    skin = (al > 0) & (r > g + 8) & (g > b + 4) & (r > 85) & (r - b > 28) & (r - b < 95) \
        & ~((lum > 155) & (r - b < 48)) & ~((r > 110) & (r - g > 55))
    k = 1.0 - 0.40 * strength  # 压暗一档
    # 暗沉灰褐/尸蜡: 降明度 + 去粉(压 r 相对权重, 提 g/b 比例)
    nr = lum * k * 1.04
    ng = lum * k * 0.95
    nb = lum * k * 0.84
    # 保留原明暗结构(肌肉阴影/疤痕): 与原色按比例混合
    mix = 0.72 * strength
    a[:, :, 0] = np.where(skin, r * (1 - mix) + nr * mix, r)
    a[:, :, 1] = np.where(skin, g * (1 - mix) + ng * mix, g)
    a[:, :, 2] = np.where(skin, b * (1 - mix) + nb * mix, b)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")

# ---------- 归一化 ----------
def normalize(pose: Image.Image, scale: float) -> Image.Image:
    """翻转朝右 + 缩放 + 脚锚点对齐到画布。返回 192x128。"""
    im = pose.transpose(Image.FLIP_LEFT_RIGHT)
    bbox = im.getchannel("A").getbbox()
    im = im.crop(bbox)
    nw, nh = max(1, round(im.width * scale)), max(1, round(im.height * scale))
    im = im.resize((nw, nh), Image.NEAREST)
    # 脚锚点: 底部 6% 行 alpha 质心 x
    arr = np.array(im)[:, :, 3]
    foot_rows = arr[int(nh * 0.94):, :]
    xs = np.where(foot_rows > 0)[1]
    foot_x = float(xs.mean()) if len(xs) else nw / 2
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    canvas.alpha_composite(im, (round(ANCHOR_X - foot_x), GROUND_Y - nh))
    return canvas

def transform(frame: Image.Image, dx=0.0, dy=0.0, rot=0.0, shear=0.0, squash=1.0) -> Image.Image:
    """绕脚锚点微变换: 位移/倾斜/剪切/挤压, 最近邻保像素感。"""
    if dx == dy == rot == shear == 0 and squash == 1.0:
        return frame.copy()
    # 先挤压+剪切(以地面为基准)
    im = frame
    if squash != 1.0 or shear != 0.0:
        # x' = x + shear*(GROUND_Y-y); y' = GROUND_Y-(GROUND_Y-y)*squash
        im = im.transform((W, H), Image.AFFINE,
                          (1, -shear, shear * GROUND_Y, 0, 1.0 / squash, GROUND_Y * (1 - 1.0 / squash)),
                          resample=Image.NEAREST)
    if rot != 0.0:
        im = im.rotate(rot, resample=Image.NEAREST, center=(ANCHOR_X, GROUND_Y))
    if dx or dy:
        out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        out.alpha_composite(im, (round(dx), round(dy)))
        im = out
    return im

def rim_masks(frame: Image.Image):
    a = np.array(frame)[:, :, 3] > 0
    left = np.zeros_like(a); right = np.zeros_like(a)
    left[:, 1:] = a[:, 1:] & ~a[:, :-1]
    left[:, 0] = a[:, 0]
    right[:, :-1] = a[:, :-1] & ~a[:, 1:]
    right[:, -1] = a[:, -1]
    # 边缘向内扩 1px 增强可读
    for m in (left, right):
        m[:, 1:] |= m[:, :-1] & a[:, 1:]
    def to_img(m):
        out = np.zeros((H, W, 4), np.uint8)
        out[m] = (255, 255, 255, 255)
        return Image.fromarray(out, "RGBA")
    return to_img(left), to_img(right)

def blade_anchor(frame: Image.Image):
    """主挥砍刃: 朝右, 取上半身最右 alpha 像素为刀尖, 向内 26px 为刀根。"""
    a = np.array(frame)[:, :, 3] > 0
    ys, xs = np.where(a & (np.arange(H)[:, None] < GROUND_Y - 18))
    if len(xs) == 0:
        return None
    i = int(np.argmax(xs + (GROUND_Y - ys) * 0.15))
    tip = [int(xs[i]), int(ys[i])]
    base = [max(0, tip[0] - 26), min(H - 1, tip[1] + 6)]
    return {"base_px": base, "tip_px": tip, "method": "boss auto: farthest upper alpha pixel"}

# ---------- 切格 ----------
def load_poses():
    poses = {}
    sheet = Image.open(os.path.join(ROOT, "boss-design-sheet.png")).convert("RGB")
    cols = [(35, 511), (537, 1011), (1037, 1511), (1535, 2013)]
    rows = [(144, 640), (675, 1139), (1173, 1636), (1670, 2145)]
    names = [["idle", "guard", "slash", "heavy"],
             ["thrust", "block", "parry", "sidestep"],
             ["hit", "break", "down", "getup"], ["death"]]
    for r, row in enumerate(rows):
        for c, (x0, x1) in enumerate(cols):
            if c >= len(names[r]):
                continue
            cell = sheet.crop((x0, row[0], x1, row[1]))
            poses[names[r][c]] = darken_skin(cutout(cell, 58), 1.0)
    # 变身图 4x2 格 512x512: suit/tie/turn/swell/burst/grab/guard2
    ts = Image.open(os.path.join(ROOT, "boss-transform-sheet.png")).convert("RGB")
    tnames = ["suit", "tie", "turn", "swell", "burst", "grab", "guard2"]
    for i, n in enumerate(tnames):
        x0, y0 = (i % 4) * 512, (i // 4) * 512
        cell = ts.crop((x0, y0, x0 + 512, y0 + 512))
        poses[n] = darken_skin(cutout(cell, 4), 0.45)  # 变身图肤色已较暗, 轻压对齐
    return poses

# 战斗姿态统一缩放: idle 体高 403px -> 92px(2.2m/0.024)
COMBAT_SCALE = 92.0 / 403.0
# 变身图体高约 430px
TRANSFORM_SCALE = 92.0 / 430.0

# 序列编排: (姿态, dx, dy, rot, shear, squash)  dx 正=朝敌人(右)突进
def seq(*items):
    return [dict(pose=p, dx=dx, dy=dy, rot=rot, shear=sh, squash=sq)
            for p, dx, dy, rot, sh, sq in items]

SEQUENCES = {
    "idle": seq(("idle", 0, 0, 0, 0, 1.0), ("idle", 0, 0, 0, 0.01, 0.995)),
    "stance": seq(*[("guard", 0, d, 0, s, q) for d, s, q in
                    [(0, 0, 1.0), (0, .01, .997), (1, .015, .994), (1, .01, .997)] * 3]),
    "guard": seq(("guard", 0, 0, 0, 0, 1.0), ("block", -2, 0, 0, -0.02, 0.99),
                 ("block", -3, 1, 0, -0.03, 0.985), ("block", -2, 1, 0, -0.02, 0.99),
                 ("guard", 0, 0, 0, 0, 1.0)),
    "slash": seq(("guard", -3, 0, 1.5, -0.03, 1.0), ("guard", -4, 1, 2.5, -0.05, 0.99),
                 ("slash", 2, 0, -2, 0.04, 1.0), ("slash", 6, 0, -3.5, 0.07, 0.99),
                 ("slash", 8, 1, -4, 0.08, 0.985), ("slash", 8, 1, -3, 0.06, 0.99),
                 ("slash", 7, 1, -2, 0.04, 0.995), ("guard", 4, 0, -1, 0.02, 1.0),
                 ("guard", 2, 0, 0, 0.01, 1.0), ("guard", 1, 0, 0, 0, 1.0),
                 ("guard", 0, 0, 0, 0, 1.0), ("guard", 0, 0, 0, 0, 1.0)),
    "heavy": seq(("guard", -2, 0, 1, -0.02, 1.0), ("heavy", -3, -1, 2, -0.03, 1.01),
                 ("heavy", -3, -2, 3, -0.04, 1.015), ("heavy", -2, -2, 3.5, -0.04, 1.02),
                 ("heavy", -1, -1, 2.5, -0.02, 1.01), ("slash", 3, 0, -3, 0.05, 1.0),
                 ("slash", 7, 1, -5, 0.09, 0.98), ("slash", 9, 2, -6, 0.10, 0.97),
                 ("slash", 9, 2, -5, 0.08, 0.98), ("slash", 8, 2, -4, 0.06, 0.99),
                 ("guard", 5, 1, -2, 0.03, 0.995), ("guard", 3, 0, -1, 0.01, 1.0)),
    "heavyhit": seq(("slash", 9, 2, -6, 0.10, 0.97), ("slash", 10, 3, -7, 0.11, 0.96),
                     ("slash", 10, 3, -6, 0.09, 0.97), ("slash", 9, 3, -5, 0.07, 0.98),
                     ("guard", 7, 2, -3, 0.05, 0.99), ("guard", 6, 1, -2, 0.03, 0.995),
                     ("guard", 5, 1, -1.5, 0.02, 1.0), ("guard", 4, 0, -1, 0.01, 1.0),
                     ("guard", 3, 0, 0, 0, 1.0), ("guard", 2, 0, 0, 0, 1.0),
                     ("guard", 1, 0, 0, 0, 1.0), ("guard", 0, 0, 0, 0, 1.0)),
    "heavymiss": seq(("slash", 9, 2, -6, 0.10, 0.97), ("slash", 12, 3, -8, 0.13, 0.96),
                      ("slash", 13, 4, -9, 0.14, 0.95), ("slash", 13, 4, -8, 0.12, 0.96),
                      ("break", 11, 3, -5, 0.08, 0.97), ("break", 10, 3, -4, 0.06, 0.98),
                      ("guard", 8, 2, -3, 0.04, 0.99), ("guard", 6, 1, -2, 0.03, 0.995),
                      ("guard", 5, 1, -1, 0.02, 1.0), ("guard", 3, 0, -1, 0.01, 1.0),
                      ("guard", 2, 0, 0, 0, 1.0), ("guard", 0, 0, 0, 0, 1.0)),
    "heavyparried": seq(("slash", 6, 1, -4, 0.06, 0.99), ("parry", 2, 0, 3, -0.05, 1.0),
                         ("break", -3, 0, 6, -0.09, 1.0), ("break", -5, 1, 7, -0.10, 0.99),
                         ("break", -6, 1, 6, -0.09, 0.99), ("break", -5, 2, 5, -0.07, 0.98),
                         ("guard", -4, 2, 3, -0.05, 0.99), ("guard", -3, 1, 2, -0.03, 0.995),
                         ("guard", -2, 1, 1, -0.02, 1.0), ("guard", -1, 0, 0, -0.01, 1.0),
                         ("guard", 0, 0, 0, 0, 1.0), ("guard", 0, 0, 0, 0, 1.0)),
    "parry": seq(("guard", 0, 0, 0, 0, 1.0), ("parry", 2, -1, -2, 0.03, 1.0),
                  ("parry", 4, -1, -3, 0.05, 0.995), ("parry", 4, 0, -2, 0.04, 0.99),
                  ("block", 2, 0, -1, 0.02, 0.99), ("block", 1, 1, 0, 0, 0.99),
                  ("guard", 1, 0, 0, 0.01, 1.0), ("guard", 0, 0, 0, 0, 1.0),
                  ("guard", 0, 0, 0, 0, 1.0), ("guard", 0, 0, 0, 0, 1.0),
                  ("guard", 0, 0, 0, 0, 1.0), ("guard", 0, 0, 0, 0, 1.0)),
    "sidestep": seq(("guard", 0, 0, 0, 0, 1.0), ("sidestep", -3, 1, 3, -0.04, 0.98),
                     ("sidestep", -7, 2, 5, -0.07, 0.96), ("sidestep", -10, 2, 6, -0.08, 0.95),
                     ("sidestep", -12, 2, 5, -0.07, 0.96), ("sidestep", -13, 3, 4, -0.05, 0.97),
                     ("sidestep", -13, 3, 3, -0.04, 0.98), ("guard", -12, 2, 2, -0.03, 0.99),
                     ("guard", -11, 1, 1, -0.02, 0.995), ("guard", -10, 1, 0, -0.01, 1.0),
                     ("guard", -10, 0, 0, 0, 1.0), ("guard", -10, 0, 0, 0, 1.0)),
    "thrust": seq(("guard", -3, 0, 2, -0.04, 1.0), ("thrust", 2, 0, -2, 0.04, 0.995),
                   ("thrust", 7, 0, -3.5, 0.07, 0.99), ("thrust", 9, 1, -4, 0.08, 0.985),
                   ("guard", 5, 0, -2, 0.03, 0.995), ("guard", 2, 0, 0, 0.01, 1.0)),
    "counter": seq(("parry", 3, -1, -3, 0.05, 0.995), ("slash", 6, 0, -4, 0.07, 0.99),
                    ("slash", 9, 1, -5, 0.09, 0.98), ("slash", 10, 1, -5, 0.08, 0.98),
                    ("slash", 9, 1, -4, 0.06, 0.99), ("guard", 6, 0, -2, 0.03, 0.995),
                    ("guard", 3, 0, -1, 0.01, 1.0), ("guard", 1, 0, 0, 0, 1.0)),
    "break": seq(("break", -2, 0, 5, -0.07, 1.0), ("break", -5, 1, 7, -0.10, 0.99),
                  ("break", -7, 2, 8, -0.11, 0.98), ("break", -8, 3, 7, -0.10, 0.97),
                  ("break", -8, 3, 6, -0.08, 0.98), ("guard", -6, 2, 4, -0.06, 0.99),
                  ("guard", -4, 1, 2, -0.03, 0.995), ("guard", -2, 0, 1, -0.01, 1.0)),
    "walk": seq(*[("idle", 0, d, r, s, q) for d, r, s, q in
                  [(0, 0, 0, 1.0), (-1, 1, -0.02, 0.99), (0, 0, 0, 1.0), (-1, -1, 0.02, 0.99)] * 2]),
    "hit": seq(("hit", -2, 0, 4, -0.05, 1.0), ("hit", -5, 1, 6, -0.08, 0.99),
                ("hit", -6, 2, 6, -0.08, 0.98), ("guard", -4, 1, 3, -0.04, 0.99)),
    "down": seq(("break", -3, 2, 8, -0.10, 0.97), ("down", -2, 6, 4, -0.05, 0.95),
                 ("down", 0, 2, 1, -0.02, 0.98), ("down", 0, 0, 0, 0, 1.0)),
    "getup": seq(("getup", 0, 2, 2, -0.03, 0.98), ("getup", 0, 0, 1, -0.02, 0.99),
                  ("idle", 0, 1, 1, -0.01, 0.995), ("guard", 0, 0, 0, 0, 1.0)),
    "death": seq(("down", 0, 4, 3, -0.04, 0.96), ("death", 0, 2, 1, -0.02, 0.98),
                  ("death", 0, 0, 0, 0, 1.0), ("death", 0, 0, 0, 0, 1.0)),
}
# 常服/变身序列(独立命名, 不进 FRAME_N)
SUIT_SEQUENCES = {
    "suit-idle": seq(("suit", 0, 0, 0, 0, 1.0), ("suit", 0, 0, 0, 0.008, 0.997),
                     ("suit", 0, 1, 0, 0.012, 0.994), ("suit", 0, 0, 0, 0.008, 0.997)),
    "suit-tie": seq(("suit", 0, 0, 0, 0, 1.0), ("tie", 0, 0, 0, 0.01, 0.997),
                    ("tie", 0, 1, 0, 0.015, 0.994), ("tie", 0, 0, 0, 0.01, 0.997),
                    ("suit", 0, 0, 0, 0, 1.0)),
    "transform": seq(
        ("suit", 0, 0, 0, 0, 1.0), ("suit", 0, 0, -1, 0.01, 0.998),
        ("turn", 1, 0, -2, 0.03, 0.995), ("turn", 2, 1, -3, 0.05, 0.99),
        ("turn", 3, 1, -4, 0.06, 0.99), ("swell", 3, 0, -4, 0.06, 1.01),
        ("swell", 4, -1, -5, 0.08, 1.025), ("swell", 4, -1, -5, 0.09, 1.04),
        ("burst", 5, -1, -6, 0.10, 1.03), ("burst", 6, 0, -7, 0.11, 1.02),
        ("burst", 6, 1, -6, 0.10, 1.01), ("grab", 5, 0, -4, 0.07, 1.0),
        ("grab", 4, 0, -3, 0.05, 1.0), ("guard2", 2, 0, -2, 0.03, 1.0),
        ("guard", 0, 0, 0, 0, 1.0), ("guard", 0, 0, 0, 0, 1.0)),
}

def main():
    poses = load_poses()
    base = {}
    for name, pose in poses.items():
        scale = TRANSFORM_SCALE if name in ("suit", "tie", "turn", "swell", "burst", "grab", "guard2") else COMBAT_SCALE
        base[name] = normalize(pose, scale)
    anchors = {}
    total = 0
    all_seqs = {**SEQUENCES, **SUIT_SEQUENCES}
    for act, frames in all_seqs.items():
        for i, f in enumerate(frames):
            img = transform(base[f["pose"]], f["dx"], f["dy"], f["rot"], f["shear"], f["squash"])
            name = f"btp-boss-{act}-{i}"
            img.save(os.path.join(ASSETS, name + ".png"))
            rl, rr = rim_masks(img)
            rl.save(os.path.join(ASSETS, name + "-riml.png"))
            rr.save(os.path.join(ASSETS, name + "-rimr.png"))
            if act in ("slash", "heavy", "heavyhit", "heavymiss", "heavyparried",
                       "thrust", "counter", "parry"):
                ba = blade_anchor(img)
                if ba:
                    anchors[name] = ba
            total += 1
    with open(os.path.join(ASSETS, "boss_blade_anchors.json"), "w") as fh:
        json.dump({"anchors": anchors}, fh, indent=1)
    print(f"frames={total} anchors={len(anchors)}")
    # 压暗对照: 原设计 idle 格 vs 压暗归一化帧
    sheet = Image.open(os.path.join(ROOT, "boss-design-sheet.png")).convert("RGB")
    before = sheet.crop((35, 144, 511, 640)).resize((238, 248), Image.NEAREST)
    after = base["idle"].resize((384, 256), Image.NEAREST)
    comp = Image.new("RGB", (238 + 384 + 12, 280), (18, 22, 30))
    comp.paste(before, (0, 24))
    comp.paste(after, (250, 24), after)
    d = ImageDraw.Draw(comp)
    d.text((8, 6), "BEFORE pale pink skin", fill=(230, 220, 200))
    d.text((258, 6), "AFTER darkened grey-brown", fill=(230, 220, 200))
    comp.save(os.path.join(ROOT, "boss-skin-compare.png"))
    # 帧表拼图: 每动作一行抽帧
    acts = list(SEQUENCES.keys())
    cell_w, cell_h = 150, 104
    cols = 6
    sheet2 = Image.new("RGB", (cols * cell_w + 110, len(acts) * cell_h), (24, 30, 40))
    d2 = ImageDraw.Draw(sheet2)
    for r, act in enumerate(acts):
        d2.text((6, r * cell_h + 44), act, fill=(240, 230, 210))
        frames = SEQUENCES[act]
        picks = [round(i * (len(frames) - 1) / (cols - 1)) for i in range(cols)]
        for c, fi in enumerate(picks):
            f = frames[fi]
            img = transform(base[f["pose"]], f["dx"], f["dy"], f["rot"], f["shear"], f["squash"])
            img = img.resize((144, 96), Image.NEAREST)
            sheet2.paste(img, (110 + c * cell_w, r * cell_h + 4), img)
    sheet2.save(os.path.join(ROOT, "boss-frames-sheet.png"))
    # 常服站立图
    suit = base["suit"].resize((576, 384), Image.NEAREST)
    bg = Image.new("RGB", (576, 384), (24, 30, 40))
    bg.paste(suit, (0, 0), suit)
    bg.save(os.path.join(ROOT, "boss-suit-stand.png"))

if __name__ == "__main__":
    main()
