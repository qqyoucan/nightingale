#!/usr/bin/env python3
"""清道夫三型帧生成(Hao 2026-12-24 19:34 直接接入)。

来源 scavenger-types-sheet.png: 白甲盾型/脉冲步枪型/电弧长枪型, 各 9 关键姿态。
流程同 BOSS: 切格->去底->翻转朝右->归一化 160x112 脚锚点(80,104)
->按主角 manifest 17 类/145 帧位+death 编排->轮廓掩模+武器锚点。
盾面 POLICE 字样清除, 换公司徽记(圆环+竖杠)+编号条。远程型加 reload/charge。
输出 assets/btp-scav{shield,pulse,arc}-<act>-<i>.png(+掩模), assets/scav_blade_anchors.json
"""
import json, os
import numpy as np
from PIL import Image, ImageDraw
import gen_boss_frames as g

g.W, g.H = 160, 112
g.ANCHOR_X, g.GROUND_Y = 80, 104
ROOT = g.ROOT; ASSETS = g.ASSETS

TYPES = ["shield", "pulse", "arc"]
POSE_NAMES = ["idle", "stance", "slash", "heavy", "block", "sidestep", "hit", "down", "death"]
# pose 别名: 编排表沿用 BOSS 姿态名
ALIAS = {"guard": "stance", "parry": "block", "break": "hit", "getup": "idle", "thrust": "slash"}

POLICE_BOX = {  # 各姿态盾面字带在格内坐标(人工框定)
    "idle": (125, 255, 222, 332), "stance": (52, 185, 142, 265),
    "slash": (92, 248, 188, 358), "heavy": (32, 278, 108, 390),
    "block": (102, 205, 188, 285), "sidestep": (82, 325, 158, 400),
    "hit": (72, 250, 178, 345),
}
def remove_police(cell: Image.Image, pose: str) -> Image.Image:
    """盾面 POLICE 字带涂为盾面底色 + 公司徽记圆环/竖杠。"""
    if pose not in POLICE_BOX:
        return cell
    x0, y0, x1, y1 = POLICE_BOX[pose]
    a = np.array(cell.convert("RGB")).astype(int)
    sub = a[y0:y1, x0:x1]
    spread = sub.max(axis=2) - sub.min(axis=2)
    lum = sub.mean(axis=2)
    mask = (spread < 24) & (lum > 30)  # 中性灰盾面/字带/字母, 排除蓝灰背景
    sample = a[max(0, y0-80):max(1, y0-10), x0:x1]
    light = sample[(sample.mean(axis=2) > 120) & (sample.max(axis=2)-sample.min(axis=2) < 30)]
    base = np.median(light, axis=0) if len(light) else np.array([165, 157, 145])
    rng = np.random.default_rng(7)
    noise = rng.integers(-16, 17, sub.shape)
    sub[mask] = np.clip(base + noise[mask], 0, 255)
    a[y0:y1, x0:x1] = sub
    img = Image.fromarray(a.astype(np.uint8))
    d = ImageDraw.Draw(img)
    cx, cy = (x0+x1)//2, (y0+y1)//2
    r = max(10, (y1-y0)//4)
    ink = (42, 46, 52)
    d.ellipse([cx-r, cy-r, cx+r, cy+r], outline=ink, width=max(3, r//4))
    d.rectangle([cx-2, cy-r, cx+2, cy+r], fill=ink)
    return img

def cutout_flood(cell):
    """只洪泛去底, 不做严格背景色清除(暗色人物身体不被吃掉)。"""
    from collections import deque
    a = np.array(cell.convert("RGB")).astype(int)
    h, w, _ = a.shape
    r, gg, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    bg = ((b > r + 6) & (b >= gg - 2) & (b < 125)) | ((r < 28) & (gg < 34) & (b < 48))
    seen = np.zeros((h, w), bool); dq = deque()
    for x in range(w):
        for y in (0, h - 1):
            if bg[y, x] and not seen[y, x]: seen[y, x] = True; dq.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if bg[y, x] and not seen[y, x]: seen[y, x] = True; dq.append((y, x))
    while dq:
        y, x = dq.popleft()
        for dy, dx in ((1,0),(-1,0),(0,1),(0,-1)):
            ny, nx = y+dy, x+dx
            if 0 <= ny < h and 0 <= nx < w and not seen[ny, nx] and bg[ny, nx]:
                seen[ny, nx] = True; dq.append((ny, nx))
    alpha = np.where(seen, 0, 255).astype(np.uint8)
    for y in range(h - 40, h):
        if (alpha[y] > 0).sum() > w * 0.55: alpha[y, :] = 0
    alpha = g._despeckle(alpha, 90)
    return Image.fromarray(np.dstack([a.astype(np.uint8), alpha]), "RGBA")

def load_type_poses(sheet, t_idx):
    poses = {}
    y_base = t_idx * 1632
    row_y = [84, 612, 1140]
    row_h = [524, 524, 492]
    col_x = [12, 516, 1020]
    for i, name in enumerate(POSE_NAMES):
        r, c = divmod(i, 3)
        cell = sheet.crop((col_x[c] + 14, y_base + row_y[r] + 14,
                           col_x[c] + 490, y_base + row_y[r] + row_h[r] - 14))
        arr = np.array(cell); arr[:52, :] = arr[0, 0]  # 姿态中文标签
        cell = Image.fromarray(arr)
        if TYPES[t_idx] == "shield" and name not in ("down", "death"):
            cell = remove_police(cell, name)
        poses[name] = cutout_flood(cell)
    for alias, real in ALIAS.items():
        poses[alias] = poses[real]
    return poses

def main():
    sheet = Image.open(os.path.join(ROOT, "scavenger-types-sheet.png")).convert("RGB")
    anchors = {}
    total = 0
    for t_idx, tname in enumerate(TYPES):
        poses = load_type_poses(sheet, t_idx)
        # 统一缩放: idle 体高 -> 76px
        idle_h = poses["idle"].getchannel("A").getbbox()
        scale = 76.0 / (idle_h[3] - idle_h[1])
        base = {n: g.normalize(p, scale) for n, p in poses.items()}
        seqs = dict(g.SEQUENCES)
        if tname == "pulse":
            seqs["reload"] = g.seq(("stance", 0, 0, 0, 0, 1.0), ("stance", -2, 1, 2, -0.03, 0.99),
                                   ("stance", -3, 2, 3, -0.04, 0.985), ("stance", -2, 1, 2, -0.03, 0.99),
                                   ("stance", 0, 0, 0, 0, 1.0), ("stance", 0, 0, 0, 0, 1.0))
            seqs["charge"] = g.seq(("heavy", 0, 0, 0, 0, 1.0), ("heavy", -1, 0, 1, -0.02, 1.0),
                                   ("heavy", -2, 1, 2, -0.03, 0.99), ("heavy", -2, 1, 2, -0.04, 0.985),
                                   ("heavy", -1, 0, 1, -0.02, 0.99), ("heavy", 0, 0, 0, 0, 1.0))
        for act, frames in seqs.items():
            for i, f in enumerate(frames):
                img = g.transform(base[f["pose"]], f["dx"], f["dy"], f["rot"], f["shear"], f["squash"])
                name = f"btp-scav{tname}-{act}-{i}"
                img.save(os.path.join(ASSETS, name + ".png"))
                rl, rr = g.rim_masks(img)
                rl.save(os.path.join(ASSETS, name + "-riml.png"))
                rr.save(os.path.join(ASSETS, name + "-rimr.png"))
                if act in ("slash", "heavy", "heavyhit", "heavymiss", "heavyparried",
                           "thrust", "counter", "parry", "charge"):
                    ba = g.blade_anchor(img)
                    if ba:
                        anchors[name] = ba
                total += 1
        # 帧表抽样拼图
        acts = ["idle", "stance", "slash", "heavy", "block", "sidestep", "hit", "down", "death"]
        sh = Image.new("RGB", (3 * 170, 3 * 120), (24, 30, 40))
        for i, act in enumerate(acts):
            img = base[act].resize((160, 112), Image.NEAREST)
            sh.paste(img, ((i % 3) * 170 + 5, (i // 3) * 120 + 4), img)
        sh.save(os.path.join(ROOT, f"scav-{tname}-poses.png"))
    with open(os.path.join(ASSETS, "scav_blade_anchors.json"), "w") as fh:
        json.dump({"anchors": anchors}, fh, indent=1)
    print(f"frames={total} anchors={len(anchors)}")

if __name__ == "__main__":
    main()
