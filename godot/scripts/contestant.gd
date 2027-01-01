class_name Contestant
extends RigidBody3D
## One racer: capsule rigid body with a hand-tuned controller and the mascot model.

const RUN_SPEED := 8.2
const JUMP_V := 10.8
const DIVE_SPEED := 11.0
const DIVE_UP := 4.8
const GROUND_ACC := 50.0
const GROUND_DEC := 42.0
const AIR_ACC := 15.0
## Falling is heavier than rising, and letting go of jump early makes a short hop.
const FALL_G := 9.0
const HOP_G := 26.0
const CLIMB_T := 0.42
const PEP := 1.6                # seconds a high five lasts
const GLIDE_SINK := -1.7
const GLIDE_SPEED := 9.4
## No collision may throw anybody faster than this (sideways, up).
const MAX_THROW := Vector2(20.0, 26.0)
const PROBE_OFFS := [Vector3.ZERO, Vector3(0.28, 0, 0), Vector3(-0.28, 0, 0), Vector3(0, 0, 0.28), Vector3(0, 0, -0.28)]

var cid := 0
var display_name := ""
var is_player := false
var look: Dictionary
var persona: Dictionary
var model: MascotModel
var blob: MeshInstance3D
var brain: BotBrain
var round_ref

var input := {"x": 0.0, "z": 0.0, "jump": false, "dive": false, "grab": false, "hold": true}
var speed_mul := 1.0
var status := "active"
var state := "normal"
var state_t := 0.0
var grounded := false
var was_grounded := false
var coyote := 0.0
var jump_buffer := 0.0
var can_dive := true
var dive_ground_t := 0.0
var yaw := 0.0
var ground_vel := Vector3.ZERO
var ground_collider: Object = null
var ground_y := 0.0
var shadow_y := 0.0
var has_shadow := false
var prev_vy := 0.0
var grab_target: Contestant = null
var grabbed_by: Contestant = null
var grab_t := 0.0
var grab_cd := 0.0
var grab_guard := 0.0        # nobody can grab this one again yet
var bounce_cd := 0.0
var recover_t := 0.0
var recover_from := Basis()
## Getting up after a knock-down: from where the body lies (seen from its new, upright place) to standing.
var rise_from := Transform3D.IDENTITY
var rise_t := 0.0
var rise_len := 0.3
var hit_from_front := false
var teleports := 0           # counts sudden changes of place, so the camera can cut instead of swinging over
var fidget := ""             # what it does while standing around
var fidget_t := randf_range(0.2, 2.2)
var celebrate := false
var sad := false
var cp := -1
var fall_t := 0.0
var placement := 0
var air_t := 0.0
var pending_dv := Vector3.ZERO
var want_hop := 0.0
var pending_tp = null
var want_tumble := false
var tumble_spin := Vector3.ZERO
var want_upright := false
var hidden_out := false
var hit_immune := 0.0
var stats := {"knocks": 0, "falls": 0, "jumps": 0, "dives": 0, "emotes": 0, "fives": 0}
## Points rounds: stars caught. Team rounds: tiles painted, and the team (0 or 1).
var score := 0
var score_t := 0.0           # when the last point came in: settles ties
var team := -1
var rival := ""               # one of League.RIVALS
var crew: Crew = null         # the partners in a crew show; stays from round to round
var worth := 0                # what this racer brings the crew in this round
var pep_t := 0.0              # a high five makes both a little faster for a moment
var five_cd := 0.0
var wind := Vector3.ZERO
var voice_pitch := randf_range(0.86, 1.22)
var launched := false         # thrown by a bounce pad: its arc is part of the course, keep it
var hopping := false          # rising from an own jump (short hops only apply then)
var climb_from := Vector3.ZERO
var climb_to := Vector3.ZERO
var climb_body: Node3D                 # the thing being climbed, and where on it
var climb_spot := Vector3.ZERO
var climb_cd := 0.0
var shove_cd := 0.0
var step_acc := 0.0
var step_side := 1.0
var trail_t := 0.0
var last_hv := Vector2.ZERO
var gliding := false           # hanging under an open parachute
var seat = null               # a place that carries this racer (inside a cannon), or null
var pressed_by: Mover = null  # lets go of us for a moment
var pressed_t := 0.0
var squeeze_t := 0.0
var shot_t := 0.0             # just fired, cannot land yet
var ballistic := false        # shot from a cannon: the stick only nudges the flight
var soaked := 0.0             # the parachute stays shut this long
var acted := false            # the action button is still held down
var push := Vector2.ZERO      # how hard the body is being accelerated, for the floppy lean

func _init() -> void:
	mass = 1.0
	lock_rotation = true
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 6
	can_sleep = false
	collision_layer = Kit.L_CHAR
	collision_mask = Kit.L_WORLD | Kit.L_CHAR | Kit.L_OBST
	custom_integrator = false
	var pm := PhysicsMaterial.new()
	pm.friction = 0.0
	pm.rough = false
	pm.bounce = 0.05
	physics_material_override = pm
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.7
	cs.shape = cap
	add_child(cs)
	body_entered.connect(_on_body_entered)

func setup(id: int, nm: String, lk: Dictionary, player := false) -> void:
	cid = id
	display_name = nm
	look = lk
	is_player = player
	if model == null:
		model = MascotModel.new(lk, player)
		add_child(model)
		if player:
			model.add_marker()
			model.show_through()
		blob = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.5, 1.5)
		q.orientation = PlaneMesh.FACE_Y
		blob.mesh = q
		var m := Mats.toy()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = Mats.radial_tex(Color(0.24, 0.13, 0.42, 0.72), Color(0.24, 0.13, 0.42, 0.0))
		m.no_depth_test = false
		m.render_priority = 1
		blob.material_override = m
		blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blob.top_level = true
		add_child(blob)
	else:
		model.set_look(lk)

func reset_state() -> void:
	state = "normal"
	state_t = 0.0
	grounded = false
	coyote = 0.0
	jump_buffer = 0.0
	can_dive = true
	ground_vel = Vector3.ZERO
	grab_target = null
	grabbed_by = null
	grab_cd = 0.0
	bounce_cd = 0.0
	recover_t = 0.0
	celebrate = false
	sad = false
	cp = -1
	fall_t = 0.0
	pending_dv = Vector3.ZERO
	want_hop = 0.0
	pending_tp = null
	want_tumble = false
	want_upright = false
	hidden_out = false
	if model:
		model.visible = true
	status = "active"
	score = 0
	score_t = 0.0
	grab_guard = 0.0
	hit_immune = 0.0
	stats = {"knocks": 0, "falls": 0, "jumps": 0, "dives": 0, "emotes": 0, "fives": 0}
	team = -1
	worth = 0
	pep_t = 0.0
	five_cd = 1.0
	wind = Vector3.ZERO
	model.set_team(null)
	hopping = false
	launched = false
	gliding = false
	seat = null
	ballistic = false
	shot_t = 0.0
	pressed_by = null
	pressed_t = 0.0
	soaked = 0.0
	acted = false
	speed_mul = 1.0
	climb_cd = 0.0
	shove_cd = 0.0
	push = Vector2.ZERO
	last_hv = Vector2.ZERO
	rise_t = 0.0
	rise_len = 0.3
	fidget = ""
	fidget_t = randf_range(0.2, 2.2)
	input = {"x": 0.0, "z": 0.0, "jump": false, "dive": false, "grab": false, "hold": true}
	lock_rotation = true
	angular_velocity = Vector3.ZERO
	linear_velocity = Vector3.ZERO
	freeze = false
	visible = true
	blob.visible = true
	process_mode = Node.PROCESS_MODE_INHERIT

func place(pos: Vector3, y: float) -> void:
	transform = Transform3D(Basis(), pos)
	yaw = y
	model.transform.basis = Basis(Vector3.UP, yaw)

## How far the body leans right now, for things worn around it.
func lean_x() -> float:
	return model.lean.y

func lean_z() -> float:
	return -model.lean.x

func is_mate(o) -> bool:
	return crew != null and o != null and o != self and o.crew == crew

## A partner close enough to lend a hand.
func mate_near(reach: float) -> Contestant:
	if crew == null:
		return null
	for m in crew.members:
		if m != self and m.round_ref == round_ref and not m.hidden_out and m.status == "active" and m.state in ["normal", "dive"] and m.global_position.distance_to(global_position) < reach:
			return m
	return null

## Partners who meet slap hands: a little hop, and both run faster for a moment.
func high_five(o: Contestant) -> void:
	var mid := (global_position + o.global_position) / 2.0 + Vector3(0, 0.75, 0)
	for c: Contestant in [self, o]:
		c.pep_t = PEP
		c.five_cd = 9.0
		c.model.kick(3.4)
		if c.grounded:
			c.want_hop = 4.6
	if round_ref.watch and mid.distance_squared_to(round_ref.watch.global_position) < 900.0:
		Fx.impact(mid, 0.55)
		Fx.ring(mid, crew.color, 2.4, 0.3)
	Sfx.play("clap", mid, 0.9 if is_player or o.is_player else 0.35, 0.04)
	Sfx.voice("yay", o if is_player else self, 0.6)
	round_ref.teamwork.emit("five", self, o)

func facing() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))

func hide_out() -> void:
	hidden_out = true
	release_grab()
	if grabbed_by:
		grabbed_by.release_grab()
	visible = false
	blob.visible = false
	freeze = true
	collision_layer = 0
	collision_mask = 0

func respawn(pos: Vector3, y: float) -> void:
	release_grab()
	if grabbed_by:
		grabbed_by.release_grab()
	pending_tp = pos
	want_upright = true
	state = "normal"
	state_t = 0.0
	yaw = y
	recover_t = 0.0
	rise_t = 0.0
	# a moment of peace after coming back
	hit_immune = 1.2
	grab_guard = 1.5
	model.kick(2.6)
	Fx.poof(get_parent(), pos)
	Fx.ring(pos - Vector3(0, 0.75, 0), Color("fff4fb"), 2.4, 0.4)
	Sfx.play("pop", pos, 0.8, 0.05, 0.8)

func release_grab() -> void:
	if grab_target:
		grab_target.grabbed_by = null
		grab_target.grab_guard = 1.2
		grab_target = null
		grab_cd = 0.6

## Strong hits tumble the Wobbler with free rotation; light ones stun.
func knock(dv: Vector3, strong := true) -> void:
	if hidden_out:
		return
	if hit_immune > 0.0:
		return
	hit_immune = 0.75 if strong else 0.45
	release_grab()
	if grabbed_by:
		grabbed_by.release_grab()
	pending_dv += dv
	stats.knocks += 1
	hit_from_front = dv.dot(facing()) < 0.0
	rise_t = 0.0
	if strong:
		state = "tumble"
		state_t = 0.0
		want_tumble = true
		var h := Vector2(dv.x, dv.z).length()
		if h < 0.01:
			h = 1.0
		var spin := randf_range(5.0, 11.0)
		tumble_spin = Vector3(-dv.z / h * spin, randf_range(-3, 3), dv.x / h * spin)
	elif state != "tumble":
		state = "stun"
		state_t = 0.0
	model.kick(-3.4 if strong else -2.2)
	var f := clampf(dv.length() / 14.0, 0.5, 1.2)
	Sfx.play("hit" if strong else "bump", global_position, f, 0.08, 1.1 - 0.2 * f)
	Sfx.voice("hit", self, 0.75 if is_player else 0.5)
	if strong:
		Fx.impact(global_position + Vector3(0, 0.3, 0) - dv.normalized() * 0.4, f)

func _on_body_entered(b: Node) -> void:
	if round_ref == null:
		return
	if b is Mover and b.hit_power > 0.0:
		round_ref.knock_from_hitter(self, b)
	elif b is Contestant:
		round_ref.char_bump(self, b)

static func _move_towards(v: Vector2, target: Vector2, max_delta: float) -> Vector2:
	var d := target - v
	var l := d.length()
	if l <= max_delta or l < 1e-6:
		return target
	return v + d / l * max_delta

## An obstacle that presses a racer against the floor, a wall or another obstacle lets go for a moment,
## and nobody is ever left deeper in the floor than they can lie on it.
func _unsquash(st: PhysicsDirectBodyState3D) -> void:
	if pressed_t > 0.0:
		pressed_t -= st.step
		if pressed_t <= 0.0:
			if is_instance_valid(pressed_by):
				remove_collision_exception_with(pressed_by)
			pressed_by = null
	var o := st.transform.origin
	var low := {}
	if state == "tumble" or pressed_t > 0.0:
		low = st.get_space_state().intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3(0, 0.7, 0), o - Vector3(0, 0.3, 0), Kit.L_WORLD, [get_rid()]))
		if not low.is_empty() and low.normal.y < 0.6:
			low = {}
	var presser: Mover = null
	var n := st.get_contact_count()
	for i in n:
		var m := st.get_contact_collider_object(i) as Mover
		if m == null or m.hit_power <= 0.0:
			continue
		if not low.is_empty():
			presser = m
		for j in n:
			var other := st.get_contact_collider_object(j)
			if other != m and not other is Contestant and st.get_contact_local_normal(i).dot(st.get_contact_local_normal(j)) < -0.85:
				presser = m
	squeeze_t = squeeze_t + st.step if presser else 0.0
	if presser and pressed_t <= 0.0 and (squeeze_t > 0.08 or not low.is_empty()):
		pressed_by = presser
		pressed_t = 0.4
		add_collision_exception_with(presser)
	if not low.is_empty():
		st.transform.origin.y = low.position.y + 0.46
		if st.linear_velocity.y < 0.0:
			st.linear_velocity.y = 0.0

func _probe(st: PhysicsDirectBodyState3D) -> bool:
	var space := st.get_space_state()
	var o := st.transform.origin
	var best = null
	for off in PROBE_OFFS:
		var q := PhysicsRayQueryParameters3D.create(o + off, o + off + Vector3(0, -1.2, 0), Kit.L_WORLD | Kit.L_CHAR | Kit.L_OBST, [get_rid()])
		var r := space.intersect_ray(q)
		if r.is_empty() or r.normal.y < 0.45:
			continue
		if best == null or r.position.y > best.position.y:
			best = r
		if off == Vector3.ZERO and best != null:
			break
	ground_collider = null
	ground_vel = Vector3.ZERO
	if best == null:
		return false
	var drop: float = o.y - 0.85 - best.position.y
	if drop > 0.12:
		return false
	ground_y = best.position.y
	var col: Object = best.collider
	ground_collider = col
	if col is Mover:
		ground_vel = col.velocity_at(best.position)
	elif col is Contestant:
		ground_vel = col.linear_velocity
		ground_vel.y = 0
	elif col is RigidBody3D:
		var rb := col as RigidBody3D
		ground_vel = rb.linear_velocity + rb.angular_velocity.cross(best.position - rb.global_position)
	if col and col.has_meta("surface"):
		var s: Dictionary = col.get_meta("surface")
		if s.has("conveyor"):
			ground_vel += s.conveyor
	return true

func surface() -> Dictionary:
	if ground_collider and is_instance_valid(ground_collider) and ground_collider.has_meta("surface"):
		return ground_collider.get_meta("surface")
	return {}

func _integrate_forces(st: PhysicsDirectBodyState3D) -> void:
	if hidden_out:
		return
	var dt := st.step
	if pending_tp != null:
		st.transform = Transform3D(Basis(), pending_tp)
		st.linear_velocity = Vector3.ZERO
		st.angular_velocity = Vector3.ZERO
		pending_tp = null
		teleports += 1
		lock_rotation = true
		want_upright = false
		physics_material_override.friction = 0.0
		return
	if seat != null:
		st.transform.origin = seat
		st.linear_velocity = Vector3.ZERO
		grounded = false
		pending_dv = Vector3.ZERO
		if input.jump:
			input.jump = false
			if round_ref:
				round_ref.course.on_seat_jump(self)
		return
	if want_upright:
		want_upright = false
		recover_from = st.transform.basis.orthonormalized()
		var lay := Transform3D(recover_from, st.transform.origin)
		st.transform = Transform3D(Basis(), st.transform.origin + Vector3(0, 0.35, 0))
		if rise_t > 0.0:
			rise_from = st.transform.affine_inverse() * lay * model.part.lying.affine_inverse()
		st.angular_velocity = Vector3.ZERO
		lock_rotation = true
		physics_material_override.friction = 0.0
		physics_material_override.bounce = 0.05
	if want_tumble:
		want_tumble = false
		lock_rotation = false
		st.angular_velocity = tumble_spin
		physics_material_override.friction = 0.6
		physics_material_override.bounce = 0.35

	var v := st.linear_velocity
	var fast := Vector2(v.x, v.z).length()
	var most := 32.0 if ballistic else MAX_THROW.x
	if fast > most:
		v.x *= most / fast
		v.z *= most / fast
	v.y = minf(v.y, MAX_THROW.y)
	if pending_dv != Vector3.ZERO:
		v = Vector3(v.x * 0.25, maxf(v.y * 0.3, 0.0), v.z * 0.25) + pending_dv
		pending_dv = Vector3.ZERO
	if want_hop > 0.0:
		v.y = maxf(v.y, want_hop)
		want_hop = 0.0

	state_t += dt
	grab_cd -= dt
	grab_guard -= dt
	bounce_cd -= dt
	hit_immune -= dt
	climb_cd -= dt
	shove_cd -= dt
	pep_t -= dt
	five_cd -= dt
	soaked -= dt
	jump_buffer -= dt
	coyote -= dt
	if recover_t > 0.0:
		recover_t -= dt

	was_grounded = grounded
	_unsquash(st)
	grounded = _probe(st)
	# just shot off: the muzzle, or somebody standing under it, is no landing place
	if shot_t > 0.0:
		shot_t -= st.step
		grounded = false
	if grounded:
		ground_vel += wind
	if grounded:
		hopping = false
		launched = false
		ballistic = false
		coyote = 0.12
		can_dive = true
		air_t = 0.0
		shadow_y = ground_y
		has_shadow = true
	else:
		air_t += dt
		var o := st.transform.origin
		var r := st.get_space_state().intersect_ray(PhysicsRayQueryParameters3D.create(o, o + Vector3(0, -40, 0), Kit.L_WORLD | Kit.L_OBST, [get_rid()]))
		has_shadow = not r.is_empty()
		if has_shadow:
			shadow_y = r.position.y

	var surf := surface()
	if grounded and ground_collider and ground_collider.has_meta("tile") and round_ref:
		round_ref.on_tile(ground_collider.get_meta("tile"), self)

	if grounded and not was_grounded and prev_vy < -6.5:
		var k := minf(1.0, -prev_vy / 22.0)
		model.kick(-4.4 * k)
		var foot := Vector3(st.transform.origin.x, ground_y, st.transform.origin.z)
		if k > 0.4:
			Sfx.play("land", foot, 0.5 + 0.5 * k, 0.06, 1.25 - 0.4 * k)
			Fx.dust(get_parent(), foot)
		if k > 0.72:
			Fx.ring(foot, Color("fff4fb"), 1.8 + k, 0.3)
			if round_ref and round_ref.watch == self:
				round_ref.jolt("land", k)

	if input.jump:
		jump_buffer = 0.13
		input.jump = false
	var dive_edge: bool = input.dive
	input.dive = false

	var mv := Vector2(input.x, input.z)
	if mv.length() > 1.0:
		mv = mv.normalized()
	var moving := mv.length() > 0.08
	var gv := ground_vel if grounded else Vector3.ZERO

	if grounded and surf.has("bounce") and bounce_cd <= 0.0 and state != "tumble":
		v.y = surf.bounce
		var push: Vector2 = surf.get("push", Vector2.ZERO)
		if surf.has("off"):
			# a springy top throws you off, away from its middle
			var away := Vector2(st.transform.origin.x - surf.off.x, st.transform.origin.z - surf.off.z)
			push = (away.normalized() if away.length() > 0.2 else Vector2.from_angle(randf() * TAU)) * 7.0
			v.x = 0.0
			v.z = 0.0
		v.x += push.x
		v.z += push.y
		bounce_cd = 0.35
		grounded = false
		coyote = 0.0
		model.kick(4.6)
		hopping = false
		launched = true
		Sfx.play("bounce", st.transform.origin, 1.0, 0.05, clampf(17.0 / surf.bounce, 0.75, 1.3))
		Sfx.voice("yay", self, 0.5)
		Fx.ring(Vector3(st.transform.origin.x, ground_y + 0.1, st.transform.origin.z), Mats.MINT.lightened(0.4), 3.4, 0.45)
		if round_ref and round_ref.watch == self:
			round_ref.jolt("bounce", 1.0)
		if state == "dive" or state == "getup":
			state = "normal"

	if not grounded and wind != Vector3.ZERO:
		if gliding:
			gv = Vector3(wind.x, 0, wind.z)      # a parachute goes where the air goes
		else:
			v += wind * 2.4 * dt

	var course: Course = round_ref.course if round_ref else null
	var was_gliding := gliding
	var lift := course.lift_at(st.transform.origin) if course and course.glide else 0.0
	gliding = course != null and course.glide and not grounded and state == "normal" and input.hold and soaked <= 0.0 and (v.y < 2.0 or lift > 0.0) and air_t > 0.1
	if gliding:
		v.y = move_toward(v.y, lift if lift > 0.0 else GLIDE_SINK, (85.0 if v.y < GLIDE_SINK else 48.0) * dt)
		launched = false
		hopping = false
		if not was_gliding:
			model.kick(2.6)
			Sfx.play("flap", st.transform.origin, 0.8 if is_player else 0.4)
	elif not grounded and not launched and wind == Vector3.ZERO and state != "climb":
		if v.y < 0.0:
			v.y -= FALL_G * dt
			hopping = false
		elif hopping and not input.hold:
			v.y -= HOP_G * dt

	var max_speed := RUN_SPEED * speed_mul * (1.0 if pep_t <= 0.0 else 1.16)
	if grab_target:
		max_speed *= 0.55
	if grabbed_by:
		max_speed *= 0.4
	var slip: float = surf.get("slip", 1.0)

	match state:
		"normal":
			var rel := Vector2(v.x - gv.x, v.z - gv.z)
			if grounded:
				rel = _move_towards(rel, mv * max_speed, (GROUND_ACC if moving else GROUND_DEC) * slip * dt)
			elif gliding:
				# steers better than a plain jump, and speed from a boost ring fades slowly
				var top := maxf(GLIDE_SPEED * speed_mul, rel.length() - 5.0 * dt)
				rel = _move_towards(rel, mv * top, (22.0 if moving else 7.0) * dt)
			elif ballistic:
				rel += mv * 7.0 * dt
			elif moving:
				var cap := maxf(max_speed, rel.length())
				rel = _move_towards(rel, mv * cap, AIR_ACC * dt)
			v.x = rel.x + gv.x
			v.z = rel.y + gv.z
			if jump_buffer > 0.0 and (grounded or coyote > 0.0) and grabbed_by == null:
				v.y = JUMP_V + maxf(0.0, gv.y)
				jump_buffer = 0.0
				coyote = 0.0
				grounded = false
				hopping = true
				model.kick(3.4)
				stats.jumps += 1
				Sfx.play("jump", st.transform.origin, 0.75)
				if randf() < (0.45 if is_player else 0.2):
					Sfx.voice("jump", self, 0.45)
				Fx.puff(Vector3(st.transform.origin.x, ground_y, st.transform.origin.z), 4 if is_player else 2)
			# wriggling: every tap on jump loosens the grip
			if jump_buffer > 0.0 and grabbed_by:
				jump_buffer = 0.0
				grabbed_by.grab_t += 0.8
				model.flop(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0))
				Sfx.play("bump", st.transform.origin, 0.4)
			if dive_edge and can_dive:
				var f := mv if moving else Vector2(sin(yaw), cos(yaw))
				f = f.normalized()
				var sp := maxf(DIVE_SPEED * speed_mul, rel.length() + 2.0)
				v.x = f.x * sp + gv.x
				v.z = f.y * sp + gv.z
				v.y = DIVE_UP if grounded else maxf(v.y, 2.5)
				yaw = atan2(f.x, f.y)
				state = "dive"
				stats.dives += 1
				state_t = 0.0
				dive_ground_t = 0.0
				can_dive = false
				grounded = false
				release_grab()
				model.kick(2.2)
				Sfx.play("dive", st.transform.origin, 0.8)
				if randf() < 0.35:
					Sfx.voice("jump", self, 0.5)
				if round_ref and round_ref.watch == self:
					round_ref.jolt("dive", 1.0)
		"dive":
			if grounded and state_t > 0.12:
				if dive_ground_t == 0.0:
					Sfx.play("slide", st.transform.origin, 0.7)
					model.kick(-2.4)
					Fx.puff(Vector3(st.transform.origin.x, ground_y, st.transform.origin.z), 6)
				dive_ground_t += dt
				# jump out of the slide to keep the pace
				if jump_buffer > 0.0 and dive_ground_t > 0.08 and grabbed_by == null:
					jump_buffer = 0.0
					state = "normal"
					state_t = 0.0
					v.y = JUMP_V * 0.72 + maxf(0.0, gv.y)
					grounded = false
					coyote = 0.0
					model.kick(3.0)
					Sfx.play("jump", st.transform.origin, 0.7, 0.06, 1.15)
				var rel := _move_towards(Vector2(v.x - gv.x, v.z - gv.z), Vector2.ZERO, 16.0 * dt)
				v.x = rel.x + gv.x
				v.z = rel.y + gv.z
				if state == "dive" and dive_ground_t > 0.32:
					state = "getup"
					rise_len = 0.3
					state_t = 0.0
					model.kick(1.5)
			if state_t > 2.5:
				state = "normal"
		"getup", "stun":
			var rel := Vector2(v.x - gv.x, v.z - gv.z)
			if grounded:
				rel = _move_towards(rel, mv * 2.0, 30.0 * dt)
			v.x = rel.x + gv.x
			v.z = rel.y + gv.z
			if state_t > (rise_len if state == "getup" else 0.5):
				state = "normal"
				rise_len = 0.3
				state_t = 0.0
		"climb":
			# straight up first, then over the edge
			var k := minf(1.0, state_t / CLIMB_T)
			var up := smoothstep(0.0, 0.7, k)
			var over := smoothstep(0.45, 1.0, k)
			# the ledge may be on something that moves: go along with it
			if is_instance_valid(climb_body):
				var now := climb_body.global_transform * climb_spot
				climb_from += now - climb_to
				climb_to = now
			var want := Vector3(lerpf(climb_from.x, climb_to.x, over), lerpf(climb_from.y, climb_to.y, up), lerpf(climb_from.z, climb_to.z, over))
			v = ((want - st.transform.origin) / dt).limit_length(9.0)
			if k >= 1.0:
				state = "normal"
				state_t = 0.0
				v = facing() * 2.0
				model.kick(2.4)
		"tumble":
			# a limp body does not roll on for ever: it drags on the floor, more and more
			var rel := Vector2(v.x - gv.x, v.z - gv.z)
			if grounded and state_t > 0.2:
				rel = _move_towards(rel, Vector2.ZERO, lerpf(3.0, 15.0, smoothstep(0.2, 1.1, state_t)) * slip * dt)
				v.x = rel.x + gv.x
				v.z = rel.y + gv.z
				st.angular_velocity *= exp(-dt * lerpf(0.5, 4.5, smoothstep(0.3, 1.1, state_t)))
			var hs := rel.length()
			# pressing jump after the first bounce gets you back on your feet sooner
			var quick := jump_buffer > 0.0 and grounded and state_t > 0.45 and hs < 6.5
			var helper: Contestant = mate_near(2.6) if crew and not quick and grounded and state_t > 0.5 and hs < 5.0 else null
			if helper:
				quick = true
				Fx.ring(st.transform.origin, crew.color, 2.2, 0.35)
				round_ref.teamwork.emit("help", helper, self)
			if quick or (state_t > 0.75 and grounded and hs < 3.0) or state_t > (2.0 if grounded else 2.8) or (course and course.glide and not grounded and state_t > 0.7):
				if quick:
					jump_buffer = 0.0
					model.kick(3.0)
					Sfx.play("pop", st.transform.origin, 0.6)
				want_upright = true
				# it lies with its head somewhere: that is where it looks once it stands
				var up := st.transform.basis.y
				yaw = atan2(up.x, up.z) if Vector2(up.x, up.z).length() > 0.3 else st.transform.basis.get_euler(EULER_ORDER_YXZ).y
				state = "getup"
				state_t = 0.0
				if grounded:
					rise_len = 0.26 if quick else 0.45
					rise_t = rise_len
				else:
					recover_t = 0.35
			st.linear_velocity = v
			prev_vy = v.y
			return

	if course and course.action != "":
		# this round uses the button for something else
		if input.grab and not acted and state != "tumble" and state != "stun":
			course.on_action(self)
		acted = input.grab
		_finish(st, v, mv, dt)
		return

	# climbing: hold grab against a ledge that is a little too high to jump onto
	if input.grab and state == "normal" and climb_cd <= 0.0 and grab_target == null and grabbed_by == null and v.y < 5.0:
		if _find_ledge(st):
			climb_from = st.transform.origin
			state = "climb"
			state_t = 0.0
			grounded = false
			hopping = false
			climb_cd = 0.5
			yaw = atan2(climb_to.x - climb_from.x, climb_to.z - climb_from.z)
			Sfx.play("climb", climb_from, 0.8)
			if is_player:
				Sfx.voice("jump", self, 0.4)

	# grabbing; between partners it is a high five
	if input.grab and state == "normal" and grab_target == null and crew and five_cd <= 0.0:
		var pal := mate_near(1.9)
		if pal and pal.five_cd <= 0.0 and pal.grab_target == null:
			high_five(pal)
			grab_cd = 0.6
	if input.grab and state == "normal" and grab_cd <= 0.0:
		if grab_target == null:
			_try_grab()
		if grab_target:
			grab_t += dt
			var tp := grab_target.global_position
			var d := Vector2(tp.x - st.transform.origin.x, tp.z - st.transform.origin.z).length()
			if d > 2.1 or grab_t > 3.0 or grab_target.state == "tumble" or grab_target.status != "active" or grab_target.hidden_out:
				release_grab()
	elif grab_target:
		release_grab()

	if grabbed_by and is_instance_valid(grabbed_by):
		var gp := grabbed_by.global_position
		var gvv := grabbed_by.linear_velocity
		var o := st.transform.origin
		var dx := gp.x - o.x
		var dz := gp.z - o.z
		var d := maxf(0.001, Vector2(dx, dz).length())
		var pull := maxf(0.0, d - 1.1) * 9.0
		v.x += (gvv.x - v.x) * 0.12 + dx / d * pull * dt * 8.0
		v.z += (gvv.z - v.z) * 0.12 + dz / d * pull * dt * 8.0

	_finish(st, v, mv, dt)

## The last step of the controller: turn towards where we run and hand the velocity back.
func _finish(st: PhysicsDirectBodyState3D, v: Vector3, mv: Vector2, dt: float) -> void:
	if state == "normal" or state == "getup":
		var f := mv
		if grab_target:
			var tp := grab_target.global_position - st.transform.origin
			f = Vector2(tp.x, tp.z)
		if f.length() > 0.1:
			yaw = lerp_angle(yaw, atan2(f.x, f.y), minf(1.0, dt * 14.0))

	var hv := Vector2(v.x - ground_vel.x, v.z - ground_vel.z)
	push = push.lerp((hv - last_hv) / dt, minf(1.0, dt * 18.0))
	last_hv = hv
	st.linear_velocity = v
	prev_vy = v.y

## A flat top in front of the racer, between hip height and a stretched arm, with room to stand on it.
func _find_ledge(st: PhysicsDirectBodyState3D) -> bool:
	var space := st.get_space_state()
	var o := st.transform.origin
	var f := facing()
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3(0, -0.1, 0), o + Vector3(0, -0.1, 0) + f * 0.95, Kit.L_WORLD, [get_rid()]))
	if wall.is_empty() or absf(wall.normal.y) > 0.5 or not wall.collider is StaticBody3D or wall.collider.has_meta("no_climb"):
		return false
	var above: Vector3 = Vector3(wall.position.x, o.y + 1.35, wall.position.z) + f * 0.45
	var top := space.intersect_ray(PhysicsRayQueryParameters3D.create(above, above + Vector3(0, -1.6, 0), Kit.L_WORLD, [get_rid()]))
	if top.is_empty() or top.normal.y < 0.8 or above.y - top.position.y < 0.05:
		return false
	var stand: Vector3 = top.position + Vector3(0, 0.9, 0)
	var room := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.4
	room.shape = ball
	room.transform = Transform3D(Basis(), stand + Vector3(0, 0.25, 0))
	room.collision_mask = Kit.L_WORLD | Kit.L_OBST
	room.exclude = [get_rid()]
	if not space.intersect_shape(room, 1).is_empty():
		return false
	climb_to = stand
	climb_body = top.collider
	climb_spot = climb_body.global_transform.affine_inverse() * stand
	return true

func _try_grab() -> void:
	var p := global_position
	var f := facing()
	var best: Contestant = null
	var best_d := 1.45
	for c in round_ref.contestants:
		if c == self or c.hidden_out or is_mate(c) or c.status != "active" or c.grabbed_by or c.grab_guard > 0.0 or c.state == "tumble":
			continue
		var d3: Vector3 = c.global_position - p
		var d := Vector2(d3.x, d3.z).length()
		if d < best_d and absf(d3.y) < 1.2 and (d3.x * f.x + d3.z * f.z) / maxf(d, 0.001) > 0.3:
			best = c
			best_d = d
	if best:
		grab_target = best
		best.grabbed_by = self
		grab_t = 0.0
		Sfx.play("grab", p)
	else:
		grab_cd = 0.25

func _process(dt: float) -> void:
	if hidden_out or model == null:
		return
	# Model orientation: physics rotation while tumbling, otherwise the facing yaw.
	# The body is put upright in the next physics step; until then it still lies there.
	var shown := "tumble" if state == "getup" and want_upright and rise_t > 0.0 else state
	if shown == "tumble":
		model.transform.basis = Basis(Vector3.UP, 0.0)
		model.position = Vector3.ZERO
	else:
		if celebrate and grounded:
			# cheer into the camera
			var eye := get_viewport().get_camera_3d()
			if eye:
				yaw = lerp_angle(yaw, atan2(eye.global_position.x - global_position.x, eye.global_position.z - global_position.z), minf(1.0, dt * 7.0))
		var target := Basis(Vector3.UP, yaw)
		model.position = Vector3.ZERO
		if rise_t > 0.0:
			# roll onto the belly and pull the feet in, while the clip pushes the body up
			var k := smoothstep(0.0, 0.7, 1.0 - rise_t / rise_len)
			rise_t -= dt
			model.transform = Transform3D(Basis(rise_from.basis.get_rotation_quaternion().slerp(target.get_rotation_quaternion(), k)), rise_from.origin * (1.0 - k))
		elif recover_t > 0.0:
			var k := 1.0 - recover_t / 0.35
			model.transform.basis = Basis(recover_from.get_rotation_quaternion().slerp(target.get_rotation_quaternion(), k))
		else:
			model.transform.basis = target
	_fidget(dt)
	var v := linear_velocity
	var sp := Vector2(v.x - ground_vel.x, v.z - ground_vel.z).length()
	_trail(dt, sp)
	# acceleration seen from the body: forward/back and left/right
	var fx := facing()
	model.animate(dt, {
		"lean": Vector2(push.x * fx.z - push.y * fx.x, push.x * fx.x + push.y * fx.z) if state != "tumble" else Vector2.ZERO,
		"speed": sp, "vy": v.y, "grounded": grounded or seat != null, "state": shown,
		"grabbing": grab_target != null, "gliding": gliding, "celebrate": celebrate and grounded, "sad": sad,
		"still": absf(input.x) + absf(input.z) < 0.1 and grabbed_by == null, "slide": state == "dive" and dive_ground_t > 0.0, "back": hit_from_front,
		"rise": rise_len, "flat": rise_t > 0.0, "spin": angular_velocity.length() if state == "tumble" else 0.0,
		"reach": input.grab and state == "normal" and not (round_ref and round_ref.course and round_ref.course.action != ""), "fidget": fidget if seat == null else "Wave",
	})
	_emote_sounds()
	if has_shadow:
		blob.visible = true
		var h := maxf(0.0, global_position.y - 0.85 - shadow_y)
		var s := maxf(0.35, 1.0 - h / 9.0)
		blob.global_transform = Transform3D(Basis().scaled(Vector3(s, 1, s)), Vector3(global_position.x, shadow_y + 0.03, global_position.z))
	else:
		blob.visible = false

## Something to do for whoever stands around: wave, look about, stretch and hop at the start line, crouch just
## before GO, look around when left alone during the round. Emotes of the player come through emote().
func _fidget(dt: float) -> void:
	if round_ref == null or state != "normal" or not grounded or celebrate or sad or Vector2(linear_velocity.x - ground_vel.x, linear_velocity.z - ground_vel.z).length() > 0.35 or absf(input.x) + absf(input.z) > 0.1:
		fidget = ""
		fidget_t = randf_range(3.5, 6.0)
		return
	var waiting: bool = round_ref.phase in ["loading", "intro", "countdown"]
	if round_ref.phase == "countdown" and round_ref.countdown < 0.42:
		fidget = "JumpStart"
		fidget_t = 4.0
		return
	if fidget == "JumpStart":
		fidget = ""
	fidget_t -= dt
	if waiting and fidget == "" and fidget_t > 2.5:
		fidget_t = randf_range(0.0, 1.6)
	if fidget_t > 0.0:
		return
	if fidget != "":
		fidget = ""
		fidget_t = randf_range(0.3, 1.5) if waiting else randf_range(4.0, 8.0)
		return
	if waiting:
		fidget = ["Ready", "Ready", "Wave", "Wave", "LookAround", "Stretch", "Dance", "Victory", "Twirl", "Giggle", "Drums", "Flex", "Backflip"].pick_random()
	else:
		fidget = ["LookAround", "LookAround", "Stretch"].pick_random()
	fidget_t = model.player.get_animation(fidget).length * (1 if fidget in ["LookAround", "Stretch"] else 2)

## The player's own choice while everybody waits for GO.
func emote(clip: String) -> void:
	if state != "normal" or not grounded:
		return
	stats.emotes += 1
	fidget = clip
	fidget_t = model.player.get_animation(clip).length * float({"Twirl": 1, "Flex": 1, "Backflip": 1, "Rocket": 1}.get(clip, 2))
	if clip in ["Victory", "Flex", "Rocket"]:
		Sfx.voice("yay", self, 0.6)

## What the emotes sound like: moment in the clip (0..1), sound, volume, pitch.
const EMOTE_SOUNDS := {
	"Twirl": [[0.16, "swish", 0.5, 1.2], [0.42, "swish", 0.4, 1.4]],
	"Backflip": [[0.21, "jump", 0.6, 1.0], [0.36, "swish", 0.5, 1.0], [0.58, "land", 0.7, 1.0]],
	"Rocket": [[0.28, "whoosh", 0.6, 1.2], [0.64, "land", 0.8, 0.9]],
	"Drums": [[0.0, "drum_low", 0.6, 1.0], [0.125, "drum_high", 0.5, 1.0], [0.25, "drum_low", 0.6, 1.0], [0.375, "drum_high", 0.5, 1.1], [0.5, "drum_low", 0.6, 1.0],
		[0.625, "drum_high", 0.5, 1.2], [0.75, "drum_hat", 0.7, 0.8], [0.875, "drum_hat", 0.7, 0.9]],
	"Giggle": [[0.08, "v_jump", 0.4, 1.35], [0.25, "v_jump", 0.35, 1.45], [0.42, "v_jump", 0.4, 1.4], [0.75, "v_jump", 0.3, 1.5]],
	"Nap": [[0.02, "pump", 0.25, 0.6], [0.5, "pump", 0.2, 0.45]],
}
var emote_at := 0.0

func _emote_sounds() -> void:
	var clip := model.clip
	if not EMOTE_SOUNDS.has(clip) or not (is_player or (round_ref and round_ref.watch == self)):
		return
	var at := model.player.current_animation_position / model.player.current_animation_length
	for e in EMOTE_SOUNDS[clip]:
		if (e[0] > emote_at and e[0] <= at) if at >= emote_at else (e[0] > emote_at or e[0] <= at):
			Sfx.play(e[1], global_position, e[2], 0.04, e[3] * (voice_pitch if e[1].begins_with("v_") else 1.0))
	emote_at = at

const STEPS := {"fair": "step_wood", "alps": "step_snow"}

## Footsteps, running puffs and the streak behind a dive.
func _trail(dt: float, sp: float) -> void:
	if round_ref == null or not round_ref.watch:
		return
	var near := global_position.distance_squared_to(round_ref.watch.global_position) < 500.0
	if not near:
		return
	if grounded and state == "normal" and sp > 3.0:
		step_acc += sp * dt
		if step_acc > 2.1:
			step_acc = 0.0
			step_side = -step_side
			if self == round_ref.watch:
				Sfx.play(STEPS.get(Mats.world, "step"), global_position, 0.4)
			elif randf() < 0.25:
				Sfx.play(STEPS.get(Mats.world, "step"), global_position, 0.22)
			if sp > 6.5 and (self == round_ref.watch or randf() < 0.3):
				var side := Vector3(cos(yaw), 0, -sin(yaw)) * 0.22 * step_side
				Fx.step(Vector3(global_position.x, ground_y, global_position.z) + side, -facing())
	trail_t -= dt
	if trail_t <= 0.0 and pep_t > 0.0 and sp > 6.0 and state == "normal":
		trail_t = 0.05
		Fx.streak(global_position, crew.color if crew else model.main_color())
	if trail_t <= 0.0 and (state == "dive" or (state == "tumble" and linear_velocity.length() > 7.0) or (not grounded and linear_velocity.y > 12.5)):
		trail_t = 0.035
		Fx.streak(global_position, model.main_color())
