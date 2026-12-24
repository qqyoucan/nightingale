#!/usr/bin/env python3
"""《夜莺》v15 映月帧精细化 + 慌乱拖行/止血帧。
在 v9/v10/v12/P1-3 姿势骨架上重绘细节（同规格硬 alpha，尺度不变）：
大腿/小腿分界与膝、乳房下缘、腰臀曲线、手臂肘腕、发型发丝分股、
衣褶。拖行帧全重绘为瘫软（头垂拖发、一臂拖地、腿无力弯折拖拽），
Hao 拖行帧改慌乱（回头、踉跄、臂抖、围巾飞），跪地止血手抖按压乱。"""
import math
from PIL import Image, ImageDraw
from gen_walk_v7 import C, limb, cleanup
from gen_opening_v9 import (GROUND, HSKIN, HSKIN_D, HHAIR, COAT, COAT_D,
    COAT_L, SCARF, SCARF_D, TROU, TROU_F, WSKIN, WSKIN_D, WHAIR, WHAIR_L,
    TOP, TOP_D, TOP_L, SKIRT, SKIRT_D, BOOT, head, walk_frame, dress_frame,
    sit_frame, idle_frame, shower_frame)
from gen_opening_v10 import woman_sink_frame, sitface_frame
from gen_opening_v11 import woman_table_sit
from gen_opening_v12 import woman_table_frame
from gen_p13 import woman_cowgirl, woman_slump, woman_dead, blood_blob, BLOOD, BLOOD_D

WSKIN_L = C(216, 168, 130)
WSKIN_DD = C(116, 78, 56)
WHAIR_DD = C(32, 18, 15)
WHAIR_LL = C(130, 84, 56)
TOP_DD = C(76, 26, 26)
SKIRT_L = C(52, 48, 64)


def _near(px, w, h, x, y):
    return px[x, y][3] > 0 if 0 <= x < w and 0 <= y < h else False


def detail(img):
    """通用材质细节：肤色边缘高光/暗边（肢体分界）、发丝分股、衣褶。"""
    img = img.convert("RGBA")
    w, h = img.size
    src = img.load()
    out = img.copy(); op = out.load()
    skin = {WSKIN[:3], WSKIN_D[:3]}
    hair = {WHAIR[:3], WHAIR_L[:3]}
    top = {TOP[:3], TOP_D[:3], TOP_L[:3]}
    skirt = {SKIRT[:3], SKIRT_D[:3]}
    for y in range(h):
        for x in range(w):
            r, g, b, a = src[x, y]
            if a == 0:
                continue
            rgb = (r, g, b)
            if rgb in skin:
                if not _near(src, w, h, x, y + 1):
                    op[x, y] = WSKIN_D  # 下缘暗边，肢体分界（克制不噪）
                elif not _near(src, w, h, x, y - 1) and rgb == WSKIN[:3]:
                    op[x, y] = WSKIN_L  # 上缘受光
            elif rgb in hair:
                if (x + y // 6) % 6 == 0:
                    op[x, y] = WHAIR_LL  # 发丝股高光
                elif (x - y // 8) % 9 == 0:
                    op[x, y] = WHAIR_DD  # 股间暗线
            elif rgb in top:
                if (x + y // 5) % 9 == 0:
                    op[x, y] = TOP_DD  # 毛衣褶
                elif not _near(src, w, h, x, y - 1):
                    op[x, y] = TOP_L
            elif rgb in skirt:
                if (x - y // 7) % 8 == 0:
                    op[x, y] = SKIRT_L  # 裙褶光
    return out


def line(d, pts, col=WSKIN_DD, wdt=1):
    for a, b in zip(pts, pts[1:]):
        limb(d, a, b, col, wdt)


def sink(f):
    img = detail(woman_sink_frame(f)); d = ImageDraw.Draw(img)
    ph = f / 8.0; sway = math.sin(2 * math.pi * ph)
    bob = -0.8 * abs(math.sin(2 * math.pi * ph))
    hip = (19.0 + sway * 1.3, 45.0 + bob); sh = (31.0 + sway * 0.6, 33.0 + bob)
    line(d, [(sh[0] - 3, sh[1] + 2), (25 + sway, 38 + bob), (hip[0] - 2, hip[1] - 2)])  # 脊背
    line(d, [(hip[0] - 4, hip[1] - 1), (hip[0] - 1, hip[1] + 3), (hip[0] + 2, hip[1] + 4)])  # 臀线
    d.arc([27, 38 + bob, 33, 46 + bob], 20, 160, fill=WSKIN_DD)  # 乳房下缘
    line(d, [(hip[0] + 2, hip[1] + 4), (24, 62), (25, GROUND - 4)])  # 近大腿前缘→膝→小腿
    line(d, [(hip[0] - 3, hip[1] + 5), (15, 63), (12, GROUND - 4)], WSKIN_D)  # 远腿
    d.ellipse([22.5, 60.5, 25.5, 63.5], outline=WSKIN_DD)  # 膝
    line(d, [(24, 66), (26.5, 73), (25.5, GROUND - 3)], WSKIN_L)  # 小腿肚高光
    line(d, [(sh[0] + 1, sh[1] + 4), (36, 40 + bob), (40, 46)])  # 近臂肘腕
    for i in range(4):  # 撑台手指
        line(d, [(40 + i * 1.1, 47.6), (40.6 + i * 1.1, 48.6)], WSKIN_D)
    return cleanup(img)


def table(f):
    img = detail(woman_table_frame(f)); d = ImageDraw.Draw(img)
    sway = math.sin(2 * math.pi * f / 8.0); slide = sway * 1.4
    bob = -0.7 * abs(math.sin(2 * math.pi * f / 8.0))
    d.arc([30 + slide, 39 + bob, 39 + slide, 49 + bob], 300, 130, fill=WSKIN_DD)  # 乳房
    line(d, [(34 + slide, 48), (42 + slide, 45), (50 + slide, 43)])  # 腰腹拱线
    line(d, [(50 + slide, 44), (45 + slide, 22)])  # 近大腿内缘
    line(d, [(54 + slide, 45), (48 + slide, 21)], WSKIN_L)  # 近大腿外缘高光
    d.ellipse([43 + slide, 18, 47 + slide, 22], outline=WSKIN_DD)  # 膝
    line(d, [(46 + slide, 21), (58 + slide, 25), (60 + slide, 35)])  # 小腿→脚踝
    for i in range(3):
        line(d, [(59 + slide + i, 37.5), (59.5 + slide + i, 38.8)], WSKIN_D)  # 脚趾
    line(d, [(48 + slide, 45), (43 + slide, 26)], WSKIN_D)  # 远大腿
    line(d, [(32 + slide, 47), (40 + slide, 42 + bob), (46 + slide, 40 + bob)])  # 近臂
    return cleanup(img)


def sitface(f):
    img = detail(sitface_frame(f, True)); d = ImageDraw.Draw(img)
    br = math.sin(f / 4.0 * 2 * math.pi) * 0.7
    d.arc([23, 37 + br, 31, 46 + br], 300, 120, fill=TOP_DD)  # 上衣下乳房曲线
    line(d, [(19, 44 + br), (20, 50), (22, 55)], TOP_DD)  # 腰线
    line(d, [(21, 57), (34, 57.5)], WSKIN_DD)  # 近大腿上缘
    d.ellipse([33, 55.5, 37, 59.5], outline=WSKIN_DD)  # 膝
    line(d, [(35, 60), (37.5, 69), (36.5, 77)], WSKIN_L)  # 小腿肚
    line(d, [(36, 76), (39, 80)], WSKIN_DD)  # 脚踝
    line(d, [(24, 38 + br), (31, 47 + br), (39, 54)], TOP_DD)  # 近臂袖褶
    return cleanup(img)


def cowgirl(f, shot=0):
    img = detail(woman_cowgirl(f, shot=shot)); d = ImageDraw.Draw(img)
    ph = f / 8.0; bounce = -abs(math.sin(math.pi * ph)) * 4.2
    jerk = (2.2 if f % 2 else -1.2) * shot
    hip = (24.0 + jerk * .4, 51.0 + bounce); sh = (27.0 + jerk, 28.0 + bounce * .62)
    d.arc([sh[0] - 8, sh[1] + 3, sh[0] - 1, sh[1] + 11], 90, 300, fill=WSKIN_DD)  # 乳房下缘
    line(d, [(sh[0] - 3, sh[1] + 11), (hip[0] - 3, hip[1] - 5)])  # 腰腹
    line(d, [(hip[0] - 2, hip[1] + 2), (14, 58 + bounce * .3)], WSKIN_DD)  # 近大腿
    d.ellipse([11, 56 + bounce * .3, 15, 60 + bounce * .3], outline=WSKIN_DD)  # 膝
    line(d, [(14, 61 + bounce * .3), (16, 71), (14.5, GROUND - 4)], WSKIN_L)  # 小腿
    line(d, [(hip[0] + 3, hip[1] + 2), (35, 59 + bounce * .3)], WSKIN_D)  # 远大腿
    d.ellipse([34, 57 + bounce * .3, 38, 61 + bounce * .3], outline=WSKIN_D)
    line(d, [(sh[0] - 1, sh[1] + 5), (19, 37 + bounce * .4), (13, 42 + bounce * .4)])  # 近臂肘
    return cleanup(img)


def slump(f):
    img = detail(woman_slump(f)); d = ImageDraw.Draw(img)
    line(d, [(20, 46), (16, 58)], WSKIN_DD)  # 垂臂
    line(d, [(22, 56), (14, 59)], WSKIN_DD)  # 大腿
    d.ellipse([11, 57, 15, 61], outline=WSKIN_DD)
    line(d, [(14, 62), (16, 72), (14.5, GROUND - 4)], WSKIN_L)
    return cleanup(img)


def dead():
    img = detail(woman_dead()); d = ImageDraw.Draw(img)
    d.arc([26, 56, 36, 65], 300, 140, fill=WSKIN_DD)  # 乳房
    line(d, [(36, 62), (46, 66)])  # 腰腹
    line(d, [(48, 67), (62, 70), (76, 74)], WSKIN_L)  # 大腿高光
    line(d, [(48, 73), (63, 76), (77, 79)], WSKIN_DD)  # 小腿分界
    d.ellipse([60, 69, 64, 73], outline=WSKIN_DD)  # 膝
    for i in range(4):  # 摊开手指
        line(d, [(8 + i * 1.2, 77), (6.5 + i * 1.2, 79.5)], WSKIN_D)
    for i in range(6):  # 散发发丝
        line(d, [(15, 60), (4 + i * 2.4, 71 + (i % 3) * 3)], WHAIR_LL)
    return cleanup(img)


def woman_drag_limp(f):
    """瘫软拖行 76x84：头垂向一侧长发拖地、一臂拖地掌心翻、
    另一臂瘫在腹上、双腿无力弯折脚尖拖、裙摆翻卷、血痕。"""
    img = Image.new("RGBA", (76, 84), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    bump = [0.0, 1.8, 0.6, 2.4][f]          # 颠簸不均匀
    sway = [0.0, 1.2, -0.8, 1.6][f]
    # 地面血拖痕（身体下方）
    d.ellipse([16, 76, 66, 82], fill=BLOOD_D)
    d.ellipse([24, 77, 56, 81], fill=BLOOD)
    # 远腿：膝无力弯折、脚尖向东拖地
    limb(d, (44, 64), (57, 70 + sway * .3), WSKIN_D, 6)
    limb(d, (57, 70 + sway * .3), (70, 79), WSKIN_D, 4)
    d.polygon([(68, 76), (75, 79), (75, 82), (68, 81)], fill=BOOT)
    # 躯干扭转斜躺：肩西高、髋东低，上衣敞开滑向一侧
    sh = (20.0, 50.0 - bump); hip = (44.0, 64.0)
    d.polygon([(16, 48 - bump), (26, 45 - bump), (48, 60), (46, 69),
               (20, 59)], fill=WSKIN)
    d.polygon([(16, 48 - bump), (22, 46 - bump), (32, 56), (20, 59)],
              fill=TOP_D)
    d.polygon([(30, 52 - bump * .5), (40, 58), (38, 66), (28, 61)],
              fill=TOP)  # 滑落的衣片
    d.ellipse([24, 49 - bump, 31, 55 - bump], fill=WSKIN)  # 乳房侧垂
    d.arc([24, 48 - bump, 31, 56 - bump], 20, 170, fill=WSKIN_DD)
    # 裙摆翻卷堆在髋上
    d.polygon([(40, 58), (54, 61), (56, 70), (42, 71)], fill=SKIRT)
    d.polygon([(40, 58), (47, 60), (46, 71), (42, 71)], fill=SKIRT_D)
    line(d, [(44, 60), (48, 69)], SKIRT_L)
    # 近腿：大腿拖地、小腿折向一侧、脚掌翻
    limb(d, (46, 66), (60, 73), WSKIN, 6)
    limb(d, (60, 73), (72, 77 + sway * .2), WSKIN, 4)
    d.polygon([(70, 74), (76, 76), (76, 80), (70, 79)], fill=BOOT)
    d.ellipse([58, 70, 62, 74], outline=WSKIN_DD)  # 膝
    line(d, [(47, 64), (59, 71)], WSKIN_L)
    # 瘫在腹上的手臂（无力弯折）
    limb(d, (24, 53 - bump), (33, 62), WSKIN_D, 4)
    limb(d, (33, 62), (29, 68), WSKIN_D, 3)
    d.ellipse([27, 66, 31, 70], fill=WSKIN_D)
    # 头垂向西下、脸侧向镜头、长发拖到地面
    hx, hy = 13.0 + sway * .4, 47.0 - bump
    for i in range(6):
        limb(d, (hx + 2, hy - 2), (hx - 6 + i * 2.6, 76 + (i % 3) * 2),
             WHAIR, 3)
        limb(d, (hx + 2, hy - 2), (hx - 5 + i * 2.6, 74 + (i % 3) * 2),
             WHAIR_LL, 1)
    d.polygon([(hx + 4, hy - 4), (hx - 3, hy - 5), (hx - 6, hy),
               (hx - 4, hy + 6), (hx + 2, hy + 7), (hx + 5, hy + 2)],
              fill=WSKIN)
    d.polygon([(hx + 5, hy - 5), (hx - 2, hy - 7), (hx - 6, hy - 3),
               (hx - 4, hy + 3), (hx + 1, hy + 1), (hx + 4, hy + 4)],
              fill=WHAIR)
    d.rectangle([hx - 4, hy + 1, hx - 2.6, hy + 1.8], fill=C(40, 26, 22))  # 闭眼
    # 拖地手臂：肩下垂、掌心翻上、手指拖过地面
    limb(d, (22, 54 - bump), (27 + sway, 68), WSKIN, 4)
    limb(d, (27 + sway, 68), (31 + sway, 78), WSKIN, 3)
    d.ellipse([29 + sway, 76, 34 + sway, 80], fill=WSKIN)
    for i in range(4):
        line(d, [(31 + sway + i * .9, 79), (33 + sway + i * .9, 81)], WSKIN_DD)
    blood_blob(d, 30, 54 - bump, 4.6, 61 + f)
    blood_blob(d, 44, 62, 3.4, 71 + f)
    return cleanup(detail(img))


def hero_drag_panic(f):
    """Hao 慌乱拖行：后退踉跄、频频回头看枪火方向、臂抖、围巾飞。"""
    img = Image.new("RGBA", (46, 84), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    bob = [0.0, -1.8, -0.4, -2.6, -0.8, -2.0, -0.2, -1.4][f]  # 踉跄起伏乱
    lean = [0.0, -1.5, 0.8, -2.2, -0.6, -1.8, 0.5, -1.0][f]
    hip = (20.0 + lean * .4, 48.0 + bob); sh = (16.0 + lean, 27.0 + bob)
    ph = f / 8.0
    for side, col in enumerate((TROU_F, TROU)):
        s = math.cos(2 * math.pi * (ph + side * .5))
        stumble = 3.0 if (f == 3 and side == 1) else 0.0  # 一帧脚下打滑
        knee = (hip[0] + s * 5 - 2, 64 + bob + stumble * .4)
        foot = (hip[0] + s * 11 - 3 + stumble, GROUND - 1)
        limb(d, (hip[0] - side, hip[1]), knee, col, 6)
        limb(d, knee, foot, col, 5)
        d.polygon([(foot[0] - 6, GROUND - 2), (foot[0] + 3, GROUND - 2),
                   (foot[0] + 3, GROUND + 1), (foot[0] - 6, GROUND + 1)],
                  fill=BOOT)
    d.polygon([(sh[0] - 5, sh[1] - 2), (sh[0] + 5, sh[1] - 2),
               (hip[0] + 5, hip[1] + 2), (hip[0] - 5, hip[1] + 2),
               (sh[0] - 6, sh[1] + 8)], fill=COAT)
    d.polygon([(sh[0] + 1, sh[1] - 2), (sh[0] + 5, sh[1] - 2),
               (hip[0] + 5, hip[1] + 2), (hip[0] + 1, hip[1] + 2)], fill=COAT_D)
    d.polygon([(hip[0] - 6, hip[1]), (hip[0] + 6, hip[1]),
               (hip[0] + 7 + lean, hip[1] + 12), (hip[0] - 7, hip[1] + 12)],
              fill=COAT_D)
    # 头：偶数帧回头看东（枪火）、奇数帧看她/看路，急促切换
    look_back = f % 2 == 0
    hx = 15.0 + lean + (2.0 if look_back else -1.0)
    head(d, hx, 16 + bob, HSKIN, HHAIR, False)
    if not look_back:  # 脸转西：发盖东、眼西
        d.polygon([(hx + 1, 10 + bob), (hx + 5, 11 + bob), (hx + 5, 20 + bob),
                   (hx + 1, 21 + bob)], fill=HHAIR)
        d.rectangle([hx - 4.5, 16.5 + bob, hx - 3.5, 17.2 + bob],
                    fill=C(70, 230, 150))
    d.polygon([(10 + lean, 23 + bob), (20 + lean, 22 + bob),
               (21 + lean, 28 + bob), (10 + lean, 29 + bob)], fill=SCARF)
    limb(d, (11 + lean, 27 + bob), (4 + lean, 34 + bob + (f % 3)), SCARF_D, 3)  # 围巾尾飞
    # 双臂向东拉人、手抖
    trem = [0.0, 1.0, -0.8, 1.4, -1.0, 0.8, -0.6, 1.2][f]
    limb(d, (sh[0] + 2, sh[1] + 3), (38, 40 + bob + trem), COAT_D, 5)
    d.ellipse([36, 38 + bob + trem, 40, 42 + bob + trem], fill=HSKIN_D)
    limb(d, sh, (40, 46 + bob - trem), COAT_L, 5)
    d.ellipse([38, 44 + bob - trem, 42.5, 48.5 + bob - trem], fill=HSKIN)
    blood_blob(d, sh[0] + 4, sh[1] + 4, 3.0, 51 + f)
    limb(d, (sh[0] + 5, sh[1] + 7), (sh[0] + 7, hip[1] + 8), BLOOD_D, 2)
    return cleanup(img)


def hero_kneel_panic(f):
    """跪地止血慌乱：按压节奏乱、手抖、肩耸、回头看门口。"""
    img = Image.new("RGBA", (46, 84), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    press = [2.2, 0.4, 2.8, 1.0][f]        # 按压深浅不匀
    trem = [0.9, -1.1, 1.3, -0.7][f]
    hip = (18.0, 56.0); sh = (24.0 + trem * .4, 33.0 + press)
    limb(d, hip, (12, GROUND - 4), TROU, 7)
    limb(d, (12, GROUND - 4), (24, GROUND - 2), TROU_F, 5)
    d.polygon([(20, GROUND - 4), (30, GROUND - 4), (30, GROUND - 1),
               (20, GROUND - 1)], fill=BOOT)
    limb(d, (hip[0] + 2, hip[1]), (32, 62), TROU_F, 6)
    limb(d, (32, 62), (32, GROUND - 3), TROU_F, 5)
    d.polygon([(28, GROUND - 3), (39, GROUND - 3), (39, GROUND),
               (28, GROUND)], fill=BOOT)
    d.polygon([(sh[0] - 5, sh[1] - 2), (sh[0] + 5, sh[1] - 2),
               (hip[0] + 5, hip[1] + 2), (hip[0] - 5, hip[1] + 2),
               (sh[0] - 6, sh[1] + 8)], fill=COAT)
    d.polygon([(hip[0] - 6, hip[1]), (hip[0] + 6, hip[1]),
               (hip[0] + 7, hip[1] + 11), (hip[0] - 7, hip[1] + 11)],
              fill=COAT_D)
    head(d, 27 + trem * .5, 22 + press, HSKIN, HHAIR, False)
    if f == 2:  # 回头看露台方向一瞬
        d.polygon([(28, 16 + press), (33, 17 + press), (33, 26 + press),
                   (28, 27 + press)], fill=HHAIR)
    d.polygon([(21, 29 + press), (31, 28 + press), (32, 34 + press),
               (21, 35 + press)], fill=SCARF)
    limb(d, (11, 33 + press), (5, 41 + press), SCARF_D, 3)
    # 双臂下压、手抖错位
    limb(d, (sh[0] + 1, sh[1] + 3), (40 + trem, 58 + press), COAT_D, 5)
    limb(d, sh, (42 - trem, 62 + press), COAT_L, 5)
    d.ellipse([38 + trem, 56 + press, 44 + trem, 64 + press], fill=BLOOD)
    d.ellipse([39 - trem, 57 + press, 43 - trem, 61 + press], fill=HSKIN)
    blood_blob(d, sh[0] + 4, sh[1] + 5, 2.8, 81 + f)
    return cleanup(img)


if __name__ == "__main__":
    for f in range(8):
        detail(walk_frame(f, True, 0.0)).save(f"assets/woman-nude-{f}.png")
        detail(walk_frame(f, True, 1.0)).save(f"assets/woman-walk-{f}.png")
        detail(shower_frame(f, True)).save(f"assets/woman-shower-{f}.png")
        detail(dress_frame(f, True)).save(f"assets/woman-dress-{f}.png")
        sink(f).save(f"assets/woman-sink-{f}.png")
        table(f).save(f"assets/woman-table-{f}.png")
        cowgirl(f).save(f"assets/woman-cowgirl-{f}.png")
        cowgirl(f, shot=1).save(f"assets/woman-shot-{f}.png")
        hero_drag_panic(f).save(f"assets/hero-drag-{f}.png")
    for f in range(4):
        sitface(f).save(f"assets/woman-sitface-{f}.png")
        detail(sit_frame(f, True)).save(f"assets/woman-sit-{f}.png")
        detail(idle_frame(f)).save(f"assets/woman-idle-{f}.png")
        slump(f).save(f"assets/woman-slump-{f}.png")
        woman_drag_limp(f).save(f"assets/woman-drag-{f}.png")
        hero_kneel_panic(f).save(f"assets/hero-kneel-{f}.png")
    detail(woman_table_sit()).save("assets/woman-table-sit.png")
    dead().save("assets/woman-dead-0.png")
    # 帧表：各姿势细节近景
    cells = [("sink", sink(0)), ("table", table(0)), ("sofa", sitface(0)),
             ("cowgirl", cowgirl(2)), ("dead", dead()),
             ("drag-limp", woman_drag_limp(1)), ("walk", detail(walk_frame(0, True, 1.0))),
             ("nude", detail(walk_frame(0, True, 0.0)))]
    sheet = Image.new("RGBA", (4 * 190, 2 * 220), (24, 26, 34, 255))
    sd = ImageDraw.Draw(sheet)
    for i, (name, im) in enumerate(cells):
        big = im.resize((im.width * 2, im.height * 2), Image.NEAREST)
        x, y = (i % 4) * 190 + 15, (i // 4) * 220 + 25
        sheet.alpha_composite(big, (x, y))
        sd.text((x, y - 16), name, fill=(220, 226, 238, 255))
    sheet.save("opening-v15-woman-sheet.png")
    print("v15 woman frames written")
