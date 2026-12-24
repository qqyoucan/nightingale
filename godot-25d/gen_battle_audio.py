#!/usr/bin/env python3
"""P2-1 战斗音乐+音效 程序合成无版权 -> assets/audio/battle/*.ogg
音乐: v28 赛博朋克合成器 128bpm 底鼓/军鼓/踩镲+锯齿贝斯+方波琶音+合成垫(占位,待Hao素材替换)。
音效: 挥刀/拼刀/砍肉/格挡/闪避/重斩/破势/胜负。"""
import math, os, random, struct, subprocess, wave
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "assets/audio/battle")
os.makedirs(OUT, exist_ok=True)
random.seed(20261224)

def save(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    if peak > 0.92:
        samples = [s*0.92/peak for s in samples]
    wav = os.path.join(OUT, name + ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1,min(1,s))*32767)) for s in samples))
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i",wav,"-c:a","libvorbis","-q:a","5",
                    os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(wav)
    print(name, round(len(samples)/SR,2), "s")

def env(n, a=0.005, d=None):
    d = d or n/SR
    return [min(1, i/(a*SR)) * math.exp(-i/(d*SR)*3) for i in range(n)]

def noise(n): return [random.uniform(-1,1) for _ in range(n)]

def lowpass(x, k):
    y=[]; v=0
    for s in x: v += k*(s-v); y.append(v)
    return y

# ---------- 音乐: v28 赛博朋克合成器 ----------
# 128bpm 四四拍底鼓+军鼓+十六分踩镲, 锯齿贝斯十六分八度跳,
# D小调琶音(方波+延迟感重复), 暗色合成垫, 侧链式泵动。无版权程序合成。
BPM=128; beat=60/BPM; bars=8; total=int(bars*4*beat*SR)
mix=[0.0]*total
def add(buf, off):
    for i,s in enumerate(buf):
        j=off+i
        if 0<=j<total: mix[j]+=s
def kick(vol=1.0):
    n=int(0.32*SR); out=[]
    ph=0.0
    for i in range(n):
        t=i/SR; f=42+118*math.exp(-t*38)
        ph+=2*math.pi*f/SR
        out.append(vol*math.exp(-t*13)*math.sin(ph))
    return out
def snare(vol=0.55):
    n=int(0.22*SR); x=noise(n); hp=[x[i]-(x[i-1] if i else 0) for i in range(n)]
    return [vol*math.exp(-i/SR*22)*(0.75*hp[i]+0.45*math.sin(2*math.pi*190*i/SR)) for i in range(n)]
def hat(vol=0.16, open_=False):
    n=int((0.16 if open_ else 0.05)*SR); x=noise(n)
    hp=[x[i]-(x[i-1] if i else 0) for i in range(n)]
    return [vol*math.exp(-i/SR*(26 if open_ else 70))*hp[i] for i in range(n)]
def saw(freq, dur, vol, bright=0.5):
    n=int(dur*SR); out=[]; v=0.0
    for i in range(n):
        t=i/SR; ph=(freq*t)%1.0
        raw=2*ph-1
        v+= (0.08+bright*0.5)*(raw-v)  # 一极低通模拟滤波扫频感
        envv=min(1,i/(0.004*SR))*math.exp(-t*4.5)
        out.append(vol*envv*v)
    return out
def square_arp(freq, dur=0.16, vol=0.16):
    n=int(dur*SR); out=[]; v=0.0
    for i in range(n):
        t=i/SR; raw=1.0 if (freq*t)%1.0<0.5 else -1.0
        v+=0.35*(raw-v)
        out.append(vol*math.exp(-t*16)*v)
    return out
def pad(freqs, dur, vol=0.075):
    n=int(dur*SR); out=[0.0]*n
    for f in freqs:
        for det in (-4,3):
            ff=f*2**(det/1200)
            for i in range(n):
                t=i/SR
                envv=min(1,t/0.35)*min(1,(dur-t)/0.35)
                out[i]+=vol*envv*(math.sin(2*math.pi*ff*t)+0.35*math.sin(4*math.pi*ff*t))
    return out
# D小调进行 Dm - Bb - F - C (每两小节一和弦)
chords=[(73.42,[146.83,174.61,220.0]),(58.27,[116.54,146.83,174.61]),
        (87.31,[174.61,220.0,261.63]),(65.41,[130.81,164.81,196.0])]
arp_notes=[587.33,698.46,880.0,698.46, 466.16,587.33,698.46,587.33,
           698.46,880.0,1046.5,880.0, 523.25,659.25,783.99,659.25]
for bar in range(bars):
    root,tones=chords[(bar//2)%4]
    b0=int(bar*4*beat*SR)
    add(pad(tones,4*beat),b0)
    for step16 in range(16):
        off=b0+int(step16*beat/4*SR)
        if step16%4==0: add(kick(1.0),off)
        if step16 in (4,12): add(snare(),off)
        add(hat(0.20 if step16%2==0 else 0.11, open_=(step16==14)),off)
        # 贝斯: 根音十六分, 每拍末八度跳
        bf=root*(2 if step16%4==3 else 1)
        add(saw(bf,beat/4*0.92,0.42,0.35+0.3*((step16//4)%2)),off)
        # 琶音: 八分音符 + 弱延迟回声
        if step16%2==0:
            f=arp_notes[(bar*8+step16//2)%16]
            add(square_arp(f),off)
            add(square_arp(f,0.14,0.07),off+int(beat*0.75*SR))
# 侧链泵动: 每拍开头压低再回升(底鼓处除外近似全局)
for i in range(total):
    ph=(i/SR/beat)%1.0
    mix[i]*=0.72+0.28*min(1,ph*3.2)
fade=int(0.04*SR)
for i in range(fade):
    k=i/fade; mix[i]*=k; mix[total-1-i]*=k
save("battle_music",[s*0.85 for s in mix])
# pluck 供胜负 sting 复用
def pluck(freq, vol=0.32, dur=0.5):
    n=int(dur*SR); e=env(n,0.002,0.13)
    return [vol*e[i]*(math.sin(2*math.pi*freq*i/SR)+0.5*math.sin(4*math.pi*freq*i/SR)
            +0.22*math.sin(6*math.pi*freq*i/SR)) for i in range(n)]

# ---------- 音效 ----------
def whoosh(dur=0.28, vol=0.7, bright=0.25):
    n=int(dur*SR); x=noise(n); y=[]; v=0
    for i,s in enumerate(x):
        t=i/n; k=0.02+bright*math.sin(math.pi*t)**2
        v+=k*(s-v); y.append(vol*math.sin(math.pi*t)**1.5*(s-v)*1.6)
    return y
save("bt_whoosh", whoosh())
save("bt_whoosh_heavy", whoosh(0.42, 0.95, 0.16))
save("bt_dodge", whoosh(0.22, 0.4, 0.35))
def clash(vol=0.85):
    n=int(0.55*SR); e=env(n,0.001,0.12)
    parts=[(2630,1),(3910,0.7),(5230,0.5),(7140,0.32),(1830,0.6)]
    return [vol*e[i]*(sum(a*math.sin(2*math.pi*f*i/SR) for f,a in parts)/2.2
            + (0.5*random.uniform(-1,1) if i<900 else 0)) for i in range(n)]
save("bt_clash", clash()); save("bt_clash2", clash(0.7))
def cut(vol=0.9):
    n=int(0.4*SR); e=env(n,0.001,0.1)
    x=lowpass(noise(n),0.35)
    return [vol*e[i]*(x[i]*1.4+0.7*math.sin(2*math.pi*(160*math.exp(-i/SR*9)+55)*i/SR)) for i in range(n)]
save("bt_cut", cut()); save("bt_cut2", cut(0.75))
def guard():
    n=int(0.35*SR); e=env(n,0.001,0.09)
    return [0.85*e[i]*(0.8*math.sin(2*math.pi*210*i/SR)+0.5*math.sin(2*math.pi*1240*i/SR)
            +0.4*random.uniform(-1,1)*math.exp(-i/600)) for i in range(n)]
save("bt_guard", guard())
def boom():
    n=int(0.7*SR); e=env(n,0.002,0.2)
    return [0.95*e[i]*math.sin(2*math.pi*(90*math.exp(-i/SR*5)+36)*i/SR) for i in range(n)]
save("bt_break", [a+b for a,b in zip(boom(), clash(0.6)+[0]*(int(0.7*SR)-int(0.55*SR)))])
def sting(freqs, vol=0.4, step=0.14):
    n=int((step*len(freqs)+0.9)*SR); out=[0.0]*n
    for i,f in enumerate(freqs):
        p=pluck(f,vol,0.9)
        for j,s in enumerate(p):
            if i*int(step*SR)+j<n: out[i*int(step*SR)+j]+=s
    return out
save("bt_victory", sting([587.33,698.46,880.0,1174.66]))
save("bt_defeat", sting([440.0,349.23,293.66,220.0], 0.36, 0.22))
print("done")
