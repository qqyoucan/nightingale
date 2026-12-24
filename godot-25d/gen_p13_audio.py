#!/usr/bin/env python3
"""P1-3 程序合成音效（无版权）：自动武器扫射+弹着点、碎玻璃、心跳耳鸣。"""
import math, struct, subprocess
import numpy as np

SR = 44100
rng = np.random.default_rng(13)


def write_ogg(buf, path):
    buf = buf / max(1e-6, np.abs(buf).max()) * 0.92
    pcm = (buf * 32767).astype('<i2')
    raw = '/tmp/p13.wav'
    with open(raw, 'wb') as f:
        f.write(b'RIFF' + struct.pack('<I', 36 + len(pcm) * 2) +
                b'WAVEfmt ' + struct.pack('<IHHIIHH', 16, 1, 1, SR,
                SR * 2, 2, 16) + b'data' + struct.pack('<I', len(pcm) * 2) +
                pcm.tobytes())
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', raw,
                    '-c:a', 'libvorbis', '-q:a', '5', path], check=True)


def lowpass(x, hz):
    a = 1 - math.exp(-2 * math.pi * hz / SR)
    y = np.zeros_like(x); acc = 0.0
    for i in range(len(x)):
        acc += a * (x[i] - acc); y[i] = acc
    return y


def shot(dur=0.28):
    n = int(dur * SR); t = np.arange(n) / SR
    crack = rng.standard_normal(n) * np.exp(-t * 55)
    body = np.sin(2 * np.pi * (160 * np.exp(-t * 18) + 55) * t) * np.exp(-t * 16)
    tail = lowpass(rng.standard_normal(n), 900) * np.exp(-t * 7) * 0.7
    return crack * 0.9 + body * 0.8 + tail


# 扫射：三串点射（7+9+6发，约11发/秒）+ 弹着点噗噗/金属跳弹
dur = 4.6
buf = np.zeros(int(dur * SR))
t0 = 0.05
for burst, count in ((0, 7), (1, 9), (2, 6)):
    for i in range(count):
        at = t0 + burst * 1.25 + i * 0.088 + rng.uniform(-0.006, 0.006)
        s = shot() * rng.uniform(0.8, 1.05)
        i0 = int(at * SR)
        buf[i0:i0 + len(s)] += s[:len(buf) - i0]
        # 弹着点：延迟30-70ms的闷响/碎屑
        imp_t = at + rng.uniform(0.03, 0.07)
        n = int(0.09 * SR); tt = np.arange(n) / SR
        imp = lowpass(rng.standard_normal(n), 1400) * np.exp(-tt * 45)
        if rng.random() < 0.35:  # 跳弹尖啸
            f = rng.uniform(2400, 4200)
            imp += np.sin(2 * np.pi * f * tt) * np.exp(-tt * 30) * 0.25
        j0 = int(imp_t * SR)
        buf[j0:j0 + n] += imp * 0.55
write_ogg(buf, 'assets/audio/ambience/p13_gunfire.ogg')

# 碎玻璃：高频碎裂簇+落地叮当
dur = 1.8
buf = np.zeros(int(dur * SR))
for i in range(90):
    at = rng.uniform(0, 0.5) * (1 if i < 60 else 2.6)
    n = int(rng.uniform(0.03, 0.16) * SR); tt = np.arange(n) / SR
    f = rng.uniform(2600, 7200)
    seg = (np.sin(2 * np.pi * f * tt) +
           0.6 * np.sin(2 * np.pi * f * 1.47 * tt)) * np.exp(-tt * rng.uniform(25, 70))
    i0 = int(at * SR)
    if i0 + n < len(buf):
        buf[i0:i0 + n] += seg * rng.uniform(0.08, 0.3)
buf += rng.standard_normal(len(buf)) * np.exp(-np.arange(len(buf)) / SR * 9) * 0.12
write_ogg(buf, 'assets/audio/ambience/p13_glass.ogg')

# 心跳+耳鸣（中弹后主观声，6秒循环感）
dur = 6.0
buf = np.zeros(int(dur * SR)); t = np.arange(len(buf)) / SR
for beat in np.arange(0.2, dur - 0.6, 0.82):
    for off, gain in ((0.0, 1.0), (0.22, 0.65)):
        i0 = int((beat + off) * SR); n = int(0.24 * SR); tt = np.arange(n) / SR
        seg = np.sin(2 * np.pi * (58 * np.exp(-tt * 9) + 38) * tt) * np.exp(-tt * 11)
        buf[i0:i0 + n] += (seg * gain)[:len(buf) - i0]
buf += np.sin(2 * np.pi * 3900 * t) * 0.035 * np.exp(-t * 0.35)
buf *= np.minimum(1, np.minimum(t / 0.4, (dur - t) / 0.8))
write_ogg(buf, 'assets/audio/ambience/p13_heartbeat.ogg')
print('p13 audio written (synthesized, no copyright)')
