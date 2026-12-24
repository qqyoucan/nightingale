#!/usr/bin/env python3
"""《夜莺》做爱撞击候选音效 x3（程序合成，无版权，2026-12-24 v15）。
Hao 判 v14 拍打声太卡通：候选全部去掉明亮水花/高频拍击，
只留低频肉感 + 黏液吸附/拉丝/气泡，循环演示约6秒供试听裁决。
输出 sfx-candidates/ 下 wav+ogg 各一份。游戏内本轮先消音，不接入。"""
import math, os, struct, subprocess
import numpy as np

SR = 44100
OUT = "sfx-candidates"
os.makedirs(OUT, exist_ok=True)


def lp(x, hz):
    """FFT 低通（砖墙略陡，配窗函数平滑）。"""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1.0 / (1.0 + (f / hz) ** 4)
    return np.fft.irfft(X * g, len(x))


def bp(x, lo, hi):
    return lp(x, hi) - lp(x, lo)


def write(buf, name):
    rms0 = float(np.sqrt((buf ** 2).mean())) + 1e-9
    gain = min(0.80 / max(1e-6, np.abs(buf).max()),
               (10 ** (-21.0 / 20.0)) / rms0)  # 三候选响度对齐再比音色
    buf = buf * gain
    pcm = (buf * 32767).astype("<i2")
    wav = f"{OUT}/{name}.wav"
    with open(wav, "wb") as fh:
        fh.write(b"RIFF" + struct.pack("<I", 36 + len(pcm) * 2) +
                 b"WAVEfmt " + struct.pack("<IHHIIHH", 16, 1, 1, SR,
                 SR * 2, 2, 16) + b"data" + struct.pack("<I", len(pcm) * 2) +
                 pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", wav,
                    "-c:a", "libvorbis", "-q:a", "6", f"{OUT}/{name}.ogg"],
                   check=True)
    rms = 20 * math.log10(float(np.sqrt((buf ** 2).mean())) + 1e-9)
    print(name, "dur", round(len(buf) / SR, 2), "rms_db", round(rms, 1))


def beat_deep(rng):
    """候选1 深闷肉感：低频髋部撞击为主，几乎无高频，尾部短吸附。"""
    dur = 0.55; n = int(dur * SR); t = np.arange(n) / SR
    thump = np.sin(2 * np.pi * np.cumsum(78 * np.exp(-t * 16) + 44) / SR) \
        * np.exp(-t * 13) * 1.25
    flesh = lp(rng.standard_normal(n), 620) * np.exp(-t * 26) * 2.6
    suck = bp(rng.standard_normal(n), 240, 900) \
        * np.exp(-((t - 0.30) ** 2) / 0.004) * 0.55
    return thump + flesh + suck


def beat_sticky(rng):
    """候选2 黏连拉丝：撞击更轻，重点是分离时黏液拉丝+气泡咕叽。"""
    dur = 0.72; n = int(dur * SR); t = np.arange(n) / SR
    thump = np.sin(2 * np.pi * np.cumsum(64 * np.exp(-t * 14) + 40) / SR) \
        * np.exp(-t * 11) * 0.85
    flesh = lp(rng.standard_normal(n), 480) * np.exp(-t * 22) * 1.9
    # 拉丝：共振下行 + 振幅颤动（黏滑），低通压暗不卡通
    f = 300 * np.exp(-t * 2.6) + 95
    gurgle = np.sin(2 * np.pi * np.cumsum(f) / SR) \
        * (0.55 + 0.45 * np.sin(2 * np.pi * 17 * t)) \
        * np.exp(-((t - 0.38) ** 2) / 0.020)
    gurgle = lp(gurgle, 720) * 0.9
    pops = np.zeros(n)
    for _ in range(18):
        at = rng.uniform(0.16, 0.62); i0 = int(at * SR)
        m = int(rng.uniform(0.010, 0.028) * SR); tt = np.arange(m) / SR
        pf = rng.uniform(260, 640)
        pops[i0:i0 + m] += np.sin(2 * np.pi * pf * tt) * np.exp(-tt * 130) \
            * rng.uniform(0.10, 0.30)
    return thump + flesh + gurgle + lp(pops, 900)


def beat_close(rng):
    """候选3 近距离湿润闷拍：中低频湿拍+水膜黏响，无亮水花。"""
    dur = 0.60; n = int(dur * SR); t = np.arange(n) / SR
    smack = bp(rng.standard_normal(n), 300, 1500) * np.exp(-t * 30) * 1.5
    thump = np.sin(2 * np.pi * np.cumsum(92 * np.exp(-t * 18) + 50) / SR) \
        * np.exp(-t * 15) * 1.0
    peel = bp(rng.standard_normal(n), 420, 1250) \
        * np.exp(-((t - 0.24) ** 2) / 0.0028) * 0.8
    drip = bp(rng.standard_normal(n), 500, 1600) \
        * np.exp(-((t - 0.42) ** 2) / 0.0016) * 0.35
    return smack + thump + peel + drip


def loop_demo(fn, seed):
    """约6秒循环演示：节拍间隔 0.92s→0.74s 略加速，每拍微变。"""
    rng = np.random.default_rng(seed)
    total = int(6.2 * SR)
    buf = np.zeros(total)
    at = 0.25; gap = 0.92
    while at < 5.4:
        b = fn(rng) * rng.uniform(0.92, 1.05)
        i0 = int(at * SR)
        buf[i0:i0 + len(b)] += b[:max(0, total - i0)]
        at += gap; gap = max(0.74, gap - 0.035)
    # 首尾短淡化，循环不爆音
    fade = int(0.03 * SR)
    buf[:fade] *= np.linspace(0, 1, fade)
    buf[-fade:] *= np.linspace(1, 0, fade)
    return np.tanh(buf * 1.35)  # 轻饱和压峰，三候选响度可比


write(loop_demo(beat_deep, 101), "candidate-1-deep-flesh-loop")
write(loop_demo(beat_sticky, 202), "candidate-2-sticky-peel-loop")
write(loop_demo(beat_close, 303), "candidate-3-close-wet-loop")
with open(f"{OUT}/README.txt", "w") as fh:
    fh.write(
        "《夜莺》做爱撞击候选音效（程序合成，无版权）\n"
        "v14 拍打声被判太卡通，本轮游戏内已消音，以下供试听裁决用/不用：\n"
        "candidate-1-deep-flesh-loop：深闷肉感，低频撞击为主，几乎无高频\n"
        "candidate-2-sticky-peel-loop：黏连拉丝，分离吸附+气泡咕叽最明显\n"
        "candidate-3-close-wet-loop：近距离湿润闷拍，中低频湿拍+黏响\n"
        "每段约6.2秒循环演示，节拍略加速；wav 与 ogg 内容相同。\n")
print("candidates written to", OUT)
