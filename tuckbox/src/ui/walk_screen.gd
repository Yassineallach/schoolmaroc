class_name WalkScreen
extends Control
## A board you walk on, by swiping anywhere, with keys, or with arrow buttons if they are
## switched on in the settings.
## The levels and the map are both this.

const SWIPE := 56.0  # 28 dp of finger travel per step
const FIRST_REPEAT := 0.25
const SWIPE_REPEAT := 0.4  # longer, so a finger left resting after a stroke does nothing
const NEXT_REPEAT := 0.13
const SMALL := 104.0
const GAP := 12.0

var paused := false
var done := false  # nothing left to walk for; arrows go to the buttons
var board: BoardView
var _pad: Array[IconButton] = []
var _queued := -1
var _thumbs := {}  # touch index -> pad direction
var _swipes := {}  # touch index -> where the current stroke started
var _swiped := false  # the last touch was a stroke, so it is not also a tap
var _held_dir := -1
var _held_for := 0.0


## Try to move. `fresh` is false while an arrow is only being held.
func _press(_d: int, _fresh := true) -> void:
	pass


## Read settings and progress again, after the menu.
func refresh() -> void:
	pass


func _other_key(_code: Key, _echo: bool) -> void:
	pass


# ---- layout ---------------------------------------------------------------------

func add_pad() -> void:
	for d in 4:
		var button := IconButton.make(["up", "right", "down", "left"][d], ["Move up", "Move right", "Move down", "Move left"][d], _press.bind(d))
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE  # touches are read in _input
		add_child(button)
		_pad.push_back(button)


## Fits the current room in the middle of the screen, with the round-the-edge buttons in
## the space left over at the sides. Returns the right-hand column, for words and arrows.
func lay_out_board() -> Rect2:
	var safe := Kit.safe_rect(self).grow(-20.0)
	var key := Kit.TOUCH
	var pad := Vector2.ONE * (key * 3 + GAP * 2)
	var wide := clampf(safe.end.x - (size.x + size.y) * 0.5, pad.x if Progress.arrows else 270.0, 444.0)
	var side := Rect2(safe.end.x - wide, safe.position.y, wide, safe.size.y)
	var cells := [Vector2(1, 0), Vector2(2, 1), Vector2(1, 2), Vector2(0, 1)]
	for d in 4:
		put(_pad[d], Rect2(side.end - pad + cells[d] * (key + GAP), Vector2(key, key)))
		_pad[d].visible = Progress.arrows and not done
	board.position = Vector2.ZERO
	board.size = size
	var half := minf(size.x * 0.5 - safe.position.x - SMALL, side.position.x - size.x * 0.5) - GAP
	board.focus = Rect2(size.x * 0.5 - half, 0, half * 2.0, size.y)
	board.queue_redraw()
	return side


func put(control: Control, rect: Rect2) -> void:
	control.custom_minimum_size = Vector2.ZERO
	control.position = rect.position
	control.size = rect.size


# ---- input ----------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if paused or not is_visible_in_tree():
		return
	if event is InputEventKey:
		_on_key(event)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_swiped = false
			var d := _pad_at(event.position)
			if d >= 0:
				_thumbs[event.index] = d
				_pad[d].thumb_down = true
				_hold(d)
				_press(d)
			elif not _on_button(event.position):
				_swipes[event.index] = event.position
		else:
			if _swipes.erase(event.index) and _thumbs.is_empty():
				_held_dir = -1
			_release(event.index)
	elif event is InputEventScreenDrag:
		if _swipes.has(event.index):
			var travel: Vector2 = event.position - _swipes[event.index]
			if maxf(absf(travel.x), absf(travel.y)) >= SWIPE:
				_swipes[event.index] = event.position
				_swiped = true
				var d := (1 if travel.x > 0 else 3) if absf(travel.x) > absf(travel.y) else (2 if travel.y > 0 else 0)
				_hold(d, SWIPE_REPEAT)
				_press(d)
		elif _thumbs.has(event.index):
			# A thumb may slide from one arrow to another without lifting.
			var d := _pad_at(event.position)
			if d >= 0 and d != _thumbs[event.index]:
				_release(event.index)
				_thumbs[event.index] = d
				_pad[d].thumb_down = true
				_hold(d)
				_press(d)


func _on_key(event: InputEventKey) -> void:
	var d := -1
	var code := event.physical_keycode if event.physical_keycode else event.keycode
	match code:
		KEY_UP, KEY_W: d = 0
		KEY_RIGHT, KEY_D: d = 1
		KEY_DOWN, KEY_S: d = 2
		KEY_LEFT, KEY_A: d = 3
		_:
			if event.pressed:
				_other_key(code, event.echo)
			return
	if done:
		return  # arrows move between the buttons of the solved panel
	get_viewport().set_input_as_handled()
	if event.echo:
		return
	if event.pressed:
		_hold(d)
		_press(d)
	elif _held_dir == d:
		_held_dir = -1


func _pad_at(point: Vector2) -> int:
	if not _pad[0].visible:
		return -1
	for d in 4:
		if _pad[d].get_rect().grow(6.0).has_point(point):
			return d
	return -1


## A stroke may start anywhere except on the buttons around the board. Buttons that lie
## over the board itself let touches pass.
func _on_button(point: Vector2) -> bool:
	for child in get_children():
		if child is BaseButton and child.visible and child.mouse_filter == MOUSE_FILTER_STOP and child.get_rect().has_point(point):
			return true
	return false


func _release(touch: int) -> void:
	if not _thumbs.has(touch):
		return
	var d: int = _thumbs[touch]
	_thumbs.erase(touch)
	if not _thumbs.values().has(d):
		_pad[d].thumb_down = false
		if _held_dir == d:
			_held_dir = -1


func release_all() -> void:
	for touch in _thumbs.keys():
		_release(touch)
	_swipes.clear()
	_held_dir = -1
	_queued = -1


func _hold(d: int, wait := FIRST_REPEAT) -> void:
	_held_dir = d
	_held_for = -wait


func _process(delta: float) -> void:
	if _held_dir < 0 or paused or done:
		return
	_held_for += delta
	if _held_for >= NEXT_REPEAT:
		_held_for = 0.0
		if not board.is_animating():
			_press(_held_dir, false)
