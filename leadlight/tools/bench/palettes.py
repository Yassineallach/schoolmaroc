"""Measures the glass palettes in src/ui/kit.gd for people with and without colour blindness.

Prints the smallest OKLab distance (times 100) between any two colours of each palette, and
"search" looks for a safer set. Run: python3 tools/bench/palettes.py [search]
"""
import re
import sys
from itertools import combinations
from pathlib import Path

import numpy as np

# Machado, Oliveira and Fernandes (2009), full severity, on linear RGB.
SIGHT = {
    "normal": np.eye(3),
    "protan": np.array([[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]]),
    "deutan": np.array([[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]]),
    "tritan": np.array([[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]]),
}
M1 = np.array([[0.4122214708, 0.5363325363, 0.0514459929], [0.2119034982, 0.6806995451, 0.1073969566],
               [0.0883024619, 0.2817188376, 0.6299787005]])
M2 = np.array([[0.2104542553, 0.7936177850, -0.0040720468], [1.9779984951, -2.4285922050, 0.4505937099],
               [0.0259040371, 0.7827717662, -0.8086757660]])


def linear(h):
    c = np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def lab(c, sight):
    return np.cbrt(np.clip(c @ SIGHT[sight].T, 0, 1) @ M1.T) @ M2.T


def closest(colours):
    c = np.array([linear(h) for h in colours])
    out = {}
    for s in SIGHT:
        o = lab(c, s)
        out[s] = min((round(100 * float(np.linalg.norm(o[a] - o[b])), 1), a, b) for a, b in combinations(range(len(c)), 2))
    return out


def search():
    rng = np.random.default_rng(3)
    back = np.linalg.inv(M2), np.linalg.inv(M1)

    def to_rgb(l, ch, h):
        o = np.array([l, ch * np.cos(h), ch * np.sin(h)])
        return (back[0] @ o) ** 3 @ back[1].T

    def score(p):
        c = np.array([to_rgb(*q) for q in p])
        if c.min() < -0.002 or c.max() > 1.002:
            return -1
        c = c.clip(0, 1)
        return min(np.linalg.norm(o[a] - o[b]) for o in (lab(c, s) for s in SIGHT) for a, b in combinations(range(len(c)), 2))

    # Lightness, chroma, hue: red, blue, amber, green, purple, sky, pink, yellow.
    start = np.array([[0.50, 0.19, 0.45], [0.40, 0.15, 4.60], [0.72, 0.15, 1.15], [0.56, 0.11, 2.85],
                      [0.32, 0.12, 5.30], [0.74, 0.10, 4.10], [0.80, 0.09, 6.10], [0.90, 0.14, 1.75]])
    best, top = start, score(start)
    for n in range(24000):
        t = best + rng.normal(size=start.shape) * [0.02, 0.012, 0.06] * (rng.random((8, 1)) < 0.3)
        t[:, 0] = t[:, 0].clip(0.30, 0.92)
        t[:, 1] = t[:, 1].clip(0.07, 0.22)
        t[:, 2] = np.clip(t[:, 2], start[:, 2] - 0.35, start[:, 2] + 0.35)
        s = score(t)
        if s > top:
            best, top = t, s
    out = []
    for q in best:
        c = to_rgb(*q).clip(0, 1)
        c = np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)
        out.append("".join("%02x" % round(v * 255) for v in c))
    print(out, closest(out))


if __name__ == "__main__":
    if "search" in sys.argv:
        search()
    else:
        text = (Path(__file__).resolve().parents[2] / "src/ui/kit.gd").read_text()
        for name, body in re.findall(r'"name": "([^"]+)", "glass": \[(.*?)\],', text, re.S):
            print(name, closest(re.findall(r'Color\("([0-9a-f]{6})"\)', body)))
