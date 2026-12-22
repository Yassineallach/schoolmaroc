class_name Mascot
extends Node3D
## The orange mascot: loads the rigged model and plays its clips with short cross-fades.
##
##     var m := Mascot.new()
##     add_child(m)
##     m.play("Walk")
##     m.play("Wave", "Idle")      # play once, then go back to Idle

const HQ := "res://assets/characters/mascot/mascot_hq.glb"
const MOBILE := "res://assets/characters/mascot/mascot_mobile.glb"
const LOOPS: Array[String] = ["Idle", "LookAround", "Walk", "Run", "Fall", "Wave", "Victory", "Dance", "Hold", "Tumble"]

## Use the detailed model (menus, podium). Off: the light model for gameplay.
@export var high_quality := true
@export var autoplay := "Idle"

var player: AnimationPlayer
var skeleton: Skeleton3D


func _ready() -> void:
	var model: Node3D = (load(HQ if high_quality else MOBILE) as PackedScene).instantiate()
	add_child(model)
	player = model.find_children("*", "AnimationPlayer", true, false)[0]
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for clip in player.get_animation_list():
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if clip in LOOPS else Animation.LOOP_NONE
	if autoplay != "":
		play(autoplay)


## Plays `clip`; when `then` is given, that clip follows once the first one has finished one cycle.
func play(clip: String, then := "", blend := 0.12) -> void:
	if not player.has_animation(clip):
		push_error("Mascot has no clip named " + clip)
		return
	player.clear_queue()
	player.play(clip, blend)
	if then != "":
		if clip in LOOPS:
			get_tree().create_timer(player.get_animation(clip).length).timeout.connect(
				func() -> void:
					if player.current_animation == clip:
						player.play(then, blend))
		else:
			player.queue(then)
