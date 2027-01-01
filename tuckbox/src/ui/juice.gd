class_name Juice
extends RefCounted
## Small answers to a touch, for buttons and panels. They only change how a thing is drawn: the place where
## a finger counts stays put, and a container that lays itself out again does not undo them.
## With "Less movement" nothing here moves, and what would have popped up only fades in.

const DOWN := 0.93
const OVER := 1.03
const BREATH := 1.7  # seconds in and out, and then a longer rest
const REST := 8.0
const BREATHS := 6  # then it has been said, and the phone can sleep


static func _tween(c: Control) -> Tween:
	_stop(c)
	c.offset_transform_enabled = true
	c.offset_transform_visual_only = true
	c.offset_transform_pivot_ratio = Vector2.ONE * 0.5
	var tween := c.create_tween()
	c.set_meta("juice", tween)
	return tween


static func _stop(c: Control) -> void:
	for kind in ["juice", "breath"]:
		var old: Tween = c.get_meta(kind) if c.has_meta(kind) else null
		if old and old.is_valid():
			old.kill()
			if kind == "juice":  # whatever was on its way in has arrived
				c.modulate.a = 1.0
				c.offset_transform_position = Vector2.ZERO


## Gives a button its feel: it sinks under the finger and springs back.
static func button(b: BaseButton) -> void:
	b.button_down.connect(func() -> void:
		Sound.play("press", -9.0)
		down(b))
	b.button_up.connect(up.bind(b))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled and not b.button_pressed and not DisplayServer.is_touchscreen_available():
			_to(b, OVER, 0.12))
	b.mouse_exited.connect(func() -> void:
		if not b.button_pressed and b.offset_transform_scale != Vector2.ONE:
			_to(b, 1.0, 0.16))
	b.focus_entered.connect(func() -> void:
		if b.has_focus(true):  # stepped to with keys or a controller
			nudge(b))


static func down(c: Control) -> void:
	_to(c, DOWN, 0.05)


static func up(c: Control) -> void:
	if Progress.calm or not c.is_inside_tree():
		return
	_tween(c).tween_property(c, "offset_transform_scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if c.has_meta("breathes"):
		breathe(c)


static func _to(c: Control, k: float, sec: float) -> void:
	if Progress.calm or not c.is_inside_tree():
		return
	_tween(c).tween_property(c, "offset_transform_scale", Vector2.ONE * k, sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## A quick swell, for "here" or "this has changed".
static func nudge(c: Control, k := 1.05) -> void:
	if Progress.calm or not c.is_inside_tree():
		return
	var tween := _tween(c)
	tween.tween_property(c, "offset_transform_scale", Vector2.ONE * k, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(c, "offset_transform_scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Comes up out of nothing, a little too far and back.
static func pop_in(c: Control, wait := 0.0, from := 0.8) -> void:
	if not c.is_inside_tree():
		return
	var tween := _tween(c)
	c.modulate.a = 0.0
	if wait > 0.0:
		tween.tween_interval(wait)
	tween.tween_property(c, "modulate:a", 1.0, 0.1)
	if Progress.calm:
		c.offset_transform_scale = Vector2.ONE
		return
	c.offset_transform_scale = Vector2.ONE * from
	tween.parallel().tween_property(c, "offset_transform_scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Comes in from a side.
static func slide_in(c: Control, from: Vector2, sec := 0.2) -> void:
	if not c.is_inside_tree():
		return
	var tween := _tween(c)
	c.modulate.a = 0.0
	c.offset_transform_scale = Vector2.ONE
	tween.tween_property(c, "modulate:a", 1.0, sec * 0.6)
	if Progress.calm:
		c.offset_transform_position = Vector2.ZERO
		return
	c.offset_transform_position = from
	tween.parallel().tween_property(c, "offset_transform_position", Vector2.ZERO, sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Shakes its head.
static func refuse(c: Control) -> void:
	if Progress.calm or not c.is_inside_tree():
		return
	var tween := _tween(c)
	c.modulate.a = 1.0
	c.offset_transform_scale = Vector2.ONE
	tween.tween_method(func(t: float) -> void: c.offset_transform_position.x = sin(t * TAU * 2.5) * 9.0 * (1.0 - t), 0.0, 1.0, 0.36)


## One slow breath, a long rest, and again: this is the way on. Most of the time nothing moves, which also
## lets the phone sleep between pictures. A touch starts it over.
static func breathe(c: Control) -> void:
	c.set_meta("breathes", true)
	if Progress.calm or not c.is_inside_tree():
		return
	var old: Tween = c.get_meta("breath") if c.has_meta("breath") else null
	if old:
		old.kill()
	c.offset_transform_enabled = true
	c.offset_transform_visual_only = true
	c.offset_transform_pivot_ratio = Vector2.ONE * 0.5
	var tween := c.create_tween().set_loops(BREATHS)
	c.set_meta("breath", tween)
	tween.tween_interval(REST)
	for k: float in [1.035, 1.0]:
		tween.tween_property(c, "offset_transform_scale", Vector2.ONE * k, BREATH * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Counts a number up. `show` gets each number on the way, and always the last one.
static func count(c: Control, to: int, show: Callable, wait := 0.0) -> void:
	if Progress.calm or to <= 1 or not c.is_inside_tree():
		show.call(to)
		return
	show.call(0)
	var said := [0]
	var sec := clampf(to * 0.035, 0.25, 0.8)
	var tween := c.create_tween()
	tween.tween_interval(maxf(wait, 0.01))
	tween.tween_method(func(at: float) -> void:
		var n := roundi(at)
		if n == said[0]:
			return
		said[0] = n
		show.call(n)
		Sound.play("tick", -14.0, 5.0 * at / to), 0.0, float(to), sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
