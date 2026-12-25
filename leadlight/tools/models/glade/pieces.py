"""Small pieces laid one by one: stones, tiles, planks, leaves, pebbles. Y is up, as in Godot."""
import numpy as np

rng = np.random.default_rng(7)
U = rng.uniform
UP = np.array([0.0, 1.0, 0.0])


def rgb(h):
	return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def unit(v):
	v = np.asarray(v, float)
	return v / max(np.linalg.norm(v), 1e-9)


def pick(colours, wobble=0.05):
	"""One of the colours, a little lighter or darker and warmer or cooler."""
	c = rgb(colours[rng.integers(len(colours))])
	return np.clip(c * (1 + U(-wobble, wobble)) * (1 + U(-wobble, wobble, 3) * 0.45), 0, 1)


class Heap:
	"""Triangles of one material. The shade is 1 where it is still to be measured with rays."""

	def __init__(self):
		self.v, self.n, self.c, self.u, self.f, self.count = [], [], [], [], [], 0

	def add(self, v, n, c, f, sway=0.0, shade=1.0):
		v = np.asarray(v, float)
		k = len(v)
		self.v.append(v)
		self.n.append(np.asarray(n, float))
		self.c.append(np.broadcast_to(np.asarray(c, float), (k, 3)))
		self.u.append(np.stack([np.broadcast_to(shade, k), np.broadcast_to(sway, k)], 1))
		self.f.append(np.asarray(f, int) + self.count)
		self.count += k

	def arrays(self):
		return [np.concatenate(x) for x in (self.v, self.n, self.c, self.u, self.f)]


solid, leafy, glass, water = Heap(), Heap(), Heap(), Heap()


def _brick():
	corners = [(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
	where = {}
	table = []
	for i, c in enumerate(corners):
		for axis in range(3):
			where[(i, axis)] = len(table)
			table.append((i, axis))
	faces = []

	def poly(idx, out):
		p = [np.array(corners[table[k][0]], float) + 0.5 * np.eye(3)[table[k][1]] * corners[table[k][0]][table[k][1]] for k in idx]
		if np.dot(np.cross(p[1] - p[0], p[2] - p[0]), out) < 0:
			idx = idx[::-1]
		for a in range(1, len(idx) - 1):
			faces.append((idx[0], idx[a], idx[a + 1]))

	for axis in range(3):
		b, d = [a for a in range(3) if a != axis]
		for sgn in (-1, 1):
			ring = []
			for sb, sd in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
				c = [0, 0, 0]
				c[axis], c[b], c[d] = sgn, sb, sd
				ring.append(where[(corners.index(tuple(c)), axis)])
			poly(ring, np.eye(3)[axis] * sgn)
	for axis in range(3):
		b, d = [a for a in range(3) if a != axis]
		for sb in (-1, 1):
			for sd in (-1, 1):
				ends = []
				for s in (-1, 1):
					c = [0, 0, 0]
					c[axis], c[b], c[d] = s, sb, sd
					ends.append(corners.index(tuple(c)))
				poly([where[(ends[0], b)], where[(ends[1], b)], where[(ends[1], d)], where[(ends[0], d)]], np.eye(3)[b] * sb + np.eye(3)[d] * sd)
	for i, c in enumerate(corners):
		poly([where[(i, 0)], where[(i, 1)], where[(i, 2)]], np.array(c, float))
	return np.array(corners, float), np.array(table), np.array(faces)


CORNERS, TABLE, BRICK = _brick()


def block(at, size, axes=np.eye(3), colour=(1, 1, 1), bevel=0.035, wobble=0.012, heap=solid, **more):
	"""A box with worn edges whose corners are all a little off. The rows of axes are its own x, y and z."""
	half = np.asarray(size, float) / 2
	corner = CORNERS * half + U(-wobble, wobble, (8, 3))
	b = np.minimum(bevel, half * 0.7)
	i, axis = TABLE[:, 0], TABLE[:, 1]
	inward = -CORNERS[i] * b
	inward[np.arange(24), axis] = 0
	local = corner[i] + inward
	n = CORNERS[i] * 0.42
	n[np.arange(24), axis] = CORNERS[i, axis]
	n /= np.linalg.norm(n, axis=1, keepdims=True)
	axes = np.asarray(axes, float)
	heap.add(np.asarray(at) + local @ axes, n @ axes, colour, BRICK, **more)


def turned(yaw=0.0, pitch=0.0, roll=0.0, base=np.eye(3)):
	cy, sy, cp, sp, cr, sr = np.cos(yaw), np.sin(yaw), np.cos(pitch), np.sin(pitch), np.cos(roll), np.sin(roll)
	ry = np.array([[cy, 0, -sy], [0, 1, 0], [sy, 0, cy]])
	rx = np.array([[1, 0, 0], [0, cp, sp], [0, -sp, cp]])
	rz = np.array([[cr, sr, 0], [-sr, cr, 0], [0, 0, 1]])
	return rz @ rx @ ry @ base


def frame(along, out):
	"""Axes with x along a wall, y up and z out of it."""
	x = unit(along)
	z = unit(np.asarray(out, float) - x * np.dot(out, x))
	return np.array([x, np.cross(z, x), z])


def beam(a, b, wide, deep, colour, out=(0, 0, 1), **more):
	a, b = np.asarray(a, float), np.asarray(b, float)
	block((a + b) / 2, (np.linalg.norm(b - a), wide, deep), frame(b - a, out), colour, bevel=0.028, wobble=0.016, **more)


def ball(at, radii, colour, axes=np.eye(3), rings=5, sides=9, rough=0.0, half=False, heap=solid, **more):
	"""A pebble, a puff or a head. A half one has no underside."""
	radii = np.broadcast_to(np.asarray(radii, float), 3)
	v = []
	top = np.pi / 2 if half else np.pi
	for r in range(rings + 1):
		a = top * r / rings
		for s in range(sides):
			t = 2 * np.pi * (s + 0.5 * (r % 2)) / sides
			v.append((np.sin(a) * np.cos(t), np.cos(a), np.sin(a) * np.sin(t)))
	v = np.array(v)
	n = v / radii
	n /= np.linalg.norm(n, axis=1, keepdims=True)
	f = []
	for r in range(rings):
		for s in range(sides):
			a, b = r * sides + s, r * sides + (s + 1) % sides
			c, d = a + sides, b + sides
			if r % 2:
				f += [(a, b, d), (a, d, c)]
			else:
				f += [(a, b, c), (b, d, c)]
	bump = 1 + (U(-rough, rough, (len(v), 1)) if rough else 0)
	axes = np.asarray(axes)
	heap.add(np.asarray(at) + (v * radii * bump) @ axes, n @ axes, colour, f, **more)


def tube(points, radii, colour, sides=7, heap=solid, **more):
	points = np.asarray(points, float)
	v, n = [], []
	for i, p in enumerate(points):
		d = unit(points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)])
		x = unit(np.cross(d, (0.3, 0.2, 1.0)))
		z = np.cross(d, x)
		for s in range(sides):
			t = 2 * np.pi * s / sides
			o = np.cos(t) * x + np.sin(t) * z
			v.append(p + o * radii[i])
			n.append(o)
	f = []
	for i in range(len(points) - 1):
		for s in range(sides):
			a, b = i * sides + s, i * sides + (s + 1) % sides
			f += [(a, a + sides, b), (b, a + sides, b + sides)]
	heap.add(v, n, colour, f, **more)


def leaf(at, out, size, colour, shade=1.0, sway=0.0, droop=0.0):
	"""One folded leaf that looks out along the given way."""
	out = unit(out)
	side = unit(np.cross(out, U(-1, 1, 3)))
	tip = np.cross(side, out) - UP * droop
	tip = unit(tip)
	at = np.asarray(at, float)
	v = [at - tip * size * 0.5, at + side * size * 0.32 + out * size * 0.1, at + tip * size * 0.62, at - side * size * 0.32 + out * size * 0.1]
	leafy.add(v, np.broadcast_to(out, (4, 3)), colour, [(0, 1, 2), (0, 2, 3)], sway=sway, shade=shade)


def blade(at, height, lean, wide, low, high, sway=1.0, shade=0.75):
	t = U(0, 2 * np.pi)
	side = np.array([np.cos(t), 0, np.sin(t)]) * wide
	at = np.asarray(at, float)
	mid = at + UP * height * 0.55 + lean * 0.35
	v = [at - side, at + side, mid - side * 0.75, mid + side * 0.75, at + UP * height + lean]
	n = np.broadcast_to(unit(UP + lean * 0.4), (5, 3))
	c = [low, low, low * 0.5 + high * 0.5, low * 0.5 + high * 0.5, high]
	leafy.add(v, n, c, [(0, 1, 2), (1, 3, 2), (2, 3, 4)], sway=np.array([0, 0, 0.35, 0.35, 1.0]) * sway * height, shade=np.array([shade, shade, 0.95, 0.95, 1.0]))


class Hole:
	"""An opening in a wall: its middle along the wall, half its width, its foot, and where its arch begins."""

	def __init__(self, s, half, foot, spring, arch=True):
		self.s, self.half, self.foot, self.spring, self.arch = s, half, foot, spring, arch
		self.top = spring + (half if arch else 0)

	def reach(self, y, more=0.0):
		h = self.half + more
		if y < self.foot - more or y > self.spring + (h if self.arch else more):
			return 0.0
		return h if y < self.spring or not self.arch else np.sqrt(max(h * h - (y - self.spring) ** 2, 0))


STONE = ["cdb894", "d8c6a4", "c2ab88", "b9a78d", "d3b897", "c9bda6", "bfa98f", "dccbb0"]
QUOIN = ["dccfb6", "e2d5bd", "d2c3a8"]
MORTAR = rgb("8d7a62")


def wall(where, length, tall, thick, holes=(), base=0.0, colours=STONE, course=(0.2, 0.3), long=(0.28, 0.56), coping=False, quoins=(), trim=0.19):
	"""Courses of stones along a line. "where" gives the place and the way out for a distance along it."""
	high = tall if callable(tall) else (lambda s: tall)
	cell = 0.2
	for a in range(int(np.ceil(length / cell))):
		for b in range(int(6 / cell)):
			s0, s1, y0, y1 = a * cell, min((a + 1) * cell, length), b * cell, (b + 1) * cell
			m, y = (s0 + s1) / 2, (y0 + y1) / 2
			if y > high(m) - 0.08 or any(abs(m - h.s) < h.reach(y, 0.05) for h in holes):
				continue
			for side in (-1, 1):
				q = []
				for s, yy in ((s0, y0), (s1, y0), (s1, y1), (s0, y1)):
					p, o = where(s)
					q.append(p + o * side * (thick / 2 - 0.05) + UP * (base + yy))
				solid.add(q, np.broadcast_to(where(m)[1] * side, (4, 3)), MORTAR, [(0, 1, 2), (0, 2, 3)] if side > 0 else [(0, 2, 1), (0, 3, 2)])
	y = 0.0
	while y < 7:
		ch = U(*course)
		s = -U(0, long[0])
		some = False
		while s < length:
			w = U(*long)
			a, b = max(s, 0.0), min(s + w, length)
			s += w
			mid = y + ch / 2
			if mid > high((a + b) / 2):
				continue
			some = True
			spans = [(a, b)]
			for h in holes:
				r = h.reach(mid, trim)
				if r > 0:
					spans = [p for e in spans for p in ((e[0], min(e[1], h.s - r)), (max(e[0], h.s + r), e[1])) if p[1] > p[0]]
			for a, b in spans:
				if b - a < 0.09:
					continue
				p, o = where((a + b) / 2)
				e = where((a + b) / 2 + 0.05)[0] - where((a + b) / 2 - 0.05)[0]
				block(p + UP * (base + mid) + o * U(-0.018, 0.018), (b - a - 0.022, ch - 0.022, thick + U(-0.02, 0.05)), turned(U(-.02, .02), U(-.02, .02), U(-.025, .025), frame(e, o)), pick(colours), bevel=0.045)
		y += ch
		if not some:
			break
	if coping:
		s = 0.0
		while s < length:
			w = U(0.32, 0.5)
			m = min(s + w / 2, length)
			p, o = where(m)
			e = where(m + 0.05)[0] - where(m - 0.05)[0]
			slope = np.arctan2(high(m + 0.12) - high(m - 0.12), 0.24)
			block(p + UP * (base + high(m) + 0.05), (w - 0.02, U(0.15, 0.2), thick + 0.14), turned(U(-.05, .05), U(-.05, .05), slope + U(-.05, .05), frame(e, o)), pick(QUOIN), bevel=0.06)
			s += w
	for h in holes:
		surround(where, h, thick + 0.09, base)


def surround(where, h, deep, base, colours=QUOIN):
	y = h.foot
	while y < h.spring - 0.04:
		ch = min(U(0.24, 0.34), h.spring - y)
		for side in (-1, 1):
			wide = U(0.2, 0.3)
			p, o = where(h.s + side * (h.half + wide / 2 - 0.02))
			e = where(h.s + 0.05)[0] - where(h.s - 0.05)[0]
			block(p + UP * (base + y + ch / 2), (wide, ch - 0.02, deep), turned(roll=U(-.02, .02), base=frame(e, o)), pick(colours), bevel=0.045)
		y += ch
	p, o = where(h.s)
	x = unit(where(h.s + 0.05)[0] - where(h.s - 0.05)[0])
	if h.arch:
		n = max(5, int(np.pi * h.half / 0.27) | 1)
		for i in range(n):
			a = np.pi * (i + 0.5) / n
			key = i == n // 2
			r = h.half + (0.17 if key else 0.13)
			c = p + x * np.cos(a) * r + UP * (base + h.spring + np.sin(a) * r)
			block(c, (np.pi * (h.half + 0.1) / n - 0.012, 0.34 if key else U(0.24, 0.29), deep + (0.05 if key else 0)), frame(-x * np.sin(a) + UP * np.cos(a), o) * np.array([[1], [1], [1]]), pick(colours), bevel=0.04)
	else:
		block(p + UP * (base + h.top + 0.09), (h.half * 2 + 0.42, 0.2, deep), frame(x, o), pick(colours), bevel=0.05)
	if h.foot > 0.2:
		block(p + UP * (base + h.foot - 0.07) + o * 0.03, (h.half * 2 + 0.4, 0.15, deep + 0.12), frame(x, o), pick(colours), bevel=0.045)


def line(a, b, out):
	a, b, out = (np.asarray(k, float) for k in (a, b, out))
	d = unit(b - a)
	return lambda s: (a + d * s, out)
