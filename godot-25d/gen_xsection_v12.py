#!/usr/bin/env python3
"""v12 内射慢镜头剖面帧（66x48，12帧）：餐桌近水平角，深顶定格，
精液自龟头一股股注入深处、积聚回涌，含蓄像素表现。
帧序 0-2 深顶绷紧，3-8 注入脉冲，9-11 积聚颤动收尾。"""
import math
from PIL import Image, ImageDraw
from gen_xsection_v11 import frame

SEMEN = (244, 238, 226, 255)
SEMEN_D = (214, 204, 186, 255)


def climax_frame(f):
    # 主体用深顶帧（f=2 sin最大）微颤：2,2,1,2,2,1... 顶住不退
    base = 2 if f % 3 != 2 else 1
    img = frame(base, 20)
    d = ImageDraw.Draw(img)
    k = f / 11.0
    # angle20: 入口(12,30) 轴向(0.94,-0.34)，龟头约(46,18)，深处约(50,16)
    if f >= 2:
        amt = min(1.0, (f - 1) / 7.0)
        # 深处积聚：椭圆池向左沿腔回涌
        rx = 2.0 + amt * 7.5
        ry = 1.6 + amt * 2.6
        cx = 49.0 - amt * 3.5
        cy = 17.0 + amt * 1.2
        d.ellipse([cx - rx, cy - ry, cx + rx * 0.55, cy + ry], fill=SEMEN)
        d.ellipse([cx - rx * 0.7, cy - ry * 0.55, cx + rx * 0.3,
                   cy + ry * 0.55], fill=SEMEN_D)
        # 注入股流：龟头到深处，脉冲粗细
        pulse = 1.6 + 1.1 * abs(math.sin(f * 1.9)) if f <= 8 else 0.9
        d.line([(45.5, 18.2), (51.5, 16.2)], fill=SEMEN, width=max(1, int(pulse)))
        # 飞溅液滴沿腔壁
        for i in range(int(amt * 6)):
            a = i * 2.4 + f * 0.7
            px = cx - rx * 0.4 + math.cos(a) * rx * 0.55
            py = cy + math.sin(a) * ry * 0.9
            d.point((px, py), fill=SEMEN)
            d.point((px + 1, py), fill=SEMEN_D)
        # 沿茎身回流细线（后期）
        if f >= 7:
            d.line([(42, 20.5), (34 - (f - 7) * 1.5, 23.5)], fill=SEMEN_D, width=1)
    return img


if __name__ == "__main__":
    for f in range(12):
        climax_frame(f).save(f"assets/xsec-climax-{f}.png")
    sheet = Image.new("RGBA", (66 * 4, 48 * 3), (24, 26, 34, 255))
    for f in range(12):
        sheet.alpha_composite(climax_frame(f), ((f % 4) * 66, (f // 4) * 48))
    sheet.resize((66 * 4 * 3, 48 * 3 * 3), Image.NEAREST).save(
        "opening-xsec-climax-sheet.png")
    print("climax xsection frames written")
