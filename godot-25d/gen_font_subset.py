#!/usr/bin/env python3
"""Rebuild Nightingale font subset from all runtime text; fail on any missing glyph.

v26 root cause: healthy-version/battle text was added without rebuilding
the subset, so 29 chars (incl. the two in the version button) rendered as tofu.
Usage: python3 gen_font_subset.py
"""
import pathlib
import string
import sys

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parent
SRC = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
SRC_INDEX = 2  # Noto Sans CJK SC
OUT = ROOT / "assets/fonts/noto_sc_subset.ttf"
TEXT_SUFFIXES = {".gd", ".tscn", ".godot", ".cfg", ".json", ".txt", ".tres"}
SKIP_DIRS = {"export", "capture", ".godot", "__pycache__"}
SAFETY = (
    string.printable
    + "，。、；：？！·…—「」『』《》〈〉【】（）〔〕“”‘’"
    + "€£¥$%+-*/=<>()[]{}#@&|~^_.,:;!?'" + '"'
    + "◇◆○●□■△▲▽▼→←↑↓×÷±°℃"
    + "健康版完整版切换"  # 版本按钮探针字, 文案增删不缺字
    + "０１２３４５６７８９ＡＢＣＤＥＦＧＨＩＪＫＬＭＮＯＰＱＲＳＴＵＶＷＸＹＺ"
    + "ａｂｃｄｅｆｇｈｉｊｋｌｍｎｏｐｑｒｓｔｕｖｗｘｙｚ"
)


def collect_chars():
    chars = set(SAFETY)
    files = []
    for p in sorted(ROOT.rglob("*")):
        if any(part in SKIP_DIRS for part in p.parts):
            continue
        if p.is_file() and p.suffix in TEXT_SUFFIXES:
            files.append(p)
            chars.update(p.read_text(encoding="utf-8", errors="ignore"))
    chars = {c for c in chars if not c.isspace() or c == " "}
    print("text files", len(files), "chars", len(chars))
    return chars


def main():
    chars = collect_chars()
    font = TTFont(SRC, fontNumber=SRC_INDEX)
    src_cmap = font.getBestCmap()
    absent = sorted(c for c in chars if ord(c) not in src_cmap)
    if absent:
        print("absent in source font:", " ".join("%s(U+%04X)" % (c, ord(c)) for c in absent))
        chars -= set(absent)
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    opts.recalc_bounds = True
    opts.recalc_timestamp = False
    ss = subset.Subsetter(options=opts)
    ss.populate(text="".join(sorted(chars)))
    ss.subset(font)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    font.save(OUT)
    check = TTFont(OUT)
    cmap = check.getBestCmap()
    missing = sorted(c for c in chars if ord(c) not in cmap)
    print("subset cmap", len(cmap), "bytes", OUT.stat().st_size)
    for probe in ("版本：健康版（点切换）", "版本：完整版（点切换）", "尝尝，我特意绕去老街买的。"):
        bad = [c for c in probe if ord(c) not in cmap]
        print("probe", probe, "missing", bad if bad else "none")
    if missing:
        print("FAIL still missing:", " ".join(missing))
        return 1
    print("FONT SUBSET OK no missing glyphs")
    return 0


if __name__ == "__main__":
    sys.exit(main())
