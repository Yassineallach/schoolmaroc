extends Node
## Does the work of sow.gd, as autoloads are only there for nodes.

var a := Atlas.new()
var i := 0
var c := Vector2.ZERO
var p: Plot
var rng := RandomNumberGenerator.new()
var firm: Array[Vector3] = []  # ground that has to stay free: x, z, radius
var sown := {}
var spots: Array[Vector3] = []  # what was sown so far
var hidden := {}
var quarter := {}  # the houses that settle.gd is about to add
var grown := 1.0  # young trees are smaller
var sights: Array[Vector3] = []  # landmarks no tree may cover: x, z and how high to look

const PLAIN: Array[String] = ["ways", "terraces", "stairs", "shafts", "rubble", "islets", "groves", "paved", "walls", "villas", "yards", "parapets", "rocks", "fences", "gates", "piers", "rinks", "solid", "hedges", "garlands", "pales", "ramparts", "rails", "drifts", "stream", "crossings", "lakes", "greens", "vistas"]


func _ready() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var out := FileAccess.open(args[0], FileAccess.WRITE)
	for n in range(1, args.size()):
		i = int(args[n])
		_sow()
		var parts: Array = []
		for kind: String in sown:
			if sown[kind]:
				parts.append("\"%s\": [%s]" % [kind, ", ".join(sown[kind].map(func(s: Vector3) -> String: return "Vector3(%s, %s, %s)" % [snappedf(s.x, 0.1), snappedf(s.y, 0.1), snappedf(s.z, 0.01)]))])
		out.store_line("\t%d: {%s}," % [i, ", ".join(parts)])
		print(i, " ", Isles.LIST[i].name, " ", ", ".join(sown.keys().map(func(k: String) -> String: return "%s %d" % [k, sown[k].size()])))
	out.close()
	get_tree().quit()


func _sow() -> void:
	rng.seed = 5200 + i
	c = Atlas.SPOTS[i].at
	sown = {}
	spots = []
	hidden = {}
	p = _plot()
	firm = _firm()
	_lay()
	_look()
	for id: String in Levels.visible_ids(i):
		if not _seen(a.altar(id), 4.0):
			hidden[id] = true
	var r: float = Atlas.SPOTS[i].r
	var small := r < 14
	_batch(_edge.bind(), 5)
	for _k in 20 if small else 32:
		_batch(_wood.bind(), 2)
	grown = 0.68
	for _k in 18 if small else 28:
		_batch(_wood.bind(), 1)
	grown = 1.0
	for _k in 5 if small else (16 if Town.on(i) else 8):
		_batch(_strew.bind(), 1)


## Keeps what "make" sows only if everyone can still get everywhere.
func _batch(make: Callable, tries: int) -> void:
	for _t in tries:
		var was := sown.duplicate(true)
		var had := spots.duplicate()
		make.call()
		if sown == was:
			continue
		if _sound():
			return
		sown = was
		spots = had


func _add(kind: String, at: Vector2, size: float) -> void:
	# Rounded as it will be printed, so that the checks see what the game gets.
	at = at.snappedf(0.1)
	size = snappedf(size, 0.01)
	sown.get_or_add(kind, []).append(Vector3(at.x, at.y, size))
	spots.append(Vector3(at.x, at.y, size * (0.75 if kind in Greenery.LOW else 0.5)))


## The plot with what was sown so far, and nothing of what the game holds now.
func _plot() -> Plot:
	var out := Plot.new(i)
	if not quarter.is_empty():
		out.settle(quarter)
	out.clumps = out.clumps.filter(func(t: Dictionary) -> bool: return not t.has("sown"))
	out.woods = out.woods.filter(func(t: Dictionary) -> bool: return not t.has("sown"))
	out._overgrow(sown)
	return out


func _lay() -> void:
	p = _plot()
	a.plots[i] = p
	for part: Dictionary in [a._scenery, a._floors]:
		part.erase(i)
	for id: String in Levels.by_island[i]:
		a._altars.erase(id)
	a.lay(i)
	a.stand_on(i, 40)


func _firm() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var add := func(q: Vector2, w: float) -> void: out.append(Vector3(q.x, q.y, w))
	for q: Vector2 in p.drawn.altars + p.drawn.nooks:
		add.call(q, 0.95)
		add.call(q + Vector2(0, 1.0), 0.7)
	for k in range(-2, 3):
		add.call(p.drawn.window + Vector2(k * 1.1, 0), 0.8)
		add.call(p.drawn.window + Vector2(k * 0.7, 2.0), 0.7)
	for b in p.blocks():
		add.call(Vector2(b.x, b.y) - c, b.z)
	for w: Array in p.ways():
		var n := ceili((w[0] as Vector2).distance_to(w[1]) / 0.5)
		for k in n + 1:
			add.call((w[0] as Vector2).lerp(w[1], float(k) / n) - c, 0.95)
	for kind: String in Plot.BUILT:
		for h: Dictionary in p.part(kind):
			var half := Plot.half(h)
			for x in range(-3, 4):
				for y in range(-3, 4):
					add.call(h.at + Vector2(half.x * x / 3, half.y * y / 3).rotated(-h.turn), 0.4)
	for n: Dictionary in p.part("naves"):
		for x in range(-3, 4):
			for y in 8:
				add.call(n.at + Vector2(n.wide * x / 3, -n.long * y / 7), 0.7)
	for kind: String in ["walls", "yards", "parapets", "fences", "hedges", "pales", "cloisters", "rails", "ramparts", "drifts"]:
		for line: Array in p.part(kind):
			for k in line.size() - 1:
				for t in 13:
					add.call((line[k] as Vector2).lerp(line[k + 1], t / 12.0), 0.25)
	for kind: Array in [["stairs", "foot", "top"], ["crossings", "from", "to"], ["piers", "from", "to"], ["garlands", "from", "to"], ["aqueducts", "from", "to"]]:
		for s: Dictionary in p.part(kind[0]):
			var way: Vector2 = (s[kind[2]] as Vector2) - s[kind[1]]
			for t in range(-1, 9):
				add.call(s[kind[1]] + way * t / 7.0, (s.wide / 2 if s.has("wide") else 0.5) + 0.25)
	for kind: String in ["pools", "moats", "basins", "compasses", "mosaics", "icefalls", "falls", "sluices", "wheels", "boats", "waders", "ferries", "marks", "henges", "tents", "carousels", "mounds", "turrets", "igloos", "dunes", "crucibles", "scaffolds", "lookouts", "easels", "ribs", "arches", "spouts"]:
		for e: Variant in p.part(kind):
			if e is Dictionary and e.has("at"):
				var wide: float = e.r if e.get("r") is float else 1.2
				add.call(e.at, wide + 0.4)
	for g: Dictionary in p.part("greens"):  # lawns that stay open
		add.call(g.at, g.r)
	for t: Dictionary in p.drawn.things:
		add.call(t.at, Atlas.GIRTH[t.kind] * t.size * 0.8)
	for t in p.woods:
		add.call(t.at - c, 0.5)
	return out


## Whether something this wide can stand here, on level and dry ground.
func _free(at: Vector2, wide: float, gap := 0.85) -> bool:
	if at.length() > Atlas.rim(i, at.angle()) - minf(0.55, wide * 0.7):
		return false
	for f in firm:
		if at.distance_to(Vector2(f.x, f.y)) < f.z + wide + 0.1:
			return false
	for s in spots:
		if at.distance_to(Vector2(s.x, s.y)) < (s.z + wide) * gap:
			return false
	var q := c + at
	if p.wet(q, wide * 0.6) or p.iced(q, wide * 0.6) or p.paved(q) < wide * 0.7:
		return false
	for t: Dictionary in p.terraces:
		if p._by(q, t.edge, wide * 0.7 + 0.15, true):
			return false
	return true


func _gate(angle: float, near: float) -> bool:
	for d: int in [-1, 1]:
		if i + d >= 0 and i + d < Atlas.SPOTS.size() and absf(angle_difference((Atlas.SPOTS[i + d].at - c).angle(), angle)) < near:
			return true
	return false


## Boulders and bushes along the rim and under the terraces, in runs of one kind.
func _edge() -> void:
	var angle := rng.randf()
	var end := angle + TAU
	var run := 0
	var kind := "bush"
	while angle < end:
		if run <= 0:
			kind = ["boulder", "boulder", "bush", "bush", "dome", "rose", ""][rng.randi() % 7]
			run = rng.randi_range(2, 5)
		run -= 1
		var size := rng.randf_range(0.5, 0.95) if kind == "boulder" else rng.randf_range(0.55, 0.95)
		var at := Vector2.from_angle(angle) * (Atlas.rim(i, angle) - rng.randf_range(0.5, 1.0))
		if kind and not _gate(angle, 0.17) and _free(at, size * 0.6, 0.7) and _stands(at, 1.0):
			_add(kind, at, size)
		angle += size * rng.randf_range(1.0, 1.7) / at.length()
	for t: Dictionary in p.terraces:
		var edge: PackedVector2Array = t.edge
		var turning := 1.0 if Geometry2D.is_polygon_clockwise(edge) else -1.0
		for k in edge.size():
			var to := edge[(k + 1) % edge.size()]
			var out := (to - edge[k]).normalized().orthogonal() * -turning
			for j in maxi(1, roundi(edge[k].distance_to(to) / 1.3)):
				var size := rng.randf_range(0.45, 0.8)
				var at := edge[k].lerp(to, rng.randf()) - c + out * (size * 0.45 + 0.2) * (1.0 if rng.randf() < 0.7 else -1.4)
				if rng.randf() < 0.6 and _free(at, size * 0.55, 0.7) and _stands(at, 1.0):
					_add(["bush", "boulder", "dome", "rose"][rng.randi() % 4], at, size)


## The trees that suit the island.
func _kinds() -> Array:
	if Isles.LIST[i].look == "sand":
		return ["palm"]
	var out: Array = (Isles.LIST[i].sights as Array).filter(func(k: String) -> bool: return k in ["tree", "pine", "twisted", "blossom"])
	if Isles.look(i).get("snow", false):
		return ["pine", "pine", "pine"] + out
	return ["tree", "tree"] + out


## One wood: trees close together, with bushes at their feet.
func _wood() -> void:
	var angle := rng.randf() * TAU
	var mid := Vector2.from_angle(angle) * (Atlas.rim(i, angle) * rng.randf_range(0.45, 1.0))
	var wide := rng.randf_range(2.0, 4.2)
	var kinds := _kinds()
	var kind: String = kinds[rng.randi() % kinds.size()]
	for _k in 34:
		var at := mid + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * wide
		var size := rng.randf_range(0.75, 1.25) * grown
		if not _free(at, maxf(0.5, 0.62 * size), 1.25) or _gate(at.angle(), 0.12) or not _stands(at, 4.0 * size):
			continue
		_add(kind if rng.randf() < 0.85 else kinds[rng.randi() % kinds.size()], at, size)
		for _b in 2:
			var by := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.9, 1.5)
			var low := rng.randf_range(0.45, 0.75)
			if rng.randf() < 0.5 and _free(by, low * 0.6, 0.6) and _stands(by, 1.0):
				_add("bush" if rng.randf() < 0.5 else "dome", by, low)


## A few bushes and stones in the open and beside what stands there.
func _strew() -> void:
	for _k in 60:
		var angle := rng.randf() * TAU
		var at := Vector2.from_angle(angle) * Atlas.rim(i, angle) * sqrt(rng.randf())
		if rng.randf() < 0.6:
			var by := firm[rng.randi() % firm.size()]
			at = Vector2(by.x, by.y) + Vector2.from_angle(angle) * (by.z + 0.5)
		var size := rng.randf_range(0.4, 0.8)
		if _free(at, size * 0.6, 0.65) and _stands(at, 1.0):
			var kind: String = ["bush", "dome", "rose", "boulder"][rng.randi() % 4]
			if Town.on(i) and rng.randf() < 0.55:
				kind = "rose" if rng.randf() < 0.4 else "cypress"
			if kind == "cypress" and not _stands(at, 1.9 * size + 0.3):
				continue
			_add(kind, at, size)
			if spots.size() % 4 == 0:
				return


## Whether something "tall" may stand here without hiding a pane, the window or a way behind it.
func _stands(at: Vector2, tall: float) -> bool:
	var top := a.height(c + at)
	if top == -INF:
		return false
	top += tall
	var half := 1.35 if tall > 2 else 0.7
	if tall > 2 and "palm" in _kinds():
		half = 2.6
	for id: String in Levels.visible_ids(i):
		if not hidden.has(id) and _hides(at, top, a.altar(id) - c, 0.9, half):
			return false
	if tall < 2:
		return true
	for x in range(-2, 3):
		if _hides(at, top, p.drawn.window + Vector2(x * 0.8, 0), 1.2, half):
			return false
	for s in sights:
		if _hides(at, top, Vector2(s.x, s.y), s.z, half):
			return false
	for w: Array in p.ways():
		var n := ceili((w[0] as Vector2).distance_to(w[1]) / 0.8)
		for k in n + 1:
			if _hides(at, top, (w[0] as Vector2).lerp(w[1], float(k) / n) - c, 0.8, half * 0.6):
				return false
	return true


## The camera looks from the front, 0.72 down.
func _hides(at: Vector2, top: float, what: Vector2, above: float, half: float) -> bool:
	return at.y > what.y and absf(at.x - what.x) < half and top > a.height(c + what) + above + (at.y - what.y) * tan(0.72)


func _look() -> void:
	sights = []
	for kind: String in p.drawn:
		if kind in PLAIN or p.drawn[kind] is not Array:
			continue
		for e: Variant in p.drawn[kind]:
			if e is Dictionary and e.has("at") and e.at is Vector2 and e.get("kind", "") not in ["tree", "pine", "twisted", "blossom", "bush", "stone", "lamp", "goods"]:
				var wide: float = maxf(1.0, e.r if e.get("r") is float else 1.0)
				for x: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
					sights.append(Vector3(e.at.x + x * wide, e.at.y, 1.2 if kind != "houses" else 2.4))


func _seen(at: Vector2, tall: float) -> bool:
	for k in range(1, 46):
		var q := at + Vector2(0, k * 0.3)
		var up := a.height(at) + 1.0 + k * 0.3 * tan(0.72)
		if a.height(q) > up:
			return false
		for t: Dictionary in p.woods:
			if absf(q.y - t.at.y) < 0.16 and absf(q.x - t.at.x) < t.size * 1.1 and up < a.height(t.at) + tall * t.size:
				return false
	return true


func _sound() -> bool:
	_lay()
	var from := a.entry(i)
	for id: String in Levels.by_island[i]:
		var at := a.altar(id)
		var way := a.route(from, a.before(id))
		if way.is_empty() or way[-1].distance_to(at) > 2.15 or absf(a.height(way[-1]) - a.height(at)) > 0.29:
			return false
		if not hidden.has(id) and id in Levels.visible_ids(i) and not _seen(at, 4.0):
			return false
	var window := a.route(from, a.windows[i] + Vector2(0, 2.0))
	if window.is_empty() or window[-1].distance_to(a.windows[i]) > 3.45:
		return false
	if i + 1 < Atlas.SPOTS.size():
		var over := a.route(from, a.entry(i + 1))
		return not over.is_empty() and over[-1].distance_to(a.entry(i + 1)) < 1.45
	return true
