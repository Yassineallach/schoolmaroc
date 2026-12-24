class_name Gothic
## Old stonework for the night islands: pointed arches, chapels with lit leadlights, arcades and spires.
## Walls lie in the plane of x and y of a transform, and look along its z.

const PALE := Color("e2dad2")
const PANES: Array[Color] = [Color("ffe9b8"), Color("ffd890"), Color("fff2d2"), Color("ff9a6a"), Color("7fc4ff"), Color("a88cff"), Color("6fe0c0"), Color("ff7f9c")]

var _kits: Dictionary
var _rng := RandomNumberGenerator.new()


## The islands with such ruins.
static func on(island: int) -> bool:
	return Quarters.OF.has(island) and not Town.on(island)


func _init(kits: Dictionary, luck: int) -> void:
	_kits = kits
	_rng.seed = luck


## Builds one of the kinds that tools/settle.gd places.
func build(v: Dictionary, at: Transform3D) -> void:
	match v.style:
		"chapel":
			chapel(at, v.span, v.tall)
		"spire":
			spire(at, v.span.x / 2 - 0.15, v.tall)
		"arch":
			arch(at, v.tall)
		"arcade":
			arcade(at, v.span.x, v.tall)


func _stone() -> Color:
	return PALE.darkened(_rng.randf() * 0.16)


func _box(at: Transform3D, foot: Vector3, size: Vector3, colour: Color, taper := 1.0, kit := "dressed") -> void:
	(_kits[kit] as MeshKit).box(at * foot, size, colour, -at.basis.get_euler().y, taper)


## A flat stone with four corners, as thick as from "back" to "front". "edges" are the sides one can see, each by its first corner.
func _slab(at: Transform3D, c: Array[Vector2], back: float, front: float, colour: Color, kit := "dressed", edges := [0, 1, 2, 3]) -> void:
	var to: MeshKit = _kits[kit]
	var mid := (c[0] + c[1] + c[2] + c[3]) / 4
	for z: float in [back, front]:
		to.face(c.map(func(p: Vector2) -> Vector3: return at * Vector3(p.x, p.y, z)), at.basis.z * (z - (back + front) / 2), colour)
	for k: int in edges:
		var a := c[k]
		var b := c[(k + 1) % 4]
		var out := (a + b) / 2 - mid
		to.face([at * Vector3(a.x, a.y, back), at * Vector3(b.x, b.y, back), at * Vector3(b.x, b.y, front), at * Vector3(a.x, a.y, front)],
				at.basis * Vector3(out.x, out.y, 0), colour.darkened(0.06))


## Half the width of a pointed opening at a height above its spring. "more" widens it to the outside of a ring.
static func _open(half: float, up: float, more := 0.0) -> float:
	if up <= 0:
		return half + more
	return maxf(0.0, sqrt(maxf(0.0, pow(half * 2 + more, 2) - up * up)) - half)


## A point on the right half of a ring: 0 at the spring and 1 at the tip.
static func _bend(half: float, more: float, k: float) -> Vector2:
	var angle := k * acos(half / (half * 2 + more))
	return Vector2(cos(angle), sin(angle)) * (half * 2 + more) - Vector2(half, 0)


## The stones round a pointed opening. "left" and "right" say how far up each side still stands, 1 for all of it.
func _ring(at: Transform3D, mid: float, half: float, sill: float, spring: float, inner: float, outer: float, deep: float, left := 1.0, right := 1.0) -> void:
	var jamb := maxi(1, roundi((spring - sill) / 0.42))
	const N := 6
	for side: int in [-1, 1]:
		var whole := left if side < 0 else right
		for k in jamb + N:
			if float(k) / (jamb + N) >= whole:
				break
			var p: Array[Vector2] = []
			var wide := outer + (0.07 if k % 2 else 0.0)
			if k < jamb:
				var low := lerpf(sill, spring, float(k) / jamb)
				var high := lerpf(sill, spring, (k + 1.0) / jamb)
				p = [Vector2(half + inner, low), Vector2(half + wide, low), Vector2(half + wide, high), Vector2(half + inner, high)]
			else:
				var k0 := float(k - jamb) / N
				var k1 := float(k - jamb + 1) / N
				p = [_bend(half, inner, k0), _bend(half, wide, k0), _bend(half, wide, k1), _bend(half, inner, k1)]
				for j in 4:
					p[j].y += spring
			for j in 4:
				p[j].x = mid + p[j].x * side
			# Joints show only where a stone stands out from the next, or where the arch breaks off.
			var last := (k + 1.0) / (jamb + N) >= whole and whole < 1.0
			_slab(at, p, -deep / 2, deep / 2, _stone(), "dressed", [0, 1, 2, 3] if k % 2 or last else [1, 3])


## Glass in a pointed opening, in bands of small panes that shine from within.
func _glaze(at: Transform3D, mid: float, half: float, sill: float, spring: float, z: float, plain: bool) -> void:
	var light: MeshKit = _kits.light if plain else _kits.glass
	var top := spring + half * sqrt(3.0)
	var rows := maxi(2, roundi((top - sill) / 0.36))
	for row in rows:
		var y0 := lerpf(sill, top, float(row) / rows)
		var y1 := lerpf(sill, top, (row + 1.0) / rows)
		var w0 := _open(half, y0 - spring)
		var w1 := _open(half, y1 - spring)
		for col in 4:
			var a := col / 2.0 - 1.0
			var b := (col + 1) / 2.0 - 1.0
			var hue := PANES[_rng.randi() % (3 if plain else PANES.size())]
			for s: int in [-1, 1]:
				light.face([at * Vector3(mid + w0 * a, y0, z), at * Vector3(mid + w0 * b, y0, z), at * Vector3(mid + w1 * b, y1, z), at * Vector3(mid + w1 * a, y1, z)], at.basis.z * s, hue)


## Stone bars before the glass: a post, two small arches and a ring in the tip.
func _tracery(at: Transform3D, mid: float, half: float, sill: float, spring: float, z: float) -> void:
	var kit: MeshKit = _kits.dressed
	var hue := PALE.darkened(0.08)
	_box(at, Vector3(mid, sill, z), Vector3(0.08, spring - sill + half * 0.3, 0.1), hue)
	for s: int in [-1, 1]:
		for side: int in [-1, 1]:
			for k in 4:
				var a := _bend(half / 2, 0.0, k / 4.0)
				var b := _bend(half / 2, 0.0, (k + 1) / 4.0)
				kit.rod(at * Vector3(mid + s * half / 2 + a.x * side, spring + a.y, z), at * Vector3(mid + s * half / 2 + b.x * side, spring + b.y, z), 0.04, hue, 4)
	var hub := at * Vector3(mid, spring + half * 1.02, z)
	var r := half * 0.36
	kit.torus(hub, at.basis.x * r, at.basis.y * r, 0.045, hue, 10, 4)
	for k in 6:
		var way := at.basis * Vector3(cos(TAU * k / 6), sin(TAU * k / 6), 0)
		kit.rod(hub, hub + way * r, 0.025, hue, 4)


## Wall from x0 to x1 round pointed openings of [mid, half, sill, spring]. "top" gives its height at x.
func _wall(at: Transform3D, x0: float, x1: float, holes: Array, top: Callable, deep: float, colour: Color) -> void:
	var cuts: Array[float] = [x0, x1]
	for h: Array in holes:
		for k in 7:
			cuts.append(h[0] + h[1] * (k / 3.0 - 1.0))
	var n := maxi(1, roundi((x1 - x0) / 0.7))
	for k in n:
		cuts.append(lerpf(x0, x1, float(k) / n))
	cuts.append((x0 + x1) / 2)
	cuts.sort()
	for k in cuts.size() - 1:
		var edges := [2] + ([3] if k == 0 else []) + ([1] if k == cuts.size() - 2 else [])
		var a := cuts[k]
		var b := cuts[k + 1]
		if b - a < 0.02:
			continue
		var foot_a := 0.0
		var foot_b := 0.0
		for h: Array in holes:
			var mid: float = (a + b) / 2 - h[0]
			if absf(mid) < h[1]:
				if h[2] > 0:
					_slab(at, [Vector2(a, 0), Vector2(b, 0), Vector2(b, h[2]), Vector2(a, h[2])], -deep / 2, deep / 2, colour, "dressed", edges)
				foot_a = h[3] + sqrt(maxf(0.0, 4 * h[1] * h[1] - pow(absf(a - h[0]) + h[1], 2)))
				foot_b = h[3] + sqrt(maxf(0.0, 4 * h[1] * h[1] - pow(absf(b - h[0]) + h[1], 2)))
		var top_a: float = top.call(a)
		var top_b: float = top.call(b)
		if top_a > foot_a or top_b > foot_b:
			_slab(at, [Vector2(a, foot_a), Vector2(b, foot_b), Vector2(b, maxf(top_b, foot_b)), Vector2(a, maxf(top_a, foot_a))], -deep / 2, deep / 2, colour, "dressed", edges)


## A pier in three steps with a pinnacle on it.
func _buttress(at: Transform3D, x: float, z: float, tall: float, wide := 0.46) -> void:
	var y := -0.1
	for k in 3:
		var high: float = tall * [0.4, 0.34, 0.26][k]
		var size := Vector3(wide - 0.07 * k, high, wide * 1.7 - 0.2 * k)
		_box(at, Vector3(x, y, z), size, _stone())
		y += high
		_box(at, Vector3(x, y - 0.05, z), Vector3(size.x + 0.1, 0.12, size.z + 0.1), PALE.lightened(0.1), 0.82)
	_pinnacle(at, Vector3(x, y, z), wide * 0.62)


func _pinnacle(at: Transform3D, foot: Vector3, wide: float) -> void:
	_box(at, foot, Vector3(wide, wide * 1.3, wide), _stone())
	_box(at, foot + Vector3(0, wide * 1.3, 0), Vector3(wide * 1.3, 0.07, wide * 1.3), PALE.lightened(0.1))
	_box(at, foot + Vector3(0, wide * 1.3 + 0.07, 0), Vector3(wide * 0.9, wide * 2.6, wide * 0.9), _stone(), 0.08)
	_box(at, foot + Vector3(0, wide * 3.6, 0), Vector3(0.12, 0.12, 0.12), IslandBuilder.BRASS)


## The front of a chapel with a great window. What is behind it still has its roof, or is a ruin.
func chapel(at: Transform3D, span: Vector2, tall: float) -> void:
	var wide := span.x - 0.5
	var front := at.translated_local(Vector3(0, 0, span.y / 2 - 0.45))
	var eave := tall * 0.6
	var half := minf(wide * 0.27, 0.95)
	var sill := 0.75
	var spring := eave * 0.72
	var gable := func(x: float) -> float: return eave + (tall - eave) * (1.0 - absf(x) / (wide / 2))
	var side := wide / 2 - (wide / 2 - half) / 2 + 0.02
	var slit := (wide / 2 - half) * 0.22
	_wall(front, -wide / 2, wide / 2, [[0.0, half, sill, spring], [-side, slit, sill + 0.3, spring * 0.72], [side, slit, sill + 0.3, spring * 0.72]], gable, 0.42, PALE.darkened(0.05))
	_ring(front, 0, half, sill, spring, 0.0, 0.2, 0.62)
	_ring(front, 0, half, sill, spring, -0.09, 0.02, 0.46)
	_glaze(front, 0, half, sill, spring, 0.02, _rng.randf() < 0.4)
	_tracery(front, 0, half, sill, spring, 0.12)
	_box(front, Vector3(0, sill - 0.12, 0.1), Vector3(half * 2 + 0.5, 0.14, 0.6), PALE.lightened(0.1))
	for s: int in [-1, 1]:
		_glaze(front, s * side, slit, sill + 0.3, spring * 0.72, 0.02, true)
		_buttress(front, s * (wide / 2 + 0.05), 0.12, eave * 1.05)
		# Coping stones climb the gable.
		for k in 6:
			var x0 := wide / 2 * (1.0 - k / 6.0) + 0.05
			var x1 := wide / 2 * (1.0 - (k + 1) / 6.0)
			var y0: float = gable.call(x0) - 0.02
			var y1: float = gable.call(x1)
			_slab(front, [Vector2(s * x0, y0), Vector2(s * x1, y1), Vector2(s * x1, y1 + 0.16), Vector2(s * x0, y0 + 0.16)], -0.3, 0.3, _stone().lightened(0.06))
	_box(front, Vector3(0, -0.1, 0), Vector3(wide + 0.2, 0.36, 0.66), PALE.darkened(0.12))
	_pinnacle(front, Vector3(0, tall + 0.05, 0), 0.2)
	var long := span.y - 0.7
	var whole := _rng.randf() < 0.5
	var low := eave * 0.8
	for s: int in [-1, 1]:
		var n := maxi(2, roundi(long / 0.5))
		for k in n:
			var high := low if whole else low * maxf(0.18, 1.0 - (k + _rng.randf() * 1.4) / n)
			_box(at, Vector3(s * (wide / 2 - 0.2), -0.1, span.y / 2 - 0.65 - (k + 0.5) * long / n), Vector3(0.36, high + 0.1, long / n + 0.01), _stone())
	if whole:
		var back := -span.y / 2 + 0.05
		var rise := (tall - eave) * 0.78
		_wall(at.translated_local(Vector3(0, 0, back + 0.15)), -wide / 2, wide / 2, [], func(x: float) -> float: return low + rise * (1.0 - absf(x) / (wide / 2)), 0.3, PALE.darkened(0.08))
		for s: int in [-1, 1]:
			var eaves := Vector2(s * (wide / 2 + 0.14), low - 0.1)
			_slab(at, [eaves, Vector2(0, low + rise), Vector2(0, low + rise + 0.14), eaves + Vector2(0, 0.14)], back - 0.05, span.y / 2 - 0.62, IslandBuilder.SLATE, "slate")
	else:
		for k in 4:
			var size := _rng.randf_range(0.22, 0.4)
			_box(at, Vector3(_rng.randf_range(-0.3, 0.3) * wide, -0.05, _rng.randf_range(-0.42, 0.1) * span.y), Vector3(size * 1.4, size, size), _stone())


## A slender tower of eight sides under a tall roof of slate.
func spire(at: Transform3D, r: float, tall: float) -> void:
	var kit: MeshKit = _kits.dressed
	var foot := at.origin
	var turn := -at.basis.get_euler().y + PI / 8
	kit.lathe(foot, [Vector2(r * 1.2, -0.1), Vector2(r * 1.2, 0.3), Vector2(r * 1.04, 0.46)], PALE.darkened(0.12), 8, false, turn)
	kit.lathe(foot, [Vector2(r, 0.3), Vector2(r * 0.94, tall)], PALE.darkened(0.03), 8, false, turn)
	for y: float in [tall * 0.42, tall * 0.94]:
		kit.lathe(foot + Vector3(0, y, 0), [Vector2(r * 0.95, -0.1), Vector2(r * 1.12, 0.0), Vector2(r * 1.12, 0.1), Vector2(r * 0.93, 0.2)], PALE.lightened(0.08), 8, false, turn)
	# The faces of eight sides lie closer in than its corners.
	var face := r * cos(PI / 8)
	for side in 8:
		var way := Transform3D(at.basis * Basis(Vector3.UP, side * PI / 4), foot)
		if side % 2 == 0:
			for part: Array in [[0.5, 0.34, 0.98], [0.12, 0.2, 0.97]]:
				var wall := way.translated_local(Vector3(0, tall * part[0], face * part[2] - 0.05))
				var spring: float = tall * part[1] * 0.62
				_glaze(wall, 0, r * 0.2, 0.0, spring, 0.07, true)
				_ring(wall, 0, r * 0.2, 0.0, spring, 0.0, 0.09, 0.24)
		else:
			_pinnacle(way, Vector3(0, tall + 0.05, r * 0.92), r * 0.24)
	var top := foot + Vector3(0, tall + 0.1, 0)
	var rise := r * 3.4
	_kits.slate.lathe(top, [Vector2(r * 0.96, 0.0), Vector2(r * 0.6, rise * 0.32), Vector2(0.03, rise)], IslandBuilder.SLATE, 8, false, turn)
	kit.lathe(top + Vector3(0, rise, 0), [Vector2(0.03, -0.1), Vector2(0.03, 0.4)], IslandBuilder.BRASS, 6)
	kit.lathe(top + Vector3(0, rise + 0.4, 0), [Vector2(0.0, -0.1), Vector2(0.1, 0.0), Vector2(0.0, 0.1)], IslandBuilder.BRASS, 6)


## A pointed arch that stands alone, with one side fallen in some places.
func arch(at: Transform3D, tall: float) -> void:
	var half := tall * 0.24
	var spring := tall - half * sqrt(3.0) - 0.4
	var gone := _rng.randf() < 0.55
	var right := _rng.randf_range(0.3, 0.6) if gone else 1.0
	_ring(at, 0, half, 0, spring, 0.0, 0.36, 0.56, 1.0, right)
	_ring(at, 0, half, 0, spring, -0.1, 0.04, 0.36, 1.0, right)
	for s: int in [-1, 1]:
		_box(at, Vector3(s * (half + 0.2), -0.1, 0), Vector3(0.62, 0.42, 0.8), PALE.darkened(0.1))
	_buttress(at, -half - 0.5, 0, spring * 1.05, 0.36)
	if gone:
		for k in 3:
			var size := _rng.randf_range(0.2, 0.36)
			_box(at, Vector3(half * _rng.randf_range(0.4, 1.4), -0.06, _rng.randf_range(-0.5, 0.5)), Vector3(size * 1.3, size, size), _stone())
	else:
		_buttress(at, half + 0.5, 0, spring * 1.05, 0.36)


## A row of pointed arches under a parapet. One end has fallen.
func arcade(at: Transform3D, long: float, tall: float) -> void:
	var n := maxi(2, roundi(long / 1.75))
	var step := long / n
	var half := step / 2 - 0.28
	var spring := tall - half * sqrt(3.0) - 0.55
	var side := 1 if _rng.randf() < 0.5 else -1
	var holes: Array = []
	for k in n:
		holes.append([-long / 2 + (k + 0.5) * step, half, 0.0, spring])
	# The wall comes down in steps towards the ruined end.
	var worn := _rng.randf_range(0.6, 1.2) * step
	var top := func(x: float) -> float:
		var left: float = long / 2 - x * side
		return tall if left > worn else floorf(lerpf(spring * 0.6, tall, left / worn) / 0.3) * 0.3
	_wall(at, -long / 2, long / 2, holes, top, 0.4, PALE.darkened(0.05))
	for k in n:
		var fallen := (k == n - 1) if side > 0 else (k == 0)
		_ring(at, holes[k][0], half, 0, spring, -0.02, 0.15, 0.54, 0.62 if fallen and side < 0 else 1.0, 0.62 if fallen and side > 0 else 1.0)
	for k in n + 1:
		var x := -long / 2 + k * step
		_box(at, Vector3(x, -0.1, 0), Vector3(0.62, 0.4, 0.74), PALE.darkened(0.1))
		if top.call(x) > tall - 0.1:
			_box(at, Vector3(x, 0.3, 0.26), Vector3(0.26, tall - 0.3, 0.2), _stone())
			_pinnacle(at, Vector3(x, tall, 0), 0.24)
	var cap := long - worn
	_box(at, Vector3(-side * (long - cap) / 2, tall - 0.06, 0), Vector3(cap, 0.14, 0.6), PALE.lightened(0.08))


## A lantern on a pier.
func lantern(at: Vector3) -> void:
	_kits.dressed.box(at, Vector3(0.3, 0.08, 0.3), PALE)
	_kits.light.box(at + Vector3(0, 0.08, 0), Vector3(0.2, 0.28, 0.2), Color.WHITE)
	_kits.slate.box(at + Vector3(0, 0.36, 0), Vector3(0.34, 0.2, 0.34), IslandBuilder.SLATE, 0.0, 0.1)
