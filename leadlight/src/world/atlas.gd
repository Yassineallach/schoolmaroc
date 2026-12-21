class_name Atlas
## Where everything stands: islands, bridges, altars, windows and scenery.
## Laid out from fixed seeds, so the world is the same on every phone.

const SPOTS := [
	{"at": Vector2(0, 0), "r": 8.0, "h": 0.0}, {"at": Vector2(7, -24), "r": 10.0, "h": 1.0},
	{"at": Vector2(-7, -52), "r": 12.5, "h": 2.2}, {"at": Vector2(8, -81), "r": 10.5, "h": 3.4},
	{"at": Vector2(-7, -107), "r": 10.5, "h": 4.6}, {"at": Vector2(4, -136), "r": 12.0, "h": 6.0},
]
const HUT := Vector2(-4.2, 0.6)  # the workshop, on the first island
const BRIDGE_WIDTH := 2.2
const CELL := 0.5
const BOUNDS := Rect2(-24, -154, 48, 168)

var altars := {}  # pane id -> Vector2
var windows: Array[Vector2] = []
var bridges: Array = []  # [from, to] in the ground plane
var scenery: Array = []  # per island: [{kind, at, size, turn}]

var _blocks: Array[Vector3] = []  # x, z, radius
var _grid := AStarGrid2D.new()


func _init() -> void:
	for i in SPOTS.size() - 1:
		var a: Vector2 = SPOTS[i].at
		var b: Vector2 = SPOTS[i + 1].at
		var dir := (b - a).normalized()
		bridges.append([a + dir * (rim(i, dir.angle()) - 0.9), b - dir * (rim(i + 1, (-dir).angle()) - 0.9)])
	for i in SPOTS.size():
		_lay_out(i)
	_build_grid()


static func rim(island: int, angle: float) -> float:
	var s := island * 1.7
	return SPOTS[island].r * (1.0 + 0.07 * sin(3 * angle + s) + 0.05 * sin(5 * angle + 2.1 * s) + 0.03 * sin(9 * angle - s))


func island_at(p: Vector2) -> int:
	for i in SPOTS.size():
		var d: Vector2 = p - SPOTS[i].at
		if d.length() < rim(i, d.angle()):
			return i
	return -1


func bridge_at(p: Vector2, width := BRIDGE_WIDTH) -> int:
	for i in bridges.size():
		var q := Geometry2D.get_closest_point_to_segment(p, bridges[i][0], bridges[i][1])
		if p.distance_to(q) < width / 2:
			return i
	return -1


## Ground height, or -INF over open air.
func height(p: Vector2) -> float:
	var i := island_at(p)
	if i >= 0:
		return SPOTS[i].h
	var b := bridge_at(p, BRIDGE_WIDTH + 0.4)
	if b < 0:
		return -INF
	return bridge_height(b, p)


func bridge_height(b: int, p: Vector2) -> float:
	var from: Vector2 = bridges[b][0]
	var to: Vector2 = bridges[b][1]
	var t := clampf((p - from).dot(to - from) / from.distance_squared_to(to), 0, 1)
	return lerpf(SPOTS[b].h, SPOTS[b + 1].h, t) + sin(PI * t) * 0.5


func entry(island: int) -> Vector2:
	if island == 0:
		return SPOTS[0].at + Vector2(0, SPOTS[0].r * 0.55)
	var dir: Vector2 = (SPOTS[island].at - SPOTS[island - 1].at).normalized()
	return bridges[island - 1][1] + dir * 1.4


func _clear_of_bridges(p: Vector2, gap: float) -> bool:
	for b: Array in bridges:
		for end: Vector2 in b:
			if p.distance_to(end) < gap:
				return false
	return true


func _clear_of(points: Array, p: Vector2, gap: float) -> bool:
	for q: Vector2 in points:
		if p.distance_to(q) < gap:
			return false
	return true


func _lay_out(i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4100 + i * 77
	var centre: Vector2 = SPOTS[i].at
	var r: float = SPOTS[i].r
	# The window faces the camera's resting side and leaves room behind it for a secret.
	var side := -1.0 if i % 2 == 0 else 1.0
	if i < SPOTS.size() - 1 and signf(SPOTS[i + 1].at.x - centre.x) == side:
		side = -side
	var window := centre + (Vector2(0, -r * 0.55) if i == SPOTS.size() - 1 else Vector2(side * r * 0.42, -r * 0.46))
	windows.append(window)
	for k in range(-2, 3):
		_blocks.append(Vector3(window.x + k * 0.8, window.y, 0.7))

	var hidden := Levels.hidden_ids(i)
	var taken: Array[Vector2] = []
	if i == 0:
		taken.append(centre + HUT)
		_blocks.append(Vector3(centre.x + HUT.x, centre.y + HUT.y, 1.35))
	var nooks: Array[Vector2] = [window + Vector2(0.4, -2.3)]
	var back := centre + Vector2(-side * r * 0.72, r * 0.2)
	nooks.append(back)
	for k in hidden.size():
		altars[hidden[k]] = nooks[k]
		taken.append(nooks[k])

	var ids := Levels.visible_ids(i)
	var spots: Array[Vector2] = []
	var gap := 3.2
	while spots.size() < ids.size():
		spots.clear()
		for _try in 900:
			var a := rng.randf() * TAU
			var p := centre + Vector2.from_angle(a) * sqrt(rng.randf()) * (rim(i, a) - 1.6)
			var before_window := absf(p.x - window.x) < 2.6 and p.y > window.y - 3.6 and p.y < window.y + 2.6
			if before_window or not _clear_of_bridges(p, 2.4) or not _clear_of(spots, p, gap) or not _clear_of(taken, p, 3.0):
				continue
			spots.append(p)
			if spots.size() == ids.size():
				break
		gap *= 0.93
	var from := entry(i)
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(from) < b.distance_to(from))
	for k in ids.size():
		altars[ids[k]] = spots[k]
		taken.append(spots[k])
	for id: String in Levels.by_island[i]:
		var p: Vector2 = altars[id]
		_blocks.append(Vector3(p.x, p.y, 0.55))

	var props: Array = []
	if hidden.size() > 1:
		# A stand of trees on the camera side covers the second secret.
		for o in [Vector2(-1.0, 1.7), Vector2(0.5, 2.0), Vector2(1.7, 1.2)]:
			props.append({"kind": "tree", "at": back + o, "size": 1.25, "turn": rng.randf() * TAU})
	var kinds: Array = [["tree", "tree", "bush", "rock"], ["rose", "rose", "bush", "tree", "column"],
			["pine", "pine", "rock", "crag"], ["pine", "rock", "tree", "spire"],
			["pine", "bush", "rock", "column"], ["column", "tree", "rose", "rock"]][i]
	var spires := 0
	for _try in 420:
		var a := rng.randf() * TAU
		var p := centre + Vector2.from_angle(a) * sqrt(rng.randf()) * (rim(i, a) - 0.9)
		var kind: String = kinds[rng.randi() % kinds.size()]
		var tall := kind in ["tree", "pine", "spire", "crag", "column"]
		var ok := _clear_of_bridges(p, 2.6) and _clear_of(taken, p, 1.7) and p.distance_to(window) > 2.8 and p.distance_to(from) > 2.2
		for q: Dictionary in props:
			ok = ok and p.distance_to(q.at) > (1.9 if tall else 1.2)
		if tall:
			# Nothing tall may stand between the resting camera and an altar or a window.
			for q in taken:
				ok = ok and not (absf(p.x - q.x) < 2.0 and p.y > q.y and p.y < q.y + 4.2)
			ok = ok and not (absf(p.x - window.x) < 3.2 and p.y > window.y and p.y < window.y + 6)
		if kind == "spire":
			ok = ok and spires < 2 and p.y < centre.y
		if not ok:
			continue
		spires += int(kind == "spire")
		props.append({"kind": kind, "at": p, "size": rng.randf_range(0.8, 1.25), "turn": rng.randf() * TAU})
		if props.size() > r * 2.6:
			break
	scenery.append(props)
	var girth := {"tree": 0.45, "pine": 0.45, "rock": 0.6, "crag": 0.9, "spire": 1.4, "column": 0.5, "bush": 0.6, "rose": 0.6}
	for q: Dictionary in props:
		_blocks.append(Vector3(q.at.x, q.at.y, girth[q.kind] * q.size))


func _build_grid() -> void:
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i(BOUNDS.size / CELL))
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = BOUNDS.position + Vector2(CELL, CELL) / 2
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for y in _grid.region.size.y:
		for x in _grid.region.size.x:
			var c := Vector2i(x, y)
			_grid.set_point_solid(c, not _walkable(_grid.get_point_position(c)))


func _walkable(p: Vector2) -> bool:
	if bridge_at(p, BRIDGE_WIDTH - 0.6) >= 0:
		return true
	var i := island_at(p)
	if i < 0:
		return false
	var d: Vector2 = p - SPOTS[i].at
	if d.length() > rim(i, d.angle()) - 0.5:
		return false
	for b in _blocks:
		if p.distance_to(Vector2(b.x, b.y)) < b.z:
			return false
	return true


func _to_cell(p: Vector2) -> Vector2i:
	return Vector2i(((p - BOUNDS.position) / CELL).floor()).clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)


func _nearest_free(p: Vector2) -> Vector2i:
	var c := _to_cell(p)
	for ring in 9:
		var best := Vector2i(-1, -1)
		var near := INF
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				var q := c + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != ring or not _grid.region.has_point(q) or _grid.is_point_solid(q):
					continue
				var d := _grid.get_point_position(q).distance_to(p)
				if d < near:
					near = d
					best = q
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


## Marks the bridges beyond the last open island as impassable.
func set_open(islands: int) -> void:
	for i in bridges.size():
		var span := Rect2(bridges[i][0], Vector2.ZERO).expand(bridges[i][1]).grow(2)
		var lo := _to_cell(span.position)
		var hi := _to_cell(span.end)
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var c := Vector2i(x, y)
				var p := _grid.get_point_position(c)
				if island_at(p) < 0 and bridge_at(p) == i:
					_grid.set_point_solid(c, i + 1 >= islands or not _walkable(p))


func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := _nearest_free(from)
	var b := _nearest_free(to)
	if a.x < 0 or b.x < 0:
		return PackedVector2Array()
	return _straighten(_grid.get_point_path(a, b, true))


func _straighten(path: PackedVector2Array) -> PackedVector2Array:
	if path.size() < 3:
		return path
	var out := PackedVector2Array([path[0]])
	var i := 0
	while i < path.size() - 1:
		var j := mini(path.size() - 1, i + 40)
		while j > i + 1 and not _clear_line(path[i], path[j]):
			j -= 1
		out.append(path[j])
		i = j
	return out


func _clear_line(a: Vector2, b: Vector2) -> bool:
	var steps := ceili(a.distance_to(b) / 0.2)
	for k in steps + 1:
		if _grid.is_point_solid(_to_cell(a.lerp(b, float(k) / maxi(1, steps)))):
			return false
	return true


func can_stand(p: Vector2) -> bool:
	return BOUNDS.has_point(p) and not _grid.is_point_solid(_to_cell(p))
