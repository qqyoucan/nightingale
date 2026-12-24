#!/usr/bin/env python3
"""《夜莺》v16：Hao 选定候选1（深闷肉感）拆逐拍样本（程序合成，无版权）。

候选1 sfx-candidates/candidate-1-deep-flesh-loop 由 gen_sfx_candidates.py
的 beat_deep 合成：低频髋部撞击(thump+flesh) + 尾部短吸附(suck)。
本脚本用同一合成参数拆成两层逐拍触发，与顶动同步：
- sex_deep_{a,b,c}.ogg：撞击层，每周期最深处(0.3)触发，峰值对齐候选1
- sex_suck_{a,b,c}.ogg：吸附层，抽出时(0.8)触发，相对撞击约 -10dB
各3变体轮换防机械重复。输出 assets/audio/ambience/。
"""
import math, os, struct, subprocess
import numpy as np

SR = 44100
OUT = "assets/audio/ambience"
os.makedirs(OUT, exist_ok=True)


def lp(x, hz):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1.0 / (1.0 + (f / hz) ** 4)
    return np.fft.irfft(X * g, len(x))


def bp(x, lo, hi):
    return lp(x, hi) - lp(x, lo)


def write(buf, name, peak_target):
    buf = np.tanh(buf * 1.35)  # 与候选1相同的轻饱和
    buf = buf * (peak_target / max(1e-6, np.abs(buf).max()))
    # 首尾短淡化防爆音
    fade = int(0.004 * SR)
    buf[:fade] *= np.linspace(0, 1, fade)
    buf[-fade:] *= np.linspace(1, 0, fade)
    pcm = (buf * 32767).astype("<i2")
    wav = f"/tmp/{name}.wav"
    with open(wav, "wb") as fh:
        fh.write(b"RIFF" + struct.pack("<I", 36 + len(pcm) * 2) +
                 b"WAVEfmt " + struct.pack("<IHHIIHH", 16, 1, 1, SR,
                 SR * 2, 2, 16) + b"data" + struct.pack("<I", len(pcm) * 2) +
                 pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", wav,
                    "-c:a", "libvorbis", "-q:a", "6", f"{OUT}/{name}.ogg"],
                   check=True)
    rms = 20 * math.log10(float(np.sqrt((buf ** 2).mean())) + 1e-9)
    print(name, "dur", round(len(buf) / SR, 2),
          "peak", round(float(np.abs(buf).max()), 3), "rms_db", round(rms, 1))


def beat_parts(rng):
    """候选1 beat_deep 原参数，拆撞击/吸附两层。"""
    dur = 0.55; n = int(dur * SR); t = np.arange(n) / SR
    thump = np.sin(2 * np.pi * np.cumsum(78 * np.exp(-t * 16) + 44) / SR) \
        * np.exp(-t * 13) * 1.25
    flesh = lp(rng.standard_normal(n), 620) * np.exp(-t * 26) * 2.6
    suck = bp(rng.standard_normal(n), 240, 900) \
        * np.exp(-((t - 0.30) ** 2) / 0.004) * 0.55
    impact = (thump + flesh)[:int(0.42 * SR)]  # 撞击尾巴自然衰减完
    # 吸附层：把 0.30s 处的吸附包络提前到触发点后约 30ms
    suck_only = suck[int(0.20 * SR):int(0.55 * SR)]
    return impact, suck_only


for i, seed in enumerate([101, 111, 121]):
    rng = np.random.default_rng(seed)
    impact, suck = beat_parts(rng)
    tag = "abc"[i]
    write(impact, f"sex_deep_{tag}", 0.46)   # 峰值=候选1循环峰值
    write(suck, f"sex_suck_{tag}", 0.22)     # 吸附约低撞击 10dB
print("v16 sex sfx written to", OUT)
