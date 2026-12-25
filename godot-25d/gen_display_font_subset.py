#!/usr/bin/env python3
"""Subset battle display fonts (Smiley Sans Oblique + Anton) to project text.

Sources (OFL 1.1, see assets/fonts/LICENSE-*.txt):
  Smiley Sans v2.0.1  https://github.com/atelier-anchor/smiley-sans
  Anton               https://github.com/google/fonts/tree/main/ofl/anton
Usage: python3 gen_display_font_subset.py [smiley.ttf] [anton.ttf]
Defaults: /tmp/fonts/SmileySans-Oblique.ttf /tmp/fonts/Anton-Regular.ttf
Fails if any battle display glyph is missing from the subset.
"""
import pathlib
import sys

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parent
OUT_DIR = ROOT / "assets/fonts"
BATTLE = "快攻重防御闪避交锋撤退局势应急留力生命体力天气晴阴雨清道夫夜莺血契虚影阶梯连环肾上腺素破绽卡壳浪涌事件HaoEXECUTEPAIRSTGHMLNCLFUD0123456789/%·： xX.-→←"  # P5-C FLUSH RUN/LADDER+特殊/事件字  # 空格/x/点/箭头必须入子集, 否则体力链豆腐块
sys.path.insert(0, str(ROOT))
from gen_font_subset import collect_chars  # noqa: E402


def make(src: str, out_name: str, chars: set) -> int:
    font = TTFont(src)
    cmap = font.getBestCmap()
    keep = {c for c in chars if ord(c) in cmap}
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    opts.recalc_bounds = True
    opts.recalc_timestamp = False
    ss = subset.Subsetter(options=opts)
    ss.populate(text="".join(sorted(keep)))
    ss.subset(font)
    out = OUT_DIR / out_name
    font.save(out)
    check = TTFont(out).getBestCmap()
    missing = [c for c in BATTLE if ord(c) not in check]
    print(out_name, "glyphs", len(check), "bytes", out.stat().st_size,
          "battle missing", missing if missing else "none")
    return 1 if missing and "smiley" in out_name else 0


def main() -> int:
    smiley = sys.argv[1] if len(sys.argv) > 1 else "/tmp/fonts/SmileySans-Oblique.ttf"
    anton = sys.argv[2] if len(sys.argv) > 2 else "/tmp/fonts/Anton-Regular.ttf"
    chars = collect_chars() | set(BATTLE)
    rc = make(smiley, "smiley_display_subset.ttf", chars)
    rc |= make(anton, "anton_display_subset.ttf", set(BATTLE))
    print("DISPLAY FONT SUBSET", "FAIL" if rc else "OK")
    return rc


if __name__ == "__main__":
    sys.exit(main())
