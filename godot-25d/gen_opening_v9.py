#!/usr/bin/env python3
# [护栏 Hao 2026-12-24] 人物帧大包已接入, 禁止旧生成器覆盖新素材。
# 确需回滚旧帧时用 assets-characters-v1/backup-old-assets/ 备份, 不要重跑本脚本;
# 实在要跑须显式 NIGHTINGALE_ALLOW_OLD_CHAR_GEN=1 并先备份 assets/。
import os as _os
if _os.environ.get("NIGHTINGALE_ALLOW_OLD_CHAR_GEN") != "1":
    raise SystemExit("已拦截: 旧人物生成器禁止覆盖人物帧大包素材 (见 docs/10_人物帧接入.md)")
"""《夜莺》v9 开场：成年女性 + 主角亲密戏像素帧（46x84，与 hero2 同规格）。
裸体/穿衣两套、淋浴贴合循环、穿衣过渡、沙发坐姿、待机。
硬 alpha、无半透明；脚底 ground=81 与 hero2 一致，坐姿臀部 y=60（座面高约0.5m）。
"""
import math
from PIL import Image, ImageDraw
from gen_walk_v7 import C, limb, ik, draw_leg, cleanup

W, H, GROUND = 46, 84, 81.0
# 主角
HSKIN, HSKIN_D = C(166, 126, 100), C(126, 92, 70)
HHAIR = C(22, 19, 22)
COAT, COAT_D, COAT_L = C(37, 46, 63), C(25, 31, 43), C(55, 67, 89)
SCARF, SCARF_D = C(32, 78, 175), C(21, 50, 118)
TROU, TROU_F = C(56, 64, 82), C(33, 38, 52)
# 女性：长深棕发、暖肤、锈红毛衣+黑裙（与主角蓝围巾区分）
WSKIN, WSKIN_D = C(188, 140, 108), C(148, 104, 78)
WHAIR, WHAIR_L = C(52, 30, 24), C(96, 58, 40)
TOP, TOP_D, TOP_L = C(138, 52, 48), C(102, 36, 36), C(172, 78, 66)
SKIRT, SKIRT_D = C(30, 28, 38), C(20, 19, 27)
BOOT = C(24, 22, 28)


def head(d, cx, cy, skin, hair, female, tilt=0.0):
    """侧脸头。cx,cy 头中心。female 长发垂背。"""
    d.polygon([(cx - 4, cy - 5), (cx + 3, cy - 6), (cx + 5, cy - 2),
               (cx + 7, cy + 2), (cx + 5.5, cy + 3.5), (cx + 6, cy + 5.5),
               (cx + 3, cy + 8.5), (cx - 2, cy + 8), (cx - 4.5, cy + 3)],
              fill=skin)
    if female:
        d.polygon([(cx - 5, cy - 4), (cx - 4, cy - 7), (cx + 2, cy - 8),
                   (cx + 5, cy - 5), (cx + 4, cy - 1), (cx + 1, cy - 3),
                   (cx - 1, cy + 1), (cx - 2, cy + 16), (cx - 5.5, cy + 18),
                   (cx - 6, cy + 4)], fill=hair)
        limb(d, (cx - 3, cy - 6), (cx + 2, cy - 7), WHAIR_L, 2)
        limb(d, (cx - 4.5, cy + 2), (cx - 4, cy + 15), WHAIR_L, 1)
    else:
        d.polygon([(cx - 5, cy - 1), (cx - 4.5, cy - 6), (cx + 1, cy - 7.5),
                   (cx + 5, cy - 5), (cx + 4, cy - 1), (cx + 1, cy - 2.5),
                   (cx - 1, cy + 0), (cx - 2, cy + 6), (cx - 4.5, cy + 7)],
                  fill=hair)
    d.rectangle([cx + 4, cy + 0.5, cx + 5, cy + 1.2],
                fill=C(70, 230, 150) if not female else C(40, 26, 22))


def torso(d, hip, sh, skin, skin_d, female, cloth=0.0, top=None, top_d=None):
    """躯干：cloth 0=裸 1=穿好上衣（中间为穿衣过渡，衣物自下而上覆盖）。"""
    # 背/胸轮廓（女性胸部曲线、腰收）
    if female:
        pts = [(sh[0] - 4, sh[1] - 2), (sh[0] + 3, sh[1] - 2),
               (sh[0] + 5.5, sh[1] + 6), (hip[0] + 3.4, hip[1] - 6),
               (hip[0] + 4.4, hip[1] + 1), (hip[0] - 4.6, hip[1] + 1),
               (hip[0] - 3.2, hip[1] - 7), (sh[0] - 4.4, sh[1] + 4)]
    else:
        pts = [(sh[0] - 5, sh[1] - 2), (sh[0] + 4, sh[1] - 2),
               (sh[0] + 5, sh[1] + 8), (hip[0] + 4.2, hip[1] + 1),
               (hip[0] - 5, hip[1] + 1), (sh[0] - 5.2, sh[1] + 6)]
    d.polygon(pts, fill=skin)
    d.polygon([pts[0], (sh[0] - 1, sh[1] - 2), (hip[0] - 1, hip[1] + 1),
               pts[-2]], fill=skin_d)  # 背面暗
    if cloth > 0.02 and top:
        # 衣物覆盖下部 cloth 比例（拉上衣过程）
        y_top = hip[1] + 1 - (hip[1] + 3 - sh[1]) * cloth
        d.polygon([(sh[0] - 5.2, max(y_top, sh[1] - 2)),
                   (sh[0] + 5.4, max(y_top, sh[1] - 2)),
                   (hip[0] + 4.6, hip[1] + 2), (hip[0] - 5.2, hip[1] + 2)],
                  fill=top)
        d.polygon([(sh[0] - 5.2, max(y_top, sh[1] - 2)),
                   (sh[0] - 1.4, max(y_top, sh[1] - 2)),
                   (hip[0] - 1.4, hip[1] + 2), (hip[0] - 5.2, hip[1] + 2)],
                  fill=top_d)
    if female and cloth < 0.85:  # 胸部曲线（裸/半穿时）
        d.ellipse([sh[0] + 2.2, sh[1] + 3.4, sh[0] + 6.4, sh[1] + 8.6],
                  fill=skin)
        d.ellipse([sh[0] + 4.6, sh[1] + 6.2, sh[0] + 5.6, sh[1] + 7.4],
                  fill=skin_d)


def arm_to(d, sh, hand, upper_c, fore_c, skin, w=4):
    elbow = ((sh[0] + hand[0]) / 2 - 1.5, (sh[1] + hand[1]) / 2 + 2.0)
    limb(d, sh, elbow, upper_c, w)
    limb(d, elbow, hand, fore_c, w - 1)
    d.ellipse([hand[0] - 1.5, hand[1] - 1.5, hand[0] + 1.5, hand[1] + 1.5],
              fill=skin)
    return hand


def walk_frame(f, female, cloth=1.0):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ph = f / 8.0
    bob = -1.2 * abs(math.sin(2 * math.pi * ph))
    hip = (23.0, 48.0 + bob)
    sh = (25.0, 26.0 + bob)
    skin, skin_d = (WSKIN, WSKIN_D) if female else (HSKIN, HSKIN_D)
    leg_c = skin if cloth < 0.5 else (SKIRT if female else TROU)
    leg_f = skin_d if cloth < 0.5 else (SKIRT_D if female else TROU_F)
    if female and cloth >= 0.5:
        leg_c, leg_f = skin, skin_d  # 裙下露腿
    foot_c = skin_d if cloth < 0.5 else BOOT
    # 远侧臂+腿
    sw = math.cos(2 * math.pi * (ph + 0.5))
    arm_to(d, (sh[0] - 2, sh[1] + 1),
           (sh[0] - 2 + sw * 7, sh[1] + 17), skin_d if cloth < 0.5 else
           (TOP_D if female else COAT_D), skin_d, skin_d, 4)
    draw_leg(d, (hip[0] - 1, hip[1]), (ph + 0.5) % 1.0, 12, 6,
             GROUND, 17, 17, leg_f, leg_f, foot_c, 5 if not female else 4,
             4, 7)
    torso(d, hip, sh, skin, skin_d, female, cloth,
          TOP if female else COAT, TOP_D if female else COAT_D)
    if female and cloth >= 0.5:  # 裙摆
        lag = math.sin(2 * math.pi * ph - 0.9)
        d.polygon([(hip[0] - 5, hip[1] - 1), (hip[0] + 5, hip[1] - 1),
                   (hip[0] + 6.5 + lag, hip[1] + 11),
                   (hip[0] - 6.5 + lag, hip[1] + 11)], fill=SKIRT)
    if not female and cloth >= 0.9:  # 围巾
        d.polygon([(19, 17 + bob), (29, 17 + bob), (30, 22 + bob),
                   (19, 23 + bob)], fill=SCARF)
    draw_leg(d, hip, ph, 12, 6, GROUND, 17, 17, leg_c, leg_c, foot_c,
             5 if not female else 4, 4, 7)
    head(d, 26, 12 + bob, skin, WHAIR if female else HHAIR, female)
    sw2 = math.cos(2 * math.pi * ph)
    arm_to(d, sh, (sh[0] + sw2 * 7.5, sh[1] + 17.5),
           skin if cloth < 0.5 else (TOP if female else COAT),
           skin if cloth < 0.5 else (TOP_L if female else COAT_L),
           skin, 4)
    return cleanup(img)


def shower_frame(f, female):
    """淋浴贴合：主角朝右扶抱前倾；女性朝右绘制（游戏内 flip 朝左），
    双臂环颈、一腿微弯脚尖点地，髋部随节奏摆动。"""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ph = f / 8.0
    sway = math.sin(2 * math.pi * ph)
    bob = -0.9 * abs(math.sin(2 * math.pi * ph))
    skin, skin_d = (WSKIN, WSKIN_D) if female else (HSKIN, HSKIN_D)
    if female:
        hip = (22.0 - sway * 1.6, 47.0 + bob)
        sh = (24.5 - sway * 0.8, 25.0 + bob)
        # 远侧腿直立、近侧腿微弯脚尖点地（朝向对方）
        draw_leg(d, (hip[0] - 1, hip[1]), 0.32, 8, 0, GROUND, 17, 17,
                 skin_d, skin_d, skin_d, 4, 4, 6)
        knee = ik(hip, (hip[0] + 9, GROUND - 3), 17, 17)
        limb(d, hip, knee, skin, 5)
        limb(d, knee, (hip[0] + 9, GROUND - 3), skin, 4)
        limb(d, (hip[0] + 7, GROUND - 1), (hip[0] + 13, GROUND), skin_d, 3)
        torso(d, hip, sh, skin, skin_d, True, 0.0)
        # 双臂环向对方颈后（手伸向前上）
        arm_to(d, (sh[0] - 2, sh[1] + 1), (sh[0] + 15, sh[1] - 6),
               skin_d, skin_d, skin_d, 4)
        head(d, 27 - sway * 0.6, 11 + bob, skin, WHAIR, True)
        arm_to(d, sh, (sh[0] + 16, sh[1] - 3), skin, skin, skin, 4)
    else:
        hip = (21.0 + sway * 1.8, 47.5 + bob)
        sh = (26.0 + sway * 0.9, 25.5 + bob)  # 前倾贴近
        draw_leg(d, (hip[0] - 1, hip[1]), 0.78, 10, 0, GROUND, 17, 17,
                 skin_d, skin_d, skin_d, 5, 4, 7)
        draw_leg(d, hip, 0.18, 10, 0, GROUND, 17, 17,
                 skin, skin, skin_d, 5, 4, 7)
        torso(d, hip, sh, skin, skin_d, False, 0.0)
        # 双臂环抱对方腰背（手伸向前、上下错开）
        arm_to(d, (sh[0] - 2, sh[1] + 1), (sh[0] + 14, sh[1] + 16),
               skin_d, skin_d, skin_d, 4)
        head(d, 29 + sway * 0.7, 12 + bob, skin, HHAIR, False)
        arm_to(d, sh, (sh[0] + 15, sh[1] + 11), skin, skin, skin, 5)
    return cleanup(img)


def dress_frame(f, female):
    """穿衣过渡 8 帧：弯腰拿衣→抬腿穿下装→拉起→套上衣举臂→整理。"""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    skin, skin_d = (WSKIN, WSKIN_D) if female else (HSKIN, HSKIN_D)
    # cloth 进度：下装先、上装后
    lower = min(1.0, max(0.0, (f - 1) / 3.0))
    upper = min(1.0, max(0.0, (f - 3.5) / 3.0))
    bend = [7, 5, 2, 0, -1, 0, 0, 0][f]      # 弯腰量
    hip = (22.0, 48.0 - bend * 0.3)
    sh = (25.0 + bend * 0.9, 26.0 + bend)
    leg_c = skin if lower < 0.6 else (skin if female else TROU)
    leg_f = skin_d if lower < 0.6 else (skin_d if female else TROU_F)
    # 远侧腿站立；近侧腿 f=2 抬起穿裤/裙
    draw_leg(d, (hip[0] - 1, hip[1]), 0.30, 7, 0, GROUND, 17, 17,
             leg_f, leg_f, skin_d, 4, 4, 6)
    if f == 2:
        knee = ik(hip, (hip[0] + 8, GROUND - 12), 17, 17)
        limb(d, hip, knee, leg_c, 5)
        limb(d, knee, (hip[0] + 8, GROUND - 12), leg_c, 4)
        limb(d, (hip[0] + 6, GROUND - 10), (hip[0] + 12, GROUND - 9),
             skin_d, 3)
    else:
        draw_leg(d, hip, 0.72, 7, 0, GROUND, 17, 17,
                 leg_c, leg_c, skin_d if lower < 0.9 else BOOT, 5, 4, 7)
    torso(d, hip, sh, skin, skin_d, female, upper,
          TOP if female else COAT, TOP_D if female else COAT_D)
    if female and lower > 0.2:  # 裙子自下而上拉
        hem = hip[1] + 12 - lower * 11
        d.polygon([(hip[0] - 5.5, hem), (hip[0] + 5.5, hem),
                   (hip[0] + 6.5, hem + 10), (hip[0] - 6.5, hem + 10)],
                  fill=SKIRT)
    if not female and f >= 7:
        d.polygon([(19, 17), (29, 17), (30, 22), (19, 23)], fill=SCARF)
    head(d, 26 + bend * 0.8, 12 + bend, skin, WHAIR if female else HHAIR,
         female)
    # 手臂：拿衣下垂→拉衣→举臂套头→整理
    hands = [(sh[0] + 6, sh[1] + 20), (sh[0] + 4, sh[1] + 16),
             (hip[0] + 6, hip[1] + 8), (hip[0] + 5, hip[1] + 2),
             (sh[0] + 3, sh[1] - 13), (sh[0] + 6, sh[1] - 8),
             (sh[0] + 5, sh[1] + 8), (sh[0] + 4, sh[1] + 15)]
    arm_to(d, (sh[0] - 2, sh[1] + 1),
           (hands[f][0] - 3, hands[f][1] + 2), skin_d, skin_d, skin_d, 4)
    arm_to(d, sh, hands[f], skin if upper < 0.7 else
           (TOP if female else COAT), skin, skin, 4)
    if f <= 1:  # 手里衣物
        d.polygon([(hands[f][0] - 3, hands[f][1]), (hands[f][0] + 4,
                   hands[f][1] + 1), (hands[f][0] + 3, hands[f][1] + 9),
                   (hands[f][0] - 2, hands[f][1] + 8)],
                  fill=TOP if female else COAT)
    return cleanup(img)


def sit_frame(f, female):
    """沙发坐姿：臀 y=60 贴座面、 thigh 水平、shin 垂直、脚踩地。
    f 呼吸/说话手势。朝右（朝电视）。"""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    skin, skin_d = (WSKIN, WSKIN_D) if female else (HSKIN, HSKIN_D)
    br = math.sin(f / 4.0 * 2 * math.pi) * 0.7
    hip = (21.0, 58.0)
    sh = (22.0, 35.0 + br)
    # 远侧腿
    knee_f = (33.0, 59.0)
    limb(d, (hip[0], hip[1] + 1), knee_f, skin_d if female else TROU_F, 5)
    limb(d, knee_f, (33.0, 78.0), skin_d if female else TROU_F, 4)
    limb(d, (31.0, GROUND), (38.0, GROUND), BOOT, 3)
    torso(d, (hip[0], hip[1] - 9), sh, skin, skin_d, female, 1.0,
          TOP if female else COAT_L, TOP_D if female else COAT)
    if female:
        d.polygon([(hip[0] - 5, hip[1] - 10), (hip[0] + 6, hip[1] - 10),
                   (hip[0] + 12, hip[1] + 3), (hip[0] - 5, hip[1] + 3)],
                  fill=SKIRT)
    if not female:
        d.polygon([(16, 26 + br), (26, 26 + br), (27, 31 + br),
                   (16, 32 + br)], fill=SCARF)
        limb(d, (25, 31 + br), (26, 40 + br), SCARF_D, 3)
    # 近侧腿：大腿贴座面、小腿垂下、脚平踩地
    knee = (34.5, 58.5)
    limb(d, hip, knee, skin if female else TROU, 6)
    limb(d, knee, (34.5, 78.0), skin if female else TROU, 4)
    limb(d, (32.5, GROUND), (40.0, GROUND), BOOT, 3)
    head(d, 23, 21 + br, skin, WHAIR if female else HHAIR, female)
    # 手臂：说话手势 f=1,2 抬手，其余搭膝/沙发
    hand = [(33, 56), (30, 44 + br), (33, 48 + br), (32, 55)][f]
    arm_to(d, (sh[0] - 2, sh[1] + 1), (28, 55), TOP_D if female else COAT_D,
           TOP_D if female else COAT_D, skin_d, 4)
    arm_to(d, sh, hand, TOP if female else COAT,
           TOP_L if female else COAT_L, skin, 4)
    return cleanup(img)


def idle_frame(f):
    """女性穿衣待机：呼吸、轻微重心、手搭腰。"""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    br = math.sin(f / 4.0 * 2 * math.pi) * 0.8
    hip = (23.0, 48.0)
    sh = (24.5, 26.0 + br)
    draw_leg(d, (hip[0] - 1, hip[1]), 0.34, 6, 0, GROUND, 17, 17,
             WSKIN_D, WSKIN_D, BOOT, 4, 4, 6)
    torso(d, hip, sh, WSKIN, WSKIN_D, True, 1.0, TOP, TOP_D)
    d.polygon([(hip[0] - 5, hip[1] - 1), (hip[0] + 5, hip[1] - 1),
               (hip[0] + 6.5, hip[1] + 11), (hip[0] - 6.5, hip[1] + 11)],
              fill=SKIRT)
    draw_leg(d, hip, 0.66, 6, 0, GROUND, 17, 17, WSKIN, WSKIN, BOOT, 4, 4, 6)
    head(d, 25.5, 12 + br, WSKIN, WHAIR, True)
    arm_to(d, (sh[0] - 2, sh[1] + 1), (sh[0] - 4, sh[1] + 15),
           TOP_D, TOP_D, WSKIN_D, 4)
    arm_to(d, sh, (hip[0] + 6, hip[1] - 2 + br), TOP, TOP_L, WSKIN, 4)
    return cleanup(img)


if __name__ == "__main__":
    for f in range(8):
        walk_frame(f, False, 0.0).save(f"assets/hero-nude-{f}.png")
        shower_frame(f, False).save(f"assets/hero-shower-{f}.png")
        dress_frame(f, False).save(f"assets/hero-dress-{f}.png")
        walk_frame(f, True, 0.0).save(f"assets/woman-nude-{f}.png")
        walk_frame(f, True, 1.0).save(f"assets/woman-walk-{f}.png")
        shower_frame(f, True).save(f"assets/woman-shower-{f}.png")
        dress_frame(f, True).save(f"assets/woman-dress-{f}.png")
    for f in range(4):
        sit_frame(f, False).save(f"assets/hero-sit-{f}.png")
        sit_frame(f, True).save(f"assets/woman-sit-{f}.png")
        idle_frame(f).save(f"assets/woman-idle-{f}.png")
    print("v9 opening frames written")
