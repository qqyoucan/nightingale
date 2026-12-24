#!/usr/bin/env python3
"""做爱段程序合成音效（无版权）：拍打水声 + 进出黏稠声，各2变体。
拍打=湿润肉体拍击（低通噪声拍+低频肉感+水花溅）；黏稠=抽出时
的黏液拉丝/吸附释放（下行咕叽+气泡破裂+湿润摩擦噪声）。"""
import math, struct, subprocess
import numpy as np

SR = 44100
rng = np.random.default_rng(14)


def write_ogg(buf, path):
    buf = buf / max(1e-6, np.abs(buf).max()) * 0.90
    pcm = (buf * 32767).astype('<i2')
    raw = '/tmp/sex_sfx.wav'
    with open(raw, 'wb') as f:
        f.write(b'RIFF' + struct.pack('<I', 36 + len(pcm) * 2) +
                b'WAVEfmt ' + struct.pack('<IHHIIHH', 16, 1, 1, SR,
                SR * 2, 2, 16) + b'data' + struct.pack('<I', len(pcm) * 2) +
                pcm.tobytes())
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', raw,
                    '-c:a', 'libvorbis', '-q:a', '5', path], check=True)
    print(path, 'peak', float(np.abs(buf).max()),
          'rms_db', round(20 * math.log10(float(np.sqrt((buf**2).mean())) + 1e-9), 1))


def lowpass(x, hz):
    a = 1 - math.exp(-2 * math.pi * hz / SR)
    y = np.zeros_like(x); acc = 0.0
    for i in range(len(x)):
        acc += a * (x[i] - acc); y[i] = acc
    return y


def bandpass(x, lo, hi):
    return lowpass(x, hi) - lowpass(x, lo)


def slap(seed_gain=1.0, bright=1.0):
    dur = 0.34; n = int(dur * SR); t = np.arange(n) / SR
    # 湿拍主体：中频噪声瞬态（皮肤+水膜拍击）
    smack = bandpass(rng.standard_normal(n), 350, 2600 * bright) * np.exp(-t * 34)
    # 肉感低频：臀部/大腿撞击的闷响
    thump = np.sin(2 * np.pi * (120 * np.exp(-t * 22) + 52) * t) * np.exp(-t * 20)
    # 水花：高频细碎溅射尾巴
    splash = bandpass(rng.standard_normal(n), 2800, 7500) * np.exp(-t * 16) * 0.35
    # 湿润黏连尾音：拍后皮肤分离的轻微黏响
    peel = bandpass(rng.standard_normal(n), 700, 1900) * np.exp(-((t - 0.09) ** 2) / 0.0012) * 0.4
    return (smack * 1.15 + thump * 0.85 + splash + peel) * seed_gain


def wet(seed_gain=1.0, deep=1.0):
    dur = 0.46; n = int(dur * SR); t = np.arange(n) / SR
    # 黏稠抽动：下行咕叽（共振腔频率下滑+振幅颤动）
    f = (520 * deep) * np.exp(-t * 4.2) + 130
    phase = 2 * np.pi * np.cumsum(f) / SR
    gurgle = np.sin(phase) * (0.55 + 0.45 * np.sin(2 * np.pi * 26 * t)) \
        * np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.5
    gurgle = lowpass(gurgle, 1100)
    # 湿润摩擦噪声：肉壁摩擦的黏滑声
    fric = bandpass(rng.standard_normal(n), 500, 2400) \
        * np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 2 * 0.5
    # 气泡破裂小点
    pops = np.zeros(n)
    for _ in range(14):
        at = rng.uniform(0.03, 0.36); i0 = int(at * SR)
        m = int(rng.uniform(0.012, 0.03) * SR); tt = np.arange(m) / SR
        pf = rng.uniform(700, 1800)
        pops[i0:i0 + m] += np.sin(2 * np.pi * pf * tt) * np.exp(-tt * 160) \
            * rng.uniform(0.15, 0.4)
    # 吸附释放 pop（抽到最外时）
    i0 = int(0.30 * SR); m = int(0.07 * SR); tt = np.arange(m) / SR
    pops[i0:i0 + m] += np.sin(2 * np.pi * (340 * np.exp(-tt * 30) + 90) * tt) \
        * np.exp(-tt * 42) * 0.8
    return (gurgle * 1.1 + fric + pops) * seed_gain


write_ogg(slap(1.0, 1.0), 'assets/audio/ambience/sex_slap_a.ogg')
write_ogg(slap(0.92, 0.82), 'assets/audio/ambience/sex_slap_b.ogg')
write_ogg(wet(1.0, 1.0), 'assets/audio/ambience/sex_wet_a.ogg')
write_ogg(wet(0.94, 0.85), 'assets/audio/ambience/sex_wet_b.ogg')
