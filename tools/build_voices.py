#!/usr/bin/env python3
"""v0.90: builds voices/*.ogg, the mumbling, from real people reading aloud.

    python3 tools/build_voices.py READERS OUT person [person ...]

READERS  folder with one <reader>.wav (16 kHz, a few minutes) per reader of
         LibriSpeech dev-clean (openslr.org/12, CC BY 4.0; LibriVox readings).
OUT      the game's voices/ folder: <person>_<mood>.ogg and <person>.json.

How it works. A reading is cut into syllables. A phrase in the game borrows the
melody, rhythm and stress of one real clause, and fills it with syllables from
quite other places, so it moves like speech and says nothing. Pitch and throat
size are set apart (WORLD vocoder): a big man sounds big, not slow. The mood
works on the melody, the pace, the pressure and the air.
"""
import json, subprocess, sys
from pathlib import Path
import numpy as np, pyworld as pw, soundfile as sf

SR, HOP = 16000, 5.0
FPS = int(1000/HOP)
FFT = pw.get_cheaptrick_fft_size(SR)
BINS = FFT//2+1

# reader, pitch in Hz, throat (over 1: longer, darker), melody, pace, air 0-1,
# tremble 0-1, drawl on the last syllable, muffled Hz (0: not), pause scale
PEOPLE = {
    # Young and soft and in no hurry at all. The last vowel goes on and on.
    "dewey": dict(reader=2428, hz=116, throat=1.02, melody=1.15, pace=0.80, air=0.22, tremble=0.0, drawl=2.1, pause=1.5),
    # Very deep, nearly a whisper. Even, polite, long pauses.
    "mortimer": dict(reader=6295, hz=70, throat=1.12, melody=0.55, pace=0.76, air=0.34, tremble=0.0, drawl=1.35, pause=1.9),
    # Small and warm, with a shake in it.
    "pearl": dict(reader=6313, hz=212, throat=0.98, melody=1.10, pace=0.90, air=0.26, tremble=0.55, drawl=1.4, pause=1.15),
}

# pitch, melody, pace, loudness dB, air, tremble, tilt dB per octave, clipped, pause
MOODS = {
    "calm":  dict(hz=1.00, melody=1.0, pace=1.00, db=0.0,  air=0.00, tremble=0.0, tilt=0.0,  cut=0.0, pause=1.0),
    "scared":dict(hz=1.17, melody=0.8, pace=1.22, db=-5.0, air=0.38, tremble=0.7, tilt=-1.0, cut=0.0, pause=0.8),
    "angry": dict(hz=1.10, melody=1.45,pace=1.14, db=3.5,  air=-0.1, tremble=0.0, tilt=2.2,  cut=0.28,pause=0.8),
    "sad":   dict(hz=0.90, melody=0.45,pace=0.76, db=-5.5, air=0.20, tremble=0.15,tilt=-2.2, cut=0.0, pause=1.8),
    "happy": dict(hz=1.12, melody=1.65,pace=1.08, db=1.0,  air=0.02, tremble=0.0, tilt=0.8,  cut=0.0, pause=0.85),
}
# How each one bends a mood that isn't like other people's.
OWN = {
    # When it gets serious he is suddenly quite clear and quick.
    ("dewey","scared"): dict(hz=1.05, pace=1.55, air=0.0, tremble=0.0, db=-1.0, drawl=1.0),
    # He doesn't get louder. He gets kinder.
    ("mortimer","angry"): dict(hz=1.04, melody=1.2, pace=0.86, db=-3.0, air=0.12, tilt=-1.5, cut=0.0),
    ("mortimer","scared"): dict(hz=1.06, pace=0.9, tremble=0.15, air=0.15),
    # The shake goes away altogether.
    ("pearl","angry"): dict(hz=0.88, melody=0.35, pace=0.82, db=-1.0, tremble=-0.55, tilt=0.5, cut=0.0, drawl=1.0),
}
LENGTHS = {1:3, 2:4, 3:4, 5:4, 7:3, 10:2}
ASKS = {2:2, 5:2, 8:1}
TRAILS = {3:2, 6:1}

def smooth(x, n):
    return np.convolve(x, np.hanning(n+2)[1:-1]/np.hanning(n+2)[1:-1].sum(), "same")

class Reader:
    def __init__(self, path, seconds=150):
        x, sr = sf.read(path)
        assert sr == SR
        x = x[:seconds*SR].astype(np.float64)
        x = x/np.percentile(np.abs(x), 99.9)*0.7
        f0, t = pw.dio(x, SR, f0_floor=55, f0_ceil=420, frame_period=HOP)
        self.f0 = pw.stonemask(x, f0, t, SR)
        self.sp = pw.cheaptrick(x, self.f0, t, SR)
        self.ap = pw.d4c(x, self.f0, t, SR)
        v = self.f0[self.f0 > 0]
        self.mid = np.median(v)
        # A reader's creak reads as half the pitch; bring those frames home.
        low = (self.f0 > 0) & (self.f0 < self.mid*0.62)
        self.f0[low] *= 2.0
        band = slice(int(250/SR*FFT), int(3800/SR*FFT))
        e = 10*np.log10(self.sp[:, band].sum(1)+1e-12)
        self.e = smooth(e, 9)
        self.floor = np.percentile(self.e, 8)
        self.top = np.percentile(self.e, 95)
        self.cut()

    def cut(self):
        loud = self.e > self.floor+0.30*(self.top-self.floor)
        self.clauses, self.syll = [], []
        i, n = 0, len(loud)
        while i < n:
            if not loud[i]: i += 1; continue
            j, quiet = i, 0
            while j < n and quiet < 0.13*FPS:
                quiet = 0 if loud[j] else quiet+1
                j += 1
            j -= quiet
            if j-i > 0.18*FPS: self.clause(max(0, i-3), min(n, j+6))
            i = j+1

    def clause(self, a, b):
        e = self.e[a:b]
        cuts = [0]
        for k in range(3, len(e)-3):
            if e[k] == e[max(0, k-8):k+9].min() and k-cuts[-1] >= 0.085*FPS:
                peak = min(e[cuts[-1]:k].max(), e[k:k+int(0.2*FPS)].max())
                if peak-e[k] > 2.2: cuts.append(k)
        if len(e)-cuts[-1] < 0.07*FPS and len(cuts) > 1: cuts.pop()
        cuts.append(len(e))
        me = len(self.clauses)
        parts = []
        for k in range(len(cuts)-1):
            s = (a+cuts[k], a+cuts[k+1])
            voiced = (self.f0[s[0]:s[1]] > 0).mean()
            parts.append(s)
            if 0.08 <= (s[1]-s[0])/FPS <= 0.36 and voiced > 0.35 and self.e[s[0]:s[1]].max() > self.top-16:
                self.syll.append(dict(at=s, clause=me, first=k == 0, last=k == len(cuts)-2, voiced=voiced))
        self.clauses.append(parts)

def warp(frames, k):
    """Throat length: the resonances move, the pitch doesn't."""
    src = np.clip(np.arange(BINS)*k, 0, BINS-1)
    i = np.minimum(src.astype(int), BINS-2); f = src-i
    return frames[:, i]*(1-f)+frames[:, i+1]*f

def stretch(a, n):
    pos = np.linspace(0, len(a)-1, n)
    i = np.minimum(pos.astype(int), max(0, len(a)-2)); f = pos-i
    if len(a) == 1: return np.repeat(a, n, 0)
    if a.ndim == 2: f = f[:, None]
    return a[i]*(1-f)+a[i+1]*f

def phrase(r, who, mood, count, kind, rng):
    m = dict(MOODS[mood]); m.update(OWN.get((who["name"], mood), {}))
    pool = [c for c in r.clauses if abs(len(c)-count) <= (0 if count < 4 else 1 if count < 8 else 3)]
    if not pool: pool = sorted(r.clauses, key=lambda c: abs(len(c)-count))[:6]
    # Donors with some life in them, except when the mood is flat anyway.
    donor = pool[rng.integers(len(pool))]
    di = r.clauses.index(donor)
    slots = [donor[min(len(donor)-1, k*len(donor)//count)] for k in range(count)]
    logs, sps, aps, gains, cents = [], [], [], [], []
    used = {di}
    for k, (a, b) in enumerate(slots):
        want = np.clip((b-a)/FPS, 0.10, 0.34)
        last = k == count-1
        fits = [s for s in r.syll if s["clause"] not in used and 0.6 < (s["at"][1]-s["at"][0])/FPS/want < 1.7 and (not last or s["last"] or count == 1)]
        if not fits: fits = [s for s in r.syll if s["clause"] not in used] or r.syll
        s = fits[rng.integers(len(fits))]
        used.add(s["clause"])
        length = want/(who["pace"]*m["pace"])
        if last: length *= m.get("drawl", who["drawl"])*(1.35 if kind == "trail" else 1.0)
        length *= 1.0-m["cut"]*0.6
        length = np.clip(length, 0.075, 0.95)
        n = max(12, int(length*FPS))
        x, y = s["at"]
        # A long vowel is a held middle, not a slow consonant.
        body = np.arange(x, y)
        if n > 1.25*(y-x):
            mid = x+int(np.argmax(r.e[x:y]))
            hold = np.linspace(mid-2, mid+2, n-(y-x)).round().astype(int)
            body = np.concatenate([np.arange(x, mid), np.clip(hold, x, y-1), np.arange(mid, y)])
        sp = stretch(np.log(r.sp[body]+1e-14), n); ap = stretch(r.ap[body], n)
        f = r.f0[body]; v = f > 0
        voiced = stretch(v.astype(float), n) > 0.5
        # The melody comes from the donor clause.
        g = r.f0[a:b]; ok = g > 0
        tune = np.zeros(n)
        if ok.sum() > 3:
            line = 12*np.log2(np.interp(np.arange(b-a), np.where(ok)[0], g[ok])/r.mid)
            tune = stretch(smooth(np.pad(line, 6, "edge"), 7)[6:-6], n)
        elif cents: tune[:] = cents[-1][-1]
        cents.append(np.clip(tune, -9, 11))
        logs.append(voiced); sps.append(sp); aps.append(ap)
        level = np.clip(r.e[a:b].max()-r.top, -14, 1)-(r.e[x:y].max()-r.top)
        gains.append(np.full(n, level))
    sp, ap, voiced, tune, gain = (np.concatenate(z) for z in (sps, aps, logs, cents, gains))
    n = len(voiced)
    # Soft joins, so the mouth moves from one sound into the next.
    edges = np.cumsum([len(z) for z in logs])[:-1]
    for e in edges:
        w = 4
        if e-w < 1 or e+w >= n: continue
        for arr in (sp, ap):
            arr[e-w:e+w] = np.linspace(arr[e-w], arr[e+w-1], 2*w)
    tune, gain = smooth(np.pad(tune, 12, "edge"), 13)[12:-12], smooth(np.pad(gain, 12, "edge"), 13)[12:-12]
    tune -= np.median(tune)
    pos = np.linspace(0, 1, n)
    tune = tune*who["melody"]*m["melody"]
    if kind == "ask": tune += 6.5*np.clip((pos-0.72)/0.28, 0, 1)**1.4*max(0.6, m["melody"])
    elif kind == "trail": tune -= 2.5*pos**2
    else: tune -= 2.2*np.clip((pos-0.6)/0.4, 0, 1)
    if mood == "angry" and count > 2 and who["name"] not in ("mortimer","pearl"): tune += 2.0*np.exp(-((pos-0.8)/0.12)**2)
    t = np.arange(n)/FPS
    shake = max(0.0, who["tremble"]+m["tremble"])
    wob = np.sin(2*np.pi*(5.6*t+0.35*np.sin(2*np.pi*0.7*t))+rng.uniform(0, 6))
    jitter = smooth(rng.standard_normal(n+20), 9)[10:-10]
    tune += shake*0.75*wob+0.22*jitter
    f0 = who["hz"]*m["hz"]*2**(tune/12)*voiced
    air = np.clip(who["air"]+m["air"], 0, 0.85)
    fr = np.linspace(0, SR/2, BINS)
    ap = np.clip(warp(ap, who["throat"]), 0, 1)
    ap = np.clip(ap+(1-ap)*air*np.clip((fr-300)/2600, 0, 1)[None, :], 1e-4, 1.0-1e-4)
    sp = warp(sp, who["throat"])
    octv = np.log2(np.maximum(fr, 120)/700)
    sp = sp+(m["tilt"]-0.7)*octv[None, :]*np.log(10)/10
    gain = gain+m["db"]+shake*1.1*wob
    if kind == "trail": gain -= 9*pos**2
    env = np.clip(np.arange(n)/4, 0, 1)*np.clip((n-1-np.arange(n))/9, 0, 1)
    if m["cut"]:
        for e in edges: env[max(0, e-3):e] *= np.linspace(1, 0.15, min(3, e))
    sp = np.exp(sp)*(10**(gain/10))[:, None]
    y = pw.synthesize(f0.astype(np.float64), np.ascontiguousarray(sp), np.ascontiguousarray(ap), SR, HOP)
    env = np.interp(np.arange(len(y))/SR*FPS, np.arange(n), env)
    return y*env, [float(z/FPS) for z in np.concatenate([[0], edges, [n]])]

def hum(r, who, rng):
    """No words, only a tune with the mouth shut. Pearl does it between sentences."""
    q = np.argsort(np.abs(r.e-(r.top-9)))
    q = [i for i in q if r.f0[i] > 0][:60]
    base = np.log(r.sp[q]+1e-14).mean(0); ap0 = r.ap[q].mean(0)
    fr = np.linspace(0, SR/2, BINS)
    base = base-(np.clip(np.log2(np.maximum(fr, 200)/300), 0, 9)*9)*np.log(10)/10
    notes = [(0,.55),(3,.5),(5,.9),(3,.45),(0,.5),(-2,.5),(0,1.5)]
    tune, gate = [], []
    for s, d in notes:
        n = int(d*FPS); tune += [s]*n; g = np.ones(n); g[:14] = np.linspace(.45, 1, 14); gate += list(g)
    n = len(tune); t = np.arange(n)/FPS
    tune = smooth(np.pad(np.array(tune, float), 20, "edge"), 17)[20:-20]
    tune += (0.12+0.5*who["tremble"]*np.clip(t/3, 0.3, 1))*np.sin(2*np.pi*5.2*t)+0.12*smooth(rng.standard_normal(n), 15)
    sp = np.exp(np.repeat(warp(base[None], who["throat"]), n, 0))*np.array(gate)[:, None]**2
    ap = np.repeat(np.clip(ap0+0.12, 1e-4, .999)[None], n, 0)
    y = pw.synthesize(who["hz"]*0.92*2**(tune/12), np.ascontiguousarray(sp), np.ascontiguousarray(ap), SR, HOP)
    return y*np.clip(np.arange(len(y))/800, 0, 1)*np.clip((len(y)-np.arange(len(y)))/6000, 0, 1)

def rms(y):
    w = y[np.abs(y) > 0.05*np.abs(y).max()]
    return np.sqrt((w**2).mean())

def build(name, readers, out):
    who = dict(PEOPLE[name], name=name)
    r = Reader(readers/f"{who['reader']}.wav")
    index = {"pause": who["pause"], "moods": {}}
    ref = None
    for mood in MOODS:
        rng = np.random.default_rng(abs(hash_(name+mood)))
        m = dict(MOODS[mood]); m.update(OWN.get((name, mood), {}))
        parts, clips, at = [], [], 0.0
        for kind, plan in (("say", LENGTHS), ("ask", ASKS), ("trail", TRAILS)):
            for count, takes in plan.items():
                for _ in range(takes):
                    y, marks = phrase(r, who, mood, count, kind, rng)
                    y = y/rms(y)*0.11*10**(m["db"]/20)
                    over = np.abs(y).max()
                    if over > 0.92: y *= 0.92/over
                    clips.append([kind, count, round(at, 3), round(len(y)/SR, 3), [round(z, 3) for z in marks]])
                    gap = np.zeros(int(0.25*SR))
                    parts += [y, gap]; at += (len(y)+len(gap))/SR
        if name == "pearl" and mood == "calm":
            y = hum(r, who, rng); y = y/rms(y)*0.055
            clips.append(["hum", 7, round(at, 3), round(len(y)/SR, 3), []]); parts += [y, np.zeros(SR//4)]
        write(np.concatenate(parts), out/f"{name}_{mood}.ogg")
        index["moods"][mood] = {"pause": m["pause"], "clips": clips}
    (out/f"{name}.json").write_text(json.dumps(index, separators=(",", ":")))
    print(name, "syllables", len(r.syll), "clauses", len(r.clauses), "reader", round(r.mid), "Hz")

def hash_(s):
    h = 5381
    for c in s: h = (h*33+ord(c)) & 0xffffffff
    return h

def write(y, path):
    p = subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", str(path)], input=y.astype(np.float32).tobytes())
    assert p.returncode == 0

if __name__ == "__main__":
    readers, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(exist_ok=True)
    for n in sys.argv[3:]: build(n, readers, out)
