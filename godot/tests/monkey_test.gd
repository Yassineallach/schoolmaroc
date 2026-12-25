extends Node3D
## Twelve racers run, jump, dive and grab at random against everything while bots race around them.
## Watches every physics step for things that must never happen.
##   godot --headless --fixed-fps 60 --path . res://tests/monkey_test.tscn -- [seconds] [round ...]
## SEED=5 in front of the command gives another run.
## INSIDE   squeezed into something solid     STUCK  tries every direction and gets nowhere
## THROUGH  passed through a floor or a wall   THROWN faster than any obstacle should throw
## SHAKE    trembles while standing still      AIR HIT  knocked over with nothing near
const MONKEYS := 12
const IDLE := 3
## Rounds in which something visible knocks from a distance: the wave of light, bursting balloons and shells, the King's shock wave.
const AREA := ["lighthouse", "splash", "conch", "crab", "clam", "hothead"]
var fails := 0
var got := {}
var examples := {}

func _ready() -> void:
	var ids: Array = Array(OS.get_cmdline_user_args())
	var secs := 30.0
	if not ids.is_empty() and ids[0].is_valid_float():
		secs = float(ids.pop_front())
	if ids.is_empty():
		for kind in [Courses.RACES, Courses.SURVIVALS, Courses.LOGIC, Courses.POINTS, Courses.CHASES, Courses.TEAMS, Courses.GLIDES, Courses.BOSSES, Courses.RHYTHMS, Courses.BUMPERS, Courses.TAGS, Courses.SPLASHES, Courses.DELIVERIES, Courses.FINALS]:
			ids.append_array(kind)
	add_child(Fx.new())
	for id in ids:
		await play(id, secs)
	print("MONKEY ", "PASS" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit(1 if fails else 0)

func note(what: String, c: Contestant, more := "") -> void:
	got[what] = got.get(what, 0) + 1
	if not examples.has(what):
		examples[what] = []
	if examples[what].size() < 4:
		examples[what].append("%s %s%s" % [str(c.global_position.snappedf(0.1)), c.state, " " + more if more else ""])

func play(id: String, secs: float) -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 11)
	got = {}
	examples = {}
	var l := []
	for i in 32:
		var c := Contestant.new()
		c.setup(i, "R%d" % i, G.random_look(), i == 0)
		c.persona = G.make_persona("normal")
		l.append(c)
	var r := Round.new()
	r.setup(id, l, 20, false, null, true)
	add_child(r)
	r.build()
	r.start_countdown()
	r.countdown = 0.05
	var space := get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.28
	body.height = 1.05
	var near := SphereShape3D.new()
	near.radius = 2.0
	var q := PhysicsShapeQueryParameters3D.new()
	var mem := {}
	for i in l.size():
		mem[i] = {"at": l[i].global_position, "in": 0, "knocks": 0, "box": [], "turn": 0.0, "dir": Vector2.ZERO, "hot": 0, "shake": 0, "vy": 0.0, "still": 0}
	var solid := Kit.L_WORLD | Kit.L_OBST
	var frames := 0
	while r.phase != "over" and r.play_time < secs:
		await get_tree().physics_frame
		frames += 1
		for i in l.size():
			var c: Contestant = l[i]
			var m: Dictionary = mem[i]
			if c.hidden_out or c.status != "active" or c.seat != null or c.fall_t > 0.0:
				m.at = c.global_position
				m.box = []
				m.in = 0
				m.knocks = c.stats.knocks        # bumped while getting into a saddle: not to be counted later
				continue
			var p := c.global_position
			var monkey := i < MONKEYS
			if monkey:
				c.brain = null
				m.turn -= 1.0 / 60.0
				if m.turn <= 0.0:
					m.turn = randf_range(0.25, 1.1)
					m.dir = Vector2.from_angle(randf() * TAU) if i >= IDLE else Vector2.ZERO
					# half of the time towards the goal, so they see the whole course
					if i >= IDLE and randf() < 0.5:
						m.dir = Vector2(randf_range(-0.6, 0.6), -1).normalized()
				c.input.x = m.dir.x
				c.input.z = m.dir.y
				if i >= IDLE:
					c.input.jump = randf() < 0.03
					c.input.dive = randf() < 0.006
					c.input.grab = randf() < 0.3
					c.input.hold = randf() < 0.8
			var jumped: float = p.distance_to(m.at)
			# passed through something that stands still
			if jumped < 3.0 and jumped > 0.05:
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(m.at, p, Kit.L_WORLD))
				if not hit.is_empty() and hit.collider is StaticBody3D and hit.collider != c.ground_collider:
					note("THROUGH", c)
			# squeezed
			if frames % 4 == 0:
				q.shape = body
				q.transform = Transform3D(c.global_transform.basis.orthonormalized(), p)
				q.collision_mask = solid
				var touch := space.intersect_shape(q, 1)
				m.in = m.in + 1 if not touch.is_empty() else 0
				if m.in == 8:
					var o: Object = touch[0].collider
					note("INSIDE", c, "%s %s v=%s" % [o.get_class(), str(o.global_position.snappedf(0.1)), str(c.linear_velocity.snappedf(0.1))])
			# gets nowhere although it tries every way
			if monkey and i >= IDLE:
				m.box.append(p)
				if m.box.size() > 300:
					m.box.pop_front()
					if frames % 30 == 0:
						var b := AABB(m.box[0], Vector3.ZERO)
						for w in m.box:
							b = b.expand(w)
						if b.size.x < 0.45 and b.size.z < 0.45:
							note("STUCK", c)
							m.box = []
			# thrown
			var v := c.linear_velocity
			m.hot = m.hot + 1 if Vector3(v.x, maxf(v.y, 0.0), v.z).length() > 28.0 and not c.ballistic else 0
			if m.hot == 2:
				note("THROWN", c, str(v.snappedf(0.1)))
			# trembles
			if monkey and i < IDLE and c.grounded and c.state == "normal" and c.ground_collider is StaticBody3D:
				m.still += 1
				if m.vy * v.y < 0.0 and absf(v.y - m.vy) > 0.6:
					m.shake += 1
					if m.shake == 25:
						note("SHAKE", c)
			else:
				m.shake = 0
			m.vy = v.y
			# a knock needs somebody or something close by
			if c.stats.knocks != m.knocks:
				m.knocks = c.stats.knocks
				q.shape = near
				q.transform = Transform3D(Basis(), m.at)
				q.collision_mask = Kit.L_OBST | Kit.L_CHAR | Kit.L_WORLD
				q.exclude = [c.get_rid()]
				if c.ground_collider is StaticBody3D and not c.ground_collider is Mover:
					q.exclude = [c.get_rid(), c.ground_collider.get_rid()]
				if not AREA.has(Courses.base(id)) and space.intersect_shape(q, 1).is_empty():
					note("AIR HIT", c)
				q.exclude = []
			m.at = p
	var played := r.play_time
	r.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	if got.is_empty():
		print("%-11s clean (%.0f s)" % [id, played])
	for k in got:
		fails += 1
		print("%-11s %-8s %4d  %s" % [id, k, got[k], " | ".join(examples[k])])
