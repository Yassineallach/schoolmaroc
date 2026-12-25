extends Course
## Gliding race: hold jump in the air to open an umbrella. Ride the rising air, duck through the windmills,
## keep out of the rain clouds and fly through the hoops for speed.
## Layout 1: upwards. Rising air leads from tower to tower, and from the highest one it is a long way down to the finish.
## Layout 2: giant fans blow across the way, first from the left, then from the right.

const DECK1 := 11.0
const DECK2 := 2.0
const LAST := -3.0
## Rising air: x, z, radius, bottom, top.
const DRAFTS := [[-8.5, -86.0, 3.6, 2.0, 27.0], [0.0, -89.0, 3.6, 2.0, 27.0], [8.5, -86.0, 3.6, 2.0, 27.0],
	[-6.0, -187.0, 3.8, -6.0, 23.0], [6.0, -187.0, 3.8, -6.0, 23.0]]
const RISE := 9.0
## Hoops: x, y, z.
const HOOPS := [[0.0, 24.5, -18.0], [-8.0, 15.5, -58.0], [8.0, 15.5, -58.0], [-5.0, 10.0, -139.0], [5.0, 8.5, -150.0],
	[0.0, 13.0, -206.0], [-6.0, 11.0, -219.0], [5.0, 8.0, -232.0]]
const HOOP_R := 2.7
const BOOST := 17.0
## Rain clouds: middle x, y, z, sway, speed, phase.
const CLOUDS := [[-6.0, 18.5, -99.0, 5.0, 0.9, 0.0], [6.5, 17.0, -105.0, 4.5, 1.1, 2.0], [0.0, 15.5, -110.0, 7.0, 0.7, 4.0], [0.0, 11.5, -213.0, 7.5, 0.95, 1.0], [0.0, 8.0, -227.0, 7.0, 1.15, 3.0]]
const CLOUD_R := 2.5
## Trampolines on the water in front of every landing: a second chance for whoever comes in too low. x, y, z.
const FLOATS := [[-7.0, 4.0, -54.5], [0.0, 4.0, -56.5], [7.0, 4.0, -54.5], [-7.5, 5.0, -112.0], [0.0, 5.0, -121.0], [7.5, 5.0, -112.0], [-6.5, -5.0, -152.5], [0.0, -5.0, -154.5], [6.5, -5.0, -152.5],
	[-6.5, -9.5, -240.0], [0.0, -9.5, -242.0], [6.5, -9.5, -240.0]]
const THROW := 22.5
## Where bots want to be: z, the x values to choose from, height of the ground there (null = keep flying).
const ROUTE := [[-31.0, [-9.0, 0.0, 9.0], 20.0], [-50.0, [-6.0, 0.0, 0.0, 6.0], null], [-66.0, [-7.0, 0.0, 7.0], DECK1], [-86.5, [-8.5, 0.0, 8.5], null], [-104.0, [-10.0, 0.0, 10.0], null],
	[-122.0, [-7.5, 7.5], 12.0], [-139.0, [-5.0, 5.0], null], [-150.0, [5.0, -3.0], null], [-165.0, [-6.0, 0.0, 6.0], DECK2], [-187.0, [-6.0, 6.0], null], [-198.0, [-8.0, -3.5, 3.5, 8.0], null], [-206.0, [0.0], null],
	[-219.0, [-6.0, 4.0], null], [-232.0, [5.0, -5.0], null], [-256.0, [-5.0, 0.0, 5.0], LAST]]

## Up and Away: the towers { x, height, z, radius }, and all the rest in the same order as above.
const TOWERS := [[-11.5, 14.0, -35.0, 5.3], [0.0, 14.0, -35.0, 5.3], [11.5, 14.0, -35.0, 5.3], [-8.0, 26.0, -78.0, 6.6], [8.0, 26.0, -78.0, 6.6], [0.0, 40.0, -124.0, 10.0]]
const UP_DRAFTS := [[-8.6, -16.8, 4.6, -7.0, 24.0], [0.0, -16.8, 4.6, -7.0, 24.0], [8.6, -16.8, 4.6, -7.0, 24.0],
	[-9.5, -53.5, 3.8, 2.0, 37.0], [0.0, -53.5, 3.8, 2.0, 37.0], [9.5, -53.5, 3.8, 2.0, 37.0], [-6.5, -98.0, 4.2, 14.0, 52.0], [6.5, -98.0, 4.2, 14.0, 52.0],
	[0.0, -219.0, 5.0, -8.0, 14.0]]          # the last one catches whoever got rained on
const UP_HOOPS := [[0.0, 38.0, -150.0], [-6.5, 32.5, -168.0], [6.5, 32.5, -168.0], [0.0, 26.0, -188.0], [-5.5, 19.0, -211.0], [5.5, 17.5, -221.0], [0.0, 10.0, -246.0]]
const UP_CLOUDS := [[0.0, 31.5, -66.0, 6.5, 0.9, 0.0], [0.0, 45.5, -110.0, 7.0, 0.8, 2.0], [0.0, 29.5, -178.0, 7.5, 0.9, 1.0], [0.0, 22.5, -200.0, 7.0, 1.1, 3.0]]
const UP_FLOATS := [[-11.0, 7.0, -26.0], [0.0, 7.0, -26.0], [11.0, 7.0, -26.0], [-8.0, 19.0, -67.0], [8.0, 19.0, -67.0], [-6.0, 33.0, -109.5], [6.0, 33.0, -109.5], [-6.5, -9.5, -269.0], [0.0, -9.5, -271.0], [6.5, -9.5, -269.0]]
const UP_ROUTE := [[-16.5, [-8.5, 0.0, 8.5], null], [-35.0, [-11.5, 0.0, 11.5], 14.0], [-53.5, [-9.5, 0.0, 9.5], null], [-78.0, [-8.0, 8.0], 26.0], [-98.0, [-6.5, 6.5], null], [-124.0, [-4.0, 0.0, 4.0], 40.0],
	[-150.0, [0.0], null, 38.0], [-168.0, [-6.5, 6.5], null, 32.5], [-188.0, [0.0], null, 26.0], [-211.0, [-5.5], null, 19.0], [-221.0, [5.5, -4.0], null, 17.5], [-246.0, [0.0], null, 10.0], [-286.0, [-5.0, 0.0, 5.0], LAST]]
## Crosswind: the places where it blows { from z, to z, towards x and how hard, middle height }. Decks are { height, z, length, x }.
const WINDS := [[-16.0, -50.0, 5.2, 20.0], [-98.0, -131.0, -5.6, 14.0], [-187.0, -208.0, 5.6, 11.0], [-208.0, -232.0, -5.6, 6.0]]
const LANDINGS := [[12.0, -60.0, 15.0, 8.0], [4.0, -145.0, 15.0, -8.0]]
const SIDE_DRAFTS := [[1.0, -87.0, 3.7, 2.0, 29.0], [9.0, -89.0, 3.7, 2.0, 29.0], [17.0, -87.0, 3.7, 2.0, 29.0], [-14.0, -173.0, 3.9, -6.0, 26.0], [-4.0, -173.0, 3.9, -6.0, 26.0]]
const SIDE_HOOPS := [[-3.0, 25.0, -20.0], [3.0, 21.0, -36.0], [8.0, 17.0, -50.0], [10.0, 21.5, -102.0], [2.0, 17.5, -116.0], [-6.0, 12.5, -130.0], [-6.0, 16.0, -190.0], [3.0, 13.0, -203.0], [-2.0, 8.0, -221.0], [0.0, 4.5, -233.0]]
const SIDE_CLOUDS := [[2.0, 22.5, -28.0, 6.0, 0.8, 0.0], [-2.0, 16.0, -122.0, 7.0, 0.9, 2.0], [0.0, 10.5, -213.0, 7.0, 1.0, 1.0]]
const SIDE_FLOATS := [[1.0, 5.0, -54.5], [8.0, 5.0, -56.5], [15.0, 5.0, -54.5], [-15.0, -3.5, -138.5], [-8.0, -3.5, -140.5], [-1.0, -3.5, -138.5], [-6.5, -9.5, -240.0], [0.0, -9.5, -242.0], [6.5, -9.5, -240.0]]
const SIDE_ROUTE := [[-20.0, [-3.0, -7.0, 2.0], null, 25.0], [-36.0, [3.0, -2.0], null, 21.0], [-50.0, [8.0, 3.0], null, 17.0], [-66.0, [2.0, 8.0, 14.0], 12.0], [-87.5, [1.0, 9.0, 17.0], null], [-102.0, [10.0, 6.0], null, 21.5], [-116.0, [2.0, 6.0], null, 17.5], [-130.0, [-6.0, -9.0], null, 12.5],
	[-151.0, [-13.0, -8.0, -3.0], 4.0], [-173.0, [-14.0, -4.0], null], [-190.0, [-6.0, -9.0], null, 16.0], [-203.0, [3.0, -1.0], null, 13.0], [-221.0, [-2.0, 3.0], null, 8.0], [-233.0, [0.0, -4.0], null, 4.5], [-256.0, [-5.0, 0.0, 5.0], LAST]]

var drafts: Array = DRAFTS
var all_hoops: Array = HOOPS
var all_clouds: Array = CLOUDS
var floats: Array = FLOATS
var route: Array = ROUTE
var time := 0.0
var brollies := {}                # racer -> its umbrella
var opened := {}
var hoops: Array = []
var clouds: Array = []
var boosted := {}
var swirls: Array = []
var streaks: Array = []           # Crosswind: what one sees of the wind { "sheet", "nr", "u", "v", "at" }

func _init() -> void:
	mode = "race"
	glide = true
	custom_ai = true
	kill_y = -11.0
	sea_y = -14.0
	time_limit = 150.0
	finish_z = -252.0
	finish_min_y = LAST - 1.0
	flyover = [Vector3(0, 8, -262), Vector3(26, 20, -205), Vector3(-26, 26, -128), Vector3(22, 28, -60), Vector3(0, 33, 22)]
	checkpoints = [
		{"test": func(p: Vector3) -> bool: return p.z < -60.0 and p.z > -76.0 and p.y > DECK1, "spawn": {"x": [-9.0, 9.0], "y": DECK1 + 1.2, "z": [-70.0, -64.0]}},
		{"test": func(p: Vector3) -> bool: return p.z < -116.0 and p.z > -128.0 and p.y > 11.5, "spawn": {"x": [5.5, 9.5], "y": 13.4, "z": [-124.0, -120.0]}},
		{"test": func(p: Vector3) -> bool: return p.z < -158.0 and p.z > -175.0 and p.y > DECK2, "spawn": {"x": [-9.0, 9.0], "y": DECK2 + 1.2, "z": [-170.0, -162.0]}}]

func arrange() -> void:
	if layout == 1:
		drafts = UP_DRAFTS
		all_hoops = UP_HOOPS
		all_clouds = UP_CLOUDS
		floats = UP_FLOATS
		route = UP_ROUTE
		finish_z = -282.0
		time_limit = 170.0
		flyover = [Vector3(0, 9, -294), Vector3(27, 26, -215), Vector3(-26, 49, -128), Vector3(24, 34, -60), Vector3(0, 13, 24)]
		checkpoints = [
			{"test": func(p: Vector3) -> bool: return p.z < -30.0 and p.z > -41.0 and p.y > 14.0, "spawn": {"x": [-3.0, 3.0], "y": 15.2, "z": [-38.0, -33.0]}},
			{"test": func(p: Vector3) -> bool: return p.z < -72.0 and p.z > -85.0 and p.y > 26.0, "spawn": {"x": [5.0, 11.0], "y": 27.2, "z": [-81.0, -75.0]}},
			{"test": func(p: Vector3) -> bool: return p.z < -115.0 and p.z > -134.0 and p.y > 40.0, "spawn": {"x": [-5.0, 5.0], "y": 41.2, "z": [-129.0, -120.0]}}]
	elif layout == 2:
		drafts = SIDE_DRAFTS
		all_hoops = SIDE_HOOPS
		all_clouds = SIDE_CLOUDS
		floats = SIDE_FLOATS
		route = SIDE_ROUTE
		checkpoints = [
			{"test": func(p: Vector3) -> bool: return p.z < -59.0 and p.z > -76.0 and p.y > 12.0, "spawn": {"x": [0.0, 16.0], "y": 13.2, "z": [-70.0, -63.0]}},
			{"test": func(p: Vector3) -> bool: return p.z < -144.0 and p.z > -161.0 and p.y > 4.0, "spawn": {"x": [-16.0, 0.0], "y": 5.2, "z": [-155.0, -148.0]}}]

func sights() -> Array:
	if layout == 1:
		return [
			[Vector3(16, 9, -2), Vector3(0, 14, -34), Vector3(12, 17, -14), Vector3(0, 15, -40)],
			[Vector3(-15, 28, -44), Vector3(0, 30, -78), Vector3(-10, 34, -58), Vector3(6, 28, -80)],
			[Vector3(0, 54, -98), Vector3(0, 40, -124), Vector3(0, 49, -112), Vector3(0, 34, -160)],
			[Vector3(5, 8, -266), Vector3(0, 4, -276), Vector3(0, -3, -280), Vector3(0, -2, -289)]]
	if layout == 2:
		return [
			[Vector3(0, 32, -5), Vector3(0, 24, -30), Vector3(4, 25, -22), Vector3(8, 16, -60)],
			[Vector3(18, 27, -84), Vector3(0, 16, -118), Vector3(10, 21, -98), Vector3(-8, 8, -146)],
			[Vector3(-8, 18, -180), Vector3(0, 10, -212), Vector3(0, 14, -192), Vector3(0, 2, -240)],
			[Vector3(5, 7, -236), Vector3(0, 4, -246), Vector3(0, -3, -250), Vector3(0, -2, -259)]]
	return [
		[Vector3(0, 32, -5), Vector3(0, 28, -16), Vector3(0, 21, -24), Vector3(0, 19, -36)],
		[Vector3(0, 24, -29), Vector3(0, 18, -54), Vector3(0, 17, -45), Vector3(0, 11, -66)],
		[Vector3(-5, 13, -147), Vector3(0, 9, -157), Vector3(0, 3, -162), Vector3(0, 3, -172)],
		[Vector3(5, 7, -236), Vector3(0, 4, -246), Vector3(0, -3, -250), Vector3(0, -2, -259)]]

func spawns(n: int) -> Array:
	return Course.spawn_grid(n, 5.0, 19.0, 2.6, 27.2 if layout != 1 else 5.2)

func build(k: Kit, rnd) -> void:
	start_area(k, 24.0, 18.0, 0.0, 26.0 if layout != 1 else 4.0)
	match layout:
		0:
			_windmill_way(k)
		1:
			_towers(k)
		2:
			_crosswind(k)
	for d in drafts:
		_draft(k, d)
	finish_zone(k, finish_z + 5.0, LAST, 24.0, 26.0, finish_z)
	for f in floats:
		_float(k, Vector3(f[0], f[1], f[2]))
	for h in all_hoops:
		_hoop(k, Vector3(h[0], h[1], h[2]))
	for c in all_clouds:
		_cloud(k, c)
	_umbrellas(k, rnd)

func _towers(k: Kit) -> void:
	for i in TOWERS.size():
		var t: Array = TOWERS[i]
		var p := Vector3(t[0], t[1], t[2])
		var r: float = t[3]
		var col: Color = [Mats.BLUE, Mats.EDGE, Mats.MINT, Mats.PURPLE, Mats.ORANGE, Mats.HOT][i]
		k.cyl_plat(p + Vector3(0, -0.5, 0), r, 1.0, Color("fff0d2"), Color("ffe3b0"), col, 40)
		var s := r / 5.3
		var y := t[1] - 0.9 - 2.4 * s as float
		k.solid([[Mats.tube(3.4 * s, 3.4 * s, 60.0, 20), Transform3D(Basis(), Vector3(t[0], y - 30.0, t[2]))], [Mats.tube(3.4 * s, 5.0 * s, 2.4 * s, 20), Transform3D(Basis(), Vector3(t[0], y + 1.2 * s, t[2]))]])
		var crown := World.prop("tricks", "crown", col)
		crown.position = Vector3(t[0], y, t[2])
		crown.scale = Vector3.ONE * s
		k.root.add_child(crown)
		while y > sea_y - 1.0:
			y -= 6.0 * s
			var part := World.prop("tricks", "storey", col)
			part.position = Vector3(t[0], y, t[2])
			part.scale = Vector3.ONE * s
			part.rotation.y = y
			k.root.add_child(part)
		k.floor_ring(p + Vector3(0, 0.02, 0), r * 0.55, 0.35, Color.WHITE)
	for s in [-1.0, 1.0]:
		_windmill(k, Vector3(s * 11.0, 9.0, -240.0), 7.6, 0.8 * s, 0.4 + s, Mats.PURPLE if s < 0.0 else Mats.EDGE)
	# somewhere to land for whoever shuts the umbrella too long
	for i in 2:
		_island(k, Vector3(-9.0 + i * 18.0, 11.0, -204.0), 4.2, [Mats.MINT, Mats.ORANGE][i])
	for i in 4:
		k.balloon(Vector3(19 if i % 2 else -19, [16, 30, 44, 24][i], [-40, -84, -132, -200][i]), [Mats.YELLOW, Mats.EDGE, Mats.BLUE, Mats.MINT][i])

func _crosswind(k: Kit) -> void:
	for d in LANDINGS:
		_deck(k, d[0], d[1], d[2], Mats.PURPLE if d[3] > 0.0 else Mats.BLUE, d[3])
	for w in WINDS:
		_gale(k, w)
	# islands that swing to and fro under the wind
	for i in 3:
		_drifter(k, Vector3(0, 17.5 - i * 1.5, -33.0 - i * 8.0), 3.4, 7.0, 0.55 + 0.08 * i, i * 2.1, [Mats.BLUE, Mats.EDGE, Mats.MINT][i])
	for i in 2:
		_drifter(k, Vector3(0, 9.0, -112.0 - i * 12.0), 3.6, 8.0, 0.5, i * PI, [Mats.YELLOW, Mats.EDGE][i])
	for i in 2:
		_drifter(k, Vector3(0, 3.5 - i * 2.0, -202.0 - i * 20.0), 3.6, 7.5, 0.5, i * PI, [Mats.ORANGE, Mats.MINT][i])

## One stretch of wind: two giant fans on the side it comes from, streaks in the air and ribbons on tall poles.
func _gale(k: Kit, w: Array) -> void:
	var way := signf(w[2])
	var z: float = (w[0] + w[1]) / 2.0
	var long: float = w[0] - w[1]
	var half := Vector3(19.0, 15.0, long / 2.0)
	k.winds.append({"center": Vector3(0, w[3], z), "half": half, "push": Vector3(w[2], 0, 0), "power": 1.0})
	var strips := _ribbons(way)
	var silk := _silk()
	for s in [-1.0, 1.0]:
		var at := Vector3(-way * 23.0, w[3] - 1.0, z + s * long * 0.27)
		var g := Node3D.new()
		g.transform = Transform3D(Basis.looking_at(Vector3(-way, 0, 0)).scaled(Vector3.ONE * 2.3), at)
		k.root.add_child(g)
		k.toy("fan_frame", Vector3.ZERO, Mats.RED if way > 0.0 else Mats.BLUE, g)
		var blades := k.toy("fan_blades", Vector3.ZERO, Mats.RED if way > 0.0 else Mats.BLUE, g)
		k._strut(Vector3(at.x, sea_y - 1.0, at.z), at + Vector3(0, -5.2, 0), 0.8)
		k.updaters.append(func(_t: float, dt: float) -> void: blades.rotate_object_local(Vector3.BACK, dt * 11.0))
		# ribbons on both sides of the flight
		for e in [0, 1]:
			var top := Vector3(way * (13.5 if e else -13.5), w[3] + 5.0, z + s * long * 0.42)
			k._strut(Vector3(top.x, sea_y - 1.0, top.z), top, 0.22)
			k.soft(k._mesh(Mats.ball(0.42, 12), Mats.mat(Mats.YELLOW), Transform3D(Basis(), top + Vector3(0, 0.3, 0))))
			var r := k._mesh(strips, silk, Transform3D(Basis(), top - Vector3(0, 0.35, 0)))
			r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			k.soft(r)
	# the streaks of one wind are one sheet of bars, moved together
	var bars := MultiMesh.new()
	bars.transform_format = MultiMesh.TRANSFORM_3D
	bars.mesh = Mats.rbox(Vector3(3.4, 0.07, 0.07), 0.03)
	bars.instance_count = 26
	var air := MultiMeshInstance3D.new()
	air.multimesh = bars
	air.material_override = Mats.glow(Color(1, 1, 1, 0.34))
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	air.custom_aabb = AABB(Vector3(-22, w[3] - 11.0, z - long / 2.0), Vector3(44, 24, long))
	k.root.add_child(air)
	k.soft(air)
	for i in bars.instance_count:
		streaks.append({"sheet": bars, "nr": i, "u": randf(), "v": w[2] * randf_range(2.0, 2.8), "at": Vector3(0, w[3] + randf_range(-9.0, 11.0), z + randf_range(-0.48, 0.48) * long)})

## Three strips of cloth, 5 m long, that start at the pole, one under the other.
static func _ribbons(way: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 3:
		for i in 15:
			var u := i / 14.0
			for e in [0.0, 1.0]:
				st.set_normal(Vector3.BACK)
				st.set_uv(Vector2(u, j * 1.7))          # how far from the pole, and its own rhythm
				st.set_color([Mats.HOT, Color("fff6e0"), Mats.BLUE][j])
				st.add_vertex(Vector3(way * u * 5.0, (e - 0.5) * 0.5 * (1.0 - u * 0.5) - j * 0.62, 0))
		for i in 14:
			for v in [0, 1, 2, 1, 3, 2]:
				st.add_index(j * 30 + i * 2 + v)
	return st.commit()

static func _silk() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, shadows_disabled;
varying vec3 tint;
void vertex() {
	float u = UV.x;
	float phase = UV.y;
	tint = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	VERTEX.y += sin(u * 7.0 - TIME * 9.0 + phase) * 0.42 * u - u * u * 0.35;
	VERTEX.z += sin(u * 5.0 - TIME * 7.0 + phase * 1.7) * 0.75 * u;
}
void fragment() {
	ALBEDO = tint * (0.86 + 0.14 * sin(UV.x * 9.0 - TIME * 9.0 + UV.y));
	EMISSION = tint * 0.4;
	ROUGHNESS = 0.6;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

## An island on a balloon that swings from side to side.
func _drifter(k: Kit, p: Vector3, r: float, sway: float, speed: float, phase: float, color: Color) -> void:
	var parts := [[Mats.tube(r, r, 0.4, 32), Transform3D(Basis(), Vector3(0, -0.2, 0)), Color("fff0d2")], [Mats.tube(r * 0.62, r * 0.62, 0.04, 28), Transform3D(Basis(), Vector3(0, 0.005, 0)), Color("ffe3b0")],
		[Mats.ball(r * 0.62, 20), Transform3D(Basis.from_scale(Vector3(1.25, 0.9, 1.25)), Vector3(0, -0.65 - r * 0.558, 0)), color], [Mats.ball(r * 0.36, 16), Transform3D(Basis(), Vector3(0, -1.0 - r * 1.1, 0)), color.lightened(0.25)]]
	for i in 18:
		var a := TAU * i / 18.0
		parts.append([Mats.ball(r * 0.19, 10), Transform3D(Basis(), Vector3(cos(a) * r * 0.96, -0.62, sin(a) * r * 0.96)), color if i % 2 else Color("fffaf0")])
	var g := Node3D.new()
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, g)
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = 1.0
	k.mover(g, [{"shape": cyl, "xf": Transform3D(Basis(), Vector3(0, -0.5, 0))}], func(t: float) -> Transform3D:
		return Transform3D(Basis(), p + Vector3(sin(t * speed + phase) * sway, 0, 0)))

func _windmill_way(k: Kit) -> void:
	for i in 3:
		_island(k, Vector3((i - 1) * 9.0, 20.0 + (0.6 if i == 1 else 0.0), -31.0), 4.2, [Mats.BLUE, Mats.EDGE, Mats.MINT][i])
	for s in [-1.0, 1.0]:
		_windmill(k, Vector3(s * 10.8, 17.0, -50.0), 7.6, 0.8 * s, 0.4 + s, Mats.HOT if s < 0 else Mats.ORANGE)
	_deck(k, DECK1, -61.0, 14.0, Mats.PURPLE)
	for i in 2:
		_island(k, Vector3(-7.5 + i * 15.0, 12.0, -122.0), 5.0, [Mats.YELLOW, Mats.EDGE][i])
	_deck(k, DECK2, -159.0, 14.0, Mats.BLUE)
	_windmill(k, Vector3(0, 15.0, -199.0), 7.0, 1.05, 0.0, Mats.PURPLE)
	for i in 2:
		_island(k, Vector3(-10.0 + i * 20.0, 3.0, -224.0), 3.6, [Mats.MINT, Mats.ORANGE][i])
	for i in 5:
		k.bunting(Vector3(-14, 27 - i * 5.0, -16 - i * 45.0), Vector3(-14, 25 - i * 5.0, -40 - i * 45.0), 2.0)
		k.balloon(Vector3(16, 26 - i * 5.0, -25 - i * 46.0), [Mats.YELLOW, Mats.EDGE, Mats.BLUE][i % 3])

func _island(k: Kit, p: Vector3, r: float, color: Color) -> void:
	k.cyl_plat(p + Vector3(0, -0.5, 0), r, 1.0, Color("fff0d2"), Color("ffe3b0"), color, 30)
	# hangs from a balloon of its own
	var parts := [[Mats.ball(r * 0.62, 20), Transform3D(Basis.from_scale(Vector3(1.25, 0.9, 1.25)), p + Vector3(0, -0.65 - r * 0.558, 0)), color], [Mats.ball(r * 0.36, 16), Transform3D(Basis(), p + Vector3(0, -1.0 - r * 1.1, 0)), color.lightened(0.25)],
		[Mats.ball(r * 0.18, 12), Transform3D(Basis(), p + Vector3(0, -1.1 - r * 1.48, 0)), Color.WHITE]]
	k._mesh(Mats.toy_mesh(parts), Mats.paint())

func _float(k: Kit, p: Vector3) -> void:
	k.toy("air_ring", p, Mats.MINT)
	k._strut(Vector3(p.x, sea_y - 0.6, p.z), p + Vector3(0, -0.7, 0), 0.4)
	var body := k._surface_body({"bounce": THROW, "push": Vector2(0, -4)})
	var cyl := CylinderShape3D.new()
	cyl.radius = 2.6
	cyl.height = 0.5
	k._add_shape(body, cyl, Transform3D(Basis(), p + Vector3(0, -0.15, 0)))

func _deck(k: Kit, y: float, z: float, length: float, color: Color, x := 0.0) -> void:
	k.plat(Vector3(x, y - 0.6, z - length / 2), Vector3(24, 1.2, length), Color("fff0d2"), Color("ffdca3"), color)
	for s in [-1, 1]:
		k.pillar(Vector3(x + s * 8.0, 0, z - length / 2), 1.3, y - 1.2, -24, color)
		k.floor_ring(Vector3(x + s * 7.0, y + 0.02, z - length / 2), 2.4, 0.4, Color.WHITE)
	k.bleachers(Vector3(x - 15.0, y - 1, z - length / 2), PI / 2, length - 3)
	k.bleachers(Vector3(x + 15.0, y - 1, z - length / 2), -PI / 2, length - 3)

func _windmill(k: Kit, hub: Vector3, sail: float, speed: float, phase: float, color: Color) -> void:
	var parts := [[Mats.ball(1.15, 18), Transform3D(Basis(), Vector3.ZERO), Mats.YELLOW]]
	var boxes := []
	for i in 4:
		var turn := Basis(Vector3.BACK, TAU * i / 4.0)
		parts.append([Mats.rbox(Vector3(0.4, sail, 0.4), 0.15), Transform3D(turn, turn * Vector3(0, sail / 2, 0)), Color("fffaf0")])
		for j in 4:
			parts.append([Mats.rbox(Vector3(2.2, sail * 0.17, 0.36), 0.12), Transform3D(turn, turn * Vector3(0.75, sail * (0.36 + j * 0.18), 0.05)), color if j % 2 == 0 else Color.WHITE])
	for i in 2:
		boxes.append({"c": Vector3.ZERO, "h": Vector3(1.4, sail, 0.6) if i == 0 else Vector3(sail, 1.4, 0.6)})
	var g := Node3D.new()
	k.toy("mill_sails_b" if sail < 7.3 else "mill_sails_a", Vector3.ZERO, color, g)
	var motion := func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.BACK, speed * t + phase), hub)
	k.mover(g, k.fit(parts), motion, {"power": 9.0, "up": 0.3})
	k.add_hazard(motion, boxes, hub, sail + 2.0)
	var tower := [[Mats.tube(2.72, 1.22, hub.y + 14.0, 24), Transform3D(Basis(), Vector3(hub.x, (hub.y - 14.0) / 2.0, hub.z - 2.2)), Color("fff3e2")], [Mats.ball(1.7, 20), Transform3D(Basis.from_scale(Vector3(1, 0.9, 1)), hub + Vector3(0, 0.1, -2.2)), color]]
	for i in 3:
		tower.append([Mats.tube(2.35 - i * 0.3, 2.3 - i * 0.3, 1.2, 24), Transform3D(Basis(), Vector3(hub.x, -14.0 + (18.0 + i * 4.0) / 31.0 * (hub.y + 14.0), hub.z - 2.2)), color])
	k.toy("mill_tower", Vector3(hub.x, -14.0, hub.z - 2.2), color).scale.y = (hub.y + 14.0) / 30.0
	k.toy("mill_cap", hub + Vector3(0, 0.1, -2.2), color)
	k.solid(tower)

func _draft(k: Kit, d: Array) -> void:
	var tall: float = d[4] - d[3]
	var col := k._mesh(Mats.tube(d[2] * 0.8, d[2] * 1.05, tall, 28), Mats.glow(Color(0.75, 0.95, 1.0, 0.09)), Transform3D(Basis(), Vector3(d[0], d[3] + tall / 2, d[1])))
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a big fan on a float makes the wind
	k.toy("air_drum", Vector3(d[0], sea_y + 0.35, d[1]), Mats.BLUE).scale = Vector3(d[2] / 3.6, 1, d[2] / 3.6)
	var fan := k.toy("air_blades", Vector3(d[0], sea_y + 1.75, d[1]))
	fan.scale = Vector3(d[2] / 3.6, 1, d[2] / 3.6)
	k.updaters.append(func(_t: float, dt: float) -> void: fan.rotate_y(dt * 9.0))
	var tm := TorusMesh.new()
	tm.inner_radius = 0.93
	tm.outer_radius = 1.0
	tm.rings = 30
	tm.ring_segments = 6
	for i in 4:
		var r := k._mesh(tm, Mats.glow(Color(0.85, 1.0, 1.0, 0.45)))
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		swirls.append([r, d, i / 4.0])

func _hoop(k: Kit, p: Vector3) -> void:
	var n := k.toy("hoop", p)
	var disc := k._mesh(Mats.tube(HOOP_R - 0.2, HOOP_R - 0.2, 0.05, 28), Mats.glow(Color(1.0, 0.85, 0.3, 0.16)), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), n)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.soft(n)
	hoops.append({"p": p, "node": n, "pulse": 0.0})

func _cloud(k: Kit, c: Array) -> void:
	var drops := []
	for i in 14:
		var a := i * 2.4
		drops.append([Mats.ball(0.09, 6), Transform3D(Basis.from_scale(Vector3(1, 3.2, 1)), Vector3(cos(a) * (0.4 + i * 0.12), -1.6 - fmod(i * 0.77, 2.2), sin(a) * (0.4 + i * 0.08))), Color("8fd4ff")])
	var n := k.toy("storm_cloud")
	var rain := k._mesh(Mats.toy_mesh(drops), Mats.paint(), Transform3D.IDENTITY, n)
	k.soft(n)
	clouds.append({"c": c, "p": Vector3(c[0], c[1], c[2]), "node": n, "rain": rain})

func _umbrellas(k: Kit, rnd) -> void:
	var looks := [[Mats.EDGE, Color.WHITE], [Mats.YELLOW, Mats.ORANGE], [Mats.BLUE, Color.WHITE], [Mats.PURPLE, Color("ffd6f0")], [Mats.MINT, Color("fff3b8")], [Mats.RED, Color.WHITE]]
	var meshes := looks.map(func(l): return _brolly(l[0], l[1]))
	for i in rnd.contestants.size():
		var c: Contestant = rnd.contestants[i]
		# the player always gets the red and white one
		var n := k._mesh(meshes[5] if c.is_player else meshes[i % 5], Mats.paint())
		k.soft(n)
		if c.is_player:
			k.worn(n)
		n.visible = false
		brollies[c] = n
		opened[c] = 0.0

static func _brolly(a: Color, b: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# eight puffy panels
	for i in 8:
		for j in 4:
			var quad := []
			for q in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var u: float = (i + q[0]) / 8.0 * TAU
				var w: float = (j + q[1]) / 4.0
				var r := sin(w * PI * 0.5) * 1.35
				quad.append(Vector3(cos(u) * r, cos(w * PI * 0.5) * 0.78, sin(u) * r))
			for t in [[0, 1, 2], [0, 2, 3]]:
				for v in t:
					st.set_normal(Vector3(quad[v].x, quad[v].y * 2.0 + 0.2, quad[v].z).normalized())
					st.add_vertex(quad[v])
				# and the inside
				for v in [t[0], t[2], t[1]]:
					st.set_normal(Vector3(quad[v].x, -0.6, quad[v].z).normalized())
					st.add_vertex(quad[v] * 0.985)
	var canopy := st.commit()
	# one colour per panel: split it into wedges
	var arr := canopy.surface_get_arrays(0)
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var parts := []
	for half in 2:
		var pv := PackedVector3Array()
		var pn := PackedVector3Array()
		var per := pts.size() / 8
		for i in pts.size():
			if int(i / per) % 2 == half:
				pv.append(pts[i])
				pn.append(nrm[i])
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = pv
		out[Mesh.ARRAY_NORMAL] = pn
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		parts.append([m, Transform3D(), a if half == 0 else b])
	parts.append([Mats.tube(0.045, 0.045, 1.35, 8), Transform3D(Basis(), Vector3(0, 0.1, 0)), Color("fffaf0")])
	parts.append([Mats.ball(0.1, 8), Transform3D(Basis(), Vector3(0, 0.84, 0)), a])
	return Mats.toy_mesh(parts)

func cloud_at(i: int, t: float) -> Vector3:
	var c: Array = all_clouds[i]
	return Vector3(c[0] + sin(t * c[4] + c[5]) * c[3], c[1] + sin(t * 1.3 + c[5]) * 0.4, c[2])

func lift_at(p: Vector3) -> float:
	for d in drafts:
		if p.y > d[3] - 6.0 and p.y < d[4] and Vector2(p.x - d[0], p.z - d[1]).length() < d[2]:
			return RISE * clampf((d[4] - p.y) / 3.0, 0.12, 1.0)
	return 0.0

func update(t: float, dt: float, rnd) -> void:
	time = t
	for s in swirls:
		var d: Array = s[1]
		var k := fmod(s[2] + t * 0.42, 1.0)
		s[0].position = Vector3(d[0], lerpf(d[3], d[4], k), d[1])
		var r: float = d[2] * (0.75 + 0.3 * k) * minf(1.0, minf(k, 1.0 - k) * 8.0)
		s[0].scale = Vector3(r, r, r)
	for s in streaks:
		s.u = fposmod(s.u + s.v * dt / 38.0, 1.0)
		s.sheet.set_instance_transform(s.nr, Transform3D(Basis.from_scale(Vector3(clampf(minf(s.u, 1.0 - s.u) * 8.0, 0.05, 1.0), 1, 1)), (s.at as Vector3) + Vector3(s.u * 38.0 - 19.0, sin(s.u * 9.0 + s.at.z) * 0.5, 0)))
	for i in clouds.size():
		var c: Dictionary = clouds[i]
		c.p = cloud_at(i, t)
		c.node.position = c.p
		c.rain.position.y = -fmod(t * 5.0, 0.8)
	for h in hoops:
		h.pulse = move_toward(h.pulse, 0.0, dt * 2.5)
		h.node.rotation.z = t * 0.8
		h.node.scale = Vector3.ONE * (1.0 + 0.25 * h.pulse + sin(t * 3.0) * 0.02)
	for c in rnd.contestants:
		_fly(c, dt, rnd)

func _fly(c: Contestant, dt: float, rnd) -> void:
	var n: MeshInstance3D = brollies[c]
	opened[c] = move_toward(opened[c], 1.0 if c.gliding and not c.hidden_out else 0.0, dt * 7.0)
	n.visible = opened[c] > 0.02
	var p: Vector3 = c.global_position
	if c.status == "active" and not c.hidden_out:
		# no pushing inside the rising air, or nobody would get out at the top
		var free := c.gliding and lift_at(p) > 0.0
		c.collision_layer = 0 if free else Kit.L_CHAR
		c.collision_mask = Kit.L_WORLD | Kit.L_OBST if free else Kit.L_WORLD | Kit.L_CHAR | Kit.L_OBST
	if n.visible and c != rnd.watch:
		# somebody else's umbrella right in front of the lens hides the way
		var cam := c.get_viewport().get_camera_3d()
		if cam and cam.global_position.distance_to(p + Vector3(0, 1.5, 0)) < 5.0:
			n.visible = false
	if n.visible:
		var o: float = opened[c]
		var v := c.linear_velocity
		var wide := 0.25 + 0.75 * ease(o, 0.4)
		n.transform = Transform3D(Basis.from_euler(Vector3(clampf(v.z * 0.022, -0.35, 0.35), c.cid, clampf(-v.x * 0.022, -0.35, 0.35))).scaled_local(Vector3(wide, 1.35 - 0.35 * o, wide)), p + Vector3(0, 1.5, 0))
	if c.grounded or c.hidden_out or rnd.phase == "countdown":
		return
	for cl in clouds:
		if p.distance_to(cl.p) < CLOUD_R + 0.4 and c.soaked <= 0.0 and c.state == "normal":
			c.soaked = 1.0 if layout == 0 else 0.6          # over a long drop a whole second would be the end
			c.linear_velocity = Vector3(c.linear_velocity.x * 0.5, minf(c.linear_velocity.y, -3.0), c.linear_velocity.z * 0.5)
			Fx.splash(p, Color("8fd4ff"))
			Sfx.play("splash", p, 0.6, 0.1, 1.4)
			Sfx.voice("hit", c, 0.6)
			c.model.kick(-3.0)
			if c == rnd.watch:
				rnd.jolt("hit", 0.5)
	for i in hoops.size():
		var h: Dictionary = hoops[i]
		if absf(p.z - h.p.z) < 0.6 and Vector2(p.x - h.p.x, p.y - h.p.y).length() < HOOP_R and boosted.get(c, -1) != i:
			boosted[c] = i
			h.pulse = 1.0
			c.linear_velocity = Vector3(c.linear_velocity.x * 0.6, maxf(c.linear_velocity.y, 3.5), -BOOST)
			c.model.kick(3.0)
			Fx.ring(h.p, Mats.YELLOW, 5.0, 0.4)
			Sfx.play("whoosh", p, 0.9 if c == rnd.watch else 0.35, 0.05, 1.3)
			if c == rnd.watch:
				Sfx.play("star", null, 0.8)
				rnd.jolt("bounce", 1.0)

func bot_think(b, _dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var i := 0
	while i < route.size() - 1 and p.z < route[i][0] + (1.5 if route[i][2] == null else 0.0):
		i += 1
	if b.memo.get("leg", -1) != i:
		b.memo.leg = i
		var xs: Array = route[i][1]
		b.memo.x = float(xs.pick_random()) if randf() < 0.75 else float(xs.reduce(func(m, x): return x if absf(x - p.x) < absf(m - p.x) else m))
		b.memo.x += b.gauss() * (1.7 - b.p.skill)
	var leg: Array = route[i]
	var to := Vector2(b.memo.x - p.x, leg[0] - p.z)
	# how much of the side wind it steers against
	var drift: float = b.c.wind.x * (0.75 + 0.25 * b.p.skill) / Contestant.GLIDE_SPEED if not c.grounded else b.c.wind.x / 8.2
	# off a deck the next stop may be a long way to the side: go forward first
	var m := Vector2(clampf(to.x * 0.3, -0.75, 0.75), -1.0)
	if leg[2] != null and to.length() < 3.0 and c.grounded == false:
		m = to * 0.5
	m.x -= drift
	m = m.limit_length(1.0) * b.p.speed
	if c.grounded:
		c.input.hold = true
		if think:
			b.hop(m, t)
		return m
	# rising air: stay inside until there is enough height for the next flight
	var lift := lift_at(p)
	if lift > 0.0:
		for d in drafts:
			if Vector2(p.x - d[0], p.z - d[1]).length() < d[2] and p.y < d[4] - 7.0 + 3.5 * b.p.skill:
				return (Vector2(d[0] - p.x, d[1] - p.z) - Vector2(c.linear_velocity.x, c.linear_velocity.z) * 0.35).limit_length(1.0)
	# too low to reach the next deck: any rising air ahead is welcome
	if leg[2] == null and t > b.memo.get("up", 0.0):
		var j := i
		while route[j][2] == null:
			j += 1
		if p.y - (p.z - route[j][0]) * 0.19 < route[j][2]:
			for d in drafts:
				var way := Vector2(d[0] - p.x, d[1] - p.z)
				if way.y < 0.0 and way.y > -45.0 and p.y - way.length() * 0.19 > d[3] - 5.0 and absf(way.x) < 4.0 - way.y * 0.8:
					c.input.hold = true
					return (way.normalized() - Vector2(drift, 0)).limit_length(1.0)
	# too low for the next landing: make for a trampoline
	if c.launched:
		b.memo.up = t + 2.2          # just thrown up: forward now, not back onto it
	if leg[2] != null and t > b.memo.get("up", 0.0) and p.y - 0.9 - maxf(0.0, to.length() - 6.0) * 0.26 < leg[2]:
		var best = null
		for f in floats:
			var way := Vector2(f[0] - p.x, f[2] - p.z)
			if f[2] > leg[0] and way.y < 1.0 and p.y > f[1] and way.length() * 0.24 < p.y - f[1] and (best == null or way.length() < best.length()):
				best = way
		if best != null and b.p.skill > 0.35:
			c.input.hold = best.length() > 1.6
			return (best * 0.6 - Vector2(c.linear_velocity.x, c.linear_velocity.z) * 0.08).limit_length(1.0)
	if think:
		b.memo.erase("dodge")
		for k in clouds.size():
			var q := cloud_at(k, t + 0.6)
			if q.z < p.z + 1.0 and p.z - q.z < 9.0 and absf(q.y - p.y) < 3.6 and absf(q.x - p.x) < 3.4 and randf() > b.p.mistake:
				b.memo.dodge = Vector2(0.9 if p.x > q.x else -0.9, -0.7)
		var hz: Dictionary = b.hazard_check(p, Vector2(0, -1), 9.0, t)
		if hz.t >= 0.0 and hz.t < 0.35 and randf() < b.p.skill:
			b.memo.dodge = Vector2(0.0, 0.3)
		# far above the landing spot: shut the umbrella for a moment
		var spare: float = p.y - 0.9 - (leg[2] if leg[2] != null else -99.0) - maxf(0.0, to.length() - 2.5) * 0.3
		c.input.hold = not (leg[2] != null and spare > 2.4 and to.length() < 14.0)
		# a hoop lies lower: drop to its height, open again in time
		if leg.size() > 3 and p.y > leg[3] + 1.2 + to.length() * 0.18 and randf() < 0.3 + b.p.skill:
			c.input.hold = c.linear_velocity.y < -9.0
	return b.memo.get("dodge", m)
