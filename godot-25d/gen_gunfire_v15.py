#!/usr/bin/env python3
"""《夜莺》v15 突袭枪声重做（程序合成，无版权）。
运行时逐发触发（与22发曳光同一时刻表）：对面楼顶枪口爆鸣3D声源、
弹道呼啸、弹着碎裂（墙/玻璃金属）、中弹入肉（闷响+血溅+衣物抽动）。
另生成 p13_gunfire.ogg 全混参考（同一时刻表，首发0.15s）。"""
import math, struct, subprocess
import numpy as np

SR = 44100
OUT = "assets/audio/ambience"


def write_ogg(buf, path, peak=0.92):
    buf = np.tanh(buf * 1.15)
    buf = buf / max(1e-6, np.abs(buf).max()) * peak
    pcm = (buf * 32767).astype("<i2")
    raw = "/tmp/gun15.wav"
    with open(raw, "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", 36 + len(pcm) * 2) +
                b"WAVEfmt " + struct.pack("<IHHIIHH", 16, 1, 1, SR,
                SR * 2, 2, 16) + b"data" + struct.pack("<I", len(pcm) * 2) +
                pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", raw,
                    "-c:a", "libvorbis", "-q:a", "6", path], check=True)
    print(path, round(len(buf) / SR, 2), "s")


def lp(x, hz):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X / (1.0 + (f / hz) ** 4), len(x))


def hp(x, hz):
    return x - lp(x, hz)


def bp(x, lo, hi):
    return lp(x, hi) - lp(x, lo)


def add(buf, seg, at, gain=1.0):
    i0 = int(at * SR)
    if i0 < len(buf):
        buf[i0:i0 + len(seg)] += seg[:len(buf) - i0] * gain


def muzzle(rng):
    """单发枪口：超音速弹道裂响 + 枪口爆鸣低频 + 枪机声 + 楼宇回声。"""
    dur = 0.95; n = int(dur * SR); t = np.arange(n) / SR
    crack = hp(rng.standard_normal(n), 1800) * np.exp(-t * 95) * 1.15
    crack += bp(rng.standard_normal(n), 900, 5200) * np.exp(-t * 42) * 0.8
    blast = lp(rng.standard_normal(n), 780) * np.exp(-t * 24) * 3.4
    boom = np.sin(2 * np.pi * np.cumsum(175 * np.exp(-t * 20) + 52) / SR) \
        * np.exp(-t * 15) * 1.05
    mech = bp(rng.standard_normal(n), 2200, 6500) \
        * np.exp(-((t - 0.028) ** 2) / 0.00008) * 0.35
    dry = crack + blast + boom + mech
    out = dry.copy()
    # 城市楼宇回声：逐次更暗更弱的反射（对面楼顶/街谷）
    for delay, gain, hz in ((0.11, 0.34, 1500), (0.23, 0.22, 950),
                            (0.41, 0.13, 620), (0.68, 0.07, 420)):
        add(out, lp(dry, hz), delay, gain)
    return out


def whiz(rng):
    """弹道呼啸：近身掠过的多普勒噪声扫频，峰值在中段。"""
    dur = 0.20; n = int(dur * SR); t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    out = np.zeros(n)
    chunk = 256
    for i in range(0, n, chunk):
        k = i / n
        center = 5200 * (1 - k) + 1100 * k
        seg = noise[i:i + chunk]
        # 简易单极点带通近似：低通后减更低通
        out[i:i + chunk] = bp(seg, center * 0.45, center * 1.7) \
            if len(seg) > 32 else seg
    env = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.6
    chirp = np.sin(2 * np.pi * np.cumsum(3400 * np.exp(-t * 7) + 700) / SR) \
        * env * 0.10
    return out * env * 2.2 + chirp


def impact_wall(rng):
    """弹着墙体/混凝土：闷碎 + 碎屑落地。"""
    dur = 0.34; n = int(dur * SR); t = np.arange(n) / SR
    crunch = lp(rng.standard_normal(n), 1700) * np.exp(-t * 38) * 2.4
    thud = np.sin(2 * np.pi * np.cumsum(130 * np.exp(-t * 26) + 58) / SR) \
        * np.exp(-t * 24) * 0.7
    out = crunch + thud
    for _ in range(9):  # 碎屑小点
        at = rng.uniform(0.03, 0.26); m = int(rng.uniform(0.008, 0.025) * SR)
        tt = np.arange(m) / SR
        add(out, bp(rng.standard_normal(m), 1800, 6000) * np.exp(-tt * 120),
            at, rng.uniform(0.12, 0.4))
    return out


def impact_glass(rng):
    """弹着玻璃/金属栏杆：脆裂 + 跳弹尖啸衰减。"""
    dur = 0.42; n = int(dur * SR); t = np.arange(n) / SR
    out = hp(rng.standard_normal(n), 2600) * np.exp(-t * 30) * 0.85
    for _ in range(14):
        at = rng.uniform(0, 0.22); m = int(rng.uniform(0.02, 0.09) * SR)
        tt = np.arange(m) / SR; f = rng.uniform(2800, 7600)
        add(out, (np.sin(2 * np.pi * f * tt)
                  + 0.5 * np.sin(2 * np.pi * f * 1.51 * tt))
            * np.exp(-tt * rng.uniform(35, 80)), at, rng.uniform(0.08, 0.26))
    f0 = rng.uniform(2600, 3800)  # 跳弹啸叫下行
    out += np.sin(2 * np.pi * np.cumsum(f0 * np.exp(-t * 5.5) + 500) / SR) \
        * np.exp(-t * 11) * 0.16
    return out


def body_hit(rng):
    """中弹入肉：低频闷响 + 湿润吸附 + 血溅细声 + 衣物摩擦/身体抽动。
    克制：无夸张喷溅高频，重点是沉闷与衣物声。"""
    dur = 0.55; n = int(dur * SR); t = np.arange(n) / SR
    thump = np.sin(2 * np.pi * np.cumsum(98 * np.exp(-t * 22) + 46) / SR) \
        * np.exp(-t * 17) * 1.25
    punch = lp(rng.standard_normal(n), 560) * np.exp(-t * 34) * 2.8
    squelch = bp(rng.standard_normal(n), 260, 880) \
        * np.exp(-((t - 0.055) ** 2) / 0.0016) * 0.65
    spray = hp(rng.standard_normal(n), 3400) \
        * np.exp(-((t - 0.10) ** 2) / 0.006) * 0.13  # 血溅细声，压低
    cloth = bp(rng.standard_normal(n), 750, 2600) \
        * (np.exp(-((t - 0.13) ** 2) / 0.004)
           + 0.7 * np.exp(-((t - 0.24) ** 2) / 0.006)) * 0.42
    jerk = np.sin(2 * np.pi * np.cumsum(72 * np.exp(-t * 14) + 40) / SR) \
        * np.exp(-((t - 0.16) ** 2) / 0.003) * 0.55  # 身体抽动闷响
    return thump + punch + squelch + spray + cloth + jerk


rng = np.random.default_rng(15)
shots = [muzzle(rng) for _ in range(3)]
whizs = [whiz(rng) for _ in range(2)]
walls = [impact_wall(rng) for _ in range(2)]
glasses = [impact_glass(rng) for _ in range(2)]
hits = [body_hit(rng) for _ in range(3)]
for i, s in enumerate(shots):
    write_ogg(s, f"{OUT}/gun_shot_{'abc'[i]}.ogg")
for i, s in enumerate(whizs):
    write_ogg(s, f"{OUT}/bullet_whiz_{'ab'[i]}.ogg", 0.80)
for i, s in enumerate(walls):
    write_ogg(s, f"{OUT}/impact_wall_{'ab'[i]}.ogg", 0.85)
for i, s in enumerate(glasses):
    write_ogg(s, f"{OUT}/impact_glass_{'ab'[i]}.ogg", 0.80)
for i, s in enumerate(hits):
    write_ogg(s, f"{OUT}/body_hit_{'abc'[i]}.ogg", 0.88)

# 全混参考：与曳光同一时刻表（首发0.15s，三串7+9+6=22发）
times = []
for burst, count in ((0, 7), (1, 9), (2, 6)):
    for i in range(count):
        times.append(0.15 + burst * 1.25 + i * 0.088)
buf = np.zeros(int(4.6 * SR))
hit_idx = {6, 10, 16}
for i, at in enumerate(times):
    add(buf, shots[i % 3], at, 0.95)
    add(buf, whizs[i % 2], at + 0.012, 0.55)
    if i in hit_idx:
        add(buf, hits[i % 3], at + 0.02, 0.95)
    elif i % 4 == 3:
        add(buf, glasses[i % 2], at + 0.025, 0.6)
    else:
        add(buf, walls[i % 2], at + 0.025, 0.65)
write_ogg(buf, f"{OUT}/p13_gunfire.ogg")
print("gunfire v15 written, shots at", [round(x, 3) for x in times])
