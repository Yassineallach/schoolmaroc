class_name IslandBuilder
## Turns the atlas into meshes, a little at a time so that nobody walking notices.

const STONE := Color("d6cab4")
const BRICK := Color("eadcc8")
const WOOD := Color("d6bd9c")
const SLATE := Color("d5dde2")
const BRASS := Color("f0c25c")
## Too flat, too small or too low down for a shadow that anyone would miss. Crags lean on rock that casts it for them.
const NO_SHADOW: Array[String] = ["Story_Crag", "Story_Wall", "Story_Bush", "Pebble", "Fern", "Plant", "Flower", "Prop_Vine", "Window", "Door", "Bucket"]
const GLASS: Array[Color] = [Color("ee6a56"), Color("ffc452"), Color("66aeee"), Color("7ccf92"), Color("b98ae6"), Color("ffa2c0"), Color("66d0cc")]
const RIM := 96  # steps around the edge of an island

var atlas: Atlas
var models := Models.new()
var mats := {}  # island -> its materials by name

signal _go_on
const AIRY := ["puff", "flame", "flag", "clay"]  # these cast no shadow; for tiles the boards below them do
const HURRY := 1 << 50
const CELL := 0.8
var _until := 0  # when the work has to pause, in microseconds
var tops := {}  # island -> how high things reach on each square of CELL metres
var _wind := 1.0
var _loose: Array = []  # moving parts of the island being built, as [place, how it moves, kits, places]


func _init(a: Atlas) -> void:
	atlas = a


## Work that waits in _breathe goes on for this long.
func work(usec: int) -> void:
	_until = Time.get_ticks_usec() + usec
	_go_on.emit()


## Whatever is under way or started before the next call to "work" is done without a pause.
func hurry() -> void:
	work(HURRY)


func _breathe() -> void:
	while Time.get_ticks_usec() > _until:
		await _go_on


## Has another thread do something, and goes on when it is done.
func _aside(task: Callable) -> void:
	var t := WorkerThreadPool.add_task(task)
	while not WorkerThreadPool.is_task_completed(t) and _until < Time.get_ticks_usec() + HURRY / 2:
		await _go_on
	WorkerThreadPool.wait_for_task_completion(t)


## Everything on one island. Has to be awaited unless "hurry" was called.
func land(i: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + i
	if not atlas.laid(i):
		var plan := {}
		await _aside(func() -> void: plan.merge(atlas.plan(i)))
		atlas.keep(i, plan)
	await _breathe()
	mats[i] = models.set_for(i)
	_blow(i)
	tops[i] = {}
	var root := Node3D.new()
	root.add_child(await _ground(i))
	await _breathe()
	root.add_child(await _cliff(i))
	await _breathe()
	# Brick, dressed stone and slate are built here, the rest comes from the model kits.
	var kits := _fresh_kits()
	_loose = []
	var places := {}  # model -> transforms
	for id: String in Levels.by_island[i]:
		_altar(kits, places, _on(atlas.altar(id)), rng)
		await _breathe()
	for p: Dictionary in atlas.scenery(i):
		_prop(kits, places, p, i, rng)
		await _breathe()
	var spot: Variant = atlas.mark(i)
	if spot != null:
		_mark(kits, places, _on(spot), Isles.LIST[i].mark, rng)
		await _breathe()
	_window_frame(kits, places, i)
	await _breathe()
	_clad_rim(places, i, rng)
	if atlas.plots.has(i):
		_overgrow(places, atlas.plots[i], rng)
	await _breathe()
	var town := {}  # model -> [place, tint], joined by material
	if atlas.plots.has(i):
		await Mason.new(self, atlas.plots[i]).build(root, kits, places, town, rng)
	for id: String in kits:
		if not kits[id].is_empty():
			await _aside(func() -> void:
				kits[id].fold()
				_measure(i, kits[id].corners()))
			await _breathe()
			var m: MeshInstance3D = kits[id].node(mats[i][id])
			if id in AIRY:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(m)
			await _breathe()
	for id: String in places:
		var list: Array[Transform3D] = []
		list.assign(places[id])
		if not id.begins_with("Grass"):
			var box := models.mesh(id.get_slice(" ", 0)).get_aabb()
			for at in list:
				_measure_box(i, at * box)
		root.add_child(models.many(id, list, mats[i], not NO_SHADOW.any(func(n: String) -> bool: return id.begins_with(n))))
		await _breathe()
	if not town.is_empty():
		await _settle(root, i, town)
	await _hang(root, i)
	await _scatter(root, i, rng)
	await _edge_paths(root, i, rng)
	return root


static func _fresh_kits() -> Dictionary:
	var kits := {}
	for id: String in ["brick", "dressed", "slate", "plank", "light", "cloth", "lime", "clay", "steam", "puff", "flame", "flag", "gem", "glass"]:
		kits[id] = MeshKit.new()
	return kits


## Keeps what "make" builds out of the big meshes, so that it can move about "pivot". Coordinates stay those of the world.
func apart(pivot: Transform3D, how: Dictionary, make: Callable) -> void:
	var kits := _fresh_kits()
	var places := {}
	make.call(kits, places)
	_loose.append([pivot, how, kits, places])


func _hang(root: Node3D, i: int) -> void:
	for part: Array in _loose:
		var back: Transform3D = part[0].affine_inverse()
		var node := Moving.new(part[0], part[1])
		for id: String in part[2]:
			var kit: MeshKit = part[2][id]
			if not kit.is_empty():
				_measure(i, kit.corners())
				kit.shift(back)
				await _aside(kit.fold)
				await _breathe()
				var m := kit.node(mats[i][id])
				if not part[1].get("shade", true):
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(m)
		for id: String in part[3]:
			var list: Array[Transform3D] = []
			for place: Transform3D in part[3][id]:
				list.append(back * place)
			node.add_child(models.many(id, list, mats[i]))
		root.add_child(node)
		await _breathe()
	_loose = []


## Joins the pieces of all houses and hangs them up.
func _settle(root: Node3D, i: int, town: Dictionary) -> void:
	for id: String in town:
		models.parts(id)
		await _breathe()
	var cluster := Cluster.new()
	await _aside(func() -> void:
		for id: String in town:
			for each: Array in town[id]:
				for part: Dictionary in models.parts(id):
					cluster.add(part, each[0], each[1])
		for kind: String in cluster.kinds():
			_measure(i, cluster.corners(kind)))
	for kind: String in cluster.kinds():
		await _breathe()
		root.add_child(cluster.node(kind, mats[i][{"MI_Plaster": "tinted", "MI_RoundTiles": "tiled"}.get(kind, kind)]))


## Notes how high the triangles of a mesh reach.
func _measure(i: int, corners: PackedVector3Array) -> void:
	var own: Dictionary = tops[i]
	for k in range(0, corners.size() - 2, 3):
		var a := corners[k]
		var b := corners[k + 1]
		var c := corners[k + 2]
		var top := maxf(a.y, maxf(b.y, c.y))
		var to_x := floori(maxf(a.x, maxf(b.x, c.x)) / CELL)
		var to_z := floori(maxf(a.z, maxf(b.z, c.z)) / CELL)
		for x in range(floori(minf(a.x, minf(b.x, c.x)) / CELL), to_x + 1):
			for z in range(floori(minf(a.z, minf(b.z, c.z)) / CELL), to_z + 1):
				var cell := Vector2i(x, z)
				if top > own.get(cell, -INF):
					own[cell] = top


func _measure_box(i: int, box: AABB) -> void:
	var own: Dictionary = tops[i]
	# Crowns and rocks are round.
	box = AABB(box.position + box.size * Vector3(0.12, 0, 0.12), box.size * Vector3(0.76, 1, 0.76))
	for x in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
		for z in range(floori(box.position.z / CELL), floori(box.end.z / CELL) + 1):
			own[Vector2i(x, z)] = maxf(own.get(Vector2i(x, z), -INF), box.end.y)


## The materials of an island that is gone.
func forget(i: int) -> void:
	mats.erase(i)
	tops.erase(i)


func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## On the ground, on a terrace or on a stair.
func _on(p: Vector2) -> Vector3:
	return _v(p, atlas.height(p))


func _h(i: int) -> float:
	return Atlas.SPOTS[i].h


func _put(places: Dictionary, id: String, at: Vector3, size: float, turn := 0.0, stretch := Vector3.ONE) -> void:
	var other := models.told(id)
	places.get_or_add(other[0], []).append(Transform3D(Basis(Vector3.UP, turn).scaled_local(stretch * size * other[1]), at))


## A small tree in the gaps of a wood, with a lighter crown.
func _young(places: Dictionary, kind: String, at: Vector3, s: float, turn: float, blooming: bool) -> void:
	var id := "Story_Oak_3 Story_Leaf"
	var tall := 4.1
	if kind != "tree" or blooming:
		id = "Story_Twist_3 Story_Bloom"
		tall = 4.0
	places.get_or_add(id, []).append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * s * tall / models.mesh(id.get_slice(" ", 0)).get_aabb().size.y), at))


## Clads rock with broken columns, from "top" down. "out" points away from it. Those of a wall reach the ground, others taper off.
func clad(places: Dictionary, at: Vector2, out: Vector2, top: float, tall: float, wide: float, deep: float, rng: RandomNumberGenerator, wall := false) -> void:
	var turn := atan2(out.x, out.y) + rng.randf_range(-0.12, 0.12)
	places.get_or_add("Story_Wall_%d" % rng.randi_range(1, 3) if wall else "Story_Crag_%d" % rng.randi_range(1, 6), []).append(
			Transform3D(Basis(Vector3.UP, turn).scaled_local(Vector3(wide, tall, deep)), _v(at, top - tall)))


## Boulders and low bushes, as Greenery has them.
func _overgrow(places: Dictionary, plot: Plot, rng: RandomNumberGenerator) -> void:
	for c: Dictionary in plot.clumps:
		var at := _on(c.at)
		if c.kind == "boulder":
			var turn := Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, rng.randf_range(-0.16, 0.16))
			places.get_or_add("Story_Stone_%d" % rng.randi_range(1, 3), []).append(
					Transform3D(turn.scaled_local(Vector3(1, rng.randf_range(0.75, 1.2), 1) * c.size * 1.05), at - Vector3(0, 0.12 * c.size, 0)))
		elif c.kind == "cypress":
			for k in 2:
				var wide: float = c.size * (0.62 - 0.2 * k)
				places.get_or_add("Story_Bush_%d Story_Shrub" % (k + 1), []).append(
						Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(wide, c.size * 1.7, wide)), at + Vector3(0, c.size * 0.95 * k - 0.1, 0)))
		else:
			var id := "Story_Bush_%d %s" % [rng.randi_range(1, 3), {"bush": "Story_Shrub", "dome": "Story_Shrub", "rose": "Story_Rose"}[c.kind]]
			places.get_or_add(id, []).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.3, 1.2, 1.3) * c.size), at - Vector3(0, 0.05, 0)))


## Points among the leaves of a tree where fruit can hang.
func _twigs(id: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	for part: Dictionary in models.parts(id):
		if part.kind == "Story_Leaf":
			for k in part.verts.size():
				# The lobes inside the crown take the middle of the picture.
				if part.uvs[k] != Vector2(0.5, 0.5) and part.verts[k].y < 4.2:
					out.append(part.verts[k])
	return out


## Ways between the bridges, the middle and the great window, as [from, to].
func _ways(i: int) -> Array:
	if atlas.plots.has(i):
		return atlas.plots[i].ways()
	var hub: Vector2 = Atlas.SPOTS[i].at
	var out: Array = [[hub, atlas.windows[i] + Vector2(0, 1.5)]]
	if i > 0:
		out.append([atlas.bridges[i - 1][1], hub])
	if i < atlas.bridges.size():
		out.append([atlas.bridges[i][0], hub])
	return out


## A disc whose last ring bends down over the edge.
func _ground(i: int) -> MeshInstance3D:
	var centre: Vector2 = Atlas.SPOTS[i].at
	var h := _h(i)
	var kit := MeshKit.new()
	var ring := func(s: int, step: int) -> Array:
		var a := TAU * s / RIM
		var edge := Atlas.rim(i, a)
		var out := Vector2.from_angle(a)
		var up: Vector3 = [Vector3.UP, Vector3.UP, Vector3(out.x * 0.5, 0.86, out.y * 0.5), Vector3(out.x, 0.3, out.y).normalized()][step]
		return [_v(centre + out * [0.0, edge - 0.45, edge - 0.12, edge + 0.04][step], h - [0.0, 0.0, 0.07, 0.3][step]), up]
	var plot: Plot = atlas.plots.get(i)
	if plot:
		Mason.cut(kit, plot.outline(0.45, RIM), plot.water, h)
	for s in RIM:
		for step in range(1 if plot else 0, 3):
			if plot and plot.wet(centre + Vector2.from_angle(TAU * (s + 0.5) / RIM) * Atlas.rim(i, TAU * (s + 0.5) / RIM)):
				continue
			var a: Array = ring.call(s, step)
			var b: Array = ring.call(s + 1, step)
			var c: Array = ring.call(s + 1, step + 1)
			var d: Array = ring.call(s, step + 1)
			for v: Array in ([a, c, b, a, d, c] if step else [a, d, c]):
				kit.point(v[0], v[1], Color.WHITE)
	var season := Isles.look(i)
	mats[i].ground = models.material("ground", {"turf": models.picture("story_turf"), "noise": models.picture("noise"), "cobble": models.picture("story_flags" if Quarters.flagged(i) else "cobble"),
			"carpet": models.picture("story_carpet"), "lush": 1.0 if _green(i) else 0.0,
			"low": Color(season.ground[0]), "high": Color(season.ground[1]), "snow": float(season.get("snow", false)), "paving": Color("8390a6" if Town.on(i) else "8f8a9e") if Quarters.flagged(i) else Color(season.rock[0]).lerp(Color("a8a29a"), 0.35),
			"worn_map": await _worn_map(i), "lamps": Isles.sky(i).get("lamps", 0.0), "area": Vector3(centre.x - _mapped(i) / 2, centre.y - _mapped(i) / 2, _mapped(i))})
	if Isles.sky(i).has("lamps"):
		for m: ShaderMaterial in mats[i].values():
			# Glass has light of its own.
			if m not in [mats[i].light, mats[i].glass] and m.shader.resource_path.get_file().get_basename() in ["prop", "rock", "crown", "leaf", "posy"]:
				for key: String in ["worn_map", "lamps", "area"]:
					m.set_shader_parameter(key, mats[i].ground.get_shader_parameter(key))
				m.set_shader_parameter("ground", Atlas.SPOTS[i].h)
	for key: String in ["dust", "petals"]:
		if season.has(key):
			mats[i].ground.set_shader_parameter(key, Color(season[key]))
	return kit.node(mats[i].ground)


## The width of the map of the ground. Lamps on the rocks beside an island need a wider one.
static func _mapped(i: int) -> float:
	return Atlas.SPOTS[i].r * (3.2 if Gothic.on(i) else 2.4)


## A small picture of the ground: how far each spot is from a path or an altar (red) and from paving (green), from -1 to 1,
## how open the sky is above it (blue), and how much light the lamps throw on it (alpha).
func _worn_map(i: int) -> ImageTexture:
	var plot: Plot = atlas.plots.get(i)
	var side := (160 if Gothic.on(i) else 128) if plot else 64
	var span := _mapped(i)
	var corner: Vector2 = Atlas.SPOTS[i].at - Vector2(span, span) / 2
	var ways := _ways(i)
	var bytes := PackedByteArray()
	bytes.resize(side * side * 4)
	var stones: Array[Vector2] = []
	for id: String in Levels.by_island[i]:
		stones.append(atlas.altar(id))
	for y in side:
		await _breathe()
		for x in side:
			var p := corner + Vector2(x + 0.5, y + 0.5) * span / side
			var near := 1.0
			for w: Array in ways:
				near = minf(near, p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) - 0.85)
			for q in stones:
				near = minf(near, p.distance_to(q) - 0.75)
			var at := (y * side + x) * 4
			bytes[at] = int(clampf(near * 0.5 + 0.5, 0, 1) * 255)
			# Some islands have ways of flagstone.
			bytes[at + 1] = int(clampf((minf(plot.paved(p), near + 0.12) if Quarters.flagged(i) else plot.paved(p)) * 0.5 + 0.5, 0, 1) * 255) if plot else 255
			bytes[at + 2] = 255
	# Each spot is [where, how wide, how strong], in shade and in light.
	var dots := _shades(i)
	for light in 2:
		for d: Array in dots[light]:
			var mid: Vector2 = (d[0] - corner) * side / span - Vector2(0.5, 0.5)
			var wide: float = d[1] * side / span
			for y in range(maxi(0, floori(mid.y - wide)), mini(side, ceili(mid.y + wide) + 1)):
				for x in range(maxi(0, floori(mid.x - wide)), mini(side, ceili(mid.x + wide) + 1)):
					var k := 1.0 - smoothstep(0.25, 1.0, Vector2(x, y).distance_to(mid) / wide)
					var at := (y * side + x) * 4 + 2 + light
					bytes[at] = mini(255, bytes[at] + int(255 * k * d[2])) if light else int(bytes[at] * (1.0 - k * d[2]))
		await _breathe()
	return ImageTexture.create_from_image(Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, bytes))


## What darkens the ground round it, and what lights it up.
func _shades(i: int) -> Array:
	var dark: Array = []
	var bright: Array = []
	var plot: Plot = atlas.plots.get(i)
	for p: Dictionary in atlas.scenery(i):
		var wide: float = {"tree": 1.9, "pine": 1.5, "twisted": 1.7, "blossom": 1.6, "house": 2.4, "stone": 1.0}.get(p.kind, 0.9)
		dark.append([p.at, wide * p.size, 0.5])
		if p.kind in ["lamp", "candles", "fire"]:
			bright.append([p.at, 3.6, 0.85])
	for id: String in Levels.by_island[i]:
		dark.append([atlas.altar(id), 1.0, 0.4])
	if plot:
		for c: Dictionary in plot.clumps:
			dark.append([c.at, c.size * 1.25, 0.5])
		for kind in Plot.BUILT:
			for h: Dictionary in plot.part(kind):
				var half := Plot.half(h)
				for x: float in [-1.0, -0.33, 0.33, 1.0]:
					for y: float in [-1.0, -0.33, 0.33, 1.0]:
						dark.append([plot.centre + h.at + (half * Vector2(x, y)).rotated(-h.turn), 1.2, 0.35])
				if kind == "houses":
					bright.append([plot.centre + h.at + Vector2(0, half.y + 0.5).rotated(-h.turn), 2.4, 0.6])
		if Gothic.on(i):
			bright.append_array(_lit_ruins(plot))
			for b: int in [i - 1, i]:
				if b >= 0 and b < atlas.bridges.size():
					bright.append_array(StoneBridge.lights(atlas, b))
		for t: Dictionary in plot.terraces:
			var edge: PackedVector2Array = t.edge
			for k in edge.size():
				var to := edge[(k + 1) % edge.size()]
				var n := maxi(1, roundi(edge[k].distance_to(to) / 0.8))
				for j in n:
					dark.append([edge[k].lerp(to, float(j) / n), 1.1, 0.2])
	return [dark, bright]


## The light from the windows of chapels and spires, and from the lanterns on the parapets.
func _lit_ruins(plot: Plot) -> Array:
	var out: Array = []
	var all: Array = plot.part("villas").duplicate()
	for o: Dictionary in plot.part("rocks"):
		all.append_array(o.villas)
	for v: Dictionary in all:
		if v.get("style", "") == "chapel":
			out.append([plot.centre + v.at + Vector2(0, v.span.y / 2 + 0.5).rotated(-v.turn), 3.4, 0.75])
		elif v.get("style", "") == "spire":
			out.append([plot.centre + v.at, 2.6, 0.3])
	for line: Array in plot.part("parapets"):
		for end: Vector2 in [line[0], line[-1]]:
			out.append([plot.centre + end, 2.2, 0.6])
	return out


## The dark core of the underside. What one sees of the cliff hangs in front of it.
func _cliff(i: int) -> MeshInstance3D:
	var centre: Vector2 = Atlas.SPOTS[i].at
	var h := _h(i)
	var depth: float = Atlas.SPOTS[i].r * 0.8
	var plot: Plot = atlas.plots[i]
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + i
	var teeth := FastNoiseLite.new()
	teeth.seed = 40 + i
	teeth.frequency = 0.9
	var rings: Array = []
	var levels := 9
	for l in levels:
		await _breathe()
		var high: Array[Vector3] = []
		var low: Array[Vector3] = []
		var step := 0.0
		for s in RIM:
			var a := TAU * s / RIM
			var out := Vector2.from_angle(a)
			var edge := Atlas.rim(i, a)
			var deep := depth * (0.8 + 1.0 * teeth.get_noise_2d(out.x * 1.6, out.y * 1.6))
			if s % 3 == 0:
				step = rng.randf_range(-0.13, 0.04) if l else 0.0
			var ends: Array[Vector3] = []
			for k in 2:
				var f := float(l + k) / levels
				var wide := edge * maxf(0.0, pow(1.0 - f, 0.8) + step * (1.0 - f)) * (0.985 if k else 1.0)
				var y := h - 0.3 - deep * f
				if l + k == 0:
					wide = edge - 0.05
				if l + k == 0 and plot.wet(centre + out * edge, 0.35):
					y -= 0.3
				ends.append(_v(centre + out * wide, y))
			high.append(ends[0])
			low.append(ends[1])
		rings.append(high)
		rings.append(low)
	var kit := MeshKit.new()
	await _aside(func() -> void:
		Mason._skin(kit, rings, false, depth)
		kit.fold())
	return kit.node(mats[i].crags)


## Tall slabs that hang from the edge of the grass, in rows that draw in towards the bottom. Neighbours end together, in a few points.
func _clad_rim(places: Dictionary, i: int, rng: RandomNumberGenerator) -> void:
	var centre: Vector2 = Atlas.SPOTS[i].at
	var points := FastNoiseLite.new()
	points.seed = 70 + i
	points.frequency = 0.9
	for row: Array in [[0.985, 0.03, 3.0, 8.0, 2.2, 5.0], [0.84, 2.4, 4.0, 10.0, 3.4, 5.8], [0.52, 5.0, 4.0, 10.0, 3.6, 5.6]]:
		var a := rng.randf() * 0.1
		var end := a + TAU - 0.04
		while a < end:
			var edge := Atlas.rim(i, a)
			var here := Vector2.from_angle(a) * edge
			var ahead := Vector2.from_angle(a + 0.08) * Atlas.rim(i, a + 0.08)
			var out := (ahead - here).normalized().orthogonal()
			var wide := rng.randf_range(row[4], row[5])
			if row[1] > 1.0 or not atlas.plots[i].wet(centre + here, 0.8):
				clad(places, centre + here * row[0] - out * 0.25, out, _h(i) - row[1] - rng.randf() * (0.7 if rng.randf() < 0.5 else 0.12), lerpf(row[2], row[3], clampf(0.42 + 1.3 * points.get_noise_2d(cos(a), sin(a)) + rng.randf_range(-0.16, 0.16), 0.0, 1.0)), wide, rng.randf_range(2.0, 3.4), rng)
			a += wide * rng.randf_range(0.5, 0.72) / (edge * row[0])


func _altar(kits: Dictionary, places: Dictionary, at: Vector3, rng: RandomNumberGenerator) -> void:
	var kit: MeshKit = kits.dressed
	kit.lathe(at, [Vector2(0.78, -0.05), Vector2(0.78, 0.09), Vector2(0.73, 0.14), Vector2(0.55, 0.14)], STONE.darkened(0.12), 8, MeshKit.fine, PI / 8)
	kit.lathe(at, [Vector2(0.58, 0.14), Vector2(0.58, 0.22), Vector2(0.4, 0.32), Vector2(0.34, 0.6), Vector2(0.48, 0.74), Vector2(0.48, 0.78)], STONE, 8, MeshKit.fine, PI / 8)
	kit.box(at + Vector3(0, 0.76, -0.02), Vector3(1.0, 0.13, 0.74), STONE.lightened(0.15))
	for k in 3:
		var a := rng.randf() * TAU
		_put(places, "Pebble_Round_%d" % [1, 3][k % 2], at + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.85, 1.1), rng.randf_range(0.5, 0.9), a)


func _prop(kits: Dictionary, places: Dictionary, p: Dictionary, i: int, rng: RandomNumberGenerator) -> void:
	var at := _on(p.at)
	var s: float = p.size
	var dressed: MeshKit = kits.dressed
	if p.has("sown") and s < 0.86 and p.kind in ["tree", "twisted", "blossom"]:
		_young(places, p.kind, at, s, p.turn, i in [1, 3, 5] and rng.randf() < 0.5)
		return
	match p.kind:
		"tree":
			if i in [1, 3, 5] and rng.randf() < 0.5:
				_put(places, "TwistedTree_%d" % [1, 3][rng.randi() % 2], at, s * 0.23, p.turn)
			else:
				_put(places, "CommonTree_%d" % [1, 2, 3, 5][rng.randi() % 4], at, s * 0.42, p.turn)
			_put(places, "Plant_1", at + Vector3(0.4, 0, 0.3).rotated(Vector3.UP, p.turn), 0.4, p.turn)
			_put(places, "Bush_Common", at + Vector3(-0.55, -0.05, 0.1).rotated(Vector3.UP, p.turn), 0.36, p.turn)
		"twisted":
			_put(places, "TwistedTree_%d" % [1, 3][rng.randi() % 2], at, s * rng.randf_range(0.2, 0.26), p.turn)
			_put(places, "Fern_1", at + Vector3(0.5, 0, 0.35).rotated(Vector3.UP, p.turn), 0.1, p.turn)
		"blossom":
			_put(places, "TwistedTree_%d" % [1, 3][rng.randi() % 2], at, s * 0.17, p.turn, Vector3(1.15, 1, 1.15))
			_put(places, "Flower_4_Group", at + Vector3(0.5, 0, 0.3).rotated(Vector3.UP, p.turn), s * 0.3, p.turn)
		"toadstool":
			for k in 3:
				var foot := at + Vector3(0.42 * mini(k, 1), 0, 0).rotated(Vector3.UP, p.turn + k * 2.2)
				var h: float = s * [0.62, 0.4, 0.28][k]
				kits.cloth.lathe(foot, [Vector2(0.2, -0.04) * h, Vector2(0.13, 0.35) * h, Vector2(0.15, 0.7) * h], Color("fff0d6"), 8)
				kits.cloth.lathe(foot, [Vector2(0.12, 0.68) * h, Vector2(0.6, 0.6) * h, Vector2(0.56, 0.78) * h, Vector2(0.34, 0.98) * h, Vector2(0.0, 1.06) * h], Color("d8432f") if rng.randf() < 0.7 else Color("e08a3c"), 10)
				for j in 5:
					var way := Vector3(cos(j * 1.257 + k), 0, sin(j * 1.257 + k))
					kits.cloth.box(foot + (way * 0.43 + Vector3(0, 0.84, 0)) * h, Vector3(0.13, 0.09, 0.13) * h, Color("fff8ea"), -j * 1.257 - k, 0.7)
		"reeds":
			for k in 5:
				var off := Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.45, 0.45))
				_put(places, "Grass_Wispy_Short", at + off, s * rng.randf_range(0.7, 1.0), p.turn + k, Vector3(0.7, 2.2, 0.7))
		"stone":
			_standing_stone(dressed, at, s * rng.randf_range(1.2, 2.3), p.turn, rng)
		"lamp":
			dressed.lathe(at, [Vector2(0.26, -0.05), Vector2(0.26, 0.12), Vector2(0.12, 0.24), Vector2(0.075, 0.4), Vector2(0.065, 1.9), Vector2(0.14, 1.98), Vector2(0.14, 2.04)], STONE.darkened(0.3), 8)
			kits.light.box(at + Vector3(0, 2.04, 0), Vector3(0.24, 0.36, 0.24), Color.WHITE, p.turn)
			kits.slate.lathe(at, [Vector2(0.25, 2.4), Vector2(0.12, 2.55), Vector2(0.0, 2.72)], SLATE, 8)
		"goods":
			_put(places, "Barrel", at, s * 0.62, p.turn)
			_put(places, "Crate_Wooden", at + Vector3(0.62, 0.04, 0.1).rotated(Vector3.UP, p.turn), s * 0.5, p.turn + 0.3)
			if rng.randf() < 0.6:
				_put(places, "Crate_Wooden", at + Vector3(0.58, 0.04 + s * 0.6, 0.08).rotated(Vector3.UP, p.turn), s * 0.36, p.turn + 0.9)
			_put(places, "Bucket_Wooden_1", at + Vector3(-0.1, 0, 0.62).rotated(Vector3.UP, p.turn), 0.7, p.turn)
		"wagon":
			_put(places, "Prop_Wagon", at, 0.42, p.turn)
		"house":
			_house(places, at, rng.randf_range(0.4, 0.46), rng)
		"pine":
			_put(places, "Pine_%d" % [1, 2, 3, 5][rng.randi() % 4], at, s * 0.42, p.turn)
		"bush":
			_put(places, "Bush_Common_Flowers" if i == 0 or i % 3 == 1 and i > 5 else "Bush_Common", at, s * 0.62, p.turn)
		"rose":
			_put(places, "Bush_Common_Flowers", at, s * 0.68, p.turn)
			_put(places, "Flower_4_Group" if rng.randf() < 0.5 else "Flower_3_Group", at + Vector3(0.7, 0, 0.5).rotated(Vector3.UP, p.turn), s * 0.42, p.turn)
		"rock":
			_put(places, "Rock_Medium_%d" % rng.randi_range(1, 3), at, s * 0.36, p.turn)
			_put(places, "Fern_1", at + Vector3(0.5, 0, 0.35).rotated(Vector3.UP, p.turn), 0.1, p.turn)
		"crag":
			_put(places, "Rock_Medium_1", at, s * 0.52, p.turn, Vector3(1, rng.randf_range(1.5, 2.6), 1))
			_put(places, "Rock_Medium_3", at + Vector3(0.7, 0, 0.3).rotated(Vector3.UP, p.turn), s * 0.32, p.turn + 1, Vector3(1, 1.5, 1))
		"column":
			var tall := rng.randf_range(0.7, 2.6)
			var shaft := [Vector2(0.42, -0.05), Vector2(0.42, 0.16), Vector2(0.34, 0.2), Vector2(0.36, 0.27), Vector2(0.27, 0.34), Vector2(0.25, 0.3 + tall)]
			if tall > 1.8:
				shaft.append_array([Vector2(0.3, 0.34 + tall), Vector2(0.4, 0.5 + tall)])
				dressed.box(at + Vector3(0, 0.5 + tall, 0), Vector3(0.84, 0.13, 0.84), STONE.lightened(0.08), p.turn)
			else:
				shaft.append(Vector2(0.0, 0.42 + tall))
				var lying := at + Vector3(0.75, 0.2, 0.5).rotated(Vector3.UP, p.turn)
				dressed.rod(lying, lying + Vector3(0.75, 0.02, -0.2).rotated(Vector3.UP, p.turn), 0.24, STONE.darkened(0.08), 12)
			dressed.lathe(at, shaft, STONE, 14)
		"spire":
			_tower(kits, at, 1.0, 5.4)
		"hay":
			for k in 3:  # two bales with a third across them
				var bale := at + Vector3(0, 0.5, 0.05) if k == 2 else at + Vector3(0, -0.02, k * 0.6 - 0.3).rotated(Vector3.UP, p.turn)
				var turn: float = p.turn + (1.4 if k == 2 else 0.08 * k)
				dressed.box(bale, Vector3(1.15, 0.52, 0.56), Color("ffdc7a").darkened(0.07 * k), -turn)
				for x: float in [-0.3, 0.3]:
					kits.plank.box(bale + Vector3(x, -0.01, 0).rotated(Vector3.UP, turn), Vector3(0.05, 0.545, 0.585), WOOD.darkened(0.2), -turn)
		"gourds":
			for k in 5:
				var wide := s * rng.randf_range(0.16, 0.28)
				var spot := at + Vector3(0.42 if k else 0.0, 0, 0).rotated(Vector3.UP, p.turn + k * 1.6)
				dressed.lathe(spot, [Vector2(wide * 0.5, -0.02), Vector2(wide, wide * 0.5), Vector2(wide * 0.95, wide * 1.0), Vector2(wide * 0.45, wide * 1.4), Vector2(0.0, wide * 1.3)], Color("ff9a3c").darkened(rng.randf() * 0.2), 9)
				kits.plank.rod(spot + Vector3(0, wide * 1.25, 0), spot + Vector3(0.04, wide * 1.75, 0), 0.03, Color("8ba05a"), 5)
		"banner":
			dressed.lathe(at, [Vector2(0.24, -0.05), Vector2(0.24, 0.14), Vector2(0.08, 0.22)], STONE.darkened(0.2), 8)
			kits.plank.rod(at, at + Vector3(0, 3.3, 0), 0.05, WOOD.darkened(0.3))
			kits.plank.rod(at + Vector3(-0.42, 3.05, 0.06), at + Vector3(0.42, 3.05, 0.06), 0.035, WOOD.darkened(0.3))
			var cloth := Color(p.get("cloth", "c8463c"))
			for strip: Array in [[-0.27, 1.45], [0.0, 1.15], [0.27, 1.45]]:
				kits.cloth.box(at + Vector3(strip[0], 3.03 - strip[1], 0.11), Vector3(0.262, strip[1], 0.05), cloth if strip[0] else Color("ffe9b8"))
		"telescope":
			for k in 3:
				kits.plank.rod(at + Vector3(0.42, 0, 0).rotated(Vector3.UP, p.turn + TAU * k / 3), at + Vector3(0, 1.05, 0), 0.04, WOOD.darkened(0.25))
			var up := Vector3(0.62, 0.45, 0).rotated(Vector3.UP, p.turn)
			dressed.rod(at + Vector3(0, 1.1, 0) - up * 0.6, at + Vector3(0, 1.1, 0) + up * 0.3, 0.09, BRASS, 10)
			dressed.rod(at + Vector3(0, 1.1, 0) + up * 0.25, at + Vector3(0, 1.1, 0) + up * 1.15, 0.13, BRASS.darkened(0.12), 10)
		"sheep":
			var t := Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s), at)
			var fleece := Color("fff6e2")
			for ball: Array in [[Vector3(0, 0.5, 0.18), 0.3], [Vector3(0, 0.52, -0.16), 0.31], [Vector3(0, 0.68, 0.42), 0.17]]:
				dressed.lathe(t * ball[0], range(6).map(func(k: int) -> Vector2: return Vector2(sin(PI * k / 5), -cos(PI * k / 5)) * ball[1] * s), fleece, 9)
			dressed.rod(t * Vector3(0, 0.68, 0.45), t * Vector3(0, 0.6, 0.7), 0.09 * s, Color("4a4048"), 7)
			for x: int in [-1, 1]:
				dressed.rod(t * Vector3(x * 0.08, 0.76, 0.5), t * Vector3(x * 0.22, 0.72, 0.48), 0.035 * s, Color("4a4048"), 5)
				for z: float in [-0.24, 0.26]:
					dressed.rod(t * Vector3(x * 0.14, -0.02, z), t * Vector3(x * 0.14, 0.35, z), 0.045 * s, Color("4a4048"), 5)
		"rack":
			var t := Transform3D(Basis(Vector3.UP, p.turn), at)
			for x: int in [-1, 1]:
				for z: int in [-1, 1]:
					kits.plank.rod(t * Vector3(x * 0.8, 0, z * 0.32), t * Vector3(x * 0.8, 1.6, -z * 0.06), 0.045, WOOD.darkened(0.25))
			kits.plank.rod(t * Vector3(-1.0, 1.5, 0), t * Vector3(1.0, 1.5, 0), 0.04, WOOD.darkened(0.15))
			for k in 6:
				var hook := t * Vector3(-0.6 + k * 0.24, 1.46, 0)
				kits.cloth.lathe(hook - Vector3(0, 0.5, 0), [Vector2(0.09, -0.06), Vector2(0.025, 0.06), Vector2(0.08, 0.26), Vector2(0.05, 0.42), Vector2(0.0, 0.5)], Color("b9d4de") if k % 2 else Color("f0a88a"), 6)
		"anchor":
			var t := Transform3D(Basis(Vector3.UP, p.turn) * Basis(Vector3.BACK, 0.35), at)
			var iron := Color("6d7680")
			dressed.rod(t * Vector3(0, 0.05, 0), t * Vector3(0, 1.35, 0), 0.06, iron, 8)
			dressed.rod(t * Vector3(-0.36, 1.1, 0), t * Vector3(0.36, 1.1, 0), 0.05, iron, 6)
			var last := t * Vector3(-0.55, 0.42, 0)
			for k in 8:
				var a := PI + PI * (k + 1) / 8
				var next := t * Vector3(cos(a) * 0.55, 0.42 + sin(a) * 0.37, 0)
				dressed.rod(last, next, 0.065, iron, 6)
				last = next
		"vane":
			dressed.lathe(at, [Vector2(0.4, -0.05), Vector2(0.4, 0.15), Vector2(0.26, 0.2), Vector2(0.2, 0.85), Vector2(0.28, 0.92), Vector2(0.0, 1.0)], STONE, 8, MeshKit.fine)
			dressed.rod(at + Vector3(0, 0.9, 0), at + Vector3(0, 3.1, 0) * s, 0.045, Color("5d666f"), 6)
			var top := at + Vector3(0, 3.1, 0) * s
			for k in 4:
				var out := Vector3(0, 0, -0.42 if k == 0 else -0.32).rotated(Vector3.UP, PI / 2 * k)
				dressed.rod(top - Vector3(0, 0.55, 0), top - Vector3(0, 0.55, 0) + out, 0.03, Color("5d666f"), 5)
				dressed.lathe(top - Vector3(0, 0.62, 0) + out, [Vector2(0.0, 0), Vector2(0.07, 0.07), Vector2(0.0, 0.14)], BRASS if k == 0 else Color("5d666f"), 6)
			apart(Transform3D(Basis.IDENTITY, top), {"kind": "veer", "shade": false, "phase": at.x}, func(own: Dictionary, _places: Dictionary) -> void:
				var way := Vector3(1, 0, 0).rotated(Vector3.UP, p.turn)
				own.dressed.rod(top - way * 0.75, top + way * 0.7, 0.035, BRASS, 5)
				own.dressed.box(top + way * 0.78 - Vector3(0, 0.1, 0), Vector3(0.2, 0.2, 0.05), BRASS, -p.turn)
				own.dressed.box(top - way * 0.72 - Vector3(0, 0.15, 0), Vector3(0.3, 0.3, 0.05), BRASS.darkened(0.1), -p.turn)
				# The cock above the arrow.
				own.dressed.box(top + Vector3(0, 0.08, 0), Vector3(0.4, 0.24, 0.06), Color("d9694a"), -p.turn, 0.7)
				own.dressed.box(top + way * 0.16 + Vector3(0, 0.26, 0), Vector3(0.14, 0.26, 0.06), Color("d9694a"), -p.turn)
				own.dressed.box(top - way * 0.24 + Vector3(0, 0.2, 0), Vector3(0.2, 0.3, 0.06), Color("d9694a").darkened(0.15), -p.turn, 1.3)
			)
		"apple":
			var id: String = "CommonTree_%d" % [3, 5][rng.randi() % 2]
			_put(places, id, at, s * 0.36, p.turn)
			var tree := models.told(id)
			var twigs := _twigs(tree[0])
			for k in 11:
				var fruit: Vector3 = at + (twigs[rng.randi() % twigs.size()] * 0.36 * s * tree[1]).rotated(Vector3.UP, p.turn)
				kits.cloth.lathe(fruit, [Vector2(0.0, -0.09), Vector2(0.085, -0.04), Vector2(0.09, 0.04), Vector2(0.0, 0.09)], Color("e8412e"), 7)
		"basket":
			dressed.lathe(at, [Vector2(0.2, -0.02), Vector2(0.3, 0.3), Vector2(0.33, 0.32), Vector2(0.33, 0.38), Vector2(0.26, 0.38), Vector2(0.24, 0.28)], Color("e6b877"), 10)
			for k in 7:
				var spot := at + Vector3(cos(k * 1.05), 0, sin(k * 1.05)) * (0.17 if k else 0.0) + Vector3(0, 0.38 if k else 0.45, 0)
				kits.cloth.lathe(spot, [Vector2(0.0, -0.09), Vector2(0.09, -0.03), Vector2(0.09, 0.03), Vector2(0.0, 0.09)], Color("e8412e") if k % 3 else Color("f0b43c"), 6)
		"stump":
			kits.plank.lathe(at, [Vector2(0.5, -0.05), Vector2(0.38, 0.15), Vector2(0.34, 0.46), Vector2(0.3, 0.5)], WOOD.darkened(0.3), 9)
			dressed.lathe(at, [Vector2(0.31, 0.49), Vector2(0.0, 0.5)], Color("f0d29a"), 9)
			_put(places, "Mushroom_Common", at + Vector3(0.42, 0, 0.2).rotated(Vector3.UP, p.turn), 0.9, p.turn)
		"log":
			var way := Vector3(0.8, 0, 0).rotated(Vector3.UP, p.turn) * s
			var lift := Vector3(0, 0.22, 0)
			kits.plank.rod(at - way + lift, at + way + lift, 0.27, WOOD.darkened(0.3), 9)
			for end: int in [-1, 1]:
				dressed.rod(at + way * end + lift, at + way * end * 1.015 + lift, 0.27, Color("f0d29a"), 9)
				for k in 9:
					var a := way.cross(Vector3.UP).normalized() * cos(TAU * k / 9) + Vector3.UP * sin(TAU * k / 9)
					var b := way.cross(Vector3.UP).normalized() * cos(TAU * (k + 1) / 9) + Vector3.UP * sin(TAU * (k + 1) / 9)
					var tip := at + way * end * 1.015 + lift
					if end > 0:
						dressed.tri(tip, tip + a * 0.27, tip + b * 0.27, Color("f0d29a"))
					else:
						dressed.tri(tip, tip + b * 0.27, tip + a * 0.27, Color("f0d29a"))
			_put(places, "Fern_1", at + Vector3(0.2, 0, 0.45).rotated(Vector3.UP, p.turn), 0.1, p.turn)
		"sign":
			kits.plank.rod(at - Vector3(0, 0.05, 0), at + Vector3(0, 1.75, 0), 0.06, WOOD.darkened(0.3))
			for k in 2:
				var turn: float = p.turn + k * 2.5
				kits.plank.box(at + Vector3(0.28, 1.2 + k * 0.3, 0.04).rotated(Vector3.UP, turn), Vector3(0.8, 0.22, 0.06), WOOD.lightened(0.1 * k), -turn)
		"scarecrow":
			kits.plank.rod(at, at + Vector3(0, 1.6, 0), 0.045, WOOD.darkened(0.3))
			kits.plank.rod(at + Vector3(-0.6, 1.2, 0), at + Vector3(0.6, 1.2, 0), 0.04, WOOD.darkened(0.3))
			kits.cloth.box(at + Vector3(0, 0.62, 0), Vector3(0.5, 0.66, 0.2), Color("4f7fb8"), 0.0, 0.8)
			kits.cloth.box(at + Vector3(0, 1.1, 0), Vector3(1.05, 0.2, 0.17), Color("4f7fb8"))
			dressed.lathe(at + Vector3(0, 1.5, 0), [Vector2(0.0, -0.16), Vector2(0.16, -0.05), Vector2(0.16, 0.07), Vector2(0.0, 0.17)], Color("f2cf6a"), 9)
			dressed.lathe(at + Vector3(0, 1.6, 0), [Vector2(0.36, 0.0), Vector2(0.16, 0.04), Vector2(0.12, 0.26), Vector2(0.0, 0.3)], Color("c89a4e"), 9)
		"topiary":
			dressed.lathe(at, [Vector2(0.22, -0.02), Vector2(0.32, 0.32), Vector2(0.36, 0.34), Vector2(0.36, 0.42), Vector2(0.28, 0.42)], Color("d98a62"), 10)
			_put(places, "Bush_Common_Flowers", at + Vector3(0, 0.38, 0), 0.36 * s, p.turn)
			_put(places, "Bush_Common_Flowers", at + Vector3(0, 0.95, 0), 0.24 * s, p.turn + 1)
		"birdbath":
			dressed.lathe(at, [Vector2(0.32, -0.05), Vector2(0.32, 0.1), Vector2(0.14, 0.18), Vector2(0.11, 0.7), Vector2(0.45, 0.86), Vector2(0.47, 0.94), Vector2(0.38, 0.93), Vector2(0.36, 0.88)], STONE.lightened(0.08), 12)
			dressed.lathe(at, [Vector2(0.38, 0.89), Vector2(0.0, 0.895)], Color("6cc4e0"), 12)
			dressed.lathe(at + Vector3(0.4, 1.02, 0), [Vector2(0.0, -0.09), Vector2(0.09, 0.0), Vector2(0.05, 0.1), Vector2(0.0, 0.16)], Color("b98a5e"), 7)
			dressed.rod(at + Vector3(0.36, 1.04, 0), at + Vector3(0.22, 1.14, 0), 0.02, Color("8a6340"), 5)
		"casks":
			for k in 3:
				var on := Vector3((k - 0.5) * 0.74 if k < 2 else 0.0, 0.36 if k < 2 else 0.98, -0.5)
				cask(kits, Transform3D(Basis(Vector3.UP, p.turn) * Basis(Vector3.RIGHT, PI / 2), at + on.rotated(Vector3.UP, p.turn) * s), 0.36 * s, 1.0 * s)
		"staves":
			var t := Transform3D(Basis(Vector3.UP, p.turn), at)
			for k in 11:
				var row: int = [0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2][k]
				var x: float = [-0.44, -0.22, 0.0, 0.22, 0.44, -0.33, -0.11, 0.11, 0.33, -0.12, 0.12][k]
				kits.plank.box(t * Vector3(x, row * 0.13, rng.randf_range(-0.06, 0.06)), Vector3(0.2, 0.12, 1.25), WOOD.lightened(rng.randf() * 0.25), -p.turn)
		"ashlar":
			for k in 5:
				var on := Vector3([-0.42, 0.42, 0.0, -0.3, 0.35][k], 0.46 if k > 2 else -0.04, [0.3, 0.26, -0.36, 0.05, 0.1][k]) * s
				dressed.box(at + on.rotated(Vector3.UP, p.turn), Vector3(0.74, 0.48, 0.52) * s, STONE.lightened(rng.randf_range(0.0, 0.16)), -p.turn + rng.randf_range(-0.15, 0.15))
		"statue":
			dressed.box(at - Vector3(0, 0.05, 0), Vector3(0.95, 0.3, 0.95), STONE.darkened(0.08), -p.turn)
			dressed.box(at + Vector3(0, 0.22, 0), Vector3(0.7, 0.75, 0.7), STONE, -p.turn)
			dressed.box(at + Vector3(0, 0.95, 0), Vector3(0.86, 0.12, 0.86), STONE.lightened(0.1), -p.turn)
			var t := Transform3D(Basis(Vector3.UP, p.turn), at + Vector3(0, 1.05, 0))
			var pale := STONE.lightened(0.18)
			dressed.lathe(t.origin, [Vector2(0.3, 0), Vector2(0.24, 0.5), Vector2(0.17, 0.8), Vector2(0.24, 1.1), Vector2(0.1, 1.24)], pale, 10)
			dressed.lathe(t.origin, [Vector2(0.0, 1.18), Vector2(0.13, 1.28), Vector2(0.13, 1.42), Vector2(0.0, 1.54)], pale, 9)
			dressed.rod(t * Vector3(0.2, 1.08, 0), t * Vector3(0.36, 0.78, 0.2), 0.065, pale)
			dressed.rod(t * Vector3(-0.2, 1.08, 0), t * Vector3(-0.42, 1.42, 0.1), 0.065, pale)
			dressed.rod(t * Vector3(-0.42, 0.9, 0.1), t * Vector3(-0.42, 1.95, 0.1), 0.035, BRASS, 6)
		"candles":
			dressed.lathe(at, [Vector2(0.5, -0.05), Vector2(0.5, 0.12), Vector2(0.4, 0.2), Vector2(0.0, 0.2)], STONE.darkened(0.1), 10)
			for k in 3:
				var foot := at + Vector3(0.0 if k == 0 else 0.24, 0.18, 0).rotated(Vector3.UP, p.turn + k * 2.3)
				_candle(kits, foot, [0.15, 0.1, 0.09][k] * s, [1.25, 0.7, 0.45][k] * s, Color("fff0cf") if k != 1 else Color("f3b8a0"))
		"mirror":
			var t := Transform3D(Basis(Vector3.UP, p.turn) * Basis(Vector3.RIGHT, -0.12), at)
			for x: int in [-1, 1]:
				dressed.rod(t * Vector3(x * 0.55, -0.05, 0), t * Vector3(x * 0.55, 2.0, 0), 0.07, BRASS, 7)
				dressed.rod(t * Vector3(x * 0.55, 0.5, 0), t * Vector3(x * 0.55, 0.03, -0.42), 0.05, BRASS.darkened(0.2), 6)
			var last := t * Vector3(0.55, 2.0, 0)
			for k in 8:
				var next := t * Vector3(cos(PI * (k + 1) / 8) * 0.55, 2.0 + sin(PI * (k + 1) / 8) * 0.5, 0)
				kits.cloth.tri(t * Vector3(0, 2.0, 0.03), next + t.basis.z * 0.03, last + t.basis.z * 0.03, Color("a9d8ea"))
				dressed.tri(t * Vector3(0, 2.0, -0.03), last - t.basis.z * 0.03, next - t.basis.z * 0.03, BRASS.darkened(0.35))
				last = next
			dressed.torus(t * Vector3(0, 2.0, 0), t.basis.x * 0.55, t.basis.y * 0.5, 0.07, BRASS, 10, 7, 0.5)
			dressed.rod(t * Vector3(-0.55, 0.3, 0), t * Vector3(0.55, 0.3, 0), 0.07, BRASS, 7)
			# Two bright bands run across the glass.
			for band: Array in [[-0.52, 0.52, 0.3, 2.0, Color("a9d8ea"), 0.03], [-0.36, -0.1, 0.5, 1.9, Color("e6f7ff"), 0.045], [0.06, 0.16, 0.5, 1.9, Color("e6f7ff"), 0.045]]:
				kits.cloth.quad(t * Vector3(band[0], band[3], band[5]), t * Vector3(band[1], band[3], band[5]), t * Vector3(band[1], band[2], band[5]), t * Vector3(band[0], band[2], band[5]), band[4])
			dressed.quad(t * Vector3(0.52, 2.0, -0.03), t * Vector3(-0.52, 2.0, -0.03), t * Vector3(-0.52, 0.3, -0.03), t * Vector3(0.52, 0.3, -0.03), BRASS.darkened(0.35))
		"anvil":
			var iron := Color("5d666f")
			kits.plank.lathe(at, [Vector2(0.34, -0.05), Vector2(0.3, 0.42), Vector2(0.0, 0.43)], WOOD.darkened(0.3), 9)
			dressed.box(at + Vector3(0, 0.42, 0), Vector3(0.42, 0.12, 0.28), iron, -p.turn)
			dressed.box(at + Vector3(0, 0.52, 0), Vector3(0.24, 0.16, 0.18), iron.darkened(0.1), -p.turn)
			dressed.box(at + Vector3(0, 0.66, 0), Vector3(0.62, 0.16, 0.27), iron.lightened(0.1), -p.turn)
			dressed.box(at + Vector3(0.42, 0.7, 0).rotated(Vector3.UP, p.turn), Vector3(0.3, 0.1, 0.14), iron.lightened(0.1), -p.turn)
		"balloons":
			kits.plank.rod(at, at + Vector3(0, 1.0, 0), 0.06, WOOD.darkened(0.2))
			kits.plank.lathe(at, [Vector2(0.32, -0.05), Vector2(0.26, 0.2), Vector2(0.0, 0.22)], WOOD, 8)
			apart(Transform3D(Basis.IDENTITY, at + Vector3(0, 1.0, 0)), {"kind": "rock", "size": 0.07, "shade": false, "phase": at.x * 3.0}, func(own: Dictionary, _places: Dictionary) -> void:
				for k in 7:
					var on := at + Vector3(cos(k * 1.05) * 0.42, 2.3, sin(k * 1.05) * 0.42) + Vector3(0, 0.24 * (k % 3), 0)
					if k == 6:
						on = at + Vector3(0, 3.0, 0)
					own.cloth.rod(at + Vector3(0, 1.0, 0), on, 0.012, Color("fff4de"), 4)
					own.cloth.lathe(on, [Vector2(0.0, -0.02), Vector2(0.14, 0.12), Vector2(0.22, 0.32), Vector2(0.17, 0.5), Vector2(0.0, 0.58)], [Color("e8583c"), Color("f2bf45"), Color("4aa39a"), Color("d76a9c"), Color("5f7fd0")][k % 5], 9)
			)
		"heron":
			live_heron(kits, Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s), at))
		"cattails":
			for k in 8:
				var foot := at + Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * 0.13 * sqrt(k) * s
				var tip := foot + Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0.9, 1.6) * s, rng.randf_range(-0.12, 0.12))
				kits.cloth.rod(foot, tip, 0.02, Color("7f9a4a"), 4)
				kits.cloth.tube([foot.lerp(tip, 0.72), foot.lerp(tip, 0.76), foot.lerp(tip, 0.92), foot.lerp(tip, 0.96)], [0.0, 0.055, 0.055, 0.0], Color("8a5636"), 6)
			_put(places, "Grass_Wispy_Short", at, s * 0.9, p.turn, Vector3(0.8, 1.8, 0.8))
			_put(places, "Grass_Wispy_Short", at + Vector3(0.25, 0, 0.15), s * 0.8, p.turn + 2, Vector3(0.7, 2.0, 0.7))
		"cairn":
			var y := -0.08
			var aside := Vector3.ZERO
			for k in 5:
				var r: float = [0.55, 0.4, 0.5, 0.27, 0.34][k] * s * rng.randf_range(0.9, 1.1)
				var tall: float = r * rng.randf_range(0.75, 1.1)
				dressed.lathe(at + aside + Vector3(0, y, 0), [Vector2(0.0, 0.0), Vector2(r * 0.7, 0.0), Vector2(r, tall * 0.4), Vector2(r * 0.85, tall * 0.8), Vector2(r * 0.4, tall), Vector2(0.0, tall)], STONE.darkened(rng.randf_range(0.02, 0.24)), 7, false, rng.randf() * TAU)
				y += tall * 0.94
				aside += Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.08, 0.08)) * s
		"face":
			var t := Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s), at)
			var grey := STONE.darkened(rng.randf_range(0.06, 0.18))
			dressed.box(at - Vector3(0, 0.1, 0), Vector3(0.86, 1.15, 0.72) * s, grey, -p.turn, 0.94)
			dressed.box(at + Vector3(0, 1.0, 0) * s, Vector3(0.84, 1.0, 0.66) * s, grey.lightened(0.04), -p.turn, 0.84)
			dressed.box(t * Vector3(0, 1.42, 0.3), Vector3(0.8, 0.17, 0.24) * s, grey.lightened(0.1), -p.turn)
			dressed.box(t * Vector3(0, 0.88, 0.36), Vector3(0.2, 0.6, 0.22) * s, grey.lightened(0.1), -p.turn, 0.7)
			dressed.box(t * Vector3(0, 0.55, 0.36), Vector3(0.46, 0.13, 0.12) * s, grey.darkened(0.3), -p.turn)
			for x: int in [-1, 1]:
				dressed.box(t * Vector3(x * 0.21, 1.16, 0.31), Vector3(0.24, 0.24, 0.1) * s, Color("20262e"), -p.turn)
				kits.light.box(t * Vector3(x * 0.21, 1.22, 0.34), Vector3(0.1, 0.12, 0.08) * s, Color("d8ffe8"), -p.turn)
				dressed.box(t * Vector3(x * 0.47, 0.8, -0.02), Vector3(0.13, 0.6, 0.24) * s, grey, -p.turn)
			_put(places, "Fern_1", t * Vector3(0.45, 0, 0.45), 0.1, p.turn)
		"frog":
			var t := Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s), at)
			var green := Color("7cc04a")
			kits.cloth.tube([t * Vector3(0, 0.12, -0.3), t * Vector3(0, 0.17, -0.18), t * Vector3(0, 0.24, 0.02), t * Vector3(0, 0.29, 0.18), t * Vector3(0, 0.28, 0.3)], [0.02, 0.17, 0.22, 0.17, 0.02].map(func(r: float) -> float: return r * s), green, 9)
			for x: int in [-1, 1]:
				kits.cloth.lathe(t * Vector3(x * 0.11, 0.38, 0.14), [Vector2(0.0, 0.0), Vector2(0.075, 0.03), Vector2(0.07, 0.1), Vector2(0.0, 0.15)].map(func(q: Vector2) -> Vector2: return q * s), Color("fff8ea"), 8)
				dressed.lathe(t * Vector3(x * 0.12, 0.44, 0.2), [Vector2(0.0, 0.0), Vector2(0.03, 0.03), Vector2(0.0, 0.06)].map(func(q: Vector2) -> Vector2: return q * s), Color("20262e"), 6)
				kits.cloth.tube([t * Vector3(x * 0.16, 0.14, -0.16), t * Vector3(x * 0.32, 0.22, -0.02), t * Vector3(x * 0.28, 0.02, -0.16), t * Vector3(x * 0.36, 0.02, 0.08)], [0.07, 0.07, 0.04, 0.04].map(func(r: float) -> float: return r * s), green.darkened(0.12), 6)
				kits.cloth.tube([t * Vector3(x * 0.14, 0.2, 0.14), t * Vector3(x * 0.2, 0.02, 0.24), t * Vector3(x * 0.22, 0.02, 0.34)], [0.05, 0.035, 0.03].map(func(r: float) -> float: return r * s), green.darkened(0.12), 6)
		"snowman":
			var t := Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s), at)
			var snow := Color("f4f9ff")
			_lump(kits.cloth, t * Vector3(0, 0.34, 0), 0.42 * s, snow)
			_lump(kits.cloth, t * Vector3(0, 0.86, 0), 0.3 * s, snow)
			_lump(kits.cloth, t * Vector3(0, 1.27, 0), 0.22 * s, snow)
			var scarf := Color(p.get("scarf", ["d9483c", "3f7fb8", "e0a030", "4a9a6a"][rng.randi() % 4]))
			kits.cloth.torus(t * Vector3(0, 1.08, 0), t.basis.x * 0.17, t.basis.z * 0.17, 0.07 * s, scarf, 10, 5)
			kits.cloth.box(t * Vector3(0.12, 0.72, 0.27), Vector3(0.12, 0.36, 0.05) * s, scarf, -p.turn)
			kits.cloth.tube([t * Vector3(0, 1.27, 0.2), t * Vector3(0, 1.25, 0.46)], [0.05 * s, 0.0], Color("f0862c"), 6)
			for x: int in [-1, 1]:
				_lump(dressed, t * Vector3(x * 0.08, 1.35, 0.18), 0.032 * s, Color("20262e"))
				kits.plank.rod(t * Vector3(x * 0.26, 0.92, 0), t * Vector3(x * 0.66, 1.18, 0.12), 0.025 * s, WOOD.darkened(0.3), 5)
			for y: float in [0.74, 0.9]:
				_lump(dressed, t * Vector3(0, y, 0.29), 0.035 * s, Color("20262e"))
			if rng.randf() < 0.6:
				kits.cloth.lathe(t * Vector3(0, 1.42, 0), [Vector2(0.27, 0.0), Vector2(0.27, 0.04), Vector2(0.17, 0.05), Vector2(0.16, 0.3), Vector2(0.0, 0.3)].map(func(q: Vector2) -> Vector2: return q * s), Color("33404e"), 10)
			else:
				kits.cloth.lathe(t * Vector3(0, 1.4, 0), [Vector2(0.23, 0.0), Vector2(0.2, 0.12), Vector2(0.0, 0.32)].map(func(q: Vector2) -> Vector2: return q * s), scarf, 10)
		"snowballs":
			for row: Array in [[0.0, 0.32, 5], [0.24, 0.17, 3], [0.46, 0.0, 1]]:
				for k: int in row[2]:
					_lump(kits.cloth, at + Vector3(cos(TAU * k / row[2]) * row[1], 0.13 + row[0], sin(TAU * k / row[2]) * row[1]) * s, 0.17 * s, Color("f4f9ff").darkened(0.05 * (k % 2)), 8)
		"palm":
			var t := Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s), at)
			var trunk: Array = []
			for k in 8:
				trunk.append(t * Vector3(0.012 * k * k, k * 0.46 - 0.05, 0))
			kits.plank.tube(trunk, [0.22, 0.17, 0.16, 0.15, 0.14, 0.13, 0.13, 0.1], WOOD.darkened(0.12), 8)
			var crown := Vector3(0.6, 3.2, 0)
			for k in 9:
				var out := Vector3(cos(TAU * k / 9), 0, sin(TAU * k / 9))
				var side := Vector3(-out.z, 0, out.x)
				var tone := Color(Isles.look(i).leaf[1]).darkened(0.08 + 0.12 * (k % 2))
				var last: Array = []
				for j in 6:
					var f := j / 5.0
					var on := crown + out * f * 1.75 + Vector3(0, 0.75 * sin(f * 2.5) - 0.95 * f * f, 0)
					var wide := 0.34 * sin(PI * minf(f * 0.85 + 0.12, 1.0))
					var row: Array = [on - side * wide - Vector3(0, wide * 0.5, 0), on, on + side * wide - Vector3(0, wide * 0.5, 0)]
					if j:
						for half in 2:
							kits.steam.quad(t * last[half], t * row[half], t * row[half + 1], t * last[half + 1], tone.lightened(0.1 * half))
							kits.steam.quad(t * last[half + 1], t * row[half + 1], t * row[half], t * last[half], tone)
					last = row
			for k in 3:
				_lump(kits.plank, t * (crown + Vector3(cos(k * 2.1), -0.7, sin(k * 2.1)) * 0.2), 0.14 * s, Color("a86a3c"), 8)
		"cactus":
			var t := Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s), at)
			var green := Color("6fae62")
			kits.cloth.tube([t * Vector3(0, -0.05, 0), t * Vector3(0, 1.5, 0), t * Vector3(0, 1.75, 0), t * Vector3(0, 1.85, 0)], [0.24 * s, 0.24 * s, 0.17 * s, 0.0], green, 9)
			for arm: Array in [[1, 0.55, 1.25], [-1, 0.8, 1.4]]:
				var x: int = arm[0]
				kits.cloth.tube([t * Vector3(x * 0.15, arm[1], 0), t * Vector3(x * 0.45, arm[1] + 0.05, 0), t * Vector3(x * 0.55, arm[1] + 0.22, 0), t * Vector3(x * 0.55, arm[2], 0), t * Vector3(x * 0.55, arm[2] + 0.12, 0)], [0.14 * s, 0.14 * s, 0.14 * s, 0.13 * s, 0.0], green.lightened(0.08), 8)
			_lump(kits.cloth, t * Vector3(0, 1.88, 0), 0.11 * s, Color("e57c9c"), 8)
		"bottle":
			var tone: Color = Color(p.paint) if p.has("paint") else glass(int(absf(p.at.x * 5.3 + p.at.y * 3.1)))
			var shape: Array = [
				[Vector2(0.24, 0.0), Vector2(0.34, 0.08), Vector2(0.36, 0.6), Vector2(0.28, 0.82), Vector2(0.1, 0.98), Vector2(0.09, 1.3), Vector2(0.14, 1.34), Vector2(0.13, 1.42), Vector2(0.0, 1.4)],
				[Vector2(0.2, 0.0), Vector2(0.24, 0.05), Vector2(0.4, 0.42), Vector2(0.36, 0.68), Vector2(0.13, 0.86), Vector2(0.12, 1.02), Vector2(0.27, 1.2), Vector2(0.24, 1.2), Vector2(0.0, 1.06)],
				[Vector2(0.18, 0.0), Vector2(0.18, 0.05), Vector2(0.36, 0.24), Vector2(0.42, 0.45), Vector2(0.33, 0.68), Vector2(0.08, 0.8), Vector2(0.07, 1.45), Vector2(0.11, 1.5), Vector2(0.0, 1.5)],
			][int(absf(p.at.x * 2.9 + p.at.y * 1.7)) % 3]
			kits.cloth.lathe(at - Vector3(0, 0.03, 0), shape.map(func(q: Vector2) -> Vector2: return q * s), tone, 14)
			var shine := Vector3(-0.45, 0, 0.89) * s
			kits.steam.tube([at + shine * 0.33 + Vector3(0, 0.22 * s, 0), at + shine * 0.39 + Vector3(0, 0.38 * s, 0), at + shine * 0.36 + Vector3(0, 0.56 * s, 0)], [0.0, 0.045 * s, 0.0], tone.lightened(0.65), 6)
		"panes":
			var t := Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s), at)
			for x: float in [-0.7, 0.7]:
				kits.plank.box(t * Vector3(x, -0.05, 0), Vector3(0.12, 0.16, 1.1) * s, WOOD.darkened(0.25), -p.turn)
				kits.plank.rod(t * Vector3(x, 0.05, -0.4), t * Vector3(x, 1.25, -0.5), 0.05 * s, WOOD.darkened(0.2))
			kits.plank.rod(t * Vector3(-0.75, 1.15, -0.49), t * Vector3(0.75, 1.15, -0.49), 0.05 * s, WOOD)
			for k in 4:
				var tone := glass(k * 2 + int(absf(p.at.x + p.at.y) * 3))
				var x := (k - 1.5) * 0.14
				var foot := Vector3(x, 0.12, 0.38 - k * 0.2)
				var half := Vector3(0.52, 0, 0)
				var tip := Vector3(0, 1.25 - 0.12 * ((k * 3) % 4), -0.26)
				var q: Array[Vector3] = [t * (foot - half + tip), t * (foot + half + tip), t * (foot + half), t * (foot - half)]
				kits.cloth.quad(q[0], q[1], q[2], q[3], tone)
				kits.cloth.quad(q[3], q[2], q[1], q[0], tone.darkened(0.2))
				var a := foot - half * 0.5 + tip * 0.9 + Vector3(0, 0, 0.02)
				var b := foot - half * 0.85 + tip * 0.25 + Vector3(0, 0, 0.02)
				kits.steam.quad(t * a, t * (a + half * 0.28), t * (b + half * 0.28), t * b, tone.lightened(0.55))
		"ingots":
			var t := Transform3D(Basis(Vector3.UP, p.turn), at)
			for k in 9:
				var row := 0 if k < 4 else (1 if k < 7 else 2)
				var x: float = [-0.42, -0.14, 0.14, 0.42, -0.28, 0.0, 0.28, -0.14, 0.14][k]
				dressed.box(t * (Vector3(x, row * 0.19 - 0.02, 0) * s), Vector3(0.27, 0.19, 0.95) * s, Color("a9b4c2").lightened(0.12 * ((k * 5) % 3)), -p.turn, 0.8)
		"pencil":
			var tone: Color = Color(p.paint) if p.has("paint") else glass(int(absf(p.at.x * 3.7 + p.at.y * 2.3)))
			var lean := Vector3(cos(p.turn), 0, sin(p.turn)) * 0.14
			var up := (Vector3.UP + lean).normalized() * s
			dressed.tube([at + up * 0.02, at + up * 0.3], [0.03 * s, 0.09 * s], Color("38445a"), 6)
			kits.plank.tube([at + up * 0.25, at + up * 0.7], [0.075 * s, 0.22 * s], Color("f0d0a0"), 6)
			kits.cloth.tube([at + up * 0.68, at + up * 2.5], [0.22 * s, 0.22 * s], tone, 6)
			dressed.tube([at + up * 2.48, at + up * 2.72], [0.235 * s, 0.235 * s], BRASS, 8)
			kits.cloth.tube([at + up * 2.7, at + up * 2.95, at + up * 3.05], [0.21 * s, 0.2 * s, 0.0], Color("e57c9c"), 8)
		"scroll":
			var t := Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s), at)
			var paper := Color("f2e6c8")
			for k in 3:
				var on := Vector3(0, 0.17 if k < 2 else 0.47, (k - 0.5) * 0.36 if k < 2 else 0.0)
				kits.cloth.tube([t * (on - Vector3(0.7, 0, 0)), t * (on + Vector3(0.7, 0, 0))], [0.18 * s, 0.18 * s], paper.darkened(0.05 * k), 10)
				kits.cloth.tube([t * (on - Vector3(0.05, 0, 0)), t * (on + Vector3(0.05, 0, 0))], [0.195 * s, 0.195 * s], glass(k * 2), 10)
				for x: int in [-1, 1]:
					var rim: Array = []
					for j in 9:
						rim.append(t * (on + Vector3(x * 0.705, cos(TAU * j / 8) * 0.17, sin(TAU * j / 8) * 0.17)))
					for j in 8:
						if x > 0:
							kits.cloth.tri(t * (on + Vector3(0.705, 0, 0)), rim[j + 1], rim[j], paper.darkened(0.22))
						else:
							kits.cloth.tri(t * (on - Vector3(0.705, 0, 0)), rim[j], rim[j + 1], paper.darkened(0.22))
		"inkpot":
			kits.cloth.lathe(at - Vector3(0, 0.03, 0), [Vector2(0.4, 0), Vector2(0.46, 0.08), Vector2(0.46, 0.4), Vector2(0.24, 0.58), Vector2(0.22, 0.7), Vector2(0.28, 0.73), Vector2(0.28, 0.8), Vector2(0.18, 0.8)].map(func(q: Vector2) -> Vector2: return q * s), Color("4c6fb0"), 12)
			dressed.lathe(at, [Vector2(0.19, 0.79) * s, Vector2(0.0, 0.77) * s], Color("20262e"), 12)
			var t := Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s), at)
			kits.plank.rod(t * Vector3(0, 0.7, 0), t * Vector3(0.75, 2.2, 0), 0.03 * s, Color("fff4de"), 5)
			for side: int in [-1, 1]:
				var last: Array = []
				for j in 6:
					var f := j / 5.0
					var on := Vector3(0.25 + 0.55 * f, 1.2 + 1.1 * f, 0)
					var edge := on + Vector3(-0.55, 0.2, 0) * side * 0.42 * sin(PI * (0.18 + 0.8 * f))
					if j:
						for flip in 2:
							var q: Array[Vector3] = [t * last[0], t * on, t * edge, t * last[1]]
							if flip:
								q.reverse()
							kits.cloth.quad(q[0], q[1], q[2], q[3], Color("fff8ea").darkened(0.08 * ((side + 1) / 2)))
					last = [on, edge]
		"glasstree":
			var t := Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s), at)
			var lead := Color("a08c7c")
			dressed.tube([t * Vector3(0, -0.05, 0), t * Vector3(0.05, 0.9, 0), t * Vector3(-0.04, 1.8, 0), t * Vector3(0, 2.9, 0)], [0.2 * s, 0.13 * s, 0.1 * s, 0.04 * s], lead, 8)
			var tone := int(absf(p.at.x * 1.9 + p.at.y * 1.3)) if not p.has("shade") else int(p.shade)
			for k in 34:
				var f := (k + 0.5) / 34.0
				var a := k * 2.4
				var high := 1.45 + 2.3 * f
				var out := Vector3(cos(a), 0, sin(a))
				var on := out * (1.18 * sin(PI * (0.14 + 0.8 * f))) + Vector3(0, high, 0)
				if k % 4 == 0:
					dressed.rod(t * Vector3(0, high - 0.55, 0), t * on, 0.035 * s, lead, 5)
				var along := Vector3(-out.z, 0, out.x) * 0.3
				var up := (Vector3(0, 0.42, 0) - out * 0.16)
				var q: Array[Vector3] = [t * (on + up), t * (on + along), t * (on - up), t * (on - along)]
				var paint := glass(tone + [0, 0, 1, 0, 4][k % 5]).lightened(0.12 * (k % 3))
				kits.steam.quad(q[0], q[1], q[2], q[3], paint)
				kits.steam.quad(q[3], q[2], q[1], q[0], paint.darkened(0.08))
		"crystal", "ruby":
			for k in 6:
				var out := Vector3(cos(k * 1.257 + p.turn), 0, sin(k * 1.257 + p.turn)) * (0.0 if k == 0 else 1.0) * s
				var tall := (1.9 if k == 0 else rng.randf_range(0.7, 1.35)) * s
				var r := (0.24 if k == 0 else 0.16) * s
				var tip := at + out * 0.62 + Vector3(0, tall, 0)
				var foot := at + out * 0.22 - Vector3(0, 0.1, 0)
				kits.gem.tube([foot, foot.lerp(tip, 0.72), tip], [r, r * 1.15, 0.0], (Color("d8344a") if p.kind == "ruby" else Color("a4dcf2")).lightened([0.0, 0.3, 0.15][k % 3]), 5)
		"iceheron":
			dressed.lathe(at, [Vector2(0.5, -0.05), Vector2(0.44, 0.3), Vector2(0.0, 0.32)].map(func(q: Vector2) -> Vector2: return q * s), Color("f4f9ff"), 8)
			heron(kits.cloth, kits.cloth, Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s * 1.35), at + Vector3(0, 0.28 * s, 0)), Color("b4e4f6"))
		"kettle":
			for k in 3:
				var out := Vector3(cos(TAU * k / 3 + 0.5), 0, sin(TAU * k / 3 + 0.5)) * 0.42 * s
				kits.plank.rod(at + out, at + out * 0.75 + Vector3(0, 0.42, 0) * s, 0.045 * s, Color("4a525c"), 5)
			_flames(kits, at, 0.3 * s)
			_kettle(kits, Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s * 0.3), at + Vector3(0, 0.4, 0) * s), Color(p.get("paint", "d69a68")))
		"fire":
			for k in 8:
				_put(places, "Rock_Medium_2", at + Vector3(cos(TAU * k / 8), -0.06, sin(TAU * k / 8)) * 0.5 * s, 0.13 * s, k)
			for k in 4:
				var out := Vector3(cos(PI / 2 * k + 0.4), 0, sin(PI / 2 * k + 0.4)) * 0.36 * s
				kits.plank.rod(at + out + Vector3(0, 0.05, 0), at + Vector3(0, 0.42, 0) * s - out * 0.2, 0.06 * s, WOOD.darkened(0.3))
			_flames(kits, at + Vector3(0, 0.1, 0), 0.5 * s)
		"sled":
			var t := Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s), at)
			for x: int in [-1, 1]:
				kits.plank.tube([t * Vector3(x * 0.28, 0.04, -0.6), t * Vector3(x * 0.28, 0.04, 0.45), t * Vector3(x * 0.28, 0.14, 0.7), t * Vector3(x * 0.28, 0.36, 0.78)], [0.04, 0.04, 0.04, 0.03].map(func(r: float) -> float: return r * s), Color("c8463c"), 6)
				for z: float in [-0.4, 0.3]:
					kits.plank.rod(t * Vector3(x * 0.28, 0.04, z), t * Vector3(x * 0.26, 0.3, z), 0.03 * s, WOOD.darkened(0.2), 5)
			for k in 4:
				kits.plank.box(t * Vector3((k - 1.5) * 0.16, 0.28, -0.05), Vector3(0.14, 0.05, 1.15) * s, WOOD.lightened(0.1 * (k % 2)), -p.turn)
		"seal":
			var t := Transform3D(Basis(Vector3.UP, p.turn).scaled(Vector3.ONE * s), at)
			var grey := Color("93a4b4")
			var fat := func(path: Array, radii: Array, c: Color) -> void:
				kits.cloth.tube(path.map(func(q: Vector3) -> Vector3: return t * q), radii.map(func(r: float) -> float: return r * s), c, 9)
			fat.call([Vector3(0, 0.1, -0.85), Vector3(0, 0.16, -0.5), Vector3(0, 0.26, 0.0), Vector3(0, 0.34, 0.35), Vector3(0, 0.55, 0.5), Vector3(0, 0.66, 0.62), Vector3(0, 0.64, 0.82)], [0.04, 0.16, 0.28, 0.25, 0.18, 0.17, 0.05], grey)
			for x: int in [-1, 1]:
				fat.call([Vector3(x * 0.2, 0.18, 0.25), Vector3(x * 0.42, 0.06, 0.2), Vector3(x * 0.56, 0.04, 0.05)], [0.08, 0.06, 0.02], grey.darkened(0.15))
				fat.call([Vector3(x * 0.04, 0.12, -0.8), Vector3(x * 0.24, 0.08, -1.05)], [0.06, 0.02], grey.darkened(0.15))
				_lump(dressed, t * Vector3(x * 0.09, 0.74, 0.74), 0.03 * s, Color("20262e"))
			_lump(dressed, t * Vector3(0, 0.67, 0.85), 0.035 * s, Color("20262e"))
		"bell":
			var t := Transform3D(Basis(Vector3.UP, p.turn), at)
			for x: int in [-1, 1]:
				kits.plank.rod(t * Vector3(x * 0.45, -0.05, 0), t * Vector3(x * 0.45, 1.95, 0), 0.08, WOOD.darkened(0.3))
				kits.plank.rod(t * Vector3(x * 0.45, 0.3, 0), t * Vector3(x * 0.45, 0.0, 0.35), 0.05, WOOD.darkened(0.3))
			kits.plank.box(t * Vector3(0, 1.85, 0), Vector3(1.25, 0.14, 0.18), WOOD.darkened(0.15), -p.turn)
			dressed.lathe(t * Vector3(0, 1.22, 0), [Vector2(0.0, 0.12), Vector2(0.27, 0.0), Vector2(0.29, 0.05), Vector2(0.2, 0.22), Vector2(0.16, 0.45), Vector2(0.06, 0.55), Vector2(0.04, 0.64)], BRASS, 12)
			dressed.rod(t * Vector3(0, 1.3, 0), t * Vector3(0, 1.08, 0), 0.04, Color("59626c"), 6)
		"tally":
			var t := Transform3D(Basis(Vector3.UP, p.turn) * Basis(Vector3.RIGHT, -0.12), at)
			for x: int in [-1, 1]:
				kits.plank.rod(t * Vector3(x * 0.58, -0.05, -0.06), t * Vector3(x * 0.58, 1.75, -0.06), 0.06, WOOD.darkened(0.35))
			kits.plank.quad(t * Vector3(-0.7, 1.7, 0.02), t * Vector3(0.7, 1.7, 0.02), t * Vector3(0.7, 0.7, 0.02), t * Vector3(-0.7, 0.7, 0.02), WOOD.darkened(0.45))
			kits.plank.quad(t * Vector3(0.7, 1.7, -0.04), t * Vector3(-0.7, 1.7, -0.04), t * Vector3(-0.7, 0.7, -0.04), t * Vector3(0.7, 0.7, -0.04), WOOD.darkened(0.45))
			for edge: Array in [[-0.72, 1.7, 0.72, 1.7], [-0.72, 0.7, 0.72, 0.7], [-0.72, 0.7, -0.72, 1.7], [0.72, 0.7, 0.72, 1.7]]:
				kits.plank.rod(t * Vector3(edge[0], edge[1], 0), t * Vector3(edge[2], edge[3], 0), 0.05, WOOD, 5)
			for row in 2:
				for bunch in 2:
					var mid := Vector3(-0.32 + bunch * 0.64, 1.42 - row * 0.44, 0.045)
					for k in 4 if row + bunch < 2 else 2:
						kits.cloth.rod(t * (mid + Vector3((k - 1.5) * 0.1, -0.13, 0)), t * (mid + Vector3((k - 1.5) * 0.1 + 0.01, 0.13, 0)), 0.018, Color("fff8ea"), 4)
					if row + bunch < 2:
						kits.cloth.rod(t * (mid + Vector3(-0.24, -0.09, 0.01)), t * (mid + Vector3(0.24, 0.1, 0.01)), 0.018, Color("fff8ea"), 4)
		"bench":
			_put(places, "Bench", at, 0.62, p.turn)


## A round tower with a slate roof.
static func glass(k: int) -> Color:
	return GLASS[posmod(k, GLASS.size())]


func _tower(kits: Dictionary, at: Vector3, r: float, tall: float) -> void:
	kits.dressed.lathe(at, [Vector2(r * 1.25, -0.05), Vector2(r * 1.25, 0.25), Vector2(r * 1.05, 0.4)], STONE.darkened(0.1), 16)
	kits.brick.lathe(at, [Vector2(r, 0.3), Vector2(r * 0.86, tall)], BRICK, 16)
	kits.dressed.lathe(at, [Vector2(r * 0.86, tall * 0.55), Vector2(r * 0.98, tall * 0.57), Vector2(r * 0.98, tall * 0.6), Vector2(r * 0.86, tall * 0.62)], STONE, 16)
	kits.dressed.lathe(at, [Vector2(r * 0.86, tall - 0.15), Vector2(r * 1.05, tall + 0.05), Vector2(r * 1.05, tall + 0.22), Vector2(r * 0.8, tall + 0.22)], STONE.lightened(0.08), 16)
	kits.slate.lathe(at, [Vector2(r * 1.2, tall + 0.12), Vector2(r * 0.72, tall + 1.0), Vector2(r * 0.34, tall + 2.0), Vector2(0.03, tall + 3.1)], SLATE, 16)
	for k in 3:
		var y := 1.1 + k * (tall - 1.6) / 3
		var out := lerpf(r, r * 0.86, y / tall) - 0.02
		kits.dressed.box(at + Vector3(0, y - 0.1, out), Vector3(0.44, 0.98, 0.1), STONE)
		kits.dressed.box(at + Vector3(0, y, out + 0.035), Vector3(0.24, 0.72, 0.08), Color("20262e"))


func _lump(kit: MeshKit, at: Vector3, r: float, c: Color, sides := 10) -> void:
	var rows := sides / 2
	kit.lathe(at, range(rows + 1).map(func(k: int) -> Vector2: return Vector2(sin(PI * k / rows), -cos(PI * k / rows)) * r), c, sides)


## Puffs that rise and grow.
## Balls of steam that rise from "at", see the sway shader.
func steam(kit: MeshKit, at: Vector3, r: float) -> void:
	const N := 10
	const ROWS := 6
	for k in 5:
		var data := Vector2(k / 5.0 + fposmod(at.x, 1.0) * 0.2, r * 4.6)
		var size: float = r * [0.62, 0.5, 0.68, 0.46, 0.56][k]
		for row in ROWS:
			for j in N:
				for c: Array in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
					var a: float = PI * (row + c[0]) / ROWS
					var b: float = TAU * (j + c[1]) / N
					var out := Vector3(sin(a) * cos(b), -cos(a), sin(a) * sin(b))
					kit.point(at + out * size, out, Color(1, 1, 1, size), data)


func _flames(kits: Dictionary, at: Vector3, s: float) -> void:
	for k in 5:
		var foot := at + Vector3(cos(k * 1.257), 0, sin(k * 1.257)) * 0.45 * s * mini(k, 1)
		var tall := (1.7 if k == 0 else 1.05) * s
		kits.flame.lathe(foot, [Vector2(0.0, 0.0), Vector2(0.34 * s, tall * 0.25), Vector2(0.2 * s, tall * 0.6), Vector2(0.0, tall)], Color.WHITE if k % 2 else Color("ffb070"), 7)


## A round kettle with a spout, about two metres wide at size 1.
func _kettle(kits: Dictionary, t: Transform3D, paint: Color) -> void:
	var kit: MeshKit = kits.cloth
	var s := t.basis.y.length()
	var scaled := func(outline: Array) -> Array: return outline.map(func(q: Vector2) -> Vector2: return q * s)
	kit.lathe(t.origin, scaled.call([Vector2(0.0, -0.02), Vector2(0.7, 0.0), Vector2(1.02, 0.35), Vector2(1.05, 0.7), Vector2(0.8, 1.15), Vector2(0.52, 1.3)]), paint, 18)
	kit.lathe(t.origin, scaled.call([Vector2(1.06, 0.62), Vector2(1.09, 0.7), Vector2(1.03, 0.8)]), paint.darkened(0.25), 18)
	kit.lathe(t.origin, scaled.call([Vector2(0.6, 1.26), Vector2(0.58, 1.34), Vector2(0.3, 1.48), Vector2(0.0, 1.52)]), paint.lightened(0.2), 16)
	_lump(kits.dressed, t * Vector3(0, 1.62, 0), 0.13 * s, Color("33404e"))
	kit.tube([t * Vector3(0.85, 0.5, 0), t * Vector3(1.3, 0.75, 0), t * Vector3(1.5, 1.15, 0), t * Vector3(1.75, 1.35, 0)], [0.24 * s, 0.18 * s, 0.13 * s, 0.14 * s], paint.darkened(0.08), 9)
	kits.dressed.torus(t * Vector3(0, 1.15, 0), t.basis.x * 0.72, t.basis.y * 1.0, 0.07 * s, Color("33404e"), 14, 6, 0.5)
	steam(kits.puff, t * Vector3(1.85, 1.5, 0), 0.5 * s)


## A great fir in tiers, with snow on every one.
func _fir(kits: Dictionary, at: Vector3, tall: float, r: float) -> void:
	kits.plank.lathe(at, [Vector2(r * 0.3, -0.05), Vector2(r * 0.2, tall * 0.2)], WOOD.darkened(0.3), 9)
	for k in 5:
		var wide := r * (1.0 - k * 0.185)
		var foot := at + Vector3(0, tall * (0.12 + k * 0.165), 0)
		var up := tall * 0.27
		var green := Color("5aa58a").lightened(0.05 * k)
		var n := 13
		for j in n:
			var a := TAU * j / n + k * 0.4
			var b := TAU * (j + 1) / n + k * 0.4
			var mid := (a + b) / 2
			var low := foot + Vector3(cos(mid) * wide * 1.1, -tall * 0.03, sin(mid) * wide * 1.1)
			var from := foot + Vector3(cos(b), 0, sin(b)) * wide * 0.9
			var to := foot + Vector3(cos(a), 0, sin(a)) * wide * 0.9
			var top := foot + Vector3(0, up, 0)
			kits.cloth.tri(from, top, low, green)
			kits.cloth.tri(low, top, to, green.darkened(0.12))
			kits.cloth.tri(low, foot, from, green.darkened(0.5))
			kits.cloth.tri(to, foot, low, green.darkened(0.5))
			var out := Vector3(cos(mid), 1.0, sin(mid)) * 0.035
			var drip := 0.62 if j % 2 else 0.45
			kits.cloth.tri(top.lerp(from, 0.42) + out, top + out, top.lerp(low, drip) + out, Color("f4f9ff"))
			kits.cloth.tri(top.lerp(low, drip) + out, top + out, top.lerp(to, 0.42) + out, Color("e4eef8"))


## A tower with teeth in place of a roof.
func _keep(kits: Dictionary, at: Vector3, r: float, tall: float) -> void:
	kits.dressed.lathe(at, [Vector2(r * 1.25, -0.05), Vector2(r * 1.25, 0.25), Vector2(r * 1.05, 0.4)], STONE.darkened(0.1), 14)
	kits.brick.lathe(at, [Vector2(r, 0.3), Vector2(r * 0.88, tall)], BRICK, 14)
	kits.dressed.lathe(at, [Vector2(r * 0.88, tall - 0.2), Vector2(r * 1.15, tall + 0.05), Vector2(r * 1.15, tall + 0.25), Vector2(0.0, tall + 0.25)], STONE.lightened(0.05), 14)
	for k in 8:
		var a := TAU * k / 8
		kits.dressed.box(at + Vector3(cos(a) * r * 1.02, tall + 0.2, sin(a) * r * 1.02), Vector3(0.24, 0.45, r * 0.48), STONE.lightened(0.05), a)
	kits.dressed.box(at + Vector3(0, 0.25, r - 0.06), Vector3(0.85, 1.3, 0.2), STONE.lightened(0.05), 0.0, 0.85)
	kits.plank.box(at + Vector3(0, 0.25, r), Vector3(0.6, 1.1, 0.18), WOOD.darkened(0.2), 0.0, 0.85)
	kits.light.box(at + Vector3(0, tall * 0.62, r * 0.9), Vector3(0.24, 0.7, 0.16), Color.WHITE)


## A wading bird of about man's height that looks along the z of "t".
func heron(kit: MeshKit, legs: MeshKit, t: Transform3D, white: Color, body := true, head := true) -> void:
	var s := t.basis.y.length()
	var tube := func(on: MeshKit, path: Array, radii: Array, c: Color) -> void:
		on.tube(path.map(func(p: Vector3) -> Vector3: return t * p), radii.map(func(r: float) -> float: return r * s), c, 8)
	var stony := kit == legs and body  # the live heron is never of stone
	var dark := white.darkened(0.2) if stony else Color("4d5f74")
	var gold := white.darkened(0.1) if stony else Color("f0a23c")
	for x: int in [-1, 1] if body else []:
		tube.call(legs, [Vector3(x * 0.07, 0, 0.02), Vector3(x * 0.07, 0.3, 0.0), Vector3(x * 0.06, 0.64, 0.0)], [0.028, 0.022, 0.035] if stony else [0.018, 0.016, 0.025], gold)
		tube.call(kit, [Vector3(x * 0.12, 0.74, 0.16), Vector3(x * 0.15, 0.7, -0.08), Vector3(x * 0.07, 0.6, -0.5)], [0.05, 0.1, 0.01], dark)
	if body:
		tube.call(kit, [Vector3(0, 0.6, -0.46), Vector3(0, 0.66, -0.24), Vector3(0, 0.72, 0.02), Vector3(0, 0.82, 0.2), Vector3(0, 0.9, 0.26)], [0.02, 0.13, 0.17, 0.11, 0.06], white)
	if not head:
		return
	tube.call(kit, [Vector3(0, 0.86, 0.24), Vector3(0, 1.0, 0.31), Vector3(0, 1.13, 0.24), Vector3(0, 1.27, 0.24), Vector3(0, 1.35, 0.32), Vector3(0, 1.35, 0.42)], [0.07, 0.055, 0.045, 0.05, 0.065, 0.03], white)
	tube.call(legs, [Vector3(0, 1.35, 0.38), Vector3(0, 1.33, 0.52), Vector3(0, 1.28, 0.74)], [0.04, 0.026, 0.004], gold)
	tube.call(kit, [Vector3(0, 1.4, 0.34), Vector3(0, 1.42, 0.2), Vector3(0, 1.36, 0.02)], [0.03, 0.028, 0.004], dark)


## A heron whose neck moves.
func live_heron(kits: Dictionary, t: Transform3D) -> void:
	var white := Color("e9eef0")
	heron(kits.cloth, kits.dressed, t, white, true, false)
	apart(Transform3D(t.basis.orthonormalized(), t * Vector3(0, 0.86, 0.24)), {"kind": "fish", "shade": false, "phase": fposmod(t.origin.x * 0.37 + t.origin.z * 0.61, 1.0)},
		func(own: Dictionary, _places: Dictionary) -> void:
			# Beak and feathers share one material here, which saves a mesh.
			heron(own.cloth, own.cloth, t, white, false))


## A barrel with its foot at the origin of "t", standing along the y of it.
func cask(kits: Dictionary, t: Transform3D, r: float, tall: float) -> void:
	var kit: MeshKit = kits.plank
	var rings := [[0.0, 0.82], [0.25, 0.97], [0.5, 1.02], [0.75, 0.97], [1.0, 0.82]]
	var staves := 20 if MeshKit.fine and r > 0.4 else 12
	for k in staves:
		var a := Vector3(cos(TAU * k / staves), 0, sin(TAU * k / staves)) * r
		var b := Vector3(cos(TAU * (k + 1) / staves), 0, sin(TAU * (k + 1) / staves)) * r
		for j in 4:
			var low := Vector3(0, rings[j][0] * tall, 0)
			var high := Vector3(0, rings[j + 1][0] * tall, 0)
			kit.quad(t * (a * rings[j][1] + low), t * (b * rings[j][1] + low), t * (b * rings[j + 1][1] + high), t * (a * rings[j + 1][1] + high), WOOD.lightened(0.1 * (k % 2)))
		for end: float in [0.03, 0.97]:
			var mid := t * Vector3(0, end * tall, 0)
			var on: Array[Vector3] = [mid + t.basis * a * 0.82, mid + t.basis * b * 0.82]
			if end < 0.5:
				on.reverse()
			kit.tri(mid, on[0], on[1], WOOD.lightened(0.05 + 0.12 * (k % 2)))
		for hoop: Array in [[0.13, 0.955], [0.87, 0.955], [0.38, 1.03], [0.62, 1.03]]:
			var low := Vector3(0, (hoop[0] - 0.035) * tall, 0)
			var high := Vector3(0, (hoop[0] + 0.035) * tall, 0)
			kits.dressed.quad(t * (a * hoop[1] + low), t * (b * hoop[1] + low), t * (b * hoop[1] + high), t * (a * hoop[1] + high), Color("59626c"))


## Wax that has run down, and a flame.
func _candle(kits: Dictionary, foot: Vector3, r: float, tall: float, wax: Color) -> void:
	kits.cloth.lathe(foot, [Vector2(r * 1.5, -0.03), Vector2(r * 1.35, r * 0.4), Vector2(r, r * 0.8), Vector2(r * 0.96, tall), Vector2(r * 0.6, tall - r * 0.12), Vector2(0.0, tall - r * 0.2)], wax, 10 if tall < 3 else 18)
	for k in 5:
		var out := Vector3(cos(k * 1.35), 0, sin(k * 1.35)) * r * 0.95
		var low: float = tall * [0.45, 0.72, 0.58, 0.8, 0.35][k]
		kits.cloth.rod(foot + out + Vector3(0, low, 0), foot + out + Vector3(0, tall, 0), r * 0.2, wax.lightened(0.3), 6 if tall < 3 else 9)
	kits.dressed.rod(foot + Vector3(0, tall - r * 0.2, 0), foot + Vector3(0, tall + r * 0.35, 0), r * 0.07 + 0.01, Color("3a3238"), 5)
	kits.flame.lathe(foot + Vector3(0, tall + r * 0.2, 0), [Vector2(0.0, 0.0), Vector2(r * 0.42, r * 0.5), Vector2(r * 0.36, r * 0.95), Vector2(0.0, r * 2.0)], Color.WHITE, 8)


## A cottage, sometimes with a storey more.
func _house(places: Dictionary, at: Vector3, k: float, rng: RandomNumberGenerator) -> void:
	var floors := 2 if rng.randf() < 0.45 else 1
	_cottage(places, at, k, floors)
	_put(places, "Bush_Common", at + Vector3(-2.5 * k, -0.05, 1.6 * k), 0.4, rng.randf() * TAU)


func _cottage(places: Dictionary, at: Vector3, k: float, floors := 1) -> void:
	var walls := [["Wall_UnevenBrick_Door_Round", 1, 0], ["Wall_UnevenBrick_Window_Wide_Round", -1, 0], ["Wall_UnevenBrick_Straight", 1, 1],
			["Wall_UnevenBrick_Window_Wide_Round", -1, 1], ["Wall_UnevenBrick_Straight", 1, 2], ["Wall_UnevenBrick_Straight", -1, 2],
			["Wall_UnevenBrick_Window_Wide_Round", 1, 3], ["Wall_UnevenBrick_Straight", -1, 3]]
	for level in floors:
		for w: Array in walls:
			var id: String = w[0] if level == 0 else String(w[0]).replace("Door_Round", "Window_Wide_Round")
			_wall(places, id, at + Vector3(0, 3.0 * level * k, 0), k, w[1], w[2] * PI / 2)
	at.y += 3.0 * k * (floors - 1)
	_put(places, "Roof_RoundTiles_4x4", at + Vector3(0, 3.0, 0) * k, k)
	_put(places, "Roof_Front_Brick4", at + Vector3(0, 3.0, 2) * k, k)
	_put(places, "Prop_Chimney", at + Vector3(1.2, 4.0, -0.8) * k, k)


func _wall(places: Dictionary, id: String, at: Vector3, k: float, along: float, turn: float) -> void:
	var spot := at + (Basis(Vector3.UP, turn) * Vector3(along, 0, 2)) * k
	_put(places, id, spot, k, turn)
	if "Window" in id:
		_put(places, "Window_Wide_Round1", spot, k, turn)
	if "Door" in id:
		_put(places, "Door_1_Round", spot + Vector3(-0.514, 0, 0) * k, k, turn)
		_put(places, "DoorFrame_Round_Brick", spot, k, turn)


func _standing_stone(kit: MeshKit, at: Vector3, tall: float, turn: float, rng: RandomNumberGenerator) -> void:
	var wide := rng.randf_range(0.42, 0.6)
	var grey := STONE.darkened(rng.randf_range(0.1, 0.25))
	kit.box(at + Vector3(0, -0.1, 0), Vector3(wide, tall * 0.7, wide * 0.55), grey, turn)
	kit.box(at + Vector3(0.03, tall * 0.7 - 0.12, 0), Vector3(wide * 0.86, tall * 0.3, wide * 0.46), grey.lightened(0.06), turn + 0.09)


## The one thing on an island that is seen from the last.
func _mark(kits: Dictionary, places: Dictionary, at: Vector3, kind: String, rng: RandomNumberGenerator, clay := false) -> void:
	var stone: MeshKit = kits.dressed
	match kind:
		"tower":
			if clay:
				Town.new(kits, 5).tower(at, 1.15, 6.6)
			else:
				_tower(kits, at, 1.15, 7.2)
		"lighthouse":
			stone.lathe(at, [Vector2(1.5, -0.05), Vector2(1.5, 0.35), Vector2(1.25, 0.5)], STONE.darkened(0.1), 16)
			for k in 5:
				var kit: MeshKit = stone if k % 2 else kits.brick
				kit.lathe(at, [Vector2(1.2 - k * 0.1, 0.45 + k * 1.25), Vector2(1.1 - k * 0.1, 1.7 + k * 1.25)], STONE.lightened(0.2) if k % 2 else Color("d9694a"), 16)
			stone.lathe(at, [Vector2(0.7, 6.6), Vector2(1.05, 6.75), Vector2(1.05, 6.95), Vector2(0.5, 6.95)], STONE, 16)
			kits.light.lathe(at, [Vector2(0.48, 6.95), Vector2(0.48, 7.8)], Color.WHITE, 12)
			kits.slate.lathe(at, [Vector2(0.72, 7.75), Vector2(0.4, 8.3), Vector2(0.05, 8.9)], SLATE, 12)
		"windmill":
			stone.lathe(at, [Vector2(1.5, -0.05), Vector2(1.45, 0.4)], STONE.darkened(0.1), 12)
			kits.brick.lathe(at, [Vector2(1.35, 0.35), Vector2(0.95, 4.6)], BRICK, 12)
			stone.lathe(at, [Vector2(0.95, 4.5), Vector2(1.12, 4.62), Vector2(1.12, 4.8), Vector2(0.9, 4.8)], STONE, 12)
			kits.slate.lathe(at, [Vector2(1.15, 4.75), Vector2(0.75, 5.5), Vector2(0.05, 6.2)], SLATE, 12)
			var hub := at + Vector3(0, 4.7, 1.35)
			apart(Transform3D(Basis.IDENTITY, hub), {"kind": "turn", "axis": Vector3.BACK, "speed": -0.55}, func(own: Dictionary, _places: Dictionary) -> void:
				own.plank.rod(hub - Vector3(0, 0, 0.7), hub + Vector3(0, 0, 0.12), 0.13, WOOD.darkened(0.3), 8)
				for k in 4:
					var out := Vector3.RIGHT.rotated(Vector3.BACK, PI / 2 * k + 0.4)
					var side := out.rotated(Vector3.BACK, PI / 2)
					own.plank.rod(hub, hub + out * 3.0, 0.055, WOOD.darkened(0.3), 6)
					var a := hub + out * 0.7
					var b := hub + out * 2.95
					for face: Array in [[a, b, b + side * 0.62, a + side * 0.62], [a + side * 0.62, b + side * 0.62, b, a]]:
						own.plank.quad(face[0], face[1], face[2], face[3], Color("fff4de"))
			)
		"well":
			stone.lathe(at, [Vector2(0.95, -0.05), Vector2(0.9, 0.75), Vector2(0.98, 0.78), Vector2(0.98, 0.92), Vector2(0.68, 0.92), Vector2(0.66, 0.4)], STONE, 14)
			for x: int in [-1, 1]:
				kits.plank.rod(at + Vector3(x * 0.8, 0.8, 0), at + Vector3(x * 0.8, 2.3, 0), 0.07, WOOD.darkened(0.2), 6)
			kits.plank.rod(at + Vector3(-0.8, 1.9, 0), at + Vector3(0.8, 1.9, 0), 0.08, WOOD, 6)
			kits.slate.lathe(at, [Vector2(1.35, 2.2), Vector2(0.75, 2.75), Vector2(0.04, 3.3)], SLATE, 4, false, PI / 4)
			_put(places, "Bucket_Wooden_1", at + Vector3(1.25, 0, 0.6), 0.8)
		"circle":
			for k in 7:
				var spot := at + Vector3(cos(TAU * k / 7), 0, sin(TAU * k / 7) * 0.92) * 1.65
				_standing_stone(stone, spot, rng.randf_range(1.5, 2.6), -TAU * k / 7 + PI / 2, rng)
			stone.lathe(at, [Vector2(0.6, -0.05), Vector2(0.55, 0.3), Vector2(0.0, 0.36)], STONE, 9)
		"pavilion":
			stone.lathe(at, [Vector2(1.9, -0.05), Vector2(1.9, 0.16), Vector2(1.65, 0.16), Vector2(1.65, 0.32), Vector2(0, 0.32)], STONE.darkened(0.05), 8, false, PI / 8)
			for k in 8:
				var foot := at + Vector3(cos(TAU * k / 8 + PI / 8), 0, sin(TAU * k / 8 + PI / 8)) * 1.4
				stone.lathe(foot, [Vector2(0.17, 0.3), Vector2(0.11, 0.42), Vector2(0.1, 2.5), Vector2(0.18, 2.65)], STONE.lightened(0.1), 8)
			stone.lathe(at, [Vector2(1.2, 2.62), Vector2(1.72, 2.65), Vector2(1.72, 2.85)], STONE, 8, false, PI / 8)
			kits.slate.lathe(at, [Vector2(1.85, 2.8), Vector2(1.1, 3.5), Vector2(0.4, 3.95), Vector2(0.04, 4.7)], SLATE, 8, false, PI / 8)
		"gate":
			for x: int in [-1, 1]:
				kits.brick.box(at + Vector3(x * 1.25, -0.05, 0), Vector3(0.95, 4.0, 0.95), BRICK)
				stone.box(at + Vector3(x * 1.25, 3.95, 0), Vector3(1.15, 0.22, 1.15), STONE.lightened(0.05))
				kits.slate.lathe(at + Vector3(x * 1.25, 4.15, 0), [Vector2(0.78, 0), Vector2(0.04, 1.1)], SLATE, 4, false, PI / 4)
			for k in 7:
				var a := PI * k / 6
				stone.box(at + Vector3(cos(a) * 0.85, 1.9 + sin(a) * 0.95, 0), Vector3(0.44, 0.44, 0.8), STONE.lightened(0.08 * (k % 2)))
			kits.brick.box(at + Vector3(0, 3.0, 0), Vector3(1.7, 0.55, 0.7), BRICK)
		"heron":
			stone.lathe(at, [Vector2(1.2, -0.05), Vector2(1.2, 0.3), Vector2(1.0, 0.36), Vector2(0.92, 0.95), Vector2(1.06, 1.05), Vector2(1.06, 1.2), Vector2(0.0, 1.2)], STONE.darkened(0.04), 8, MeshKit.fine, PI / 8)
			var facing := 1.0 if at.x < Atlas.SPOTS[atlas.island_at(Vector2(at.x, at.z))].at.x else -1.0
			heron(stone, stone, Transform3D(Basis(Vector3.UP, facing * 0.9).scaled(Vector3.ONE * 3.3), at + Vector3(0, 1.15, 0)), STONE.lightened(0.2))
		"scales":
			kits.plank.lathe(at, [Vector2(0.8, -0.05), Vector2(0.75, 0.25), Vector2(0.3, 0.45), Vector2(0.22, 4.3), Vector2(0.0, 4.6)], WOOD.darkened(0.25), 9)
			for k in 4:
				var out := Vector3(cos(PI / 2 * k + 0.6), 0, sin(PI / 2 * k + 0.6))
				kits.plank.rod(at + out * 1.1, at + Vector3(0, 1.5, 0), 0.09, WOOD.darkened(0.35))
			var high := at + Vector3(0, 4.15, 0.28)
			var arm := Vector3(2.2, -0.75, 0)
			kits.plank.rod(high - arm, high + arm, 0.13, WOOD, 8)
			stone.rod(high - Vector3(0, 0, 0.35), high + Vector3(0, 0, 0.2), 0.2, BRASS, 10)
			for side: int in [-1, 1]:
				var pin := high + arm * side
				var pan := pin - Vector3(0, 1.9, 0)
				for k in 3:
					var out := Vector3(cos(TAU * k / 3), 0, sin(TAU * k / 3)) * 0.8
					stone.rod(pin, pan + out + Vector3(0, 0.2, 0), 0.025, Color("59626c"), 4)
				stone.lathe(pan, [Vector2(0.0, -0.04), Vector2(0.55, 0.0), Vector2(0.86, 0.22), Vector2(0.8, 0.24), Vector2(0.5, 0.07), Vector2(0.0, 0.05)], BRASS, 14)
				if side > 0:
					_put(places, "Rock_Medium_1", pan + Vector3(0, 0.02, 0), 0.42, 0.8)
				else:
					for k in 3:
						_put(places, "Rock_Medium_2", pan + Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * 0.3 + Vector3(0, 0.04, 0), 0.16, k)
		"beacon":
			_keep(kits, at, 1.2, 4.6)
			stone.lathe(at + Vector3(0, 4.75, 0), [Vector2(0.2, 0.0), Vector2(0.16, 0.5), Vector2(0.75, 0.95), Vector2(0.8, 1.15), Vector2(0.65, 1.12), Vector2(0.0, 0.95)], Color("4a525c"), 9)
			for k in 5:
				var foot := at + Vector3(cos(k * 1.5) * 0.3 * mini(k, 1), 5.7, sin(k * 1.5) * 0.3 * mini(k, 1))
				var tall := 1.7 if k == 0 else 0.95
				kits.flame.lathe(foot, [Vector2(0.0, 0.0), Vector2(0.32, tall * 0.25), Vector2(0.2, tall * 0.6), Vector2(0.0, tall)], Color.WHITE if k % 2 else Color("ffb070"), 7)
		"oldtree":
			var bark := WOOD.darkened(0.08)
			kits.plank.lathe(at, [Vector2(1.9, -0.1), Vector2(1.45, 0.35), Vector2(1.2, 1.1), Vector2(1.08, 2.3), Vector2(1.18, 3.3), Vector2(1.0, 3.5), Vector2(0.7, 3.2)], bark, 13)
			stone.lathe(at, [Vector2(0.75, 3.22), Vector2(0.0, 3.0)], Color("2a2420"), 13)
			for k in 7:
				var out := Vector3(cos(k * 0.9 + 0.3), 0, sin(k * 0.9 + 0.3))
				kits.plank.tube([at + out * 1.0 + Vector3(0, 0.7, 0), at + out * 1.7 + Vector3(0, 0.22, 0), at + out * 2.4 - Vector3(0, 0.12, 0)], [0.34, 0.24, 0.06], bark, 7)
			for k in 5:
				var out := Vector3(cos(k * 1.26 + 0.9), 0, sin(k * 1.26 + 0.9))
				var tip := at + out * 2.3 + Vector3(0, 4.9 + 0.5 * (k % 2), 0)
				kits.plank.tube([at + out * 0.85 + Vector3(0, 2.9, 0), at + out * 1.35 + Vector3(0, 3.9, 0), tip], [0.36, 0.22, 0.08], bark, 7)
				_put(places, "Bush_Common", tip - Vector3(0, 0.55, 0), 0.95 - 0.12 * (k % 2), k * 1.3)
			_put(places, "Bush_Common", at + Vector3(0, 4.4, -0.4), 1.05, 0.4)
			# A lit hollow at its foot.
			stone.box(at + Vector3(0, -0.05, 1.02), Vector3(0.95, 1.6, 0.5), Color("2a2420"), 0.0, 0.5)
			kits.light.box(at + Vector3(0, 0.1, 1.16), Vector3(0.6, 1.15, 0.28), Color.WHITE, 0.0, 0.45)
		"scowler":
			var facing := 1.0 if at.x < Atlas.SPOTS[atlas.island_at(Vector2(at.x, at.z))].at.x else -1.0
			var t := Transform3D(Basis(Vector3.UP, facing * 0.75), at)
			_fir(kits, at, 6.4, 1.7)
			for x: int in [-1, 1]:
				var eye := t * Vector3(x * 0.42, 2.72, 1.02)
				_lump(kits.cloth, eye, 0.3, Color("fff8ea"))
				_lump(stone, eye + t * Vector3(-x * 0.06, -0.03, 0.24) - at, 0.12, Color("20262e"))
				stone.rod(t * Vector3(x * 0.82, 3.16, 1.05), t * Vector3(x * 0.1, 2.86, 1.34), 0.11, Color("2c2420"), 6)
				kits.plank.tube([t * Vector3(x * 0.9, 1.75, 0.5), t * Vector3(x * 1.75, 2.0, 0.85), t * Vector3(x * 2.1, 2.7, 0.8)], [0.15, 0.12, 0.05], WOOD.darkened(0.3), 6)
				for k: int in [-1, 1]:
					kits.plank.rod(t * Vector3(x * 1.98, 2.4, 0.82), t * Vector3(x * (2.1 + k * 0.25), 2.75, 1.0), 0.045, WOOD.darkened(0.3), 5)
			stone.tube([t * Vector3(-0.5, 1.72, 1.42), t * Vector3(-0.2, 1.94, 1.5), t * Vector3(0.2, 1.94, 1.5), t * Vector3(0.5, 1.72, 1.42)], [0.05, 0.1, 0.1, 0.05], Color("2c2420"), 6)
			kits.cloth.tube([t * Vector3(0, 2.42, 1.15), t * Vector3(0, 2.3, 1.7)], [0.17, 0.05], Color("b9784a"), 7)
		"fir":
			_fir(kits, at, 7.2, 1.9)
			for k in 34:
				var f := k / 34.0
				var a := k * 2.4
				var r := lerpf(1.85, 0.3, f)
				var on := at + Vector3(cos(a) * r, lerpf(1.15, 6.4, f), sin(a) * r)
				if k % 2:
					_lump(kits.light, on, 0.13, Color.WHITE, 7)
				else:
					_lump(kits.cloth, on, 0.17, [Color("e0483c"), Color("4a86d8"), Color("f0b93a"), Color("b05ac0")][(k / 2) % 4], 8)
			var star := at + Vector3(0, 7.45, 0)
			for k in 5:
				var a := TAU * k / 5 + PI / 2
				var tip := star + Vector3(cos(a), sin(a), 0) * 0.62
				for side: int in [-1, 1]:
					var dent := star + Vector3(cos(a + side * PI / 5), sin(a + side * PI / 5), 0) * 0.26
					for z: int in [-1, 1]:
						var mid := star + Vector3(0, 0, z * 0.2)
						if side * z > 0:
							kits.light.tri(mid, dent, tip, Color("fff0b0"))
						else:
							kits.light.tri(mid, tip, dent, Color("fff0b0"))
		"kettle":
			for k in 11:
				_put(places, "Rock_Medium_1", at + Vector3(cos(TAU * k / 11) * 1.45, -0.1, sin(TAU * k / 11) * 1.45), 0.42, k * 1.7)
			_flames(kits, at + Vector3(0, 0.1, 0), 1.1)
			for k in 3:
				var out := Vector3(cos(TAU * k / 3 + 0.5), 0, sin(TAU * k / 3 + 0.5))
				kits.plank.rod(at + out * 1.35, at + out * 0.95 + Vector3(0, 1.4, 0), 0.13, Color("4a525c"), 7)
			_kettle(kits, Transform3D(Basis(Vector3.UP, 0.35).scaled(Vector3.ONE * 1.3), at + Vector3(0, 1.3, 0)), Color("d69a68"))
		"moon":
			stone.lathe(at, [Vector2(1.1, -0.05), Vector2(1.1, 0.25), Vector2(0.9, 0.32), Vector2(0.5, 0.9), Vector2(0.42, 1.5), Vector2(0.7, 1.75), Vector2(0.0, 1.8)], STONE.darkened(0.05), 8, MeshKit.fine, PI / 8)
			var t := Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.BACK, 0.35), at + Vector3(0, 3.5, 0))
			var spots: Array = []
			for k in 19:
				var a := lerpf(deg_to_rad(50), deg_to_rad(310), k / 18.0)
				var b := lerpf(deg_to_rad(89), deg_to_rad(271), k / 18.0)
				spots.append([Vector3(cos(a), sin(a), 0) * 1.7, Vector3(1.08 + cos(b) * 1.3, sin(b) * 1.3, 0)])
			var thick := Vector3(0, 0, 0.22)
			for k in 18:
				var a: Vector3 = spots[k][0]
				var b: Vector3 = spots[k + 1][0]
				var c: Vector3 = spots[k + 1][1]
				var d: Vector3 = spots[k][1]
				for q: Array in [[a + thick, b + thick, c + thick, d + thick], [d - thick, c - thick, b - thick, a - thick], [a - thick, b - thick, b + thick, a + thick], [d + thick, c + thick, c - thick, d - thick]]:
					kits.steam.quad(t * q[3], t * q[2], t * q[1], t * q[0], Color("ffe9a0"))
		"hourglass":
			var pale := Color("cfe8ee")
			var sand := Color("f0b85a")
			for y: float in [0.0, 5.7]:
				kits.plank.lathe(at + Vector3(0, y - 0.05, 0), [Vector2(1.45, 0), Vector2(1.45, 0.3), Vector2(1.25, 0.42), Vector2(0.0, 0.42)] if y == 0.0 else [Vector2(0.0, -0.12), Vector2(1.25, -0.12), Vector2(1.45, 0), Vector2(1.45, 0.3), Vector2(0.0, 0.36)], WOOD.darkened(0.15), 16)
			for k in 4:
				var foot := at + Vector3(cos(PI / 2 * k + PI / 4), 0, sin(PI / 2 * k + PI / 4)) * 1.24
				stone.rod(foot + Vector3(0, 0.2, 0), foot + Vector3(0, 5.75, 0), 0.09, BRASS, 8)
				_lump(stone, foot + Vector3(0, 3.0, 0), 0.17, BRASS.lightened(0.15), 8)
			kits.cloth.lathe(at, [Vector2(0.7, 0.35), Vector2(0.98, 0.7), Vector2(1.05, 1.15)], sand, 18)
			kits.cloth.lathe(at, [Vector2(1.05, 1.15), Vector2(1.0, 1.6), Vector2(0.72, 2.2), Vector2(0.28, 2.75), Vector2(0.13, 3.0)], pale, 18)
			kits.cloth.lathe(at, [Vector2(0.13, 3.0), Vector2(0.28, 3.25), Vector2(0.72, 3.8), Vector2(0.88, 4.1)], sand, 18)
			kits.cloth.lathe(at, [Vector2(0.88, 4.1), Vector2(1.03, 4.6), Vector2(1.0, 5.1), Vector2(0.7, 5.6)], pale, 18)
			stone.lathe(at, [Vector2(0.14, 2.9), Vector2(0.24, 2.93), Vector2(0.24, 3.07), Vector2(0.14, 3.1)], BRASS, 12)
			var glint := Vector3(-0.5, 0, 0.87)
			for y: float in [1.35, 4.3]:
				kits.steam.tube([at + glint * 0.97 + Vector3(0, y, 0), at + glint * 1.03 + Vector3(0, y + 0.3, 0), at + glint * 0.95 + Vector3(0, y + 0.7, 0)], [0.0, 0.07, 0.0], Color.WHITE, 6)
		"plume":
			stone.lathe(at, [Vector2(1.5, -0.05), Vector2(1.5, 0.25), Vector2(1.3, 0.32), Vector2(1.2, 0.8), Vector2(1.35, 0.9), Vector2(1.35, 1.05), Vector2(0.0, 1.1)], STONE.darkened(0.04), 8, MeshKit.fine, PI / 8)
			for k in 44:
				var f := k / 43.0
				var a := k * 2.4
				var out := Vector3(cos(a), 0, sin(a))
				var side := Vector3(-out.z, 0, out.x)
				var foot := at + out * 0.3 + Vector3(0, 1.0 + 3.4 * f, 0)
				var long := lerpf(1.55, 0.75, f)
				var path: Array = []
				for j in 6:
					var g := j / 5.0
					var curl := 2.6 * g * g
					path.append(foot + out * long * (g - 0.3 * g * g) + Vector3(0, long * (0.95 * g - 0.55 * g * g), 0) + side * 0.35 * long * sin(curl))
				kits.cloth.tube(path, [0.1, 0.13, 0.12, 0.1, 0.07, 0.0], glass([0, 1, 5, 1, 2, 6, 2, 4][int(f * 7.99)] if k % 3 else 1).lightened(0.12 * (k % 2)), 6)
			kits.cloth.tube([at + Vector3(0, 4.0, 0), at + Vector3(0.1, 5.0, 0), at + Vector3(-0.08, 5.8, 0), at + Vector3(0.12, 6.5, 0)], [0.24, 0.2, 0.12, 0.0], Color("eaa62e"), 8)
		"dividers":
			var hinge := at + Vector3(0, 5.6, 0)
			for x: int in [-1, 1]:
				var tip := at + Vector3(x * 1.45, 0.0, x * 0.25)
				var knee := hinge.lerp(tip, 0.55)
				stone.tube([hinge, knee, tip.lerp(knee, 0.42)], [0.19, 0.24, 0.13], BRASS, 8)
				stone.lathe(knee - Vector3(0, 0.12, 0), [Vector2(0.24, 0.0), Vector2(0.32, 0.08), Vector2(0.32, 0.2), Vector2(0.22, 0.26)], BRASS.lightened(0.15), 10)
				stone.tube([tip.lerp(knee, 0.44), tip - Vector3(0, 0.05, 0)], [0.1, 0.02], Color("8b97a6") if x < 0 else Color("38445a"), 7)
			stone.torus(at + Vector3(0, 2.0, 0), Vector3(1.0, 0, 0.17), Vector3(0, 0.9, 0), 0.06, BRASS.darkened(0.12), 18, 6, 0.5)
			stone.rod(hinge - Vector3(0, 0, 0.32), hinge + Vector3(0, 0, 0.32), 0.42, BRASS.lightened(0.08), 14)
			for z: int in [-1, 1]:
				_lump(stone, hinge + Vector3(0, 0, z * 0.32), 0.24, BRASS.darkened(0.15), 10)
			stone.lathe(hinge, [Vector2(0.14, 0.35), Vector2(0.12, 0.9), Vector2(0.22, 1.0), Vector2(0.2, 1.2), Vector2(0.0, 1.32)], BRASS, 10)
		"cone":
			stone.lathe(at, [Vector2(2.4, -0.05), Vector2(2.4, 0.3), Vector2(2.2, 0.4)], STONE.darkened(0.15), 20)
			var wall: Array = [[2.2, 0.35], [2.12, 1.4], [1.78, 3.0], [1.28, 4.8], [0.86, 6.6], [0.72, 7.6]]
			for k in 5:
				kits.brick.lathe(at, [Vector2(wall[k][0], wall[k][1]), Vector2(wall[k + 1][0], wall[k + 1][1])], Color("ffd2ba").darkened(0.12 * (k % 2)), 20)
				stone.lathe(at, [Vector2(wall[k + 1][0], wall[k + 1][1] - 0.08), Vector2(wall[k + 1][0] + 0.08, wall[k + 1][1] - 0.06), Vector2(wall[k + 1][0] + 0.08, wall[k + 1][1] + 0.06), Vector2(wall[k + 1][0], wall[k + 1][1] + 0.08)], STONE.darkened(0.1), 20)
			stone.lathe(at, [Vector2(0.72, 7.55), Vector2(0.92, 7.65), Vector2(0.92, 7.9), Vector2(0.6, 7.9)], STONE, 16)
			kits.light.lathe(at, [Vector2(0.62, 7.86), Vector2(0.0, 7.95)], Color.WHITE, 12)
			for k in 7:
				var a := PI / 6 * k
				var out := Vector3(cos(a), 0, sin(a))
				stone.box(at + out * 2.02 + Vector3(0, 0.3, 0), Vector3(0.95, 1.35, 0.5), STONE.darkened(0.05), a - PI / 2, 0.8)
				kits.light.box(at + out * 2.2 + Vector3(0, 0.34, 0), Vector3(0.58, 0.98, 0.2), Color.WHITE, a - PI / 2, 0.75)
				if k % 2:
					kits.light.box(at + out * 1.55 + Vector3(0, 3.5, 0), Vector3(0.26, 0.5, 0.2), Color.WHITE, a - PI / 2)
			steam(kits.puff, at + Vector3(0, 7.9, 0), 0.75)
		"lantern":
			stone.lathe(at, [Vector2(1.0, -0.05), Vector2(1.0, 0.25), Vector2(0.75, 0.35), Vector2(0.4, 0.8), Vector2(0.2, 1.1), Vector2(0.16, 3.0), Vector2(0.34, 3.2)], Color("a9b4c2"), 12)
			stone.lathe(at, [Vector2(0.4, 3.15), Vector2(0.72, 3.3), Vector2(0.72, 3.42), Vector2(0.0, 3.42)], Color("97a3b2"), 6, false)
			for k in 6:
				for row in 3:
					var spots: Array[Vector3] = []
					for c: Array in [[0, 1], [1, 1], [1, 0], [0, 0]]:
						var a: float = TAU * (k + 0.05 + 0.9 * c[0]) / 6
						var y: float = row + 0.05 + 0.9 * c[1]
						spots.append(at + Vector3(cos(a), 0, sin(a)) * (0.66 + 0.1 * y) + Vector3(0, 3.42 + y * 0.52, 0))
					kits.steam.quad(spots[1], spots[0], spots[3], spots[2], glass(k * 2 + row * 3).lightened(0.15))
				var post := Vector3(cos(TAU * k / 6), 0, sin(TAU * k / 6))
				stone.rod(at + post * 0.68 + Vector3(0, 3.4, 0), at + post * 1.0 + Vector3(0, 5.0, 0), 0.05, Color("4a525c"), 6)
				for row in range(1, 3):
					var next := Vector3(cos(TAU * (k + 1) / 6), 0, sin(TAU * (k + 1) / 6))
					stone.rod(at + post * (0.67 + 0.1 * row) + Vector3(0, 3.42 + row * 0.52, 0), at + next * (0.67 + 0.1 * row) + Vector3(0, 3.42 + row * 0.52, 0), 0.035, Color("4a525c"), 5)
			stone.lathe(at, [Vector2(1.08, 4.96), Vector2(1.08, 5.1), Vector2(0.5, 5.7), Vector2(0.24, 5.85), Vector2(0.26, 6.1), Vector2(0.0, 6.55)], Color("a9b4c2"), 6, false)
		"tun":
			var t := Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, PI / 2), at + Vector3(-0.42, 1.6, -1.15))
			cask(kits, t, 1.3, 2.6)
			for z: float in [-0.75, 0.75]:
				kits.plank.box(at + Vector3(0, -0.05, z).rotated(Vector3.UP, 0.35), Vector3(2.2, 0.5, 0.3), WOOD.darkened(0.35), -0.35)
				for x: int in [-1, 1]:
					kits.plank.box(at + Vector3(x * 0.95, 0.4, z).rotated(Vector3.UP, 0.35), Vector3(0.35, 0.5, 0.3), WOOD.darkened(0.35), -0.35)
			var tap := at + Vector3(0, 0.85, 1.3).rotated(Vector3.UP, 0.35)
			stone.rod(tap - Vector3(0, 0, 0.2).rotated(Vector3.UP, 0.35), tap + Vector3(0, 0, 0.3).rotated(Vector3.UP, 0.35), 0.08, BRASS, 8)
			stone.rod(tap + Vector3(0, 0, 0.26).rotated(Vector3.UP, 0.35), tap + Vector3(0, -0.22, 0.26).rotated(Vector3.UP, 0.35), 0.06, BRASS, 8)
			stone.rod(tap + Vector3(-0.14, 0.18, 0.1).rotated(Vector3.UP, 0.35), tap + Vector3(0.14, 0.18, 0.1).rotated(Vector3.UP, 0.35), 0.04, BRASS, 6)
			_put(places, "Bucket_Wooden_1", tap + Vector3(0.1, -0.85, 0.32), 1.0)
		"key":
			stone.lathe(at, [Vector2(1.0, -0.05), Vector2(1.0, 0.2), Vector2(0.8, 0.26), Vector2(0.72, 0.85), Vector2(0.86, 0.95), Vector2(0.86, 1.08), Vector2(0.0, 1.08)], STONE.darkened(0.04), 8, MeshKit.fine, PI / 8)
			stone.rod(at + Vector3(0, 1.0, 0), at + Vector3(0, 4.0, 0), 0.17, BRASS, 10)
			for y: float in [1.35, 3.5, 3.85]:
				stone.lathe(at + Vector3(0, y, 0), [Vector2(0.17, 0), Vector2(0.28, 0.06), Vector2(0.28, 0.16), Vector2(0.17, 0.22)], BRASS.lightened(0.15), 10)
			for tooth: Array in [[1.75, 0.85], [2.2, 0.6], [2.62, 0.85]]:
				stone.box(at + Vector3(tooth[1] / 2, tooth[0], 0), Vector3(tooth[1], 0.3, 0.2), BRASS)
			stone.box(at + Vector3(0.3, 1.75, 0), Vector3(0.42, 1.17, 0.2), BRASS.darkened(0.05))
			for loop: Array in [[Vector3(0, 5.2, 0), 0.48], [Vector3(-0.56, 4.5, 0), 0.4], [Vector3(0.56, 4.5, 0), 0.4]]:
				stone.torus(at + loop[0], Vector3.RIGHT * loop[1], Vector3.UP * loop[1], 0.13, BRASS, 18, 8)
			stone.lathe(at + Vector3(0, 3.95, 0), [Vector2(0.24, 0.0), Vector2(0.34, 0.2), Vector2(0.3, 0.42), Vector2(0.0, 0.6)], BRASS, 10)
		"candle":
			for k in 3:
				stone.lathe(at, [Vector2(1.4 - k * 0.3, k * 0.22 - 0.05), Vector2(1.4 - k * 0.3, k * 0.22 + 0.2), Vector2(1.0 - k * 0.3, k * 0.22 + 0.2)], STONE.darkened(0.1 - k * 0.05), 12, MeshKit.fine)
			_candle(kits, at + Vector3(0, 0.6, 0), 0.62, 4.6, Color("fff0cf"))
		"dovecote":
			stone.lathe(at, [Vector2(1.1, -0.05), Vector2(1.1, 0.25), Vector2(0.95, 0.35)], STONE.darkened(0.1), 14)
			kits.brick.lathe(at, [Vector2(0.92, 0.3), Vector2(0.86, 2.9)], Color("fff2e0"), 14)
			for row in 2:
				stone.lathe(at, [Vector2(0.86, 1.55 + row * 0.62), Vector2(1.04, 1.6 + row * 0.62), Vector2(1.04, 1.68 + row * 0.62), Vector2(0.86, 1.7 + row * 0.62)], STONE.lightened(0.1), 14)
				for k in 9:
					var a := TAU * (k + 0.5 * row) / 9
					stone.box(at + Vector3(cos(a) * 0.87, 1.74 + row * 0.62, sin(a) * 0.87), Vector3(0.2, 0.26, 0.08), Color("20262e"), a + PI / 2)
			kits.slate.lathe(at, [Vector2(1.18, 2.8), Vector2(0.62, 3.5), Vector2(0.3, 4.0)], Color("e08a6a"), 14)
			stone.lathe(at, [Vector2(0.28, 3.95), Vector2(0.28, 4.3)], STONE.lightened(0.1), 8)
			kits.slate.lathe(at, [Vector2(0.44, 4.25), Vector2(0.04, 4.8)], Color("e08a6a"), 8)
			for k in 4:  # doves on the ledge
				var a := 0.7 + k * 0.6
				stone.lathe(at + Vector3(cos(a) * 1.0, 1.7 + 0.62 * (k % 2), sin(a) * 1.0), [Vector2(0.0, 0.0), Vector2(0.09, 0.06), Vector2(0.06, 0.16), Vector2(0.0, 0.24)], Color.WHITE, 6)
		"observatory":
			stone.lathe(at, [Vector2(1.95, -0.05), Vector2(1.95, 0.25), Vector2(1.8, 0.35)], STONE.darkened(0.1), 20)
			kits.brick.lathe(at, [Vector2(1.75, 0.3), Vector2(1.7, 2.5)], BRICK, 20)
			stone.lathe(at, [Vector2(1.7, 2.42), Vector2(1.9, 2.52), Vector2(1.9, 2.7), Vector2(1.6, 2.7)], STONE.lightened(0.08), 20)
			for k in 7:
				var a := PI * k / 6
				var out := Vector3(cos(a), 0, sin(a))
				stone.box(at + out * 1.68 + Vector3(0, 0.95, 0), Vector3(0.6, 1.1, 0.2), STONE, a - PI / 2)
				kits.light.box(at + out * 1.76 + Vector3(0, 1.05, 0), Vector3(0.36, 0.85, 0.1), Color.WHITE, a - PI / 2)
			var dome: Array = []
			for k in 8:
				dome.append(Vector2(cos(PI / 2 * k / 7) * 1.7, 2.7 + sin(PI / 2 * k / 7) * 1.6))
			kits.slate.lathe(at, dome, Color("a9d8d0"), 20)
			# The open slit, and the telescope that looks out of it.
			for k in 6:
				var a := 0.15 + k * 0.22
				stone.rod(at + Vector3(-0.3, 2.7 + sin(a) * 1.62, cos(a) * 1.72), at + Vector3(0.3, 2.7 + sin(a) * 1.62, cos(a) * 1.72), 0.15, Color("20262e"), 5)
			stone.rod(at + Vector3(0, 3.1, 0.6), at + Vector3(0, 4.35, 2.1), 0.2, BRASS, 12)
			stone.rod(at + Vector3(0, 4.2, 1.92), at + Vector3(0, 4.45, 2.22), 0.27, BRASS.darkened(0.12), 12)
			stone.lathe(at, [Vector2(0.14, 4.25), Vector2(0.18, 4.4), Vector2(0.04, 4.8), Vector2(0.0, 4.85)], BRASS, 8)
		"kiln":
			stone.lathe(at, [Vector2(1.75, -0.05), Vector2(1.7, 0.3)], STONE.darkened(0.15), 16)
			var dome: Array = [Vector2(1.6, 0.28)]
			for k in 7:
				dome.append(Vector2(lerpf(0.42, 1.6, cos(PI / 2 * k / 6)), 0.9 + sin(PI / 2 * k / 6) * 2.1))
			dome.append(Vector2(0.38, 4.6))
			kits.brick.lathe(at, dome, Color("e0a488"), 16)
			stone.lathe(at, [Vector2(0.38, 4.5), Vector2(0.52, 4.6), Vector2(0.52, 4.8), Vector2(0.3, 4.8)], STONE, 12)
			stone.box(at + Vector3(0, 0.1, 1.42), Vector3(1.15, 1.35, 0.5), STONE)
			kits.light.box(at + Vector3(0, 0.25, 1.65), Vector3(0.7, 0.85, 0.08), Color.WHITE)
		"barrow":
			stone.box(at + Vector3(0, 0, 1.3), Vector3(1.5, 1.35, 0.5), STONE.darkened(0.15))
			stone.box(at + Vector3(0, 0, 1.56), Vector3(0.7, 0.95, 0.06), Color("20262e"))
			for x: int in [-1, 1]:
				_standing_stone(stone, at + Vector3(x * 0.95, 0, 1.55), 1.5, 0.0, rng)
			stone.box(at + Vector3(0, 1.32, 1.4), Vector3(2.3, 0.3, 0.75), STONE)
			for k in 9:
				var spot := Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.1, 0.7))
				_put(places, "Rock_Medium_%d" % (k % 3 + 1), at + spot + Vector3(0, -0.1, 0), rng.randf_range(0.45, 0.75), k * 1.3)
			_put(places, "Bush_Common", at + Vector3(0.2, 1.1, -0.1), 0.6)


## Half width of a pointed arch at height v (0 to 1).
static func arch(v: float) -> float:
	return 1.0 if v < 0.55 else sqrt(maxf(0.0, 1.0 - pow((v - 0.55) / 0.45, 1.7)))


static func window_size(i: int) -> Vector2:
	if i == 0:
		return Vector2(1.7, 4.4)
	if Isles.LIST[i].mark == "cathedral":
		return Vector2(2.6, 6.4)
	return Vector2(2.0, 5.0) if i < 6 else Vector2(2.3, 5.8)


## Two rows of dressed stones around the glass, between buttresses.
func _window_frame(kits: Dictionary, places: Dictionary, i: int) -> void:
	var kit: MeshKit = kits.dressed
	var at := _on(atlas.windows[i])
	var s := window_size(i)
	kit.box(at + Vector3(0, -0.05, 0.1), Vector3(s.x * 2 + 2.3, 0.22, 1.7), STONE.darkened(0.12))
	kit.box(at + Vector3(0, 0.17, 0), Vector3(s.x * 2 + 1.5, 0.2, 1.15), STONE)
	for row: Array in [[0.0, 0.16, 0.2, 0.0], [0.13, 0.5, 0.36, 1.0], [0.46, 0.6, 0.44, 0.0]]:
		var n := 40
		var last: Array[Vector2] = []
		for k in n + 1:  # up the left side and down the right
			var v := 1.0 - absf(k * 2.0 / n - 1.0)
			var x := arch(v) * (-1 if k * 2 < n else 1)
			var inner := Vector2(x * (s.x + row[0]), 0.35 + v * (s.y + row[0]))
			var outer := Vector2(x * (s.x + row[1]), 0.35 + v * (s.y + row[1] * 1.15))
			if not last.is_empty():
				var f := Vector3(0, 0, row[2])
				var i0 := at + Vector3(last[0].x, last[0].y, 0)
				var o0 := at + Vector3(last[1].x, last[1].y, 0)
				var i1 := at + Vector3(inner.x, inner.y, 0)
				var o1 := at + Vector3(outer.x, outer.y, 0)
				var c := STONE.lightened(0.1).darkened(0.16 * (k / 2 % 2) * row[3])
				kit.quad(i0 + f, o0 + f, o1 + f, i1 + f, c)
				kit.quad(o0 - f, i0 - f, i1 - f, o1 - f, c)
				kit.quad(o0 + f, o0 - f, o1 - f, o1 + f, c.darkened(0.1))
				kit.quad(i0 - f, i0 + f, i1 + f, i1 - f, c.darkened(0.15))
			last = [inner, outer]
	kit.box(at + Vector3(0, 0.35 + s.y + 0.1, 0), Vector3(0.42, 0.72, 1.0), STONE.lightened(0.15))
	for x: int in [-1, 1]:
		var foot := at + Vector3(x * (s.x + 0.72), 0.1, 0)
		kits.brick.box(foot, Vector3(0.62, s.y * 0.42, 1.0), BRICK)
		kit.box(foot + Vector3(0, s.y * 0.42, 0), Vector3(0.74, 0.12, 1.12), STONE.lightened(0.05))
		kits.brick.box(foot + Vector3(-x * 0.03, s.y * 0.42 + 0.12, 0), Vector3(0.5, s.y * 0.26, 0.78), BRICK)
		kits.slate.box(foot + Vector3(-x * 0.03, s.y * 0.68 + 0.12, 0), Vector3(0.62, 0.42, 0.9), SLATE, 0.0, 0.15)
	var side := -1 if i % 2 else 1
	_put(places, "Prop_Vine5", at + Vector3(side * (s.x + 0.75), s.y * 0.72, 0.56), 0.42)
	_put(places, "Prop_Vine2", at + Vector3(-side * (s.x + 0.72), s.y * 0.44, 0.58), 0.55)
	if Isles.LIST[i].mark == "cathedral":
		for x: int in [-1, 1]:
			_tower(kits, at + Vector3(x * (s.x + 2.0), 0, -0.4), 0.85, 6.4)
			kits.brick.box(at + Vector3(x * (s.x + 1.1), 0, -0.4), Vector3(1.2, 3.6, 0.5), BRICK)
			for k in 2:
				kit.box(at + Vector3(x * (s.x + 0.85 + k * 0.55), 3.6, -0.4), Vector3(0.32, 0.34, 0.6), STONE)
	elif Isles.LIST[i].mark == "dome" and not atlas.plots.has(i):
		var base := at + Vector3(0, 0, -5.2)
		kits.brick.lathe(base, [Vector2(1.75, -0.05), Vector2(1.7, 1.5)], BRICK, 24)
		kit.lathe(base, [Vector2(1.7, 1.42), Vector2(1.86, 1.52), Vector2(1.86, 1.66), Vector2(1.6, 1.66)], STONE.lightened(0.08), 24)
		var dome: Array = []
		for k in 9:
			dome.append(Vector2(cos(PI / 2 * k / 8) * 1.66, 1.66 + sin(PI / 2 * k / 8) * 1.55))
		kits.slate.lathe(base, dome, Color("b9d6d2"), 24)
		kit.lathe(base, [Vector2(0.16, 3.15), Vector2(0.2, 3.3), Vector2(0.05, 3.7), Vector2(0.0, 3.75)], Color("e8c069"), 10)


## Grass, flowers and stones between everything else.
func _scatter(root: Node3D, i: int, rng: RandomNumberGenerator) -> void:
	var r: float = Atlas.SPOTS[i].r
	var sights: Array = Isles.LIST[i].sights
	var kinds := [["Grass_Common_Short", 0.9, 0.18, 0.3], ["Flower_3_Group" if i % 2 else "Flower_4_Group", 0.3 if "rose" in sights else 0.08, 0.2, 0.32],
			["Story_Chip_1", 0.25, 0.12, 0.3], ["Story_Mat_1", 0.4 if _green(i) else 0.0, 0.8, 1.3], ["Story_Posy_1", 0.35 if _green(i) else 0.0, 0.8, 1.2],
			["Mushroom_Common", 0.12 if "pine" in sights or "twisted" in sights else 0.04, 0.3, 0.5]]
	var ways := _ways(i)
	for kind: Array in kinds:
		var places: Array[Transform3D] = []
		for k in int(r * r * kind[1]):
			if k % 16 == 0:
				await _breathe()
			var a := rng.randf() * TAU
			var p: Vector2 = Atlas.SPOTS[i].at + Vector2.from_angle(a) * sqrt(rng.randf()) * (Atlas.rim(i, a) - 0.25)
			var free := p.distance_to(atlas.windows[i]) > 2.0 or p.y < atlas.windows[i].y - 1.2
			for w: Array in ways:
				free = free and p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) > 0.95
			for id: String in Levels.by_island[i]:
				free = free and p.distance_to(atlas.altar(id)) > 0.95
			if atlas.plots.has(i):
				free = free and atlas.plots[i].grows(p)
			if free:
				places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(kind[2], kind[3])), _on(p) - Vector3(0, 0.02, 0)))
		if places.is_empty():
			continue
		_low(root, kind[0], places, i)


## Whether turf covers the island, and not snow, sand or ash.
static func _green(i: int) -> bool:
	return not Isles.look(i).has("dust")


## What lines the paths: slabs in the earth, chiselled stones and ragged leaves along the edge, and beds of flowers.
func _edge_paths(root: Node3D, i: int, rng: RandomNumberGenerator) -> void:
	var plot: Plot = atlas.plots.get(i)
	var taken: Array = []  # [where, how wide]
	for id: String in Levels.by_island[i]:
		taken.append([atlas.altar(id), 0.8])
	for p: Dictionary in atlas.scenery(i):
		taken.append([p.at, 0.7 * p.size])
	if plot:
		for c: Dictionary in plot.woods + plot.clumps:
			taken.append([c.at, (0.45 if c in plot.woods else 0.9) * c.size])
	var ways := _ways(i)
	# On level turf, clear of everything, and "off" metres from the middle of every path.
	var fits := func(p: Vector2, wide: float, off: float) -> bool:
		if p.distance_to(Atlas.SPOTS[i].at) > Atlas.rim(i, (p - Atlas.SPOTS[i].at).angle()) - 0.3 - wide or p.distance_to(atlas.windows[i]) < 2.2:
			return false
		if plot and (not plot.grows(p) or plot.paved(p) < 0.1 + wide):
			return false
		if taken.any(func(t: Array) -> bool: return p.distance_to(t[0]) < t[1] + wide):
			return false
		var h := atlas.height(p)
		for k in 4:
			if absf(atlas.height(p + Vector2.from_angle(k * PI / 2) * maxf(wide, 0.2)) - h) > 0.03:
				return false
		return off <= 0.0 or ways.all(func(w: Array) -> bool: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) > off)
	var places := {}
	var put := func(id: String, p: Vector2, size: Vector3, turn: float, sunk: float) -> void:
		var list: Array[Transform3D] = []
		places.get_or_add(id, list).append(Transform3D(Basis(Vector3.UP, turn).scaled_local(size), _on(p) - Vector3(0, sunk, 0)))
	for w: Array in ways:
		await _breathe()
		var along: Vector2 = (w[1] - w[0]).normalized()
		var long: float = w[0].distance_to(w[1])
		var turn := -along.angle()
		# Slabs lie in short rows with gaps where the earth has covered them.
		var s := rng.randf_range(0.2, 0.8)
		var row := rng.randi_range(2, 5)
		while s < long:
			var p: Vector2 = w[0] + along * s + along.orthogonal() * rng.randf_range(-0.34, 0.34)
			var size := rng.randf_range(0.5, 0.78)
			if fits.call(p, size * 0.4, 0.0):
				put.call("Story_Slab_%d" % rng.randi_range(1, 3), p, Vector3(size, 1, size), turn + rng.randf_range(-0.35, 0.35) + (PI / 2 if rng.randf() < 0.4 else 0.0), 0.085)
			row -= 1
			s += rng.randf_range(0.6, 0.85)
			if row == 0:
				s += rng.randf_range(0.8, 2.4)
				row = rng.randi_range(2, 5)
		for side: float in [-1.0, 1.0]:
			var out := along.orthogonal() * side
			s = rng.randf_range(0.0, 1.5)
			while s < long:
				var kind := rng.randf()
				var run := rng.randf_range(1.6, 4.2)
				var bed: Array[Vector2] = []
				if kind < 0.42 and _green(i):
					for k in roundi(run / 0.62):
						var p: Vector2 = w[0] + along * (s + k * 0.62) + out * (1.32 + 0.12 * sin(k * 1.7))
						if s + k * 0.62 < long and fits.call(p, 0.34, 1.1):
							bed.append(p)
				if bed.size() >= 2:
					for p in bed:
						put.call("Story_Bed_%d" % rng.randi_range(1, 2), p, Vector3.ONE * rng.randf_range(0.8, 1.05), turn + rng.randf_range(-0.3, 0.3), 0.02)
						taken.append([p, 0.4])
				else:
					var t := s
					while t < minf(s + run, long):
						var p: Vector2 = w[0] + along * t + out * rng.randf_range(0.78, 1.08)
						if kind < 0.75 or not _green(i):
							var size := rng.randf_range(0.14, 0.34)
							if fits.call(p, 0.1, 0.72):
								put.call("Story_Chip_%d" % rng.randi_range(1, 3), p, Vector3.ONE * size, rng.randf() * TAU, 0.18 * size)
							t += size * rng.randf_range(0.8, 1.7)
						else:
							if fits.call(p, 0.16, 0.75):
								put.call(["Story_Mat_1", "Story_Mat_2", "Story_Posy_2"][rng.randi() % 3], p, Vector3.ONE * rng.randf_range(0.8, 1.2), rng.randf() * TAU, 0.02)
							t += rng.randf_range(0.35, 0.6)
				s += run + rng.randf_range(0.2, 1.4)
	for id: String in places:
		await _breathe()
		_low(root, id, places[id], i)


## Small things cast no shadow and vanish far away.
func _low(root: Node3D, id: String, places: Array[Transform3D], i: int) -> void:
	var m := models.many(id, places, mats[i], false)
	m.visibility_range_end = 36
	m.add_to_group("scatter")
	root.add_child(m)


## Steps get closer towards the top, where the arch turns fastest.
static func _rise(t: int, steps: int) -> float:
	return float(t) / steps if steps < 8 else sin(PI / 2 * t / steps)


## How many shards stand side by side, from the foot of a window to its point.
static func panels(n: int) -> Array:
	if n == 0:
		return []
	var high := maxi(1, roundi(sqrt(n * 1.35)))
	var out: Array = []
	var whole := 0.0
	for r in high:
		whole += arch((r + 0.35) / high)
	var run := 0.0
	var given := 0
	for r in high:
		run += arch((r + 0.35) / high)
		var upto := roundi(n * run / whole)
		out.append(maxi(1, upto - given))
		given += out[-1]
	out[0] += n - given
	return out


## Outlines of the shards in a great window, one per visible pane, as [low, high]
## pairs of (x, y) corners in window space.
static func shards(i: int, steps := 5) -> Array:
	var rows := panels(Levels.visible_ids(i).size())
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


func bridge(b: int) -> Node3D:
	if StoneBridge.on(b):
		return StoneBridge.new(atlas, b).node(mats[b], Isles.sky(b) if Isles.sky(b).has("lamps") else Isles.sky(b + 1))
	var planks := MeshKit.new()
	var ropes := MeshKit.new()
	var from: Vector2 = atlas.bridges[b][0]
	var to: Vector2 = atlas.bridges[b][1]
	var dir := (to - from).normalized()
	var turn := dir.angle()
	var rng := RandomNumberGenerator.new()
	rng.seed = 30 + b
	var n := int(from.distance_to(to) / 0.42)
	var posts: Array = [[], []]
	for k in n + 1:
		var p := from.lerp(to, float(k) / n)
		var y := atlas.bridge_height(b, p)
		planks.box(_v(p, y - 0.14), Vector3(0.36, 0.11, Atlas.BRIDGE_WIDTH + rng.randf_range(-0.12, 0.12)), WOOD.darkened(rng.randf() * 0.28), turn + rng.randf_range(-0.03, 0.03))
		if k % 5 == 0 or k == n:
			for side in 2:
				var at := _v(p + dir.orthogonal() * (side * 2 - 1) * Atlas.BRIDGE_WIDTH * 0.47, y)
				planks.lathe(at, [Vector2(0.075, -0.35), Vector2(0.065, 0.82), Vector2(0.09, 0.84), Vector2(0.09, 0.9), Vector2(0.0, 0.98)], WOOD.darkened(0.3), 8)
				posts[side].append(at)
	for side: Array in posts:
		for k in side.size() - 1:
			for lift: float in [0.42, 0.76]:
				var last: Vector3 = side[k] + Vector3(0, lift, 0)
				for t in range(1, 7):
					var next: Vector3 = (side[k] as Vector3).lerp(side[k + 1], t / 6.0) + Vector3(0, lift - sin(PI * t / 6.0) * 0.13, 0)
					ropes.rod(last, next, 0.028, Color("d8bd8c"), 5)
					last = next
		for k in side.size() - 1:  # beams that carry the planks
			planks.rod(side[k] + Vector3(0, -0.2, 0), side[k + 1] + Vector3(0, -0.2, 0), 0.09, WOOD.darkened(0.35))
	var root := Node3D.new()
	for id: String in ["deck", "rope"]:
		var m: ShaderMaterial = mats[b][id]
		m.set_shader_parameter("deck_from", _v(from, atlas.bridge_height(b, from)))
		m.set_shader_parameter("deck_to", _v(to, atlas.bridge_height(b, to)))
		m.set_shader_parameter("planks", float(n))
	root.add_child(planks.node(mats[b].deck))
	var rope := ropes.node(mats[b].rope)
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rope)
	return root


## How much of a bridge is laid, from 0 to 1.
func lay_bridge(k: float, b: int) -> void:
	for id: String in ["span_dressed", "span_light", "span_glass", "span_lime"] if StoneBridge.on(b) else ["deck", "rope"]:
		if mats[b].has(id):
			mats[b][id].set_shader_parameter("laid", k)


func set_wind(k: float) -> void:
	_wind = k
	for i: int in mats:
		_blow(i)


func _blow(i: int) -> void:
	mats[i].water.set_shader_parameter("drift", _wind)
	mats[i].aurora.set_shader_parameter("wind", _wind)
	for id: String in Models.LEAVES.keys() + Models.LEAFY + ["puff", "flame", "flag"]:
		mats[i][id].set_shader_parameter("wind", _wind)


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
