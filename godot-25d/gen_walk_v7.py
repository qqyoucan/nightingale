#!/usr/bin/env python3
# [护栏 Hao 2026-12-24] 人物帧大包已接入, 禁止旧生成器覆盖新素材。
# 确需回滚旧帧时用 assets-characters-v1/backup-old-assets/ 备份, 不要重跑本脚本;
# 实在要跑须显式 NIGHTINGALE_ALLOW_OLD_CHAR_GEN=1 并先备份 assets/。
import os as _os
if _os.environ.get("NIGHTINGALE_ALLOW_OLD_CHAR_GEN") != "1":
    raise SystemExit("已拦截: 旧人物生成器禁止覆盖人物帧大包素材 (见 docs/10_人物帧接入.md)")
"""《夜莺》v7 走路重做：关节步态帧（主角 + 路人）。

根因（Hao 22:34 判周边瑕疵/贴图感/双脚不交替）：
- 旧主角以 19x42 剪影放大重绘，外套下摆盖到脚踝，双腿是整块，
  8 帧脚掌全部平放，没有前摆/支撑/后蹬相位；
- 交叉淡化 ghost 层把下一帧叠在当前帧上（alpha 至 0.55），
  边缘双影 = 周边瑕疵主因（main.gd 已同步去掉 ghost）；
- 眼睛层带半透明光晕像素（alpha 50/70/200）。

本脚本按真实步态轨迹逐帧绘制（硬 alpha，无半透明、无孤立像素）：
- 每条腿一个完整周期：支撑期 60% 脚掌贴地由前向后匀速移动
  （脚跟触地→全掌支撑→脚尖蹬离），摆动期 40% 抬脚前摆
  （膝弯曲、脚尖下垂→前伸准备触地），左右腿相位差半周期；
- 双骨 IK 求膝（膝朝前），摆臂与同侧腿反相，身体起伏双支撑最低、
  单支撑最高，外套前后摆片/围巾尾随步态滞后摆动；
- 主角外套下摆收到膝上并前后分片，双腿全程可见。
"""
import math
from PIL import Image, ImageDraw


def C(r, g, b):
    return (r, g, b, 255)


def limb(d, a, b, color, w):
    d.line([a, b], fill=color, width=w)
    r = w / 2.0
    for p in (a, b):
        d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=color)


def ik(hip, foot, l1, l2):
    """双骨 IK，膝朝前（+x）。"""
    dx, dy = foot[0] - hip[0], foot[1] - hip[1]
    dist = min(math.hypot(dx, dy), l1 + l2 - 0.01)
    ang = math.atan2(dy, dx)
    cos_a = max(-1.0, min(1.0, (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist)))
    a = ang - math.acos(cos_a)  # 膝在髋-脚连线前方
    return (hip[0] + l1 * math.cos(a), hip[1] + l1 * math.sin(a))


def foot_traj(p, amp, lift):
    """返回 (相对髋 x, 抬脚高度, 脚掌状态)。p: 该腿周期相位 0..1。
    p=0 脚跟触地（最前），支撑期贴地后移，p=0.6 脚尖蹬离，
    摆动期抬脚前摆，p→1 回到触地。"""
    if p < 0.6:
        u = p / 0.6
        x = amp * (1 - 2 * u)
        state = "heel" if p < 0.09 else ("toe" if p > 0.48 else "flat")
        return x, 0.0, state
    u = (p - 0.6) / 0.4
    x = amp * (-1 + 2 * (u * u * (3 - 2 * u) * 0.35 + u * 0.65))
    h = math.sin(math.pi * min(1.0, u * 1.12)) * lift
    return x, h, "swing"


def draw_leg(d, hip, p, amp, lift, ground_y, l1, l2, thigh_c, shin_c,
             boot_c, w_thigh, w_shin, foot_len):
    fx_off, fh, state = foot_traj(p, amp, lift)
    ankle = (hip[0] + fx_off, ground_y - fh)
    knee = ik(hip, ankle, l1, l2)
    limb(d, hip, knee, thigh_c, w_thigh)
    limb(d, knee, ankle, shin_c, w_shin)
    # 脚掌：状态决定脚跟/脚尖高度
    heel = (ankle[0] - foot_len * 0.32, ground_y - fh)
    toe = (ankle[0] + foot_len * 0.72, ground_y - fh)
    if state == "heel":      # 脚跟先触地，脚尖翘起
        toe = (toe[0], toe[1] - foot_len * 0.34)
        heel = (heel[0], ground_y)
    elif state == "toe":     # 脚跟抬起，脚尖蹬地
        heel = (heel[0] - 0.5, ground_y - foot_len * 0.42)
        toe = (toe[0] - foot_len * 0.18, ground_y)
    elif state == "swing":   # 摆动脚尖自然下垂
        toe = (toe[0] - foot_len * 0.1, toe[1] + foot_len * 0.22)
    limb(d, heel, toe, boot_c, max(2, w_shin - 2))
    limb(d, ankle, (ankle[0], ankle[1] + foot_len * 0.28), boot_c, w_shin - 1)
    return ankle, knee, state


def draw_arm(d, shoulder, swing, length, upper_c, fore_c, skin_c, w=4, hand_r=1.4):
    """swing: -1..1 手前后位置（与同侧腿反相由调用方保证）。"""
    hand = (shoulder[0] + swing * length * 0.52,
            shoulder[1] + length * (0.94 - abs(swing) * 0.10))
    elbow = ((shoulder[0] + hand[0]) / 2 - length * 0.10,
             (shoulder[1] + hand[1]) / 2 + length * 0.04)
    limb(d, shoulder, elbow, upper_c, w)
    limb(d, elbow, hand, fore_c, w - 1)
    d.rectangle([hand[0] - hand_r, hand[1] - hand_r, hand[0] + hand_r,
                 hand[1] + hand_r], fill=skin_c)
    return hand


def cleanup(img):
    """去孤立像素、alpha 二值化、透明处 RGB 清零（防边缘杂色）。"""
    px = img.load()
    w, h = img.size
    for _ in range(3):
        kill = []
        for y in range(h):
            for x in range(w):
                if px[x, y][3] == 0:
                    continue
                n = sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                        if 0 <= x + dx < w and 0 <= y + dy < h
                        and px[x + dx, y + dy][3] > 0)
                if n == 0:
                    kill.append((x, y))
        if not kill:
            break
        for x, y in kill:
            px[x, y] = (0, 0, 0, 0)
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255) if a > 127 else (0, 0, 0, 0)
    return img


# ---------------- 主角 46x84 ----------------
COAT_D, COAT_M, COAT_L = C(25, 31, 43), C(37, 46, 63), C(55, 67, 89)
COAT_FAR = C(19, 24, 34)
INNER = C(28, 50, 56)
SKIN, SKIN_D = C(166, 126, 100), C(126, 92, 70)
HAIR, HAIR_L = C(22, 19, 22), C(50, 42, 47)
SCARF, SCARF_D, SCARF_L = C(32, 78, 175), C(21, 50, 118), C(70, 118, 205)
BELT, BUCKLE = C(72, 50, 33), C(148, 138, 108)
PACK, PACK_D = C(50, 56, 48), C(34, 40, 34)
TROU, TROU_FAR = C(56, 64, 82), C(33, 38, 52)
BOOT, SHEATH, WRAP = C(26, 26, 32), C(28, 28, 36), C(30, 70, 160)
EYE = C(70, 230, 150)


def hero_frame(f):
    W, H = 46, 84
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ph = f / 8.0
    bob = -1.3 * abs(math.sin(2 * math.pi * ph))       # 单支撑最高
    hip = (24.0, 48.0 + bob)
    sh = (26.0, 25.0 + bob)                            # 肩（躯干微前倾）
    ground = 81.0
    lag = math.sin(2 * math.pi * ph - 0.9)             # 衣摆/围巾滞后

    # 远侧手臂（与近侧腿同相摆动）+ 远侧腿
    draw_arm(d, (sh[0] - 2, sh[1] + 1),
             math.cos(2 * math.pi * (ph + 0.5)), 19,
             COAT_FAR, COAT_FAR, SKIN_D, 4)
    draw_leg(d, (hip[0] - 1, hip[1]), (ph + 0.5) % 1.0, 13, 6.5,
             ground, 17, 17, TROU_FAR, TROU_FAR, BOOT, 5, 4, 7)

    # 围巾尾（背后飘，逐节波浪）
    pts = []
    for i in range(7):
        t = i / 6.0
        pts.append((21 - t * 8 + math.sin(2 * math.pi * ph - t * 2.4) * 2.2 * t,
                    20 + bob + t * 14))
    for i in range(len(pts) - 1):
        limb(d, pts[i], pts[i + 1], SCARF if i % 2 == 0 else SCARF_D,
             4 if i < 4 else 3)
    # 背包
    d.rounded_rectangle([12, 23 + bob, 20, 43 + bob], 3, fill=PACK)
    d.rectangle([12, 23 + bob, 20, 28 + bob], fill=PACK_D)
    d.rectangle([14, 35 + bob, 17, 39 + bob], fill=SCARF_D)   # 蓝补丁
    limb(d, (19, 24 + bob), (27, 36 + bob), BELT, 3)          # 斜肩带

    # 太刀：鞘向后下斜（实线）、柄在腰前蓝缠绳
    limb(d, (29, 43 + bob), (13, 52 + bob + lag * 1.2), SHEATH, 3)
    d.ellipse([20, 45 + bob, 23, 48 + bob], fill=WRAP)        # 鞘绳结
    limb(d, (30, 42 + bob), (37, 37.5 + bob), WRAP, 2)
    d.ellipse([28.5, 40 + bob, 31.5, 43 + bob], fill=BUCKLE)  # 镡

    # 躯干外套
    d.polygon([(19, 22 + bob), (29, 22 + bob), (31, 44 + bob),
               (19, 45 + bob)], fill=COAT_M)
    d.polygon([(19, 22 + bob), (23, 22 + bob), (22, 45 + bob),
               (19, 45 + bob)], fill=COAT_D)                  # 背面暗
    d.polygon([(27, 23 + bob), (30, 24 + bob), (29, 36 + bob),
               (26, 34 + bob)], fill=INNER)                   # 内搭 V
    d.polygon([(29, 22 + bob), (31, 44 + bob), (29, 44 + bob),
               (27.5, 23 + bob)], fill=COAT_L)                # 前襟受光
    d.rectangle([19, 41 + bob, 31, 44 + bob], fill=BELT)
    d.rectangle([27, 41 + bob, 30, 44 + bob], fill=BUCKLE)

    # 外套下摆前后分片（膝上，中间露腿），随步态滞后摆
    d.polygon([(19, 44 + bob), (24, 44 + bob),
               (21 + lag * 2.2, 58 + bob), (15 + lag * 2.6, 56 + bob)],
              fill=COAT_D)                                    # 后摆
    d.polygon([(26, 44 + bob), (31, 44 + bob),
               (33 - lag * 1.6, 57 + bob), (27.5 - lag * 1.2, 58 + bob)],
              fill=COAT_M)                                    # 前摆
    limb(d, (31, 45 + bob), (32.4 - lag * 1.6, 56.5 + bob), COAT_L, 2)

    # 近侧腿（在前摆片内侧可见全程）
    draw_leg(d, hip, ph, 13, 6.5, ground, 17, 17,
             TROU, TROU, BOOT, 5, 4, 7)

    # 颈部围巾环 + 胸前垂片
    d.polygon([(20, 17 + bob), (30, 17 + bob), (31, 22 + bob),
               (20, 23 + bob)], fill=SCARF)
    d.polygon([(20, 17 + bob), (30, 17 + bob), (30, 19 + bob),
               (20, 19 + bob)], fill=SCARF_L)
    d.polygon([(27, 22 + bob), (30, 22 + bob),
               (30 + lag, 30 + bob), (27 + lag * 0.6, 30 + bob)],
              fill=SCARF_D)

    # 头：侧脸（鼻/下颌）+ 发型
    hy = bob
    d.polygon([(22, 4 + hy), (29, 3 + hy), (31, 7 + hy), (33, 11 + hy),
               (31.5, 12.5 + hy), (32, 14.5 + hy), (29, 17.5 + hy),
               (24, 17 + hy), (21.5, 12 + hy)], fill=SKIN)
    d.polygon([(21, 10 + hy), (21.5, 3 + hy), (27, 1.5 + hy),
               (31, 4 + hy), (30, 8 + hy), (27, 6.5 + hy),
               (25, 9 + hy), (24, 15 + hy), (21.5, 16 + hy)],
              fill=HAIR)
    limb(d, (23, 3.5 + hy), (28, 2.8 + hy), HAIR_L, 2)
    d.rectangle([30, 9.5 + hy, 31, 10 + hy], fill=EYE)        # 绿眼（硬边）
    d.rectangle([25, 11 + hy, 26.5, 13.5 + hy], fill=SKIN_D)  # 耳

    # 近侧手臂（与近侧腿反相）+ 蓝袖口
    hand = draw_arm(d, sh, math.cos(2 * math.pi * ph), 19,
                    COAT_M, COAT_L, SKIN, 5)
    d.ellipse([hand[0] - 1.9, hand[1] - 4.2, hand[0] + 1.9, hand[1] - 1.4],
              fill=SCARF)
    d.ellipse([hand[0] - 1.4, hand[1] - 1.4, hand[0] + 1.4, hand[1] + 1.4],
              fill=SKIN)
    return cleanup(img)


def rim_masks(img, cx):
    """左右轮廓掩模：只取最外 1px 边缘，按中心分左右。"""
    W, H = img.size
    a = img.getchannel("A").load()
    riml = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rimr = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for y in range(H):
        xs = [x for x in range(W) if a[x, y] > 0]
        if not xs:
            continue
        for x in xs:
            if x == xs[0] or a[x - 1, y] == 0:
                if x < cx:
                    riml.putpixel((x, y), (255, 255, 255, 255))
            if x == xs[-1] or a[x + 1, y] == 0:
                if x >= cx:
                    rimr.putpixel((x, y), (255, 255, 255, 255))
            if y == 0 or a[x, y - 1] == 0:
                (riml if x < cx else rimr).putpixel((x, y), (255, 255, 255, 255))
    return riml, rimr


# ---------------- 路人 ----------------
def npc_frame(kind, f):
    small = kind == "child"
    W, H = (20, 32) if small else (26, 44)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ph = f / 8.0
    s = 0.72 if small else 1.0
    bob = -0.8 * abs(math.sin(2 * math.pi * ph)) * s
    coats = {"man": C(36, 44, 60), "woman": C(70, 38, 48),
             "old": C(56, 48, 38), "teen": C(28, 60, 62),
             "pusher": C(50, 56, 38), "child": C(120, 70, 40)}
    coat = coats[kind]
    coat_d = tuple(int(v * 0.62) for v in coat[:3]) + (255,)
    pants = C(54, 60, 76)
    pants_far = C(34, 38, 52)
    skin = C(150, 112, 88)
    hair = C(16, 14, 18)
    ground = H - 2.0
    hipx = W * 0.46
    hip = (hipx, H * 0.55 + bob)
    lean = {"man": 1.0, "woman": 0.6, "old": 3.4, "teen": 1.6,
            "pusher": 3.0, "child": 0.8}[kind] * s
    sh = (hipx + lean, H * 0.30 + bob)
    amp = (3.4 if kind == "old" else 5.6) * s
    lift = (1.6 if kind == "old" else 3.4) * s
    l1 = l2 = (ground - hip[1]) * 0.54

    if kind != "pusher":
        draw_arm(d, (sh[0] - 1, sh[1] + 1),
                 math.cos(2 * math.pi * (ph + 0.5)), 11 * s,
                 coat_d, coat_d, skin, 3, hand_r=1.05)
    draw_leg(d, (hip[0] - 0.6, hip[1]), (ph + 0.5) % 1.0, amp, lift,
             ground, l1, l2, pants_far, pants_far, C(12, 12, 14),
             4, 3, 4.0 * s)
    # 躯干
    d.polygon([(sh[0] - 3.4 * s, sh[1] - 2), (sh[0] + 3.2 * s, sh[1] - 2),
               (hip[0] + 3.6 * s, hip[1] + 2), (hip[0] - 3.8 * s, hip[1] + 2)],
              fill=coat)
    if kind == "woman":  # 裙摆到膝上，腿可见
        lag = math.sin(2 * math.pi * ph - 0.9)
        d.polygon([(hip[0] - 3.8, hip[1]), (hip[0] + 3.6, hip[1]),
                   (hip[0] + 5 + lag, hip[1] + 7), (hip[0] - 5.4 + lag, hip[1] + 7)],
                  fill=coat)
    if kind == "teen":   # 背包
        d.rounded_rectangle([sh[0] - 6.5, sh[1], sh[0] - 2.5, hip[1] + 1],
                            2, fill=C(90, 60, 30))
    draw_leg(d, hip, ph, amp, lift, ground, l1, l2,
             pants, pants, C(12, 12, 14), 4, 3, 4.0 * s)
    # 头
    hr = (3.6 if small else 3.4)
    hx, hy = sh[0] + lean * 0.7 + 1, sh[1] - hr - 1.6
    d.rectangle([hx - 1.4, hy + hr - 1, hx + 1.2, sh[1] + 1], fill=skin)
    d.ellipse([hx - hr, hy - hr, hx + hr, hy + hr], fill=skin)
    if kind == "woman":  # 长发垂背
        d.polygon([(hx - hr, hy - hr), (hx + hr * 0.6, hy - hr),
                   (hx + hr * 0.2, hy + 1), (hx - hr * 0.4, hy + 9),
                   (hx - hr - 1.4, hy + 8)], fill=hair)
    elif kind == "teen":  # 鸭舌帽
        d.pieslice([hx - hr, hy - hr - 1, hx + hr, hy + hr], 180, 360,
                   fill=C(30, 90, 120))
        d.rectangle([hx, hy - 1.6, hx + hr + 1.8, hy - 0.2], fill=C(24, 70, 96))
    elif kind == "old":   # 帽子
        d.rectangle([hx - hr - 1, hy - hr + 0.6, hx + hr + 1.6, hy - hr + 2.2],
                    fill=C(40, 36, 30))
        d.rectangle([hx - hr + 0.6, hy - hr - 1.8, hx + hr - 0.4, hy - hr + 0.8],
                    fill=C(48, 43, 36))
    else:
        d.pieslice([hx - hr, hy - hr - 0.6, hx + hr, hy + hr], 95, 300,
                   fill=hair)
    if kind == "pusher":  # 双臂前伸扶车把
        for dy, cc in ((1.5, coat_d), (0, coat)):
            hand = (sh[0] + 9.5, hip[1] - 2 + dy)
            elbow = ((sh[0] + hand[0]) / 2, (sh[1] + hand[1]) / 2 + 2.4)
            limb(d, (sh[0], sh[1] + dy), elbow, cc, 3)
            limb(d, elbow, hand, cc, 3)
            d.ellipse([hand[0] - 1.3, hand[1] - 1.3, hand[0] + 1.3,
                       hand[1] + 1.3], fill=skin)
    elif kind == "old":   # 拄拐：拐与远侧腿同相
        hand = draw_arm(d, sh, math.cos(2 * math.pi * ph) * 0.55, 10.5,
                        coat, coat, skin, 3, hand_r=1.05)
        tip_x = hip[0] + foot_traj((ph + 0.5) % 1.0, amp, lift)[0] + 3.4
        limb(d, hand, (tip_x, ground), C(96, 74, 50), 2)
    else:
        draw_arm(d, sh, math.cos(2 * math.pi * ph), 11 * s,
                 coat, coat, skin, 3, hand_r=1.05)
        if kind == "woman":  # 挎包
            bx = hip[0] - 4.6 + math.sin(2 * math.pi * ph - 0.7) * 1.2
            d.rectangle([bx, hip[1] + 0.4, bx + 3.6, hip[1] + 3.6],
                        fill=C(96, 64, 40))
    return cleanup(img)


if __name__ == "__main__":
    for f in range(8):
        img = hero_frame(f)
        img.save(f"assets/hero2-{f}.png")
        riml, rimr = rim_masks(img, 24)
        riml.save(f"assets/hero2-riml-{f}.png")
        rimr.save(f"assets/hero2-rimr-{f}.png")
        eye = Image.new("RGBA", img.size, (0, 0, 0, 0))
        # 眼睛已画进本体；眼层只留硬边单点微光（无半透明晕）
        bob = -1.3 * abs(math.sin(2 * math.pi * f / 8.0))
        eye.putpixel((30, int(10 + bob)), EYE)
        eye.putpixel((31, int(10 + bob)), EYE)
        eye.save(f"assets/hero2-eye-{f}.png")
    for kind in ("man", "woman", "old", "teen", "pusher", "child"):
        for f in range(8):
            npc_frame(kind, f).save(f"assets/amb_{kind}-{f}.png")
    print("v7 walk frames written")
