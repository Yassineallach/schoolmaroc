class_name Hero
extends Node3D
## The figure of the player: the Adventurer with his clips, a blink now and then and a smile when he jumps.

const SIZE := 1.42
const GROUND := 4.6  # how far the sprint carries him in a second at this size

var _moves: AnimationPlayer
var _face: MeshInstance3D
var _blink := 2.0  # seconds until the lids are shut
var _smile := 0.0


func _init(models: Models) -> void:
	var body: Node3D = load("res://assets/models/adventurer.glb").instantiate()
	var skin := models.material("prop", {"skin": models.picture("adventurer"), "tint": Color(0.88, 0.92, 0.94), "steps": 5.0, "soft": 1.0, "glow": 0.05, "own_normals": 1.0, "rim": 0.7})
	skin.next_pass = models.material("ink", {"own_normals": 1.0, "width": 0.0009})
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		m.material_override = skin
		if m.get_blend_shape_count():
			_face = m
	body.scale = Vector3.ONE * SIZE
	add_child(body)
	_moves = body.find_child("AnimationPlayer", true, false)
	_moves.play("Idle")


func _process(dt: float) -> void:
	# No work for the phone while a pane covers the islands.
	_moves.active = is_visible_in_tree()
	if not _moves.active:
		return
	_blink = randf_range(2.0, 5.5) if _blink < -0.09 else _blink - dt
	_smile = move_toward(_smile, 1.0 if _moves.current_animation in ["Jump", "Land"] else 0.0, dt * 6)
	var shut := 0.0 if Motion.still() else clampf(1.0 - absf(_blink) / 0.09, 0, 1)
	for id: String in ["Blink_L", "Blink_R"]:
		_face.set_blend_shape_value(_face.find_blend_shape_by_name(id), shut)
	_face.set_blend_shape_value(_face.find_blend_shape_by_name("Smile"), _smile)


## The clip keeps to the speed over the ground, so the boots do not slide.
func sprint(speed: float) -> void:
	if _moves.current_animation != "Sprint":
		_moves.play("Sprint", 0.12)
	# Never in slow motion, not even on his first and last step.
	_moves.speed_scale = maxf(speed / GROUND, 0.8)


## Lets a landing or a reach come to its end first.
func stand() -> void:
	_moves.speed_scale = 1.0
	if Motion.still():
		_moves.play("Idle")
		_moves.seek(0, true)
		_moves.pause()
	elif not _moves.is_playing() or _moves.current_animation in ["Sprint", "Jump"]:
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
	elif k >= 0.8 and _moves.current_animation == "Jump":
		_moves.play("Land", 0.05, 1.4)
		_moves.seek(0.16)
