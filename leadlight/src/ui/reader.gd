extends Node
## Speaks the screen through the phone's own voice, because Godot 4.7 offers nothing to
## TalkBack on Android.
##
## Slide one finger to hear what lies under it. Two quick taps anywhere use the last thing
## heard. A flick right or left goes to the next or previous thing. Two fingers scroll.
## With a mouse, hovering reads and a click uses.

signal spoke(text: String)

const HOLD := 0.16  # seconds before a resting finger starts to read
const TWICE := 0.35
const FLICK := 0.28
const VOICE_ID := 7

var item: Control  # what was read last
var _said := ""
var _fingers := {}
var _press := Vector2.ZERO
var _down_for := -1.0
var _reading := false
var _scrolled := false
var _tap_ago := INF
var _tap_at := Vector2.ZERO
var _hovered := false
var _own := false  # an event this script made
var _voice := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().gui_focus_changed.connect(_on_focus)
	if not Save.settings.reader_offered and _talkback_runs():
		Save.settings.read_aloud = true
		Save.settings.reader_offered = true
		Save.write()
		greet.call_deferred()


func on() -> bool:
	return Save.settings.read_aloud


func _talkback_runs() -> bool:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):
		return false
	var context: Object = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	var service: Object = context.getSystemService("accessibility") if context else null
	return service != null and service.isTouchExplorationEnabled()


func greet() -> void:
	say(Words.of("Reading aloud. Slide a finger to hear what is there. Tap twice to use it. Flick right or left to move. You can turn this off in Settings, under Comfort."))


func say(text: String) -> void:
	if not on() or text == "":
		return
	spoke.emit(text)
	if _voice == "" and DisplayServer.get_name() != "headless":
		_voice = _find_voice()
	if _voice:
		DisplayServer.tts_speak(text, _voice, 80, 1.0, 1.1, VOICE_ID, true)


func change_voice() -> void:
	_voice = ""


## A voice of the game's language, from the right country if there is one.
func _find_voice() -> String:
	var parts := Words.tongue.split("_")
	var land: String = {"pt": "BR", "es": "MX"}.get(parts[0], parts[1] if parts.size() > 1 else "")
	var best := ""
	for v: Dictionary in DisplayServer.tts_get_voices():
		var speaks := str(v.language).replace("-", "_")
		if speaks.get_slice("_", 0) == parts[0] or (parts[0] == "fil" and speaks.begins_with("tl")):
			if land and speaks.contains(land):
				return v.id
			best = best if best else str(v.id)
	return best


## Reads a new page or sheet: its title and, when it is short, all of its words.
func enter(page: Control, title := "") -> void:
	forget()
	if not on():
		return
	var lines := PackedStringArray([title] if title else [])
	var buttons := page.find_children("*", "Button", true, false).size()
	for l: Label in page.find_children("*", "Label", true, false):
		if l.text and l.is_visible_in_tree() and not _in_button(l) and (lines.is_empty() or (title == "" and buttons < 5)):
			lines.append(l.text)
	say(Words.sentences(lines))


func forget() -> void:
	item = null
	_said = ""


func _process(dt: float) -> void:
	if not on():
		return
	if _down_for >= 0:
		_down_for += dt
		if not _reading and _down_for > HOLD and _fingers.size() == 1:
			_reading = true
			_read(_fingers.values()[0])
	if _tap_ago < INF:
		_tap_ago += dt
		if _tap_ago > TWICE:
			_tap_ago = INF
			_read(_tap_at, true)


func _input(event: InputEvent) -> void:
	if not on() or _own or not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		_finger(event.index, event.position, event.pressed and not event.canceled)
	elif event is InputEventScreenDrag:
		_move(event.index, event.position, event.relative)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_finger(-1, event.position, event.pressed)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_scroll(event.position, 80.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -80.0)
	elif event is InputEventMouseMotion:
		if _fingers.has(-1):
			_move(-1, event.position, event.relative)
		elif _fingers.is_empty():
			_hovered = true
			_read(event.position)


func _finger(id: int, at: Vector2, down: bool) -> void:
	if down:
		_fingers[id] = at
		if _fingers.size() == 1:
			_press = at
			_down_for = 0.0
			_reading = false
			_scrolled = false
		return
	if not _fingers.erase(id) or not _fingers.is_empty():
		return
	var held := _down_for
	_down_for = -1.0
	var way := at - _press
	if _reading or _scrolled:
		_reading = false
	elif way.length() < 30:
		if _hovered or _tap_ago < TWICE:
			_tap_ago = INF
			_use()
		else:
			_tap_ago = 0.0
			_tap_at = at
	elif held < FLICK and way.length() > 60:
		_step(1 if (way.x if absf(way.x) > absf(way.y) else way.y) > 0 else -1)
	_hovered = false


func _move(id: int, at: Vector2, by: Vector2) -> void:
	if not _fingers.has(id):
		return
	_fingers[id] = at
	if _fingers.size() == 2:
		_scrolled = true
		_scroll(at, by.y / 2)
	elif _reading:
		_read(at)


## The screen on top: the last sheet, else whatever page shows.
func _layer() -> Node:
	var sheets := get_tree().get_nodes_in_group("sheets")
	return sheets[-1] if not sheets.is_empty() else get_tree().root


static func _in_button(c: Node) -> bool:
	var up := c.get_parent()
	while up:
		if up is Button:
			return true
		up = up.get_parent()
	return false


func _counts(c: Control) -> bool:
	if not c.is_visible_in_tree() or c.is_queued_for_deletion() or _in_button(c):
		return false
	if c is Label:
		return c.text != ""
	if c is BoardView:
		return c.mouse_filter == Control.MOUSE_FILTER_STOP
	return c is Button or c is LineEdit or c is Badge


func _things() -> Array[Control]:
	var out: Array[Control] = []
	for c in _layer().find_children("*", "Control", true, false):
		if _counts(c):
			out.append(c)
	return out


func _shown(c: Control, at: Vector2) -> bool:
	if not c.get_global_rect().has_point(at):
		return false
	var up := c.get_parent()
	while up:
		if up is ScrollContainer and not up.get_global_rect().has_point(at):
			return false
		up = up.get_parent()
	return true


func _read(at: Vector2, again := false) -> void:
	var best: Control = null
	for c in _things():
		if _shown(c, at) and (best == null or best is BoardView or not c is BoardView):
			best = c
	var text := ""
	if best is BoardView:
		text = best.read_at(at)
	elif best:
		text = describe(best)
	elif _layer() == get_tree().root:
		for h in get_tree().get_nodes_in_group("map"):
			if h.is_visible_in_tree():
				best = h
				text = h.read_at(at)
	if best == null or (text == _said and best == item and not again):
		return
	item = best
	_said = text
	Sound.play("step")
	_own = true
	if best.focus_mode != Control.FOCUS_NONE and not best is LineEdit:
		best.grab_focus()
	_own = false
	say(text)


func _step(by: int) -> void:
	var all := _things()
	if all.is_empty():
		return
	var k := all.find(item)
	k = posmod(k + by, all.size()) if k >= 0 else (0 if by > 0 else all.size() - 1)
	item = all[k]
	var up := item.get_parent()
	while up:
		if up is ScrollContainer:
			up.ensure_control_visible(item)
		up = up.get_parent()
	_own = true
	if item.focus_mode != Control.FOCUS_NONE and not item is LineEdit:
		item.grab_focus()
	_own = false
	_said = describe(item)
	say(_said)


func _use() -> void:
	if item == null or not is_instance_valid(item) or not item.is_visible_in_tree():
		return
	if item is BoardView:
		say(item.read_act())
	elif item.is_in_group("map"):
		item.read_act()
	elif item is LineEdit:
		item.grab_focus()
		item.edit()
	elif item is Button:
		if item.disabled:
			say(Words.of("Not available now"))
			return
		var b: Button = item
		_own = true
		b.grab_focus()
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = KEY_ENTER
			e.physical_keycode = KEY_ENTER
			e.pressed = down
			get_viewport().push_input(e, true)
		_own = false
		if is_instance_valid(b) and b.is_inside_tree() and b.toggle_mode:
			_said = describe(b)
			say(_said)


func _scroll(at: Vector2, by: float) -> void:
	for s: ScrollContainer in _layer().find_children("*", "ScrollContainer", true, false):
		if s.is_visible_in_tree() and s.get_global_rect().has_point(at):
			s.scroll_vertical -= int(by)


func _on_focus(c: Control) -> void:
	if not on() or _own or c == null or not _counts(c):
		return
	item = c
	_said = describe(c)
	say(_said)


func describe(c: Control) -> String:
	if c is Label:
		return c.text
	if c is BoardView:
		return Words.fill("Pane, {wide} wide and {high} high. Slide a finger over it to hear each cell.", {"wide": c.pane.width, "high": c.pane.height})
	var words := PackedStringArray([c.accessibility_name if c.accessibility_name else c.get("text")])
	if c is LineEdit:
		words.append(c.text if c.text else Words.of("empty"))
		words.append(Words.of("text field"))
		return ", ".join(words)
	if c is Button:
		if c.toggle_mode and c.button_group:
			words.append(Words.of("chosen" if c.button_pressed else "not chosen"))
		elif c.toggle_mode:
			words.append(Words.of("On" if c.button_pressed else "Off"))
		else:
			words.append(Words.of("button"))
		if c.disabled:
			words.append(Words.of("Not available now"))
	var text := ", ".join(words)
	return Words.sentences([text, c.accessibility_description]) if c.accessibility_description else text
