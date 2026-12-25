#!/usr/bin/env python3
"""全角色单边环境轮廓光掩模（与主角 hero2-rim 同类型）。

为每个角色帧生成左右边缘白色掩模 <帧名>-riml.png / <帧名>-rimr.png：
每行只取剪影最外侧 1px（朝光一侧的外轮廓），不取肢体间隙内边缘，
背光侧运行时权重为 0 —— 是单边轮廓光，不是整圈描边。
运行时 main.gd _apply_char_lighting 按 light_registry 真实光源的
方位/距离/色温染色；battle_group.gd 的 btp-* 掩模由 gen_battle_rim.py 生成。
覆盖：主角全部姿势帧、映月、阿May、路人/环境路人、店员、街道/战斗敌人。
注意：本脚本只写 *-riml/-rimr 掩模，不写人物主图；战斗 btp-* 掩模由人物帧大包自带，勿用 gen_battle_rim.py 覆盖（已加护栏）。
"""
import glob
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "assets")

PREFIXES = [
    "hero2", "hero-run", "hero-eat2", "hero-hug", "hero-hugshot",
    "hero-drag", "hero-kneel", "hero-smoke", "hero-sitface",
    "hero-bandage", "hero-cook", "hero-phone", "hero-search", "hero-sleep",
    "hero-idle", "hero-lamp", "hero-shower", "hero-sofa", "hero-tv", "hero-toilet",
    "woman-sitface", "woman-walk", "woman-eat", "woman-hug",
    "woman-hugshot", "woman-hugslump", "woman-drag", "woman-dead",
    "woman-idle", "woman-sit", "woman-standtalk",
    "may-idle", "may-walk", "may-sitface", "may-trade",
    "may-talk", "may-phone", "may-drink", "may-getup",
    "shen-l-idle", "shen-l-walk", "shen-l-write", "shen-l-examine",
    "shen-l-talk", "shen-l-trade", "shen-l-wash", "shen-l-phone",
    "shen-r-idle", "shen-r-walk", "shen-r-write", "shen-r-examine",
    "shen-r-talk", "shen-r-trade", "shen-r-wash", "shen-r-phone",
    "lin-idle", "lin-walk", "lin-stock", "lin-weigh", "lin-talk",
    "lin-trade", "lin-write", "lin-phone", "lin-rest",
    "zhou-idle", "zhou-walk", "zhou-repair", "zhou-weld",
    "zhou-inspect", "zhou-trade", "zhou-talk", "zhou-smoke",
    "reception-idle", "reception-walk", "reception-type", "reception-talk",
    "reception-badge", "reception-phone", "reception-point", "reception-alarm",
    "amb_man", "amb_woman", "amb_old", "amb_teen", "amb_child",
    "amb_pusher", "amb_dog", "amb_cat",
    "npcv0", "npcv1", "npcv2", "npcv3", "npcv4", "npcv5", "npcv6",
    # bt-hero/bt2-*/bt-enemy 老模型已冻结禁用(Hao 2026-12-24), 不再生成掩模
]


def rim(src: str, side: str) -> Image.Image:
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    a = im.getchannel("A").load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    op = out.load()
    for y in range(h):
        xs = [x for x in range(w) if a[x, y] > 10]
        if not xs:
            continue
        x = xs[0] if side == "l" else xs[-1]
        op[x, y] = (255, 255, 255, 255)
    return out


def main() -> None:
    n = 0
    frames = []
    for p in PREFIXES:
        frames += sorted(glob.glob(os.path.join(ROOT, p + "-*.png")))
    for src in frames:
        base = os.path.basename(src)[:-4]
        if "-riml" in base or "-rimr" in base or "-rim" in base or "-eye" in base:
            continue
        for side in ("l", "r"):
            rim(src, side).save(os.path.join(ROOT, f"{base}-rim{side}.png"))
            n += 1
    print(f"char rim masks: {n} for {len(frames)} frame files")


if __name__ == "__main__":
    main()
