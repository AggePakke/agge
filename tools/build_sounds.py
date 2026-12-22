#!/usr/bin/env python3
"""v0.89: builds sounds/*.ogg from real recordings.

    python3 tools/build_sounds.py CLIPS LEVELS OUT [kind,kind]

CLIPS   folder with the ESC-50 .wav clips named in this file. Only clips that
        their makers gave away as CC0 are used; sounds/CREDITS.md lists them.
LEVELS  folder with the old synthesised sounds as .wav. The volumes all over
        the code were set by ear against those, so each new sound is matched
        to the loudness of the one it replaces.
OUT     where the .ogg files go (needs ffmpeg).

Every one-shot has several takes (knock.ogg, knock_2.ogg ...): the same sample
twice in a row is what gives a machine away. soundscape.gd picks among them.
"""
import subprocess, sys
from pathlib import Path
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfiltfilt, fftconvolve, resample_poly

SR = 44100
SRC, LEVELS, OUT = (Path(a) for a in sys.argv[1:4])
rng = np.random.default_rng(89)
used = set()

# ---------- small tools ----------

def clip(name, a=0.0, b=5.0):
    used.add(name)
    rate, x = wavfile.read(SRC/f"{name}.wav")
    assert rate == SR, name
    x = x.astype(np.float32)/32768.0
    if x.ndim > 1: x = x.mean(1)
    x = x[int(a*SR):int(b*SR)]
    top = np.abs(x).max()
    return edge(x/top if top > 0 else x)

def edge(x, a=0.006, b=0.03):
    x = x.copy()
    n, m = min(len(x)//2, int(a*SR)), min(len(x)//2, int(b*SR))
    x[:n] *= np.linspace(0, 1, n); x[len(x)-m:] *= np.linspace(1, 0, m)**2
    return x

def pitch(x, k):
    """k < 1: lower and slower, like a tape."""
    n = int(len(x)/k)
    return np.interp(np.arange(n)*k, np.arange(len(x)), x).astype(np.float32)

def onset(x, level=0.5):
    """Start right at the blow, or the picture is ahead of the sound."""
    i = int(np.argmax(np.abs(x) > level*np.abs(x).max()))
    return edge(x[max(0, i-int(0.004*SR)):], 0.003)

def lp(x, f): return sosfiltfilt(butter(2, f, "low", fs=SR, output="sos"), x).astype(np.float32)
def hp(x, f): return sosfiltfilt(butter(2, f, "high", fs=SR, output="sos"), x).astype(np.float32)

def fade(x, a, b):
    n = len(x); t = np.arange(n)/SR
    return x*np.clip(t/max(a, 1e-3), 0, 1)*np.clip((n/SR-t)/max(b, 1e-3), 0, 1)

def mix(*parts):
    """parts: (sound, start in seconds, volume)"""
    n = max(int(s*SR)+len(x) for x, s, _ in parts)
    out = np.zeros(n, np.float32)
    for x, s, v in parts:
        i = int(s*SR); out[i:i+len(x)] += x*v
    return out

def space(x, seconds, wet, dark, early=0.0):
    """A place around the sound: decaying noise as the echo."""
    n = int(seconds*SR); t = np.arange(n)/SR
    ir = rng.standard_normal(n).astype(np.float32)*np.exp(-t*6.9/seconds)
    ir[:int(early*SR)] = 0
    ir = lp(ir, dark); ir /= np.sqrt((ir**2).sum())
    return np.concatenate([x, np.zeros(n, np.float32)])+wet*fftconvolve(np.concatenate([x, np.zeros(n, np.float32)]), ir)[:len(x)+n]

def cabin(x, wet=0.22): return space(x, 0.28, wet, 3200, 0.004)     # small, wooden, full of cloth
def forest(x, wet=0.35): return space(x, 2.4, wet, 1700, 0.09)      # far trees answer
def wall(x, f=1700): return lp(x, f)*0.8+lp(x, 260)*0.5             # heard through the camper side

def whoosh(seconds, f0, f1):
    n = int(seconds*SR); x = rng.standard_normal(n).astype(np.float32)
    out = np.zeros(n, np.float32); k = 12
    for i in range(k):
        f = f0*(f1/f0)**(i/(k-1)); w = np.exp(-0.5*((np.arange(n)/n*(k-1)-i)/0.8)**2)
        out += sosfiltfilt(butter(1, [f*0.7, f*1.4], "band", fs=SR, output="sos"), x)*w
    return (out*np.sin(np.pi*np.linspace(0, 1, n))**2).astype(np.float32)

def boom(seconds, f0, f1):
    t = np.arange(int(seconds*SR))/SR
    f = f1+(f0-f1)*np.exp(-t*9)
    return (np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*5.0/seconds)).astype(np.float32)

def bed(names, seconds, grain=(1.3, 2.4), join=0.35, a=0.0, b=5.0):
    """A long loop with no pattern in it: pieces of the recordings in random
    order, crossfaded, and the end folded over the beginning."""
    src = []
    for n in names:
        x = clip(n, a, b); src.append(x/np.sqrt((x**2).mean()))
    j = int(join*SR); total = int(seconds*SR); out = np.zeros(total+j, np.float32); at = 0; last = -1
    while at < total:
        i = int(rng.integers(len(src)))
        if len(src) > 1 and i == last: i = (i+1) % len(src)
        last = i; x = src[i]; n = int(rng.uniform(*grain)*SR); n = min(n, len(x)-1, total+j-at)
        if n <= 2*j: n = min(len(x)-1, total+j-at)
        s = int(rng.integers(0, max(1, len(x)-n))); g = x[s:s+n].copy(); k = min(j, len(g)//2)
        ramp = np.sin(np.linspace(0, np.pi/2, k)); g[:k] *= ramp; g[len(g)-k:] *= ramp[::-1]
        out[at:at+len(g)] += g; at += max(1, len(g)-k)
    out[:j] += out[total:total+j]
    return out[:total]

def slow(seconds, depth):
    """Slow uneven swell that starts and ends on the same value."""
    t = np.arange(int(seconds*SR))/(seconds*SR); v = np.zeros_like(t)
    for k in (1, 2, 3, 5): v += np.sin(2*np.pi*(k*t+rng.random()))/k
    return (1.0+depth*v/2.0).astype(np.float32)

def blows(hit, times, volumes=None):
    return mix(*[(pitch(hit, rng.uniform(0.94, 1.06)), t, (volumes or [1]*len(times))[i]) for i, t in enumerate(times)])

def singles(names, want, seconds):
    """Single blows out of recordings with several; the clearest ones first."""
    found = []
    for name in names:
        x = clip(name); n = int(0.012*SR)
        e = np.sqrt(np.convolve(x**2, np.ones(n)/n, "same")); last = -SR
        for i in range(n, len(e)-int(0.1*SR)):
            if i-last < int(0.16*SR): continue
            if e[i] > 0.22*e.max() and e[i] > 3.0*e[max(0, i-int(0.03*SR))]:
                k = x[max(0, i-int(0.012*SR)):i+int(seconds*SR)].copy()
                # Stop before the next one begins.
                for j in range(int(0.13*SR), len(k)-n):
                    if e[min(len(e)-1, i+j)] > 0.22*e.max() and e[min(len(e)-1, i+j)] > 3.0*e[i+j-int(0.03*SR)]: k = k[:j-int(0.02*SR)]; break
                found.append((len(k), name, fade(edge(k/np.abs(k).max(), 0.002), 0.001, 0.08))); last = i
    out = []
    while len(out) < want and found:      # one from each recording in turn
        for name in names:
            mine = sorted([f for f in found if f[1] == name], key=lambda f: -f[0])
            if mine and len(out) < want: out.append(mine[0][2]); found = [f for f in found if f is not mine[0]]
    return out

# ---------- the sounds ----------

def sounds():
    S = {}
    # -- outside, all the time (loops)
    w = 26.0
    wind = lp(bed(["5-117773-A-16"], w, (2.2, 3.6), 0.9), 900)+0.5*bed(["3-117504-A-16"], w, (2.2, 3.6), 0.9)
    S["wind"] = [wind*slow(w, 0.55)]
    S["rain"] = [bed(["2-73260-A-10"], 19.0)*0.8+bed(["2-82367-A-10", "3-140774-A-10"], 19.0)*0.5]
    S["motor"] = [lp(bed(["5-243773-A-44"], 16.0, (2.5, 4.0), 0.5), 2600)*slow(16.0, 0.12)]
    S["crickets"] = [hp(bed(["4-195707-A-13"], 21.0, (2.5, 4.5), 0.8)*slow(21.0, 0.5)+0.6*bed(["4-202749-A-13"], 21.0, (2.5, 4.5), 0.8)*slow(21.0, 0.5), 1500)]
    S["birds"] = [hp(bed(["4-182795-A-14", "4-223127-A-14"], 27.0, (3.0, 4.8), 0.6), 1200)]
    S["frogs"] = [hp(bed(["5-187201-A-4"], 17.0, (2.5, 4.5), 0.6), 300)]
    S["creek"] = [lp(bed(["5-205589-A-17"], 18.0, (0.8, 1.6), 0.4, 1.6, 5.0), 3800)+0.3*lp(bed(["2-117625-A-10"], 18.0), 900)]
    S["fire"] = [hp(bed(["3-158476-A-12", "4-182368-A-12"], 18.0, (1.5, 3.0), 0.4)+0.4*bed(["4-181563-A-12"], 18.0, (1.5, 3.0), 0.4), 60)]
    # -- the camper
    S["creak"] = [cabin(clip("5-191497-A-33", 0.0, 0.85)), cabin(clip("5-191497-A-33", 1.65, 2.25)), cabin(clip("5-191497-A-33", 2.95, 4.1)),
        cabin(clip("2-91912-A-33", 3.35, 4.2)), cabin(pitch(clip("1-51805-A-33", 0.7, 2.0), 0.72)), cabin(pitch(clip("1-51805-C-33", 0.0, 1.5), 0.7))]
    # v0.90: one knuckle, once, so a scene can count with it. Eight of them.
    S["rap"] = [cabin(wall(k, 2900)) for k in singles(["5-256512-A-30", "3-151089-A-30", "4-261068-A-30", "2-133889-A-30"], 8, 0.34)]
    # One foot at a time, so somebody can walk from the door to the window.
    S["step"] = [wall(k, 2400) for k in singles(["4-218304-A-25", "3-94344-A-25", "4-117627-A-25", "4-117630-A-25"], 8, 0.42)]
    S["handle"] = [cabin(mix((pitch(clip("5-191497-A-33", 1.65, 2.25), 0.62), 0.0, 0.55), (pitch(onset(clip("5-256512-A-30", 3.2, 4.4)), 1.7)[:int(0.12*SR)], 0.78, 0.35)))]
    t = np.arange(int(12*SR))/SR   # the fridge: a small motor behind a door
    S["hum"] = [lp(sum(np.sin(2*np.pi*60*k*t+k*k)/k**1.4 for k in range(1, 9)).astype(np.float32)+0.25*rng.standard_normal(len(t)).astype(np.float32), 420)*(1+0.10*np.sin(2*np.pi*t/3)+0.05*np.sin(2*np.pi*t*2)).astype(np.float32)]
    S["door"] = [cabin(clip("1-51805-A-33", 2.8, 4.95)), cabin(clip("3-94355-A-33", 0.25, 2.9))]
    S["loose_door"] = [forest(mix((pitch(clip("1-51805-A-33", 0.7, 2.0), 0.85), 0, 0.7), (lp(clip("5-256512-A-30", 3.3, 3.7), 1500), 1.35, 1.0)), 0.2)]
    S["drip"] = [cabin(clip("3-166324-A-15", 0.35, 1.7), 0.4), cabin(clip("3-166324-A-15", 2.15, 3.6), 0.4), cabin(clip("3-156907-A-15", 1.3, 2.05), 0.4)]
    # -- somebody at the door, at the wall
    S["knock"] = [cabin(wall(clip("5-256512-A-30", 3.2, 4.4), 2600)), cabin(wall(clip("3-151089-A-30", 0.1, 1.6), 2600)), cabin(wall(clip("4-261068-A-30", 0.75, 1.9), 2600)), cabin(wall(clip("2-133889-A-30", 0.0, 1.0), 2600))]
    S["lock"] = [cabin(hp(pitch(clip("1-81001-A-30", 0.1, 1.3), 1.5), 500)), cabin(hp(pitch(clip("1-81001-A-30", 2.9, 4.0), 1.4), 500))]
    S["glass"] = [onset(hp(pitch(clip("4-261068-A-30", 0.75, 1.9), 1.35), 900), 0.3), onset(hp(pitch(clip("1-52290-A-30", 0.3, 1.6), 1.3), 900), 0.3)]
    pan = onset(clip("1-223162-A-25", 0.0, 0.3), 0.6); door = onset(clip("5-256512-A-30", 3.25, 3.65), 0.4); shards = hp(clip("4-204777-A-39", 0.5, 1.3), 2500)
    S["thump"] = [cabin(mix((pitch(door, 0.55), 0, 1), (pitch(pan, 0.5), 0.01, 0.8))), cabin(mix((pitch(pan, 0.42), 0, 1), (pitch(door, 0.62), 0.05, 0.5)))]
    S["pat"] = [cabin(lp(pitch(pan, 0.8), 1500)), cabin(lp(pitch(pan, 0.7), 1300)), cabin(lp(pitch(door, 0.9), 1300))]
    S["slam"] = [cabin(mix((boom(0.7, 120, 42), 0, 0.9), (pitch(pan, 0.7), 0, 1.0), (door, 0.012, 0.8), (fade(shards, 0.002, 0.6), 0.02, 0.10*v)), 0.3) for v in (1.0, 1.7)]
    S["scrape"] = [wall(fade(pitch(clip("3-103401-C-33", 0.3, 2.2), 0.85), 0.15, 0.5), 3000), wall(fade(pitch(clip("4-132839-A-33", 0.4, 2.2), 0.8), 0.2, 0.6), 2600), wall(fade(pitch(clip("4-107117-A-33", 1.6, 3.2), 0.7), 0.1, 0.5), 2600)]
    S["steps"] = [fade(clip("4-218304-A-25", 0.4, 3.6), 0.05, 0.4), fade(clip("3-94344-A-25", 0.3, 3.6), 0.05, 0.4), fade(clip("4-117627-A-25", 1.3, 4.6), 0.05, 0.4), fade(clip("4-117630-A-25", 0.5, 3.8), 0.05, 0.4)]
    S["drag"] = [fade(lp(pitch(clip("3-96606-A-49", 0.55, 1.15), 0.55), 1500), 0.15, 0.5), fade(lp(pitch(clip("3-94344-A-25", 1.0, 1.8), 0.6), 1500), 0.15, 0.5)]
    S["branch"] = [forest(mix((hp(clip("2-91912-A-33", 2.55, 2.95), 200), 0, 1), (clip("3-158476-A-12", 3.5, 3.8), 0.03, 0.6)), 0.15), forest(clip("3-158476-A-12", 2.95, 3.5), 0.2)]
    # -- breath and throats
    S["breath"] = [fade(pitch(clip("1-30709-A-23", 1.75, 4.95), 0.82), 0.1, 0.4), fade(pitch(clip("5-261464-A-23", 0.2, 4.6), 1.0), 0.2, 0.6), fade(pitch(clip("4-207116-A-23", 1.0, 3.3), 0.8), 0.1, 0.3), fade(pitch(clip("3-112557-A-23", 2.5, 4.9), 0.8), 0.05, 0.4)]
    S["snore"] = [fade(clip("4-183882-A-28", 0.0, 3.7), 0.1, 0.4), fade(clip("5-233312-A-28", 3.0, 4.8), 0.1, 0.3)]
    S["yawn"] = [fade(pitch(clip("2-54961-A-23", 0.45, 3.2), 0.9), 0.2, 0.6)]
    grr = clip("5-234145-A-28", 2.42, 3.32)
    S["growl"] = [fade(mix((edge(pitch(grr, 0.72), 0.12, 0.35), 0, 1), (edge(pitch(grr, 0.66), 0.3, 0.4), 0.85, 0.9)), 0.12, 0.5), fade(mix((edge(pitch(grr, 0.62), 0.2, 0.3), 0, 1), (lp(pitch(clip("4-183882-A-28", 0.1, 1.2), 0.7), 900), 0.2, 0.35)), 0.15, 0.5)]
    S["bark"] = [cabin(clip("4-191687-A-0", 1.72, 2.2)), cabin(clip("4-191687-A-0", 4.2, 4.75)), cabin(clip("4-199261-A-0", 3.0, 3.4)), cabin(clip("4-191687-A-0", 0.2, 1.1))]
    S["meow"] = [cabin(clip("2-110010-A-5", 0.0, 0.66), 0.15), cabin(clip("5-256452-A-5", 0.0, 1.1), 0.15), cabin(clip("4-149940-A-5", 2.4, 3.4), 0.15)]
    cry = clip("3-146964-A-5", 0.0, 2.6)
    S["howl"] = [forest(fade(lp(pitch(cry, 0.52), 1600), 0.5, 1.6), 0.7), forest(fade(lp(pitch(cry, 0.45), 1400), 0.6, 1.8), 0.8)]
    S["caw"] = [forest(clip("4-188287-A-9", 0.0, 0.42), 0.14), forest(clip("4-188287-A-9", 0.58, 1.6), 0.14), forest(clip("1-75162-A-9", 0.0, 0.95), 0.14), forest(clip("4-138344-A-9", 0.75, 1.2), 0.14)]
    S["squeak"] = [pitch(clip("5-173568-A-33", 0.0, 0.95), 2.3), pitch(clip("1-51805-C-33", 0.0, 1.6), 2.4)]
    cough = clip("4-157296-A-24", 1.65, 3.2)
    S["groan"] = [fade(mix((lp(pitch(clip("5-233312-A-28", 3.1, 4.6), 0.68), 1800), 0, 1), (lp(pitch(cry[:int(1.2*SR)], 0.33), 700), 0.1, 0.5)), 0.2, 0.7),
        fade(mix((lp(pitch(clip("4-183882-A-28", 3.9, 4.95), 0.6), 1700), 0, 1), (lp(pitch(cough, 0.6), 1200), 0.4, 0.35)), 0.2, 0.7),
        fade(mix((lp(pitch(clip("2-52001-A-28", 0.0, 1.05), 0.5), 1600), 0, 1), (lp(pitch(cry[int(0.4*SR):int(1.6*SR)], 0.30), 650), 0.1, 0.6)), 0.25, 0.8)]
    # -- the frights
    mad = onset(clip("3-146972-A-5", 0.05, 2.2), 0.3)
    S["shriek"] = [cabin(fade(mix((pitch(mad, 0.95), 0, 1), (pitch(mad, 0.63), 0.02, 0.7)), 0.01, 0.6), 0.35), cabin(fade(mix((pitch(mad, 0.78), 0, 1), (pitch(cough, 0.7), 0.0, 0.5)), 0.01, 0.6), 0.35)]
    roll = clip("5-156999-A-19", 1.1, 4.9)
    def sting(k, m):
        rise = fade(hp(clip("4-204777-A-39", 0.55, 1.05)[::-1], 1500), 0.2, 0.01)
        return space(mix((rise, 0, 0.25), (boom(1.5, 95, 34), 0.45, 1.0), (pan, 0.45, 0.8), (fade(pitch(mad, k), 0.005, 0.8), 0.45, 0.6), (fade(pitch(mad, k*m), 0.005, 0.9), 0.46, 0.5), (fade(lp(roll, 400), 0.01, 1.5), 0.45, 0.6)), 1.2, 0.25, 2200)[int(0.40*SR):]
    S["sting"] = [sting(0.55, 1.06), sting(0.42, 1.41), sting(0.8, 0.53)]
    S["drone"] = [fade(lp(pitch(clip("4-107117-A-33", 0.2, 2.2), 0.28), 420)+0.8*lp(bed(["4-161519-A-19"], len(pitch(np.zeros(2*SR), 0.28))/SR, (1.5, 3), 0.6), 160)[:len(pitch(clip("4-107117-A-33", 0.2, 2.2), 0.28))], 1.6, 2.4),
        fade(lp(pitch(clip("3-103401-C-33", 0.5, 2.3), 0.27), 380), 1.8, 2.4)]
    # -- weather and far things
    S["thunder"] = [fade(clip("4-156993-A-19", 0.60, 4.1), 0.01, 1.4), fade(clip("5-156999-A-19", 0.95, 5.0), 0.01, 2.0), fade(clip("3-144891-A-19", 0.5, 5.0), 0.05, 2.0)]
    S["shot"] = [forest(fade(pitch(clip("5-156999-A-19", 1.12, 2.0), 1.6), 0.001, 0.4), 0.7), forest(fade(pitch(clip("4-156993-A-19", 0.68, 1.6), 1.7), 0.001, 0.4), 0.7)]
    def car(name, sec):
        x = lp(bed([name], sec, (2, 3.5), 0.5), 1400); t = np.linspace(-1, 1, len(x)); bend = 1.05-0.10/(1+np.exp(-t*9))
        i = np.cumsum(bend); return (np.interp(i, np.arange(len(x)), x)*np.exp(-(t*2.1)**2)).astype(np.float32)
    S["engine"] = [car("5-243783-A-44", 5.0)]
    S["car_far"] = [lp(car("5-243783-A-44", 7.0), 500)]
    # -- things you use
    stroke = hp(clip("3-96606-A-49", 0.6, 0.85), 2600); flame = clip("5-213802-A-12", 0.5, 2.7)
    S["strike"] = [mix((edge(stroke, 0.005, 0.08), 0, 0.8), (fade(hp(flame[:int(0.8*SR)], 700), 0.02, 0.6), 0.16, 0.8)), mix((edge(pitch(stroke, 0.85), 0.005, 0.08), 0, 0.8), (fade(hp(flame[int(0.6*SR):int(1.4*SR)], 700), 0.02, 0.6), 0.2, 0.8))]
    S["hiss"] = [fade(hp(flame, 900), 0.04, 0.7)]
    S["tear"] = [hp(pitch(clip("4-218304-A-25", a, a+0.75), 1.45), 900) for a in (0.45, 1.1, 2.6)]
    S["pour"] = [fade(clip("1-51433-A-17", 0.3, 2.1), 0.05, 0.4), fade(clip("5-205589-A-17", 0.5, 2.4), 0.05, 0.4)]
    S["splash"] = [clip("3-164593-A-15", 0.0, 1.5), clip("5-241846-A-15", 3.1, 4.4)]
    crack = onset(hp(clip("2-91912-A-33", 2.55, 2.85), 400))
    axe = mix((pan, 0, 1.0), (crack, 0.01, 0.7), (pitch(door, 1.2), 0, 0.5))
    S["chop"] = [forest(blows(axe, [0.0, 0.62, 1.22], [0.8, 0.9, 1.0]), 0.12), forest(blows(pitch(axe, 0.92), [0.0, 0.58, 1.25], [0.9, 0.8, 1.0]), 0.12)]
    S["saw"] = [clip("1-9886-A-49", 0.1, 2.6), clip("3-96606-A-49", 0.1, 2.6)]
    S["swing"] = [whoosh(0.34, 350, 1500), whoosh(0.4, 280, 1200), whoosh(0.3, 420, 1800)]
    wet = onset(clip("3-164593-A-15", 0.0, 0.5), 0.3)
    S["hit"] = [mix((boom(0.3, 130, 50), 0, 0.8), (pitch(pan, 0.6), 0, 1), (lp(pitch(wet, 0.8), 2200), 0.01, 0.5)), mix((boom(0.3, 110, 45), 0, 0.8), (pitch(door, 0.6), 0, 1), (crack, 0.01, 0.25), (lp(pitch(wet, 0.7), 2000), 0.01, 0.5))]
    tick = onset(clip("1-62850-A-38", 0.25, 0.5))
    S["shutter"] = [mix((tick, 0, 1), (pitch(tick, 1.3), 0.09, 0.7)), mix((pitch(tick, 0.9), 0, 1), (tick, 0.10, 0.7))]
    S["tick"] = [clip("4-198965-A-38", 0.0, 1.0)]
    static = sosfiltfilt(butter(2, [450, 3000], "band", fs=SR, output="sos"), clip("3-140774-A-10", 0.5, 2.9)).astype(np.float32)
    t = np.arange(len(static))/SR
    S["bell"] = [fade(static*(0.6+0.4*np.sign(np.sin(2*np.pi*1.7*t+np.sin(t*5))))+0.15*np.sin(2*np.pi*640*t).astype(np.float32)*np.abs(static).max(), 0.03, 0.5)]
    # -- monsters.gd asks for these
    S["m_growl"] = [fade(pitch(mix((pitch(grr, 0.8), 0, 1), (pitch(grr, 0.7), 0.7, 1)), 0.6), 0.15, 0.7), fade(lp(pitch(clip("4-183882-A-28", 0.0, 1.3), 0.45), 1200), 0.2, 0.8)]
    S["m_wail"] = [forest(fade(pitch(cry, 0.72), 0.3, 1.0), 0.6), forest(fade(pitch(clip("4-133047-A-5", 1.05, 2.2), 0.5), 0.3, 0.8), 0.6)]
    S["m_howl"] = S["howl"]
    S["m_scratch"] = [S["scrape"][0], S["scrape"][1]]
    S["m_cry"] = [wall(fade(pitch(clip("4-133047-A-5", 1.05, 3.6), 0.86), 0.05, 0.5), 2400), wall(fade(pitch(clip("4-149940-A-5", 0.8, 3.4), 0.9), 0.05, 0.4), 2400)]
    S["m_crack"] = S["branch"]
    return S

# ---------- loudness ----------

LIKE = {"fire": "motor", "birds": "crickets", "caw": "knock", "door": "creak", "pat": "thump", "lock": "knock", "swing": "tear", "hit": "thump", "drag": "scrape", "groan": "growl", "bark": "knock", "meow": "snore",
    "m_growl": "growl", "m_wail": "howl", "m_howl": "howl", "m_scratch": "scrape", "m_cry": "howl", "m_crack": "branch", "rap": "knock", "step": "knock", "handle": "creak", "hum": "motor"}
LOOPS = ["wind", "rain", "motor", "crickets", "birds", "frogs", "creek", "fire", "hum"]

def loudness(x, rate):
    """The loudest quarter second, with the ear's dislike of deep bass."""
    x = sosfiltfilt(butter(1, 180, "high", fs=rate, output="sos"), x)
    n = int(rate*0.25); p = np.convolve(x**2, np.ones(n)/n, "same") if len(x) < rate*6 else fftconvolve(x**2, np.ones(n)/n, "same")
    p = np.maximum(p, 0)
    return float(np.sqrt(np.percentile(p, 50) if len(x) > rate*3.9 else p.max()))

def finish(kind, x, loop):
    rate, old = wavfile.read(LEVELS/f"{LIKE.get(kind, kind)}.wav")
    want = loudness(old.astype(np.float32)/32768.0, rate)
    x = hp(x, 28) if not loop else x-x.mean()
    x = x*want/max(1e-6, loudness(x, SR))
    # Soft ceiling: real sounds have higher peaks than the old tones had.
    top = 0.92
    return np.tanh(x/top*1.05)*top if np.abs(x).max() > top*0.8 else x

def main():
    OUT.mkdir(parents=True, exist_ok=True)
    only = sys.argv[4].split(",") if len(sys.argv) > 4 else []
    for kind, takes in sounds().items():
        if only and kind not in only: continue
        for i, x in enumerate(takes):
            loop = kind in LOOPS
            y = finish(kind, np.asarray(x, np.float32), loop)
            name = kind if i == 0 else f"{kind}_{i+1}"
            tmp = OUT/f"{name}.wav"
            wavfile.write(tmp, SR, (np.clip(y, -1, 1)*32767).astype(np.int16))
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "5", OUT/f"{name}.ogg"], check=True)
            tmp.unlink()
            print(f"{name:12s} {len(y)/SR:5.2f}s peak {np.abs(y).max():.2f} loud {loudness(y, SR):.3f}")
    (OUT/"used.txt").write_text("\n".join(sorted(used))+"\n")

main()
