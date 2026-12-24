#!/usr/bin/env python3
"""战斗像素人物侧面轮廓光掩模：为每张 btp-* 帧生成左右边缘白色掩模。
运行时 battle_group 按场景真实光源（main.light_registry）方位/颜色/距离染色，
光在左亮左缘、光在右亮右缘，光色随场景走（夜市霓虹暖/青、地下冷蓝等），
不是固定白光。掩模只取每行轮廓最外 2px，贴合像素人物剪影。"""
import glob
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "assets")


def rim(src: str, side: str) -> Image.Image:
    # 单面轮廓: 每行只取最外侧一个像素(朝光一侧的外轮廓),
    # 不取肢体间隙的内边缘, 背光侧完全不亮 -> 不是整圈描边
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
    for src in sorted(glob.glob(os.path.join(ROOT, "btp-*.png"))):
        base = os.path.basename(src)[:-4]
        if "-riml" in base or "-rimr" in base:
            continue
        for side in ("l", "r"):
            rim(src, side).save(os.path.join(ROOT, f"{base}-rim{side}.png"))
            n += 1
    print(f"rim masks: {n}")


if __name__ == "__main__":
    main()
