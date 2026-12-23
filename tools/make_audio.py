#!/usr/bin/env python3
"""Synthesises every sound and song in game/audio. Needs numpy (and ffmpeg for the songs)."""
import os, subprocess, wave
import numpy as np
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "audio")
SR = 32000
rng = np.random.default_rng(7)
T = lambda d: np.arange(int(d*SR))/SR
def save(name, x, peak=.85):
    x = np.asarray(x, float); x = x/max(1e-9, abs(x).max())*peak
    with wave.open(f"{OUT}/{name}.wav", "wb") as w:
        w.setnchannels(1 if x.ndim == 1 else 2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype("<i2").tobytes())
def sweep(d, f0, f1, shape="sin", p=1.0):
    t = T(d); f = f0+(f1-f0)*(t/d)**p; ph = np.cumsum(f)/SR
    return {"sin": np.sin(2*np.pi*ph), "sq": np.tanh(4*np.sin(2*np.pi*ph)), "saw": 2*(ph % 1)-1, "tri": 2*abs(2*(ph % 1)-1)-1}[shape]
def env(n, a=.005, r=6): t = np.arange(n)/SR; return np.minimum(1, t/a)*np.exp(-r*t)
def fft_band(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1/SR); X *= 1/(1+(f/hi)**4)*(1-1/(1+(f/max(lo, 1))**4)); return np.fft.irfft(X, len(x))
def noise(d, lo, hi): return fft_band(rng.standard_normal(int(d*SR)), lo, hi)
def mix(*parts):
    n = max(int(o*SR)+len(x) for o, x in parts); y = np.zeros(n)
    for o, x in parts: i = int(o*SR); y[i:i+len(x)] += x
    return y
E = lambda x, a=.005, r=6: x*env(len(x), a, r)
def fade(x, d=.02): n = int(d*SR); x = x.copy(); x[-n:] *= np.linspace(1, 0, n); return x

# engine: one second of seamless putt-putt (all partials are whole hertz)
t = T(1.0); e = sum(a*np.sin(2*np.pi*f*t+p) for f, a, p in [(55, 1, 0), (110, .8, 1), (165, .5, 2), (220, .35, .5), (330, .2, 1), (27, .5, 0)])
e *= 1+.35*np.sin(2*np.pi*27*t); save("engine", np.tanh(1.6*e), .7)
def loopnoise(d, lo, hi): return noise(d, lo, hi)  # FFT filtering is circular, so this loops cleanly
t = T(1.0); save("drift", loopnoise(1, 900, 3200)*(1+.4*np.sin(2*np.pi*31*t)), .5)
save("rain", loopnoise(1.5, 1200, 6000), .4)
save("offroad", loopnoise(1, 60, 420)*(1+.6*np.sign(np.sin(2*np.pi*14*T(1)))), .5)
save("boost", mix((0, E(noise(.9, 300, 5000), .03, 4)), (0, .5*E(sweep(.8, 180, 900, "saw", .5), .02, 4))))
save("hop", E(sweep(.16, 260, 620), .004, 14))
save("tier", mix((0, E(sweep(.1, 700, 1000, "tri"), .003, 18)), (.05, E(sweep(.2, 1050, 1400, "tri"), .003, 12))))
save("pop", mix((0, 1.4*E(noise(.12, 800, 9000), .001, 45)), (.03, .7*E(sweep(.35, 500, 1500, "tri", .5), .004, 9))))
save("bump", mix((0, E(sweep(.25, 190, 60), .002, 16)), (0, .5*E(noise(.1, 200, 2500), .001, 40))))
save("squish", E(sweep(.35, 420, 130, "tri", .4)*(1+.5*np.sin(2*np.pi*34*T(.35))), .01, 9))
save("spin", E(sweep(1.0, 1300, 180, "tri", .7)*(1+.3*np.sin(2*np.pi*11*T(1))), .01, 2))
save("throw", E(sweep(.35, 300, 1200, "sin", 1.6), .01, 6))
save("flutter", noise(.9, 500, 3500)*np.maximum(0, np.sin(2*np.pi*15*T(.9)))**2*np.exp(-2.5*T(.9)))
save("drop", E(sweep(.3, 700, 160, "sin", .6), .005, 9))
save("shield", mix(*[(i*.05, E(sweep(.5, f, f*1.02), .01, 7)) for i, f in enumerate((523, 659, 784, 1047))]))
save("cry", E(sweep(1.1, 620, 380, "tri")*(1+.7*np.sin(2*np.pi*7*T(1.1))), .03, 1.6))
save("shutter", mix((0, E(noise(.05, 1500, 9000), .001, 70)), (.09, E(noise(.07, 900, 7000), .001, 50)), (.1, .3*E(sweep(.5, 1900, 1900), .002, 9))))
save("punch", mix((0, 1.3*E(sweep(.4, 240, 45), .001, 10)), (0, E(noise(.2, 200, 4000), .001, 24)), (.06, .5*E(sweep(.6, 900, 1500), .002, 6))))
save("boom", mix((0, E(sweep(.8, 130, 32), .002, 5)), (0, .8*E(noise(.8, 40, 900), .002, 6))))
save("burp", E(np.tanh(3*sweep(.7, 105, 62, "saw")*(1+.9*np.sin(2*np.pi*24*T(.7)))), .03, 3))
save("beep", fade(sweep(.28, 440, 440, "sq")*np.exp(-3*T(.28))))
save("go", fade(sweep(.8, 880, 880, "sq")*np.exp(-2.4*T(.8))))
save("click", E(sweep(.07, 520, 800, "tri"), .002, 30))
save("confirm", mix((0, E(sweep(.12, 523, 523, "sq"), .002, 14)), (.08, E(sweep(.25, 784, 784, "sq"), .002, 10))))
save("ready", mix((0, E(sweep(.15, 784, 784, "tri"), .003, 12)), (.09, E(sweep(.15, 988, 988, "tri"), .003, 12)), (.18, E(sweep(.45, 1319, 1319, "tri"), .003, 6))))
save("lap", mix(*[(i*.09, E(sweep(.4, f, f, "sq"), .003, 8)) for i, f in enumerate((659, 784, 1047))]))
n = int(3*SR); c = noise(3, 400, 2600)*(1+.5*np.sin(2*np.pi*6*T(3))); save("cheer", c*np.minimum(1, T(3)/.25)*np.exp(-1.0*T(3)), .6)

# --- songs: a tiny step sequencer
def song(name, bpm, chords, melody, bass, swing, lead, drums, key):
    six = 60/bpm/4; steps = 16*len(chords); N = int(steps*six*SR); L = np.zeros(N); Rr = np.zeros(N)
    def add(step, x, pan=0.0, g=1.0):
        off = swing*six if step % 2 else 0
        idx = (int((step*six+off)*SR)+np.arange(len(x))) % N   # tails wrap around, so the loop is seamless
        np.add.at(L, idx, x*g*(1-pan)*.7); np.add.at(Rr, idx, x*g*(1+pan)*.7)
    hz = lambda m: 440*2**((m+key-69)/12)
    kick = E(sweep(.28, 165, 42, "sin", .35), .001, 13)
    snare = mix((0, E(noise(.22, 900, 7000), .001, 20)), (0, .6*E(sweep(.15, 230, 160), .001, 22)))
    hat = E(noise(.06, 6000, 14000), .001, 70); clap = mix(*[(i*.011, E(noise(.12, 900, 4000), .001, 32)) for i in range(3)])
    kick, snare, hat, clap = [x/abs(x).max() for x in (kick, snare, hat, clap)]
    K, S, H, C = drums
    for st in range(steps):
        b = st % 16; bar = st//16
        if K[b] == "x": add(st, kick, 0, .85)
        if S[b] == "x": add(st, snare, 0, .42)
        if H[b] in "xo": add(st, hat, .25, .16 if H[b] == "x" else .09)
        if C[b] == "x": add(st, clap, -.2, .25)
        if bar == len(chords)-1 and b in (12, 13, 14, 15): add(st, snare, 0, .16+.07*(b-12))
        ch = chords[bar]
        nb = bass[b]
        if nb != ".":
            m = ch[0]-24+{"r": 0, "o": 12, "f": 7}[nb]; d = six*1.7
            x = sweep(d, hz(m), hz(m), "saw")*.5+np.sin(2*np.pi*hz(m)*T(d)); add(st, fade(fft_band(x, 20, 900)*np.exp(-3*T(d))), 0, .5)
        if b in (2, 6, 10, 14):      # off-beat ukulele chop
            for i, q in enumerate(ch):
                d = .22; add(st, E(sweep(d, hz(q), hz(q), "tri"), .003, 15), -.35+.25*i, .13)
    for st, m, ln in melody:
        d = ln*six; t = T(d); f = hz(m); vib = 1+.006*np.sin(2*np.pi*5.5*t)*np.minimum(1, t/.2); ph = np.cumsum(f*vib)/SR
        if lead == "whistle": x = np.sin(2*np.pi*ph)+.12*np.sin(4*np.pi*ph)
        elif lead == "brass": x = sum(np.sin(2*np.pi*k*ph)/k for k in range(1, 7))*.7
        else: x = np.sin(2*np.pi*ph)*np.exp(-5*t)+.5*np.sin(2*np.pi*4*ph)*np.exp(-12*t)+.3*np.sin(6*np.pi*ph)*np.exp(-9*t)
        x = x*np.minimum(1, t/.012)*np.minimum(1, (d-t)/.03)
        add(st, x, .1, .3); add(st+3, x, -.4, .09)
    y = np.tanh(np.stack([L, Rr], 1)*1.1); save(name, y, .8)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f"{OUT}/{name}.wav", "-c:a", "libvorbis", "-q:a", "3", f"{OUT}/{name}.ogg"], check=True); os.remove(f"{OUT}/{name}.wav")

maj = lambda r: (r, r+4, r+7); mnr = lambda r: (r, r+3, r+7)
def tune(phrases):
    out = []
    for bar, ph in enumerate(phrases):
        st = 0
        for tok in ph.split():
            m, ln = tok.split(":"); ln = int(ln)
            if m != "-": out.append((bar*16+st, int(m), ln))
            st += ln
    return out
A = ["76:2 79:2 81:4 79:2 76:2 72:4", "74:2 77:2 81:4 77:2 74:2 71:4", "72:2 76:2 79:3 84:5 79:4", "77:2 76:2 74:2 71:2 72:6 -:2"]
B = ["81:3 81:1 79:2 77:2 81:4 84:4", "79:3 79:1 77:2 76:2 79:4 72:4", "77:2 77:2 76:2 74:2 81:4 77:4", "79:2 78:2 79:2 81:2 83:6 -:2"]
song("music_meadow", 138, [maj(60), maj(55), maj(60), maj(55)]*2+[maj(65), maj(60), mnr(62), maj(55)]*2, tune(A+A+B+B), "r..rf...o..rf.o.", .22, "whistle",
     ("x...x...x...x...", "....x.......x...", "x.xox.xox.xox.xo", "............x..."), 0)
A = ["69:3 72:3 76:2 75:4 72:4", "69:3 72:3 77:2 76:4 -:4", "69:2 71:2 72:2 74:2 76:4 80:4", "81:6 80:2 76:4 -:4"]
B = ["81:2 81:2 -:2 81:2 79:2 77:2 76:4", "77:2 77:2 -:2 77:2 76:2 74:2 72:4", "74:2 76:2 77:2 80:2 83:4 80:4", "76:3 77:3 76:2 74:2 72:2 71:4"]
song("music_volcano", 150, [mnr(57), maj(53), maj(52), mnr(57)]*2+[mnr(57), maj(53), mnr(62), maj(52)]*2, tune(A+A+B+B), "r.rrr.o.r.rrf.o.", 0, "brass",
     ("x..x..x.x..x..x.", "....x.......x..x", "xoxoxoxoxoxoxoxo", "....x.......x..."), 0)
A = ["76:2 83:2 81:2 83:2 88:4 83:4", "76:2 81:2 80:2 81:2 85:4 81:4", "73:2 80:2 78:2 80:2 85:4 80:4", "78:2 80:2 81:2 83:2 83:8"]
B = ["88:4 87:2 83:2 80:4 83:4", "85:4 83:2 81:2 78:4 81:4", "80:2 81:2 83:2 85:2 88:4 85:4", "87:4 85:4 83:8"]
song("music_ice", 144, [maj(64), maj(57), mnr(61), maj(59)]*4, tune(A+A+B+B), "r...r.o.r...f.o.", .1, "bell",
     ("x.......x.x.....", "....x.......x...", "x.x.x.xox.x.x.xo", "....x.......x..."), 0)
A = ["69:2 -:1 72:1 76:4 75:2 76:2 -:4", "77:2 -:1 76:1 74:4 71:4 -:4", "72:2 -:1 76:1 81:4 80:2 81:2 -:4", "83:3 81:3 80:2 76:4 -:4"]
B = ["84:2 83:2 81:2 79:2 77:4 81:4", "83:2 81:2 79:2 77:2 76:4 79:4", "81:2 79:2 77:2 76:2 74:4 77:4", "76:2 77:2 80:2 83:2 88:4 -:4"]
song("music_carnival", 126, [mnr(57), mnr(62), mnr(57), maj(52)]*2+[maj(53), maj(60), mnr(62), maj(52)]*2, tune(A+A+B+B), "r...f...r...f.o.", .3, "brass",
     ("x...x...x...x...", "....x.......x...", "..x...x...x...x.", "....x.......x.x."), 0)
A = ["72:3 76:3 79:2 84:4 79:4", "81:3 79:3 76:2 79:8", "77:3 76:3 74:2 77:4 81:4", "79:2 77:2 76:2 74:2 72:8"]
song("music_menu", 112, [maj(60), mnr(57), mnr(62), maj(55)]*2, tune(A+[x for x in A]), "r...f..rr...f...", .28, "whistle",
     ("x.......x..x....", "....x.......x...", "x.xox.xox.xox.xo", "................"), 0)
