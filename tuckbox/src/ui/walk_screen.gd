class_name WalkScreen
extends Screen
## A board you walk on, by swiping anywhere, with keys, with a game controller, or with arrow
## buttons if they are switched on in the settings.
## The levels and the map are both this.

const SWIPE := 56.0  # 28 dp of finger travel per step
const FIRST_REPEAT := 0.25
const SWIPE_REPEAT := 0.4  # longer, so a finger left resting after a stroke does nothing
const NEXT_REPEAT := 0.13
const STICK_ON := 0.55  # how far a stick leans before it counts, and before it lets go
const STICK_OFF := 0.35
const SMALL := 104.0
const GAP := 12.0

static var by_pad := false  # the player last used a game controller

var done := false  # nothing left to walk for; arrows go to the buttons
var board: BoardView
var _plate: PanelContainer  # words about where you are
var _side := Rect2()  # the column to the right of the board
var _pad: Array[IconButton] = []
var _queued := -1
var _thumbs := {}  # touch index -> pad direction
var _swipes := {}  # touch index -> where the current stroke started
var _swiped := false  # the last touch was a stroke, so it is not also a tap
var _held_dir := -1
var _held_for := 0.0
var _stick := Vector2.ZERO
var _stick_dir := -1
var _held_button := JOY_BUTTON_INVALID  # one that repeats
var _button_for := 0.0


## Try to move. `fresh` is false while an arrow is only being held.
func _press(_d: int, _fresh := true) -> void:
	pass


## What a key does, other than walking. See Keys.
func _act(_action: String, _echo: bool) -> void:
	pass


## Returns true for a button that does its work again while it is held.
func _pad_button(_button: JoyButton, _echo: bool) -> bool:
	return false


## Words that name the controls have changed.
func _controls_changed() -> void:
	pass


## The settings that have to do with how things look and move.
func tune_board() -> void:
	board.shapes = Progress.shapes
	board.calm = Progress.calm
	board.pace = Progress.pace()
	board.zoom = Progress.zoom_pace()
	board.flying = Progress.flying
	board.eyes = Progress.eyes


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
	var left := safe.position.x + SMALL + GAP
	board.between = Rect2(left, 0, side.position.x - GAP - left, size.y)
	board.queue_redraw()
	_side = side
	return side


## The top of what is free in the column beside the board, and its width.
func free_spot() -> Vector3:
	var y := _plate.position.y + _plate.size.y + GAP if _plate.visible else _side.position.y
	return Vector3(_side.position.x, y, _side.size.x)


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
	elif event is InputEventJoypadButton:
		_on_pad_button(event)
	elif event is InputEventJoypadMotion:
		_on_stick(event)
	elif event is InputEventScreenTouch:
		_note_controls(false)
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
	var action := Keys.action_for(event.physical_keycode if event.physical_keycode else event.keycode, false)
	var d := Keys.WAYS.find(action)
	if d < 0:
		if event.pressed and action != "":
			_act(action, event.echo)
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


func _on_pad_button(event: InputEventJoypadButton) -> void:
	_note_controls(true)
	if done:
		return  # the controller moves between the buttons of the solved panel
	get_viewport().set_input_as_handled()
	var d := [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT].find(event.button_index)
	if d >= 0:
		_lean(d, event.pressed)
	elif event.button_index == JOY_BUTTON_START:
		if event.pressed:
			menu_wanted.emit()
	elif event.pressed:
		_held_button = event.button_index if _pad_button(event.button_index, false) else JOY_BUTTON_INVALID
		_button_for = -FIRST_REPEAT
	elif event.button_index == _held_button:
		_held_button = JOY_BUTTON_INVALID


func _on_stick(event: InputEventJoypadMotion) -> void:
	if event.axis != JOY_AXIS_LEFT_X and event.axis != JOY_AXIS_LEFT_Y:
		return
	_stick[event.axis] = event.axis_value
	var far := maxf(absf(_stick.x), absf(_stick.y))
	if far >= STICK_ON:
		_note_controls(true)
	if done:
		_stick_dir = -1
		return
	get_viewport().set_input_as_handled()
	if far <= STICK_OFF:
		if _stick_dir >= 0:
			_lean(_stick_dir, false)
		_stick_dir = -1
	elif far >= STICK_ON:
		var d := (1 if _stick.x > 0 else 3) if absf(_stick.x) > absf(_stick.y) else (2 if _stick.y > 0 else 0)
		if d != _stick_dir:
			_stick_dir = d
			_lean(d, true)


func _lean(d: int, on: bool) -> void:
	if on:
		_hold(d)
		_press(d)
	elif _held_dir == d:
		_held_dir = -1


func _note_controls(pad: bool) -> void:
	if by_pad != pad:
		by_pad = pad
		_controls_changed()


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
	_stick_dir = -1
	_held_button = JOY_BUTTON_INVALID


func _hold(d: int, wait := FIRST_REPEAT) -> void:
	_held_dir = d
	_held_for = -wait


func _process(delta: float) -> void:
	if _held_button != JOY_BUTTON_INVALID and not paused and not done:
		_button_for += delta
		if _button_for >= NEXT_REPEAT:
			_button_for = 0.0
			_pad_button(_held_button, true)
	if _held_dir < 0 or paused or done:
		return
	_held_for += delta
	if _held_for >= Progress.HOLDS[Progress.hold] / Progress.pace():
		_held_for = 0.0
		if not board.is_animating():
			board.hurry = maxf(1.0, BoardView.STEP_TIME / Progress.HOLDS[Progress.hold])
			_press(_held_dir, false)
			board.hurry = 1.0
