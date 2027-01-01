class_name Mascot
extends Node3D
## The orange mascot: loads the rigged model and plays its clips with short cross-fades.
##
##     var m := Mascot.new()
##     add_child(m)
##     m.play("Walk")
##     m.play("Wave", "Idle")      # play once, then go back to Idle
##     m.set_skin("dino")          # change clothes, the current clip keeps playing

## Every skin has the same bone and clip names; "_hq.glb" or "_mobile.glb" is added to the path.
const SKINS := {
	"orange": "res://assets/characters/mascot/mascot",
	"dino": "res://assets/characters/mascot/skins/dino",
	"shark": "res://assets/characters/mascot/skins/shark",
	"octopus": "res://assets/characters/mascot/skins/octopus",
	"axolotl": "res://assets/characters/mascot/skins/axolotl",
	"bumble": "res://assets/characters/mascot/skins/bumble",
	"toadstool": "res://assets/characters/mascot/skins/toadstool",
	"peacock": "res://assets/characters/mascot/skins/peacock",
	"toucan": "res://assets/characters/mascot/skins/toucan",
	"diver": "res://assets/characters/mascot/skins/diver",
	"cactus": "res://assets/characters/mascot/skins/cactus",
	"racer": "res://assets/characters/mascot/skins/racer",
	"boxer": "res://assets/characters/mascot/skins/boxer",
	"dojo": "res://assets/characters/mascot/skins/dojo",
	"downhill": "res://assets/characters/mascot/skins/downhill",
	"fencer": "res://assets/characters/mascot/skins/fencer",
	"keeper": "res://assets/characters/mascot/skins/keeper",
	"mask": "res://assets/characters/mascot/skins/mask",
	"titan": "res://assets/characters/mascot/skins/titan",
}
const LOOPS: Array[String] = ["Idle", "LookAround", "Walk", "Run", "Fall", "Wave", "Victory", "Dance", "Hold", "Tumble", "Slide", "Ready", "Stretch", "Worry", "Float", "Reach", "Hoist", "Twirl", "Flex", "Backflip", "Drums", "Nap", "Giggle", "Rocket"]

## Use the detailed model (menus, podium). Off: the light model for gameplay.
@export var high_quality := true
@export var autoplay := "Idle"
@export_enum("orange", "dino", "shark", "octopus", "axolotl", "bumble", "toadstool", "toucan", "diver", "cactus", "peacock", "racer", "boxer", "dojo", "downhill", "fencer", "keeper", "mask", "titan") var skin := "orange"

var player: AnimationPlayer
var skeleton: Skeleton3D
var _model: Node3D


func _ready() -> void:
	_load_model()
	if autoplay != "":
		play(autoplay)


## Swaps the costume and carries on with the same clip at the same moment.
func set_skin(id: String) -> void:
	if not SKINS.has(id):
		push_error("Mascot has no skin named " + id)
		return
	skin = id
	if not is_node_ready():
		return
	var clip := player.current_animation
	var at := player.current_animation_position if clip != "" else 0.0
	var queued := player.get_queue()
	_model.queue_free()
	_load_model()
	if clip != "":
		player.play(clip)
		player.seek(at, true)
		for q in queued:
			player.queue(q)


func _load_model() -> void:
	var path: String = SKINS[skin] + ("_hq.glb" if high_quality else "_mobile.glb")
	var model: Node3D = (load(path) as PackedScene).instantiate()
	_model = model
	add_child(model)
	if MascotModel.COSTUMES.has(skin):
		# these share the dinosaur's clips and bring only their shape and picture
		var dino: Node = (load(SKINS.dino + "_mobile.glb") as PackedScene).instantiate()
		var library: AnimationLibrary = dino.find_children("*", "AnimationPlayer", true, false)[0].get_animation_library("")
		dino.free()
		player = AnimationPlayer.new()
		model.add_child(player)
		player.add_animation_library("", library)
		model.find_children("*", "MeshInstance3D", true, false)[0].set_surface_override_material(0, MascotModel.costume_material(skin, "suit_green", "orange", high_quality))
	else:
		player = model.find_children("*", "AnimationPlayer", true, false)[0]
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for clip in player.get_animation_list():
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if clip in LOOPS else Animation.LOOP_NONE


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
