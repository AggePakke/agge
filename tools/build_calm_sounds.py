"""v0.97: two sounds made from nothing: a slow waltz as an old radio plays it
(our own tune) and a purring cat. python tools/build_calm_sounds.py"""
import os, subprocess, sys
import numpy as np
from scipy.signal import butter, lfilter, sosfilt
SR = 32000
R = np.random.default_rng(97)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sounds")

def pluck(f, sec, bright=.5):
    n = int(SR * sec); p = int(round(SR / f)); d = R.uniform(-1, 1, p)
    d = lfilter([bright, 1 - bright], [1], d); d -= d.mean()
    x = np.zeros(n); x[:p] = d
    b = np.zeros(p + 2); a = np.zeros(p + 2); a[0] = 1; a[p] = -.4985; a[p + 1] = -.4985   # Karplus-Strong
    return lfilter([1], a, x)

def reed(f, sec):
    t = np.arange(int(SR * sec)) / SR; v = f * (1 + .0035 * np.sin(2 * np.pi * 5.1 * t))
    ph = 2 * np.pi * np.cumsum(v) / SR; s = sum(np.sin(k * ph) / k ** 1.5 for k in range(1, 7)) + .6 * sum(np.sin(k * ph * 1.004) / k ** 1.6 for k in range(1, 5))
    return s * np.minimum(1, t / .09) * np.minimum(1, (sec - t) / .16)

hz = lambda m: 440 * 2 ** ((m - 69) / 12)
BEAT = .56
# Sixteen bars: bass note, two chord notes, and the tune as (note, beats).
CH = {"G": (43, (59, 62)), "C": (48, (60, 64)), "D": (50, (57, 66)), "Em": (40, (59, 64)), "Am": (45, (60, 64)), "D7": (50, (60, 66))}
BARS = "G G C G Em Am D7 D7 G G C Am G D7 G G".split()
TUNE = [(71, 2), (74, 1), (79, 2), (78, 1), (76, 2), (72, 1), (74, 3), (71, 2), (67, 1), (69, 1), (72, 1), (76, 1), (74, 2), (72, 1), (69, 3),
        (71, 2), (74, 1), (79, 2), (83, 1), (81, 2), (79, 1), (76, 2), (72, 1), (74, 1), (71, 1), (67, 1), (69, 2), (66, 1), (67, 3), (67, 3)]
def waltz():
    y = np.zeros(int(SR * (BEAT * 48 + 3)))
    def put(s, at, g):
        i = int(at * SR); s = s[:len(y) - i]; y[i:i + len(s)] += g * s
    for b, c in enumerate(BARS):
        t = b * 3 * BEAT; bass, two = CH[c]
        put(pluck(hz(bass), 1.6, .35), t, .9)
        for k in (1, 2):
            for m in two: put(pluck(hz(m), .8, .5), t + k * BEAT + R.uniform(0, .012), .32)
    t = 0
    for m, n in TUNE: put(reed(hz(m), n * BEAT * .96), t, .20); t += n * BEAT
    y = sosfilt(butter(3, [260, 3300], "band", fs=SR, output="sos"), y); y = np.tanh(2.2 * y / np.abs(y).max())
    n = len(y); t = np.arange(n) / SR
    wow = np.interp(np.arange(n) + 22 * np.sin(2 * np.pi * .7 * t) + 7 * np.sin(2 * np.pi * 2.3 * t), np.arange(n), y)
    hiss = sosfilt(butter(2, [900, 6000], "band", fs=SR, output="sos"), R.normal(size=n)) * (.035 + .03 * np.clip(np.sin(2 * np.pi * .11 * t + 2), 0, 1) ** 4)
    pops = np.zeros(n); pops[R.integers(0, n, 40)] = R.uniform(-.5, .5, 40)
    fade = np.minimum(1, t / 1.2) * np.minimum(1, (t[-1] - t) / 2.0)
    return (wow * .8 * (.85 + .15 * np.sin(2 * np.pi * .13 * t)) + hiss + lfilter([1], [1, -.6], pops)) * fade

def purr(sec=12.0):
    n = int(SR * sec); t = np.arange(n) / SR; br = (t % 2.0) / 2.0                       # in and out, a little different
    rate = np.where(br < .5, 26.0, 23.0); ph = np.cumsum(rate) / SR % 1
    puff = np.exp(-ph * 9) * np.minimum(1, ph * 40)
    noise = sosfilt(butter(2, [60, 900], "band", fs=SR, output="sos"), R.normal(size=n))
    low = np.sin(2 * np.pi * np.cumsum(rate * 2) / SR) * .22
    g = .35 + .65 * np.abs(np.sin(np.pi * 2 * br)) ** .6
    return (noise * puff * 3.0 + low * puff) * g * np.minimum(1, t / .5) * np.minimum(1, (sec - t) / .5)

for name, y in (("waltz", waltz()), ("purr", purr())):
    y = y / np.abs(y).max() * .7; f = os.path.join(OUT, name + ".ogg")
    p = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", f], input=(y * 32767).astype("<i2").tobytes())
    print(name, "%.1f s" % (len(y) / SR), os.path.getsize(f) // 1024, "kB")
