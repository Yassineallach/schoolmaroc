class_name Keys
extends RefCounted
## Which key and which controller button does what. The player can change them.

const ACTIONS: Array[Dictionary] = [
	{"id": "up", "name": "Walk up"}, {"id": "right", "name": "Walk right"}, {"id": "down", "name": "Walk down"}, {"id": "left", "name": "Walk left"},
	{"id": "undo", "name": "Undo"}, {"id": "redo", "name": "Redo"}, {"id": "restart", "name": "Start again"}, {"id": "hint", "name": "Hint"},
]
const WAYS: Array[String] = ["up", "right", "down", "left"]
## Several to an action at first. An action that is changed has the one that was chosen.
const KEYS_AT_FIRST := {
	"up": [KEY_UP, KEY_W], "right": [KEY_RIGHT, KEY_D], "down": [KEY_DOWN, KEY_S], "left": [KEY_LEFT, KEY_A],
	"undo": [KEY_Z, KEY_U], "redo": [KEY_Y], "restart": [KEY_R], "hint": [KEY_H],
}
## Walking is always the stick and the cross.
const BUTTONS_AT_FIRST := {
	"undo": [JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER], "redo": [JOY_BUTTON_RIGHT_SHOULDER],
	"restart": [JOY_BUTTON_Y], "hint": [JOY_BUTTON_X],
}
## These work the menus, so they stay what they are.
const KEPT_KEYS: Array[Key] = [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_TAB, KEY_BACK, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]
const KEPT_BUTTONS: Array[JoyButton] = [JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_GUIDE, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT]
const BUTTON_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "Left stick", JOY_BUTTON_RIGHT_STICK: "Right stick",
}


static func of(action: String, pad: bool) -> Array:
	var chosen: Dictionary = Progress.buttons if pad else Progress.keys
	return chosen.get(action, (BUTTONS_AT_FIRST if pad else KEYS_AT_FIRST).get(action, []))


## "" when it does nothing.
static func action_for(code: int, pad: bool) -> String:
	for action in ACTIONS:
		if of(action.id, pad).has(code):
			return action.id
	return ""


static func may_change(code: int, pad: bool) -> bool:
	return code > 0 and not KEPT_KEYS.has(code) if not pad else code >= 0 and not KEPT_BUTTONS.has(code)


## Give an action another key. Whatever had that key before gets the old one if it has no other.
static func change(action: String, code: int, pad: bool) -> void:
	if not may_change(code, pad):
		return
	var before := of(action, pad)
	var chosen := (Progress.buttons if pad else Progress.keys).duplicate()
	var loser := action_for(code, pad)
	if loser != "" and loser != action:
		var left := of(loser, pad).filter(func(c: int) -> bool: return c != code)
		chosen[loser] = left if not left.is_empty() else [before[0]]
	chosen[action] = [code]
	if pad:
		Progress.buttons = chosen
	else:
		Progress.keys = chosen
	Progress.save()


static func put_back() -> void:
	Progress.keys = {}
	Progress.buttons = {}
	Progress.save()


static func are_changed() -> bool:
	return not (Progress.keys.is_empty() and Progress.buttons.is_empty())


## What is printed on them, as in "B or LB".
static func words_for(action: String, pad: bool) -> String:
	return " or ".join(of(action, pad).map(_name_of.bind(pad)))


static func _name_of(code: int, pad: bool) -> String:
	if pad:
		return BUTTON_NAMES.get(code, "Button %d" % code)
	# Kept by where a key is. On another layout something else may be printed there.
	var printed := DisplayServer.keyboard_get_keycode_from_physical(code as Key) if code < KEY_SPECIAL and _knows_layout() else KEY_NONE
	return OS.get_keycode_string(printed if printed != KEY_NONE else code as Key)


## A phone cannot tell what is printed on the keys of a keyboard.
static func _knows_layout() -> bool:
	return not OS.has_feature("mobile") and DisplayServer.get_name() != "headless"


## From a save, where anything may stand.
static func read(saved: Variant, pad: bool) -> Dictionary:
	var out := {}
	if saved is Dictionary:
		for action in ACTIONS:
			var codes: Variant = saved.get(action.id)
			if codes is Array and not codes.is_empty() and codes.all(func(c: Variant) -> bool: return c is int and may_change(c, pad)):
				out[action.id] = codes
	return out


## Whether there is anything here to change them for.
static func are_in_use() -> bool:
	return not OS.has_feature("mobile") or DisplayServer.has_hardware_keyboard() or has_pad()


static func has_pad() -> bool:
	return WalkScreen.by_pad or not Input.get_connected_joypads().is_empty()
