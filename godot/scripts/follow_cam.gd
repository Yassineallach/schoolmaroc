class_name FollowCam
extends Camera3D
## Third-person orbit camera with auto-alignment, shake, flyover and orbit modes.

var yaw := 0.0
var pitch := 0.32
var dist := 9.5
var smooth := Vector3.ZERO
var last_manual := -100.0
var sensitivity := 1.0
var auto_align := true
var shake_amt := 0.0
## Springs that kick the picture: field of view and height. Both always return to rest.
var fov_kick := 0.0
var fov_v := 0.0
var dip := 0.0
var dip_v := 0.0
var speed_fov := 0.0
var ahead := Vector3.ZERO
## Stay above the floor when the racer falls off, and look down after them.
var hold_height := false
var ground_y := 0.0
var noise := FastNoiseLite.new()
const FOV := 62.0
var mode := "follow"
var fly_curve: Curve3D
var fly_t := 0.0
var fly_dur := 1.0
var clock := 0.0
## Arena flights keep looking at this point; null looks ahead along the course.
var fly_focus = null
## Whatever solid stands between camera and racer: rise above it, or slide in front of it if that is not enough.
## Unseen fences, and frames that drop out of the picture by themselves, do not count.
var ignore: Array[RID] = []
var dodge := true
var reach := 1.0
var lift := 0.0
var behind_t := 0.0

func _ready() -> void:
	fov = FOV
	noise.frequency = 1.0
	near = 0.2
	far = 600.0

func rotate_by(dx: float, dy: float) -> void:
	yaw -= dx * 0.005 * sensitivity
	pitch = clampf(pitch + dy * 0.004 * sensitivity, -0.15, 1.2)
	last_manual = clock

func snap(p: Vector3, y := 0.0) -> void:
	yaw = y
	pitch = 0.32
	mode = "follow"
	smooth = p
	ground_y = p.y
	follow(0.0, p, true)

## Ground-plane basis for movement relative to the camera.
func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))

func right() -> Vector2:
	return Vector2(cos(yaw), -sin(yaw))

func start_flyover(points: Array[Vector3], duration: float, focus = null) -> void:
	fly_focus = focus
	mode = "fly"
	fly_curve = Curve3D.new()
	for i in points.size():
		var p := points[i]
		var tang := Vector3.ZERO
		if i > 0 and i < points.size() - 1:
			tang = (points[i + 1] - points[i - 1]) * 0.25
		fly_curve.add_point(p, -tang, tang)
	fly_t = 0.0
	fly_dur = duration
	if G.calm():
		# reduced motion: one still view of the course instead of a flight
		fly_t = 0.3
		fly_dur = 1e9
	_fly(0.0)

func _fly(dt: float) -> void:
	fly_t = minf(1.0, fly_t + dt / fly_dur)
	var k := fly_t
	var e := 2 * k * k if k < 0.5 else 1 - pow(-2 * k + 2, 2) / 2
	var L := fly_curve.get_baked_length()
	var p := fly_curve.sample_baked(e * L)
	var look := fly_curve.sample_baked(minf(L, e * L + L * 0.06 + 0.1))
	look += Vector3(0, -4, -8)
	if fly_focus != null:
		look = fly_focus
	global_position = p
	if p.distance_to(look) > 0.01:
		look_at(look)

func shake(a: float) -> void:
	if not G.calm():
		shake_amt = minf(1.0, maxf(shake_amt, a))

## A push on the camera: wide > 0 opens the view for a moment, down > 0 makes it sink.
func kick(wide: float, down := 0.0) -> void:
	if not G.calm():
		fov_v += wide
		dip_v -= down

func _place(more: float) -> Vector3:
	var a := minf(pitch + more, maxf(pitch, 1.2))
	return smooth + Vector3(sin(yaw) * cos(a), sin(a), cos(yaw) * cos(a)) * dist + Vector3(0, 1.2, 0)

## How much of the way from the racer to the camera is free, 0 to 1.
func _seen(head: Vector3, pos: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(head, pos, Kit.L_WORLD | Kit.L_OBST, ignore)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return 1.0 if hit.is_empty() else clampf(head.distance_to(hit.position) / head.distance_to(pos) - 0.06, 0.0, 0.99)

func _in_solid(p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collision_mask = Kit.L_WORLD
	q.exclude = ignore
	return not get_world_3d().direct_space_state.intersect_point(q, 1).is_empty()

func follow(dt: float, target: Vector3, instant := false, moving := false, vel := Vector3.ZERO) -> void:
	clock += dt
	if mode == "fly" and fly_curve:
		fov = FOV
		_fly(dt)
		return
	var sdt := minf(dt, 0.033)
	fov_v += (-fov_kick * 130.0 - fov_v * 15.0) * sdt
	fov_kick += fov_v * sdt
	dip_v += (-dip * 160.0 - dip_v * 16.0) * sdt
	dip += dip_v * sdt
	# running flat out opens the view a little, and it looks where you are heading
	var hs := Vector2(vel.x, vel.z).length()
	var calm := G.calm()
	speed_fov = lerpf(speed_fov, 0.0 if calm else clampf((hs - 5.0) * 0.75, 0.0, 6.0), 1.0 - exp(-dt * 3.0))
	fov = FOV + fov_kick + speed_fov
	ahead = ahead.lerp(Vector3.ZERO if calm or mode != "follow" else (Vector3(vel.x, clampf(vel.y, -14.0, 0.0) * 0.8, vel.z) * 0.11).limit_length(1.3), 1.0 - exp(-dt * 2.6))
	if mode == "orbit":
		yaw += dt * 0.35
	if auto_align and moving and mode == "follow" and clock - last_manual > 2.5:
		yaw += wrapf(0.0 - yaw, -PI, PI) * minf(1.0, dt * 0.6)
	var real_y := target.y
	if hold_height and mode == "follow":
		target.y = maxf(target.y, ground_y - 1.2)
	if instant:
		smooth = target
	else:
		var k := 1.0 - exp(-dt * 10.0)
		smooth.x += (target.x - smooth.x) * k
		smooth.z += (target.z - smooth.z) * k
		smooth.y += (target.y - smooth.y) * (1.0 - exp(-dt * (5.0 if dodge or not _in_solid(global_position) else 22.0)))        # quickly through a floor
	if instant:
		reach = 1.0
		lift = 0.0
		behind_t = 0.0
	var pos := _place(lift)
	var head := smooth + Vector3(0, 0.6, 0)
	var up := 0.0
	var want := 1.0
	var buried := false
	# whoever falls off is behind the floor anyway: then the camera stays where it is
	if dodge and real_y > ground_y - 1.5 and _seen(head, _place(0.0)) < 1.0:
		# a post that rushes by is no reason to move
		behind_t += dt
		want = 0.0
		for l in [0.22, 0.44, 0.66, 0.9]:
			var part := _seen(head, _place(l))
			if part > want + 0.05:
				want = part
				up = l
	else:
		behind_t = 0.0
	if behind_t > 0.0:
		# never look out from inside a wall
		buried = _in_solid(head.lerp(pos, reach))
	if behind_t > 0.12 or behind_t == 0.0 or buried:
		lift = move_toward(lift, up, dt * (7.0 if buried else 2.8 if up > lift else 0.7))
		reach = move_toward(reach, clampf(want, 0.12, 1.0), dt * (14.0 if buried else 3.5 if want < reach else 0.9))
	if reach < 1.0:
		pos = head.lerp(pos, reach)
	if not dodge:
		# floors above floors: stay below the one overhead
		var top := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pos - Vector3(0, 1.6, 0), pos + Vector3(0, 0.3, 0), Kit.L_WORLD, ignore))
		if not top.is_empty() and smooth.y < top.position.y:
			pos.y = top.position.y - 0.3
	if shake_amt > 0.0:
		shake_amt = maxf(0.0, shake_amt - dt * 1.7)
	global_position = pos + Vector3(0, dip, 0)
	look_at(smooth + ahead + Vector3(0, 1.4 + dip * 0.6 + clampf(real_y - target.y, -7.0, 0.0) * 0.7, 0))
	if shake_amt > 0.0:
		# smooth noise, squared: small knocks stay small, big ones really rattle
		var s := shake_amt * shake_amt
		var q := clock * 26.0
		rotate_object_local(Vector3.FORWARD, noise.get_noise_2d(q, 0.0) * s * 0.075)
		translate_object_local(Vector3(noise.get_noise_2d(q, 50.0), noise.get_noise_2d(q, 90.0), 0) * s * 0.75)
