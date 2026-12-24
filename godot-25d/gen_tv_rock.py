#!/usr/bin/env python3
"""电视滑稽摇滚：程序合成原创曲（无版权/自有），16秒无缝循环。
120bpm 8小节，I-V-vi-IV 走向，弹跳贝斯+卡祖笛式方波主音+
吉他式和弦切分+鼓组，最后整体低通闷声（电视小喇叭感）。"""
import math, random, struct, subprocess
import numpy as np

SR = 44100
DUR = 16.0
N = int(SR * DUR)
random.seed(7)
buf = np.zeros(N)

def add(tone, start, dur, gain=1.0):
    i0 = int(start * SR); n = int(dur * SR)
    seg = tone[:n] * gain
    idx = (i0 + np.arange(n)) % N
    buf[idx] += seg

def env(n, a=0.005, d=0.25):
    e = np.ones(n)
    na = int(a * SR)
    e[:na] = np.linspace(0, 1, na)
    e *= np.exp(-np.arange(n) / (d * SR))
    return e

def note(freq, dur, kind="kazoo"):
    n = int(dur * SR); t = np.arange(n) / SR
    if kind == "kazoo":  # 方波+颤音+滑音，滑稽
        f = freq * (1 + 0.012 * np.sin(2 * np.pi * 6 * t)) * \
            (1 - 0.06 * np.exp(-t * 18))
        ph = 2 * np.pi * np.cumsum(f) / SR
        w = np.sign(np.sin(ph)) * 0.6 + 0.4 * np.sin(ph)
        return w * env(n, 0.01, dur * 0.9)
    if kind == "bass":  # 弹跳三角+正弦
        w = np.sin(2 * np.pi * freq * t) + 0.5 * np.sin(4 * np.pi * freq * t)
        return w * env(n, 0.004, 0.16)
    if kind == "stab":  # 和弦切分（锯齿叠）
        w = np.zeros(n)
        for m in (1, 1.26, 1.5):
            w += 2 * ((freq * m * t) % 1) - 1
        return w / 3 * env(n, 0.003, 0.09)
    if kind == "kick":
        f = 130 * np.exp(-t * 22) + 45
        return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(n, 0.002, 0.11)
    if kind == "snare":
        nz = np.random.randn(n)
        return nz * env(n, 0.002, 0.07)
    if kind == "hat":
        nz = np.diff(np.random.randn(n + 1))
        return nz * env(n, 0.001, 0.03)
    if kind == "boing":  # 滑稽滑音点缀
        f = freq * np.exp(1.2 * np.sin(2 * np.pi * 3 * t) * np.exp(-t * 4))
        return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(n, 0.005, 0.3)

# C 大调 I-V-vi-IV，每小节2秒，根音 C2 G2 A2 F2
roots = [65.41, 98.0, 110.0, 87.31]
melody = [  # 每小节8个八分音（半音偏移，0=休止）
    [12, 0, 16, 19, 16, 12, 9, 12],
    [14, 0, 19, 23, 19, 14, 11, 14],
    [12, 0, 16, 21, 19, 16, 12, 9],
    [17, 0, 21, 24, 21, 17, 14, 12],
]
for bar in range(8):
    bt = bar * 2.0
    root = roots[bar % 4]
    mel = melody[bar % 4]
    for i in range(8):  # 八分音符网格 0.25s
        t = bt + i * 0.25
        add(note(root * (2 if i % 4 == 2 else 1), 0.24, "bass"), t, 0.24, 0.55)
        add(note(0, 0.05, "hat"), t, 0.05, 0.16 if i % 2 else 0.10)
        if i % 4 == 0:
            add(note(0, 0.2, "kick"), t, 0.2, 0.9)
        if i % 4 == 2:
            add(note(0, 0.15, "snare"), t, 0.15, 0.35)
        if i in (3, 6):  # 切分和弦
            add(note(root * 4, 0.18, "stab"), t, 0.18, 0.20)
        m = mel[i]
        if m:
            add(note(root * 4 * 2 ** (m / 12), 0.26, "kazoo"), t, 0.26, 0.34)
    if bar % 4 == 3:  # 小节末 boing
        add(note(220, 0.5, "boing"), bt + 1.5, 0.5, 0.22)

# 低通闷声（电视小喇叭）：一阶低通约900Hz + 轻微失真
x = np.tanh(buf * 1.4)
alpha = 1 - math.exp(-2 * math.pi * 900 / SR)
y = np.zeros(N); acc = 0.0
for i in range(N):
    acc += alpha * (x[i] - acc)
    y[i] = acc
# 无缝：首尾交叉淡化已由循环网格保证，归一化
y *= 0.85 / max(1e-6, np.abs(y).max())
pcm = (y * 32767).astype('<i2')
with open('/tmp/tv_rock.wav', 'wb') as f:
    f.write(b'RIFF' + struct.pack('<I', 36 + len(pcm) * 2) + b'WAVEfmt ' +
            struct.pack('<IHHIIHH', 16, 1, 1, SR, SR * 2, 2, 16) +
            b'data' + struct.pack('<I', len(pcm) * 2) + pcm.tobytes())
subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', '/tmp/tv_rock.wav',
                '-c:a', 'libvorbis', '-q:a', '4',
                'assets/audio/ambience/apartment_tv_loop.ogg'], check=True)
print('tv comedic rock written (original, synthesized, no copyright)')
