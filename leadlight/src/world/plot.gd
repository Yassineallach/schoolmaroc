class_name Plot
## An island drawn by hand: raised ground, a stream, houses and squares, in metres from its middle.
## Islands without a drawing are laid out by Atlas from a seed.

const DRAWN := {
	0: {
		"window": Vector2(-2.7, -5.9),
		"altars": [Vector2(1.5, 5.9), Vector2(-4.4, 3.5), Vector2(4.6, 1.5), Vector2(4.5, -2.7), Vector2(0.0, -3.5)],
		"nooks": [Vector2(-2.3, -8.1)],
		"terraces": [{"rise": 1.4, "edge": [Vector2(-14, -14), Vector2(1.1, -14), Vector2(1.3, -4.6), Vector2(1.0, -1.5), Vector2(-6.4, -1.5), Vector2(-14, -2.8)]}],
		"stairs": [{"foot": Vector2(-2.7, 0.5), "top": Vector2(-2.7, -1.5), "wide": 2.0}],
		# Places along the stream, and how far it reaches to both sides there.
		"stream": [Vector3(0.0, -1.35, 0.55), Vector3(-0.05, -0.1, 1.05), Vector3(0.9, 1.5, 0.6), Vector3(2.6, 3.0, 0.5), Vector3(4.4, 4.5, 0.6), Vector3(6.0, 7.2, 0.8), Vector3(7.2, 10.2, 0.85)],
		"spout": Vector2(0.0, -1.5),
		"crossings": [{"from": Vector2(0.95, 3.35), "to": Vector2(2.85, 1.3), "wide": 1.5}],
		"ways": [[Vector2(0, 6.6), Vector2(-0.2, 4.6), Vector2(0.95, 3.35)], [Vector2(2.85, 1.3), Vector2(3.1, -0.4), Vector2(2.7, -4.2), Vector2(2.6, -9.2)],
				[Vector2(-0.2, 4.6), Vector2(-2.2, 2.6), Vector2(-2.7, 0.5)], [Vector2(-2.7, -1.7), Vector2(-2.7, -3.8)]],
		"paved": [{"at": Vector2(4.2, -0.7), "r": 2.5}, {"at": Vector2(-2.9, 1.5), "r": 1.5}],
		"houses": [
			{"at": Vector2(-6.6, 1.5), "turn": 0.35, "size": Vector2i(2, 2), "floors": ["brick"], "tint": "fff6e8", "chimney": true},
			{"at": Vector2(-7.0, -4.1), "turn": 0.25, "size": Vector2i(2, 2), "floors": ["brick", "plaster"], "tint": "ffe2b8", "roof": "d9b7a6", "chimney": true},
			{"at": Vector2(6.1, -5.2), "turn": -0.7, "size": Vector2i(2, 3), "floors": ["brick", "plaster"], "tint": "fff4e2", "chimney": true, "dormer": true},
			{"at": Vector2(7.7, -1.9), "turn": -1.35, "size": Vector2i(2, 2), "floors": ["plaster", "timber", "plaster"], "tint": "f2c9a8", "roof": "c9a7b0", "chimney": true},
			{"at": Vector2(7.7, 1.4), "turn": -1.75, "size": Vector2i(2, 3), "floors": ["brick", "timber"], "tint": "dfe8e2", "dormer": true, "chimney": true},
		],
		"gates": [{"at": Vector2(2.65, -6.9), "turn": 0.0}],
		"walls": [[Vector2(1.45, -6.9), Vector2(1.2, -6.9)], [Vector2(3.85, -6.9), Vector2(4.9, -6.5)], [Vector2(-4.6, 8.0), Vector2(-3.0, 8.75), Vector2(-1.3, 9.2)], [Vector2(0.6, 9.3), Vector2(2.4, 9.0), Vector2(4.0, 8.3)]],
		"fences": [[Vector2(-7.6, 5.1), Vector2(-5.4, 4.7)], [Vector2(-7.6, 5.1), Vector2(-7.1, 6.6)], [Vector2(-7.1, 6.6), Vector2(-5.0, 6.8)]],
		"beds": [{"at": Vector2(-6.4, 5.5), "turn": -0.1}, {"at": Vector2(-6.2, 6.2), "turn": -0.05}],
		"stalls": [{"at": Vector2(5.5, -0.6), "turn": -1.3}],
		"things": [
			{"kind": "tree", "at": Vector2(7.9, 4.3), "size": 1.15}, {"kind": "tree", "at": Vector2(-8.6, 3.4), "size": 0.95}, {"kind": "blossom", "at": Vector2(-0.1, -7.2), "size": 1.0},
			{"kind": "tree", "at": Vector2(-5.2, -7.9), "size": 1.1}, {"kind": "tree", "at": Vector2(4.6, -8.2), "size": 0.8}, {"kind": "blossom", "at": Vector2(-3.2, 6.9), "size": 0.85},
			{"kind": "lamp", "at": Vector2(-1.5, 2.6), "size": 1.0}, {"kind": "lamp", "at": Vector2(3.45, 2.35), "size": 1.0}, {"kind": "lamp", "at": Vector2(3.9, -4.9), "size": 1.0}, {"kind": "lamp", "at": Vector2(-4.2, -0.4), "size": 1.0},
			{"kind": "goods", "at": Vector2(-5.2, 1.0), "size": 0.95}, {"kind": "goods", "at": Vector2(5.9, 3.0), "size": 0.9}, {"kind": "wagon", "at": Vector2(6.9, 5.2), "size": 1.0, "turn": 0.5},
			{"kind": "bush", "at": Vector2(-5.5, -0.6), "size": 0.9}, {"kind": "bush", "at": Vector2(1.9, -1.3), "size": 0.8}, {"kind": "bush", "at": Vector2(-8.6, -0.6), "size": 1.0}, {"kind": "bush", "at": Vector2(8.6, 3.2), "size": 0.9},
			{"kind": "rose", "at": Vector2(-1.2, 7.3), "size": 0.9}, {"kind": "rose", "at": Vector2(-5.6, -2.5), "size": 0.8}, {"kind": "rose", "at": Vector2(3.4, 7.2), "size": 0.8}, {"kind": "bush", "at": Vector2(5.0, -7.0), "size": 0.9},
			{"kind": "rock", "at": Vector2(1.9, 0.1), "size": 0.7}, {"kind": "rock", "at": Vector2(3.4, 4.9), "size": 0.8}, {"kind": "rock", "at": Vector2(8.3, 5.6), "size": 0.9}, {"kind": "rock", "at": Vector2(4.4, 6.9), "size": 0.8},
		],
	},
}
const HOUSE := 0.46  # metres to a unit of the village kit
const SUNK := 0.16  # how far the water lies below the grass

var island := 0
var centre := Vector2.ZERO
var drawn := {}
var terraces: Array = []  # {rise, edge} in world space, cut off at the rim
var stream: Array[Vector3] = []  # x, z and half width, closely spaced, up to the rim
var water := PackedVector2Array()


static func of(i: int) -> Plot:
	return Plot.new(i) if DRAWN.has(i) else null


func _init(i: int) -> void:
	island = i
	centre = Atlas.SPOTS[i].at
	drawn = DRAWN[i]
	var rim := outline(0.3)
	for t: Dictionary in drawn.terraces:
		var edge := PackedVector2Array()
		for p: Vector2 in t.edge:
			edge.append(centre + p)
		for part in Geometry2D.intersect_polygons(edge, rim):
			terraces.append({"rise": t.rise, "edge": part})
	_lay_stream(drawn.stream)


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
	for t: Dictionary in terraces:
		if Geometry2D.is_point_in_polygon(p, t.edge):
			return t.rise
	for s: Dictionary in drawn.stairs:
		var on := _on(p, s.foot, s.top)
		if on.x > 0 and on.x <= 1.01 and on.y < s.wide / 2:
			return terraces[0].rise * on.x
	for c: Dictionary in drawn.crossings:
		var on := _on(p, c.from, c.to)
		if on.x > 0 and on.x < 1 and on.y < c.wide / 2:
			return arch(on.x)
	return 0.0


static func arch(t: float) -> float:
	return 0.42 * sin(PI * t)


func wet(p: Vector2, more := 0.0) -> bool:
	if Geometry2D.is_point_in_polygon(p, water):
		return true
	return more > 0 and _by(p, water, more, true)


func _by(p: Vector2, line: PackedVector2Array, gap: float, closed: bool) -> bool:
	for k in line.size() if closed else line.size() - 1:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[k], line[(k + 1) % line.size()])) < gap:
			return true
	return false


## Half the ground a house takes up, in metres.
static func half(h: Dictionary) -> Vector2:
	return Vector2(h.size) * HOUSE + Vector2(0.12, 0.12)


func in_house(p: Vector2, more := 0.0) -> bool:
	for h: Dictionary in drawn.houses:
		var d: Vector2 = (p - centre - h.at).rotated(h.turn).abs()
		var most := half(h) + Vector2(more, more)
		if d.x < most.x and d.y < most.y:
			return true
	return false


## On a stair or a footbridge, a little beyond both ends of it.
func _on_steps(p: Vector2, narrower: float) -> bool:
	for part: Array in [[drawn.stairs, "foot", "top"], [drawn.crossings, "from", "to"]]:
		for s: Dictionary in part[0]:
			var on := _on(p, s[part[1]], s[part[2]])
			var past: float = 0.45 / (s[part[2]] as Vector2).distance_to(s[part[1]])
			if on.x > -past and on.x < 1 + past and on.y < s.wide / 2 - narrower:
				return true
	return false


## Whether a person can stand here, as far as the drawing goes.
func walkable(p: Vector2) -> bool:
	if _on_steps(p, 0.3):
		return true
	if _on_steps(p, -0.3) or wet(p, 0.3) or in_house(p, 0.25):
		return false
	for t: Dictionary in terraces:
		if _by(p, t.edge, 0.45, true):
			return false
	for part: Array in [[drawn.walls, 0.4], [drawn.fences, 0.3]]:
		for line: Array in part[0]:
			for k in line.size() - 1:
				if p.distance_to(centre + Geometry2D.get_closest_point_to_segment(p - centre, line[k], line[k + 1])) < part[1]:
					return false
	return true


## Whether grass and flowers may grow here.
func grows(p: Vector2) -> bool:
	if _on_steps(p, -0.2) or wet(p, 0.12) or in_house(p):
		return false
	for t: Dictionary in terraces:
		if _by(p, t.edge, 0.22, true):
			return false
	return paved(p) > 0.05


## Metres to the closest square, less than 0 on it.
func paved(p: Vector2) -> float:
	var near := 2.0
	for c: Dictionary in drawn.paved:
		near = minf(near, p.distance_to(centre + c.at) - c.r)
	return near


## Every way as [from, to] in world space.
func ways() -> Array:
	var out: Array = []
	for line: Array in drawn.ways:
		for k in line.size() - 1:
			out.append([centre + line[k], centre + line[k + 1]])
	return out


## Circles nobody can walk through, as (x, z, radius).
func blocks() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for g: Dictionary in drawn.gates:
		for side: int in [-1, 1]:
			var foot: Vector2 = centre + g.at + Vector2(side * 0.95, 0).rotated(-g.turn)
			out.append(Vector3(foot.x, foot.y, 0.4))
	for s: Dictionary in drawn.stalls:
		out.append(Vector3(centre.x + s.at.x, centre.y + s.at.y, 0.8))
	for b: Dictionary in drawn.beds:
		out.append(Vector3(centre.x + b.at.x, centre.y + b.at.y, 0.5))
	return out
