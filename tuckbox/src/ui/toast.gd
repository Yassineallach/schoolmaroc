class_name Toast
extends Control
## Says that something has been achieved, in the column beside the board, where it hides
## nothing that is being played. One at a time, and never in the way of a finger.

const WAIT := 0.9  # let the step or the solving tune finish first
const STAY := 3.6
const MANY := 3  # more than this at once are only counted

## Gives the space to use: x and y of the corner, and the width.
var place: Callable
var _todo: Array[Dictionary] = []
var _box: PanelContainer
var _sparks := Sparks.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_sparks.z_index = 1  # over the notice itself
	add_child(_sparks)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5  # over any screen that comes later
	Progress.achieved.connect(_on_achieved)


func _on_achieved(ids: PackedStringArray) -> void:
	if ids.size() > MANY:
		_todo.push_back({"title": "For what you have already done", "name": "%d achievements" % ids.size(), "like": Achievements.by_id(ids[0])})
	else:
		for id in ids:
			_todo.push_back({"title": "Achievement", "name": Achievements.by_id(id).name, "like": Achievements.by_id(id)})
	if _box == null:
		_next()


func _next() -> void:
	if _todo.is_empty():
		return
	var news: Dictionary = _todo.pop_front()
	_sparks.off = not Progress.flying
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var badge := Badge.make(news.like, true, 72.0)
	row.add_child(badge)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	for line: Label in [Kit.label(news.title, 22), Kit.label(news.name, 28, true)]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(line)
	_box = Kit.plate([row])
	_box.modulate.a = 0.0
	_box.accessibility_name = "%s: %s" % [news.title, news.name]
	_box.accessibility_live = AccessibilityServer.LIVE_POLITE
	for part: Control in [row, words]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var tween := create_tween()
	tween.tween_interval(WAIT)
	tween.tween_callback(func() -> void:
		Sound.play("shelf", -3.0)
		Sound.play_later(0.4, "shine", -9.0)
		Progress.buzz(25)
		if not Progress.calm:
			Juice.nudge(badge, 1.35)
			var middle := badge.get_global_rect().get_center()
			_sparks.burst(-1, middle, 9, 11.0, 300.0, [Achievements.color(news.like), Palette.STAR], Sparks.Shape.CHIP, 0.12)
			_sparks.burst(-1, middle, 6, 17.0, 210.0, [Palette.STAR], Sparks.Shape.STAR, 0.2))
	tween.tween_property(_box, "modulate:a", 1.0, 0.16)
	if not Progress.calm:
		_box.scale = Vector2.ONE * 0.7
		tween.parallel().tween_property(_box, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(STAY)
	tween.tween_property(_box, "modulate:a", 0.0, 0.2)
	if not Progress.calm:
		tween.parallel().tween_property(_box, "scale", Vector2.ONE * 0.9, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		_box.queue_free()
		_box = null
		_next())


## The words beside the board come and go, so keep looking for the free space.
func _process(_delta: float) -> void:
	if _box:
		var spot: Vector3 = place.call()
		if _box.get_meta("wide", 0.0) != spot.z:
			Kit.set_wide(_box, spot.z)
		_box.position = Vector2(spot.x, spot.y)
		_box.pivot_offset = _box.size * 0.5
