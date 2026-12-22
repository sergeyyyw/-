"""Синтезирует оригинальные звуки в assets/audio/*.ogg. Загрузите их в Creator Hub и впишите id в Config/Sounds.luau (поле custom)."""
import os
import subprocess
import wave
import numpy as np
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../assets/audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)
t_ = lambda d: np.arange(int(SR * d)) / SR
env = lambda t, a, d: np.minimum(1, t / a) * np.exp(-np.maximum(0, t - a) / d)


def lp(x, f):  # фильтр в частотной области, без щелчка на стыке цикла
    X = np.fft.rfft(x); fr = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X / (1 + (fr / f) ** 4), len(x))


def bp(x, a, b):
    return lp(x, b) - lp(x, a)


def verb(x, d=.9, mix=.3):
    n = int(SR * d); ir = rng.standard_normal(n) * np.exp(-np.arange(n) / SR / (d / 5)); ir[0] = 0
    ir = lp(ir, 5000); w = np.fft.irfft(np.fft.rfft(x, len(x) + n) * np.fft.rfft(ir, len(x) + n), len(x) + n)
    y = np.pad(x, (0, n)); return y * (1 - mix) + w / (np.abs(w).max() + 1e-9) * np.abs(x).max() * mix


def bell(f, d=.5, k=2.01):
    t = t_(d); return np.sin(2 * np.pi * f * t + 1.6 * np.exp(-t * 9) * np.sin(2 * np.pi * f * k * t)) * env(t, .003, d / 4)


def seq(notes, gap, d=.5, f=bell):
    x = np.zeros(int(SR * (gap * len(notes) + d)))
    for i, n in enumerate(notes):
        b = f(n, d); o = int(SR * gap * i); x[o:o + len(b)] += b
    return x


def hum(base, d, partials, noise, nf, trem=0):  # целое число периодов = бесшовный цикл
    t = t_(d); q = lambda f: round(f * d) / d
    x = sum(a * np.sin(2 * np.pi * q(base * k) * t + i) for i, (k, a) in enumerate(partials))
    x = x + noise * bp(rng.standard_normal(len(t)), *nf) * 6
    return x * (1 - trem * .5 * (1 + np.sin(2 * np.pi * q(trem * 14) * t))) if trem else x


def save(n, x, g=.8):
    x = x / np.abs(x).max() * g
    p = os.path.join(OUT, n + ".wav")
    with wave.open(p, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", "5", p[:-4] + ".ogg"], check=True); os.remove(p)


t = t_(.09); save("click", np.sin(2 * np.pi * (1500 - 6000 * t) * t) * env(t, .001, .018) + .3 * rng.standard_normal(len(t)) * env(t, .001, .006), .6)
t = t_(.05); save("hover", np.sin(2 * np.pi * 2100 * t) * env(t, .002, .012), .35)
save("error", seq([220, 165], .11, .22, lambda f, d: np.sign(np.sin(2 * np.pi * f * t_(d))) * env(t_(d), .004, .07)), .45)
save("buy", verb(seq([523, 659, 784, 1047], .06)), .7)
t = t_(.9); thud = np.sin(2 * np.pi * (46 * t + 5 * (1 - np.exp(-t * 24)))) * env(t, .002, .16); clank = sum(np.sin(2 * np.pi * f * t) * env(t, .001, .09) for f in (611, 987, 1583, 2417)) * .16
save("build", verb(thud + clank + .35 * lp(rng.standard_normal(len(t)), 1800) * env(t, .001, .09), 1.0, .25), .9)
save("reward", verb(seq([659, 831, 988, 1319, 1661], .075, .7)), .75)
save("rare", verb(seq([392, 587, 784, 988, 1175, 1568, 1976], .095, 1.1), 1.8, .42), .8)
save("sell", seq([1319, 1760], .05, .3), .6)
t = t_(1.1); save("teleport", verb(np.sin(2 * np.pi * (180 * t + 420 * t ** 2)) * np.sin(np.pi * t / 1.1) ** 2 + .3 * bp(rng.standard_normal(len(t)), 900, 5000) * 4 * (t / 1.1) ** 2, 1.2, .35), .7)
t = t_(.4); save("mine", sum(np.sin(2 * np.pi * f * t) * env(t, .001, .05) for f in (1240, 2093, 3322)) + .8 * bp(rng.standard_normal(len(t)), 1200, 7000) * 3 * env(t, .001, .03), .7)
t = t_(9); n = lp(rng.standard_normal(len(t)), 260) * 9 + bp(rng.standard_normal(len(t)), 250, 2400) * 1.6; save("rocket", n * np.minimum(1, t / 1.2) * np.clip((9 - t) / 5, 0, 1), .95)
save("event", verb(seq([294, 294, 440, 587], .16, .7), 1.2, .35), .75)
t = t_(.55); save("door", bp(rng.standard_normal(len(t)), 700, 4200) * 4 * np.sin(np.pi * t / .55) ** 1.5 + .25 * np.sin(2 * np.pi * (90 + 160 * t) * t) * np.sin(np.pi * t / .55), .5)
d = 4.0; t = t_(d); beat = (1 + .5 * np.sign(np.sin(2 * np.pi * 2 * t)) * 0 + .7 * np.exp(-((t * 2) % 1) * 9))
save("machine", hum(58, d, [(1, 1), (2, .6), (3, .35), (4.02, .2), (7, .12)], .35, (300, 1600)) * beat, .7)
save("reactor", hum(41, 6.0, [(1, 1), (1.5, .5), (2, .45), (3.02, .22), (8, .06)], .22, (120, 700), .12), .75)
d = 2.0; t = t_(d); tick = np.exp(-((t * 9) % 1) * 14); save("conveyor", hum(96, d, [(1, .3), (2, .2)], .5, (500, 2600)) * (.35 + tick), .55)
save("wind", hum(30, 8.0, [(1, .02)], 1.0, (90, 620), .05), .5)
print(sorted(os.listdir(OUT)))
