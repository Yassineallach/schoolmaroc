extends Course
## Race: walls of light roll down from the lighthouse. Whoever stands in the open is blown back, so run from shell to shell.

const FROM := -158.0          # the light starts here
const TO := -9.0              # and fades out here
var speed := 13.0
var every := 72.0             # metres between two walls of light
const COUNT := 3
const HW := 2.5               # half the width of a shell
const SHELTER := 3.8          # how far the safe patch reaches behind it

## Each row: z, the shells' x, and how far they slide.
var rows := [
	[-20.0, [-7.0, 0.0, 7.0], 0.0], [-32.0, [-4.0, 4.0], 0.0], [-44.0, [-7.5, 0.0, 7.5], 0.0], [-56.0, [-4.5, 4.5], 0.0],
	[-70.0, [-5.0, 5.0], 0.0], [-83.0, [-5.0, 5.0], 0.0], [-96.0, [-5.0, 5.0], 0.0],
	[-113.0, [-5.0, 5.0], 2.8], [-125.0, [-5.0, 5.0], 3.0], [-137.0, [-5.0, 5.0], 3.2]]

## The floors: middle z, middle x, width, length, tint, low walls or not.
var floors := [[-35.5, 0.0, 22.0, 53.0, "blue", true], [-69.8, 0.0, 18.0, 10.0, "lilac", false], [-82.8, 0.0, 18.0, 10.0, "lilac", false],
	[-95.8, 0.0, 18.0, 10.0, "lilac", false], [-127.0, 0.0, 22.0, 46.0, "mint", true]]
## Belts between them that run towards the start: middle z and length.
var belts := []

var sheets: Array = []        # [wall of light, beam from the lamp]
var lamp: Node3D
var blown := {}
var tower := Vector3(0, 27, -186)

func arrange() -> void:
	if layout == 1:
		# narrow quays left and right, with a wide place in the middle to catch up
		speed = 13.5
		every = 80.0
		rows = [[-20.0, [-6.0, 6.0], 0.0], [-34.5, [-7.2, -1.0], 0.0], [-47.0, [1.0, 7.2], 0.0], [-59.5, [-7.2, -1.0], 0.0],
			[-74.0, [-7.5, 0.0, 7.5], 0.0], [-87.0, [-4.5, 4.5], 2.6],
			[-101.5, [1.0, 7.2], 0.0], [-114.0, [-7.2, -1.0], 0.0], [-126.5, [1.0, 7.2], 0.0], [-140.0, [-5.0, 5.0], 2.6]]
		floors = [[-17.6, 0.0, 22.0, 17.2, "blue", true], [-34.0, -4.1, 12.5, 10.4, "lilac", false], [-46.5, 4.1, 12.5, 10.4, "pink", false], [-59.0, -4.1, 12.5, 10.4, "lilac", false],
			[-79.6, 0.0, 22.0, 26.4, "mint", true], [-101.0, 4.1, 12.5, 10.4, "lilac", false], [-113.5, -4.1, 12.5, 10.4, "pink", false], [-126.0, 4.1, 12.5, 10.4, "lilac", false], [-142.0, 0.0, 22.0, 16.0, "gold", true]]
	elif layout == 2:
		# every shell is on the move, and belts pull back between the rows
		every = 76.0
		rows = [[-20.0, [-6.5, 0.0, 6.5], 2.0], [-33.0, [-5.0, 5.0], 2.6], [-46.0, [-6.5, 0.0, 6.5], 2.2], [-59.0, [-5.0, 5.0], 3.0], [-72.0, [-6.0, 6.0], 2.4],
			[-89.0, [-6.5, 0.0, 6.5], 2.2], [-102.0, [-5.0, 5.0], 3.2], [-115.0, [-6.0, 6.0], 2.6], [-128.0, [-5.0, 5.0], 3.2], [-140.0, [-6.5, 0.0, 6.5], 2.2]]
		floors = [[-23.0, 0.0, 22.0, 28.0, "blue", true], [-46.0, 0.0, 22.0, 6.0, "blue", true], [-65.5, 0.0, 22.0, 21.0, "pink", true],
			[-94.75, 0.0, 22.0, 32.5, "mint", true], [-121.0, 0.0, 22.0, 8.0, "mint", true], [-141.0, 0.0, 22.0, 18.0, "gold", true]]
		belts = [[-40.0, 6.0], [-52.0, 6.0], [-114.0, 6.0], [-128.5, 7.0]]
	mode = "race"
	finish_z = -156.0
	time_limit = 150.0
	flyover = [Vector3(0, 20, -172), Vector3(14, 15, -130), Vector3(-14, 13, -86), Vector3(10, 11, -40), Vector3(0, 8, 16)]
	checkpoints = [
		{"test": func(p: Vector3) -> bool: return p.z < -57 and p.y > -2, "spawn": {"x": [-6, 6], "y": 1.2, "z": [-53.6, -54.6]}},
		{"test": func(p: Vector3) -> bool: return p.z < -104 and p.y > -2, "spawn": {"x": [-7, 7], "y": 1.2, "z": [-109.6, -111]}},
	]
	_nav()

func shell_x(row: int, i: int, t: float) -> float:
	var r: Array = rows[row]
	return r[1][i] + (r[2] * sin(0.75 * t + row * 1.9) if r[2] > 0.0 else 0.0)

## Where wall of light j is at time t; walls past the end wait out of sight.
func light_z(j: int, t: float) -> float:
	return FROM + fposmod(t * speed + j * every, every * COUNT)

## Seconds until the next wall of light meets a racer who runs towards it at this speed.
func meets(z: float, run: float, t: float) -> float:
	var soon := 99.0
	for j in COUNT:
		var gap := z - light_z(j, t)
		if gap < -0.6:
			gap += every * COUNT
		soon = minf(soon, maxf(gap, 0.0) / (speed + run))
	return soon

func sheltered(p: Vector3, t: float) -> bool:
	for r in rows.size():
		var deep: float = p.z - rows[r][0]
		if deep < -0.4 or deep > SHELTER:
			continue
		for i in rows[r][1].size():
			if absf(p.x - shell_x(r, i, t)) < HW + 0.1:
				return true
	return false

func build(k: Kit, _round) -> void:
	start_area(k, 24, 18, 0)
	for f in floors:
		var t: Array = Track.TINTS[f[4]]
		k.plat(Vector3(f[1], -0.5, f[0]), Vector3(f[2], 1, f[3]), t[0], t[1], t[2])
		for sx in ([-1.0, 1.0] if f[3] > 20.0 else [0.0]):
			k.pillar(Vector3(f[1] + sx * 7, 0, f[0]), 1.2, -1, -22, t[2])
		if f[5]:
			for sx in [-1.0, 1.0]:
				k.wall(Vector3(sx * 11.2, 0.4, f[0]), Vector3(0.6, 0.8, f[3]), Mats.YELLOW)
	for b in belts:
		k.conveyor(Vector3(0, -0.5, b[0]), Vector3(22, 1, b[1]), Vector2(0, 1), 2.4, Mats.PURPLE)
	for sx in [-1, 1]:
		k.lamp_line(Vector3(sx * 11.6, 5, -10), Vector3(sx * 11.6, 5, -60))
	var shapes := [_shell(Mats.EDGE, Color("ff7aac")), _shell(Mats.ORANGE, Color("ffa766")), _shell(Mats.PURPLE, Color("a78bff"))]
	var patch := Mats.rbox(Vector3(HW * 2, 0.06, SHELTER - 0.4), 0.02)
	for r in rows.size():
		for i in rows[r][1].size():
			var g := Node3D.new()
			k._mesh(shapes[(r + i) % 3], Mats.paint(), Transform3D.IDENTITY, g)
			# the painted patch shows how far the shelter reaches
			var pm := k._mesh(patch, Mats.mat(Color("6f7bd8"), 0.7), Transform3D(Basis(), Vector3(0, 0.02, SHELTER / 2 + 0.1)), g)
			pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var z: float = rows[r][0]
			var rr := r
			var ii: int = i
			var m := k.mover(g, k.fit(_shell_parts(Color.WHITE, Color.WHITE)),
				func(t: float) -> Transform3D: return Transform3D(Basis(), Vector3(shell_x(rr, ii, t), 0, z)))
			m.set_meta("no_climb", true)
	finish_zone(k, -150, 0, 24, 20, finish_z)
	_lighthouse(k)

## A scallop shell standing on its edge.
static func _shell(col: Color, light: Color) -> ArrayMesh:
	return Mats.toy_mesh(_shell_parts(col, light))

static func _shell_parts(col: Color, light: Color) -> Array:
	var parts := [[Mats.rbox(Vector3(3.0, 0.8, 1.2), 0.3), Transform3D(Basis(), Vector3(0, 0.35, 0)), col]]
	for i in 7:
		var a := (i - 3) * 0.36
		var long := 3.05 - absf(i - 3) * 0.14
		var up := Basis(Vector3.BACK, -a)
		var cap := CapsuleMesh.new()
		cap.radius = 0.46
		cap.height = long
		cap.radial_segments = 12
		cap.rings = 3
		parts.append([cap, Transform3D(up * Basis.from_scale(Vector3(1.0, 1.0, 0.85)), up * Vector3(0, long / 2, 0) + Vector3(0, 0.25, 0)), col if i % 2 else light])
	return parts

func _lighthouse(k: Kit) -> void:
	k.cyl_plat(Vector3(tower.x, -4, tower.z), 11, 6, Color("d8ffef"), Color("b5f5dc"), Mats.MINT)
	var parts := []
	for i in 6:
		var r0 := 4.6 - i * 0.36
		parts.append([Mats.tube(r0, r0 - 0.36, 4.2, 28), Transform3D(Basis(), Vector3(0, 1.0 + i * 4.2, 0)), Mats.RED if i % 2 == 0 else Color("fffafa")])
	parts.append([Mats.tube(3.6, 3.9, 0.8, 28), Transform3D(Basis(), Vector3(0, 24.4, 0)), Mats.YELLOW])
	parts.append([Mats.tube(3.4, 0.2, 3.0, 28), Transform3D(Basis(), Vector3(0, 30.6, 0)), Mats.RED])
	parts.append([Mats.ball(0.6), Transform3D(Basis(), Vector3(0, 32.3, 0)), Mats.YELLOW])
	k.toy("lighthouse", Vector3(tower.x, 0, tower.z))
	k.solid(parts, Transform3D(Basis(), Vector3(tower.x, 0, tower.z)))
	k._mesh(Mats.tube(2.3, 2.3, 4.2, 24), Mats.mat(Color("fff6c8"), 0.3, 0.0, Color("ffe98a"), 1.3), Transform3D(Basis(), tower))
	var wall := Mats.rbox(Vector3(22, 3.4, 0.5), 0.2)
	var tri := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3(11, 0, -1), Vector3(-11, 0, -1)])
	tri.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	# the wall gets thin close to the camera: no white flash when it rolls past
	var sheet := Mats.glow(Color(1.0, 0.8, 0.3, 0.2 if G.calm() else 0.34))
	sheet.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	sheet.distance_fade_min_distance = 5.0
	sheet.distance_fade_max_distance = 24.0
	for j in COUNT:
		var w := k._mesh(wall, sheet)
		var foot := k._mesh(Mats.rbox(Vector3(22, 0.12, 0.7), 0.05), Mats.mat(Mats.YELLOW, 0.4, 0.0, Mats.YELLOW, 0.5), Transform3D(Basis(), Vector3(0, -1.66, 0)), w)
		foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var beam := k._mesh(tri, Mats.glow(Color(1.0, 0.9, 0.55, 0.07)))
		for m in [w, beam]:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.custom_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
		sheets.append([w, beam])

func update(t: float, _dt: float, rnd) -> void:
	for j in COUNT:
		var z := light_z(j, t)
		var on := z < TO
		sheets[j][0].visible = on
		sheets[j][1].visible = on
		if not on:
			continue
		var fade := clampf((TO - z) / 6.0, 0.0, 1.0)
		sheets[j][0].position = Vector3(0, 1.7, z)
		sheets[j][0].scale = Vector3(1, maxf(0.05, fade), 1)
		var foot := Vector3(0, 0.1, z)
		sheets[j][1].transform = Transform3D(Basis(Vector3.RIGHT, Vector3.UP, tower - foot), tower)
		if rnd.phase != "play" or fade < 0.5:
			continue
		for c in rnd.contestants:
			var p: Vector3 = c.global_position
			if c.hidden_out or c.status != "active" or p.y < -1.0 or p.y > 4.2 or absf(p.z - z) > 0.5 or blown.get(c.cid, -9.0) > t - 1.5:
				continue
			if sheltered(p, t):
				continue
			blown[c.cid] = t
			c.knock(Vector3(clampf(-p.x * 0.12, -1.0, 1.0), 6.0, 9.5), true)
			if c == rnd.watch:
				rnd.jolt("hit", 0.9)
				Sfx.play("horn", null, 0.8, 0.02)

## Middle and half width of the floor a row of shells stands on.
func _floor_at(z: float) -> Vector2:
	for f in floors:
		if absf(z - f[0]) <= f[3] / 2.0:
			return Vector2(f[1], f[2] / 2.0)
	return Vector2(0.0, 11.0)

func _shelter(b, r: int, t: float) -> int:
	var mine: int = b.memo.get("shell%d" % r, -1)
	if mine < 0:
		var best := INF
		for i in rows[r][1].size():
			var k: float = absf(shell_x(r, i, t) - b.c.global_position.x) + randf() * 6.0
			if k < best:
				best = k
				mine = i
		b.memo["shell%d" % r] = mine
		b.memo["bold%d" % r] = randf_range(0.72, 1.12) + b.p.caution * 0.12
	return mine

## Is there too little time to reach the next shell before the light comes?
func _late(b, r: int, z: float, t: float) -> bool:
	var next: float = rows[r + 1][0] + 2.2 if r + 1 < rows.size() else finish_z
	var run: float = 8.2 * b.p.speed
	var far := absf(z - next) + (2.4 if z > rows[r][0] + 0.6 else 0.0)
	return meets(z, run, t) < far / run * b.memo.get("bold%d" % r, 1.0)

func _nav() -> void:
	nav = [{"p": Vector3(0, 0, -7), "w": 8, "wait": func(b, t: float) -> bool: return meets(-9.0, 8.0, t) < 1.6 * (0.8 + b.p.caution * 0.4), "wait_dist": 2.4, "reach": 0.4}]
	for r in rows.size():
		var rr: int = r
		var z: float = rows[r][0]
		nav.append({
			"pf": func(t: float, b) -> Vector3: return Vector3(shell_x(rr, _shelter(b, rr, t), t), 0, z + 1.1),
			"wait": func(b, t: float) -> bool: return _late(b, rr, b.c.global_position.z, t),
			"wait_dist": 2.6, "reach": 0.45,
		})
		nav.append({
			"pf": func(t: float, b) -> Vector3:
				var x := shell_x(rr, _shelter(b, rr, t), t)
				var p: Vector3 = b.c.global_position
				if p.z > z + 0.9 and absf(p.x - x) < HW and meets(p.z, 0.0, t) < 0.9:
					return Vector3(x, 0, z + 1.3)          # changed its mind: back behind the shell
				var to := shell_x(rr + 1, _shelter(b, rr + 1, t), t) if rr + 1 < rows.size() else p.x * 0.5
				var side := signf(to - x) if absf(to - x) > 0.6 else (1.0 if p.x > x else -1.0)
				var goal := x + side * (HW + 0.75)
				var land := _floor_at(z)
				if absf(goal - land.x) > land.y - 0.9:
					goal = x - side * (HW + 0.75)
				return Vector3(goal, 0, z + 0.2),
			"reach": 0.0,          # only past it once it stands beside the shell
		})
	nav.append_array([{"p": Vector3(0, 0, -148), "w": 7}, {"p": Vector3(0, 0, -158), "w": 6, "final": true}, {"p": Vector3(0, 0, -165), "w": 7}])
