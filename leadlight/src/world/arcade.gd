class_name Arcade
extends Town
## The great white walls of a town on a hill: tall arches below, a parapet above, and stairs that rest on arches of their own.
## A wall starts at the foot of "at", runs along its x and looks towards its z.

const BAY := 1.9
const DEEP := 0.42  # how far the arches go into the wall
const RIM := 0.5  # the parapet


## "from" and "to" are the heights of the walk on top at either end. "rail" is false where a higher wall goes on from here,
## and "plain" where nobody looks.
func wall(at: Transform3D, long: float, from: float, to: float, rail := true, plain := false, deep := DEEP) -> void:
	var lime: MeshKit = _kits.lime
	var n := maxi(1, floori(long / BAY))
	var wide := long / n
	var top := func(x: float) -> float: return lerpf(from, to, x / long)
	for k in n:
		var x0 := wide * k
		var x1 := wide * (k + 1)
		var half := minf(0.66, wide * 0.36)
		var crown := minf(top.call(x0), top.call(x1)) - 0.62
		if plain or wide < 1.5 or crown < half + 0.55:
			lime.face([at * Vector3(x0, -0.1, 0), at * Vector3(x1, -0.1, 0), at * Vector3(x1, top.call(x1), 0), at * Vector3(x0, top.call(x0), 0)], at.basis.z, LIME.darkened(_rng.randf() * 0.03))
			_beam(at, x0, x1, -0.1, -0.1, 0.42, 0.1, STONE.darkened(0.08))
		else:
			_bay(at, x0, x1, top.call(x0), top.call(x1), half, crown, deep)
	if from > 0.6 and to > 0.6:
		_beam(at, 0.0, long, from - 0.3, to - 0.3, 0.14, 0.09, STONE.lightened(0.08))
	if rail:
		_rail(at, long, from, to)


## A course of stone that follows the slope of a wall and stands out from it.
func _beam(at: Transform3D, x0: float, x1: float, y0: float, y1: float, tall: float, out: float, colour: Color, back := 0.0) -> void:
	var kit: MeshKit = _kits.dressed
	var up := Vector3(0, tall, 0)
	var a := Vector3(x0, y0, out)
	var b := Vector3(x1, y1, out)
	var c := Vector3(x1, y1, back)
	var d := Vector3(x0, y0, back)
	kit.face([at * a, at * b, at * (b + up), at * (a + up)], at.basis.z, colour)
	kit.face([at * (a + up), at * (b + up), at * (c + up), at * (d + up)], Vector3.UP, colour.lightened(0.06))
	kit.face([at * a, at * b, at * c, at * d], Vector3.DOWN, colour.darkened(0.2))
	kit.face([at * a, at * (a + up), at * (d + up), at * d], -at.basis.x, colour)
	kit.face([at * b, at * (b + up), at * (c + up), at * c], at.basis.x, colour)
	if back < 0:
		kit.face([at * d, at * c, at * (c + up), at * (d + up)], -at.basis.z, colour)


## A low white wall under a coping, from which one looks down.
func _rail(at: Transform3D, long: float, from: float, to: float) -> void:
	var lime: MeshKit = _kits.lime
	const THICK := 0.24
	for z: float in [0.0, -THICK]:
		lime.face([at * Vector3(0, from - 0.05, z), at * Vector3(long, to - 0.05, z), at * Vector3(long, to + RIM, z), at * Vector3(0, from + RIM, z)], at.basis.z * (1 if z == 0 else -1), LIME)
	var parts := maxi(1, roundi(long / 0.8))
	for k in parts:
		var x0 := long * k / parts
		var x1 := long * (k + 1) / parts
		_beam(at, x0 + 0.01, x1 - 0.01, lerpf(from, to, x0 / long) + RIM, lerpf(from, to, x1 / long) + RIM, 0.1, 0.07, STONE.lightened(_rng.randf_range(0.04, 0.14)), -THICK - 0.07)


## One arch, the wall round it, and what is inside.
func _bay(at: Transform3D, x0: float, x1: float, top0: float, top1: float, half: float, crown: float, deep: float) -> void:
	var lime: MeshKit = _kits.lime
	var dressed: MeshKit = _kits.dressed
	var mid := (x0 + x1) / 2
	var spring := crown - half
	var hue := LIME.darkened(_rng.randf() * 0.03)
	var shade := LIME.lerp(Color("b9a58c"), 0.55)
	var top := func(x: float) -> float: return lerpf(top0, top1, (x - x0) / (x1 - x0))
	for s: int in [-1, 1]:
		var edge := mid + half * s
		var end := x0 if s < 0 else x1
		lime.face([at * Vector3(end, -0.1, 0), at * Vector3(edge, -0.1, 0), at * Vector3(edge, top.call(edge), 0), at * Vector3(end, top.call(end), 0)], at.basis.z, hue)
		lime.face([at * Vector3(edge, -0.1, 0), at * Vector3(edge, spring, 0), at * Vector3(edge, spring, -deep), at * Vector3(edge, -0.1, -deep)], at.basis.x * -s, hue.darkened(0.1))
		_beam(at, minf(edge, end), maxf(edge, end), -0.1, -0.1, 0.5, 0.1, STONE.darkened(_rng.randf_range(0.02, 0.12)), -deep * 0.5)
		_beam(at, minf(edge - s * 0.05, end), maxf(edge - s * 0.05, end), spring - 0.08, spring - 0.08, 0.13, 0.08, STONE.lightened(0.1), -deep * 0.5)
	const N := 9
	var round_: Array = []
	for k in N:
		var a := PI * k / N
		var b := PI * (k + 1) / N
		var p := Vector3(mid + cos(a) * half, spring + sin(a) * half, 0)
		var q := Vector3(mid + cos(b) * half, spring + sin(b) * half, 0)
		var into := Vector3(0, 0, -deep)
		round_.append(at * (p + into))
		lime.face([at * p, at * q, at * Vector3(q.x, top.call(q.x), 0), at * Vector3(p.x, top.call(p.x), 0)], at.basis.z, hue)
		lime.face([at * p, at * q, at * (q + into), at * (p + into)], at.basis * Vector3(mid - p.x, spring - p.y, 0), hue.darkened(0.16))
		var out := Vector3(cos((a + b) / 2), sin((a + b) / 2), 0) * (0.3 if k == N / 2 else 0.22)
		var front := Vector3(0, 0, 0.1 if k == N / 2 else 0.06)
		var tone := STONE.lightened(0.1 if k % 2 else 0.0)
		dressed.face([at * (p + front), at * (q + front), at * (q + out + front), at * (p + out + front)], at.basis.z, tone)
		dressed.face([at * (p + out + front), at * (q + out + front), at * (q + out), at * (p + out)], at.basis * out, tone.lightened(0.05))
		dressed.face([at * (p + front), at * (q + front), at * q, at * p], at.basis * -out, tone.darkened(0.12))
	round_.append(at * Vector3(mid - half, spring, -deep))
	round_.append(at * Vector3(mid - half, -0.1, -deep))
	round_.append(at * Vector3(mid + half, -0.1, -deep))
	lime.face(round_, at.basis.z, shade)
	_fill(at * Transform3D(Basis.IDENTITY, Vector3(mid, 0, -deep)), half, spring)


## Behind an arch: a door, a leadlight with a lamp behind it, or a niche with a lantern.
func _fill(at: Transform3D, half: float, spring: float) -> void:
	var luck := _rng.randf()
	if spring > 1.2 and luck < 0.34:
		_leadlight(at, half - 0.09, spring)
	elif spring > 0.9 and luck < 0.62:
		_door(at, PAINTS[_rng.randi() % PAINTS.size()], minf(1.25, half * 1.9))
	else:
		var y := minf(spring + 0.05, 1.7)
		_box(_kits.plank, at, Vector3(0, y + 0.3, 0.12), Vector3(0.05, 0.05, 0.24), TIMBER.darkened(0.4))
		_box(_kits.light, at, Vector3(0, y, 0.2), Vector3(0.16, 0.24, 0.16), Color.WHITE)
		_box(_kits.dressed, at, Vector3(0, y + 0.24, 0.2), Vector3(0.24, 0.07, 0.24), Color("4a4652"))
		if spring > 0.8:
			_kits.dressed.lathe(at * Vector3(half * 0.4, -0.02, 0.18), [Vector2(0.1, 0), Vector2(0.17, 0.16), Vector2(0.18, 0.28), Vector2(0.09, 0.42), Vector2(0.12, 0.48)], TILES[_rng.randi() % 3], 9)


## Panes in lead that follow the round of the arch.
func _leadlight(at: Transform3D, half: float, spring: float) -> void:
	var glass: MeshKit = _kits.glass
	var sill := 0.62
	_beam(at, -half - 0.09, half + 0.09, -0.1, -0.1, sill + 0.04, 0.16, STONE.lightened(0.04))
	_kits.dressed.face(_outline(at, half, sill, spring), at.basis.z, Color("4a4652"))
	var rows := maxi(2, roundi((spring - sill) / 0.36))
	var first := _rng.randi() % GLASS.size()
	for row in rows:
		for col in 3:
			var a := Vector3(lerpf(-half, half, col / 3.0) + 0.02, lerpf(sill, spring, float(row) / rows) + 0.02, 0.04)
			var b := Vector3(lerpf(-half, half, (col + 1) / 3.0) - 0.02, lerpf(sill, spring, (row + 1.0) / rows) - 0.02, 0.04)
			glass.face([at * a, at * Vector3(b.x, a.y, a.z), at * b, at * Vector3(a.x, b.y, a.z)], at.basis.z, GLASS[(first + row * 2 + col * 3) % GLASS.size()])
	for k in 6:
		var a := PI * (k + 0.05) / 6
		var b := PI * (k + 0.95) / 6
		var mid := Vector3(0, spring + 0.02, 0.04)
		var r := half - 0.03
		glass.face([at * (mid + Vector3(cos(a), sin(a), 0) * r), at * (mid + Vector3(cos(b), sin(b), 0) * r), at * (mid + Vector3(cos(b), sin(b), 0) * 0.1), at * (mid + Vector3(cos(a), sin(a), 0) * 0.1)], at.basis.z, GLASS[(first + k) % GLASS.size()])


func _outline(at: Transform3D, half: float, sill: float, spring: float) -> Array:
	var out: Array = [at * Vector3(-half, sill, 0.02), at * Vector3(half, sill, 0.02)]
	for k in 9:
		out.append(at * Vector3(cos(PI * k / 8) * half, spring + sin(PI * k / 8) * half, 0.02))
	return out


## A flight of stairs from "foot" to "top", with a white wall and its arches on either side.
func stairs(foot: Vector3, top: Vector3, wide: float) -> void:
	var way := Vector3(top.x - foot.x, 0, top.z - foot.z)
	var long := way.length()
	var rise := top.y - foot.y
	var turn := atan2(way.z, way.x)
	var steps := maxi(5, roundi(rise / 0.2))
	var stone := STONE.lerp(Color("f2f2f4"), 0.5)
	for k in steps:
		var deep := long / steps
		_kits.dressed.box(foot + way * (k + 0.5) / steps - Vector3(0, 0.05, 0), Vector3(deep, rise * (k + 1) / steps, wide), stone.darkened(0.1), turn)
		# The tread is lighter and reaches over the step below.
		_kits.dressed.box(foot + way * (k + 0.46) / steps + Vector3(0, rise * (k + 1) / steps - 0.05, 0), Vector3(deep + 0.06, 0.07, wide), stone.lightened(0.04 + 0.05 * (k % 2)), turn)
	for side: int in [-1, 1]:
		var out := Vector3(-way.z, 0, way.x).normalized() * side
		var up := out.cross(Vector3.DOWN).dot(way) > 0
		var x := way.normalized() * (1 if up else -1)
		var start := (foot if up else Vector3(top.x, foot.y, top.z)) + out * (wide / 2 + 0.28)
		wall(Transform3D(Basis(x, Vector3.UP, out), start), long, 0.06 if up else rise + 0.06, rise + 0.06 if up else 0.06, true, false, 0.24)
		pillar(foot + out * (wide / 2 + 0.3) - way.normalized() * 0.16, true, turn)
		pillar(top + out * (wide / 2 + 0.3) + way.normalized() * 0.1, false, turn)


## Where a stair or a wall ends.
func pillar(at: Vector3, lamp: bool, turn := 0.0) -> void:
	_kits.dressed.box(at - Vector3(0, 0.1, 0), Vector3(0.56, 0.3, 0.56), STONE.darkened(0.05), turn)
	_kits.lime.box(at, Vector3(0.44, 0.92, 0.44), LIME, turn)
	_kits.dressed.box(at + Vector3(0, 0.92, 0), Vector3(0.58, 0.12, 0.58), STONE.lightened(0.1), turn)
	if lamp:
		_kits.light.box(at + Vector3(0, 1.04, 0), Vector3(0.24, 0.32, 0.24), Color.WHITE, turn)
		_kits.dressed.box(at + Vector3(0, 1.36, 0), Vector3(0.42, 0.2, 0.42), TILES[3], turn, 0.12)
	else:
		_kits.dressed.lathe(at + Vector3(0, 1.04, 0), [Vector2(0.09, 0), Vector2(0.18, 0.12), Vector2(0.18, 0.22), Vector2(0.0, 0.36)], STONE.lightened(0.06), 8)
