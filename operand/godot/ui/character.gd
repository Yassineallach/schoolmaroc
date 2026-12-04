## The mascot, x: a digit tile with eyes that appears with a flash and a trail of coloured
## squares, talks in a speech bubble with babble syllables (no words are spoken), and can
## offer one button underneath, hidden while it talks.
##
## Typical use:
##   var x := Character.new()
##   parent.add_child(x)
##   x.add_speech_bubble("Hello!", "right")
##   x.add_button("Got it", K.BLUE, func(): ...)
##   x.say_stuff(6)
extends Control

const K = preload("res://ui/kit.gd")
const Token = preload("res://ui/token_view.gd")

signal done_talking

const VOICES := 11
const BLIP_GAP := 0.13          # seconds between syllables
const BUBBLE_W := 420.0         # widest a speech bubble gets
const GAP := 12.0               # between the tile and its bubble or button

var token: Token
var bubble: PanelContainer = null
var bubble_text: Label = null
var button: Button = null
var particles: CPUParticles2D
var talking := false
var bubble_align := "top"

var _blips_left := 0
var _blips_total := 0
var _blip_t := 0.0
var _last_voice := -1


func _init(tile_size := Vector2(96, 96)) -> void:
	custom_minimum_size = tile_size * 1.1
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	particles = _make_particles()
	add_child(particles)
	token = Token.new()
	token.kind = "cell"
	token.title = "x"
	token.tile = {"face": true}
	token.float_motion = true
	token.size = tile_size
	token.position = (custom_minimum_size - tile_size) / 2.0
	token.tapped.connect(func(_t): token.juice_up(0.18))
	add_child(token)


func _ready() -> void:
	resized.connect(_place_children)
	_materialize()


## Squares in the three key colours drift up from behind the tile and fade.
func _make_particles() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 60
	p.lifetime = 2.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = custom_minimum_size * 0.4
	p.position = custom_minimum_size / 2.0
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 12.0
	p.initial_velocity_max = 40.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 8.0
	var pick := Gradient.new()
	pick.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	pick.offsets = PackedFloat32Array([0.0, 0.34, 0.67])
	pick.colors = PackedColorArray([K.RED, K.BLUE, K.ORANGE])
	p.color_initial_ramp = pick
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	p.color_ramp = fade
	p.show_behind_parent = false
	return p


## The tile grows in from nothing while flashing blue, white and red, then settles.
func _materialize() -> void:
	token.juice = -0.9
	token.modulate = K.BLUE
	var tw := create_tween()
	tw.tween_property(token, "juice", 0.0, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var tc := create_tween()
	tc.tween_property(token, "modulate", Color.WHITE, 0.12)
	tc.tween_property(token, "modulate", K.RED.lightened(0.3), 0.12)
	tc.tween_property(token, "modulate", Color.WHITE, 0.2)
	# The tile also burns into being from the middle outward (the dissolve run backwards).
	var m := ShaderMaterial.new()
	m.shader = preload("res://ui/fx/dissolve.gdshader")
	m.set_shader_parameter("size", token.size)
	m.set_shader_parameter("origin", token.size / 2.0)
	m.set_shader_parameter("rim", Color(0.75, 0.9, 1.0))
	m.set_shader_parameter("scorch", K.BLUE)
	m.set_shader_parameter("progress", 1.0)
	token.material = m
	var td := create_tween()
	td.tween_method(func(v: float): m.set_shader_parameter("progress", v), 1.0, 0.0, 0.55)
	td.tween_callback(func(): token.material = null)
	if is_inside_tree() and get_node_or_null("/root/Sound"):
		get_node("/root/Sound").play("select", 1.2, 0.5)


# ── Button ────────────────────────────────────────────────────────────────────

## One button under the tile (replaces any earlier one). Hidden while x is talking.
func add_button(text: String, colour: Color, on_press: Callable, width := 220.0) -> Button:
	remove_button()
	button = K.button(text, colour, 26, Vector2(width, 58))
	button.size = button.get_combined_minimum_size()
	button.pressed.connect(on_press)
	button.visible = not talking
	add_child(button)
	_place_children()
	return button


func remove_button() -> void:
	if button:
		button.queue_free()
		button = null


# ── Speech ────────────────────────────────────────────────────────────────────

## A speech bubble beside the tile: align is "top", "bottom", "left" or "right". It stays
## hidden until say_stuff() starts, then the text appears as the syllables play.
func add_speech_bubble(text: String, align := "top", max_w := BUBBLE_W) -> void:
	remove_speech_bubble()
	bubble_align = align
	bubble = PanelContainer.new()
	var st := K.sb(K.CARD_FACE, 14, 14)
	st.border_width_bottom = 5
	st.border_color = Color("b9ad95")
	bubble.add_theme_stylebox_override("panel", st)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_text = K.label(text, 24, K.INK)
	bubble_text.remove_theme_color_override("font_shadow_color")
	bubble_text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	bubble_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	# Narrow text needs no wide bubble.
	var one_line := K.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	bubble_text.custom_minimum_size = Vector2(minf(one_line + 4.0, max_w - 28.0), 0)
	bubble.add_child(bubble_text)
	var tail := Polygon2D.new()
	tail.color = K.CARD_FACE
	bubble.add_child(tail)
	bubble.set_meta("tail", tail)
	bubble.visible = false
	bubble.resized.connect(_place_children)
	add_child(bubble)
	bubble.size = bubble.get_combined_minimum_size()
	_place_children()


func remove_speech_bubble() -> void:
	if bubble:
		bubble.queue_free()
		bubble = null
		bubble_text = null


## Changes what the bubble says, keeping its place.
func set_speech(text: String) -> void:
	if bubble == null:
		add_speech_bubble(text, bubble_align)
		return
	bubble_text.text = text
	var one_line := K.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	bubble_text.custom_minimum_size.x = minf(one_line + 4.0, BUBBLE_W - 28.0)
	bubble.reset_size()
	bubble.size = bubble.get_combined_minimum_size()
	_place_children()


## Talks for n syllables: the bubble pops up after a beat, each syllable is a random voice
## (never the same twice running) at a slightly random pitch with a small bounce of the tile,
## and the text is revealed along with them. The button comes back when x finishes.
func say_stuff(n: int) -> void:
	talking = true
	_blips_total = maxi(n, 1)
	_blips_left = _blips_total
	_blip_t = -0.1
	if button:
		button.visible = false
	if bubble_text:
		bubble_text.visible_ratio = 0.0
	set_process(true)


## Ends the speech at once, showing the whole text (a tap on the bubble or a test).
func finish_talking() -> void:
	if not talking:
		return
	_blips_left = 0
	_stop_talking()


func _process(dt: float) -> void:
	if not talking:
		set_process(false)
		return
	_blip_t += dt
	if _blip_t < 0.0:
		return
	if bubble and not bubble.visible:
		bubble.visible = true
		_place_children()
		bubble.pivot_offset = bubble.size / 2.0
		bubble.scale = Vector2(0.6, 0.6)
		bubble.create_tween().tween_property(bubble, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_blip_t = BLIP_GAP
	if _blip_t < BLIP_GAP:
		return
	_blip_t -= BLIP_GAP
	if _blips_left <= 0:
		_stop_talking()
		return
	_blip()
	_blips_left -= 1
	if bubble_text:
		bubble_text.visible_ratio = 1.0 - float(_blips_left) / float(_blips_total)


func _blip() -> void:
	var v := randi_range(1, VOICES)
	while v == _last_voice:
		v = randi_range(1, VOICES)
	_last_voice = v
	var snd := get_node_or_null("/root/Sound")
	if snd:
		snd.play("voice%d" % v, randf_range(1.0, 1.2), 0.5)
	token.juice_up(0.08)


func _stop_talking() -> void:
	talking = false
	set_process(false)
	if bubble:
		bubble.visible = true
		bubble.scale = Vector2.ONE
	if bubble_text:
		bubble_text.visible_ratio = 1.0
	if button:
		button.visible = true
		button.modulate.a = 0.0
		button.create_tween().tween_property(button, "modulate:a", 1.0, 0.15)
	done_talking.emit()


# ── Placement ─────────────────────────────────────────────────────────────────

## Bubble beside the tile on the chosen side with a tail pointing at it; button centred below.
func _place_children() -> void:
	var me := custom_minimum_size
	if button:
		button.position = Vector2((me.x - button.size.x) / 2.0, me.y + GAP)
	if bubble == null:
		return
	var b := bubble.size
	var tail: Polygon2D = bubble.get_meta("tail")
	var t := 14.0
	match bubble_align:
		"right":
			bubble.position = Vector2(me.x + GAP + t, (me.y - b.y) / 2.0)
			tail.polygon = PackedVector2Array([Vector2(1, b.y / 2 - t), Vector2(-t, b.y / 2), Vector2(1, b.y / 2 + t)])
		"left":
			bubble.position = Vector2(-GAP - t - b.x, (me.y - b.y) / 2.0)
			tail.polygon = PackedVector2Array([Vector2(b.x - 1, b.y / 2 - t), Vector2(b.x + t, b.y / 2), Vector2(b.x - 1, b.y / 2 + t)])
		"bottom":
			bubble.position = Vector2((me.x - b.x) / 2.0, me.y + GAP + t)
			tail.polygon = PackedVector2Array([Vector2(b.x / 2 - t, 1), Vector2(b.x / 2, -t), Vector2(b.x / 2 + t, 1)])
		_:
			bubble.position = Vector2((me.x - b.x) / 2.0, -GAP - t - b.y)
			tail.polygon = PackedVector2Array([Vector2(b.x / 2 - t, b.y - 1), Vector2(b.x / 2, b.y + t), Vector2(b.x / 2 + t, b.y - 1)])


## Everything the character draws, in global coordinates (for placing it on screen).
func full_rect() -> Rect2:
	var r := get_global_rect()
	for c in [bubble, button]:
		if c:
			r = r.merge(Rect2(global_position + c.position, c.size))
	return r
