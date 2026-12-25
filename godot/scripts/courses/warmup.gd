extends Course
## The introduction: one lesson after the other on a short course, with a coach who shows every move first.
## It never comes up in a show and counts for nothing.

## to: where the lesson is over, wait: where the coach waits for the player before showing the next move,
## use: the button that lights up, show: what the racer has learned to use so far
const STEPS := [
	{"title": "RUN", "use": "stick", "to": -17.0, "wait": -20.0, "at": 0.0,
		"touch": "Slide your thumb on the left side to run.\nSlide on the right side to look around.", "keys": "Run with {move}.\nDrag with the mouse to look around.", "pad": "Run with the left stick,\nlook around with the right one.",
		"again": "Follow the coach. The arrow in front of you shows the way."},
	{"title": "JUMP", "use": "jump", "to": -42.5, "wait": -45.5, "at": 0.0,
		"touch": "Press JUMP at the edge.\nHold it longer to jump higher.", "keys": "Press {jump} at the edge.\nHold it longer to jump higher.", "pad": "Press {jump} at the edge.\nHold it longer to jump higher.",
		"again": "Run towards the gap and jump at the last moment."},
	{"title": "DIVE", "use": "dive", "to": -60.5, "wait": -63.5, "at": 0.0,
		"touch": "Too wide for a jump!\nJUMP first, then DIVE in the air.", "keys": "Too wide for a jump!\n{jump} first, then {dive} in the air.", "pad": "Too wide for a jump!\n{jump} first, then {dive} in the air.",
		"again": "Take a run-up. Dive when you are at the top of your jump."},
	{"title": "CLIMB", "use": "grab", "to": -73.5, "wait": -78.0, "at": 3.2,
		"touch": "Too high! JUMP at the wall\nand keep GRAB pressed.", "keys": "Too high! {jump} at the wall\nand keep {grab} pressed.", "pad": "Too high! {jump} at the wall\nand keep {grab} pressed.",
		"again": "Keep running against the wall while you hold it."},
	{"title": "WATCH OUT", "use": "", "to": -94.0, "wait": -96.5, "at": 3.2,
		"touch": "Whatever is red knocks you over.\nJump over the bar when it comes.", "keys": "Whatever is red knocks you over.\nJump over the bar when it comes.", "pad": "Whatever is red knocks you over.\nJump over the bar when it comes.",
		"again": "Wait outside until the bar has passed, then run."},
	{"title": "BOUNCE", "use": "stick", "to": -109.0, "wait": -114.0, "at": 6.4,
		"touch": "Run onto the green cushion.\nIt throws you up to the finish!", "keys": "Run onto the green cushion.\nIt throws you up to the finish!", "pad": "Run onto the green cushion.\nIt throws you up to the finish!",
		"again": "Keep running forward while you are in the air."},
]
const LINE := -118.0
const LANE := 2.6                 # the coach keeps to the right, so the player always sees the move

var step := 0
var tries := 0                    # slips since the coach showed the move
var help := false                 # the card gives one more tip
var before := 0                   # falls and knock-downs the player had when the lesson began
var lead := 0                     # the lesson the coach is showing
var again_t := 0.0
var stars: Array = []
var arrow: Node3D
var now := 0.0

func _init() -> void:
	mode = "race"
	kill_y = -8.0
	sea_y = -12.0
	finish_z = LINE
	finish_min_y = 5.0
	time_limit = 100000.0
	custom_ai = true
	for i in range(1, STEPS.size()):
		var s: Dictionary = STEPS[i - 1]
		var z: float = [0.0, -21.0, -46.5, -61.5, -76.0, -96.0][i]
		var y: float = s.at
		checkpoints.append({"test": func(p: Vector3) -> bool: return p.z < s.to and p.y > y - 0.5, "spawn": {"x": [-2.0, 0.5], "y": y + 1.2, "z": [z, z - 1.0]}})

func build(k: Kit, _round) -> void:
	var mint := Color("d8ffef")
	k.plat(Vector3(0, -0.5, 0), Vector3(14, 1, 18), Color("fff0d2"), Color("ffdca3"))
	k.plat(Vector3(0, -0.5, -17.5), Vector3(14, 1, 17), Color("fff0d2"), Color("ffdca3"))
	k.bleachers(Vector3(-11, -1, -2), PI / 2, 16)
	k.bleachers(Vector3(11, -1, -2), -PI / 2, 16)
	# jump: two gaps, the second one wider
	k.plat(Vector3(0, -0.5, -32.6), Vector3(12, 1, 7.4), Color("d8ecff"), Color("bcdcff"), Mats.BLUE)
	k.plat(Vector3(0, -0.5, -46.3), Vector3(12, 1, 12), Color("d8ecff"), Color("bcdcff"), Mats.BLUE)
	# dive: further than any jump
	k.plat(Vector3(0, -0.5, -64.95), Vector3(12, 1, 12.1), Color("ffe3f1"), Color("ffc9e3"), Mats.HOT)
	# climb: higher than any jump
	k.plat(Vector3(0, 1.1, -83.5), Vector3(12, 4.2, 25), mint, Color("b5f5dc"), Mats.PURPLE)
	k.sweeper(Vector3(0, 3.2, -87), 5.6, 0.6, Callable(), 1.25, 0.4, 1, 0.38, Mats.RED, 9.0)
	k.plat(Vector3(0, 1.1, -100), Vector3(12, 4.2, 8), mint, Color("b5f5dc"), Mats.PURPLE)
	k.bounce_pad(Vector3(0, 3.2, -102.0), Vector2(8.5, 3.0), 17.0, Vector2(0, -3.0), Mats.MINT)
	finish_zone(k, -106, 6.4, 16, 22, LINE)
	for a in [[-9.6, 0.0, "RUN", Mats.ORANGE], [-24.4, 0.0, "JUMP", Mats.YELLOW], [-50.6, 0.0, "DIVE", Mats.BLUE], [-66.5, 0.0, "CLIMB", Mats.HOT], [-79.5, 3.2, "WATCH OUT", Mats.RED], [-97.0, 3.2, "BOUNCE", Mats.MINT]]:
		k.arch(Vector3(0, a[1], a[0]), 12.5, a[3], a[2])
	for q in [[0, -1], [-17.5, -1], [-32.6, -1], [-46.3, -1], [-65.5, -1], [-83.5, -1], [-100, -1]]:
		for s in [-1, 1]:
			k.pillar(Vector3(s * 4.0, 0, q[0]), 0.9, q[1], -22, Mats.EDGE)
	for i in 6:
		var s := -1 if i % 2 else 1
		k.balloon(Vector3(s * 12.0, 6.0 + i % 3, -22.0 - i * 16.0), [Mats.YELLOW, Mats.BLUE, Mats.HOT, Mats.MINT][i % 4])
	# stars to steer for: nothing depends on them
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(Vector2.from_angle(PI / 2 + PI * i / 5.0) * (0.62 if i % 2 == 0 else 0.3))
	var gold := Mats.mat(Color("ffd23f"), 0.3, 0.0, Color("ffb300"), 0.7)
	for p in [Vector3(-3.6, 1.1, -5), Vector3(3.6, 1.1, -11.5), Vector3(-3.0, 1.1, -18), Vector3(0, 2.7, -27.4), Vector3(0, 2.8, -38.3), Vector3(0, 3.0, -56), Vector3(0, 4.9, -72.5), Vector3(0, 9.6, -104.2)]:
		var n := Node3D.new()
		n.position = p
		k.root.add_child(n)
		for d in 3:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var w: float = [1.0, 0.8, 0.5][d]
			var h: float = [0.1, 0.17, 0.21][d]
			for i in 10:
				var a: Vector2 = pts[i] * w
				var b: Vector2 = pts[(i + 1) % 10] * w
				for f in [1.0, -1.0]:
					var tri := [Vector3(0, 0, h * f), Vector3(b.x, b.y, h * f), Vector3(a.x, a.y, h * f)]
					if f < 0.0:
						tri.reverse()
					for v in tri:
						st.set_normal(Vector3(0, 0, f))
						st.add_vertex(v)
				for v in [[a, h], [b, h], [a, -h], [a, -h], [b, h], [b, -h]]:
					st.set_normal(Vector3((a + b).x, (a + b).y, 0).normalized())
					st.add_vertex(Vector3(v[0].x, v[0].y, v[1]))
			k._mesh(st.commit(), gold, Transform3D.IDENTITY, n)
		k.soft(n)
		stars.append({"node": n, "t": 0.0})
	arrow = Node3D.new()
	k.root.add_child(arrow)
	k._mesh(Mats.toy_mesh([[Mats.tube(0.0, 0.62, 0.9, 4), Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(1, 1, 0.35)), Vector3.ZERO), Color("ffd23f")], [Mats.rbox(Vector3(0.42, 0.2, 0.9), 0.08), Transform3D(Basis(), Vector3(0, 0, 0.8)), Color("ffd23f")]]), Mats.paint(), Transform3D.IDENTITY, arrow)
	arrow.scale = Vector3.ONE * 1.5
	k.soft(arrow)

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		out.append({"pos": Vector3(0.0 if i == 0 else LANE, 1.2, 4.5 if i == 0 else 1.0), "yaw": PI})
	return out

func way() -> Array[Vector3]:
	return [Vector3(0, 0, 4), Vector3(0, 0, -60), Vector3(0, 6.4, LINE)]

func _slips(c: Contestant) -> int:
	return c.stats.falls + c.stats.knocks

func update(t: float, dt: float, rnd) -> void:
	now = t
	var who: Contestant = rnd.player
	if who == null or rnd.phase == "over":
		lesson = {}
		arrow.visible = false
		return
	var p := who.global_position
	# further than this lesson, and with both feet on the ground?
	while step < STEPS.size() - 1 and p.z < STEPS[step].to and p.y > STEPS[step].at + 0.4 and who.grounded:
		step += 1
		tries = 0
		help = false
		before = _slips(who)
		again_t = 0.0
		Sfx.play("chime", null, 0.8, 0.0, 1.0 + 0.06 * step)
		Fx.confetti(p + Vector3(0, 1.4, 0), 18, 3.0)
		rnd.announce.emit("+ " + ["", "WELL DONE!", "GREAT JUMP!", "WHAT A DIVE!", "UP YOU GO!", "NICELY DODGED!"][step], Mats.YELLOW)
	if _slips(who) > before:
		before = _slips(who)
		tries += 1
		again_t = 0.0
	again_t += dt
	# stuck for a while counts as a try as well
	help = help or tries > 0 or again_t > 16.0
	lesson = {"i": step, "n": STEPS.size(), "again": help}
	for s in stars:
		s.node.rotation.y = t * 2.2
		if s.t <= 0.0 and s.node.global_position.distance_to(p) < 1.75:
			s.t = 0.001
			Sfx.play("star", s.node.global_position, 0.8, 0.05)
			Fx.ring(s.node.global_position, Mats.YELLOW, 1.2, 0.35)
		if s.t > 0.0:
			s.t += dt * 4.0
			s.node.scale = Vector3.ONE * maxf(0.001, 1.0 + s.t - s.t * s.t * 2.0)
			s.node.visible = s.t < 1.0
	arrow.visible = step == 0 and p.z > -16.0
	arrow.position = p + Vector3(0, 0.3, -3.2 - 0.35 * absf(sin(t * 4.0)))

## The coach runs ahead, waits, and shows the move as soon as the player is there. After two slips he shows it again.
func bot_think(b, _dt: float, t: float, _think: bool) -> Vector2:
	var c: Contestant = b.c
	var who: Contestant = b.round_ref.player
	var p := c.global_position
	if who == null or who == c:
		# nobody to teach (tests): just run the course
		who = c
	var wait: float = STEPS[lead].wait
	var shown := lead > step or lead == step and p.z <= wait
	var behind := lead < step and who.global_position.z < p.z - 7.0          # somebody who knows it all already
	if (tries >= 2 and shown or behind) and c.grounded and who.fall_t == 0.0:
		if shown:
			tries = 0
		lead = step
		var z: float = 0.0 if step == 0 else STEPS[step - 1].wait
		var y: float = 0.0 if step == 0 else STEPS[step - 1].at
		Fx.puff(p, 6)
		c.respawn(Vector3(LANE, y + 1.1, z), PI)
		b.memo.clear()
		return Vector2.ZERO
	if c.fall_t > 0.0:
		b.memo.clear()
	if p.z <= wait and c.grounded:
		var near := who == c or who.global_position.z < wait + 9.0 and who.global_position.y > float(STEPS[lead].at) - 1.0
		if near and lead < STEPS.size() - 1:
			lead += 1
			b.memo.clear()
		else:
			# look back and wave until the player has caught up
			var back := Vector2(who.global_position.x - p.x, who.global_position.z - p.z)
			c.yaw = lerp_angle(c.yaw, atan2(back.x, back.y), 0.12)
			if c.fidget_t <= 0.0 and c.linear_velocity.length() < 0.5:
				c.emote("Wave" if step < STEPS.size() - 1 else "Victory")
			return Vector2.ZERO if who != c else Vector2(0, -1)
	c.fidget_t = 0.0
	var m := Vector2(clampf(LANE - p.x, -0.6, 0.6), -1.0).limit_length(1.0)
	var jumps := [[-24.9, "a"], [-35.3, "b"], [-51.3, "dive"], [-69.4, "climb"]]
	for j in jumps:
		if p.z < j[0] and p.z > j[0] - 1.6 and c.grounded and not b.memo.has(j[1]):
			b.memo[j[1]] = t
			c.input.jump = true
	if b.memo.has("dive") and not c.grounded and c.linear_velocity.y < 0.5 and t - b.memo.dive > 0.1 and not b.memo.has("dived"):
		b.memo.dived = true
		c.input.dive = true
	c.input.hold = true
	b.grab_t = 0.3 if b.memo.has("climb") and p.y < 3.6 else 0.0
	if p.z < -78.0 and p.z > -95.0:
		b.hop(m, t)
	return m
