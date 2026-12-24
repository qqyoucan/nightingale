#!/usr/bin/env python3
"""v17 映月帧去骨骼感：v15 在肤面画的深色骨骼/关节线
(WSKIN_DD 脊背线/膝椭圆/肢体分界线) 实机像骨头外露。
改法：深线降为柔和肤影；躯干四肢肤色轮廓外扩1px增肉感
（脸/手 y<30 不扩），保留大腿小腿乳房发型等体积细节。"""
from PIL import Image, ImageDraw
from gen_walk_v7 import C, cleanup
from gen_opening_v9 import WSKIN, WSKIN_D, walk_frame, dress_frame, sit_frame, idle_frame, shower_frame
from gen_opening_v11 import woman_table_sit
import gen_woman_v15 as v15

SOFT = C(154, 106, 76)      # 柔和肤影（原骨骼线 116,78,56 太深太硬）
DD = v15.WSKIN_DD[:3]
SKINS = {WSKIN[:3], WSKIN_D[:3], v15.WSKIN_L[:3], SOFT, DD}

def flesh(img):
    img = img.convert("RGBA"); w, h = img.size
    px = img.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a and (r, g, b) == DD:
                px[x, y] = SOFT
    # 肤色外扩1px（仅身体区），透明像素邻肤>=1 且非发/衣间隙深处
    src = img.copy(); sp = src.load(); op = img.load()
    for y in range(30, h):
        for x in range(w):
            if sp[x, y][3]:
                continue
            n = 0; col = None
            for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
                nx, ny = x+dx, y+dy
                if 0 <= nx < w and 0 <= ny < h and sp[nx, ny][3] \
                        and sp[nx, ny][:3] in SKINS:
                    n += 1; col = sp[nx, ny]
            if n >= 1:
                op[x, y] = WSKIN_D if col[:3] != WSKIN[:3] else WSKIN
    return cleanup(img)

if __name__ == "__main__":
    for f in range(8):
        flesh(v15.detail(walk_frame(f, True, 0.0))).save(f"assets/woman-nude-{f}.png")
        flesh(v15.detail(walk_frame(f, True, 1.0))).save(f"assets/woman-walk-{f}.png")
        flesh(v15.detail(shower_frame(f, True))).save(f"assets/woman-shower-{f}.png")
        flesh(v15.detail(dress_frame(f, True))).save(f"assets/woman-dress-{f}.png")
        flesh(v15.sink(f)).save(f"assets/woman-sink-{f}.png")
        flesh(v15.table(f)).save(f"assets/woman-table-{f}.png")
        flesh(v15.cowgirl(f)).save(f"assets/woman-cowgirl-{f}.png")
        flesh(v15.cowgirl(f, shot=1)).save(f"assets/woman-shot-{f}.png")
    for f in range(4):
        flesh(v15.sitface(f)).save(f"assets/woman-sitface-{f}.png")
        flesh(v15.detail(sit_frame(f, True))).save(f"assets/woman-sit-{f}.png")
        flesh(v15.detail(idle_frame(f))).save(f"assets/woman-idle-{f}.png")
        flesh(v15.slump(f)).save(f"assets/woman-slump-{f}.png")
        flesh(v15.woman_drag_limp(f)).save(f"assets/woman-drag-{f}.png")
    flesh(v15.detail(woman_table_sit())).save("assets/woman-table-sit.png")
    flesh(v15.dead()).save("assets/woman-dead-0.png")
    cells = [("sink", flesh(v15.sink(0))), ("table", flesh(v15.table(0))),
             ("sofa", flesh(v15.sitface(0))), ("cowgirl", flesh(v15.cowgirl(2))),
             ("dead", flesh(v15.dead())), ("drag-limp", flesh(v15.woman_drag_limp(1))),
             ("walk", flesh(v15.detail(walk_frame(0, True, 1.0)))),
             ("nude", flesh(v15.detail(walk_frame(0, True, 0.0))))]
    sheet = Image.new("RGBA", (4*190, 2*220), (24, 26, 34, 255))
    sd = ImageDraw.Draw(sheet)
    for i, (name, im) in enumerate(cells):
        big = im.resize((im.width*2, im.height*2), Image.NEAREST)
        x, y = (i % 4)*190 + 15, (i // 4)*220 + 25
        sheet.alpha_composite(big, (x, y)); sd.text((x, y-16), name, fill=(220,226,238,255))
    sheet.save("opening-v17-woman-sheet.png")
    print("v17 woman frames written")
