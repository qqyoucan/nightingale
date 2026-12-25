#!/usr/bin/env python3
"""28关键姿态(Hao已通过) -> FRAME_N正式动画编排。
只做帧序/停留编排: 不旋转、不缩放、不外挂武器、不复用主角动作。
idle/stance/walk/down/getup/death 沿用Hao素材原帧不动。
接触帧对齐判定: quick strike prog0.52->slash idx6=key3; counter 0.476->idx3=key3;
heavy strike prog0.525经frame_name映射0.746->heavy idx8=key3。"""
import json, os, shutil
from PIL import Image

ROOT = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(ROOT, "assets")
KEYS = os.path.join(ASSETS, "c2npc28")
BACKUP = os.path.join(ROOT, "assets-c2npc-placeholder-backup")

# act -> [(key_act, key_idx), ...] 长度须等于FRAME_N
SEQ = {
    "slash":        [("slash", i) for i in (0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 5)],
    "thrust":       [("slash", i) for i in (0, 1, 2, 3, 4, 5)],
    "counter":      [("slash", i) for i in (0, 1, 2, 3, 3, 4, 5, 5)],
    "heavy":        [("heavy", i) for i in (0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 4, 5)],
    "heavyhit":     [("heavy", i) for i in (3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 5)],
    "heavymiss":    [("heavy", i) for i in (3, 3, 4, 4, 4, 4, 4, 4, 5, 5, 5, 5)],
    "heavyparried": [("heavy", i) for i in (3, 2, 2, 1, 1, 0, 0, 0, 5, 5, 5, 5)],
    "parry":        [("guard", i) for i in (0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3)],
    "guard":        [("guard", i) for i in (0, 1, 1, 2, 3)],
    "sidestep":     [("dodge", i) for i in (0, 1, 1, 1, 1, 1, 3, 3, 3, 3, 3, 3)],  # 朝向修: dodge2前跑朝主角与后退位移反向(moonwalk)弃用; dodge0低身1帧->dodge1后仰退步->dodge3侧面回位
    "break":        [("break", i) for i in (0, 0, 1, 1, 1, 2, 2, 3)],
    "hit":          [("hit", i) for i in (0, 1, 2, 3)],
}
FRAME_N = {"slash": 12, "heavy": 12, "heavyhit": 12, "heavymiss": 12,
           "heavyparried": 12, "parry": 12, "sidestep": 12, "thrust": 6,
           "counter": 8, "guard": 5, "break": 8, "hit": 4}
# 武器尖/根锚点(像素, 按28姿态图逐帧目测武器末端与握持/肘部)
ANCH = {
    "contractguard": {
        "slash": [((95, 78), (82, 66)), ((57, 62), (72, 58)), ((110, 80), (94, 68)),
                  ((125, 82), (106, 70)), ((126, 86), (108, 72)), ((68, 86), (80, 74))],
        "heavy": [((98, 40), (88, 50)), ((72, 36), (82, 48)), ((50, 52), (70, 52)),
                  ((128, 90), (108, 76)), ((124, 94), (106, 78)), ((68, 86), (80, 74))],
    },
    "reclaimworker": {
        "slash": [((102, 72), (92, 62)), ((93, 72), (86, 60)), ((104, 72), (90, 62)),
                  ((114, 52), (96, 54)), ((116, 76), (98, 64)), ((102, 74), (90, 62))],
        "heavy": [((84, 52), (88, 58)), ((68, 50), (80, 56)), ((120, 82), (100, 68)),
                  ((130, 92), (106, 76)), ((128, 96), (104, 78)), ((104, 66), (92, 58))],
    },
}

def rim(im: Image.Image, side: str) -> Image.Image:
    w, h = im.size
    a = im.getchannel("A").load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    op = out.load()
    for y in range(h):
        xs = [x for x in range(w) if a[x, y] > 10]
        if xs:
            op[xs[0] if side == "l" else xs[-1], y] = (255, 255, 255, 255)
    return out

def main() -> None:
    os.makedirs(BACKUP, exist_ok=True)
    anchors_path = os.path.join(ASSETS, "c2_enemy_motion_anchors.json")
    data = json.load(open(anchors_path))
    anchors = data.setdefault("anchors", {})
    n = 0
    for who in ("contractguard", "reclaimworker"):
        for act, seq in SEQ.items():
            assert len(seq) == FRAME_N[act], (act, len(seq))
            for i, (kact, ki) in enumerate(seq):
                src = os.path.join(KEYS, f"btp-{who}-key28-{kact}{ki}.png")
                dst = os.path.join(ASSETS, f"btp-{who}-{act}-{i}.png")
                if os.path.exists(dst) and not os.path.exists(os.path.join(BACKUP, os.path.basename(dst))):
                    shutil.copy2(dst, BACKUP)
                im = Image.open(src).convert("RGBA")
                assert im.size == (160, 112), src
                im.save(dst)
                for side in ("l", "r"):
                    rim(im, side).save(os.path.join(ASSETS, f"btp-{who}-{act}-{i}-rim{side}.png"))
                if act in ("slash", "thrust", "counter", "heavy"):
                    tip, base = ANCH[who][kact][ki]
                    anchors[f"btp-{who}-{act}-{i}"] = {
                        "base_px": [float(base[0]), float(base[1])],
                        "tip_px": [float(tip[0]), float(tip[1])]}
                n += 1
    json.dump(data, open(anchors_path, "w"), ensure_ascii=False, indent=1)
    print(f"sequenced {n} frames + rim masks, anchors updated, placeholders backed up")

if __name__ == "__main__":
    main()
