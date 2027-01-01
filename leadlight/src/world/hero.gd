class_name Hero
extends Node3D
## The figure of the player: the Glazier with the clips, a blink now and then and a smile in a jump.
## The body gives way to every start, stop, turn and landing, and Loose does the same for cloth and hair.

signal stepped(side: int)  # a boot came down: -1 left, 1 right

const SIZE := 1.42
const LANDS: Array[float] = [0.02, 0.52]  # when the left and the right boot come down, in both clips
const GROUND := {"Run": 2.06, "Sprint": 4.15}  # how far each clip carries the hero in a second at this size

var _body: Node3D
var _moves: AnimationPlayer
var _loose := Loose.new()
var _face: MeshInstance3D
var _blink := 2.0  # seconds until the lids are shut
var _smile := 0.0
var _lean := Vector3.ZERO  # forward, how tall, sideways
var _lean_speed := Vector3.ZERO
var _was := Transform3D()
var _pace := 0.0
var _beat := 0.0  # how far the clip was in the last frame


func _init(models: Models) -> void:
	_body = load("res://assets/models/glazier.glb").instantiate()
	var skin := models.material("hero", {"skin": models.picture("glazier")})
	for m: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		m.material_override = skin
		if m.get_blend_shape_count():
			_face = m
	_body.scale = Vector3.ONE * SIZE
	_body.find_child("Skeleton3D", true, false).add_child(_loose)
	add_child(_body)
	_moves = _body.find_child("AnimationPlayer", true, false)
	_moves.play("Idle")


func _process(dt: float) -> void:
	# No work for the phone while a pane covers the islands.
	_moves.active = is_visible_in_tree()
	_loose.active = _moves.active
	_loose.stands = move_toward(_loose.stands, float(_moves.current_animation == "Idle"), dt * 5.0)
	_loose.calm = Motion.still()
	if not _moves.active:
		_loose.rest()
		return
	_give(dt)
	_tread()
	_blink = randf_range(2.0, 5.5) if _blink < -0.09 else _blink - dt
	_smile = move_toward(_smile, 1.0 if _moves.current_animation in ["Jump", "Land"] else 0.0, dt * 6)
	var shut := 0.0 if Motion.still() else clampf(1.0 - absf(_blink) / 0.09, 0, 1)
	for id: String in ["Blink_L", "Blink_R"]:
		_face.set_blend_shape_value(_face.find_blend_shape_by_name(id), shut)
	_face.set_blend_shape_value(_face.find_blend_shape_by_name("Smile"), _smile)


func _tread() -> void:
	if not _moves.current_animation in GROUND:
		_beat = 0.0
		return
	var now := _moves.current_animation_position / _moves.current_animation_length
	for k in 2:
		var since := fposmod(now - LANDS[k], 1.0)
		if since < fposmod(now - _beat, 1.0):
			stepped.emit(-1 if k == 0 else 1)
	_beat = now


## Tips forward when he sets off or stops, leans into turns, and is pressed together by a landing.
func _give(dt: float) -> void:
	var way := position - _was.origin
	var pace := Vector2(way.x, way.z).length() / maxf(dt, 0.001)
	var turn := angle_difference(_was.basis.get_euler().y, rotation.y) / maxf(dt, 0.001)
	_was = transform
	if Motion.still() or way.length() > 1.5 or dt > 0.25:
		_lean = Vector3.ZERO
		_lean_speed = Vector3.ZERO
		_pace = 0.0
	else:
		_lean_speed.x += absf(pace - _pace) * 0.3
		_pace = pace
		var bank := clampf(-turn * pace * 0.012, -0.24, 0.24)
		var steps := ceili(dt * 60)
		for _i in steps:
			_lean_speed += (Vector3(0, 0, bank) - _lean) * 170.0 * dt / steps
			_lean_speed *= exp(-9.0 * dt / steps)
			_lean += _lean_speed * dt / steps
	_body.rotation = Vector3(clampf(_lean.x, -0.2, 0.2), 0, _lean.z)
	var tall := 1.0 + clampf(_lean.y, -0.2, 0.12)
	_body.scale = Vector3(1 / sqrt(tall), tall, 1 / sqrt(tall)) * SIZE


## The clip keeps to the speed over the ground, so the boots do not slide. Below a sprint he jogs.
func sprint(speed: float) -> void:
	var now := _moves.current_animation
	var clip := "Sprint" if speed > (3.1 if now == "Sprint" else 3.5) else "Run"
	if now != clip:
		# The same foot stays in front from one clip to the other.
		var at := _moves.current_animation_position / _moves.current_animation_length if now in GROUND else 0.0
		_moves.play(clip, 0.12)
		_moves.seek(at * _moves.current_animation_length)
	_moves.speed_scale = maxf(speed / GROUND[clip], 0.6)


## Lets a landing or a reach come to its end first.
func stand() -> void:
	_moves.speed_scale = 1.0
	if Motion.still():
		_moves.play("Idle")
		_moves.seek(0, true)
		_moves.pause()
	elif not _moves.is_playing() or _moves.current_animation in ["Run", "Sprint", "Jump"]:
		_moves.play("Idle", 0.2)


## Puts out a hand to the altar before him.
func reach() -> void:
	if not Motion.still():
		_moves.speed_scale = 1.0
		_moves.play("Reach", 0.12, 1.5)


## A jump of `secs`, from its crouch to the landing, at the point k from 0 to 1.
func leap(k: float, secs: float) -> void:
	_moves.speed_scale = 1.0
	if k < 0.8 and _moves.current_animation != "Jump":
		_moves.play("Jump", 0.06, 0.64 / (0.8 * secs))
		_moves.seek(0.16)
		_lean_speed.y = 1.6
	elif k >= 0.8 and _moves.current_animation == "Jump":
		_moves.play("Land", 0.05, 1.4)
		_moves.seek(0.16)
		_lean_speed.y = -3.0
