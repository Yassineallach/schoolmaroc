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
var mode := "follow"
var fly_curve: Curve3D
var fly_t := 0.0
var fly_dur := 1.0
var clock := 0.0
## Arena flights keep looking at this point; null looks ahead along the course.
var fly_focus = null
## Rounds with tall solid pieces: slide in front of whatever stands between camera and racer.
var avoid_walls := false
var reach := 1.0

func _ready() -> void:
	fov = 62.0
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
		shake_amt = maxf(shake_amt, a)

func follow(dt: float, target: Vector3, instant := false, moving := false) -> void:
	clock += dt
	if mode == "fly" and fly_curve:
		_fly(dt)
		return
	if mode == "orbit":
		yaw += dt * 0.35
	if auto_align and moving and mode == "follow" and clock - last_manual > 2.5:
		yaw += wrapf(0.0 - yaw, -PI, PI) * minf(1.0, dt * 0.6)
	if instant:
		smooth = target
	else:
		var k := 1.0 - exp(-dt * 10.0)
		smooth.x += (target.x - smooth.x) * k
		smooth.z += (target.z - smooth.z) * k
		smooth.y += (target.y - smooth.y) * (1.0 - exp(-dt * 5.0))
	var cp := cos(pitch)
	var off := Vector3(sin(yaw) * cp, sin(pitch), cos(yaw) * cp) * dist
	var pos := smooth + off + Vector3(0, 1.2, 0)
	if avoid_walls:
		var eye := smooth + Vector3(0, 1.4, 0)
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, pos, Kit.L_WORLD))
		var want := 1.0 if hit.is_empty() else clampf(eye.distance_to(hit.position) / eye.distance_to(pos) - 0.06, 0.2, 1.0)
		reach = want if want < reach else move_toward(reach, want, dt * 1.2)
		pos = eye.lerp(pos, reach)
	if shake_amt > 0.0:
		shake_amt = maxf(0.0, shake_amt - dt * 1.8)
		var s := shake_amt * 0.35
		pos += Vector3(randf_range(-0.5, 0.5) * s, randf_range(-0.5, 0.5) * s, 0)
	global_position = pos
	look_at(smooth + Vector3(0, 1.4, 0))
