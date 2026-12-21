class_name IslandBuilder
## Turns the atlas into meshes.

const GRASS: Array[Color] = [Color("7d9258"), Color("86975f"), Color("7f8a68"), Color("768a5c"), Color("6f8568"), Color("8b9264")]
const ROCK := Color("7d766c")
const ROCK_DARK := Color("565059")
const PATH := Color("b9a889")
const STONE := Color("a39c8f")
const WOOD := Color("7a5a3e")

var atlas: Atlas


func _init(a: Atlas) -> void:
	atlas = a


func land(i: int) -> MeshInstance3D:
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + i
	_ground(kit, i, rng)
	_path(kit, i, rng)
	for id: String in Levels.by_island[i]:
		_altar(kit, i, atlas.altars[id])
	for p: Dictionary in atlas.scenery[i]:
		_prop(kit, p, Atlas.SPOTS[i].h, rng)
	_window_frame(kit, i)
	if i == 0:
		_hut(kit, Atlas.HUT)
	return kit.node()


func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func _ground(kit: MeshKit, i: int, rng: RandomNumberGenerator) -> void:
	var centre: Vector2 = Atlas.SPOTS[i].at
	var h: float = Atlas.SPOTS[i].h
	var sides := 48
	var rings := 11
	var noise := FastNoiseLite.new()
	noise.seed = i
	noise.frequency = 0.13
	var rows: Array = []
	for r in rings + 1:
		var row: Array[Vector2] = []
		for s in sides:
			var a := TAU * s / sides + (0.5 * TAU / sides if r % 2 else 0.0)
			row.append(centre + Vector2.from_angle(a) * Atlas.rim(i, a) * r / rings)
		rows.append(row)
	var paint := func(p: Vector2) -> Color:
		var c := GRASS[i].lerp(GRASS[i].darkened(0.22), noise.get_noise_2dv(p) * 0.9 + 0.4)
		c = c.lightened(rng.randf() * 0.05)
		return c
	for r in rings:
		for s in sides:
			var t := (s + 1) % sides
			var quads: Array = [[rows[r][s], rows[r + 1][t], rows[r + 1][s]], [rows[r][s], rows[r][t], rows[r + 1][t]]]
			if r % 2:
				quads = [[rows[r][s], rows[r][t], rows[r + 1][t]], [rows[r][s], rows[r + 1][t], rows[r + 1][s]]]
			for q: Array in quads:
				if q[0] == q[1]:
					continue
				var mid: Vector2 = (q[0] + q[1] + q[2]) / 3
				var n := (q[1] - q[0] as Vector2).cross(q[2] - q[0])
				if n > 0:
					kit.tri(_v(q[0], h), _v(q[1], h), _v(q[2], h), paint.call(mid))
				else:
					kit.tri(_v(q[0], h), _v(q[2], h), _v(q[1], h), paint.call(mid))
	# The underside narrows to a ragged point.
	var levels := 5
	var depth: float = Atlas.SPOTS[i].r * 0.95
	var above: Array[Vector3] = []
	for s in sides / 2:
		var a := TAU * s * 2 / sides + 0.5 * TAU / sides
		above.append(_v(centre + Vector2.from_angle(a) * Atlas.rim(i, a), h))
	for l in levels:
		var below: Array[Vector3] = []
		var f := float(l + 1) / levels
		for s in above.size():
			var a := TAU * s / above.size() + 0.5 * TAU / sides
			var k := (1.0 - pow(f, 1.6)) * rng.randf_range(0.82, 1.08) + 0.02
			below.append(_v(centre + Vector2.from_angle(a) * Atlas.rim(i, a) * k, h - depth * f * rng.randf_range(0.85, 1.1) - 0.5))
		for s in above.size():
			var t := (s + 1) % above.size()
			var c := (GRASS[i].darkened(0.35) if l == 0 and s % 3 == 0 else ROCK.lerp(ROCK_DARK, f)).darkened(rng.randf() * 0.1)
			kit.quad(below[s], below[t], above[t], above[s], c)
		above = below


## Stepping stones from bridge to bridge and up to the great window.
func _path(kit: MeshKit, i: int, rng: RandomNumberGenerator) -> void:
	var hub: Vector2 = Atlas.SPOTS[i].at
	var lines: Array = []
	if i > 0:
		lines.append([atlas.bridges[i - 1][1], hub])
	if i < atlas.bridges.size():
		lines.append([atlas.bridges[i][0], hub])
	lines.append([hub, atlas.windows[i] + Vector2(0, 1.5)])
	var laid: Array[Vector2] = []
	for l: Array in lines:
		var steps := int((l[0] as Vector2).distance_to(l[1]) / 0.85)
		for k in steps + 1:
			for side in [-1, 1]:
				var dir: Vector2 = (l[1] - l[0]).normalized()
				var p: Vector2 = l[0].lerp(l[1], float(k) / steps) + dir.orthogonal() * side * 0.42 + dir * side * 0.2
				p += Vector2(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.1, 0.1))
				var near := false
				for q in laid:
					near = near or p.distance_to(q) < 0.62
				if near:
					continue
				laid.append(p)
				var wide := rng.randf_range(0.66, 0.84)
				kit.prism(_v(p, Atlas.SPOTS[i].h - 0.03), MeshKit.ring(6, 0.05, rng), Vector3(wide, 0.08, wide), PATH.darkened(rng.randf() * 0.14), rng.randf() * TAU)


func _altar(kit: MeshKit, i: int, at: Vector2) -> void:
	var y: float = Atlas.SPOTS[i].h
	kit.prism(_v(at, y), MeshKit.ring(8), Vector3(1.5, 0.14, 1.5), STONE.darkened(0.1), 0.4)
	kit.box(_v(at, y + 0.14), Vector3(0.72, 0.62, 0.5), STONE, 0.0, 0.86)
	kit.box(_v(at + Vector2(0, -0.02), y + 0.76), Vector3(0.86, 0.12, 0.62), STONE.lightened(0.1))


func _prop(kit: MeshKit, p: Dictionary, y: float, rng: RandomNumberGenerator) -> void:
	var at := _v(p.at, y)
	var s: float = p.size
	match p.kind:
		"tree":
			kit.cylinder(at, 0.16 * s, 1.1 * s, WOOD, 6, 0.7)
			var leaf := Color("66804a").lerp(Color("8a8f4c"), rng.randf())
			kit.blob(at + Vector3(0, 1.75 * s, 0), Vector3(0.95, 0.85, 0.95) * s, leaf, rng)
			kit.blob(at + Vector3(0.45, 1.4, 0.25).rotated(Vector3.UP, p.turn) * s, Vector3(0.6, 0.5, 0.6) * s, leaf.darkened(0.08), rng)
		"pine":
			kit.cylinder(at, 0.13 * s, 0.7 * s, WOOD, 6)
			var c := Color("44634f").lerp(Color("567350"), rng.randf())
			for k in 3:
				kit.cone(at + Vector3(0, (0.5 + k * 0.6) * s, 0), (0.95 - k * 0.23) * s, 1.05 * s, c.lightened(k * 0.05), 7, p.turn + k)
		"bush":
			kit.blob(at + Vector3(0, 0.3 * s, 0), Vector3(0.62, 0.48, 0.62) * s, Color("6b8550"), rng)
		"rose":
			kit.blob(at + Vector3(0, 0.38 * s, 0), Vector3(0.66, 0.55, 0.66) * s, Color("56734a"), rng)
			var bloom: Color = [Color("c4465a"), Color("e3a0ae"), Color("e8dcc8")][rng.randi() % 3]
			for k in 9:
				var a := rng.randf() * TAU
				var lift := rng.randf_range(0.15, 1.1)
				var out := Vector3(cos(a) * cos(lift) * 0.64, 0.38 + sin(lift) * 0.54, sin(a) * cos(lift) * 0.64) * s
				kit.blob(at + out, Vector3(0.11, 0.1, 0.11) * s, bloom, rng)
		"rock":
			kit.blob(at + Vector3(0, 0.2 * s, 0), Vector3(0.62, 0.46, 0.5) * s, ROCK.lightened(0.05), rng, 0.24)
		"crag":
			kit.prism(at, MeshKit.ring(6, 0.1, rng), Vector3(1.7, rng.randf_range(1.6, 3.0), 1.5) * s, ROCK, p.turn, 0.55)
			kit.prism(at + Vector3(0.7, 0, 0.3).rotated(Vector3.UP, p.turn), MeshKit.ring(5, 0.1, rng), Vector3(0.9, 1.1, 0.9) * s, ROCK.darkened(0.1), 0.3, 0.6)
		"column":
			kit.box(at, Vector3(0.75, 0.2, 0.75), STONE.darkened(0.08))
			var tall := rng.randf_range(0.7, 2.6)
			kit.cylinder(at + Vector3(0, 0.2, 0), 0.26, tall, STONE, 8, 0.92)
			if tall > 1.8:
				kit.box(at + Vector3(0, 0.2 + tall, 0), Vector3(0.7, 0.16, 0.7), STONE.lightened(0.06))
			else:
				kit.cylinder(at + Vector3(0.7, 0.0, 0.5), 0.24, 0.35, STONE.darkened(0.1), 8, 0.9)
		"spire":
			kit.prism(at, MeshKit.ring(8), Vector3(2.4, 0.3, 2.4), STONE.darkened(0.12))
			kit.prism(at + Vector3(0, 0.3, 0), MeshKit.ring(8), Vector3(1.9, 5.4, 1.9), STONE, 0.0, 0.78)
			kit.prism(at + Vector3(0, 5.7, 0), MeshKit.ring(8), Vector3(1.8, 0.25, 1.8), STONE.lightened(0.08))
			kit.cone(at + Vector3(0, 5.95, 0), 0.92, 2.8, Color("4d6270"), 8, PI / 8)
			for k in 3:
				kit.box(at + Vector3(0, 1.4 + k * 1.4, 0.93 - k * 0.055), Vector3(0.24, 0.6, 0.06), Color("2b3138"))


func _hut(kit: MeshKit, off: Vector2) -> void:
	# Drawn beside the first bridgehead: the glazier's workshop.
	var at := _v(Atlas.SPOTS[0].at + off, 0)
	kit.box(at, Vector3(2.2, 1.5, 1.7), Color("cdbb98"))
	kit.box(at + Vector3(0.45, 0, 0.86), Vector3(0.5, 1.0, 0.06), WOOD.darkened(0.2))
	kit.box(at + Vector3(-0.5, 0.55, 0.86), Vector3(0.6, 0.55, 0.06), Color("e9b65c"))
	var e := 1.3
	var a := at + Vector3(-e, 1.42, 1.1)
	var b := at + Vector3(e, 1.42, 1.1)
	var c := at + Vector3(e, 1.42, -1.1)
	var d := at + Vector3(-e, 1.42, -1.1)
	var p := at + Vector3(-e, 2.5, 0)
	var q := at + Vector3(e, 2.5, 0)
	var roof := Color("8a4b3c")
	kit.quad(b, a, p, q, roof)
	kit.quad(d, c, q, p, roof.darkened(0.15))
	kit.tri(c, b, q, Color("cdbb98"))
	kit.tri(a, d, p, Color("cdbb98"))


## Half width of a pointed arch at height v (0 to 1).
static func arch(v: float) -> float:
	return 1.0 if v < 0.55 else sqrt(maxf(0.0, 1.0 - pow((v - 0.55) / 0.45, 1.7)))


static func window_size(i: int) -> Vector2:
	return Vector2(1.7, 4.4) if i == 0 else (Vector2(2.6, 6.4) if i == 5 else Vector2(2.0, 5.0))


func _window_frame(kit: MeshKit, i: int) -> void:
	var at := _v(atlas.windows[i], Atlas.SPOTS[i].h)
	var s := window_size(i)
	kit.box(at, Vector3(s.x * 2 + 1.3, 0.35, 1.1), STONE.darkened(0.1))
	var n := 26
	var last: Array[Vector2] = []
	for k in n + 1:  # up the left side and down the right
		var v := 1.0 - absf(k * 2.0 / n - 1.0)
		var x := arch(v) * (-1 if k * 2 < n else 1)
		var inner := Vector2(x * s.x, 0.35 + v * s.y)
		var outer := Vector2(x * (s.x + 0.42), 0.35 + v * (s.y + 0.5))
		if not last.is_empty():
			var z := 0.28
			var i0 := at + Vector3(last[0].x, last[0].y, 0)
			var o0 := at + Vector3(last[1].x, last[1].y, 0)
			var i1 := at + Vector3(inner.x, inner.y, 0)
			var o1 := at + Vector3(outer.x, outer.y, 0)
			var f := Vector3(0, 0, z)
			var c := STONE.lightened(0.07 * (k % 2))
			kit.quad(i0 + f, o0 + f, o1 + f, i1 + f, c)
			kit.quad(o0 - f, i0 - f, i1 - f, o1 - f, c)
			kit.quad(o0 + f, o0 - f, o1 - f, o1 + f, c.darkened(0.12))
			kit.quad(i0 - f, i0 + f, i1 + f, i1 - f, c.darkened(0.2))
		last = [inner, outer]
	if i == 5:
		for x in [-1, 1]:
			kit.prism(at + Vector3(x * (s.x + 1.5), 0, -0.3), MeshKit.ring(8), Vector3(1.5, 6.6, 1.5), STONE, 0.0, 0.85)
			kit.cone(at + Vector3(x * (s.x + 1.5), 6.6, -0.3), 0.85, 2.6, Color("4d6270"), 8)
			kit.box(at + Vector3(x * (s.x + 0.6), 0, -0.3), Vector3(1.4, 3.6, 0.5), STONE.darkened(0.06))
	elif i == 4:
		kit.cylinder(at + Vector3(0, 0, -5.2), 1.7, 1.5, STONE, 10)
		var rng := RandomNumberGenerator.new()
		kit.blob(at + Vector3(0, 1.5, -5.2), Vector3(1.65, 1.5, 1.65), Color("6f8792"), rng, 0.0)


## Steps get closer towards the top, where the arch turns fastest.
static func _rise(t: int, steps: int) -> float:
	return float(t) / steps if steps < 8 else sin(PI / 2 * t / steps)


## Outlines of the shards in a great window, one per visible pane, as [low, high]
## pairs of (x, y) corners in window space.
static func shards(i: int, steps := 5) -> Array:
	var rows: Array = {5: [2, 2, 1], 10: [3, 3, 3, 1], 15: [4, 4, 4, 2, 1]}[Levels.visible_ids(i).size()]
	var s := window_size(i)
	var out: Array = []
	for r in rows.size():
		var v0 := float(r) / rows.size()
		var v1 := float(r + 1) / rows.size()
		for k in rows[r]:
			var shard := PackedVector2Array()
			for t in steps + 1:
				var v := lerpf(v0, v1, _rise(t, steps))
				shard.append(Vector2((lerpf(-1, 1, float(k) / rows[r])) * arch(v) * s.x, 0.35 + v * s.y))
			for t in range(steps, -1, -1):
				var v := lerpf(v0, v1, _rise(t, steps))
				shard.append(Vector2((lerpf(-1, 1, float(k + 1) / rows[r])) * arch(v) * s.x, 0.35 + v * s.y))
			out.append(shard)
	return out


func bridge(b: int) -> MeshInstance3D:
	var kit := MeshKit.new()
	var from: Vector2 = atlas.bridges[b][0]
	var to: Vector2 = atlas.bridges[b][1]
	var dir := (to - from).normalized()
	var turn := dir.angle()
	var n := int(from.distance_to(to) / 0.55)
	for k in n + 1:
		var p := from.lerp(to, float(k) / n)
		var y := atlas.bridge_height(b, p)
		kit.box(_v(p, y - 0.14), Vector3(0.44, 0.13, Atlas.BRIDGE_WIDTH), WOOD.lightened(0.05 + 0.08 * (k % 3) / 2.0), turn)
		if k % 4 == 0:
			for side in [-1, 1]:
				kit.box(_v(p + dir.orthogonal() * side * Atlas.BRIDGE_WIDTH * 0.47, y - 0.1), Vector3(0.12, 0.85, 0.12), WOOD.darkened(0.2), turn)
		if k > 0:
			var q := from.lerp(to, float(k - 1) / n)
			for side in [-1, 1]:
				var o: Vector2 = dir.orthogonal() * side * Atlas.BRIDGE_WIDTH * 0.47
				var a := _v(q + o, atlas.bridge_height(b, q) + 0.62)
				var c := _v(p + o, y + 0.62)
				var up := Vector3(0, 0.07, 0)
				kit.quad(a, c, c + up, a + up, WOOD.darkened(0.1))
				kit.quad(c, a, a + up, c + up, WOOD.darkened(0.1))
	return kit.node()


static func glazier() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	kit.cylinder(Vector3(0, 0.05, 0), 0.36, 0.95, Color("3d5a70"), 8, 0.52)
	kit.cylinder(Vector3(0, 0.62, 0), 0.3, 0.3, Color("d9c7a0"), 8, 0.7)
	kit.blob(Vector3(0, 1.12, 0), Vector3(0.21, 0.23, 0.21), Color("c99a72"), rng, 0.0)
	kit.cylinder(Vector3(0, 1.2, 0), 0.42, 0.05, Color("7a5a3e"), 10)
	kit.cylinder(Vector3(0, 1.24, 0), 0.22, 0.2, Color("7a5a3e"), 8, 0.8)
	kit.box(Vector3(0, 0.3, -0.3), Vector3(0.5, 0.62, 0.07), Color("5b4330"))
	root.add_child(kit.node())
	var lamp := MeshKit.new()
	lamp.box(Vector3(0.36, 0.42, 0.18), Vector3(0.15, 0.2, 0.15), Color("ffc65c"))
	var glow := lamp.node()
	glow.material_override = glow_material()
	root.add_child(glow)
	return root


static func glow_material() -> StandardMaterial3D:
	var m := MeshKit.material()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Light that falls on the ground and the marker above the next altar.
static func beam_material() -> StandardMaterial3D:
	var m := glow_material()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.no_depth_test = false
	m.disable_fog = true
	return m
