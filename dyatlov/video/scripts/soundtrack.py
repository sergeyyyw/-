"""Synthesise ambience + SFX and mix with voiceover -> public/mix.wav (48k stereo)."""
import json, wave, numpy as np
SR = 48000; T = 60.0; N = int(SR * T)
rng = np.random.default_rng(7)
root = __file__.rsplit('/scripts/', 1)[0]
tl = json.load(open(f'{root}/src/timeline.json'))
sc = lambda i: tl[i]['start'] / 30.0      # scene start, s
L = np.zeros(N); R = np.zeros(N)

def lp(x, a):            # one-pole lowpass, a in (0,1)
    y = np.empty_like(x); acc = 0.0
    for i in range(len(x)):
        acc += a * (x[i] - acc); y[i] = acc
    return y
def lp_fast(x, cutoff):  # FFT brickwall-ish lowpass
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    X *= 1 / (1 + (f / cutoff) ** 4); return np.fft.irfft(X, len(x))
def bp_fast(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    X *= (1 / (1 + (f / hi) ** 4)) * (1 - 1 / (1 + (f / lo) ** 4)); return np.fft.irfft(X, len(x))
def add(sig, t0, gain=1.0, pan=0.0):
    i0 = int(t0 * SR); n = min(len(sig), N - i0)
    if n <= 0: return
    L[i0:i0 + n] += sig[:n] * gain * (1 - pan) ** 0.5
    R[i0:i0 + n] += sig[:n] * gain * (1 + pan) ** 0.5
def env(n, a, d):
    t = np.arange(n) / SR; return np.minimum(1, t / max(a, 1e-4)) * np.exp(-t / d)
def db(x): return 10 ** (x / 20)
tt = np.arange(N) / SR

# ---- wind bed, level automation per scene
wl = bp_fast(rng.standard_normal(N), 80, 900); wr = bp_fast(rng.standard_normal(N), 80, 900)
gust = 0.55 + 0.45 * np.sin(2 * np.pi * 0.07 * tt) * np.sin(2 * np.pi * 0.031 * tt + 1)
howl = bp_fast(rng.standard_normal(N), 380, 520) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.11 * tt))
lvl = np.zeros(N)
levels = [-14, -30, -40, -20, -21, -18, -42, -12, -15, -26, -24, -22, -20]   # dB per scene
for i, s in enumerate(tl):
    a = int(s['start'] / 30 * SR); b = int(s['end'] / 30 * SR); lvl[a:b] = db(levels[i])
lvl = np.convolve(lvl, np.ones(int(0.25 * SR)) / int(0.25 * SR), mode='same')
w = (wl / np.std(wl)) * gust * lvl * 0.25; w2 = (wr / np.std(wr)) * gust * lvl * 0.25
h = howl / np.std(howl) * lvl * 0.06
L += w + h; R += w2 + h

# ---- S1 flashlight click + canvas rustle
add(bp_fast(rng.standard_normal(2400), 1500, 6000) * env(2400, 0.0005, 0.004), 0.05, 0.5)
for k in range(5):
    n = int(SR * 0.25); add(bp_fast(rng.standard_normal(n), 300, 3000) * env(n, 0.03, 0.08), 0.35 + k * 0.38, 0.05, 0.3 * (-1) ** k)

# ---- S2 platform: steam whistle + hiss + crowd murmur
t0 = sc(1) + 0.2; n = int(SR * 2.2); t = np.arange(n) / SR
whistle = sum(np.sin(2 * np.pi * f * t + 0.3 * np.sin(2 * np.pi * 5 * t)) / (j + 1) for j, f in enumerate([523, 659, 784, 1046]))
whistle = lp_fast(whistle, 2500) * np.minimum(1, t / 0.15) * np.minimum(1, (2.2 - t) / 0.5)
add(whistle, t0, 0.05, -0.5)
n = int(SR * 5); add(bp_fast(rng.standard_normal(n), 2000, 9000) * env(n, 0.3, 2.0), t0 + 0.4, 0.04, -0.6)
n = int(SR * (sc(2) - sc(1))); m = bp_fast(rng.standard_normal(n), 250, 1100)
m *= 0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 2.3 * np.arange(n) / SR)) ; add(m / np.std(m), sc(1), 0.012)

# ---- S3 map: paper + pencil scratch + clock
n = int(SR * 0.5); add(bp_fast(rng.standard_normal(n), 600, 5000) * env(n, 0.05, 0.15), sc(2) + 0.1, 0.12)
dur3 = sc(3) - sc(2) - 0.6; n = int(SR * dur3)
sc_ = bp_fast(rng.standard_normal(n), 2500, 8000) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 3.1 * np.arange(n) / SR)))
add(sc_ / np.std(sc_), sc(2) + 0.3, 0.012)

# ---- S4/S5 ski crunch
def crunch():
    n = int(SR * 0.18); return bp_fast(rng.standard_normal(n), 400, 3500) * env(n, 0.01, 0.05)
for t in np.arange(sc(3), sc(5) - 0.2, 0.52):
    add(crunch(), t, 0.10, 0.2); add(crunch(), t + 0.26, 0.08, -0.2)

# ---- S7 interior: clock tick every second + room tone
for t in np.arange(sc(6) + 0.2, sc(7), 1.0):
    n = 1800; add(bp_fast(rng.standard_normal(n), 1500, 7000) * env(n, 0.0003, 0.006), t, 0.35)
    add(np.sin(2 * np.pi * 2200 * np.arange(n) / SR) * env(n, 0.0002, 0.01), t, 0.05)

# ---- S8 search: distant helicopter + wind gusts
n = int(SR * (sc(8) - sc(7) + 1)); t = np.arange(n) / SR
heli = lp_fast(rng.standard_normal(n), 300) * (0.3 + 0.7 * (np.sin(2 * np.pi * 4.6 * t) > 0.6))
heli = heli / np.std(heli) * np.minimum(1, t / 1.2) * np.minimum(1, (t[-1] - t) / 0.8)
add(heli, sc(7), 0.04, 0.4)

# ---- S9 / S11 gusts
for t0 in (sc(8) + 0.1, sc(10)):
    n = int(SR * 1.6); g = bp_fast(rng.standard_normal(n), 150, 2500); g *= np.sin(np.pi * np.arange(n) / n) ** 2
    add(g / np.std(g), t0, 0.08)

# ---- S10 mug clink
n = int(SR * 1.2); t = np.arange(n) / SR
clink = (np.sin(2 * np.pi * 2630 * t) + 0.6 * np.sin(2 * np.pi * 3870 * t) + 0.3 * np.sin(2 * np.pi * 5210 * t)) * env(n, 0.001, 0.25)
add(clink, sc(9) + 1.3, 0.04, 0.3)

# ---- S11 fabric crackle + bass hit
n = int(SR * 0.6); add(bp_fast(rng.standard_normal(n), 800, 6000) * env(n, 0.002, 0.12) * (rng.random(n) > 0.7), sc(10) + 0.2, 0.25)
def boom(len_s=2.5, f0=55):
    n = int(SR * len_s); t = np.arange(n) / SR
    return np.sin(2 * np.pi * (f0 * t - 8 * (1 - np.exp(-t * 6)) / 6)) * env(n, 0.004, 0.9)
add(boom(), sc(10) + 0.35, 0.22)

# ---- S12 breathing
for k in range(3):
    n = int(SR * 0.9); t = np.arange(n) / SR
    b = bp_fast(rng.standard_normal(n), 300, 2200) * np.sin(np.pi * t / t[-1]) ** 2
    add(b / np.std(b), sc(11) + 0.6 + k * 1.9, 0.025)

# ---- low drone from S6 on
n = N - int(sc(5) * SR); t = np.arange(n) / SR
dr = np.sin(2 * np.pi * 55 * t) + 0.6 * np.sin(2 * np.pi * 55.4 * t) + 0.3 * np.sin(2 * np.pi * 82.4 * t)
dr *= np.minimum(1, t / 6) * db(-30) * 3
add(dr, sc(5))

# ---- S13: silence before card, final hit
card = 60.0 - 1.9
fade = np.ones(N); a = int((card - 0.8) * SR); b = int(card * SR)
fade[a:b] = np.linspace(1, 0.0, b - a); fade[b:] = 0.0
L *= fade; R *= fade
hit = boom(1.9, 45); add(hit, card, 0.3)
n = int(SR * 1.8); g = bp_fast(rng.standard_normal(n), 150, 1500) * env(n, 0.05, 0.6); add(g / np.std(g), card, 0.03)

# ---- voiceover with ducking
vo = np.zeros(N)
for i, s in enumerate(tl):
    with wave.open(f'{root}/public/vo/vo_{i+1:02d}.wav') as wf:
        x = np.frombuffer(wf.readframes(wf.getnframes()), dtype=np.int16).astype(float) / 32768
        if wf.getnchannels() == 2: x = x[::2]
    i0 = int(s['voStart'] / 30 * SR); vo[i0:i0 + len(x)] += x[:N - i0]
envv = np.convolve(np.abs(vo), np.ones(4800) / 4800, mode='same')
duck = 1 - 0.45 * np.clip(envv / (envv.max() + 1e-9) * 4, 0, 1)
L = L * duck + vo * 0.95; R = R * duck + vo * 0.95
# room reverb-ish tail on voice (short)
for d, g in ((0.031, 0.10), (0.047, 0.07), (0.083, 0.04)):
    k = int(d * SR); L[k:] += vo[:-k] * g; R[k:] += vo[:-k] * g * 0.9

peak = max(np.abs(L).max(), np.abs(R).max()); L /= peak / 0.89; R /= peak / 0.89
out = (np.stack([L, R], 1) * 32767).astype(np.int16)
with wave.open(f'{root}/public/mix.wav', 'wb') as wf:
    wf.setnchannels(2); wf.setsampwidth(2); wf.setframerate(SR); wf.writeframes(out.tobytes())
print('ok', peak)
