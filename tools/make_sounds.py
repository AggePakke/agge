#!/usr/bin/env python3
"""v71: richer stand-in ambience for the loops the camper lives in (rain, wind,
motor). Real recordings dropped into sounds/ with the same names still win.
Run: python3 tools/make_sounds.py  (needs numpy, scipy, ffmpeg with libvorbis)."""
import os, subprocess, tempfile
import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "sounds")
rng = np.random.default_rng(71)

def bp(x, lo, hi, order=2):
    b, a = signal.butter(order, [lo / (SR / 2), hi / (SR / 2)], "band")
    return signal.lfilter(b, a, x)

def lp(x, f, order=2):
    b, a = signal.butter(order, f / (SR / 2), "low")
    return signal.lfilter(b, a, x)

def hp(x, f, order=2):
    b, a = signal.butter(order, f / (SR / 2), "high")
    return signal.lfilter(b, a, x)

def loop(x, fade=1.5):
    """Crossfade the tail into the head so the file loops without a seam."""
    n = int(fade * SR)
    head, tail = x[:n], x[-n:]
    w = np.linspace(0, 1, n)[:, None] if x.ndim == 2 else np.linspace(0, 1, n)
    out = x[n:].copy()
    out[-n:] = tail * (1 - w) + head * w
    return out

def smooth_noise(n, rate_hz):
    """Slow random curve between 0 and 1."""
    pts = rng.random(int(n / SR * rate_hz) + 3)
    xs = np.linspace(0, len(pts) - 1, n)
    return np.interp(xs, np.arange(len(pts)), pts)

def save(name, x, gain_db=-3.0):
    x = x / (np.max(np.abs(x)) + 1e-9) * 10 ** (gain_db / 20)
    with tempfile.TemporaryDirectory() as d:
        wav = os.path.join(d, name + ".wav")
        wavfile.write(wav, SR, (x * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "4",
                        os.path.join(OUT, name + ".ogg")], check=True)
    print("wrote", name)

def rain(sec=24):
    n = int((sec + 1.5) * SR)
    out = np.zeros((n, 2))
    # The hiss of a steady downpour, a little brighter on top of the roof.
    for ch in range(2):
        hiss = bp(rng.standard_normal(n), 900, 7000) * 0.20
        body = lp(rng.standard_normal(n), 500) * 0.55
        swell = 0.75 + 0.25 * smooth_noise(n, 0.15)
        out[:, ch] = (hiss + body) * swell
    # Thousands of drops on thin aluminium: short damped pings, each its own pitch.
    t = np.arange(int(0.05 * SR)) / SR
    for _ in range(int(sec * 260)):
        at = rng.integers(0, n - len(t))
        f = rng.uniform(1800, 5200)
        ping = np.sin(2 * np.pi * f * t) * np.exp(-t * rng.uniform(90, 180))
        thud = np.sin(2 * np.pi * rng.uniform(140, 260) * t) * np.exp(-t * 60) * 0.6
        amp = rng.uniform(0.02, 0.12) * (1.0 if rng.random() > 0.03 else 3.0)
        pan = rng.uniform(0.15, 0.85)
        drop = (ping * 0.6 + thud) * amp
        out[at:at + len(t), 0] += drop * (1 - pan)
        out[at:at + len(t), 1] += drop * pan
    # A gutter overflowing somewhere: slow heavy drips on the left.
    for at in np.cumsum(rng.uniform(0.6, 1.4, int(sec * 1.2)) * SR).astype(int):
        if at + len(t) >= n: break
        d = np.sin(2 * np.pi * rng.uniform(320, 420) * t) * np.exp(-t * 40) * 0.25
        out[at:at + len(t), 0] += d
        out[at:at + len(t), 1] += d * 0.4
    return loop(out)

def wind(sec=30):
    n = int((sec + 1.5) * SR)
    out = np.zeros((n, 2))
    gust = smooth_noise(n, 0.12) ** 1.6
    for ch in range(2):
        base = lp(rng.standard_normal(n), 260, 3) * 2.2
        # The gust brightens the wind: more mid-band noise as it rises.
        mid = bp(rng.standard_normal(n), 400, 1400) * 0.35
        # A thin whistle where it catches the door seal, wandering in pitch.
        wob = 760 + 140 * smooth_noise(n, 0.3)
        ph = np.cumsum(wob) / SR
        whistle = np.sin(2 * np.pi * ph) * (gust ** 3) * 0.05
        out[:, ch] = base * (0.35 + 0.65 * gust) + mid * gust + whistle * (1.0 if ch == 0 else 0.6)
    # The camper body creaks under the strongest gusts.
    t = np.arange(int(0.6 * SR)) / SR
    for _ in range(int(sec / 6)):
        at = rng.integers(0, n - len(t))
        if gust[at] < 0.5: continue
        f = 110 + 40 * np.sin(t * 9)
        cr = signal.sawtooth(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / t[-1]) * 0.05
        out[at:at + len(t), :] += lp(cr, 900)[:, None]
    return loop(out, 2.5)

def motor(sec=16):
    n = int((sec + 1.0) * SR)
    t = np.arange(n) / SR
    # A tired V8 at road speed: firing pulses at ~38 Hz with a slow wander.
    f0 = 38.0 + 1.2 * np.sin(2 * np.pi * t / 7.0) + 0.6 * (smooth_noise(n, 0.5) - 0.5)
    ph = np.cumsum(f0) / SR
    pulse = np.zeros(n)
    for k, a in [(1, 0.45), (2, 0.30), (3, 0.12), (4, 0.10), (6, 0.05)]:
        pulse += a * np.sin(2 * np.pi * k * ph + k * 0.7)
    # Uneven firing: each cycle a little different.
    uneven = 1.0 + 0.12 * np.sin(2 * np.pi * ph / 8.0)
    eng = lp(pulse * uneven, 400)
    road = lp(rng.standard_normal(n), 180) * 1.6 + bp(rng.standard_normal(n), 300, 900) * 0.10
    rattle = bp(rng.standard_normal(n), 2000, 4000) * 0.015 * (1 + np.sin(2 * np.pi * ph))
    mono = eng * 0.9 + road + rattle
    out = np.stack([mono, lp(mono, 2500) * 0.95], axis=1)
    return loop(out, 1.0)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    save("rain", rain(), -4.0)
    save("wind", wind(), -5.0)
    save("motor", motor(), -4.0)
