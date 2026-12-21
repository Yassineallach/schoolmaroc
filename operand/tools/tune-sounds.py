#!/usr/bin/env python3
"""Rebuilds OPERAND's sound effects so each one matches the measured character of the
reference sound in the same role: length, decay, brightness, noisiness and pitch.

Nothing is copied: tools/sound-targets.json holds only those five numbers per reference
sound (measured once from the reference files, which stay outside the repo). Every sound
here is synthesized from scratch with OPERAND's own voices (struck partials, filtered noise,
crackles), and a small search tunes each voice's decay, tilt, filter and noise mix until its
measured numbers land close to the target's.

Usage (from operand/): python3 tools/tune-sounds.py [names]   (needs numpy; ffmpeg for the loops)
Run after tools/make-sounds.py: it overwrites the effects listed in RECIPES below.
"""
import json
import os
import subprocess
import sys
import wave

import numpy as np

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "godot", "sounds")
TARGETS = json.load(open(os.path.join(HERE, "sound-targets.json")))


# ── Measuring (the same numbers the targets were measured with) ───────────────

def features(x):
    a = np.abs(x)
    w = int(0.005 * SR)
    envl = np.convolve(a, np.ones(w) / w, "same")
    ep = envl.max() + 1e-9
    on = int(np.argmax(envl > ep * 0.1))
    pki = int(np.argmax(envl))
    above = np.where(envl > ep * 0.01)[0]
    end = above[-1] if len(above) else len(x)
    after = np.where(envl[pki:] < ep * 0.1)[0]
    dec = after[0] / SR if len(after) else (len(x) - pki) / SR
    seg = x[on:end] if end > on else x
    sp = np.abs(np.fft.rfft(seg * np.hanning(len(seg)))) + 1e-12
    f = np.fft.rfftfreq(len(seg), 1 / SR)
    cen = (sp * f).sum() / sp.sum()
    flat = np.exp(np.mean(np.log(sp[1:]))) / np.mean(sp[1:])
    return {"dur": (end - on) / SR, "decay": dec, "cent": cen, "flat": float(flat)}


def error(got, want):
    e = 0.0
    for k in ("dur", "decay", "cent"):
        e += np.log(max(got[k], 1e-3) / max(want[k], 1e-3)) ** 2
    return e + (4 * (got["flat"] - want["flat"])) ** 2


# ── Voices ───────────────────────────────────────────────────────────────────

def lowpass(x, cutoff):
    pad = min(len(x), SR // 4)
    y = np.concatenate([x, np.zeros(pad)])
    f = np.fft.rfftfreq(len(y), 1 / SR)
    spec = np.fft.rfft(y) / np.sqrt(1 + (f / max(cutoff, 20)) ** 4)
    return np.fft.irfft(spec, len(y))[:len(x)]


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def steep(x, lo, hi, order=10):
    """Band filter with sharp edges: bright without spilling hiss above `hi`."""
    y = np.concatenate([x, np.zeros(min(len(x), SR // 8))])
    f = np.fft.rfftfreq(len(y), 1 / SR) + 1e-6
    g = 1 / np.sqrt((1 + (f / hi) ** (2 * order)) * (1 + (lo / f) ** 4))
    return np.fft.irfft(np.fft.rfft(y) * g, len(y))[:len(x)]


def struck(f0, ratios, tilt, tau, length, attack=0.002, rng=None, jitter=0.0):
    """Struck partials: f0 × each ratio, amplitude 1/k^tilt, each decaying (higher ones
    faster). A little random detune per partial keeps repeats from sounding identical."""
    n = int(length * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for i, r in enumerate(ratios):
        d = 1 + (rng.uniform(-jitter, jitter) if rng is not None and jitter else 0)
        x += np.sin(2 * np.pi * f0 * r * d * t + i) * (1 / (i + 1) ** tilt) * np.exp(-t / (tau / (1 + 0.35 * i)))
    a = max(1, int(attack * SR))
    x[:a] *= np.linspace(0, 1, a)
    return x


def hiss(n, tau, lo, hi, rng):
    t = np.arange(n) / SR
    z = rng.uniform(-1, 1, n)
    z = lowpass(highpass(z, lo), hi)
    return z * np.exp(-t / tau)


def voice(p, rng):
    """One struck tone plus a noise transient. p: f0, ratios, tilt, tau, length, mix (noise
    share), lo/hi (noise band), cut (overall lowpass), ntau (noise decay), attack."""
    x = struck(p["f0"], p["ratios"], p["tilt"], p["tau"], p["length"], p.get("attack", 0.002), rng, p.get("jitter", 0.0))
    x /= np.max(np.abs(x)) + 1e-9
    if p["mix"] > 0:
        z = hiss(len(x), p.get("ntau", p["tau"]), p.get("lo", 500), p.get("hi", 8000), rng)
        z /= np.max(np.abs(z)) + 1e-9
        x = x * (1 - p["mix"]) + z * p["mix"]
    if p.get("cut"):
        x = lowpass(x, p["cut"])
    return fade_tail(x)


def tailed(p, rng):
    """A quick hit with a faint, slower tail under it: drops fast, then lingers."""
    hit = voice(p, rng)
    n = len(hit)
    t = np.arange(n) / SR
    ring = struck(p["f0"], p["ratios"], p["tilt"], 1e3, (n + 0.5) / SR, p.get("attack", 0.002), rng)
    ring = ring / (np.max(np.abs(ring)) + 1e-9) * p["tail"] * np.exp(-t / p["tail_tau"])
    x = hit / (np.max(np.abs(hit)) + 1e-9) + (lowpass(ring, p["cut"]) if p.get("cut") else ring)
    return fade_tail(x)


def crackles(p, rng):
    """Many tiny noise pops with uneven strength (paper, a card dragged, spilled chips), in one
    sharply bounded band."""
    n = int(p["length"] * SR)
    buf = np.zeros(n)
    times = np.sort(rng.uniform(0, max(0.005, p["length"] - 4 * p["tau"]), int(p["count"])))
    times[0] = 0.0
    for t0 in times:
        a = int(t0 * SR)
        m = min(n - a, int(p["tau"] * 7 * SR))
        if m > 8:
            pop = rng.uniform(-1, 1, m) * np.exp(-np.arange(m) / SR / p["tau"])
            buf[a:a + m] += pop * rng.uniform(0.15, 1.0) ** p["uneven"]
    buf *= np.exp(-np.arange(n) / SR / p["fall"])
    return fade_tail(steep(buf, p["lo"], p["hi"]))


def swell(p, rng):
    """A rush of air with a tone in it: a falling sine glide plus soft band noise, rising over
    `attack` and dying away over `tau` (whooshes, long sweeps)."""
    n = int(p["length"] * SR)
    t = np.arange(n) / SR
    f = p["f0"] * (1.25 - 0.45 * t / max(t[-1], 1e-3))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(ph * k + k) / k ** p["tilt"] for k in (1, 2, 3))
    a = max(1, int(p["attack"] * SR))
    e = np.minimum(1.0, np.arange(n) / a) * np.exp(-np.maximum(0, t - p["attack"]) / p["tau"])
    x = x / (np.max(np.abs(x)) + 1e-9) * e
    if p["mix"] > 0:
        z = rng.uniform(-1, 1, n)
        z = lowpass(highpass(z, p.get("lo", 300)), p.get("hi", 3000)) * e
        x = x * (1 - p["mix"]) + z / (np.max(np.abs(z)) + 1e-9) * p["mix"]
    if p.get("cut"):
        x = lowpass(x, p["cut"])
    return fade_tail(x)


def fade_tail(x, ms=6):
    k = min(len(x), int(ms / 1000 * SR))
    x[-k:] *= np.linspace(1, 0, k)
    return x


def events(times, make, length):
    """Several voices at given onsets (seconds), mixed into one buffer."""
    buf = np.zeros(int(length * SR))
    for i, t0 in enumerate(times):
        v = make(i)
        a = int(t0 * SR)
        if a >= len(buf):
            continue
        b = min(len(buf), a + len(v))
        buf[a:b] += v[:b - a]
    return fade_tail(buf)


# ── Fitting ──────────────────────────────────────────────────────────────────

def fit(build, params, keys, want, rounds=7, seed=1):
    """Coordinate search over the named params (multiplying by steps), keeping what lowers
    the error against the wanted numbers. build(params, rng) -> signal."""
    best = dict(params)
    def score(p):
        return error(features(build(p, np.random.default_rng(seed))), want)
    best_e = score(best)
    for r in range(rounds):
        step = 1.6 / (1 + r * 0.45)
        for k in keys:
            for m in (step, 1 / step):
                trial = dict(best)
                if k == "mix":
                    trial[k] = float(np.clip(best[k] * m if best[k] > 0.01 else 0.05 * m, 0.0, 0.95))
                else:
                    trial[k] = best[k] * m
                e = score(trial)
                if e < best_e:
                    best, best_e = trial, e
    return best, best_e


# ── Writing ──────────────────────────────────────────────────────────────────

def write_wav(name, x, peak):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())


def read_ogg(name):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(OUT, name + ".ogg"), "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(float).reshape(-1, 2)


def write_ogg(name, st, peak=0.5):
    st = st / (np.max(np.abs(st)) + 1e-9) * peak
    tmp = os.path.join(OUT, "_tmp_" + name + ".wav")
    with wave.open(tmp, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(st, -1, 1) * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(tmp)


# ── Recipes: our sound name, the reference role it matches, and its voice ─────
# Ratios are OPERAND's own timbre choices per material: wood, paper, metal, glass, skin.
WOOD = (1, 2.31, 4.12)
METAL = (1, 2.76, 5.4, 8.93)
GLASS = (1, 2.42, 4.63, 7.11, 9.8)
HARM = (1, 2, 3, 4, 5)
SKIN = (1, 1.59, 2.14, 2.65)


def single(f0_ratio=1.0, ratios=WOOD, tilt=1.0, mix=0.2, lo=800, hi=9000, cut=None, length_k=1.2, jitter=0.01, attack=0.002):
    def make(target):
        f0 = max(60, target["pitch"] * f0_ratio)
        p = {"f0": f0, "ratios": ratios, "tilt": tilt, "tau": max(0.01, target["decay"] / 2.3),
             "length": max(0.03, target["dur"] * length_k), "mix": mix, "lo": lo, "hi": hi,
             "ntau": max(0.005, target["decay"] / 3), "cut": cut or max(800, target["cent"] * 2.2),
             "jitter": jitter, "attack": attack}
        return p, voice, ["tau", "tilt", "mix", "cut", "length", "f0"]
    return make


def click(tail=0.05, **kw):
    base = single(**kw)
    def make(target):
        p, _, keys = base(target)
        p["tail"], p["tail_tau"] = tail, target["dur"] / 2.0
        return p, tailed, keys + ["tail", "tail_tau"]
    return make


def rustle(count, uneven=2.0):
    def make(target):
        p = {"count": count, "uneven": uneven, "tau": max(0.004, target["decay"] / 3), "length": target["dur"],
             "lo": 500.0, "hi": target["cent"] * 1.8, "fall": target["dur"]}
        return p, crackles, ["tau", "hi", "lo", "uneven", "length", "fall"]
    return make


def rush(f0_ratio=1.0, tilt=1.5, mix=0.1, lo=300, hi=3000):
    def make(target):
        p = {"f0": max(60, target["pitch"] * f0_ratio), "tilt": tilt, "mix": mix, "lo": lo, "hi": hi,
             "attack": max(0.02, target["dur"] * 0.3), "tau": max(0.02, target["dur"] * 0.25),
             "length": target["dur"] * 1.1, "cut": max(800, target["cent"] * 2.5)}
        return p, swell, ["attack", "tau", "length", "tilt", "mix", "cut", "f0"]
    return make


def multi(count, spread, **kw):
    """`count` voices spread over `spread` of the sound's length (a fan, a handful of chips,
    a crackle run), each a slightly different take."""
    base = single(**kw)
    def make(target):
        p, _, keys = base(target)
        p["count"], p["spread"] = count, spread
        p["length"] = target["dur"] * 1.05
        p["ev_len"] = max(0.03, min(target["dur"], target["decay"] * 4 + 0.05))
        def build(q, rng):
            span = q["length"] * min(q["spread"], 0.95)
            times = np.sort(rng.uniform(0, span, q["count"]))
            times[0] = 0.0
            def one(i):
                v = dict(q, length=q["ev_len"], f0=q["f0"] * rng.uniform(0.92, 1.08))
                return voice(v, rng) * rng.uniform(0.55, 1.0)
            return events(times, one, q["length"] + q["ev_len"])
        return p, build, ["tau", "tilt", "mix", "cut", "spread", "f0", "ev_len"]
    return make


RECIPES = {
    # UI taps and cards
    "sfx_button1": ("button", single(ratios=WOOD, mix=0.08, jitter=0.0)),
    "sfx_button2": ("button", single(f0_ratio=1.06, ratios=WOOD, mix=0.08)),
    "sfx_button3": ("button", single(f0_ratio=0.94, ratios=WOOD, mix=0.08)),
    "sfx_cancel": ("cancel", single(ratios=HARM, tilt=1.4, mix=0.03)),
    "sfx_card1": ("card1", click(ratios=WOOD, mix=0.18, lo=1500)),
    "sfx_card2": ("card1", click(f0_ratio=1.1, ratios=WOOD, mix=0.18, lo=1500)),
    "sfx_card3": ("card3", multi(3, 0.5, ratios=WOOD, mix=0.2, lo=2000)),
    "sfx_paper1": ("paper1", single(ratios=WOOD, mix=0.03, lo=1000)),
    "sfx_fan1": ("cardFan2", multi(9, 0.85, ratios=WOOD, mix=0.3, lo=3000)),
    "sfx_fan2": ("cardFan2", multi(8, 0.8, f0_ratio=1.08, ratios=WOOD, mix=0.3, lo=3000)),
    "sfx_slide1": ("cardSlide1", single(ratios=WOOD, mix=0.1, lo=1200)),
    "sfx_slide2": ("cardSlide2", rustle(14)),
    "sfx_slide3": ("cardSlide2", multi(3, 0.6, f0_ratio=0.9, ratios=WOOD, mix=0.25, lo=2500)),
    "sfx_select": ("highlight1", rush(tilt=1.2, mix=0.02)),
    # chips and money
    "sfx_chip1": ("chips1", multi(2, 0.4, ratios=METAL, mix=0.3, lo=4000, hi=14000)),
    "sfx_chip2": ("chips2", multi(4, 0.6, f0_ratio=1.8, ratios=METAL, tilt=0.3, mix=0.3, lo=4000, hi=14000)),
    "sfx_coin1": ("coin1", single(ratios=METAL, tilt=0.8, mix=0.18, lo=5000, hi=16000)),
    "sfx_coin2": ("coin2", click(ratios=METAL, tilt=0.8, mix=0.17, lo=5000, hi=16000)),
    "sfx_coin3": ("coin3", single(ratios=METAL, tilt=0.8, mix=0.22, lo=5000, hi=16000)),
    "sfx_coin4": ("coin4", single(ratios=METAL, tilt=0.8, mix=0.25, lo=5000, hi=16000)),
    "sfx_coins1": ("coin5", multi(4, 0.5, ratios=METAL, tilt=0.8, mix=0.2, lo=5000, hi=16000)),
    "sfx_coins2": ("coin6", multi(7, 0.6, ratios=METAL, tilt=0.8, mix=0.25, lo=5000, hi=16000)),
    "sfx_gold": ("gold_seal", click(ratios=METAL, tilt=1.1, mix=0.12)),
    # paper crumples
    "sfx_crumple1": ("crumpleLong1", rustle(140)),
    "sfx_crumple2": ("crumpleLong2", rustle(150)),
    # scoring hits and finishes
    "sfx_mult1": ("multhit1", single(ratios=METAL, tilt=0.7, mix=0.03)),
    "sfx_mult2": ("multhit2", single(f0_ratio=1.0, ratios=METAL, tilt=0.7, mix=0.1)),
    "sfx_etched": ("foil1", single(ratios=HARM, tilt=1.0, mix=0.0)),
    "sfx_prismatic": ("holo1", click(ratios=HARM, tilt=1.2, mix=0.0)),
    "sfx_fractal": ("polychrome1", multi(6, 0.5, ratios=GLASS, tilt=1.0, mix=0.01)),
    "sfx_sparkle": ("generic1", click(ratios=GLASS, tilt=1.0, mix=0.1)),
    "sfx_slice": ("slice1", single(ratios=METAL, tilt=0.6, mix=0.1, lo=5000, hi=16000)),
    "sfx_timpani": ("timpani", single(ratios=SKIN, tilt=1.0, mix=0.02)),
    "sfx_gong": ("gong", single(ratios=METAL, tilt=1.2, mix=0.0)),
    "sfx_burst": ("explosion1", multi(5, 0.3, ratios=SKIN, tilt=0.9, mix=0.05, lo=200, hi=6000)),
    # glass
    "sfx_shatter1": ("glass1", multi(5, 0.4, ratios=GLASS, mix=0.2, lo=4000, hi=16000)),
    "sfx_shatter2": ("glass2", multi(6, 0.45, ratios=GLASS, mix=0.3, lo=4000, hi=16000)),
    "sfx_shatter3": ("glass3", multi(5, 0.4, f0_ratio=0.95, ratios=GLASS, mix=0.22, lo=4000, hi=16000)),
    "sfx_shatter4": ("glass4", multi(5, 0.4, ratios=GLASS, mix=0.22, lo=4000, hi=16000)),
    "sfx_shatter5": ("glass5", multi(6, 0.45, ratios=GLASS, mix=0.25, lo=4000, hi=16000)),
    "sfx_shatter6": ("glass6", multi(5, 0.4, f0_ratio=1.05, ratios=GLASS, mix=0.22, lo=4000, hi=16000)),
    # items
    "sfx_tool1": ("tarot1", click(ratios=HARM, tilt=1.1, mix=0.0)),
    "sfx_tool2": ("tarot2", single(ratios=HARM, tilt=1.3, mix=0.0)),
    "sfx_dissolve1": ("magic_crumple", multi(40, 0.85, ratios=GLASS, tilt=1.2, mix=0.01)),
    "sfx_dissolve2": ("magic_crumple2", multi(14, 0.6, ratios=GLASS, tilt=1.4, mix=0.0)),
    "sfx_dissolve3": ("magic_crumple3", multi(10, 0.5, ratios=GLASS, tilt=1.4, mix=0.0)),
    # movement
    "sfx_whoosh1": ("whoosh", rush()),
    "sfx_whoosh2": ("whoosh1", rush(tilt=1.8)),
    "sfx_whoosh3": ("whoosh2", rush(f0_ratio=1.05, tilt=1.8)),
    "sfx_whoosh_long": ("whoosh_long", rush(tilt=1.6)),
    # round end
    "sfx_win": ("win", multi(5, 0.35, ratios=HARM, tilt=1.4, mix=0.0)),
    "sfx_intro": ("introPad1", single(ratios=HARM, tilt=1.6, mix=0.0, attack=0.4)),
}
for i in range(1, 12):
    RECIPES["sfx_voice%d" % i] = ("voice%d" % i, (click if i == 7 else single)(ratios=HARM, tilt=1.1, mix=0.0, jitter=0.0, attack=0.01))


def tune_loops():
    """The fire and organ loops: darkened (or brightened) with a gentle filter until their
    brightness matches the reference loops; length and seamlessness are untouched."""
    report = []
    for ours, ref in (("ambient_fire1", "ambientFire1"), ("ambient_fire2", "ambientFire2"),
                      ("ambient_fire3", "ambientFire3"), ("ambient_organ", "ambientOrgan1")):
        st = read_ogg(ours)
        want = TARGETS[ref]["cent"]
        mono = st.mean(axis=1)[: SR * 6]
        lo, hi = 150.0, 16000.0
        for _ in range(14):
            mid = (lo * hi) ** 0.5
            c = features(lowpass(mono, mid))["cent"]
            if c > want:
                hi = mid
            else:
                lo = mid
        cut = (lo * hi) ** 0.5
        if features(mono)["cent"] < want:      # darker than the target: brighten with a high shelf
            g_lo, g_hi = 0.0, 8.0
            for _ in range(14):
                g = (g_lo + g_hi) / 2
                if features(mono + g * highpass(mono, 1500))["cent"] < want:
                    g_lo = g
                else:
                    g_hi = g
            out = st + g_lo * np.stack([highpass(st[:, 0], 1500), highpass(st[:, 1], 1500)], axis=1)
        else:
            out = np.stack([lowpass(st[:, 0], cut), lowpass(st[:, 1], cut)], axis=1)
        write_ogg(ours, out)
        report.append((ours, ref, int(features(out.mean(axis=1)[: SR * 6])["cent"]), want))
    return report


def misses(g, w):
    """Which measurements are outside tolerance (0.6-1.6x, brightness 0.65-1.5x, noise 0.12)."""
    out = [k for k, lo, hi in (("dur", 0.6, 1.6), ("decay", 0.6, 1.6), ("cent", 0.65, 1.5))
           if not lo <= g[k] / max(w[k], 1e-3) <= hi]
    return out + (["flat"] if abs(g["flat"] - w["flat"]) > 0.12 else [])


def main():
    """With names given, rebuilds only those effects and leaves the loops alone."""
    only = sys.argv[1:]
    rows = []
    for name, (ref, recipe) in RECIPES.items():
        if only and name not in only:
            continue
        want = TARGETS[ref]
        params, build, keys = recipe(want)
        seed = sum(map(ord, name))
        best, e = fit(build, params, keys, want, seed=seed)
        x = build(best, np.random.default_rng(seed))
        write_wav(name, x, 0.8)
        got = features(x)
        rows.append((name, ref, got, want, e))
    print("%-16s %-14s %-14s %-12s %-14s %-11s" % ("ours", "matches", "length s", "decay s", "brightness Hz", "noisiness"))
    off = [(name, misses(g, w)) for name, ref, g, w, e in rows if misses(g, w)]
    for name, ref, g, w, e in rows:
        print("%-16s %-14s %5.2f / %5.2f  %4.2f / %4.2f  %5d / %5d  %.2f / %.2f" % (name, ref, g["dur"], w["dur"], g["decay"], w["decay"], g["cent"], w["cent"], g["flat"], w["flat"]))
    print("outside tolerance: %d of %d %s" % (len(off), len(rows), off or ""))
    if only:
        return
    for ours, ref, c, w in tune_loops():
        print("%-16s %-14s brightness %5d / %5d" % (ours, ref, c, w))


if __name__ == "__main__":
    main()
