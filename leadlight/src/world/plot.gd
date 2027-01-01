class_name Plot
## An island drawn by hand in Drawings: its ground, its water, and where one can walk.
## Islands without a drawing are laid out by Atlas from a seed.

const HOUSE := 0.46  # metres to a unit of the village kit
const BUILT: Array[String] = ["houses", "halls", "forges", "ferris", "huts", "ships", "castles", "screens", "rosettes", "easels", "villas"]  # what stands on a rectangle
const DECK := 0.06  # how far a pier lies above the grass
const SUNK := 0.16  # how far the water lies below the grass

var island := 0
var centre := Vector2.ZERO
var drawn := {}
var terraces: Array = []  # {rise, edge} in world space, cut off at the rim
var stream: Array[Vector3] = []  # x, z and half width, closely spaced, up to the rim
var water := PackedVector2Array()
var lakes: Array[PackedVector2Array] = []  # shores in world space
var rinks: Array[PackedVector2Array] = []  # the same for ice that one can walk on
var woods: Array[Dictionary] = []  # trees that stand too close to walk between, as Atlas has its scenery
var clumps: Array[Dictionary] = []  # boulders and bushes that fill the edges


static func of(i: int) -> Plot:
	return Plot.new(i) if Drawings.OF.has(i) else null


func _init(i: int) -> void:
	island = i
	centre = Atlas.SPOTS[i].at
	drawn = Drawings.OF[i]
	if Quarters.OF.has(i):
		settle(Quarters.OF[i])
	var rim := outline(0.3)
	for t: Dictionary in part("terraces"):
		var edge := PackedVector2Array()
		for p: Vector2 in t.edge:
			edge.append(centre + p)
		if t.get("face") in ["tor", "cliff"]:
			edge = _ragged(edge, part("falls") if t.face == "cliff" else [])
		var pieces := Geometry2D.intersect_polygons(edge, rim)
		if t.get("face") in ["tor", "cliff"]:
			pieces = _trim(pieces)
		for piece in pieces:
			terraces.append({"rise": t.rise, "low": t.get("low", 0.0), "face": t.get("face", "stone"), "edge": piece})
	for g: Dictionary in part("groves"):
		_plant(g)
	_overgrow(Greenery.OF.get(i, {}))
	if drawn.has("stream"):
		_lay_stream(drawn.stream)
	for lake: Array in part("lakes"):
		lakes.append(_shore(lake))
	for rink: Array in part("rinks"):
		rinks.append(_shore(rink))


## Lets a quarter of the Old Town take the place of the wild trees and stones.
func settle(quarter: Dictionary) -> void:
	drawn = Drawings.OF[island].merged(quarter)
	drawn.groves = []
	drawn.things = drawn.things.filter(func(t: Dictionary) -> bool: return t.kind not in ["tree", "pine", "twisted", "blossom", "bush", "rose", "rock", "stone"])


## A smooth outline through a few points.
func _shore(marks: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in marks.size():
		for t in 4:
			out.append(centre + (marks[k] as Vector2).cubic_interpolate(marks[(k + 1) % marks.size()], marks[k - 1], marks[(k + 2) % marks.size()], t / 4.0))
	return out


func part(kind: String) -> Array:
	return drawn.get(kind, [])


## Takes off spurs too thin for rock, which the rim leaves where it cuts a crag at a slant.
func _trim(pieces: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for piece in pieces:
		var thin := range(piece.size()).any(func(k: int) -> bool:
			var a := piece[k - 1] - piece[k]
			var b := piece[(k + 1) % piece.size()] - piece[k]
			return absf(a.angle_to(b)) < 0.7)
		if not thin:
			out.append(piece)
			continue
		for core in Geometry2D.offset_polygon(piece, -0.35, Geometry2D.JOIN_MITER):
			out.append_array(Geometry2D.offset_polygon(core, 0.35, Geometry2D.JOIN_MITER))
	return out


## Breaks long sides into short ones, as rock does.
func _ragged(edge: PackedVector2Array, falls: Array) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + island
	var out := PackedVector2Array()
	for k in edge.size():
		var to := edge[(k + 1) % edge.size()]
		var n := maxi(1, roundi(edge[k].distance_to(to) / 1.25))
		var aside := (to - edge[k]).normalized().orthogonal()
		for j in n:
			var p := edge[k].lerp(to, float(j) / n)
			# Where a stair arrives or water falls, the edge stays where it was drawn.
			var held := part("stairs").any(func(s: Dictionary) -> bool: return p.distance_to(centre + s.top) < s.wide / 2 + 0.7)
			for f: Dictionary in falls:
				held = held or p.distance_to(centre + f.at) < f.wide / 2 + 0.5
			out.append(p + aside * (rng.randf_range(-0.38, 0.38) if j and not held else 0.0))
	return out


## Fills an outline with "n" trees, each as far from the others as a few tries allow.
func _plant(g: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + island * 31 + woods.size()
	var edge := PackedVector2Array(g.edge)
	var box := Rect2(edge[0], Vector2.ZERO)
	for p in edge:
		box = box.expand(p)
	var mine: Array[Vector2] = []
	for k: int in g.n:
		var best := Vector2.INF
		var far := -1.0
		for _try in 40:
			var p := box.position + Vector2(rng.randf(), rng.randf()) * box.size
			if not Geometry2D.is_point_in_polygon(p, edge) or p.length() > Atlas.rim(island, p.angle()) - 0.7 or _by(p, edge, 0.35, true):
				continue
			var near := 9.0
			for q in mine:
				near = minf(near, p.distance_to(q))
			if near > far:
				far = near
				best = p
		if far > 0.0:
			mine.append(best)
			woods.append({"kind": g.kinds[k % g.kinds.size()], "at": centre + best, "size": rng.randf_range(g.size.x, g.size.y), "turn": rng.randf() * TAU})


## Takes over the trees, boulders and bushes that were sown over the drawing: x, z and size of each by its kind.
func _overgrow(sown: Dictionary) -> void:
	for kind: String in sown:
		for s: Vector3 in sown[kind]:
			var one := {"kind": kind, "at": centre + Vector2(s.x, s.y), "size": s.z, "turn": fposmod(s.x * 5.3 + s.y * 2.1, TAU), "sown": true}
			(clumps if kind in Greenery.LOW else woods).append(one)


## The rim, or a line that keeps some distance to it.
func outline(inside: float, steps := 96) -> PackedVector2Array:
	var out := PackedVector2Array()
	for s in steps:
		var a := TAU * s / steps
		out.append(centre + Vector2.from_angle(a) * (Atlas.rim(island, a) - inside))
	return out


func _lay_stream(marks: Array) -> void:
	for k in marks.size() - 1:
		var before: Vector3 = marks[maxi(0, k - 1)]
		var after: Vector3 = marks[mini(marks.size() - 1, k + 2)]
		for t in 8:
			var p: Vector3 = (marks[k] as Vector3).cubic_interpolate(marks[k + 1], before, after, t / 8.0)
			var from_middle := Vector2(p.x, p.y)
			stream.append(Vector3(p.x + centre.x, p.y + centre.y, p.z))
			if from_middle.length() > Atlas.rim(island, from_middle.angle()):
				break
	var right := PackedVector2Array()
	for k in stream.size():
		var side := across(k) * stream[k].z
		var at := Vector2(stream[k].x, stream[k].y)
		water.append(at - side)
		right.append(at + side)
	right.reverse()
	water.append_array(right)


## Whether the stream ends in a lake and not at the rim.
func inland() -> bool:
	var end := Vector2(stream[-1].x, stream[-1].y) - centre
	return end.length() < Atlas.rim(island, end.angle()) - 1.0


## The direction from bank to bank.
func across(k: int) -> Vector2:
	var a := stream[maxi(0, k - 1)]
	var b := stream[mini(stream.size() - 1, k + 1)]
	return Vector2(b.x - a.x, b.y - a.y).normalized().orthogonal()


## Where a point lies on a flight of stairs or a footbridge: how far up it (0 to 1) and beside its middle.
func _on(p: Vector2, from: Vector2, to: Vector2) -> Vector2:
	var way := to - from
	var d := p - centre - from
	return Vector2(d.dot(way) / way.length_squared(), absf(d.dot(way.normalized().orthogonal())))


## How far the ground, a stair or a footbridge lies above the island.
func rise(p: Vector2) -> float:
	for s: Dictionary in part("stairs"):
		var on := _on(p, s.foot, s.top)
		if on.x > 0 and on.x <= 1.01 and on.y < s.wide / 2:
			return lerpf(s.get("low", 0.0), s.high, minf(on.x, 1.0))
	for c: Dictionary in part("piers"):
		var on := _on(p, c.from, c.to)
		if on.x > 0 and on.x < 1 and on.y < c.wide / 2:
			return DECK
	for c: Dictionary in part("crossings"):
		var on := _on(p, c.from, c.to)
		if on.x > 0 and on.x < 1 and on.y < c.wide / 2:
			return DECK if c.get("flat", false) else arch(on.x)
	var most := 0.0
	for t: Dictionary in terraces:
		if t.rise > most and Geometry2D.is_point_in_polygon(p, t.edge):
			most = t.rise
	return most


static func arch(t: float) -> float:
	return 0.42 * sin(PI * t)


func wet(p: Vector2, more := 0.0) -> bool:
	for q: Dictionary in part("pools"):
		if p.distance_to(centre + q.at) < q.r + more:
			return true
	for m: Dictionary in part("moats"):
		if absf(p.distance_to(centre + m.at) - m.r) < m.wide / 2 + more:
			return true
	for b: Dictionary in part("basins"):
		var d: Vector2 = (p - centre - b.at).abs() - b.size / 2
		if maxf(d.x, d.y) < more:
			return true
	for shore in lakes:
		if Geometry2D.is_point_in_polygon(p, shore) or (more > 0 and _by(p, shore, more, true)):
			return true
	if water.is_empty():
		return false
	return Geometry2D.is_point_in_polygon(p, water) or (more > 0 and _by(p, water, more, true))


## On ice, or closer to it than "more".
func iced(p: Vector2, more := 0.0) -> bool:
	return rinks.any(func(shore: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, shore) or (more > 0 and _by(p, shore, more, true)))


func _by(p: Vector2, line: PackedVector2Array, gap: float, closed: bool) -> bool:
	for k in line.size() if closed else line.size() - 1:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[k], line[(k + 1) % line.size()])) < gap:
			return true
	return false


## Half the ground a building takes up, in metres.
static func half(h: Dictionary) -> Vector2:
	if h.has("span"):
		return h.span / 2
	return Vector2(h.size) * HOUSE + Vector2(0.12, 0.12)


func in_house(p: Vector2, more := 0.0) -> bool:
	for kind in BUILT:
		for h: Dictionary in part(kind):
			var d: Vector2 = (p - centre - h.at).rotated(h.turn).abs()
			var most := half(h) + Vector2(more, more)
			if d.x < most.x and d.y < most.y:
				return true
	return false


## On a stair or a footbridge, a little beyond both ends of it.
func _on_steps(p: Vector2, narrower: float) -> bool:
	for kind: Array in [["stairs", "foot", "top"], ["crossings", "from", "to"], ["piers", "from", "to"]]:
		for s: Dictionary in part(kind[0]):
			var on := _on(p, s[kind[1]], s[kind[2]])
			var past: float = 0.6 / (s[kind[2]] as Vector2).distance_to(s[kind[1]])
			if on.x > -past and on.x < (1 - past if kind[0] == "piers" else 1 + past) and on.y < s.wide / 2 - narrower:
				return true
	return false


## What the stairs, footbridges and streets here are made of, or "" off them.
func floor_at(p: Vector2) -> String:
	for kind: Array in [["stairs", "foot", "top", "stone"], ["crossings", "from", "to", "stone"], ["piers", "from", "to", "wood"]]:
		for s: Dictionary in part(kind[0]):
			var on := _on(p, s[kind[1]], s[kind[2]])
			if on.x > 0 and on.x < 1 and on.y < s.wide / 2:
				return "wood" if s.get("flat", false) else kind[3]  # a flat footbridge is a pier
	return "stone" if paved(p) < 0.0 else ""


func in_nave(p: Vector2, more: float) -> bool:
	for n: Dictionary in part("naves"):
		var d: Vector2 = p - centre - n.at
		if absf(d.x) < n.wide + more and d.y < more and d.y > -n.long - more:
			return true
	return false


## Whether a person can stand here, as far as the drawing goes.
func walkable(p: Vector2) -> bool:
	if _on_steps(p, 0.3):
		return true
	if _on_steps(p, -0.3) or wet(p, 0.3) or in_house(p, 0.25) or in_nave(p, 0.4):
		return false
	for t: Dictionary in terraces:
		var tor: bool = t.face == "tor"
		var below: bool = t.face == "cliff" and not Geometry2D.is_point_in_polygon(p, t.edge)
		if _by(p, t.edge, 0.95 if tor or below else 0.45, true) or (tor and Geometry2D.is_point_in_polygon(p, t.edge)):
			return false
	for g: Dictionary in part("groves"):
		if Geometry2D.is_point_in_polygon(p - centre, PackedVector2Array(g.edge)):
			return false
	for kind: Array in [["walls", 0.4], ["yards", 0.4], ["parapets", 0.45], ["fences", 0.3], ["hedges", 0.45], ["pales", 0.35], ["cloisters", 0.45], ["rails", 0.35], ["ramparts", 0.5], ["drifts", 0.55]]:
		for line: Array in part(kind[0]):
			for k in line.size() - 1:
				if p.distance_to(centre + Geometry2D.get_closest_point_to_segment(p - centre, line[k], line[k + 1])) < kind[1]:
					return false
	return true


## Whether grass and flowers may grow here.
func grows(p: Vector2) -> bool:
	if _on_steps(p, -0.2) or wet(p, 0.12) or iced(p, 0.2) or in_house(p) or in_nave(p, 0.1):
		return false
	for t: Dictionary in terraces:
		if _by(p, t.edge, 0.22, true):
			return false
	return paved(p) > 0.05


## Metres to the closest square or street, less than 0 on it. A street has a second end, "to".
func paved(p: Vector2) -> float:
	var near := 2.0
	for c: Dictionary in part("paved"):
		near = minf(near, (p - centre).distance_to(Geometry2D.get_closest_point_to_segment(p - centre, c.at, c.get("to", c.at))) - c.r)
	return near


## Every way as [from, to] in world space.
func ways() -> Array:
	var out: Array = []
	for line: Array in part("ways"):
		for k in line.size() - 1:
			out.append([centre + line[k], centre + line[k + 1]])
	return out


## Where the pillars of an aqueduct stand.
func piers_of(q: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var n := roundi(q.from.distance_to(q.to) / 2.2)
	for k in n + 1:
		out.append(centre + q.from.lerp(q.to, float(k) / n))
	return out


## A ring of fallen blocks, open wherever a way or water passes: x, z and size of each.
func ring_of(g: Dictionary) -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 500 + island
	var out: Array[Vector3] = []
	for k: int in g.n:
		var size := rng.randf_range(g.size.x, g.size.y)
		var p: Vector2 = centre + g.at + Vector2.from_angle(TAU * (k + rng.randf_range(-0.2, 0.2)) / g.n) * (g.r + rng.randf_range(-0.35, 0.35))
		var free := not wet(p, size) and not _on_steps(p, -size) and p.distance_to(centre) < Atlas.rim(island, (p - centre).angle()) - size * 0.6
		for t: Dictionary in terraces:
			free = free and not Geometry2D.is_point_in_polygon(p, t.edge) and not _by(p, t.edge, size + 0.2, true)
		for w: Array in ways():
			free = free and p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) > size * 0.7 + 0.9
		if free:
			out.append(Vector3(p.x, p.y, size))
	return out


## Where the stones of a ring stand, from its middle. "turn" is how far on the first one is, in steps.
static func stones_of(g: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for k: int in g.n:
		out.append(g.at + Vector2.from_angle(TAU * (k + g.get("turn", 0.5)) / g.n) * g.r)
	return out


## Circles nobody can walk through, as (x, z, radius).
func blocks() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for g: Dictionary in part("gates") + part("arbours"):
		for side: int in [-1, 1]:
			var foot: Vector2 = centre + g.at + Vector2(side * 0.95, 0).rotated(-g.turn)
			out.append(Vector3(foot.x, foot.y, 0.4))
	for kind: Array in [["stalls", 0.8], ["beds", 0.5], ["fountains", 1.3], ["orreries", 0.9], ["lookouts", 1.0], ["carousels", 2.3], ["cranes", 1.2]]:
		for each: Dictionary in part(kind[0]):
			out.append(Vector3(centre.x + each.at.x, centre.y + each.at.y, kind[1]))
	for s: Vector3 in part("solid"):
		out.append(Vector3(centre.x + s.x, centre.y + s.y, s.z))
	for kind: Array in [["tents", 0.15], ["scaffolds", 0.75], ["mounds", 0.1], ["turrets", 0.3], ["igloos", 0.15], ["dunes", -0.1]]:
		for each: Dictionary in part(kind[0]):
			out.append(Vector3(centre.x + each.at.x, centre.y + each.at.y, each.r + kind[1]))
	for g: Dictionary in part("igloos"):
		var door: Vector2 = centre + g.at + Vector2(0, g.r + 0.3).rotated(-g.turn)
		out.append(Vector3(door.x, door.y, 0.75))
	for c: Dictionary in part("crucibles"):
		for foot: Vector3 in [Vector3(0, 0, 1.2), Vector3(0, 1.55, 1.2)]:
			var on: Vector2 = centre + c.at + Vector2(foot.x, foot.y).rotated(-c.turn)
			out.append(Vector3(on.x, on.y, foot.z))
	for g: Dictionary in part("ribs"):
		for side: int in [-1, 1]:
			var foot: Vector2 = centre + g.at + Vector2(side * g.half, 0).rotated(-g.turn)
			out.append(Vector3(foot.x, foot.y, 0.55))
	for g: Dictionary in part("arches"):
		for side: int in [-1, 1]:
			var foot: Vector2 = centre + g.at + Vector2(side * 2.1, 0).rotated(-g.turn)
			out.append(Vector3(foot.x, foot.y, 0.95))
	for q: Dictionary in part("aqueducts"):
		for foot: Vector2 in piers_of(q):
			out.append(Vector3(foot.x, foot.y, 0.5))
	for g: Dictionary in part("garlands"):
		for foot: Vector2 in [g.from, g.to]:
			out.append(Vector3(centre.x + foot.x, centre.y + foot.y, 0.2))
	for t: Dictionary in part("toadhouses"):
		out.append(Vector3(centre.x + t.at.x, centre.y + t.at.y, t.r * 1.05))
	for g: Dictionary in part("henges"):
		for foot in stones_of(g):
			out.append(Vector3(centre.x + foot.x, centre.y + foot.y, 1.25 if g.get("great", false) else 0.5))
	for g: Dictionary in part("slabs"):
		for s in ring_of(g):
			out.append(Vector3(s.x, s.y, s.z * 0.62))
	for m: Dictionary in part("marks"):
		out.append(Vector3(centre.x + m.at.x, centre.y + m.at.y, Atlas.MARKS[m.kind]))
	for t in woods + clumps:
		if t.has("sown"):
			out.append(Vector3(t.at.x, t.at.y, maxf(0.0 if t.kind in Greenery.LOW else 0.5, t.size * 0.62)))
	return out
