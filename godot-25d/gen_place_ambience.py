#!/usr/bin/env python3
"""《夜莺》场所专属环境音程序合成(Hao 2026-12-24: 每场所自己的音效,不再沙沙声)。

真实音源缺口(列清单待 Hao 提供): 意大利酒吧人声已有 bar_it_ordering_loop
真实 loop 作 BAR 人声层; 本脚本只合成细节层(杯碟/蒸汽/收银)与
诊所/杂货/维修三场所 loop。诊所仪器滴声、杂货冷柜、维修工具均为
程序合成, 成熟克制: 低通噪声底+稀疏事件, 无卡通蜂鸣。
输出 24s 立体声无缝 loop ogg -> assets/audio/ambience/place_*.ogg
"""
import subprocess, wave
import numpy as np

SR = 44100
DUR = 24.0
N = int(SR * DUR)
rng = np.random.default_rng(20261224)


def periodic_noise(lo, hi, seed):
    """FFT 带限噪声, 天然周期无缝。"""
    r = np.random.default_rng(seed)
    spec = np.fft.rfft(r.standard_normal(N))
    f = np.fft.rfftfreq(N, 1 / SR)
    mask = (f >= lo) & (f <= hi)
    # 频带边缘平滑滚降, 避免嘶声
    edge = np.clip((f - lo) / max(lo, 1), 0, 1) * np.clip((hi - f) / (hi * 0.5), 0, 1)
    y = np.fft.irfft(spec * mask * edge, N)
    return y / (np.std(y) + 1e-9)


def add_event(buf, sig, at, pan=0.0, gain=1.0):
    """事件环绕写入(loop 首尾无缝)。"""
    i0 = int(at * SR)
    idx = (i0 + np.arange(len(sig))) % N
    buf[idx, 0] += sig * gain * np.sqrt(0.5 * (1 - pan))
    buf[idx, 1] += sig * gain * np.sqrt(0.5 * (1 + pan))


def clink(freq, dur=0.35, decay=18.0):
    t = np.arange(int(SR * dur)) / SR
    y = (np.sin(2 * np.pi * freq * t) + 0.55 * np.sin(2 * np.pi * freq * 2.76 * t)
         + 0.25 * np.sin(2 * np.pi * freq * 5.4 * t)) * np.exp(-decay * t)
    return y * np.minimum(1, t * 400)


def beep(freq, dur=0.09, gain=0.5):
    t = np.arange(int(SR * dur)) / SR
    env = np.sin(np.pi * t / dur) ** 2
    return gain * np.sin(2 * np.pi * freq * t) * env


def hiss(dur, lo=2500, hi=7000, seed=1):
    n = int(SR * dur)
    r = np.random.default_rng(seed)
    spec = np.fft.rfft(r.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    y = np.fft.irfft(spec * ((f >= lo) & (f <= hi)), n)
    t = np.arange(n) / SR
    env = np.minimum(1, t / 0.25) * np.minimum(1, (dur - t) / 0.4)
    return y / (np.std(y) + 1e-9) * env


def rustle(dur, seed):
    n = int(SR * dur)
    r = np.random.default_rng(seed)
    y = np.convolve(r.standard_normal(n), np.ones(24) / 24, mode="same")
    t = np.arange(n) / SR
    env = (np.sin(np.pi * t / dur) ** 2) * (0.6 + 0.4 * np.sin(2 * np.pi * 7 * t))
    return y / (np.std(y) + 1e-9) * env


def hum(freqs, gains):
    t = np.arange(N) / SR
    y = sum(g * np.sin(2 * np.pi * f * t) for f, g in zip(freqs, gains))
    return np.stack([y, y], axis=1)


def finish(buf, name, rms_db=-27.0):
    rms = np.sqrt(np.mean(buf ** 2))
    buf *= 10 ** (rms_db / 20) / rms
    peak = np.max(np.abs(buf))
    if peak > 0.7:
        buf *= 0.7 / peak
    pcm = (buf * 32767).astype(np.int16)
    wav = f"/tmp/{name}.wav"
    with wave.open(wav, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    out = f"assets/audio/ambience/{name}.ogg"
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", wav,
                    "-c:a", "libvorbis", "-q:a", "5", out], check=True)
    print(name, "rms", round(20 * np.log10(np.sqrt(np.mean(buf**2))), 1),
          "peak", round(float(np.max(np.abs(buf))), 3))


# ---- BAR 细节层: 杯碟/咖啡机蒸汽/收银机/冰箱低鸣(人声用真实意语 loop) ----
b = np.stack([periodic_noise(60, 420, 11), periodic_noise(60, 420, 12)], axis=1) * 0.10
b += hum([100, 200], [0.012, 0.005])
for i, at in enumerate([1.2, 3.8, 6.1, 9.4, 12.7, 15.3, 18.9, 21.6]):
    add_event(b, clink(rng.uniform(2400, 4200)), at, rng.uniform(-0.6, 0.6), 0.10)
    if i % 3 == 0:
        add_event(b, clink(rng.uniform(1800, 2600), 0.25, 24), at + 0.14,
                  rng.uniform(-0.5, 0.5), 0.06)
for at in [4.6, 13.8, 20.2]:  # 蒸汽奶泡
    add_event(b, hiss(1.6, seed=int(at * 10)), at, 0.25, 0.055)
for at in [7.9, 17.1]:  # 收银: 抽屉滑+硬币
    add_event(b, rustle(0.35, int(at * 7)), at, -0.2, 0.10)
    add_event(b, clink(5200, 0.18, 30), at + 0.32, -0.2, 0.05)
    add_event(b, beep(1560, 0.07, 0.25), at + 0.55, -0.2, 0.10)
finish(b, "place_bar_detail_loop")

# ---- 诊所: 空调低鸣+冷藏压缩机+仪器滴声(稀疏柔和)+纸页 ----
c = np.stack([periodic_noise(50, 300, 21), periodic_noise(50, 300, 22)], axis=1) * 0.16
c += hum([100, 200, 300], [0.020, 0.008, 0.003])
t = np.arange(N) / SR
comp = 0.5 + 0.5 * np.sin(2 * np.pi * t / DUR)  # 压缩机周期启停感
c += np.stack([periodic_noise(300, 900, 23)] * 2, axis=1) * 0.020 * comp[:, None]
for at in [2.0, 6.0, 10.0, 14.0, 18.0, 22.0]:  # 监护滴声, 远而柔
    add_event(c, beep(880, 0.07, 0.30), at, 0.45, 0.055)
add_event(c, rustle(0.8, 31), 8.4, -0.4, 0.05)
add_event(c, rustle(0.6, 32), 19.7, 0.3, 0.04)
finish(c, "place_clinic_loop", -30.0)

# ---- ALIMENTARI 杂货: 冷柜嗡鸣风扇+扫码+纸箱+瓶罐 ----
g = np.stack([periodic_noise(60, 520, 41), periodic_noise(60, 520, 42)], axis=1) * 0.15
g += hum([100, 200], [0.030, 0.012])
g += np.stack([periodic_noise(500, 1600, 43)] * 2, axis=1) * 0.018
for at in [3.1, 9.8, 16.4, 21.9]:
    add_event(g, beep(2093, 0.08, 0.35), at, -0.3, 0.07)
for at in [5.6, 12.2, 19.0]:
    add_event(g, rustle(1.0, int(at * 3)), at, rng.uniform(-0.5, 0.5), 0.09)
for at in [7.4, 14.7]:
    add_event(g, clink(rng.uniform(1500, 2200), 0.3, 20), at, 0.4, 0.06)
finish(g, "place_grocery_loop", -28.0)

# ---- 维修铺: 风扇+终端嗡鸣+金属工具+棘轮+远处电钻短促 ----
r_ = np.stack([periodic_noise(70, 700, 51), periodic_noise(70, 700, 52)], axis=1) * 0.15
r_ += hum([100, 200, 400], [0.018, 0.007, 0.004])
for at in [2.4, 8.1, 13.6, 19.8]:
    add_event(r_, clink(rng.uniform(900, 1800), 0.4, 14), at,
              rng.uniform(-0.6, 0.6), 0.09)
for at in [5.9, 16.2]:  # 棘轮咔哒串
    for k in range(7):
        add_event(r_, clink(3200, 0.05, 90), at + k * 0.09, 0.3, 0.045)
add_event(r_, hiss(0.9, 900, 2600, 61), 11.3, -0.45, 0.05)  # 电钻远声
add_event(r_, beep(1320, 0.06, 0.25), 21.4, 0.2, 0.06)  # 终端提示
finish(r_, "place_repair_loop", -28.0)
print("DONE")
