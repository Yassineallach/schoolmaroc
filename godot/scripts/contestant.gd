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

var input := {"x": 0.0, "z": 0.0, "jump": false, "dive": false, "grab": false}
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
var bounce_cd := 0.0
var recover_t := 0.0
var recover_from := Basis()
var celebrate := false
var sad := false
var cp := -1
var fall_t := 0.0
var placement := 0
var air_t := 0.0
var pending_dv := Vector3.ZERO
var pending_tp = null
var want_tumble := false
var tumble_spin := Vector3.ZERO
var want_upright := false
var hidden_out := false
var hit_immune := 0.0
var stats := {"knocks": 0, "falls": 0, "jumps": 0}
## Points rounds: stars caught. Team rounds: tiles painted, and the team (0 or 1).
var score := 0
var team := -1
var wind := Vector3.ZERO

func _init() -> void:
	mass = 1.0
	lock_rotation = true
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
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
		blob = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.1, 1.1)
		q.orientation = PlaneMesh.FACE_Y
		blob.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = Mats.radial_tex(Color(0.16, 0.08, 0.24, 0.55), Color(0.16, 0.08, 0.24, 0.0))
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
	pending_tp = null
	want_tumble = false
	want_upright = false
	hidden_out = false
	status = "active"
	score = 0
	team = -1
	wind = Vector3.ZERO
	model.set_team(null)
	input = {"x": 0.0, "z": 0.0, "jump": false, "dive": false, "grab": false}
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
	model.kick(1.2)
	Fx.poof(get_parent(), pos)

func release_grab() -> void:
	if grab_target:
		grab_target.grabbed_by = null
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
	model.kick(-2.5)
	Sfx.play("hit", global_position)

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
		lock_rotation = true
		want_upright = false
		physics_material_override.friction = 0.0
		return
	if want_upright:
		want_upright = false
		recover_from = st.transform.basis.orthonormalized()
		st.transform = Transform3D(Basis(), st.transform.origin + Vector3(0, 0.35, 0))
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
	if pending_dv != Vector3.ZERO:
		v = Vector3(v.x * 0.25, maxf(v.y * 0.3, 0.0), v.z * 0.25) + pending_dv
		pending_dv = Vector3.ZERO

	state_t += dt
	grab_cd -= dt
	bounce_cd -= dt
	hit_immune -= dt
	jump_buffer -= dt
	coyote -= dt
	if recover_t > 0.0:
		recover_t -= dt

	was_grounded = grounded
	grounded = _probe(st)
	if grounded:
		ground_vel += wind
	if grounded:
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
		model.kick(-3.2 * k)
		if k > 0.45:
			Sfx.play("land", st.transform.origin, 0.8)
			Fx.dust(get_parent(), Vector3(st.transform.origin.x, ground_y, st.transform.origin.z))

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
		v.x += push.x
		v.z += push.y
		bounce_cd = 0.35
		grounded = false
		coyote = 0.0
		model.kick(3.5)
		Sfx.play("bounce", st.transform.origin)
		if state == "dive" or state == "getup":
			state = "normal"

	if not grounded and wind != Vector3.ZERO:
		v += wind * 2.4 * dt

	var max_speed := RUN_SPEED * speed_mul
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
				model.kick(2.6)
				stats.jumps += 1
				Sfx.play("jump", st.transform.origin, 0.8)
			if dive_edge and can_dive:
				var f := mv if moving else Vector2(sin(yaw), cos(yaw))
				f = f.normalized()
				var sp := maxf(DIVE_SPEED * speed_mul, rel.length() + 2.0)
				v.x = f.x * sp + gv.x
				v.z = f.y * sp + gv.z
				v.y = DIVE_UP if grounded else maxf(v.y, 2.5)
				yaw = atan2(f.x, f.y)
				state = "dive"
				state_t = 0.0
				dive_ground_t = 0.0
				can_dive = false
				grounded = false
				release_grab()
				Sfx.play("dive", st.transform.origin, 0.8)
		"dive":
			if grounded and state_t > 0.12:
				dive_ground_t += dt
				var rel := _move_towards(Vector2(v.x - gv.x, v.z - gv.z), Vector2.ZERO, 16.0 * dt)
				v.x = rel.x + gv.x
				v.z = rel.y + gv.z
				if dive_ground_t > 0.32:
					state = "getup"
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
			if state_t > (0.3 if state == "getup" else 0.5):
				state = "normal"
				state_t = 0.0
		"tumble":
			var hs := Vector2(v.x, v.z).length()
			if (state_t > 0.9 and grounded and hs < 3.0) or state_t > 2.8:
				want_upright = true
				recover_t = 0.35
				var e := st.transform.basis.get_euler(EULER_ORDER_YXZ)
				yaw = e.y
				state = "getup"
				state_t = 0.0
			st.linear_velocity = v
			prev_vy = v.y
			return

	# grabbing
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

	if state == "normal" or state == "getup":
		var f := mv
		if grab_target:
			var tp := grab_target.global_position - st.transform.origin
			f = Vector2(tp.x, tp.z)
		if f.length() > 0.1:
			yaw = lerp_angle(yaw, atan2(f.x, f.y), minf(1.0, dt * 14.0))

	st.linear_velocity = v
	prev_vy = v.y

func _try_grab() -> void:
	var p := global_position
	var f := facing()
	var best: Contestant = null
	var best_d := 1.45
	for c in round_ref.contestants:
		if c == self or c.hidden_out or c.status != "active" or c.grabbed_by or c.state == "tumble":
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
	if state == "tumble":
		model.transform.basis = Basis(Vector3.UP, 0.0)
	else:
		var target := Basis(Vector3.UP, yaw)
		if recover_t > 0.0:
			var k := 1.0 - recover_t / 0.35
			model.transform.basis = Basis(recover_from.get_rotation_quaternion().slerp(target.get_rotation_quaternion(), k))
		else:
			model.transform.basis = target
	var v := linear_velocity
	var sp := Vector2(v.x - ground_vel.x, v.z - ground_vel.z).length()
	model.animate(dt, {
		"speed": sp, "vy": v.y, "grounded": grounded, "state": state,
		"grabbing": grab_target != null, "celebrate": celebrate and grounded, "sad": sad,
	})
	if has_shadow:
		blob.visible = true
		var h := maxf(0.0, global_position.y - 0.85 - shadow_y)
		var s := maxf(0.35, 1.0 - h / 9.0)
		blob.global_transform = Transform3D(Basis().scaled(Vector3(s, 1, s)), Vector3(global_position.x, shadow_y + 0.03, global_position.z))
	else:
		blob.visible = false
