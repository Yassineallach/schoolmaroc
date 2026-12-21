#!/usr/bin/env python3
"""Synthesizes every OPERAND sound from scratch (no samples, no third-party audio).

Usage: python3 tools/make-sounds.py   (from operand/; needs numpy and ffmpeg with libvorbis)

Writes godot/sounds/:
  sfx_*.wav     short effects, 16-bit mono 44.1 kHz
  music_*.ogg   five music tracks (round, shop, boss, pack, orbit pack; 80 s, stereo) with the same tempo, chords and length, so the game can play
                them all at once and crossfade between them without losing the beat
  ambient_*.ogg a looping background layer
Output is deterministic (fixed random seed), so re-running gives the same files.
"""
import os
import subprocess
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "sounds")
rng = np.random.default_rng(20261204)


# ── Building blocks ───────────────────────────────────────────────────────────

def t_axis(dur):
    return np.arange(int(dur * SR)) / SR


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def env(n, a=0.005, d=0.1, s=0.0, r=0.05, dur=None):
    """Attack-decay-sustain-release envelope over n samples (times in seconds)."""
    out = np.zeros(n)
    a_n, d_n, r_n = int(a * SR), int(d * SR), min(int(r * SR), n // 2)
    hold = n - r_n if dur is None else min(n - r_n, int(dur * SR))
    i = 0
    if a_n:
        k = min(a_n, n)
        out[:k] = np.linspace(0, 1, a_n)[:k]
        i = k
    if d_n and i < hold:
        k = min(d_n, hold - i)
        out[i:i + k] = 1 + (s - 1) * (1 - np.exp(-5 * np.arange(k) / d_n))
        i += k
    if i < hold:
        out[i:hold] = out[i - 1] if i else s
    if hold < n:
        start = out[hold - 1] if hold else 0
        out[hold:] = start * np.exp(-6 * np.arange(n - hold) / max(r_n, 1))
    return out


def lowpass(x, cutoff, circular=False):
    """Smooth two-pole style lowpass in the frequency domain (circular for seamless loops)."""
    pad = 0 if circular else min(len(x), SR // 2)
    y = np.concatenate([x, np.zeros(pad)])
    f = np.fft.rfftfreq(len(y), 1 / SR)
    spec = np.fft.rfft(y) / np.sqrt(1 + (f / cutoff) ** 4)
    return np.fft.irfft(spec, len(y))[:len(x)]


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def osc(kind, freq, t, detune=0.0):
    ph = 2 * np.pi * freq * (1 + detune) * t
    if kind == "sine":
        return np.sin(ph)
    if kind == "tri":
        return 2 / np.pi * np.arcsin(np.sin(ph))
    if kind == "saw":  # band-limited: sum of harmonics below Nyquist
        out = np.zeros_like(t)
        k = 1
        while freq * k < SR / 2.2 and k < 40:
            out += np.sin(ph * k) / k
            k += 1
        return out * 0.6
    if kind == "square":
        out = np.zeros_like(t)
        k = 1
        while freq * k < SR / 2.2 and k < 40:
            out += np.sin(ph * k) / k
            k += 2
        return out * 0.8
    raise ValueError(kind)


def noise(n):
    return rng.uniform(-1, 1, n)


SEAM = int(0.25 * SR)


def fold_loop(x, n):
    """x holds n + SEAM samples of a sound that keeps going; the overflow past n is crossfaded
    into the start, so sample n-1 runs straight on into sample 0 (no click at the seam)."""
    y = x[:n].copy()
    r = np.linspace(0, 1, SEAM)
    y[:SEAM] = y[:SEAM] * r + x[n:n + SEAM] * (1 - r)
    return y


def place(buf, sig, at, loop=True):
    """Adds sig into buf at sample `at`; with loop, a tail past the end wraps to the start."""
    at = int(at)
    n = len(buf)
    end = at + len(sig)
    if end <= n:
        buf[at:end] += sig
    elif loop:
        k = n - at
        buf[at:] += sig[:k]
        rest = sig[k:]
        while len(rest):
            m = min(len(rest), n)
            buf[:m] += rest[:m]
            rest = rest[m:]
    else:
        buf[at:] += sig[:n - at]


def norm(x, peak):
    m = np.max(np.abs(x))
    return x if m == 0 else x * (peak / m)


def write_wav(name, x, peak=0.8, loop=False):
    """Mono (n,) or stereo (n, 2) 16-bit wav."""
    x = norm(x, peak)
    if not loop:  # a loop must not dip to silence at its seam
        fade = min(len(x), int(0.004 * SR))
        ramp = np.linspace(1, 0, fade)
        x[-fade:] *= ramp if x.ndim == 1 else ramp[:, None]
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1 if x.ndim == 1 else 2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
    return path


def write_ogg(name, x, peak, loop=True):
    x = norm(x, peak)
    tmp = write_wav("_tmp_" + name, x, peak, loop)
    path = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "4", path], check=True)
    os.remove(tmp)


# ── Sound effects ─────────────────────────────────────────────────────────────

def tone(freq, dur, kind="sine", a=0.002, d=0.08, s=0.0, r=0.04, harm=()):
    t = t_axis(dur)
    x = osc(kind, freq, t)
    for k, g in harm:
        x = x + g * osc("sine", freq * k, t)
    return x * env(len(t), a, d, s, r)


def sweep(f0, f1, dur, kind="sine"):
    t = t_axis(dur)
    f = f0 * (f1 / f0) ** (t / dur)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) if kind == "sine" else 2 / np.pi * np.arcsin(np.sin(ph))


def seq(parts):
    """parts: [(start_s, signal)] mixed into one buffer."""
    n = max(int(s * SR) + len(x) for s, x in parts)
    buf = np.zeros(n)
    for s, x in parts:
        place(buf, x, s * SR, loop=False)
    return buf


def bell(freq, dur=0.5):
    # Inharmonic partials give a small glass-bell tone.
    return tone(freq, dur, d=dur * 0.6, r=dur * 0.3, harm=((2.76, 0.35), (5.4, 0.12)))


def make_sfx():
    # UI tap: a short rounded tick
    write_wav("sfx_click", lowpass(tone(1100, 0.05, "tri", d=0.02, r=0.02) + 0.3 * noise(int(0.05 * SR)) * env(int(0.05 * SR), 0.0005, 0.008), 5000), 0.55)
    # Placing a digit: a soft wooden knock (pitch set per digit in game)
    knock = tone(520, 0.12, "sine", d=0.05, r=0.05, harm=((2.02, 0.4), (3.1, 0.15)))
    knock += 0.25 * lowpass(noise(len(knock)), 2500) * env(len(knock), 0.0005, 0.01)
    write_wav("sfx_tile", knock, 0.7)
    # Erasing: the knock falling in pitch
    write_wav("sfx_erase", sweep(700, 330, 0.11, "tri") * env(int(0.11 * SR), 0.002, 0.06, r=0.04), 0.5)
    # Selecting a cell or line
    write_wav("sfx_select", tone(880, 0.07, "sine", d=0.04, r=0.02, harm=((2, 0.2),)), 0.45)
    # Card / Relic tap: a papery flick
    flick = highpass(noise(int(0.09 * SR)), 1800) * env(int(0.09 * SR), 0.002, 0.03, r=0.04)
    # (sfx_card1-3 replaced this in make_variants; the noise is still drawn so every later
    # sound keeps its random numbers.)
    # (Chips and money: sfx_chip1-2 and sfx_coin1-2 in make_chip_coin_variants.)
    # (Mult: sfx_mult1-2 in make_effect_sounds.)
    # ×Mult: a struck chord with a rising tail
    xm = seq([(0, lowpass(tone(hz(57), 0.6, "saw", d=0.3, r=0.2), 3000)),
              (0, tone(hz(64), 0.6, "tri", d=0.3, r=0.2)),
              (0, tone(hz(69), 0.6, "tri", d=0.3, r=0.2)),
              (0.02, 0.4 * sweep(400, 1600, 0.4) * env(int(0.4 * SR), 0.01, 0.3))])
    write_wav("sfx_xmult", xm, 0.8)
    # A line's total lands: low thump plus a shimmer chord
    thump = sweep(160, 50, 0.3) * env(int(0.3 * SR), 0.001, 0.15, r=0.1)
    shim = sum(tone(hz(n), 0.8, "tri", a=0.01, d=0.5, r=0.3) for n in (72, 76, 79, 84)) * 0.3
    write_wav("sfx_score", seq([(0, thump), (0.01, shim)]), 0.8)
    # Round won: rising arpeggio
    write_wav("sfx_win", seq([(i * 0.08, bell(hz(n), 0.5)) for i, n in enumerate((69, 73, 76, 81, 85))]), 0.7)
    # Run won: longer fanfare
    fan = [(i * 0.11, tone(hz(n), 0.7, "tri", d=0.4, r=0.3, harm=((2, 0.3),))) for i, n in enumerate((60, 64, 67, 72, 76, 79))]
    fan.append((0.7, sum(tone(hz(n), 1.4, "saw", a=0.02, d=1.0, s=0.3, r=0.4) for n in (60, 64, 67, 72)) * 0.25))
    write_wav("sfx_victory", lowpass(seq(fan), 4000), 0.8)
    # Run lost: slow falling minor line
    write_wav("sfx_lose", lowpass(seq([(i * 0.22, tone(hz(n), 0.6, "saw", a=0.01, d=0.4, r=0.2)) for i, n in enumerate((64, 63, 60, 56))]), 1800), 0.7)
    # Buying: coin plus a soft thud
    write_wav("sfx_buy", seq([(0, sweep(200, 70, 0.15) * env(int(0.15 * SR), 0.001, 0.08)), (0.03, bell(2349, 0.3))]), 0.65)
    # Reroll: a quick noise riffle
    rif = np.concatenate([highpass(noise(int(0.025 * SR)), 2500) * env(int(0.025 * SR), 0.001, 0.01) * (0.6 + 0.4 * (i % 2)) for i in range(8)])
    write_wav("sfx_reroll", rif, 0.5)
    # Rewrite: a pencil scribble
    n = int(0.3 * SR)
    scrib = lowpass(highpass(noise(n), 1500), 6000) * (0.6 + 0.4 * np.sin(2 * np.pi * 14 * t_axis(0.3))) * env(n, 0.01, 0.2, 0.5, 0.06)
    write_wav("sfx_rewrite", scrib, 0.5)
    # Not allowed: a short low double buzz
    write_wav("sfx_error", lowpass(seq([(0, tone(150, 0.09, "square", d=0.05, s=0.6, r=0.02)), (0.11, tone(140, 0.12, "square", d=0.06, s=0.6, r=0.03))]), 1200), 0.28)
    # Panel moving in
    n = int(0.35 * SR)
    wh = lowpass(noise(n), 900 + 2500 * np.sin(np.pi * np.arange(n) / n).mean()) * env(n, 0.12, 0.15, r=0.1)
    write_wav("sfx_whoosh", wh, 0.4)
    # Boss Challenge begins: deep hit with a dissonant ring
    boss = seq([(0, sweep(90, 35, 0.9) * env(int(0.9 * SR), 0.002, 0.6, r=0.3)),
                (0, lowpass(tone(hz(45), 1.2, "saw", a=0.01, d=0.9, r=0.3) + tone(hz(51), 1.2, "saw", a=0.01, d=0.9, r=0.3), 900))])
    write_wav("sfx_boss", boss, 0.85)
    # A powerful hand: a sparkle run
    write_wav("sfx_sparkle", seq([(i * 0.035, bell(hz(84 + k), 0.25) * (1 - i / 14)) for i, k in enumerate((0, 4, 7, 12, 7, 12, 16, 19, 16, 19, 24, 19, 24, 28))]), 0.55)
    # Soft muted thud: a cash-out row landing, a refused tap
    n = int(0.14 * SR)
    thud = sweep(220, 110, 0.14) * env(n, 0.001, 0.05, r=0.05) + 0.3 * lowpass(noise(n), 700) * env(n, 0.001, 0.02)
    write_wav("sfx_cancel", thud, 0.6)
    # Kettle-drum hit: a new Ante or round count
    n = int(0.9 * SR)
    tim = sum(g * sweep(f * 1.04, f, 0.9) for f, g in ((98, 1.0), (98 * 1.5, 0.5), (98 * 1.98, 0.25))) * env(n, 0.002, 0.5, r=0.3)
    tim += 0.3 * lowpass(noise(n), 400) * env(n, 0.001, 0.05)
    write_wav("sfx_timpani", tim, 0.75)
    make_voices()


# Vowel formants (Hz, first two) for the mascot's babble.
VOWELS = {"a": (800, 1200), "e": (500, 1900), "i": (320, 2300), "o": (500, 900), "u": (350, 800)}


def syllable(f0, vowel_a, vowel_b, dur=0.11, bend=-0.12):
    """A sung syllable: a pulse-like tone whose harmonics are shaped by two formants that glide
    from one vowel to another, with a small pitch drop (a 'speaking' inflection)."""
    t = t_axis(dur)
    f = f0 * (1.0 + bend * t / dur)
    ph = 2 * np.pi * np.cumsum(f) / SR
    (a1, a2), (b1, b2) = VOWELS[vowel_a], VOWELS[vowel_b]
    g = np.clip(t / dur * 1.6 - 0.3, 0, 1)
    f1, f2 = a1 + (b1 - a1) * g, a2 + (b2 - a2) * g
    x = np.zeros(len(t))
    for k in range(1, 30):
        fk = f * k
        w = np.exp(-((fk - f1) / 160) ** 2) + 0.6 * np.exp(-((fk - f2) / 220) ** 2) + 0.05 / k
        x += w * np.sin(k * ph)
    return x * env(len(t), 0.008, dur * 0.5, s=0.5, r=0.04, dur=dur * 0.6)


def make_voices():
    # The mascot's babble: eleven short syllables, no words. The game plays them in a random
    # order at a random pitch, so a line of speech never repeats exactly.
    # A small, bright voice (around 410–480 Hz); most syllables fall a little, a few lift.
    combos = [(460, "a", "e", -0.12), (475, "o", "i", -0.1), (420, "u", "a", 0.25), (440, "e", "o", -0.4),
              (455, "i", "a", 0.15), (410, "a", "u", -0.15), (480, "o", "e", -0.5), (430, "e", "i", 0.6),
              (445, "u", "o", -0.12), (465, "a", "i", 0.3), (450, "i", "u", -0.08)]
    for i, (f0, va, vb, bend) in enumerate(combos):
        write_wav("sfx_voice%d" % (i + 1), lowpass(syllable(f0, va, vb, 0.15, bend), 5000), 0.6)


# ── Music ─────────────────────────────────────────────────────────────────────
# 80 BPM, 32 bars of 4/4 = 96 s, in stereo (slow and laid back; every track is warmed and
# put through a worn-tape wobble at the end, see `finish`). Two sections of eight chords, two bars each (an
# original progression in A minor; section B leans toward C major before turning back).
# Five tracks share tempo, chords and length so the game can crossfade between them.

BPM = 80
BEAT = 60 / BPM
BARS = 32
LOOP = int(round(BARS * 4 * BEAT * SR))
CHORDS = [  # MIDI notes, low to high
    (57, 60, 64, 67),   # Am7        section A
    (53, 57, 60, 64),   # Fmaj7
    (48, 55, 60, 64),   # C
    (55, 59, 62, 67),   # G
    (50, 57, 60, 65),   # Dm7
    (57, 60, 64, 69),   # Am
    (53, 57, 60, 65),   # F
    (52, 56, 59, 64),   # E
    (53, 57, 60, 64),   # Fmaj7      section B
    (55, 59, 62, 67),   # G
    (52, 55, 59, 64),   # Em
    (57, 60, 64, 67),   # Am7
    (50, 53, 57, 60),   # Dm
    (55, 59, 62, 65),   # G7
    (48, 52, 55, 60),   # C
    (52, 56, 59, 62),   # E7
]
SCALE = [57, 59, 60, 62, 64, 65, 67, 69, 71, 72, 74, 76]


def pan(x, p):
    """Mono → stereo at position p (−1 left … +1 right), constant power."""
    a = (p + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], axis=1)


def beat_at(b):
    return b * BEAT * SR


def chord_of(beat):
    return CHORDS[int(beat // 8) % len(CHORDS)]


def pad(shift=0, cutoff=1400, gain=1.0, kind="saw", width=0.4):
    """Sustained chords; the two detuned voices sit left and right, which gives the width."""
    left, right = np.zeros(LOOP), np.zeros(LOOP)
    for i, ch in enumerate(CHORDS):
        dur = 8 * BEAT + 0.6
        t = t_axis(dur)
        a, b = np.zeros_like(t), np.zeros_like(t)
        for n in ch:
            f = hz(n + shift)
            a += osc(kind, f, t, -0.004)
            b += osc(kind, f, t, 0.004)
        e = env(len(t), 0.5, 0.5, 0.8, 0.6, dur=8 * BEAT)
        place(left, a * e, beat_at(i * 8))
        place(right, b * e, beat_at(i * 8))
    left, right = lowpass(left, cutoff, circular=True), lowpass(right, cutoff, circular=True)
    mid = (left + right) / 2
    return np.stack([mid + (left - mid) * width * 1.4, mid + (right - mid) * width * 1.4], axis=1) * gain


def bass(pattern, octave=-12, gain=1.0, kind="tri", cutoff=600):
    """pattern: beats within a bar where the root sounds, with lengths: [(beat, length)]."""
    buf = np.zeros(LOOP)
    for bar in range(BARS):
        for b, ln in pattern:
            beat = bar * 4 + b
            root = chord_of(beat)[0] + octave
            t = t_axis(ln * BEAT)
            x = osc(kind, hz(root), t) + 0.5 * osc("sine", hz(root), t)
            x *= env(len(t), 0.01, ln * BEAT * 0.5, 0.6, 0.05)
            place(buf, x, beat_at(beat))
    return pan(lowpass(buf, cutoff, circular=True) * gain, 0.0)


def pluck(freq, dur, bright=3000):
    t = t_axis(dur)
    x = osc("tri", freq, t) + 0.3 * osc("sine", freq * 2, t) + 0.1 * osc("sine", freq * 3, t)
    return lowpass(x * env(len(t), 0.002, dur * 0.4, 0.0, dur * 0.2), bright)


def arp(step_beats, order, octave=12, gain=1.0, bright=3000, skip=(), spread=0.35):
    """Plucked chord tones; successive notes step left and right by `spread`."""
    left, right = np.zeros(LOOP), np.zeros(LOOP)
    steps = int(BARS * 4 / step_beats)
    for s in range(steps):
        if s % len(order) in skip:
            continue
        beat = s * step_beats
        ch = chord_of(beat)
        n = ch[order[s % len(order)] % len(ch)] + octave
        st = pan(pluck(hz(n), min(0.8, step_beats * BEAT * 2.2), bright), spread if s % 2 else -spread)
        place(left, st[:, 0], beat_at(beat))
        place(right, st[:, 1], beat_at(beat))
    return np.stack([left, right], axis=1) * gain


def melody(notes, gain=1.0):
    """notes: [(beat, scale degree, length in beats)] repeated every 32 beats."""
    buf = np.zeros(LOOP)
    for rep in range(int(BARS * 4 / 32)):
        for beat, deg, ln in notes:
            n = SCALE[deg % len(SCALE)] + 12 * (deg // len(SCALE)) + 12
            place(buf, bell(hz(n), ln * BEAT + 0.4), beat_at(rep * 32 + beat))
    return pan(buf * gain, -0.15)


def hats(step_beats, offset=0.0, gain=1.0, decay=0.03):
    buf = np.zeros(LOOP)
    n = int(0.08 * SR)
    hit = highpass(noise(n), 6000) * env(n, 0.0005, decay)
    for s in range(int(BARS * 4 / step_beats)):
        acc = 1.0 if s % 2 == 0 else 0.6
        place(buf, hit * acc, beat_at(s * step_beats + offset))
    return pan(buf * gain, 0.3)


def kicks(beats, gain=1.0):
    buf = np.zeros(LOOP)
    k = sweep(120, 42, 0.35) * env(int(0.35 * SR), 0.001, 0.18, r=0.1)
    for bar in range(BARS):
        for b in beats:
            place(buf, k, beat_at(bar * 4 + b))
    return pan(buf * gain, 0.0)


def loop_sine(n, cycles_per_loop, phase=0.0):
    """A sine with a whole number of cycles over n samples, so a loop joins without a jump."""
    return np.sin(2 * np.pi * (cycles_per_loop * np.arange(n) / n + phase))


def organ(shift=0, cutoff=2400, gain=1.0, speed=5.6, bars=(16, 8, 4, 2, 2, 1)):
    """Drawbar-style organ chords: sine partials 1, 2, 3, 4, 6, 8 per note, through a rotating
    speaker (amplitude swirl, left and right a quarter turn apart, with a little vibrato)."""
    left, right = np.zeros(LOOP), np.zeros(LOOP)
    harm = (1, 2, 3, 4, 6, 8)
    w = np.array(bars, float) / sum(bars)
    for i, ch in enumerate(CHORDS):
        dur = 8 * BEAT + 0.6
        t = t_axis(dur)
        x = np.zeros_like(t)
        for n in ch:
            f = hz(n + shift)
            for k, g in zip(harm, w):
                if f * k < SR / 2.2:
                    x += g * np.sin(2 * np.pi * f * k * t + k)
        e = env(len(t), 0.08, 0.3, 0.9, 0.5, dur=8 * BEAT)
        place(left, x * e, beat_at(i * 8))
        place(right, x * e, beat_at(i * 8))
    cyc = round(speed * LOOP / SR)            # whole swirl cycles over the loop
    left *= 0.78 + 0.22 * loop_sine(LOOP, cyc)
    right *= 0.78 + 0.22 * loop_sine(LOOP, cyc, 0.25)
    st = np.stack([lowpass(left, cutoff, circular=True), lowpass(right, cutoff, circular=True)], axis=1)
    return st * gain


def sub_bass(pattern, gain=1.0, drive=1.6):
    """A deep sine an octave under the bass, gently overdriven for warmth."""
    buf = np.zeros(LOOP)
    for bar in range(BARS):
        for b, ln in pattern:
            beat = bar * 4 + b
            t = t_axis(ln * BEAT)
            x = np.sin(2 * np.pi * hz(chord_of(beat)[0] - 24) * t) * env(len(t), 0.02, ln * BEAT * 0.6, 0.7, 0.08)
            place(buf, x, beat_at(beat))
    return pan(np.tanh(buf * drive) / np.tanh(drive) * gain, 0.0)


def finish(st, wow_cents=9.0, flutter_cents=2.5, drive=1.35, top=7500):
    """Worn tape: a slow pitch drift (wow) and a faster fine wobble (flutter), both looping
    exactly, then soft saturation and a rolled-off top end."""
    n = len(st)
    secs = n / SR
    out = np.zeros_like(st)
    idx = np.arange(n, dtype=float)
    # Time offset whose rate of change gives the pitch deviation; whole cycles over the loop.
    wow_c, flut_c = round(0.45 * secs), round(6.3 * secs)
    dev = (2 ** (wow_cents / 1200) - 1) * loop_sine(n, wow_c) + (2 ** (flutter_cents / 1200) - 1) * loop_sine(n, flut_c, 0.3)
    offset = np.cumsum(dev)
    offset -= np.linspace(0, offset[-1], n)   # stays periodic
    for c in range(st.shape[1]):
        x = st[:, c]
        ext = np.concatenate([x, x[:2]])
        pos = (idx + offset) % n
        out[:, c] = np.interp(pos, np.arange(n + 2), ext)
    out = np.tanh(out / np.max(np.abs(out)) * drive) / np.tanh(drive)
    return np.stack([lowpass(out[:, 0], top, circular=True), lowpass(out[:, 1], top, circular=True)], axis=1)


def make_music():
    # The game plays its tracks as the reference does: the round track on the menu, the
    # Challenge choice, Challenges and cash out; the shop and Boss tracks; and two tracks while
    # a Pack is open (an Orbit Pack has its own).
    # Pack: the round's harmony without drums, organ, a plucked arpeggio and high sparkles
    pack = (organ(cutoff=2000, gain=0.5) + bass([(0, 2), (2, 2)], gain=0.5, cutoff=400)
            + sub_bass([(0, 4)], 0.45) + arp(0.5, (0, 2, 1, 3, 2, 1), 12, 0.4, 3000)
            + arp(1, (3, 2), 24, 0.16, 5000, skip=(1,), spread=0.6))
    write_ogg("music_pack", finish(pack), 0.5)
    # Orbit Pack: airy and slow, soft pads high up, a shimmering arpeggio, a low hum
    orbit = (pad(12, cutoff=2600, gain=0.32, kind="tri", width=0.7) + organ(cutoff=1200, gain=0.35, speed=1.2)
             + arp(0.25, (0, 1, 2, 3, 2, 1), 24, 0.14, 5600, spread=0.7) + sub_bass([(0, 4)], 0.4))
    write_ogg("music_orbit", finish(orbit, wow_cents=12.0), 0.5)
    # Challenge: swirling organ, a deep walking bass, a lazy arpeggio and light offbeat hats
    rnd = (organ(cutoff=2400, gain=0.55) + bass([(0, 1.5), (1.5, 0.5), (2, 2)], gain=0.8, kind="tri", cutoff=500)
           + sub_bass([(0, 1.5), (2, 2)], 0.6) + arp(0.5, (0, 1, 2, 3, 2, 1, 3, 2), 12, 0.38, 2600)
           + hats(1, 0.5, 0.14))
    write_ogg("music_round", finish(rnd), 0.5)
    # Shop: brighter and bouncier, organ with a bell melody over it and a shaker
    tune = [(0, 4, 1), (1, 6, 1), (2, 7, 2), (4, 6, 1), (5, 4, 1), (6, 2, 2),
            (8, 4, 1.5), (10, 5, 1), (11, 7, 1), (12, 9, 3), (16, 7, 1), (17, 6, 1), (18, 4, 2),
            (20, 3, 1), (21, 4, 1), (22, 5, 2), (24, 4, 2), (26, 2, 1), (27, 1, 1), (28, 0, 4)]
    shop = (organ(12, cutoff=3200, gain=0.3, speed=6.5) + bass([(0, 1), (1, 1), (2, 1), (3, 1)], gain=0.65)
            + sub_bass([(0, 2), (2, 2)], 0.45) + melody(tune, 0.42) + hats(0.25, 0, 0.08, 0.015)
            + arp(1, (1, 2), 24, 0.16, 4000))
    write_ogg("music_shop", finish(shop), 0.5)
    # Boss: an octave lower and darker, a growling bass pulse, a kick and a fast low arpeggio
    boss = (organ(-12, cutoff=900, gain=0.6, speed=7.5, bars=(16, 12, 6, 4, 2, 0))
            + bass([(i * 0.5, 0.45) for i in range(8)], gain=0.7, kind="saw", cutoff=450)
            + sub_bass([(i, 0.9) for i in range(4)], 0.7, drive=2.2)
            + kicks((0, 2, 2.5), 0.85) + arp(0.25, (0, 3, 1, 3), 0, 0.2, 1500, skip=(2,)) + hats(1, 0.5, 0.1))
    write_ogg("music_boss", finish(boss, wow_cents=7.0, drive=1.6), 0.55)
    # Ambient tension: a slow beating drone on A with a tritone shimmer
    amb = 1764000     # ambient loops stay 40 s (independent of the music tempo)
    t = np.arange(amb + SEAM) / SR
    lfo = 0.5 + 0.5 * np.sin(2 * np.pi * t / (amb / SR) * 4)
    drone = (osc("saw", hz(33), t, -0.003) + osc("saw", hz(33), t, 0.003)) * 0.6 + 0.25 * osc("sine", hz(63), t) * lfo
    write_ogg("ambient_tension", lowpass(fold_loop(drone, amb), 500, circular=True), 0.5)
    # Ambient swell under a big line: a reedy sustained chord with slow tremolo (played under
    # scoring, louder the closer one line comes to the requirement)
    trem = 0.8 + 0.2 * np.sin(2 * np.pi * t * 5.0 / (amb / SR) * (amb / SR / 8))
    chord = sum(osc("square", hz(n), t, d) * 0.5 + osc("saw", hz(n), t, -d) * 0.5
                for n, d in ((45, 0.001), (52, -0.002), (57, 0.0015), (64, -0.001), (69, 0.002)))
    write_ogg("ambient_organ", lowpass(fold_loop(chord * trem, amb), 1100, circular=True), 0.5)


# ── Variants: fire layers, a second organ, button clicks ──────────────────────
# Original sounds; durations and densities chosen by ear for this game. Their own random
# generator keeps every other file identical when these are rebuilt.

vrng = np.random.default_rng(31415)
FIRE_SECONDS = 38


def loop_flicker(n, cycles, depth):
    """Slow wobble made of sines with whole cycles over the loop, so it joins seamlessly."""
    t = np.arange(n) / n
    w = np.zeros(n)
    for c in cycles:
        w += np.sin(2 * np.pi * (c * t + vrng.uniform()))
    return 1.0 + depth * w / len(cycles)


def crackle(bright, length_ms):
    """One pop: a few milliseconds of noise with a fast decay, brighter or duller."""
    n = int(length_ms / 1000 * SR)
    x = vrng.uniform(-1, 1, n) * np.exp(-np.arange(n) / (n / 5))
    x = highpass(x, bright * 0.25)
    return lowpass(x, bright)


def fire(roar, density, bright, pop_gain, flick):
    """A seamless fire loop: a low rumble (band 40–120 Hz) that flickers, plus crackles at
    `density` per second; some crackles come in quick clusters like spitting wood."""
    n = FIRE_SECONDS * SR
    rumble = vrng.normal(0, 1, n)
    rumble = lowpass(lowpass(rumble, 120, circular=True), 120, circular=True)
    rumble = rumble - lowpass(rumble, 40, circular=True)
    rumble *= loop_flicker(n, (3, 7, 13, 29), flick)
    buf = rumble / np.max(np.abs(rumble)) * roar
    count = int(density * FIRE_SECONDS)
    for _ in range(count):
        at = vrng.uniform(0, n)
        for k in range(vrng.choice([1, 1, 1, 2, 3])):
            g = pop_gain * vrng.uniform(0.3, 1.0)
            place(buf, crackle(bright * vrng.uniform(0.7, 1.3), vrng.uniform(4, 18)) * g, at + k * vrng.uniform(0.01, 0.04) * SR)
    return buf


def organ_choir(notes, seconds):
    """A soft upper chord: detuned reeds with a slow breathing swell (whole cycles, seamless)."""
    n = seconds * SR
    t = np.arange(n + SEAM) / SR
    chord = sum(osc("saw", hz(m), t, d) * 0.4 + osc("tri", hz(m), t, -d) * 0.6
                for m, d in zip(notes, (0.0012, -0.0018, 0.0009, -0.0011)))
    swell = 0.75 + 0.25 * np.sin(2 * np.pi * 2 * t / seconds - np.pi / 2)
    vib = 1.0 + 0.04 * np.sin(2 * np.pi * 5.5 * t)
    return lowpass(fold_loop(chord * swell * vib, n), 1800, circular=True)


def button_click(thump_hz, tick_hz, ping_hz):
    """A press: a short low thump, a bright tick on top and a faint ping, about 40 ms."""
    n = int(0.12 * SR)
    t = np.arange(n) / SR
    thump = sweep(thump_hz * 2.2, thump_hz, 0.12) * np.exp(-t / 0.012)
    tick = highpass(lowpass(vrng.uniform(-1, 1, n), tick_hz * 1.5), tick_hz * 0.6) * np.exp(-t / 0.004)
    ping = np.sin(2 * np.pi * ping_hz * t) * np.exp(-t / 0.015) * 0.25
    tick = tick / max(np.max(np.abs(tick)), 1e-9)
    return thump * 0.7 + tick * 0.8 + ping * 1.6


def make_variants():
    # Fire 1 smoulder: quiet rumble, a few soft pops. Fire 2 crackle: busy bright crackling.
    # Fire 3 blaze: loud rolling rumble with strong pops. The game layers them as a line's
    # score climbs past the requirement.
    write_ogg("ambient_fire1", fire(roar=0.6, density=1.6, bright=3000, pop_gain=0.5, flick=0.35), 0.45)
    write_ogg("ambient_fire2", fire(roar=0.35, density=6.5, bright=7000, pop_gain=0.8, flick=0.3), 0.45)
    write_ogg("ambient_fire3", fire(roar=1.0, density=3.8, bright=4500, pop_gain=1.0, flick=0.6), 0.55)
    # A higher choir above ambient_organ for the biggest lines: A minor (A4 C5 E5 A5).
    write_ogg("ambient_organ2", organ_choir((69, 72, 76, 81), 24), 0.45)
    # Three button presses, one picked at random per tap so repeated taps don't sound stamped.
    for i, (th, tk, pg) in enumerate(((55, 3800, 1000), (62, 3300, 880), (50, 4300, 1120))):
        write_wav("sfx_button%d" % (i + 1), button_click(th, tk, pg), 0.6)
    make_card_variants()


def band_noise(n, lo, hi):
    x = vrng.uniform(-1, 1, n)
    return highpass(lowpass(x, hi), lo)


def snap(body_hz, bright_lo, bright_hi, body_decay=0.015, tick_decay=0.006, body_gain=0.8):
    """A card snapping down: a papery body (low band) under a crisp tick (high band)."""
    n = int(0.09 * SR)
    t = np.arange(n) / SR
    body = band_noise(n, body_hz * 0.5, body_hz * 3) * np.exp(-t / body_decay)
    tick = band_noise(n, bright_lo, bright_hi) * np.exp(-t / tick_decay)
    body /= max(np.max(np.abs(body)), 1e-9)
    tick /= max(np.max(np.abs(tick)), 1e-9)
    return body * body_gain + tick


def riffle(count, span, lo, hi, ring_hz):
    """A fan of cards: `count` quick flicks over `span` seconds, swelling then fading, with a
    faint papery ring so the run sounds like one gesture."""
    n = int((span + 0.08) * SR)
    buf = np.zeros(n)
    for k in range(count):
        f = k / max(count - 1, 1)
        at = span * (f ** 0.85) + vrng.uniform(-0.004, 0.004)
        m = int(0.025 * SR)
        tt = np.arange(m) / SR
        flick = band_noise(m, lo, hi) * np.exp(-tt / 0.005)
        ring = np.sin(2 * np.pi * ring_hz * (1 + 0.05 * f) * tt) * np.exp(-tt / 0.008) * 0.35
        place(buf, (flick + ring) * (0.4 + 0.6 * np.sin(np.pi * (0.15 + 0.7 * f))), max(at, 0) * SR, loop=False)
    return buf


def slide(lo_hz, hi_hz, dur):
    """A card sliding to a stop: a short swish whose band rises, ending in a soft low tap."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    sw = vrng.uniform(-1, 1, n)
    sw = lowpass(sw, hi_hz) * np.exp(-t / (dur * 0.35))
    tap = sweep(lo_hz * 1.6, lo_hz, dur) * np.exp(-t / 0.01)
    return sw / max(np.max(np.abs(sw)), 1e-9) * 0.7 + tap * 0.8


def refuse(f0):
    """A refused tap: a short wooden thunk with a slight downward bend."""
    n = int(0.22 * SR)
    t = np.arange(n) / SR
    f = f0 * (1.06 - 0.06 * np.minimum(t / 0.03, 1))
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone_ = (np.sin(ph) + 0.3 * np.sin(2 * ph) + 0.1 * np.sin(3 * ph)) * env(n, 0.004, 0.06, r=0.06)
    knock = band_noise(n, 300, 1500) * np.exp(-t / 0.006) * 0.3
    return tone_ + knock


def make_card_variants():
    # Taps on Relics, Tools and tiles: three paper snaps, one at random per tap.
    write_wav("sfx_card1", snap(110, 900, 2600), 0.45)
    pre = snap(130, 2500, 9000, body_gain=0.2) * 0.25
    write_wav("sfx_card2", seq([(0.0, pre), (0.055, snap(120, 1500, 9000, tick_decay=0.008, body_gain=0.6))]), 0.45)
    write_wav("sfx_card3", snap(95, 1200, 5000, body_decay=0.02), 0.45)
    # Several things dealt out at once (the three Challenges, a shop opening).
    write_wav("sfx_fan1", riffle(10, 0.2, 2200, 5500, 1850), 0.4)
    write_wav("sfx_fan2", riffle(13, 0.24, 2600, 6500, 2050), 0.4)
    # A panel or Relic sliding into place.
    write_wav("sfx_slide1", slide(70, 1600, 0.05), 0.45)
    write_wav("sfx_slide2", slide(60, 2200, 0.08), 0.45)
    # Refused taps: a short wooden thunk, two pitches.
    write_wav("sfx_refuse1", refuse(285), 0.6)
    write_wav("sfx_refuse2", refuse(250), 0.6)
    make_chip_coin_variants()


def clack(gain=1.0, ring=(2100, 3400, 5600), decay=0.012):
    """Two plastic chips knocking: a click of bright noise and a few short inharmonic rings."""
    n = int(0.06 * SR)
    t = np.arange(n) / SR
    click = band_noise(n, 2500, 9000) * np.exp(-t / 0.0025)
    click /= max(np.max(np.abs(click)), 1e-9)
    modes = sum(np.sin(2 * np.pi * f * t + vrng.uniform(0, 6.3)) * a
                for f, a in zip([f * vrng.uniform(0.96, 1.04) for f in ring], (0.5, 0.35, 0.25)))
    return (click + modes * np.exp(-t / decay)) * gain


def coin_ring(f0, attack, decay, bright=1.0):
    """A coin: inharmonic metal partials over a sparkle of very high noise."""
    n = int((decay * 4 + 0.05) * SR)
    t = np.arange(n) / SR
    partials = ((1.0, 0.18), (2.76, 0.6), (4.07, 0.5), (5.4, 0.4))
    x = sum(a * np.sin(2 * np.pi * f0 * r * t) * np.exp(-t / (decay / (1 + 0.4 * k)))
            for k, (r, a) in enumerate(partials))
    x *= np.minimum(t / max(attack, 1e-4), 1.0)
    sparkle = band_noise(n, 8000, 16000) * np.exp(-t / 0.04) * 0.9 * bright
    return x + sparkle


def make_chip_coin_variants():
    # Chips (one per scoring step, pitched up as the chain grows): a chip clack over a quieter
    # ping that carries the rising pitch. Two takes, picked at random.
    ping = bell(1320, 0.3) * 0.22
    write_wav("sfx_chip1", seq([(0, clack()), (0.0, ping), (0.055, clack(0.55))]), 0.6)
    knock = sweep(200, 170, 0.08) * env(int(0.08 * SR), 0.001, 0.03) * 0.5
    write_wav("sfx_chip2", seq([(0, clack(ring=(2300, 3700, 6100))), (0.0, ping), (0.0, knock),
                                (0.018, clack(0.5, decay=0.008)), (0.04, clack(0.35, decay=0.006))]), 0.6)
    # Money: a coin that rings up quickly, and a sharper strike.
    write_wav("sfx_coin1", coin_ring(3000, 0.02, 0.09), 0.6)
    write_wav("sfx_coin2", coin_ring(3400, 0.002, 0.06, bright=1.4), 0.6)
    # A third slide with a brighter swish.
    sw = slide(85, 7000, 0.06)
    write_wav("sfx_slide3", sw + highpass(sw, 4000) * 0.5, 0.45)
    make_coin_bounces()


def bounce(f0, hits, gap, shrink=0.55):
    """One coin dropped on the table: each bounce comes sooner and softer than the last."""
    parts, at, g = [], 0.0, 1.0
    for k in range(hits):
        parts.append((at, coin_ring(f0 * (1 + 0.01 * k), 0.002, 0.05 * g + 0.02) * g))
        at += gap * (shrink ** k)
        g *= 0.6
    return seq(parts)


def shower(count, span, f_lo, f_hi, swell=0.3):
    """A handful of coins: rings at random moments over `span`, thickest near `swell` × span,
    tailing off at the end, with a soft low rattle under the first hits."""
    parts = []
    for _ in range(count):
        u = vrng.beta(2.0, 2.0 / max(swell, 0.05))
        g = vrng.uniform(0.35, 1.0) * (1 - 0.6 * u)
        parts.append((u * span, coin_ring(vrng.uniform(f_lo, f_hi), 0.002, vrng.uniform(0.04, 0.09)) * g))
    n = int(0.12 * SR)
    t = np.arange(n) / SR
    rattle = band_noise(n, 1500, 5000) * np.exp(-t / 0.04) * 0.25
    parts.append((0.0, rattle))
    return seq(parts)


def make_coin_bounces():
    # More single coins for the "coin" group: dropped and bouncing.
    write_wav("sfx_coin3", bounce(3200, 3, 0.06), 0.6)
    write_wav("sfx_coin4", bounce(2800, 4, 0.075, 0.7), 0.6)
    # Handfuls ("coins" group) for big payouts: a quick pile and a long cascade.
    write_wav("sfx_coins1", shower(14, 0.22, 2700, 3800), 0.7)
    write_wav("sfx_coins2", shower(28, 0.5, 2500, 4000, swell=0.2), 0.7)
    make_crumples()


def crumple(seconds, grabs_per_s, density, seed_shift=0.0):
    """Paper being crushed in a hand: squeezes come and go (each a swell of crackling), every
    crackle a tiny burst through one of a few paper-like bands, with a soft low rustle of
    the hand under each squeeze."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    # Squeeze gesture: random grabs, each rising fast and easing off
    gesture = np.zeros(n)
    at = vrng.uniform(0, 0.15)
    while at < seconds:
        ln = vrng.uniform(0.25, 0.7)
        k = (t - at) / ln
        gesture += np.where((k >= 0) & (k <= 1), np.sin(np.pi * np.clip(k, 0, 1) ** 0.6), 0) * vrng.uniform(0.5, 1.0)
        at += 1.0 / grabs_per_s * vrng.uniform(0.6, 1.4)
    gesture = 0.25 + gesture / max(gesture.max(), 1e-9)
    out = np.zeros(n)
    for lo, hi, share, length in ((900, 3000, 0.4, 0.004), (2200, 6000, 0.35, 0.003), (300, 1400, 0.25, 0.006)):
        imp = np.zeros(n)
        count = int(density * share * seconds)
        pos = vrng.integers(0, n, count)
        imp[pos] += vrng.pareto(2.5, count) * gesture[pos]
        m = int(length * SR)
        ker = band_noise(m, lo, hi) * np.exp(-np.arange(m) / (m / 4))
        out += np.convolve(imp, ker)[:n]
    rustle = band_noise(n, 70, 400) * lowpass(gesture, 8) * 0.25
    out = out / max(np.max(np.abs(out)), 1e-9) + rustle
    edge = np.minimum(1.0, np.minimum(t / 0.05, (seconds - t) / 0.3))
    return out * edge


def make_crumples():
    # A whole sheet crumpled (about 4 s): the run's sheet balled up at Game Over.
    write_wav("sfx_crumple1", crumple(4.0, 1.8, 600), 0.4)
    write_wav("sfx_crumple2", crumple(4.0, 2.4, 750), 0.4)
    # One quick scrunch (about 0.5 s): a Relic sold off.
    write_wav("sfx_scrunch1", crumple(0.5, 3.0, 900), 0.45)
    write_wav("sfx_scrunch2", crumple(0.6, 3.0, 1100), 0.45)
    make_effect_sounds()


def shards(seconds, count, lo, hi, crack=1.0):
    """Glass breaking: a sharp crack, then many tiny inharmonic tinkles falling away."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    out = band_noise(n, 2000, 12000) * np.exp(-t / 0.012) * crack
    for _ in range(count):
        at = vrng.exponential(seconds * 0.18)
        if at > seconds * 0.8:
            continue
        m = int(0.12 * SR)
        tt = np.arange(m) / SR
        f = vrng.uniform(lo, hi)
        ring = sum(np.sin(2 * np.pi * f * r * tt + vrng.uniform(0, 6.3)) * a for r, a in ((1, 1), (2.32, 0.5), (4.25, 0.25)))
        place(out, ring * np.exp(-tt / vrng.uniform(0.01, 0.04)) * vrng.uniform(0.15, 0.6) * np.exp(-at / (seconds * 0.4)), at * SR, loop=False)
    return out


def shimmer(seconds, f_from, f_to, partials, peak_at, wobble=6.0):
    """A finish catching the light: a tone that glides and swells, with beating partials."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    f = f_from * (f_to / f_from) ** (t / seconds)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(a * np.sin(r * ph + 0.3 * np.sin(2 * np.pi * wobble * t * r)) for r, a in partials)
    e = np.where(t < peak_at, (t / peak_at) ** 1.5, np.exp(-(t - peak_at) / (seconds * 0.25)))
    return x * e


def arpeggio_sparkle(notes, step, ring=0.5):
    """Rising bell notes with a glitter of high noise on each."""
    parts = []
    for i, m in enumerate(notes):
        k = int(0.06 * SR)
        glit = band_noise(k, 6000, 14000) * np.exp(-np.arange(k) / (0.015 * SR)) * 0.25
        parts.append((i * step, bell(hz(m), ring) * (0.7 + 0.3 * i / len(notes))))
        parts.append((i * step, glit))
    return seq(parts)


def make_effect_sounds():
    # A Crystal cell shattering after its line scores (three takes)
    write_wav("sfx_shatter1", shards(0.7, 40, 2500, 4200), 0.6)
    write_wav("sfx_shatter2", shards(0.7, 55, 2800, 4800, 0.8), 0.6)
    write_wav("sfx_shatter3", shards(0.75, 30, 2200, 3800, 1.2), 0.6)
    # Cell finishes as they score: Etched (+Chips) a bright metallic swell; Prismatic (+Mult)
    # a sweeping chorus that climbs; Fractal (×Mult) a rising sparkle of bells.
    write_wav("sfx_etched", shimmer(0.65, 380, 470, ((1, 1), (2.01, 0.5), (3.02, 0.3), (4.1, 0.2)), 0.3), 0.5)
    write_wav("sfx_prismatic", lowpass(shimmer(1.1, 150, 790, ((1, 1), (1.5, 0.6), (2, 0.5), (3, 0.25)), 0.15, 3.0), 3000), 0.5)
    write_wav("sfx_fractal", arpeggio_sparkle((69, 73, 76, 81, 85, 88, 93), 0.09, 0.6), 0.5)
    # Using a Tool: a quick magic chime, then the Tool dissolves with a glittering crumple
    write_wav("sfx_tool1", seq([(0, bell(1020, 0.3)), (0.04, bell(1530, 0.28) * 0.6), (0.0, tone(510, 0.3, "tri", d=0.15) * 0.4)]), 0.5)
    write_wav("sfx_tool2", seq([(0, bell(707, 0.4)), (0.05, bell(1060, 0.35) * 0.6), (0.1, bell(1414, 0.3) * 0.4)]), 0.5)
    for i, (secs, f_hi) in enumerate(((1.6, 1050), (2.0, 1000), (2.5, 1040))):
        dis = crumple(secs, 2.5, 500) * 0.5 + shimmer(secs, f_hi, f_hi * 0.58, ((1, 1), (1.5, 0.4), (2, 0.3)), secs * 0.42, 5.0)
        write_wav("sfx_dissolve%d" % (i + 1), lowpass(dis, 5000), 0.45)
    # Mult: two hits, a tonal knock whose overtone lifts an octave, and a rounder one with body
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    hit1 = (np.sin(2 * np.pi * 320 * t) + 0.5 * np.sin(2 * np.pi * 320 * (1 + np.minimum(t / 0.08, 1)) * t)) * np.exp(-t / 0.09)
    hit1 += band_noise(n, 2500, 8000) * np.exp(-t / 0.006) * 0.4
    write_wav("sfx_mult1", hit1, 0.65)
    hit2 = (np.sin(2 * np.pi * 330 * t) + 0.6 * np.sin(2 * np.pi * 218 * t) + 0.3 * np.sin(2 * np.pi * 660 * t)) * np.exp(-t / 0.12)
    hit2 *= np.minimum(t / 0.02, 1)
    hit2 += band_noise(n, 2000, 6000) * np.exp(-t / 0.008) * 0.3
    write_wav("sfx_mult2", hit2, 0.65)
    # A Pattern loses a level (a Boss effect): a swell that sinks
    n = int(1.1 * SR)
    t = np.arange(n) / SR
    f = 790 * (196 / 790) ** np.clip((t - 0.2) / 0.6, 0, 1)
    ph = 2 * np.pi * np.cumsum(f) / SR
    e = np.where(t < 0.73, (t / 0.73) ** 2, np.exp(-(t - 0.73) / 0.1))
    write_wav("sfx_negative", (np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.2 * np.sin(0.5 * ph)) * e, 0.55)
    # A Boss Challenge beaten: a gong (inharmonic partials, the low one lingering)
    n = int(1.3 * SR)
    t = np.arange(n) / SR
    gong = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, a, d in
               ((349, 1.0, 0.6), (524, 0.8, 0.35), (787, 0.4, 0.2), (1180, 0.25, 0.12), (1650, 0.15, 0.08)))
    gong *= np.minimum(t / 0.01, 1)
    gong += band_noise(n, 200, 1500) * np.exp(-t / 0.03) * 0.3
    write_wav("sfx_gong", gong, 0.7)
    # One line beats the whole requirement: a burst (a quick boom, then a long rumbling tail)
    n = int(1.8 * SR)
    t = np.arange(n) / SR
    boom = sweep(120, 35, 1.8) * np.exp(-t / 0.25)
    body = lowpass(band_noise(n, 150, 4000), 2500) * np.exp(-t / 0.45) * 2.2
    write_wav("sfx_burst", boom + body + band_noise(n, 2000, 9000) * np.exp(-t / 0.05) * 0.3, 0.7)
    # A Boss rewrites targets: a quick bright slice
    n = int(0.3 * SR)
    t = np.arange(n) / SR
    sl = band_noise(n, 3500, 9000) * np.exp(-((t - 0.11) / 0.05) ** 2)
    write_wav("sfx_slice", sl + 0.2 * np.sin(2 * np.pi * (4300 + 1500 * t / 0.3) * t) * np.exp(-((t - 0.11) / 0.06) ** 2), 0.5)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    import sys
    if "--voices" in sys.argv:
        make_voices()
    elif "--variants" in sys.argv:
        make_variants()
    else:
        make_sfx()
        make_music()
        make_variants()
    print("\n".join(sorted(os.listdir(OUT))))
