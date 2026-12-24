#!/usr/bin/env python3
"""场景光照审计(Hao 2026-12-24 19:23): 人物/模型禁止 unshaded 直接贴图。
例外: 特效(刀影/血/示踪/雾/交互点/电视屏/接触影)与 UI/招牌发光字, 逐项列明。"""
import re, sys
EXCEPT_OK = ["hero_eye","hero_blood","bt_arc","trail","blob","fog","tv_screen","marker","dot","sign","neon","puff","rain","glowdot","steam","tracer","bt-glow","光池","滴水","水面","涟漪","刀影","decal","outline","_light_pool","add_blend","blend_mode_add"]
bad = []
for path in ["scripts/main.gd", "scripts/battle_group.gd", "scripts/interior_guests.gd"]:
    lines = open(path).readlines()
    for i, line in enumerate(lines, 1):
        if re.search(r"\.shaded\s*=\s*false|SHADING_MODE_UNSHADED", line):
            ctx = "".join(lines[max(0,i-6):i]).lower()
            if any(k in ctx for k in EXCEPT_OK) or "特效" in ctx or "例外" in ctx:
                print(f"例外 {path}:{i}: {line.strip()}")
            else:
                bad.append(f"{path}:{i}: {line.strip()}")
print("unshaded 人物/模型材质数 =", len(bad))
for b in bad: print("违规", b)
sys.exit(1 if bad else 0)
