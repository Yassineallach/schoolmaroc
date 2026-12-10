"""Liquid transitions (the user on Les Aïnous: « make the previous scene dissolve and turn into
liquid, and while transitioning from a scene to another, make that liquid trail to the next scene
and splatter »).

On every camera travel from one painting to the next:
  1. melt    the scene being left (the painting and its words) loses its lines and runs: the paint
             slides toward the side facing the next scene, blurs, turns to a pool of wet pigment,
             and leaves only a pale stain on the board;
  2. trail   the pool runs out as a ribbon of wet ink across the board, its head leading the
             camera (same easing as the travel), thick at the head, thinning behind, a few drops
             thrown off its sides; once it lands it dries to a faint trace;
  3. splash  the head bursts on the next painting's place: a blot with radial spikes and drops;
             the next painting soaks in from that point while the splash is absorbed.

    import flow; flow.link(BOARD, KEYS)          # after the Board, before the chainer

The transitions are found from the camera keys: every 'go' key whose start and end rest on
different paintings is one. Times are the act's own; an earlier act's melted paintings show as stains.
"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ndi

import board as BD
from style import sfx
from vox import W, H

PIGMENT = np.array((34, 80, 158), np.float32)      # the paintings' deep blue
LEAD = 0.55             # the melt starts this long before the camera sets off
MELT = 1.25             # the melt's length
TRAIL_W = 30.0          # the ribbon's half-width at its head, in board units
DRY = 0.16              # what is left of a ribbon once it has dried
STAIN = 0.10            # what is left of a melted painting


def _ease(u):
    u = min(1.0, max(0.0, u))
    return u * u * (3 - 2 * u)


def _out(u):
    u = min(1.0, max(0.0, u))
    return 1 - (1 - u) ** 3


def _box_size(e):
    lines = e.d.layers(e.scale)[0]
    return lines.width, lines.height


def _centre(e):
    wx, wy = BD.world(e.code)
    return np.array((wx + e.offset[0], wy + e.offset[1]), float)


class Melt:
    """The scene being left, as a cell that runs and drains toward the exit point."""

    def __init__(self, flow, e):
        self.f, self.e = flow, e
        self._prep = None
        self._stain = None

    def _setup(self, c):
        a = np.asarray(c, np.float32) / 255
        al = a[..., 3]
        ys, xs = np.nonzero(al > 0.02)
        if not len(xs):
            self._prep = False
            return
        pad = 260
        x0, y0 = max(0, xs.min() - pad), max(0, ys.min() - pad)
        x1, y1 = min(c.width, xs.max() + pad), min(c.height, ys.max() + pad)
        crop = a[y0:y1, x0:x1]
        h = np.asarray(Image.fromarray((crop * 255).astype(np.uint8), 'RGBA').resize(((x1 - x0) // 2, (y1 - y0) // 2), Image.BILINEAR), np.float32) / 255
        pm = h.copy()
        pm[..., :3] *= pm[..., 3:4]                     # premultiplied: no dark fringes when it runs
        hh, ww = h.shape[:2]
        rng = np.random.default_rng(sum(map(ord, self.e.code)))
        n1 = ndi.gaussian_filter(rng.normal(0, 1, (hh, ww)), 18)
        n2 = ndi.gaussian_filter(rng.normal(0, 1, (hh, ww)), 5)
        n1 = (n1 - n1.min()) / (np.ptp(n1) + 1e-6)
        n2 = (n2 - n2.min()) / (np.ptp(n2) + 1e-6)
        col = ndi.gaussian_filter1d(rng.normal(0, 1, ww), 1.6)          # drips: a speed per column, sharp across
        col = np.clip(col / (col.std() + 1e-6), -1, 3)
        drip = (np.clip(col, 0, None)[None, :] * (0.6 + 0.4 * n1)).astype(np.float32)
        ex = (self.f.exit_cell[0] - x0) / 2, (self.f.exit_cell[1] - y0) / 2
        yy, xx = np.mgrid[:hh, :ww].astype(np.float32)
        self._prep = dict(pm=pm, n1=n1, n2=n2, drip=drip, yy=yy, xx=xx, ex=ex, org=(x0, y0), size=(x1 - x0, y1 - y0), full=c)
        st = ndi.gaussian_filter(h[..., 3], 6) * STAIN
        stain = np.dstack([np.broadcast_to(PIGMENT / 255 * 0.9 + 0.1, (hh, ww, 3)), st[..., None]])
        im = Image.fromarray((np.clip(stain, 0, 1) * 255).astype(np.uint8), 'RGBA').resize((x1 - x0, y1 - y0), Image.BILINEAR)
        self._stain = Image.new('RGBA', c.size, (0, 0, 0, 0))
        self._stain.paste(im, (x0, y0))

    def residue(self, c):
        if self._prep is None:
            self._setup(c)
        return self._stain if self._prep else c

    def apply(self, c, t):
        f = self.f
        if t < f.t_melt:
            return c
        if t >= f.t_melt + MELT:
            return self.residue(c)
        if self._prep is None:
            self._setup(c)
        if not self._prep:
            return c
        P = self._prep
        u = (t - f.t_melt) / MELT
        k = _ease(u)
        ex, ey = P['ex']
        dx, dy = f.dir
        # inverse map: each output pixel takes paint from farther from the exit, so the picture
        # contracts toward it in uneven fingers, and slides along the travel's direction
        pull = 2.6 * k ** 1.6 * (0.35 + 0.65 * P['n1'])
        slide = 90 * k ** 1.3 * (0.3 + 0.7 * P['n2'])
        sx = ex + (P['xx'] - ex) * (1 + pull) - dx * slide
        sy = ey + (P['yy'] - ey) * (1 + pull) - dy * slide - 120 * k ** 1.4 * P['drip']   # paint running down in drips
        pm = P['pm']
        out = np.empty_like(pm)
        sig = 0.3 + 1.6 * k
        for ch in range(4):
            out[..., ch] = ndi.map_coordinates(pm[..., ch], [sy, sx], order=1, mode='constant', cval=0.0)
            out[..., ch] = ndi.gaussian_filter(out[..., ch], sig)
        al = out[..., 3] * (1 - 0.85 * k ** 1.4)
        rgb = out[..., :3] / np.maximum(out[..., 3:4], 1e-4)
        mix = 0.55 * k
        rgb = rgb * (1 - mix) + (PIGMENT / 255) * mix
        al = np.clip(al * (1 + 0.6 * k), 0, 1)                           # the running paint is wetter, deeper
        img = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), al]) * 255).astype(np.uint8), 'RGBA').resize(P['size'], Image.BILINEAR)
        melted = Image.new('RGBA', c.size, (0, 0, 0, 0))
        melted.paste(img, P['org'])
        melted = Image.alpha_composite(Image.blend(Image.new('RGBA', c.size, (0, 0, 0, 0)), self._stain, k), melted)
        w = min(1.0, u * 4.0)                             # sharp at the first frame, then running
        return c if w <= 0 else (melted if w >= 1 else Image.blend(c, melted, w))


class Flow:
    """One transition: melt A, a ribbon of wet ink from A to B, a splash on B."""

    def __init__(self, board, a, b, t0, t1):
        self.board, self.a, self.b = board, a, b
        ca, cb = _centre(a), _centre(b)
        d = cb - ca
        self.dir = d / (np.linalg.norm(d) + 1e-6)
        wa, ha = _box_size(a)
        wb, hb = _box_size(b)
        # exit inside A on the side facing B; landing inside B on the side facing A
        self.exit = ca + self.dir * np.array((wa * 0.30, ha * 0.30))
        self.land = cb - self.dir * np.array((wb * 0.22, hb * 0.22))
        self.exit_cell = (BD.CW / 2 + (self.exit[0] - ca[0]), BD.CH / 2 + (self.exit[1] - ca[1]))
        self.t_melt = t0 - LEAD
        self.t0 = t0 + 0.05
        self.t1 = t1 - 0.12
        self.t_splash = self.t1
        rng = np.random.default_rng(int(abs(ca[0] * 7 + cb[1] * 3)) % 9973)
        # the ribbon's path: a gentle bend and a slow wander, sampled every 6 board units
        L = float(np.linalg.norm(self.land - self.exit))
        nrm = np.array((-self.dir[1], self.dir[0]))
        bend = rng.uniform(-0.12, 0.12) * L
        mid = (self.exit + self.land) / 2 + nrm * bend
        P = _spline([self.exit, (self.exit * 2 + mid) / 3, mid, (self.land * 2 + mid) / 3, self.land])
        seg = np.hypot(*np.diff(P, axis=0).T)
        s = np.concatenate([[0], np.cumsum(seg)])
        u = np.arange(0, s[-1], 6.0)
        self.path = np.stack([np.interp(u, s, P[:, 0]), np.interp(u, s, P[:, 1])], 1)
        wob = ndi.gaussian_filter1d(rng.normal(0, 1, len(u)), 14)
        self.path += nrm[None] * (wob / (np.abs(wob).max() + 1e-6))[:, None] * 22
        wid = ndi.gaussian_filter1d(rng.normal(0, 1, len(u)), 6)
        self.wid = 1 + 0.30 * wid / (np.abs(wid).max() + 1e-6)
        inside = (np.abs(self.path[:, 0] - cb[0]) < wb * 0.56) & (np.abs(self.path[:, 1] - cb[1]) < hb * 0.56)
        self.inside = inside
        self.n = len(u)
        # drops thrown off the ribbon's sides
        self.drops = [(int(rng.uniform(0.08, 0.95) * self.n), rng.choice([-1, 1]) * rng.uniform(40, 120), rng.uniform(5, 13))
                      for _ in range(int(L / 160) + 3)]
        # the splash: an irregular blot, radial spikes with a bead at their tip, scattered drops
        ang = np.linspace(0, 2 * np.pi, 28, endpoint=False)
        self.blot = 92 * (1 + 0.34 * ndi.gaussian_filter1d(rng.normal(0, 1, 28), 1.2, mode='wrap'))
        self.lobes = [(rng.uniform(0, 2 * np.pi), rng.uniform(40, 85), rng.uniform(30, 55)) for _ in range(5)]
        self.blot_ang = ang
        back = math.atan2(-self.dir[1], -self.dir[0])
        self.spikes = []
        for _ in range(9):
            a_ = rng.uniform(0, 2 * np.pi)
            fwd = 1.0 + 0.7 * max(0.0, math.cos(a_ - back + math.pi))     # thrown further along the travel
            self.spikes.append((a_, rng.uniform(80, 230) * fwd, rng.uniform(14, 26)))
        self.spatter = [(rng.uniform(0, 2 * np.pi), 110 + rng.exponential(120), rng.uniform(3, 10)) for _ in range(18)]
        # the next painting soaks in from the splash
        bx = (self.land[0] - (cb[0] - wb / 2)) / wb
        by = (self.land[1] - (cb[1] - hb / 2)) / hb
        b.soak_seeds = [(float(np.clip(bx, 0.02, 0.98)), float(np.clip(by, 0.02, 0.98)))]
        b.start = self.t_splash
        a.melt = Melt(self, a)

    # ---------------------------------------------------------------- drawing on the frame
    def draw(self, frame, t, cx, cy, z):
        if t < self.t_melt + 0.2:
            return
        if t < self.t0 + 0.6:                            # the pool gathering where the paint runs out
            gr = _ease((t - self.t_melt - 0.2) / (self.t0 - self.t_melt - 0.1)) * (1 - _ease((t - self.t0) / 0.6))
            if gr > 0.01:
                px, py = (self.exit[0] - cx) * z + W / 2, (self.exit[1] - cy) * z + H / 2
                R = 260 * z
                x0, y0 = int(max(0, px - R)), int(max(0, py - R))
                x1, y1 = int(min(W, px + R)), int(min(H, py + R))
                if x1 > x0 and y1 > y0:
                    m = Image.new('L', (x1 - x0, y1 - y0), 0)
                    d = ImageDraw.Draw(m)
                    k = 1.05 * gr * z                    # one irregular puddle, longer along the way out
                    pts = []
                    for a_, r in zip(self.blot_ang, self.blot[::-1]):
                        ca_, sa_ = math.cos(a_), math.sin(a_)
                        along = 1 + 0.45 * max(0.0, ca_ * self.dir[0] + sa_ * self.dir[1])
                        pts.append((px - x0 + ca_ * r * k * along, py - y0 + sa_ * r * k * along))
                    d.polygon(pts, fill=255)
                    self._ink(frame, m, (x0, y0), 1.0, cx, cy, z)
        if t < self.t0:
            return
        scr = lambda p: ((p[..., 0] - cx) * z + W / 2, (p[..., 1] - cy) * z + H / 2)
        # the ribbon
        prog = _ease((t - self.t0) / max(0.2, self.t1 - self.t0))
        head = int(prog * (self.n - 1))
        dry = 1 - (1 - DRY) * _ease((t - self.t1 - 0.3) / 1.6)
        xs, ys = scr(self.path)
        minx, maxx = xs[:head + 1].min() - 200, xs[:head + 1].max() + 200
        miny, maxy = ys[:head + 1].min() - 200, ys[:head + 1].max() + 200
        if t >= self.t_splash - 0.05:
            lx, ly = scr(self.land[None])
            minx, maxx = min(minx, lx[0] - 700 * z), max(maxx, lx[0] + 700 * z)
            miny, maxy = min(miny, ly[0] - 700 * z), max(maxy, ly[0] + 700 * z)
        x0, y0 = int(max(0, minx)), int(max(0, miny))
        x1, y1 = int(min(W, maxx)), int(min(H, maxy))
        if x1 <= x0 or y1 <= y0:
            return
        m = Image.new('L', (x1 - x0, y1 - y0), 0)
        d = ImageDraw.Draw(m)
        mi = Image.new('L', (x1 - x0, y1 - y0), 0)         # the part over the next painting: absorbed with the splash
        di = ImageDraw.Draw(mi)
        if head > 0:
            for i in range(0, head + 1, 1 if z > 0.7 else 2):
                dd = di if (t > self.t1 and self.inside[i]) else d
                frac = i / max(1, head)
                r = TRAIL_W * self.wid[i] * (0.28 + 0.72 * frac ** 1.3) * z
                if t > self.t1:
                    r *= 1 - 0.25 * _ease((t - self.t1) / 1.0)          # the ribbon sinks into the paper
                x, y = xs[i] - x0, ys[i] - y0
                dd.ellipse([x - r, y - r, x + r, y + r], fill=255)
            if t < self.t1 + 0.1:                                       # the wet bead at the head
                r = TRAIL_W * 1.45 * z
                x, y = xs[head] - x0, ys[head] - y0
                d.ellipse([x - r, y - r * 0.9, x + r, y + r * 0.9], fill=255)
            for i, off, rr in self.drops:
                if i <= head:
                    nx, ny = -self.dir[1], self.dir[0]
                    x, y = xs[i] - x0 + nx * off * z, ys[i] - y0 + ny * off * z
                    r = rr * z
                    d.ellipse([x - r, y - r, x + r, y + r], fill=255)
        self._ink(frame, m, (x0, y0), dry if t > self.t1 else 1.0, cx, cy, z)
        # the splash
        if t >= self.t_splash:
            g = _out((t - self.t_splash) / 0.22)
            fade = 1 - _ease((t - self.t_splash - 0.3) / 1.4)
            if fade <= 0.01:
                return
            m, d = mi, di
            lx, ly = scr(self.land[None])
            X, Y = lx[0] - x0, ly[0] - y0
            pts = [(X + math.cos(a_) * r * g * z, Y + math.sin(a_) * r * g * z) for a_, r in zip(self.blot_ang, self.blot)]
            d.polygon(pts, fill=255)
            for a_, r0, rr in self.lobes:
                x, y = X + math.cos(a_) * r0 * g * z, Y + math.sin(a_) * r0 * g * z
                rr *= g * z
                d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=255)
            for a_, L, w in self.spikes:                     # tapered fingers, a bead at the tip
                ca, sa = math.cos(a_), math.sin(a_)
                px, py = -sa, ca
                r0, r1 = 55 * g, L * g
                w0, w1 = w * z, w * 0.25 * z
                d.polygon([(X + ca * r0 * z + px * w0, Y + sa * r0 * z + py * w0), (X + ca * r1 * z + px * w1, Y + sa * r1 * z + py * w1),
                           (X + ca * r1 * z - px * w1, Y + sa * r1 * z - py * w1), (X + ca * r0 * z - px * w0, Y + sa * r0 * z - py * w0)], fill=255)
                rr = w * 0.62 * z
                x, y = X + ca * (r1 + w * 0.9) * z, Y + sa * (r1 + w * 0.9) * z
                d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=255)
            for a_, L, w in self.spatter:
                rr = w * z
                x, y = X + math.cos(a_) * L * g * z, Y + math.sin(a_) * L * g * z
                d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=255)
            self._ink(frame, m, (x0, y0), fade, cx, cy, z)
        elif t > self.t1:
            self._ink(frame, mi, (x0, y0), 1 - _ease((t - self.t1 - 0.3) / 1.4), cx, cy, z)

    def _ink(self, frame, m, org, alpha, cx, cy, z):
        """Wet watercolour ink from a mask: ragged edges and granulation anchored to the board (they
        do not swim as the camera moves), a translucent body and a darker rim where the pigment dries."""
        if alpha <= 0.005:
            return
        bb = m.getbbox()
        if bb is None:
            return
        m = m.crop((max(0, bb[0] - 12), max(0, bb[1] - 12), min(m.width, bb[2] + 12), min(m.height, bb[3] + 12)))
        org = (org[0] + max(0, bb[0] - 12), org[1] + max(0, bb[1] - 12))
        A = np.asarray(m.filter(ImageFilter.GaussianBlur(max(3.0, 7.0 * z))), np.float32) / 255
        h, w = A.shape
        ys, xs = np.mgrid[:h, :w].astype(np.float32)
        wx = (xs + org[0] - W / 2) / z + cx
        wy = (ys + org[1] - H / 2) / z + cy
        nc = ndi.map_coordinates(_NOISE_C, [wy / 6.0, wx / 6.0], order=1, mode='wrap')
        nf = ndi.map_coordinates(_NOISE_F, [wy / 1.5, wx / 1.5], order=1, mode='wrap')
        A = np.clip((A - 0.5 + 0.55 * (nc - 0.5) + 0.12 * (nf - 0.5)) * 4.0 + 0.5, 0, 1)          # ragged, uneven edges
        rim = np.clip(A - ndi.gaussian_filter(A, max(3.0, 7 * z)), 0, 1) * 1.6
        rim = np.clip(rim, 0, 1)
        a = A * (0.66 + 0.18 * rim) * (0.80 + 0.20 * nf) * alpha
        rgb = PIGMENT[None, None] * (1 - 0.18 * rim[..., None]) * (0.92 + 0.16 * nc[..., None])
        im = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), a[..., None] * 255]).astype(np.uint8), 'RGBA')
        frame.alpha_composite(im, org)

    def sound(self):
        sfx('flow', self.t_melt + 0.25, W / 2, dur=self.t1 - self.t_melt - 0.2)
        sfx('splash', self.t_splash, W / 2)


def _tile(sig, seed):
    n = ndi.gaussian_filter(np.random.default_rng(seed).normal(0, 1, (256, 256)), sig, mode='wrap')
    return ((n - n.min()) / (np.ptp(n) + 1e-6)).astype(np.float32)


_NOISE_C = _tile(3.0, 11)
_NOISE_F = _tile(0.8, 12)


def _spline(pts, k=20):
    P = np.array(pts, float)
    P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1:i + 3]
        for u in np.linspace(0, 1, k, endpoint=False):
            out.append(0.5 * (2 * p1 + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u
                              + (-p0 + 3 * p1 - 3 * p2 + p3) * u ** 3))
    out.append(P[-2])
    return np.array(out)


def link(board, keys):
    """Find the travels between paintings in the camera keys and make each one a liquid transition."""
    pool = [e for e in board.entries if not e.look]
    cands = pool + ([board.before[-1]] if board.before else [])

    def nearest(x, y):
        return min(cands, key=lambda e: np.hypot(*(_centre(e) - (x, y))))
    flows = []
    for k0, k1 in zip(keys, keys[1:]):
        if (k1[4] if len(k1) > 4 else 'go') != 'go':
            continue
        a, b = nearest(k0[1], k0[2]), nearest(k1[1], k1[2])
        if a is b or b not in pool:
            continue
        fl = Flow(board, a, b, k0[0], k1[0])
        flows.append(fl)
        board.marks.append(fl)
    board.flows = flows
    return flows
