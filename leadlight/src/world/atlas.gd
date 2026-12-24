class_name Atlas
## Where everything stands: islands, bridges, altars, windows and scenery.
## Laid out from fixed seeds, so the world is the same on every phone. Altars, scenery and
## the floor of an island are worked out when it comes near.

const BRIDGE_WIDTH := 2.2
const CELL := 0.5
const HALF := 56  # the floor map reaches this many cells to both sides
const FIRST := [
	{"at": Vector2(0, 0), "r": 9.8, "h": 0.0}, {"at": Vector2(7, -24), "r": 10.8, "h": 1.0},
	{"at": Vector2(-7, -52), "r": 13.5, "h": 2.2}, {"at": Vector2(8, -81), "r": 11.6, "h": 3.4},
	{"at": Vector2(-7, -107), "r": 11.6, "h": 4.6}, {"at": Vector2(4, -136), "r": 12.0, "h": 6.0},
]

const NOWHERE := Vector2i(1 << 20, 0)
const TALL: Array[String] = ["tree", "pine", "spire", "crag", "column", "twisted", "blossom", "house", "stone", "lamp", "palm", "glasstree", "pencil"]
## How much ground each thing takes up, and each landmark.
const GIRTH := {"tree": 0.45, "pine": 0.45, "rock": 0.6, "crag": 0.9, "spire": 1.4, "column": 0.5, "bush": 0.6, "rose": 0.6,
	"twisted": 0.5, "blossom": 0.45, "house": 1.35, "goods": 0.75, "stone": 0.5, "lamp": 0.3, "toadstool": 0.45, "reeds": 0.4, "wagon": 0.7,
	"hay": 0.75, "gourds": 0.6, "banner": 0.3, "telescope": 0.5, "bench": 0.55,
	"sheep": 0.5, "rack": 0.7, "anchor": 0.4, "vane": 0.45, "apple": 0.45, "basket": 0.35, "stump": 0.45, "log": 0.7, "sign": 0.3, "scarecrow": 0.35, "topiary": 0.45, "birdbath": 0.45,
	"casks": 0.8, "staves": 0.7, "ashlar": 0.75, "statue": 0.5, "candles": 0.5, "mirror": 0.5, "anvil": 0.45, "balloons": 0.4,
	"heron": 0.35, "cattails": 0.45, "cairn": 0.6, "face": 0.6, "frog": 0.35, "bell": 0.5, "tally": 0.7,
	"snowman": 0.45, "snowballs": 0.45, "crystal": 0.55, "kettle": 0.5, "fire": 0.6, "sled": 0.6, "seal": 0.6, "iceheron": 0.5,
	"palm": 0.45, "cactus": 0.4, "bottle": 0.45, "panes": 0.75, "ingots": 0.65, "pencil": 0.3, "scroll": 0.6, "inkpot": 0.5, "ruby": 0.55, "glasstree": 0.5}
const MARKS := {"lighthouse": 1.5, "windmill": 1.6, "well": 1.0, "circle": 2.0, "pavilion": 1.9, "tower": 1.4, "gate": 1.6, "kiln": 1.7, "barrow": 2.0, "observatory": 1.95, "dovecote": 1.1, "tun": 1.7, "key": 1.0, "candle": 1.4, "heron": 1.2, "scales": 2.5, "beacon": 1.5, "oldtree": 1.9,
	"scowler": 1.5, "kettle": 1.8, "moon": 1.1, "fir": 1.6,
	"hourglass": 1.5, "plume": 1.5, "dividers": 1.7, "cone": 2.4, "lantern": 1.0}

static var SPOTS: Array = _spots()
static var RIMS: Dictionary = _rims()  # island -> its edge at each of the 96 steps, where a drawing gives its corners

var windows: Array[Vector2] = []
var bridges: Array = []  # [from, to] in the ground plane
var plots := {}  # island -> its drawing, if it has one

var _altars := {}  # pane id -> Vector2
var _scenery := {}  # island -> [{kind, at, size, turn}]
var _marks := {}  # island -> where its landmark stands
var _floors := {}  # island -> a byte per cell, 1 where one can walk
var _edges: Array[float] = []  # z halfway over each bridge
var _here := -1  # an island close to the last point asked for
var _grid := AStarGrid2D.new()


## The first six stand where they always stood. The rest wind on behind them.
static func _spots() -> Array:
	var out: Array = FIRST.duplicate()
	for i in range(out.size(), Isles.LIST.size()):
		var last: Dictionary = out[-1]
		var r := 15.4 if i == Isles.LIST.size() - 1 else 16.0 + 0.5 * sin(i * 2.3)
		var x := (6.0 if i % 2 else -6.0) + 1.5 * sin(i * 1.7)
		var far: float = last.r + r + 8.0
		out.append({"at": Vector2(x, last.at.y - sqrt(far * far - pow(x - last.at.x, 2))), "r": r, "h": 3.4 + 2.6 * cos((i - 5) * 0.62)})
	return out


func _init() -> void:
	for i in SPOTS.size() - 1:
		var a: Vector2 = SPOTS[i].at
		var b: Vector2 = SPOTS[i + 1].at
		var dir := (b - a).normalized()
		bridges.append([a + dir * (rim(i, dir.angle()) - 0.9), b - dir * (rim(i + 1, (-dir).angle()) - 0.9)])
		_edges.append((bridges[i][0].y + bridges[i][1].y) / 2)
	for i in SPOTS.size():
		var centre: Vector2 = SPOTS[i].at
		var r: float = SPOTS[i].r
		var place := Vector2(_side(i) * 0.42, -0.46)
		if Isles.LIST[i].mark == "cathedral":
			place = Vector2(0.33 * _side(i) if i < bridges.size() else 0.0, -0.55)
		var plot := Plot.of(i)
		if plot:
			plots[i] = plot
		windows.append(centre + (plot.drawn.window if plot else place * r))
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = Vector2(CELL, CELL) / 2
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES


## Which half of an island holds its window: the one the next bridge does not start from.
static func _side(i: int) -> float:
	var side := -1.0 if i % 2 == 0 else 1.0
	if i < SPOTS.size() - 1 and signf(SPOTS[i + 1].at.x - SPOTS[i].at.x) == side:
		side = -side
	return side


func altar(id: String) -> Vector2:
	lay(Levels.panes[id].island)
	return _altars[id]


## Where one stands to work on a pane: in front of it if there is room, and never below the terrace it is on.
func before(id: String) -> Vector2:
	var at := altar(id)
	var i: int = Levels.panes[id].island
	var level := height(at)
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		var p := at + Vector2(0, 1.1).rotated(turn)
		if _is_floor(i, p) and absf(height(p) - level) < 0.2:
			return p
	return at + Vector2(0, 1.1)


func _is_floor(i: int, p: Vector2) -> bool:
	var rows := _rows(i)
	var c := Vector2i((p / CELL).floor())
	return c.y >= rows.x and c.y < rows.y and absi(c.x) < HALF and _floors[i][(c.y - rows.x) * HALF * 2 + c.x + HALF] == 1


func scenery(i: int) -> Array:
	lay(i)
	return _scenery[i]


## Where the landmark stands, or null.
func mark(i: int) -> Variant:
	lay(i)
	return _marks.get(i)


func laid(i: int) -> bool:
	return _scenery.has(i)


func lay(i: int) -> void:
	if not laid(i):
		keep(i, plan(i))


## Takes over what "plan" worked out on another thread.
func keep(i: int, made: Dictionary) -> void:
	if laid(i):
		return
	_altars.merge(made.altars)
	_scenery[i] = made.scenery
	_floors[i] = made.floor
	if made.has("mark"):
		_marks[i] = made.mark


static func rim(island: int, angle: float) -> float:
	if RIMS.has(island):
		var at := fposmod(angle / TAU, 1.0) * 96
		return lerpf(RIMS[island][int(at) % 96], RIMS[island][(int(at) + 1) % 96], fmod(at, 1.0))
	var s := island * 1.7
	return SPOTS[island].r * (1.0 + 0.07 * sin(3 * angle + s) + 0.05 * sin(5 * angle + 2.1 * s) + 0.03 * sin(9 * angle - s))


## Straight edges from corner to corner. A corner is a step of 96 around the island, from the right by the front, and how far out it lies.
static func _rims() -> Dictionary:
	var out := {}
	for i: int in Drawings.OF:
		var corners: Array = Drawings.OF[i].get("rim", [])
		var line := PackedFloat32Array()
		line.resize(96 if corners else 0)
		for k in corners.size():
			var from: Vector2 = corners[k]
			var to: Vector2 = corners[(k + 1) % corners.size()]
			var steps := int(fposmod(to.x - from.x, 96))
			var wide := TAU * steps / 96
			for s in steps:
				var a := TAU * s / 96
				line[(int(from.x) + s) % 96] = sin(wide) / (sin(wide - a) / from.y + sin(a) / to.y)
		if line:
			out[i] = line
	return out


## The only island whose ground can lie this far along the journey.
func _near(z: float) -> int:
	var i := maxi(0, _here)
	while i > 0 and z > _edges[i - 1]:
		i -= 1
	while i < _edges.size() and z <= _edges[i]:
		i += 1
	_here = i
	return i


func island_at(p: Vector2) -> int:
	var i := _near(p.y)
	var d: Vector2 = p - SPOTS[i].at
	return i if d.length() < rim(i, d.angle()) else -1


func bridge_at(p: Vector2, width := BRIDGE_WIDTH) -> int:
	var i := _near(p.y)
	for b in range(maxi(0, i - 1), mini(bridges.size(), i + 1)):
		var q := Geometry2D.get_closest_point_to_segment(p, bridges[b][0], bridges[b][1])
		if p.distance_to(q) < width / 2:
			return b
	return -1


## Ground height, or -INF over open air.
func height(p: Vector2) -> float:
	var i := island_at(p)
	if i >= 0:
		return SPOTS[i].h + (plots[i].rise(p) if plots.has(i) else 0.0)
	var b := bridge_at(p, BRIDGE_WIDTH + 0.4)
	if b < 0:
		return -INF
	return bridge_height(b, p)


## The ground under the great window of an island.
func sill(i: int) -> float:
	return height(windows[i])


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


func _clear_of_bridges(i: int, p: Vector2, gap: float) -> bool:
	return (i == 0 or p.distance_to(bridges[i - 1][1]) >= gap) and (i == bridges.size() or p.distance_to(bridges[i][0]) >= gap)


func _clear_of(points: Array, p: Vector2, gap: float) -> bool:
	for q: Vector2 in points:
		if p.distance_to(q) < gap:
			return false
	return true


## Finds a place for everything on an island. Changes nothing, so any thread may call it.
func plan(i: int) -> Dictionary:
	if plots.has(i):
		return _plan_drawn(i)
	var altars := {}
	var out := {"altars": altars}
	var rng := RandomNumberGenerator.new()
	rng.seed = 4100 + i * 77
	var centre: Vector2 = SPOTS[i].at
	var r: float = SPOTS[i].r
	# The window faces the camera's resting side and leaves room behind it for a secret.
	var side := _side(i)
	var window := windows[i]
	var blocks: Array[Vector3] = []
	for k in range(-2, 3):
		blocks.append(Vector3(window.x + k * 0.8, window.y, 0.7))

	var hidden := Levels.hidden_ids(i)
	var taken: Array[Vector2] = []
	var nooks: Array[Vector2] = [window + Vector2(0.4, -2.3)]
	var back := centre + Vector2(-side * r * 0.72, r * 0.2)
	nooks.append(back)
	for k in hidden.size():
		altars[hidden[k]] = nooks[k]
		taken.append(nooks[k])

	var landmark: String = Isles.LIST[i].mark
	if MARKS.has(landmark):
		# Behind the middle, on the side away from the window.
		var spot := centre + Vector2(-side * r * 0.5, -r * 0.5)
		out.mark = spot
		taken.append(spot)
		blocks.append(Vector3(spot.x, spot.y, MARKS[landmark]))

	var props: Array = []
	if "house" in Isles.LIST[i].sights:
		# Houses need more room than the altars would leave them.
		for t: float in [PI + 0.35, -0.35, -PI / 2 + side * 0.25, PI + 0.95]:
			var p := centre + Vector2.from_angle(t) * (rim(i, t) - 2.5)
			if _clear_of_bridges(i, p, 4.2) and _clear_of(taken, p, 3.6) and p.distance_to(window) > 4.4:
				props.append({"kind": "house", "at": p, "size": 1.0, "turn": 0.0})
				taken.append(p)

	var ids := Levels.visible_ids(i)
	var spots: Array[Vector2] = []
	var gap := 3.2
	while spots.size() < ids.size():
		spots.clear()
		for _try in 900:
			var a := rng.randf() * TAU
			var p := centre + Vector2.from_angle(a) * sqrt(rng.randf()) * (rim(i, a) - 1.6)
			var before_window := absf(p.x - window.x) < 2.6 and p.y > window.y - 3.6 and p.y < window.y + 2.6
			if before_window or not _clear_of_bridges(i, p, 2.4) or not _clear_of(spots, p, gap) or not _clear_of(taken, p, 3.0):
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
		blocks.append(Vector3(p.x, p.y, 0.55))

	if hidden.size() > 1:
		# A stand of trees on the camera side covers the second secret.
		for o in [Vector2(-1.0, 1.7), Vector2(0.5, 2.0), Vector2(1.7, 1.2)]:
			props.append({"kind": "tree", "at": back + o, "size": 1.25, "turn": rng.randf() * TAU})
	var kinds: Array = Isles.LIST[i].sights.filter(func(k: String) -> bool: return k != "house")
	var spires := 0
	for _try in 420:
		var a := rng.randf() * TAU
		var p := centre + Vector2.from_angle(a) * sqrt(rng.randf()) * (rim(i, a) - 0.9)
		var kind: String = kinds[rng.randi() % kinds.size()]
		var tall := kind in TALL
		var ok := _clear_of_bridges(i, p, 2.6) and _clear_of(taken, p, 1.7) and p.distance_to(window) > 2.8 and p.distance_to(from) > 2.2
		for q: Dictionary in props:
			ok = ok and p.distance_to(q.at) > (2.9 if q.kind == "house" else 1.9 if tall else 1.2)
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
	out.scenery = props
	for q: Dictionary in props:
		blocks.append(Vector3(q.at.x, q.at.y, GIRTH[q.kind] * q.size))
	out.floor = _floor(i, blocks)
	return out


## The same for an island whose plot says where things go.
func _plan_drawn(i: int) -> Dictionary:
	var plot: Plot = plots[i]
	var altars := {}
	var blocks := plot.blocks()
	for part: Array in [[Levels.visible_ids(i), plot.drawn.altars], [Levels.hidden_ids(i), plot.drawn.nooks]]:
		for k in part[0].size():
			var p: Vector2 = plot.centre + part[1][k]
			altars[part[0][k]] = p
			blocks.append(Vector3(p.x, p.y, 0.55))
	for k in range(-2, 3):
		blocks.append(Vector3(windows[i].x + k * 0.8, windows[i].y, 0.7))
	var props: Array = []
	props.append_array(plot.woods)
	for t: Dictionary in plot.drawn.things:
		var p: Vector2 = plot.centre + t.at
		var prop := t.merged({"turn": fposmod(p.x * 2.7 + p.y, TAU)})
		prop.at = p
		props.append(prop)
		blocks.append(Vector3(p.x, p.y, GIRTH[t.kind] * t.size))
	return {"altars": altars, "scenery": props, "floor": _floor(i, blocks)}


## Rows of floor cells that belong to an island, up to the middle of its bridges.
func _rows(i: int) -> Vector2i:
	var r: float = SPOTS[i].r * 1.2
	var back: float = _edges[i - 1] if i > 0 else SPOTS[i].at.y + r
	var ahead: float = _edges[i] if i < _edges.size() else SPOTS[i].at.y - r
	return Vector2i(floori(ahead / CELL), floori(back / CELL))


func _floor(i: int, blocks: Array[Vector3]) -> PackedByteArray:
	var rows := _rows(i)
	var out := PackedByteArray()
	out.resize((rows.y - rows.x) * HALF * 2)
	var centre: Vector2 = SPOTS[i].at
	var r: float = SPOTS[i].r
	var span := ceili(r * 1.16 / CELL)
	var plot: Plot = plots.get(i)
	var inner: float = Array(RIMS[i]).min() - 0.5 if RIMS.has(i) else r * 0.85 - 0.5
	var mid := Vector2i((centre / CELL).floor())
	for y in range(maxi(rows.x, mid.y - span), mini(rows.y, mid.y + span + 1)):
		for x in range(maxi(-HALF, mid.x - span), mini(HALF, mid.x + span + 1)):
			var d := (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL - centre
			var far := d.length()
			if (far < inner or (far < r * 1.15 and far <= rim(i, d.angle()) - 0.5)) and (plot == null or plot.walkable(centre + d)):
				out[(y - rows.x) * HALF * 2 + x + HALF] = 1
	for b in blocks:
		var at := Vector2(b.x, b.y)
		var lo := Vector2i(((at - Vector2(b.z, b.z)) / CELL).floor())
		var hi := Vector2i(((at + Vector2(b.z, b.z)) / CELL).floor())
		for y in range(maxi(rows.x, lo.y), mini(rows.y, hi.y + 1)):
			for x in range(maxi(-HALF, lo.x), mini(HALF, hi.x + 1)):
				if ((Vector2(x, y) + Vector2(0.5, 0.5)) * CELL).distance_to(at) < b.z:
					out[(y - rows.x) * HALF * 2 + x + HALF] = 0
	return out


## Joins the floors of an island and its open neighbours into one map to walk on.
func stand_on(i: int, open: int) -> void:
	var first := maxi(0, i - 1)
	var last := maxi(i, mini(open - 1, i + 1))
	var rows := Vector2i(_rows(last).x, _rows(first).y)
	_grid.region = Rect2i(-HALF, rows.x, HALF * 2, rows.y - rows.x)
	_grid.update()
	_grid.fill_solid_region(_grid.region)
	for k in range(first, last + 1):
		lay(k)
		var floor_: PackedByteArray = _floors[k]
		var top := _rows(k).x
		var at := floor_.find(1)
		while at >= 0:
			_grid.set_point_solid(Vector2i(at % (HALF * 2) - HALF, top + at / (HALF * 2)), false)
			at = floor_.find(1, at + 1)
	for b in range(first, last):
		var box := Rect2(bridges[b][0], Vector2.ZERO).expand(bridges[b][1]).grow(1.5)
		var lo := Vector2i((box.position / CELL).floor())
		var hi := Vector2i((box.end / CELL).floor())
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, bridges[b][0], bridges[b][1])) < BRIDGE_WIDTH / 2 - 0.3:
					_grid.set_point_solid(Vector2i(x, y), false)


func _to_cell(p: Vector2) -> Vector2i:
	return Vector2i((p / CELL).floor()).clamp(_grid.region.position, _grid.region.end - Vector2i.ONE)


func _nearest_free(p: Vector2) -> Vector2i:
	var c := _to_cell(p)
	for ring in 9:
		var best := NOWHERE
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
		if best != NOWHERE:
			return best
	return NOWHERE


func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := _nearest_free(from)
	var b := _nearest_free(to)
	if a == NOWHERE or b == NOWHERE:
		return PackedVector2Array()
	var path := _grid.get_point_path(a, b, true)
	# He sets out from where he is. The nearest point of the grid may lie behind him.
	if not path.is_empty() and a == _to_cell(from):
		path[0] = from
	return _rounded(_straighten(path))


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


## Cuts the corners of a way into bends, where there is room.
func _rounded(path: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in path.size():
		if i == 0 or i == path.size() - 1:
			out.append(path[i])
			continue
		var from := path[i].move_toward(path[i - 1], minf(1.0, path[i].distance_to(path[i - 1]) / 2))
		var to := path[i].move_toward(path[i + 1], minf(1.0, path[i].distance_to(path[i + 1]) / 2))
		var bend := PackedVector2Array()
		for k in 7:
			bend.append(from.lerp(path[i], k / 6.0).lerp(path[i].lerp(to, k / 6.0), k / 6.0))
		var free := range(6).all(func(k: int) -> bool: return _clear_line(bend[k], bend[k + 1]))
		out.append_array(bend if free else PackedVector2Array([path[i]]))
	return out


func _clear_line(a: Vector2, b: Vector2) -> bool:
	var steps := ceili(a.distance_to(b) / 0.2)
	for k in steps + 1:
		if _grid.is_point_solid(_to_cell(a.lerp(b, float(k) / maxi(1, steps)))):
			return false
	return true


func can_stand(p: Vector2) -> bool:
	var c := Vector2i((p / CELL).floor())
	return _grid.region.has_point(c) and not _grid.is_point_solid(c)
