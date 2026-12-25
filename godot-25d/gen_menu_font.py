#!/usr/bin/env python3
"""主菜单宋体子集: Noto Serif CJK SC Bold (OFL) 按 title_menu.gd 用字裁剪。"""
import pathlib, string
from fontTools import subset
from fontTools.ttLib import TTFont
ROOT = pathlib.Path(__file__).resolve().parent
chars = set(string.printable + "，。、；：？！·…—「」《》（）↑↓€")
chars.update((ROOT / "scripts/title_menu.gd").read_text(encoding="utf-8"))
chars.update((ROOT / "scripts/main.gd").read_text(encoding="utf-8")[:0])
chars.update("夜莺活着的人都有价码点击继续游戏新读取存档设置退出确认开始返回暂无有效一第天音乐环境音效量动态效果开关闭操作方式触摸摇杆语言中文全屏现有不会立即删除推进开篇后将写入进度")
font = TTFont("/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc", fontNumber=2)
cmap = font.getBestCmap()
absent = sorted(c for c in chars if ord(c) not in cmap and not c.isspace())
print("absent", absent)
chars = {c for c in chars if ord(c) in cmap}
opts = subset.Options(); opts.layout_features = ["*"]; opts.name_IDs = ["*"]
opts.notdef_outline = True; opts.recalc_bounds = True; opts.recalc_timestamp = False
ss = subset.Subsetter(options=opts); ss.populate(text="".join(sorted(chars))); ss.subset(font)
out = ROOT / "assets/fonts/noto_serif_menu_subset.ttf"
font.save(out); print("wrote", out, out.stat().st_size, "chars", len(chars))
