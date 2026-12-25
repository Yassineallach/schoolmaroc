"""The sample scene: a cottage with a tower, a garden wall that holds the great window, a pond and a path."""
import sys
from multiprocessing import Pool
import numpy as np
from pieces import *

TAU = 2 * np.pi
RX, RZ = 8.9, 7.3
HOUSE = dict(x=-2.5, z=-2.5, w=4.6, d=3.5)
TOWER = np.array([-5.75, 0, -1.9])
POND = np.array([-3.5, 0, 3.5])
PATHS = [[(1.6, 7.4), (1.2, 5.0), (0.5, 3.0), (-0.9, 1.3), (-2.1, 0.2), (-2.2, -0.7)], [(0.5, 3.0), (1.9, 1.7), (3.6, 0.6), (4.3, -0.6)]]
WALL = np.array([(0.35, -4.0), (1.4, -3.0), (2.6, -2.35), (4.3, -2.1), (6.0, -2.35), (7.3, -3.0)])


def soft(x, a, b):
	t = np.clip((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)


def curve(points, step=0.05):
	"""An even walk along a smooth line through the points."""
	p = np.asarray(points, float)
	q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
	out = []
	for i in range(1, len(q) - 2):
		for t in np.linspace(0, 1, 40, endpoint=False):
			out.append(0.5 * (2 * q[i] + (q[i + 1] - q[i - 1]) * t + (2 * q[i - 1] - 5 * q[i] + 4 * q[i + 1] - q[i + 2]) * t ** 2 + (3 * q[i] - q[i - 1] - 3 * q[i + 1] + q[i + 2]) * t ** 3))
	out = np.array(out + [p[-1]])
	d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(out, axis=0), axis=1))])
	s = np.arange(0, d[-1], step)
	return np.stack([np.interp(s, d, out[:, k]) for k in range(out.shape[1])], 1)


WAYS = [curve(p) for p in PATHS]


def rim(a):
	return 1 + 0.05 * np.sin(3 * a + 1) + 0.035 * np.sin(5 * a + 2.2) + 0.02 * np.sin(9 * a)


def pond(x, z):
	"""Below 1 in the water."""
	dx, dz = (x - POND[0]) / 2.15, (z - POND[2]) / 1.5
	a = np.arctan2(dz, dx)
	return np.hypot(dx, dz) / (1 + 0.08 * np.sin(2 * a + 0.6) + 0.05 * np.sin(3 * a))


def trod(x, z):
	return min(np.min(np.hypot(w[:, 0] - x, w[:, 1] - z)) for w in WAYS)


def ground(x, z):
	h = 0.12 * np.sin(x * 0.55 + 0.8) * np.cos(z * 0.6) + 0.07 * np.sin(x * 1.3 + z * 0.9) + 0.35 * soft(-z, -1, 6)
	e = np.hypot(x / RX, z / RZ) / rim(np.arctan2(z / RZ, x / RX))
	h -= 0.45 * soft(e, 0.86, 1.0)
	flat = 0.24
	k = soft(np.maximum(abs(x - HOUSE["x"]) - HOUSE["w"] / 2, abs(z - HOUSE["z"]) - HOUSE["d"] / 2), 1.2, 0.1)
	h = h * (1 - k) + flat * k
	p = pond(x, z)
	h = h * soft(p, 1.0, 1.6) + (-0.02) * (1 - soft(p, 1.0, 1.6))
	return h - 0.55 * soft(p, 1.12, 0.72)


G1, G2, G3 = rgb("7f9c58"), rgb("9ab268"), rgb("b9c07c")
EARTH = rgb("c9b08a")


def turf(x, z):
	t = 0.5 + 0.28 * np.sin(x * 0.9 + 1.2 * np.sin(z * 0.7)) + 0.22 * np.sin(z * 1.4 + x * 0.5)
	c = G1 + (G2 - G1) * np.clip(t * 1.4, 0, 1) + (G3 - G2) * np.clip(t * 1.6 - 0.9, 0, 1)
	w = soft(trod(x, z), 0.62, 0.34)
	c = c + (EARTH - c) * w * 0.9
	p = pond(x, z)
	return c + (rgb("8a7a55") - c) * soft(p, 1.1, 0.95)


def land():
	rings, sides = 46, 120
	v, c, f = [], [], []
	for r in range(rings + 1):
		for s in range(sides):
			a = TAU * s / sides
			k = (r / rings) ** 0.85 * rim(a)
			x, z = np.cos(a) * k * RX, np.sin(a) * k * RZ
			v.append((x, ground(x, z), z))
			c.append(turf(x, z))
	for r in range(rings):
		for s in range(sides):
			a, b = r * sides + s, r * sides + (s + 1) % sides
			f += [(a, b, a + sides), (b, b + sides, a + sides)]
	v = np.array(v)
	e = 0.06
	n = np.array([(-(ground(x + e, z) - ground(x - e, z)) / (2 * e), 1, -(ground(x, z + e) - ground(x, z - e)) / (2 * e)) for x, _, z in v])
	n /= np.linalg.norm(n, axis=1, keepdims=True)
	solid.add(v, n, c, f)
	# The cut through the ground, in soft layers like a cake.
	bands = [(0.0, 1.0, "7b8f45"), (0.12, 1.012, "8a6a48"), (0.5, 0.99, "a07a54"), (0.95, 0.955, "8b7f72"), (1.7, 0.87, "988c7f"), (2.7, 0.7, "82786f"), (3.8, 0.42, "6d655f"), (4.6, 0.1, "5c5652")]
	v, c, f = [], [], []
	for d, w, h in bands:
		for s in range(sides):
			a = TAU * s / sides
			k = rim(a) * w * (1 + (0.035 * np.sin(11 * a + d * 5) + 0.03 * np.sin(17 * a - d * 3)) * min(d, 1))
			x, z = np.cos(a) * rim(a) * RX, np.sin(a) * rim(a) * RZ
			v.append((np.cos(a) * k * RX, ground(x, z) - d * (1 + 0.12 * np.sin(5 * a)), np.sin(a) * k * RZ))
			c.append(rgb(h) * U(0.95, 1.05))
	for r in range(len(bands) - 1):
		for s in range(sides):
			a, b = r * sides + s, r * sides + (s + 1) % sides
			f += [(a, b, a + sides), (b, b + sides, a + sides)]
	v = np.array(v)
	n = np.zeros_like(v)
	for t in f:
		m = np.cross(v[t[1]] - v[t[0]], v[t[2]] - v[t[0]])
		for i in t:
			n[i] += m
	n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
	solid.add(v, n, c, f)
	for _ in range(150):
		a, d = U(0, TAU), U(0.45, 2.6)
		k = rim(a) * np.interp(d, [b[0] for b in bands], [b[1] for b in bands])
		s = U(0.18, 0.5) * (1.25 if d > 1.2 else 0.8)
		x, z = np.cos(a) * rim(a) * RX, np.sin(a) * rim(a) * RZ
		block((np.cos(a) * k * RX, ground(x, z) - d, np.sin(a) * k * RZ), (s * U(1, 1.7), s * U(0.7, 1), s), turned(-a + np.pi / 2 + U(-.3, .3), U(-.2, .2), U(-.25, .25)), pick(["a79b8b", "b5a895", "958a7e", "bba98d"]), bevel=s * 0.28, wobble=s * 0.12)


def pebbles():
	laid = []
	for w in WAYS:
		for _ in range(1800):
			i = rng.integers(len(w))
			x, z = w[i] + rng.normal(0, 0.24, 2)
			if trod(x, z) > 0.5 or pond(x, z) < 1.1 or (x / RX) ** 2 + (z / RZ) ** 2 > 0.96:
				continue
			r = U(0.09, 0.19)
			if any((x - a) ** 2 + (z - b) ** 2 < (r + q) ** 2 * 0.86 for a, b, q in laid):
				continue
			laid.append((x, z, r))
			ball((x, ground(x, z) - 0.012, z), (r * U(0.95, 1.25), r * 0.42, r * U(0.8, 1)), pick(["cfc3ae", "bdb09b", "dcd1bc", "a9a092", "d6bf9d"]), turned(U(0, TAU)), rings=3, sides=8, rough=0.04, half=True)


WOOD = ["8a5f3e", "7c5337", "966a45"]
PALE = ["b98a5c", "c69868", "ad7f54"]
TILE = ["c98468", "d49778", "be7a62", "dba888", "c68a6e", "b87f6a"]
CREAM = rgb("f3e4c6")


def slab(p, n, colour, parts=1):
	n = unit(n)
	if np.dot(np.cross(np.subtract(p[1], p[0]), np.subtract(p[2], p[0])), n) < 0:
		p = p[::-1]
	k = len(p)
	solid.add(p, np.broadcast_to(n, (k, 3)), colour, [(0, i, i + 1) for i in range(1, k - 1)])


def tiles(foot, up, across, long, wide, deep=0.05, colours=TILE, size=(0.3, 0.27), sag=0.0, clip=None):
	"""Rows of tiles up a slope from its left foot. "sag" lets the middle hang."""
	out = unit(np.cross(across, up))
	if out[1] < 0:
		out = -out
	rows = int(np.ceil(long / size[1]))
	for r in range(rows):
		y = r * size[1] + 0.06
		x = -U(0, size[0])
		while x < wide:
			w = size[0] * U(0.82, 1.15)
			a, b = max(x, 0), min(x + w, wide)
			x += w
			if clip:
				lo, hi = clip(y)
				a, b = max(a, lo), min(b, hi)
			if b - a < 0.08:
				continue
			m = (a + b) / 2
			dip = sag * 4 * (m / wide) * (1 - m / wide) * (0.35 + 0.65 * y / long)
			at = foot + across * m + up * (y + U(-.02, .015)) + out * (0.045 + U(0, .012)) - UP * dip
			block(at, (b - a - 0.012, size[1] * 1.34, deep), turned(0, U(.09, .15), U(-.035, .035), np.array([across, up, out])), pick(colours, 0.07), bevel=0.03, wobble=0.012)


def window(at, out, wide, high, shutters=True, box_=True):
	at, out = np.asarray(at, float), unit(out)
	x = np.cross(UP, out)
	A = np.array([x, UP, out])
	p = lambda a, b, c=0.0: at + x * a + UP * b + out * c
	glass.add([p(-wide / 2, 0), p(wide / 2, 0), p(wide / 2, high), p(-wide / 2, high)], np.broadcast_to(out, (4, 3)), rgb("ffcf7a"), [(0, 1, 2), (0, 2, 3)], sway=1.0)
	w = pick(["f0e2c8", "e8d8ba"])
	for a in (-wide / 2, wide / 2):
		block(p(a, high / 2, 0.03), (0.09, high + 0.12, 0.1), A, w, bevel=0.02)
	for b in (0, high):
		block(p(0, b, 0.035), (wide + 0.16, 0.09, 0.11), A, w, bevel=0.02)
	block(p(0, high / 2, 0.02), (0.05, high, 0.05), A, w, bevel=0.012)
	block(p(0, high * 0.55, 0.02), (wide, 0.05, 0.05), A, w, bevel=0.012)
	if shutters:
		for s in (-1, 1):
			for k in range(3):
				block(p(s * (wide / 2 + 0.1 + 0.115 * k), high / 2, 0.05 + 0.012 * k), (0.108, high + U(0, .06), 0.045), turned(-s * 0.1, 0, U(-.015, .015), A), pick(["6fa39a", "7bb0a5", "659a92"]), bevel=0.018)
			for b in (0.22, 0.78):
				block(p(s * (wide / 2 + 0.21), high * b, 0.09), (0.34, 0.06, 0.03), turned(-s * 0.1, base=A), rgb("5a8c84"), bevel=0.01)
	if box_:
		block(p(0, -0.17, 0.17), (wide + 0.22, 0.17, 0.24), A, pick(PALE), bevel=0.03)
		for _ in range(46):
			q = p(U(-wide / 2, wide / 2), U(-.1, .1), U(.06, .3))
			leaf(q, UP + out * U(0, 1) + U(-.7, .7, 3), U(.09, .15), pick(["7da047", "91b257", "6b8f40"]), U(.7, 1), 0.02)
		for _ in range(16):
			q = p(U(-wide / 2, wide / 2), U(.02, .16), U(.1, .34))
			bloom(q, out + UP * 0.7, pick(["f2788c", "ffd9df", "f7b24f", "ffffff"]), U(.05, .075))


def bloom(at, out, colour, r=0.06, sway=0.02):
	out = unit(out + U(-.3, .3, 3))
	x = unit(np.cross(out, (0.2, 0.9, 0.4)))
	y = np.cross(out, x)
	v, f, c = [at + out * r * 0.25], [], [rgb("f6c341")]
	for i in range(10):
		a = TAU * i / 10
		k = r * (1.0 if i % 2 else 0.78)
		v.append(at + (x * np.cos(a) + y * np.sin(a)) * k)
		c.append(colour)
	for i in range(10):
		f.append((0, 1 + i, 1 + (i + 1) % 10))
	c[0] = colour * 0.6 + rgb("f6c341") * 0.4
	leafy.add(v, np.broadcast_to(out, (11, 3)), c, f, sway=sway)


def cottage():
	x0, x1 = HOUSE["x"] - HOUSE["w"] / 2, HOUSE["x"] + HOUSE["w"] / 2
	z0, z1 = HOUSE["z"] - HOUSE["d"] / 2, HOUSE["z"] + HOUSE["d"] / 2
	g, low, high = 0.2, 1.95, 3.35
	t = 0.3
	door = Hole(2.6, 0.5, 0.0, 1.05)
	lights = [Hole(0.95, 0.36, 0.72, 1.42, False), Hole(4.0, 0.3, 0.72, 1.42, False)]
	wall(line((x0, 0, z1), (x1, 0, z1), (0, 0, 1)), HOUSE["w"], low, t, [door] + lights, g)
	side = [Hole(1.75, 0.4, 0.7, 1.4, False)]
	wall(line((x1, 0, z1), (x1, 0, z0), (1, 0, 0)), HOUSE["d"], low, t, side, g)
	wall(line((x0, 0, z0), (x0, 0, z1), (-1, 0, 0)), HOUSE["d"], low, t, (), g)
	for cx, cz in ((x0, z1), (x1, z1), (x1, z0)):
		y, k = 0.0, 0
		while y < low - 0.05:
			ch = U(0.26, 0.33)
			a, b = (0.58, 0.4) if k % 2 else (0.4, 0.58)
			sx, sz = np.sign(cx - HOUSE["x"]), np.sign(cz - HOUSE["z"])
			block((cx - sx * (a / 2 - 0.2), g + y + ch / 2, cz - sz * (b / 2 - 0.2)), (a, ch - 0.02, b), turned(U(-.02, .02)), pick(QUOIN), bevel=0.05)
			y += ch
			k += 1
	# The door, up two worn steps.
	dx, dz = x0 + door.s, z1
	for k in range(5):
		a = (k - 2) * 0.2
		h = door.spring + np.sqrt(max(door.half ** 2 - a * a * 0.8, 0)) - 0.04
		block((dx + a, g + h / 2, dz - 0.03), (0.19, h, 0.07), np.eye(3), pick(["a4623c", "b06d43", "97583a"]), bevel=0.02)
	for b in (0.35, 1.0):
		block((dx - 0.12, g + b, dz + 0.02), (0.7, 0.07, 0.03), np.eye(3), rgb("5b5550"), bevel=0.012)
	ball((dx + 0.32, g + 0.75, dz + 0.05), 0.045, rgb("e0b050"), rings=4, sides=7)
	for i, (w, d) in enumerate(((1.35, 0.85), (1.05, 0.5))):
		block((dx, g - 0.09 + i * 0.1, dz + 0.32 - i * 0.05), (w, 0.13, d), turned(U(-.03, .03)), pick(QUOIN), bevel=0.05)
	for h in lights:
		window((x0 + h.s, g + h.foot, z1 + 0.02), (0, 0, 1), h.half * 2 - 0.06, h.spring - h.foot, False, True)
	window((x1 + 0.02, g + 0.7, z1 - 1.75), (1, 0, 0), 0.74, 0.7, False, True)
	# The upper floor leans out over the stones, in plaster between beams.
	o = 0.2
	X0, X1, Z0, Z1 = x0 - o, x1 + o, z0 - o, z1 + o
	yl, yh = g + low, g + high
	slab([(X0, yl, Z1), (X1, yl, Z1), (X1, yh, Z1), (X0, yh, Z1)], (0, 0, 1), CREAM)
	peak = yh + 1.95
	mz = (Z0 + Z1) / 2
	for x, n in ((X1, 1), (X0, -1)):
		slab([(x, yl, Z1), (x, yl, Z0), (x, yh, Z0), (x, peak, mz), (x, yh, Z1)], (n, 0, 0), CREAM)
	slab([(X0, yl, Z0), (X1, yl, Z0), (X1, yl, Z1), (X0, yl, Z1)], (0, -1, 0), rgb("7c5a3e"))
	for x in np.linspace(X0 + 0.15, X1 - 0.15, 9):
		beam((x, yl - 0.07, Z1 - 0.5), (x, yl - 0.07, Z1 + 0.12), 0.15, 0.15, pick(WOOD), (1, 0, 0))
	beam((X0 - 0.08, yl + 0.09, Z1 + 0.02), (X1 + 0.08, yl + 0.09, Z1 + 0.02), 0.19, 0.14, pick(WOOD))
	beam((X0 - 0.05, yh - 0.05, Z1 + 0.02), (X1 + 0.05, yh - 0.05, Z1 + 0.02), 0.17, 0.13, pick(WOOD))
	posts = np.linspace(X0 + 0.08, X1 - 0.08, 6)
	for x in posts:
		beam((x, yl + 0.1, Z1 + 0.02), (x + U(-.03, .03), yh - 0.05, Z1 + 0.02), 0.16, 0.12, pick(WOOD))
	for a, b in ((0, 1), (5, 4)):
		beam((posts[a], yl + 0.2, Z1 + 0.01), (posts[b], yh - 0.15, Z1 + 0.01), 0.13, 0.09, pick(WOOD))
	for x, n in ((X1, 1), (X0, -1)):
		X = x + 0.02 * n
		beam((X, yl + 0.09, Z1), (X, yl + 0.09, Z0), 0.19, 0.14, pick(WOOD), (n, 0, 0))
		beam((X, yh, Z1), (X, yh, Z0), 0.16, 0.13, pick(WOOD), (n, 0, 0))
		for z in (Z1 - 0.08, mz + 0.62, mz - 0.62, Z0 + 0.08):
			beam((X, yl + 0.1, z), (X, yh, z), 0.16, 0.12, pick(WOOD), (n, 0, 0))
		beam((X, yl + 0.2, Z1 - 0.1), (X, yh - 0.1, mz + 0.7), 0.13, 0.09, pick(WOOD), (n, 0, 0))
		beam((X, yl + 0.2, Z0 + 0.1), (X, yh - 0.1, mz - 0.7), 0.13, 0.09, pick(WOOD), (n, 0, 0))
		beam((X, yh, mz), (X, peak - 0.15, mz), 0.15, 0.12, pick(WOOD), (n, 0, 0))
		beam((X, yh + .85, mz - 1.05), (X, yh + .85, mz + 1.05), 0.14, 0.12, pick(WOOD), (n, 0, 0))
		for s in (-1, 1):
			beam((X + 0.24 * n, yh - 0.36, mz + s * (Z1 - mz + 0.36)), (X + 0.24 * n, peak + 0.02, mz), 0.2, 0.09, pick(PALE), (n, 0, 0))
	for m in ((posts[1] + posts[2]) / 2, (posts[3] + posts[4]) / 2):
		window((m, yl + 0.42, Z1 + 0.03), (0, 0, 1), 0.52, 0.72, True, True)
	window((X1 + 0.03, yl + 0.42, mz), (1, 0, 0), 0.6, 0.72, True, True)
	# A steep roof that has settled a little over the years.
	run = Z1 - mz + 0.42
	rise = peak - yh + 0.38
	length = np.hypot(run, rise)
	wide = X1 - X0 + 0.6
	for s in (1, -1):
		up = np.array([0, rise, -s * run]) / length
		foot = np.array([X0 - 0.3, yh - 0.3, mz + s * run])
		drop = np.array([0, -.16, 0])
		slab([foot, foot + (wide, 0, 0), foot + (wide, 0, 0) + up * length + drop, foot + up * length + drop], np.array([0, run, s * rise]), rgb("8a4f3a"))
		slab([foot - (0, .05, 0), foot + (wide, -.05, 0), foot + (wide, -.05, 0) + up * length, foot - (0, .05, 0) + up * length], -np.array([0, run, s * rise]), rgb("7a583d"))
		tiles(foot, up, np.array([1.0, 0, 0]), length, wide, sag=0.13)
	x = X0 - 0.3
	while x < X1 + 0.3:
		w = U(0.3, 0.38)
		k = (x + w / 2 - X0 + 0.3) / wide
		beam((x, peak + 0.13 - 0.5 * k * (1 - k), mz), (x + w + 0.05, peak + 0.13 - 0.5 * k * (1 - k) + U(-.02, .02), mz), 0.17, 0.26, pick(TILE), (0, 0, 1))
		x += w
	# A dormer looks out of the slope.
	dx = HOUSE["x"] + 0.1
	fz, fy = mz + run * 0.68, yh + 0.3
	slab([(dx - .42, fy, fz), (dx + .42, fy, fz), (dx + .42, fy + .72, fz), (dx, fy + 1.2, fz), (dx - .42, fy + .72, fz)], (0, 0, 1), CREAM)
	for s in (-1, 1):
		slab([(dx + s * .42, fy, fz), (dx + s * .42, fy + .72, fz), (dx + s * .42, fy + .72, fz - 1)], (s, 0, 0), CREAM)
		beam((dx + s * .42, fy - .05, fz + .02), (dx + s * .42, fy + .74, fz + .02), 0.12, 0.1, pick(WOOD))
		up = unit((-s * .6, .62, 0))
		foot = np.array([dx + s * .68, fy + .5, fz + .2])
		slab([foot, foot + (0, 0, -1.3), foot + up * .95 + (0, 0, -1.3), foot + up * .95], (s * .62, .6, 0), rgb("6b4a35"))
		tiles(foot, up, np.array([0, 0, -1.0]), 0.95, 1.4, size=(0.24, 0.22))
	window((dx, fy + .12, fz + .03), (0, 0, 1), 0.46, 0.55, False, False)
	beam((dx - .5, fy - .03, fz + .04), (dx + .5, fy - .03, fz + .04), 0.13, 0.14, pick(WOOD))
	# The chimney, with its two pots.
	cx, cz = X1 - 0.95, mz - 0.45
	y = yh + 0.7
	while y < peak + 0.85:
		ch = U(0.17, 0.23)
		for a, b in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
			block((cx + a * .17 + U(-.02, .02), y + ch / 2, cz + b * .17 + U(-.02, .02)), (U(.32, .36), ch - .015, U(.32, .36)), turned(U(-.03, .03)), pick(STONE), bevel=0.045)
		y += ch
	block((cx, y + .06, cz), (.86, .13, .86), turned(0.03), pick(QUOIN), bevel=0.04)
	for s in (-1, 1):
		tube([(cx + s * .18, y + .1, cz), (cx + s * .18, y + .28, cz), (cx + s * .18, y + .42, cz)], [.13, .1, .125], rgb("cf7750"), 9)
	lantern((dx + 0.78 - 0.1 + 0.36, g + 1.72, z1 + 0.42))


def lantern(at):
	at = np.asarray(at, float)
	beam(at + (0, .2, -.32), at + (0, .2, .02), 0.05, 0.05, rgb("5b5550"), (1, 0, 0))
	glass.add(*lamp_(at), sway=1.0)
	block(at + (0, .1, 0), (.2, .05, .2), np.eye(3), rgb("5b5550"), bevel=.015)
	block(at + (0, -.13, 0), (.17, .04, .17), np.eye(3), rgb("5b5550"), bevel=.012)


def lamp_(at):
	h = Heap()
	ball(at, (.075, .11, .075), rgb("ffd07a"), rings=4, sides=8, heap=h)
	return h.v[0], h.n[0], rgb("ffd07a"), h.f[0]


def tower():
	r, tall, g = 1.18, 4.6, 0.15
	circ = TAU * r
	at = lambda s: (TOWER + np.array([np.cos(s / r), 0, np.sin(s / r)]) * r, np.array([np.cos(s / r), 0, np.sin(s / r)]))
	f = lambda deg: np.radians(deg) * r
	holes = [Hole(f(100), 0.21, 1.1, 1.75), Hole(f(62), 0.24, 3.1, 3.7), Hole(f(125), 0.24, 3.1, 3.7)]
	wall(at, circ, tall, 0.3, holes, g, course=(0.2, 0.29), long=(0.24, 0.44))
	for h in holes:
		p, o = at(h.s)
		q = p - o * 0.08
		x = np.cross(UP, o)
		pts = [q + x * (h.half + .03) * np.cos(a) + UP * (g + h.spring + (h.half + .03) * np.sin(a)) for a in np.linspace(0, np.pi, 9)]
		pts = [q + x * (h.half + .03) + UP * (g + h.foot)] + pts + [q - x * (h.half + .03) + UP * (g + h.foot)]
		glass.add(pts, np.broadcast_to(o, (len(pts), 3)), rgb("ffcf7a"), [(0, i, i + 1) for i in range(1, len(pts) - 1)], sway=1.0)
		block(q + o * .04 + UP * (g + (h.foot + h.spring + h.half) / 2), (.045, h.spring + h.half - h.foot, .04), frame(x, o), rgb("6d5842"), bevel=.01)
		block(q + o * .04 + UP * (g + h.spring - .08), (h.half * 2, .045, .04), frame(x, o), rgb("6d5842"), bevel=.01)
	# A ring of stones on brackets carries the pointed roof.
	n = 22
	for i in range(n):
		a = TAU * i / n
		o = np.array([np.cos(a), 0, np.sin(a)])
		A = frame(np.cross(UP, o), o)
		block(TOWER + o * (r + .2) + UP * (g + tall + .1), (TAU * (r + .2) / n - .015, .2, .42), turned(roll=U(-.03, .03), base=A), pick(QUOIN), bevel=.045)
		if i % 2 == 0:
			block(TOWER + o * (r + .2) + UP * (g + tall - .12), (.15, .2, .26), A, pick(STONE), bevel=.045)
	y0, R, H = g + tall + .16, r + .62, 2.7
	shape = lambda k: R * (1 - k) ** 1.0 + 0.16 * np.sin(np.pi * k) * -1
	rows = 13
	sides = 26
	v, fc = [], []
	for k in np.linspace(0, 1, 8):
		for i in range(sides):
			a = TAU * i / sides
			v.append(TOWER + np.array([np.cos(a) * max(shape(k) - .03, .01), y0 + k * H, np.sin(a) * max(shape(k) - .03, .01)]))
	nn = [unit((p[0] - TOWER[0], .55 * np.hypot(p[0] - TOWER[0], p[2] - TOWER[2]) + .01, p[2] - TOWER[2])) for p in v]
	for j in range(7):
		for i in range(sides):
			a, b = j * sides + i, j * sides + (i + 1) % sides
			fc += [(a, a + sides, b), (b, a + sides, b + sides)]
	solid.add(v, nn, rgb("5b4a48"), fc)
	solid.add([p for p in v[:sides]], np.broadcast_to(-UP, (sides, 3)), rgb("6b4a35"), [(0, i, i + 1) for i in range(1, sides - 1)])
	blue = ["6d8fa6", "7b9db2", "5f8299", "89a9b8", "6a8aa8", "7a94a0"]
	for j in range(rows):
		k0, k1 = j / rows, (j + 1) / rows
		rad = shape(k0 + .01)
		m = max(6, int(TAU * rad / .29))
		up3 = np.array([shape(k1) - shape(k0), H / rows])
		ln = np.hypot(*up3)
		for i in range(m):
			a = TAU * (i + .5 * (j % 2) + U(-.06, .06)) / m
			o = np.array([np.cos(a), 0, np.sin(a)])
			up = unit(o * up3[0] + UP * up3[1])
			x = np.cross(UP, o)
			rr = shape((k0 + k1) / 2) + .03
			block(TOWER + o * rr + UP * (y0 + (k0 + k1) / 2 * H - .02), (TAU * rad / m - .01, ln * 1.36, .05), turned(0, U(.1, .16), U(-.04, .04), np.array([x, up, np.cross(x, up)])), pick(blue, .07), bevel=.03)
	top = TOWER + UP * (y0 + H)
	ball(top + UP * .02, (.11, .14, .11), rgb("e0b050"), rings=5, sides=9)
	tube([top, top + UP * .75], [.028, .02], rgb("5b5550"), 6)
	v = [top + (0.02, .72, 0), top + (.3, .68, .05), top + (.62, .56, -.02), top + (.3, .46, .04), top + (0.02, .42, 0)]
	leafy.add(v, np.broadcast_to((0, .3, 1), (5, 3)), rgb("e2604c"), [(0, 1, 4), (1, 3, 4), (1, 2, 3)], sway=[0, .1, .22, .1, 0])


W2 = np.array([[p[0], 0, p[1]] for p in curve(WALL)])
WD = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(W2, axis=0), axis=1))])


def garden(s):
	s = np.clip(s, 0, WD[-1])
	p = np.array([np.interp(s, WD, W2[:, k]) for k in range(3)])
	d = np.array([np.interp(min(s + .1, WD[-1]), WD, W2[:, k]) - np.interp(max(s - .1, 0), WD, W2[:, k]) for k in range(3)])
	return p, unit(np.cross(unit(d), UP))


MID = WD[np.argmin(np.hypot(W2[:, 0] - 4.3, W2[:, 2] + 2.1))]
GEMS = ["d63a4a", "2f58c8", "f0962c", "23a07a", "8a48c0", "e85f9a", "25a5bd", "a5bf36", "f2c33c"]


def garden_wall():
	hall = Hole(MID, 1.32, 0.55, 2.0)
	g = 0.1
	tall = lambda s: 1.15 + 2.95 * np.exp(-(abs(s - MID) / 1.95) ** 6) * 0.95 + 0.1 * np.sin(s * 1.7) + 0.25 * np.exp(-((s - .3) / .6) ** 2)
	wall(garden, WD[-1], tall, 0.46, [hall], g, coping=True, trim=0.2)
	p, o = garden(MID)
	x = np.cross(UP, o)
	q = lambda a, b, c=0.0: p + x * a + UP * (g + b) + o * c
	inside = lambda a, b: hall.foot < b < hall.top and abs(a) < max(hall.reach(b), 0)
	rows = 7
	step = (hall.top - hall.foot) / rows
	for r in range(rows):
		b0, b1 = hall.foot + r * step, hall.foot + (r + 1) * step
		cols = 5 if r % 2 == 0 else 4
		wide = hall.half * 2 / cols
		if r >= rows - 2:
			cols, wide = 3, hall.reach(b0 + .01) * 2 / 3
		cuts = [-cols * wide / 2 + k * wide for k in range(cols + 1)]
		for k in range(cols):
			lo, hi = [], []
			for t in np.linspace(0, 1, 7):
				b = b0 + (b1 - b0) * t
				w = hall.reach(min(b, hall.top - 1e-3))
				lo.append(q(np.clip(cuts[k], -w, w), b, .02))
				hi.append(q(np.clip(cuts[k + 1], -w, w), b, .02))
			pts = lo + hi
			f = []
			for t in range(6):
				f += [(t, 7 + t, t + 1), (t + 1, 7 + t, 8 + t)]
			glass.add(pts, np.broadcast_to(o, (14, 3)), pick([GEMS[(r * 4 + k * 3 + r // 2) % len(GEMS)]], .06), f, sway=0.0)
			if k:
				w0, w1 = hall.reach(b0), hall.reach(min(b1, hall.top - 1e-3))
				if abs(cuts[k]) < w1:
					beam(q(cuts[k], b0, .03), q(cuts[k], b1, .03), .055, .07, rgb("4a4541"), o)
		if r:
			w = hall.reach(b0)
			beam(q(-w, b0, .03), q(w, b0, .03), .06, .08, rgb("4a4541"), o)
	for i in range(2):
		block(p + o * (.62 + .3 * i) + UP * (g + .1 - i * .13), (3.0 + .4 * i, .2, .5), turned(U(-.02, .02), base=frame(x, o)), pick(QUOIN), bevel=.05)


BARK = ["8f6d4c", "84634a"]


def tree(x, z, size, greens, lean=(0.0, 0.0), puffs=11):
	y = ground(x, z) - .1
	b = np.array([x, y, z])
	top = b + np.array([lean[0], 1.9, lean[1]]) * size
	mid = (b + top) / 2 + U(-.12, .12, 3) * size
	tube([b, b + (0, .2 * size, 0), mid, top], np.array([.3, .2, .15, .1]) * size, pick(BARK), 9)
	for k in range(5):
		a = TAU * k / 5 + U(-.3, .3)
		tube([b + UP * .12 * size, b + np.array([np.cos(a) * .42, .0, np.sin(a) * .42]) * size], np.array([.13, .03]) * size, pick(BARK), 6)
	heart = top + UP * .75 * size
	crowns = [(heart, 1.0 * size)]
	for k in range(puffs):
		a = TAU * k * 0.618
		e = -0.35 + 1.25 * (k + .5) / puffs
		o = np.array([np.cos(a) * np.cos(e), np.sin(e), np.sin(a) * np.cos(e)])
		crowns.append((heart + o * np.array([1.0, .8, 1.0]) * size * U(.82, 1.0), U(.52, .7) * size))
	crowns.append((heart + np.array([U(-.15, .15), .72, U(-.1, .2)]) * size, .66 * size))
	for k in range(3):
		c = crowns[1 + k * 2][0]
		tube([mid, (mid + c) / 2 + UP * .1, c], np.array([.1, .07, .04]) * size, pick(BARK), 6)
	low, mid_, high = (rgb(h) for h in greens)
	bottom, ceil = min(c[1] - r for c, r in crowns), max(c[1] + r for c, r in crowns)
	for i, (c, r) in enumerate(crowns):
		ball(c, r * .88, low * .6 + mid_ * .4, rings=7, sides=12, shade=.72, heap=leafy, sway=.05)
		n = int(300 * (r / .6) ** 2)
		for j in range(n):
			t, h = TAU * j * .618034, 1 - 2 * (j + .5) / n
			o = np.array([np.cos(t) * np.sqrt(1 - h * h), h, np.sin(t) * np.sqrt(1 - h * h)])
			p = c + o * r * U(.88, 1.05)
			if any(np.linalg.norm(p - c2) < r2 * .78 for m, (c2, r2) in enumerate(crowns) if m != i):
				continue
			k = np.clip(.5 * (p[1] - bottom) / (ceil - bottom) + .38 * (o[1] * .5 + .5) + U(-.1, .16), 0, 1)
			col = low + (mid_ - low) * min(k * 2, 1) + (high - mid_) * max(k * 2 - 1, 0)
			away = unit(p - heart)
			leaf(p, unit(o * .75 + away * .5 + U(-.38, .38, 3)), U(.13, .19) * size ** .5, col * U(.95, 1.05), .62 + .38 * k, .06, .35)


def bush(x, z, r, greens, blooms=None):
	low, mid_, high = (rgb(h) for h in greens)
	for k in range(4):
		a = TAU * k / 4 + U(0, 1)
		q = r * U(.62, .85)
		c = np.array([x + np.cos(a) * r * .5, 0, z + np.sin(a) * r * .5])
		c[1] = ground(c[0], c[2]) + q * .55
		ball(c, q * .88, low * .6 + mid_ * .4, rings=6, sides=10, shade=.7, heap=leafy)
		n = int(170 * (q / .4) ** 2)
		for j in range(n):
			t, h = TAU * j * .618034, 1 - 1.55 * (j + .5) / n
			o = np.array([np.cos(t) * np.sqrt(1 - h * h), h, np.sin(t) * np.sqrt(1 - h * h)])
			kk = np.clip(.5 + .5 * o[1] + U(-.2, .15), 0, 1)
			col = low + (mid_ - low) * min(kk * 2, 1) + (high - mid_) * max(kk * 2 - 1, 0)
			p = c + o * q * U(.9, 1.08)
			leaf(p, o + U(-.4, .4, 3), U(.09, .13), col, .62 + .38 * kk, .03, .2)
			if blooms and o[1] > -.1 and rng.random() < .11:
				bloom(p + o * .05, o, pick(blooms), U(.055, .08))


def ivy(where, starts, base, thick, high, greens=("4f7a35", "76a046", "a3bf5c"), blooms=None, holes=()):
	low, mid_, high_ = (rgb(h) for h in greens)
	for s0, tall, wide in starts:
		for _ in range(int(150 * tall * wide)):
			k = U(0, 1) ** .8
			s = s0 + rng.normal(0, wide * (.55 - .3 * k))
			y = k * tall
			if y > high(s) + .1 or any(abs(s - h.s) < h.reach(y, .02) for h in holes):
				continue
			p, o = where(s)
			c = low + (mid_ - low) * U(.3, 1) + (high_ - mid_) * max(U(-.6, .8), 0)
			q = p + o * (thick / 2 + U(.03, .1)) + UP * (base + y)
			leaf(q, o + UP * .35 + U(-.45, .45, 3), U(.12, .19), c, U(.72, 1), .01, .8)
			if blooms and rng.random() < .05:
				bloom(q + o * .07, o, pick(blooms), U(.05, .075))


def fence(points):
	pts = curve(points, .55)
	last = None
	for x, z in pts:
		y = ground(x, z)
		h = U(.72, .82)
		p = np.array([x, y, z])
		block(p + UP * h / 2, (.13, h, .13), turned(U(0, 1), U(-.04, .04), U(-.04, .04)), pick(PALE), bevel=.035)
		if last is not None:
			for f in (.3, .58):
				a, b = last + UP * (f + U(-.03, .03)), p + UP * (f + U(-.03, .03))
				beam(a, b, .1, .06, pick(PALE), np.cross(b - a, UP))
		last = p


def duck(x, z, yaw, size=1.0, y=-.1):
	A = turned(yaw)
	at = np.array([x, y, z])
	p = lambda *k: at + np.array(k) * size @ A
	white, beak = rgb("fbf6ea"), rgb("f0a036")
	ball(p(0, .1, 0), np.array([.15, .12, .23]) * size, white, A, 6, 10)
	ball(p(0, .17, -.2), np.array([.07, .06, .1]) * size, white, turned(0, .5, 0, A), 4, 8)
	for s in (-1, 1):
		ball(p(s * .12, .13, -.02), np.array([.05, .08, .15]) * size, white * .94, A, 4, 8)
		ball(p(s * .062, .385, .215), .016 * size, rgb("2b2622"), A, 3, 6)
	tube([p(0, .14, .13), p(0, .26, .18), p(0, .34, .18)], np.array([.085, .065, .07]) * size, white, 8)
	ball(p(0, .36, .19), .088 * size, white, A, 5, 9)
	ball(p(0, .34, .29), np.array([.045, .02, .06]) * size, beak, A, 4, 7)


def sheep(x, z, yaw, size=1.0):
	A = turned(yaw)
	at = np.array([x, ground(x, z), z])
	p = lambda *k: at + np.array(k) * size @ A
	wool, face = rgb("f6eedd"), rgb("55483f")
	for sx in (-1, 1):
		for sz in (-1, 1):
			tube([p(sx * .13, .3, sz * .17), p(sx * .13, 0, sz * .18)], np.array([.05, .04]) * size, face, 6)
	ball(p(0, .42, 0), np.array([.24, .22, .33]) * size, wool, A, 6, 10)
	for k in range(26):
		t, h = TAU * k * .618, 1 - 1.7 * (k + .5) / 26
		o = np.array([np.cos(t) * np.sqrt(1 - h * h), h, np.sin(t) * np.sqrt(1 - h * h)])
		ball(p(*(np.array([0, .42, 0]) + o * np.array([.22, .2, .31]))), U(.09, .12) * size, wool * U(.96, 1.02), A, 4, 7)
	ball(p(0, .53, .4), np.array([.09, .11, .13]) * size, face, turned(0, -.35, 0, A), 5, 9)
	ball(p(0, .65, .34), np.array([.11, .07, .09]) * size, wool, A, 4, 8)
	for s in (-1, 1):
		ball(p(s * .13, .58, .35), np.array([.07, .025, .04]) * size, face, turned(0, 0, s * -.4, A), 3, 6)
		ball(p(s * .055, .57, .5), .018 * size, rgb("fdf6e8"), A, 3, 6)


def altar(x, z):
	"""One of the small panes to solve, on a stand of three stones."""
	y = ground(x, z)
	ball((x, y - .02, z), (.52, .1, .5), pick(QUOIN), turned(1), rings=3, sides=12, half=True)
	block((x, y + .22, z), (.4, .34, .36), turned(.12), pick(STONE), bevel=.06)
	A = turned(0, .55, 0)
	block((x, y + .5, z), (.72, .1, .62), A, pick(QUOIN), bevel=.04)
	c = np.array([x, y + .5, z])
	cells = ["2f58c8", "2f58c8", "f0962c", "23a07a", "8a48c0", "f0962c", "23a07a", "d63a4a", "d63a4a"]
	for i in range(9):
		a, b = (i % 3 - 1) * .185, (i // 3 - 1) * .165
		q = [c + np.array([a + u * .085, .058, b + w * .075]) @ A for u, w in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
		glass.add(q, np.broadcast_to(A[1], (4, 3)), rgb(cells[i]), [(0, 1, 2), (0, 2, 3)], sway=0.0)


def water_():
	v, c = [(POND[0], -.12, POND[2])], [rgb("6fb9c2")]
	n = 60
	for r in (0.55, 0.8, 1.08):
		for s in range(n):
			a = TAU * s / n
			k = r * (1 + 0.08 * np.sin(2 * a + 0.6) + 0.05 * np.sin(3 * a))
			v.append((POND[0] + np.cos(a) * k * 2.15, -.12, POND[2] + np.sin(a) * k * 1.5))
			c.append(rgb({0.55: "7fc3c8", 0.8: "97d2ce", 1.08: "c8e8d8"}[r]))
	f = [(0, 1 + (s + 1) % n, 1 + s) for s in range(n)]
	for r in range(2):
		for s in range(n):
			a, b = 1 + r * n + s, 1 + r * n + (s + 1) % n
			f += [(a, b, a + n), (b, b + n, a + n)]
	water.add(v, np.broadcast_to(UP, (len(v), 3)), c, f)
	for s in range(30):
		a = TAU * (s + U(-.2, .2)) / 30
		k = 1.08 * (1 + 0.08 * np.sin(2 * a + 0.6) + 0.05 * np.sin(3 * a))
		if rng.random() < .16:
			continue
		x, z = POND[0] + np.cos(a) * k * 2.15, POND[2] + np.sin(a) * k * 1.5
		r = U(.14, .27)
		ball((x, ground(x, z) + .02, z), (r * 1.2, r * .7, r), pick(["b9ad9a", "a89d8c", "cabda6"]), turned(U(0, TAU)), 5, 9, .05)
	for x, z, r in ((-4.6, 3.1, .24), (-4.2, 3.5, .17), (-2.3, 4.3, .22), (-2.6, 4.0, .15), (-4.3, 2.75, .14)):
		a0 = U(0, TAU)
		v = [(x, -.095, z)] + [(x + np.cos(a0 + t) * r, -.095, z + np.sin(a0 + t) * r) for t in np.linspace(.35, TAU, 13)]
		leafy.add(v, np.broadcast_to(UP, (14, 3)), pick(["6f9f4c", "86b259"]), [(0, i + 1, i) for i in range(1, 13)])
	for x, z in ((-4.55, 3.12), (-2.32, 4.28)):
		for r, h, col in ((.1, 0, "f49ab0"), (.07, .03, "fbc3cf")):
			bloom(np.array([x, -.06 + h, z]), UP * 9, rgb(col), r, 0)
	for x, z in ((-5.35, 4.1), (-5.2, 4.35), (-1.55, 3.0), (-1.7, 2.75)):
		for _ in range(12):
			p = np.array([x + U(-.18, .18), 0, z + U(-.18, .18)])
			p[1] = ground(p[0], p[2]) - .05
			blade(p, U(.55, .95), np.array([U(-.2, .2), 0, U(-.2, .2)]), .022, rgb("5d8240"), rgb("a9bd62"), .25)


def free(x, z, more=0.0):
	if np.hypot(x / RX, z / RZ) / rim(np.arctan2(z / RZ, x / RX)) > .985 or pond(x, z) < 1.12:
		return False
	if abs(x - HOUSE["x"]) < HOUSE["w"] / 2 + .14 + more and abs(z - HOUSE["z"]) < HOUSE["d"] / 2 + .14 + more:
		return False
	if np.hypot(x - TOWER[0], z - TOWER[2]) < 1.33 + more or np.min(np.hypot(W2[:, 0] - x, W2[:, 2] - z)) < .28 + more:
		return False
	return not (abs(x - 4.3) < 1.7 and -2.1 < z < -.85)


def meadow(blades, flowers):
	done = 0
	while done < blades:
		a, r = U(0, TAU), np.sqrt(U(0, 1))
		x, z = np.cos(a) * r * rim(a) * RX, np.sin(a) * r * rim(a) * RZ
		d = trod(x, z)
		if not free(x, z) or d < .42 or (d < .62 and rng.random() < .5) or np.hypot(x - 2.7, z - 2.6) < .55:
			continue
		near = 1.0 if free(x, z, .35) else 1.55
		thick = .5 + .5 * np.sin(x * 1.7 + 1) * np.sin(z * 1.9)
		for _ in range(5):
			p = np.array([x + U(-.09, .09), 0, z + U(-.09, .09)])
			p[1] = ground(p[0], p[2]) - .02
			c = turf(p[0], p[2])
			blade(p, U(.09, .16) * (1 + .5 * thick) * near, np.array([U(-.09, .11), 0, U(-.08, .08)]), U(.02, .032), c * .95, np.clip(c * 1.08 + rgb("120f04"), 0, 1), shade=.86)
			done += 1
	beds = [(U(-8, 8), U(-6, 6.5), pick(["ffffff", "f7d154", "f28aa0", "b79be0", "ff9d6b"], 0)) for _ in range(34)]
	for x0, z0, c in beds:
		for _ in range(flowers):
			x, z = x0 + rng.normal(0, .42), z0 + rng.normal(0, .42)
			if not free(x, z) or trod(x, z) < .5:
				continue
			h = U(.16, .3)
			p = np.array([x, ground(x, z), z])
			t = np.array([U(-.05, .05), 0, U(-.05, .05)])
			blade(p, h, t, .012, rgb("5d8240"), rgb("83a34c"), .4)
			bloom(p + UP * h + t, UP + (0, 0, .5), c, U(.05, .075), .4 * h)


GREEN = ("5f8550", "88a860", "bccb82")
GOLD = ("a5804a", "d6aa5c", "f0d488")
ROSE = ("bd7d92", "e5a9b8", "f8d9da")


def build():
	land()
	pebbles()
	cottage()
	tower()
	garden_wall()
	water_()
	tree(6.9, -4.3, 1.25, GREEN, (-.2, .1))
	tree(-7.3, -.3, 1.0, GREEN, (.15, .1), 9)
	tree(7.1, 1.9, .82, ROSE, (-.1, .1), 9)
	tree(2.3, -5.2, 1.0, GOLD, (0, .1), 9)
	bush(.45, -.5, .5, GREEN, ["f2788c", "ffd9df"])
	bush(-5.1, -1.2, .52, GREEN, ["ffffff", "ffe9a8"])
	bush(6.6, -1.2, .55, GREEN, ["b79be0", "e3d4f7"])
	bush(2.2, -1.5, .4, GREEN, ["f7b24f", "fbe08c"])
	bush(-6.9, 2.3, .5, GREEN)
	bush(5.4, 4.3, .5, GREEN, ["f2788c", "ffd9df"])
	r = 1.18
	ring = lambda s: (TOWER + np.array([np.cos(s / r), 0, np.sin(s / r)]) * r, np.array([np.cos(s / r), 0, np.sin(s / r)]))
	ivy(ring, [(np.radians(40) * r, 3.6, .5), (np.radians(80) * r, 2.0, .42), (np.radians(150) * r, 4.2, .55)], .1, .3, lambda s: 4.5, holes=[Hole(np.radians(100) * r, .21, 1.1, 1.75), Hole(np.radians(62) * r, .24, 3.1, 3.7), Hole(np.radians(125) * r, .24, 3.1, 3.7)])
	ivy(garden, [(MID - 2.0, 3.0, .5), (MID + 1.9, 3.3, .55), (MID + 2.9, 1.5, .7), (.9, 1.3, .6)], .05, .46, lambda s: 3.9 if abs(s - MID) < 1.75 else 1.25, blooms=["ffffff", "f7c9d4"], holes=[Hole(MID, 1.32, .55, 2.0)])
	fence([(3.0, 6.3), (4.6, 5.7), (6.2, 4.6), (7.4, 3.2)])
	duck(-3.2, 3.2, .8)
	duck(-3.9, 3.9, 2.2, .9)
	duck(-2.9, 3.75, 1.4, .6)
	sheep(5.2, 2.6, -.9)
	sheep(6.1, 1.3, 2.3, .85)
	altar(2.7, 2.6)
	meadow(int(sys.argv[2]) if len(sys.argv) > 2 else 33000, 9)


TREE = None


def shade(job):
	"""How open the air is around each corner: 14 rays over the half sphere it looks into."""
	from mathutils import Vector
	v, n, seed = job
	r = np.random.default_rng(seed)
	out = np.ones(len(v))
	reach = 1.5
	for i in range(len(v)):
		o = v[i] + n[i] * .012
		got = 0.0
		d = r.normal(size=(14, 3))
		d = d / np.linalg.norm(d, axis=1, keepdims=True) + n[i]
		for q in d:
			hit = TREE.ray_cast(Vector(o), Vector(q), reach)
			got += 1.0 if hit[0] is None else (hit[3] / reach) ** .55
		out[i] = got / 14
	return out


def main(path):
	global TREE
	import bpy  # brings mathutils along
	from mathutils.bvhtree import BVHTree
	build()
	v, n, c, u, f = solid.arrays()
	TREE = BVHTree.FromPolygons(v.tolist(), f.tolist(), all_triangles=True)
	cuts = np.array_split(np.arange(len(v)), 32)
	with Pool(4) as pool:
		u[:, 0] = np.concatenate(pool.map(shade, [(v[k], n[k], j) for j, k in enumerate(cuts)]))
	with open(path, "wb") as out:
		for v, n, c, u, f in ((v, n, c, u, f), leafy.arrays(), glass.arrays(), water.arrays()):
			# Godot shows the side from which the corners run clockwise.
			wrong = np.einsum("ij,ij->i", np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), n[f].sum(1)) > 0
			f = np.where(wrong[:, None], f[:, ::-1], f)
			np.array([len(v), f.size], "<i4").tofile(out)
			for part in (v, n, np.hstack([c, np.ones((len(c), 1))]), u):
				part.astype("<f4").tofile(out)
			f.astype("<i4").tofile(out)
	for name, h in (("solid", len(solid.arrays()[4])), ("leafy", len(leafy.arrays()[4])), ("glass", len(glass.arrays()[4]))):
		print(name, h, "triangles")


if __name__ == "__main__":
	main(sys.argv[1])
