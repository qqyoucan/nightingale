#!/usr/bin/env python3
# [护栏 Hao 2026-12-24] 人物帧大包已接入, 禁止旧生成器覆盖新素材。
# 确需回滚旧帧时用 assets-characters-v1/backup-old-assets/ 备份, 不要重跑本脚本;
# 实在要跑须显式 NIGHTINGALE_ALLOW_OLD_CHAR_GEN=1 并先备份 assets/。
import os as _os
if _os.environ.get("NIGHTINGALE_ALLOW_OLD_CHAR_GEN") != "1":
    raise SystemExit("已拦截: 旧人物生成器禁止覆盖人物帧大包素材 (见 docs/10_人物帧接入.md)")
"""《夜莺》v10 开场修订帧（46x84，与 hero2 同规格，硬 alpha）。
- woman-sink-0..7：映月扶洗手池弯腰后入位（朝右，手掌压台面 y=47px
  = 世界 0.88m 池台高，髋部随节奏被顶动，长发垂向池面）。
- hero-rear-0..7：Hao 站她身后后入（髋部前后顶动、单手掐腰、
  单手按背、双脚 staggered 贴地）。
- hero/woman-sitface-0..3：沙发面对面侧坐（膝向对方、脚尖相触、
  手搭对方膝/腿、头朝对方倾，呼吸+说话手势）。
穿衣帧沿用 v9（游戏内改朝向背对背），裸走/穿衣走帧沿用 v9。
"""
import math
from PIL import Image, ImageDraw
from gen_walk_v7 import C, limb, ik, cleanup
from gen_opening_v9 import (W, H, GROUND, HSKIN, HSKIN_D, HHAIR, COAT,
                            COAT_D, COAT_L, SCARF, SCARF_D, TROU, TROU_F,
                            WSKIN, WSKIN_D, WHAIR, WHAIR_L, TOP, TOP_D,
                            TOP_L, SKIRT, BOOT, head, torso, arm_to)

COUNTER_Y = 47.0  # 洗手池台面在精灵像素坐标的高度（世界0.88m）


def leg_to(d, hip, foot, c_thigh, c_shin, c_foot, w=5):
    knee = ik(hip, foot, 17, 17)
    limb(d, hip, knee, c_thigh, w)
    limb(d, knee, foot, c_shin, w - 1)
    limb(d, (foot[0] - 2.5, GROUND), (foot[0] + 4.5, GROUND), c_foot, 3)


def woman_sink_frame(f):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ph = f / 8.0
    sway = math.sin(2 * math.pi * ph)          # 被顶动相位
    bob = -0.8 * abs(math.sin(2 * math.pi * ph))
    hip = (19.0 + sway * 1.3, 45.0 + bob)
    sh = (31.0 + sway * 0.6, 33.0 + bob)
    # 双腿：远脚后、近脚前，膝微弯，脚掌平贴地
    leg_to(d, (hip[0] - 1, hip[1]), (11.0, GROUND - 1), WSKIN_D, WSKIN_D,
           WSKIN_D, 4)
    leg_to(d, hip, (25.0, GROUND - 1), WSKIN, WSKIN, WSKIN_D, 5)
    # 远侧臂撑池台（手掌压台面）
    arm_to(d, (sh[0] - 2, sh[1] + 1), (36.0, COUNTER_Y), WSKIN_D, WSKIN_D,
           WSKIN_D, 4)
    torso(d, hip, sh, WSKIN, WSKIN_D, True, 0.0)
    # 胸部垂向池面
    d.ellipse([27.5, 39.5 + bob, 32.5, 45.5 + bob], fill=WSKIN)
    d.ellipse([30.6, 43.6 + bob, 31.8, 44.8 + bob], fill=WSKIN_D)
    head(d, 36.0 + sway * 0.5, 29.0 + bob, WSKIN, WHAIR, True)
    # 长发垂落池边（随顶动摆）
    for i, dx in enumerate((-2.5, -0.5, 1.5)):
        limb(d, (34.0 + dx, 30.0 + bob),
             (35.5 + dx + sway * 1.2, 45.0 + bob + i), WHAIR, 2)
        limb(d, (34.5 + dx, 32.0 + bob),
             (36.0 + dx + sway * 1.2, 44.0 + bob), WHAIR_L, 1)
    # 近侧臂撑池台前沿，手掌压平、手指张开
    arm_to(d, sh, (41.0, COUNTER_Y), WSKIN, WSKIN, WSKIN, 4)
    d.polygon([(38.5, COUNTER_Y - 1), (44.5, COUNTER_Y - 0.5),
               (44.5, COUNTER_Y + 1.2), (38.5, COUNTER_Y + 1.2)],
              fill=WSKIN)
    return cleanup(img)


def hero_rear_frame(f):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ph = f / 8.0
    sway = math.sin(2 * math.pi * ph)          # 顶动相位（与她同步）
    bob = -0.9 * abs(math.sin(2 * math.pi * ph))
    hip = (22.0 + sway * 2.6, 46.0 + bob)
    sh = (30.0 + sway * 1.4, 27.0 + bob)
    # 双脚前后 staggered 发力，脚掌贴地
    leg_to(d, (hip[0] - 1, hip[1]), (13.0, GROUND - 1), HSKIN_D, HSKIN_D,
           HSKIN_D, 5)
    leg_to(d, hip, (30.0, GROUND - 1), HSKIN, HSKIN, HSKIN_D, 5)
    # 远侧手按她后腰
    arm_to(d, (sh[0] - 2, sh[1] + 1), (37.0 + sway * 1.0, 39.0 + bob),
           HSKIN_D, HSKIN_D, HSKIN_D, 4)
    torso(d, hip, sh, HSKIN, HSKIN_D, False, 0.0)
    head(d, 33.0 + sway * 0.8, 19.0 + bob, HSKIN, HHAIR, False)
    # 近侧手掐她腰侧（随顶动前后）
    arm_to(d, sh, (39.0 + sway * 1.3, 44.0 + bob), HSKIN, HSKIN, HSKIN, 5)
    d.ellipse([37.5 + sway * 1.3, 42.5 + bob, 41.0 + sway * 1.3,
               45.5 + bob], fill=HSKIN)
    return cleanup(img)


def sitface_frame(f, female):
    """沙发面对面：朝右绘制（映月游戏内 flip 朝左与 Hao 相对）。
    膝向对方、近脚前伸脚尖相触、手搭对方膝/腿、头朝对方倾。"""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    skin, skin_d = (WSKIN, WSKIN_D) if female else (HSKIN, HSKIN_D)
    br = math.sin(f / 4.0 * 2 * math.pi) * 0.7
    hip = (20.0, 58.0)
    sh = (23.0, 35.0 + br)
    # 远侧腿交叉搭到近侧：膝朝对方、脚尖垂向对方脚边
    knee_f = (33.0, 56.5)
    limb(d, (hip[0], hip[1] + 1), knee_f, skin_d if female else TROU_F, 5)
    limb(d, knee_f, (39.0, 74.0), skin_d if female else TROU_F, 4)
    limb(d, (37.5, 74.0), (43.0, 79.0), BOOT, 3)
    torso(d, (hip[0], hip[1] - 9), sh, skin, skin_d, female, 1.0,
          TOP if female else COAT_L, TOP_D if female else COAT)
    if female:
        d.polygon([(hip[0] - 5, hip[1] - 10), (hip[0] + 6, hip[1] - 10),
                   (hip[0] + 13, hip[1] + 2), (hip[0] - 5, hip[1] + 3)],
                  fill=SKIRT)
    if not female:
        d.polygon([(17, 26 + br), (27, 26 + br), (28, 31 + br),
                   (17, 32 + br)], fill=SCARF)
        limb(d, (26, 31 + br), (27, 40 + br), SCARF_D, 3)
    # 近侧腿：大腿贴座面朝对方、小腿垂下、脚前伸与对方脚尖相触
    knee = (35.0, 58.0)
    limb(d, hip, knee, skin if female else TROU, 6)
    limb(d, knee, (36.0, 78.0), skin if female else TROU, 4)
    limb(d, (34.0, GROUND), (42.5, GROUND), BOOT, 3)
    head(d, 25.0, 21.0 + br, skin, WHAIR if female else HHAIR, female)
    # 远侧臂搭沙发靠背（朝对方一侧伸展）
    arm_to(d, (sh[0] - 2, sh[1] + 1), (38.0, 42.0 + br),
           TOP_D if female else COAT_D, TOP_D if female else COAT_D,
           skin_d, 4)
    # 近侧手搭对方膝/大腿，f=1,2 说话时轻拍/摩挲
    hand = [(40.0, 55.0), (41.0, 52.0 + br), (40.0, 54.0 + br),
            (40.5, 55.5)][f]
    arm_to(d, sh, hand, TOP if female else COAT,
           TOP_L if female else COAT_L, skin, 4)
    d.ellipse([hand[0] - 1.6, hand[1] - 1.2, hand[0] + 2.2,
               hand[1] + 1.4], fill=skin)
    return cleanup(img)


if __name__ == "__main__":
    for f in range(8):
        woman_sink_frame(f).save(f"assets/woman-sink-{f}.png")
        hero_rear_frame(f).save(f"assets/hero-rear-{f}.png")
    for f in range(4):
        sitface_frame(f, False).save(f"assets/hero-sitface-{f}.png")
        sitface_frame(f, True).save(f"assets/woman-sitface-{f}.png")
    # 接触表：后入组合（她 x 偏移 +10px）+ 面对面组合（她 flip 后偏移）
    sheet = Image.new("RGBA", (46 * 4, 84 * 2), (24, 26, 34, 255))
    for f in range(4):
        sheet.alpha_composite(hero_rear_frame(f * 2), (f * 46, 0))
        sheet.alpha_composite(woman_sink_frame(f * 2), (f * 46 + 10, 0))
        sheet.alpha_composite(sitface_frame(f, False), (f * 46, 84))
        w = sitface_frame(f, True).transpose(Image.FLIP_LEFT_RIGHT)
        sheet.alpha_composite(w, (f * 46 + 21, 84))
    sheet.resize((46 * 4 * 3, 84 * 2 * 3), Image.NEAREST).save(
        "opening-v10-sheet.png")
    print("v10 opening frames written")
