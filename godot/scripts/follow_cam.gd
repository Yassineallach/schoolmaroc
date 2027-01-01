class_name FollowCam
extends Camera3D
## Third-person orbit camera with auto-alignment, shake, flyover and orbit modes.

var yaw := 0.0
var pitch := 0.32
var dist := DIST
var smooth := Vector3.ZERO
var last_manual := -100.0
var sensitivity := 1.0
var invert := false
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
const DIST := 8.8
var mode := "follow"
var fly_curve: Curve3D
var fly_t := 0.0
var fly_dur := 1.0
var clock := 0.0
## Arena flights keep looking at this point.
var fly_focus = null
## Race flights: first along the whole course, then a cut to the faces at the start line and round behind the racer.
const TOUR := 0.66            # share of the time for the first shot
## Courses made of islands far apart show their best places one after the other instead: [eye, eye at the end, aim, aim at the end].
var shots: Array = []
var racer = null
## Dies down after a cut: the new picture settles into place instead of just standing there.
var settle := 0.0
## Whatever solid stands between camera and racer: rise above it, or slide in front of it if that is not enough.
## Unseen fences, and frames that drop out of the picture by themselves, do not count.
var ignore: Array[RID] = []
var dodge := true
var under := 0.0                  # how far the camera has come down because of a floor overhead
var reach := 1.0
var lift := 0.0
var behind_t := 0.0
var swallowed_t := 0.0

func _ready() -> void:
	fov = FOV
	noise.frequency = 1.0
	near = 0.2
	far = 600.0

func rotate_by(dx: float, dy: float) -> void:
	yaw -= dx * 0.005 * sensitivity
	pitch = clampf(pitch + dy * 0.004 * sensitivity * (-1.0 if invert else 1.0), -0.15, 1.2)
	last_manual = clock

func snap(p: Vector3, y := 0.0) -> void:
	yaw = y
	pitch = 0.32
	mode = "follow"
	smooth = p
	ground_y = p.y
	follow(0.0, p, true)

## A hard cut to somewhere else (back at a checkpoint, or another racer), never a swing through the course.
func cut(p: Vector3, y = null) -> void:
	if y != null:
		yaw = y
	smooth = p
	ground_y = p.y
	ahead = Vector3.ZERO
	settle = 0.0 if G.calm() else 1.0
	follow(0.0, p, true)

## Ground-plane basis for movement relative to the camera.
func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))

func right() -> Vector2:
	return Vector2(cos(yaw), -sin(yaw))

## points: where the camera flies (arenas, looking at `focus`), or the middle of the way to the finish (races:
## then `start` is where the racer waits).
func start_flyover(points: Array[Vector3], duration: float, focus = null, start = null, places := []) -> void:
	shots = places
	fly_focus = focus
	racer = start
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
	if fly_focus == null:
		if fly_t < TOUR or racer == null:
			_tour(fly_t / TOUR if racer != null else fly_t)
		else:
			_line_up((fly_t - TOUR) / (1.0 - TOUR))
		return
	var k := fly_t
	var e := 2 * k * k if k < 0.5 else 1 - pow(-2 * k + 2, 2) / 2
	var p := fly_curve.sample_baked(e * fly_curve.get_baked_length())
	global_position = p
	if p.distance_to(fly_focus) > 0.01:
		look_at(fly_focus)

## Over the course from the start to the finish, always looking down the way ahead.
func _tour(k: float) -> void:
	if not shots.is_empty():
		var at_shot := clampf(k, 0.0, 0.9999) * shots.size()
		var shot: Array = shots[int(at_shot)]
		var go := at_shot - floorf(at_shot)
		global_position = shot[0].lerp(shot[1], go)
		look_at(shot[2].lerp(shot[3], go))
		return
	var whole := fly_curve.get_baked_length()
	var s := (whole - 7.0) * (0.75 * k + 0.25 * smoothstep(0.0, 1.0, k))
	var behind := fly_curve.sample_baked(clampf(s - 9.0, 0.0, whole))
	var front := fly_curve.sample_baked(clampf(s + 9.0, 0.0, whole))
	var dir := front - behind
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.FORWARD
	# the highest floor nearby counts, so the view never dips into a hill
	var at := fly_curve.sample_baked(s)
	var floor_y := maxf(at.y, maxf(front.y, behind.y))
	var side := dir.cross(Vector3.UP) * sin(k * TAU) * 5.0
	global_position = Vector3(at.x, floor_y, at.z) - dir * 10.0 + side + Vector3(0, 9.0, 0)
	look_at(at + dir * 7.0 + Vector3(0, 0.5, 0))

## The faces of the crowd, then round to the place behind the racer where the game goes on.
func _line_up(k: float) -> void:
	var e := smoothstep(0.12, 1.0, k)
	var a := lerpf(PI * 0.86, 0.0, e)
	var tilt := lerpf(0.16, 0.32, e)
	var d := lerpf(8.0, dist, e) + 2.5 * sin(e * PI)
	var p: Vector3 = racer
	global_position = p + Vector3(sin(a) * cos(tilt), sin(tilt), cos(a) * cos(tilt)) * d + Vector3(0, 1.2 + 1.6 * sin(e * PI), 0)
	look_at(p + Vector3(0, lerpf(0.7, 1.4, e), 0))

func shake(a: float) -> void:
	if not G.calm():
		shake_amt = minf(1.0, maxf(shake_amt, a))

## A push on the camera: wide > 0 opens the view for a moment, down > 0 makes it sink.
func kick(wide: float, down := 0.0) -> void:
	if not G.calm():
		fov_v += wide
		dip_v -= down

func _place(more: float) -> Vector3:
	var a := minf(pitch + more + settle * 0.16, maxf(pitch, 1.2))
	return smooth + Vector3(sin(yaw) * cos(a), sin(a), cos(yaw) * cos(a)) * (dist + settle * 2.2) + Vector3(0, 1.2, 0)

## How much of the way from the racer to the camera is free, 0 to 1.
func _seen(head: Vector3, pos: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(head, pos, Kit.L_WORLD | Kit.L_OBST, ignore)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return 1.0 if hit.is_empty() else clampf(head.distance_to(hit.position) / head.distance_to(pos) - 0.06, 0.0, 0.99)

## Is there a floor between the racer and the camera, higher than the racer's head?
func _roofed(head: Vector3, pos: Vector3) -> bool:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(head, pos, Kit.L_WORLD, ignore))
	return not hit.is_empty() and hit.position.y > head.y + 0.9

func _in_solid(p: Vector3, mask: int) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collision_mask = mask
	q.exclude = ignore
	return not get_world_3d().direct_space_state.intersect_point(q, 1).is_empty()

func _springs(dt: float) -> void:
	var sdt := minf(dt, 0.033)
	fov_v += (-fov_kick * 130.0 - fov_v * 15.0) * sdt
	fov_kick += fov_v * sdt
	dip_v += (-dip * 160.0 - dip_v * 16.0) * sdt
	dip += dip_v * sdt

## A scene has placed the camera itself: only kicks and shakes are added.
func staged(dt: float) -> void:
	clock += dt
	_springs(dt)
	if shake_amt > 0.0:
		shake_amt = maxf(0.0, shake_amt - dt * 0.9)
		var s := shake_amt * shake_amt * 0.5
		translate_object_local(Vector3(noise.get_noise_2d(clock * 28.0, 0.0), noise.get_noise_2d(0.0, clock * 28.0), 0.0) * s)

## Whoever stands right in front of the lens is not drawn, so nobody ever fills the picture with their back.
func clear_lens(list: Array, who: Contestant) -> void:
	var look := -global_basis.z
	for c in list:
		var close := false
		if c != who and mode == "follow" and not c.hidden_out:
			var off: Vector3 = c.global_position + Vector3(0, 0.3, 0) - global_position
			var deep := off.dot(look)
			var more := 0.0 if c.model.visible else 0.3
			close = off.length() < 1.7 + more or (deep > 0.0 and deep < 2.7 + more and (off - look * deep).length() < 0.8 + more)
		if c.model.visible == close:
			c.model.visible = not close

func follow(dt: float, target: Vector3, instant := false, moving := false, vel := Vector3.ZERO) -> void:
	clock += dt
	if mode == "fly" and fly_curve:
		fov = FOV
		_fly(dt)
		return
	_springs(dt)
	settle = maxf(0.0, settle * exp(-dt * 7.0) - dt * 0.05)
	# only what is faster than running (a dive, a boost, a cannon shot) opens the view: at a run the racer keeps their size
	var hs := Vector2(vel.x, vel.z).length()
	var calm := G.calm()
	speed_fov = lerpf(speed_fov, 0.0 if calm else clampf((hs - 9.0) * 0.7, 0.0, 6.0), 1.0 - exp(-dt * 3.0))
	fov = FOV + fov_kick + speed_fov
	ahead = ahead.lerp(Vector3.ZERO if calm or mode != "follow" else (Vector3(vel.x, clampf(vel.y, -14.0, 0.0) * 0.8, vel.z) * 0.04).limit_length(0.5), 1.0 - exp(-dt * 2.6))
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
		# close behind in every direction, so the racer keeps their place in the picture in turns, jumps and hits
		var k := 1.0 - exp(-dt * 24.0)
		smooth.x += (target.x - smooth.x) * k
		smooth.z += (target.z - smooth.z) * k
		smooth.y += (target.y - smooth.y) * (1.0 - exp(-dt * 24.0))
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
		swallowed_t = 0.0
	if behind_t > 0.0:
		# never look out from inside a wall, nor from inside something big that moves; a bar that sweeps past does not count
		var eye := head.lerp(pos, reach)
		swallowed_t = swallowed_t + dt if _in_solid(eye, Kit.L_OBST) else 0.0
		buried = swallowed_t > 0.06 or _in_solid(eye, Kit.L_WORLD)
	if behind_t > 0.3 or behind_t == 0.0 or buried:         # until then the racer shows as a shape
		lift = move_toward(lift, up, dt * (7.0 if buried else 2.8 if up > lift else 0.7))
		# closer than that the racer no longer fits in; only go there if the camera would be inside a wall otherwise
		if want < 0.3 and not _in_solid(head.lerp(_place(lift), 0.3), Kit.L_WORLD | Kit.L_OBST):
			want = 0.3
		reach = move_toward(reach, clampf(want, 0.12, 1.0), dt * (14.0 if buried else 3.5 if want < reach else 0.9))
	if reach < 1.0:
		pos = head.lerp(pos, reach)
	if not dodge:
		# floors above floors: stay below the one overhead, and near its edge look in under it
		var down := 0.0
		var top := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(pos.x, smooth.y + 0.6, pos.z), pos + Vector3(0, 0.3, 0), Kit.L_WORLD, ignore))
		if not top.is_empty() and top.normal.y < -0.5:
			down = pos.y - top.position.y + 0.3
		var room := down
		while down < pos.y - smooth.y - 1.0 and _roofed(head, pos - Vector3(0, down, 0)):
			down += 0.5
		under = down if instant else maxf(room, lerpf(under, down, 1.0 - exp(-dt * 9.0)))
		pos.y -= under
	if shake_amt > 0.0:
		shake_amt = maxf(0.0, shake_amt - dt * 1.7)
	global_position = pos + Vector3(0, dip, 0)
	# from close by it looks at the racer, not over their head
	look_at(smooth + ahead + Vector3(0, lerpf(0.6, 1.4, smoothstep(0.1, 0.5, reach)) + dip * 0.6 + clampf(real_y - target.y, -7.0, 0.0) * 0.7, 0))
	if shake_amt > 0.0:
		# smooth noise, squared: small knocks stay small, big ones really rattle
		var s := shake_amt * shake_amt
		var q := clock * 26.0
		rotate_object_local(Vector3.FORWARD, noise.get_noise_2d(q, 0.0) * s * 0.075)
		translate_object_local(Vector3(noise.get_noise_2d(q, 50.0), noise.get_noise_2d(q, 90.0), 0) * s * 0.75)
