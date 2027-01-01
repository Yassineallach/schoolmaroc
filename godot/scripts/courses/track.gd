class_name Track
extends RefCounted
## Lays a race piece by piece, from the start towards the finish (-z), and writes down on the way what the computer
## players need to know: where to go, where to jump and where to come back after a fall.

const TINTS := {
	"blue": [Color("d8ecff"), Color("bcdcff"), Mats.BLUE],
	"mint": [Color("d8ffef"), Color("b5f5dc"), Mats.MINT],
	"pink": [Color("ffe3f1"), Color("ffc9e3"), Mats.EDGE],
	"gold": [Color("fff0c4"), Color("ffe08a"), Mats.ORANGE],
	"lilac": [Color("e9e1ff"), Color("d4c6ff"), Mats.PURPLE]}

var k: Kit
var c: Course
var z := -9.0                      # front edge of what is built so far
var y := 0.0                       # height of the floor there

## With `from` the race already has a beginning: go on where its last floor ends.
func _init(kit: Kit, course: Course, from := Vector3.INF) -> void:
	k = kit
	c = course
	if from != Vector3.INF:
		z = from.z
		y = from.y
		while not c.nav.is_empty() and c.nav[-1].has("p") and c.nav[-1].p.z < z:
			c.nav.pop_back()
		return
	c.nav = [{"p": Vector3(0, 0, -5.5), "w": 7.0}]
	c.checkpoints = []
	c.start_area(k, 24, 18, 0)

## A flat floor in front of the last one. Returns the z of its middle.
func plate(long: float, w: float, tint: String, x := 0.0, tex := "pad", thick := 1.0) -> float:
	var t: Array = TINTS[tint]
	var mid := z - long / 2.0
	k.plat(Vector3(x, y - thick / 2.0, mid), Vector3(w, thick, long), t[0], t[1], t[2], tex)
	for s in ([-1.0, 1.0] if w > 12.0 else [0.0]):
		k.pillar(Vector3(x + s * w * 0.34, 0, mid), 1.2, y - thick, -22, t[2])
	z -= long
	return mid

## A slope up or down in front of the last floor. Returns the z of its middle.
func slope(long: float, w: float, up: float, tint: String, x := 0.0) -> float:
	var t: Array = TINTS[tint]
	var th := atan2(up, long)
	var mid := z - long / 2.0
	k.plat(Vector3(x, y + up / 2.0 - 0.5 * cos(th), mid - 0.5 * sin(th)), Vector3(w, 1, sqrt(long * long + up * up)), t[0], t[1], t[2], "stripe", Vector3(th, 0, 0))
	k.pillar(Vector3(x, 0, mid), 1.5, y + up / 2.0 - 1.0 - absf(up) * 0.04, -22, t[2])
	z -= long
	y += up
	return mid

## Low walls along both sides of the last floor.
func rails(long: float, w: float, color := Mats.YELLOW) -> void:
	for s in [-1.0, 1.0]:
		k.wall(Vector3(s * (w / 2.0 + 0.3), y + 0.45, z + long / 2.0), Vector3(0.6, 0.9, long - 1.0), color)

## Pads that throw everybody up to the next floor, four metres higher.
func pads(xs: Array, w: float, tint: String) -> void:
	plate(4.0, w, tint)
	var ways := []
	for x in xs:
		k.bounce_pad(Vector3(x, y, z + 2.0), Vector2(4, 3.4), 16.5, Vector2(0, -3))
		ways.append([{"p": Vector3(x, y, z + 4.5), "w": 0.6}, {"p": Vector3(x, y, z + 2.0), "w": 0.4, "reach": 0.2}, {"p": Vector3(x, y + 4.0, z - 2.0), "w": 0.8}])
	c.nav.append({"choose": ways})
	y += 4.0

## Water. The computer players jump from the edge.
func gap(long := 2.4, w := 6.0, x := 0.0) -> void:
	go(2.1, w, x)
	c.nav.append({"p": Vector3(x, y, z + 0.6), "w": w, "jump": true, "jump_dist": 0.4})
	z -= long

## A place to run to, this far before the edge.
func go(back: float, w := 5.0, x := 0.0, more := {}) -> void:
	c.nav.append({"p": Vector3(x, y, z + back), "w": w}.merged(more))

## Whoever gets past here comes back to this floor. Call it just before the floor is laid.
func save(half := 6.0, x := 0.0, deep := 3.5) -> void:
	var from := z
	var low := y - 3.0
	c.checkpoints.append({"test": func(p: Vector3) -> bool: return p.z < from - 0.5 and p.y > low, "spawn": {"x": [x - half, x + half], "y": y + 1.2, "z": [from - 1.2, from - deep]}})

func finish(w := 26.0, before := 6.5) -> void:
	go(-2.0, 5.0)
	c.finish_z = z - before
	c.finish_min_y = y - 1.5
	c.finish_zone(k, z, y, w, before + 13.5, c.finish_z)
	c.nav.append_array([{"p": Vector3(0, y, c.finish_z - 2.0), "w": 5.0, "final": true}, {"p": Vector3(0, y, c.finish_z - 7.0), "w": 7.0}])

## A thick round table that turns. The next floor starts behind it.
func table(p: Vector3, r: float, speed: float, color: Color) -> void:
	var g := Node3D.new()
	k.toy("table", Vector3(0, 0.6, 0), color, g, null if r == 4.5 else World.widened("props", "table", r - 4.5, 1.0, 3.5))
	var cs := CylinderShape3D.new()
	cs.radius = r
	cs.height = 1.2
	var base := p - Vector3(0, 0.6, 0)
	k.mover(g, [{"shape": cs}], func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * speed), base))
	k.pillar(Vector3(p.x, 0, p.z), 0.9 if r < 6.0 else 1.8, p.y - 1.4, -22, Mats.PURPLE)

## A padded log that rolls, along the course or across it. p is the middle of its top edge.
func timber(p: Vector3, r: float, long: float, spin: float, tone: Color, across := false) -> void:
	var g := Node3D.new()
	var rot := Basis(Vector3.BACK, PI / 2) if across else Basis(Vector3.RIGHT, PI / 2)
	var axis := Vector3.RIGHT if across else Vector3.BACK
	var links := Trim.Heap.new()
	var many := roundi(long / 1.75)
	for n in many:
		var col := Mats.NAVY if mini(n, many - 1 - n) == 0 else (tone.darkened(0.08) if n % 2 else tone)
		Trim.puff(links, func(u: float) -> Transform3D: return Transform3D(rot, axis * (-long / 2.0 + 0.7 + (long - 1.4) * (n + u) / many)), r - 0.1, r + 0.02, col, col, false, 20)
	k._mesh(links.mesh(), Mats.puff(), Transform3D.IDENTITY, g)
	for s in [-1.0, 1.0]:
		var cap := k.toy("log_end", axis * s * long / 2.0, Mats.RED, g)
		cap.scale = Vector3(r / 1.82, 0.4, r / 1.82) if across else Vector3.ONE * r / 1.6
		if across:
			cap.rotation.z = -s * PI / 2
		else:
			cap.rotation.x = s * PI / 2
	var cs := CylinderShape3D.new()
	cs.radius = r
	cs.height = long + (0.36 if across else 0.0)
	var base := p - Vector3(0, r, 0)
	k.mover(g, [{"shape": cs, "xf": Transform3D(rot, Vector3.ZERO)}], func(t: float) -> Transform3D: return Transform3D(Basis(axis, t * spin), base))
