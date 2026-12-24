extends World
## Sunny Lagoon: islands of layered rock with thick lawns, needles and arches of stone, beaches, and hills on the horizon.

const PINK := Color("ff6fae")
const CORAL := Color("ff7a5c")
const GOLD := Color("ffc93a")
const TEAL := Color("22c9b8")
const SKY := Color("3fa9f5")
const VIOLET := Color("8f6bf0")
const NEXT := -332.0           # so far on it all comes once more, for the long courses

## Where the water meets each island: centre, radius and wave of the coast, printed by tools/blender/world_lagoon.py
const COAST := {
	"isle_big": [[1.0, 0.5, 17.50, 5.925, 3.213, 6.134]],
	"isle_mid": [[0.0, 0.0, 12.00, 2.302, 1.252, 0.556]],
	"isle_flat": [[0.0, 0.0, 10.00, 2.787, 3.572, 5.706]],
	"needle_a": [[0.0, 0.0, 7.84, 5.995, 4.825, 0.791], [5.0, -2.5, 5.40, 0.770, 1.622, 2.550]],
	"needle_b": [[0.0, 0.0, 6.23, 5.922, 1.930, 1.602], [-4.6, 1.6, 4.54, 3.869, 3.608, 3.264], [3.4, 3.6, 3.43, 4.299, 2.942, 5.286]],
	"arch_rock": [[-11.5, 0.0, 6.08, 2.352, 4.850, 4.217], [12.5, 0.5, 5.21, 5.804, 4.353, 0.458]],
}
## [what, place, turn, size]
const ISLES := [
	["isle_flat", Vector3(-45, 0, -46), 0.4, 1.15], ["isle_mid", Vector3(47, 0, -30), 2.6, 1.0],
	["needle_a", Vector3(-40, 0, -84), 0.0, 0.95], ["arch_rock", Vector3(66, 0, -84), -0.9, 1.15],
	["isle_big", Vector3(-66, 0, -122), 0.9, 1.0], ["needle_b", Vector3(39, 0, -112), 1.2, 1.1],
	["isle_flat", Vector3(44, 0, -146), 2.0, 1.0], ["isle_big", Vector3(74, 0, -186), 3.9, 1.05],
	["needle_a", Vector3(-46, 0, -174), 2.2, 1.05], ["isle_mid", Vector3(-44, 0, -212), 5.4, 1.0],
	["needle_b", Vector3(40, 0, -222), 3.0, 1.2], ["arch_rock", Vector3(-72, 0, -254), 0.7, 1.2],
]
## Behind the start, for arenas that are seen from every side.
const BACK := [
	["needle_b", Vector3(-41, 0, 12), 4.0, 0.95], ["isle_big", Vector3(-56, 0, 60), 5.6, 0.95], ["needle_a", Vector3(43, 0, 36), 1.0, 0.85],
	["arch_rock", Vector3(16, 0, 92), 0.15, 1.1], ["isle_mid", Vector3(62, 0, 84), 1.4, 1.0], ["isle_flat", Vector3(-22, 0, 118), 0.0, 1.2],
]
## What grows and stands on each island: [what, place on it (x, height, z), size]
const ON := {
	"isle_big": [["palm_a", Vector3(-7.5, 17.5, -9.5), 1.0], ["palm_b", Vector3(-3.6, 17.5, -7.0), 1.0], ["bush", Vector3(-7.6, 17.6, -5.6), 1.0], ["bush", Vector3(3.2, 9.8, 1.6), 1.15], ["palm_b", Vector3(4.2, 9.6, -5.5), 1.15], ["palm_a", Vector3(10.5, 5.1, 5.5), 0.85], ["bush", Vector3(6.2, 5.3, 6.6), 0.9], ["rock", Vector3(-1.5, 0.9, 11.6), 1.0], ["bush", Vector3(-10.5, 5.7, 5.4), 0.8]],
	"isle_mid": [["palm_a", Vector3(2.2, 13.0, -6.0), 0.95], ["bush", Vector3(5.3, 13.1, -4.0), 0.85], ["bush", Vector3(-5.2, 6.8, -1.2), 1.0], ["palm_b", Vector3(-2.6, 0.7, 9.0), 1.0], ["rock", Vector3(7.8, 0.6, 5.0), 0.9]],
	"isle_flat": [["palm_a", Vector3(3.6, 3.1, -3.6), 1.05], ["palm_b", Vector3(0.2, 3.1, -4.2), 1.0], ["bush", Vector3(4.6, 3.3, -0.6), 0.8], ["rock", Vector3(-6.6, 0.5, -3.0), 0.8]],
	"needle_a": [["palm_b", Vector3(0.8, 30.0, -0.8), 1.0], ["bush", Vector3(-2.0, 30.0, 1.2), 0.9], ["bush", Vector3(5.6, 15.1, 3.0), 0.75]],
	"needle_b": [["palm_b", Vector3(0.4, 21.0, 0.2), 0.85], ["bush", Vector3(-1.8, 21.0, 1.0), 0.7], ["bush", Vector3(-5.0, 11.1, -1.8), 0.7]],
	"arch_rock": [["palm_b", Vector3(1.4, 18.6, -0.4), 0.8], ["bush", Vector3(-2.0, 18.6, 0.4), 0.9], ["palm_a", Vector3(-12.2, 13.0, 0.0), 0.7], ["bush", Vector3(12.8, 9.6, -0.4), 0.8]],
}

var hero: MascotModel
var bobbing: Array = []        # [node, height, size of the bob, phase, turn speed]
var wheels: Array = []         # [node, speed]
var boats: Array = []          # [node, centre, radius, speed, phase]
var birds: MultiMeshInstance3D
var valley: Node3D
var ahead := []                # what always stands behind the finish: [node, z]

func build() -> void:
	load_toys("lagoon")
	_land(self, ISLES)
	_land(self, BACK)
	_horizon(self)
	ahead.append([toy("isle_big", at(Vector3(4, 0, -322), 1.1, 1.75)), -322.0])
	toy("lighthouse", at(Vector3(-3, 9.6, 1), 0.0, 0.62), Color.WHITE, ahead[0][0])
	_houses()
	_floats()

func _land(to: Node3D, isles: Array) -> void:
	var grows := {"palm_a": [], "palm_b": [], "bush": [], "rock": []}
	for k in isles:
		var xf := at(k[1], k[2], k[3])
		toy(k[0], xf, Color.WHITE, to)
		var n := 0
		for g in ON[k[0]]:
			n += 1
			grows[g[0]].append(xf * at(g[1] - Vector3(0, 0.25, 0), n * 2.1 + k[2] * 3.0, g[2] / k[3]))
	for what in grows:
		if grows[what].size():
			many(what, grows[what], [Color.WHITE], to)

func _horizon(to: Node3D) -> void:
	for i in 8:
		var side := -1.0 if i % 2 else 1.0
		var row := i / 2
		toy("hills_a" if (i + row) % 2 else "hills_b", at(Vector3(side * (205.0 + 22.0 * (row % 2)), 0, 96.0 - row * 112.0), -side * PI / 2 + 0.16 * (row - 1.5), 1.0), Color.WHITE, to)
	if to == self:
		toy("hills_a", at(Vector3(20, 0, 215), PI, 1.15))
		for x in [-120.0, 108.0]:
			ahead.append([toy("hills_b" if x > 0 else "hills_a", at(Vector3(x, 0, -372), 0.0, 1.25)), -372.0])

func _houses() -> void:
	# a beach bar right at the start, on the island to the right
	var a := at(ISLES[1][1], ISLES[1][2], ISLES[1][3])
	toy("hut", a * at(Vector3(-0.6, 6.7, 1.6), 0.6, 0.72))
	toy("pier", a * at(Vector3(-8.5, 0.0, 6.0), -0.9))
	var b := at(ISLES[4][1], ISLES[4][2], ISLES[4][3])
	toy("lighthouse", b * at(Vector3(-3.4, 9.7, 0.0), 0.0, 0.95))
	var c := at(ISLES[7][1], ISLES[7][2], ISLES[7][3])
	toy("hut", c * at(Vector3(-3.0, 9.7, 0.0), 0.0, 1.0))
	for k in [[ISLES[6], Vector3(-4.0, 0.9, 3.4), CORAL], [ISLES[0], Vector3(5.6, 0.9, 5.6), TEAL], [BACK[5], Vector3(-3.6, 0.9, 3.6), GOLD]]:
		toy("umbrella", at(k[0][1], k[0][2], k[0][3]) * at(k[1], 0.8), k[2])
	# the orange hero waves from a beach of its own, a swimming ring around the waist
	var home: Array = ISLES[0]
	var g := Node3D.new()
	g.transform = at(home[1] + Vector3(-1.0, 0.7, 2.0), 0.75)
	add_child(g)
	hero = MascotModel.new(G.DEFAULT_LOOK.duplicate())
	hero.name = "Parade"
	hero.set_shadows(false)
	hero.scale = Vector3.ONE * 9.5
	hero.position.y = 0.85 * 9.5
	g.add_child(hero)
	toy("ring_float", Transform3D(Basis.from_scale(Vector3(2.35, 2.3, 2.15)), Vector3(0, 5.2, 0)), CORAL, g)

func _floats() -> void:
	for k in [["flamingo", Vector3(-30, 0, -22), 1.0, Color.WHITE], ["ring_float", Vector3(31, 0, -58), 1.0, SKY], ["melon", Vector3(-29, 0.2, -66), 1.0, Color.WHITE], ["ring_float", Vector3(-31, 0, -104), 1.1, GOLD], ["flamingo", Vector3(32, 0, -132), 1.0, Color.WHITE],
			["melon", Vector3(30, 0.2, -190), 1.0, Color.WHITE], ["ring_float", Vector3(-30, 0, -150), 1.0, PINK], ["ring_float", Vector3(30, 0, 14), 1.0, VIOLET], ["flamingo", Vector3(-26, 0, 40), 1.1, Color.WHITE]]:
		var n := toy(k[0], at(k[1], randf() * TAU, k[2]), k[3])
		bobbing.append([n, k[1].y, 0.22, randf() * 6.0, randf_range(-0.12, 0.12)])
	for i in 5:
		var n := toy("boat", Transform3D(), [CORAL, SKY, GOLD, TEAL, VIOLET][i])
		boats.append([n, Vector3([98, -100, 104, -104, 10][i], 0.4, [-40, -60, -140, -205, 60][i]), [16.0, 14.0, 18.0, 15.0, 22.0][i], [0.05, -0.06, 0.045, 0.05, -0.04][i], i * 1.4])
	# giant paper pinwheels turn in the sea wind
	for i in 4:
		var side := 1.0 if i % 2 else -1.0
		var g := Node3D.new()
		g.position = Vector3(side * [33.0, 36.0, 34.0, 36.0][i], 0, [-8.0, -52.0, -142.0, -168.0][i])
		g.rotation.y = -side * 0.7
		add_child(g)
		toy("pinwheel_mast", Transform3D.IDENTITY, [CORAL, TEAL, SKY, GOLD][i], g)
		var w := toy("pinwheel", Transform3D(Basis(), Vector3(0, 24.6, 0.9)), Color.WHITE, g)
		wheels.append([w, [0.7, -0.9, 0.8, -0.6][i]])

func set_end(z: float) -> void:
	for a in ahead:
		a[0].position.z = a[1] + minf(0.0, z + 235.0)
	if z < NEXT + 60.0 and valley == null:
		valley = Node3D.new()
		valley.name = "Further"
		add_child(valley)
		valley.position.z = NEXT
		_land(valley, ISLES)
		_horizon(valley)
	if valley:
		valley.visible = z < NEXT + 60.0

func tick(t: float, dt: float) -> void:
	for b in bobbing:
		var n: Node3D = b[0]
		n.position.y = b[1] + sin(t * 0.8 + b[3]) * b[2]
		n.rotation.z = sin(t * 0.6 + b[3]) * 0.05
		n.rotation.y += dt * b[4]
	for w in wheels:
		w[0].rotation.z += dt * w[1]
	for b in boats:
		var a: float = t * b[3] + b[4]
		var n: Node3D = b[0]
		n.position = b[1] + Vector3(cos(a) * b[2], sin(t * 0.9 + b[4]) * 0.15, sin(a) * b[2])
		n.rotation = Vector3(sin(t * 0.7 + b[4]) * 0.04, -a + (PI if b[3] > 0.0 else 0.0), 0.10 + sin(t * 0.8 + b[4]) * 0.05)
	if hero:
		hero.animate(dt, {"speed": 0.0, "grounded": true, "state": "normal", "celebrate": true})

## How far a place on the water is from the nearest beach, in metres (negative on land). For the picture of the shallows.
static func shore(p: Vector2, isles: Array) -> float:
	var best := 24.0
	for k in isles:
		var back: Transform3D = at(k[1], k[2], k[3]).affine_inverse()
		var q := back * Vector3(p.x, 0, p.y)
		for c in COAST[k[0]]:
			var x: float = q.x - c[0]
			var y: float = -q.z - c[1]
			var a := atan2(y, x)
			var r: float = c[2] * (1.0 + 0.10 * sin(2.0 * a + c[3]) + 0.075 * sin(3.0 * a + c[4]) + 0.035 * sin(5.0 * a + c[5]))
			best = minf(best, (sqrt(x * x + y * y) - r) * float(k[3]))
	return best
