## A drawn card: tiles, Modifiers, Planets/Moons, bag backs and locked collection slots.
## The container lays the card out; everything visual (sway, lift, juice, dealing in, drag)
## is an offset applied when drawing, so animation never fights the layout.
extends Control

const K = preload("res://ui/kit.gd")

signal tapped(card)
signal dropped(card)

static var reduced_motion := false

var kind := "tile"          # tile | modifier | celestial | back | locked
var title := ""             # tile: the digit; others: the name
var glyph := ""             # big centre symbol for Modifiers and backs
var accent := K.BLUE
var tile := {}              # tile data (coating, finish, mark)
var selected := false
var dimmed := false
var draggable := false
var base_rot := 0.0
var base_off := Vector2.ZERO
var fly := Vector2.ZERO
var juice := 0.0
var juice_rot := 0.0
var drag_off := Vector2.ZERO

var _t := 0.0
var _hover := false
var _pressed := false
var _dragging := false
var _press_pos := Vector2.ZERO


func _ready() -> void:
	_t = randf() * 20.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func(): _hover = true)
	mouse_exited.connect(func(): _hover = false)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Quick scale-and-wobble pulse, used when the card scores or triggers.
func juice_up(amount := 0.22) -> void:
	juice = amount
	juice_rot = (randf() - 0.5) * 0.5
	var tw := create_tween()
	tw.tween_property(self, "juice", 0.0, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Slide in from a point on screen (the bag, when dealing).
func fly_from(global_from: Vector2, delay := 0.0) -> void:
	fly = global_from - (global_position + size / 2.0)
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_property(self, "modulate:a", 1.0, 0.05)
	tw.parallel().tween_property(self, "fly", Vector2.ZERO, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_pressed = true
			_press_pos = e.position
		elif _pressed:
			_pressed = false
			if _dragging:
				_dragging = false
				z_index = 0
				dropped.emit(self)
				drag_off = Vector2.ZERO
			elif Rect2(Vector2.ZERO, size).grow(10).has_point(e.position):
				tapped.emit(self)
		accept_event()
	elif e is InputEventMouseMotion and _pressed and draggable:
		var d: Vector2 = e.position - _press_pos
		if _dragging or abs(d.x) > 18:
			_dragging = true
			z_index = 10
			drag_off = d


## Where the card's centre is drawn, including drag (used to work out drop slots).
func visual_center() -> Vector2:
	return global_position + size / 2.0 + drag_off


func _draw() -> void:
	var motion := 0.0 if reduced_motion else 1.0
	var rot := base_rot + juice_rot * juice * 3.0 + sin(_t * 1.1) * 0.022 * motion
	var lift := Vector2(0, -26 if selected else (-6 if _hover else 0))
	var bob := Vector2(0, sin(_t * 1.6) * 2.0 * motion)
	var s := 1.0 + juice + (0.06 if _dragging else 0.0)
	draw_set_transform(size / 2.0 + base_off + fly + lift + bob + drag_off, rot, Vector2(s, s))
	var r := Rect2(-size / 2.0, size)
	var rad := int(min(size.x, size.y) * 0.09)
	# Shadow
	if kind == "chip":
		draw_circle(Vector2(4, 7), min(r.size.x, r.size.y) * 0.5, Color(0, 0, 0, 0.32))
	else:
		var sh := K.sb(Color(0, 0, 0, 0.32), rad, 0)
		draw_style_box(sh, Rect2(r.position + Vector2(5, 9 + (10 if selected else 0)), r.size))
	match kind:
		"tile": _draw_tile(r, rad)
		"modifier": _draw_modifier(r, rad)
		"celestial": _draw_celestial(r, rad)
		"back": _draw_back(r, rad)
		"chip": _draw_chip(r)
		_: _draw_locked(r, rad)
	if dimmed:
		draw_style_box(K.sb(Color(0, 0, 0, 0.45), rad, 0), r)


func _text(pos: Vector2, text: String, size: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var f := K.font()
	var w := width if width > 0 else size * 8.0
	var p := pos + Vector2(-w / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else 0.0, size * 0.35)
	draw_string(f, p, text, align, w, size, color)


func _draw_tile(r: Rect2, rad: int) -> void:
	var face := K.CARD_FACE
	var coating: String = tile.get("coating", "")
	match coating:
		"weighted": face = Color("c9c4bb")
		"charged": face = Color("e7dcf7")
		"crystal_c": face = Color("d9f3f7")
		"zero": face = Color("3b3f47")
		"iron_c": face = Color("b8c0c8")
	var body := K.sb(face, rad, 0)
	body.set_border_width_all(3)
	body.border_color = Color("d8d0bf") if coating == "" else face.darkened(0.25)
	match tile.get("finish", ""):
		"etched": body.border_color = K.BLUE
		"prismatic": body.border_color = Color.from_hsv(fmod(_t * 0.2, 1.0), 0.6, 1.0)
		"fractal": body.border_color = K.PURPLE
	if tile.get("finish", "") != "":
		body.set_border_width_all(5)
	draw_style_box(body, r)
	var v := int(title) if title.is_valid_int() else 0
	var ink := K.ODD if v % 2 == 1 else K.EVEN
	if coating == "zero":
		ink = Color("e8e8e8")
	var big := int(r.size.y * 0.5)
	_text(Vector2(0, -r.size.y * 0.02), title, big, ink, r.size.x)
	var small := int(r.size.y * 0.16)
	_text(r.position + Vector2(r.size.x * 0.17, small * 0.9), title, small, ink, small * 2.0)
	_text(r.end - Vector2(r.size.x * 0.17, small * 0.7), title, small, ink, small * 2.0)
	if tile.get("mark", "") != "":
		var col: Color = {"gold_m": K.GOLD, "echo_m": K.RED}.get(tile["mark"], K.PURPLE)
		draw_circle(Vector2(r.end.x - r.size.x * 0.2, r.position.y + r.size.y * 0.2), r.size.x * 0.09, col)


func _draw_modifier(r: Rect2, rad: int) -> void:
	var body := K.sb(K.CARD_FACE, rad, 0)
	body.set_border_width_all(6)
	body.border_color = accent
	draw_style_box(body, r)
	var inner := Rect2(r.position + Vector2(10, 10), Vector2(r.size.x - 20, r.size.y * 0.58))
	draw_style_box(K.sb(accent.lerp(Color.WHITE, 0.55), int(rad * 0.7), 0), inner)
	_text(inner.get_center() + Vector2(0, -2), glyph, int(r.size.y * (0.26 if glyph.length() <= 2 else 0.17)), K.INK, inner.size.x)
	var band := Rect2(Vector2(r.position.x + 8, r.position.y + r.size.y * 0.7), Vector2(r.size.x - 16, r.size.y * 0.22))
	draw_style_box(K.sb(accent, 6, 0), band)
	_fit_text(band.get_center(), title, int(r.size.y * 0.1), Color.WHITE, band.size.x - 6)


func _draw_celestial(r: Rect2, rad: int) -> void:
	var body := K.sb(Color("1d2747"), rad, 0)
	body.set_border_width_all(5)
	body.border_color = accent
	draw_style_box(body, r)
	for i in 7:
		var sp := Vector2(sin(i * 12.9898) * 0.42, cos(i * 78.233) * 0.3) * r.size
		draw_circle(sp + Vector2(0, -r.size.y * 0.12), 1.8, Color(1, 1, 1, 0.6 + 0.4 * sin(_t * 2.0 + i)))
	var c := Vector2(0, -r.size.y * 0.1)
	var pr := r.size.x * 0.24
	draw_circle(c, pr, accent)
	if glyph == "moon":
		draw_circle(c + Vector2(pr * 0.45, -pr * 0.25), pr * 0.85, Color("1d2747"))
	else:
		draw_arc(c, pr * 1.45, PI * 0.1, PI * 0.9, 24, accent.lightened(0.4), 3.0)
		draw_arc(c, pr * 1.45, PI * 1.1, PI * 1.9, 24, accent.lightened(0.4), 3.0)
	_fit_text(Vector2(0, r.size.y * 0.33), title, int(r.size.y * 0.1), Color.WHITE, r.size.x - 12)


func _draw_back(r: Rect2, rad: int) -> void:
	var body := K.sb(accent, rad, 0)
	body.set_border_width_all(5)
	body.border_color = accent.darkened(0.35)
	draw_style_box(body, r)
	# Diamond lattice, kept inside the card
	var step := r.size.x / 5.0
	var y := r.position.y + step * 0.6
	var row := 0
	while y < r.end.y - step * 0.4:
		var x := r.position.x + step * (0.6 if row % 2 == 0 else 1.1)
		while x < r.end.x - step * 0.4:
			var d := step * 0.28
			draw_colored_polygon(PackedVector2Array([Vector2(x, y - d), Vector2(x + d, y), Vector2(x, y + d), Vector2(x - d, y)]), accent.darkened(0.18))
			x += step
		y += step * 0.55
		row += 1
	draw_circle(Vector2.ZERO, r.size.x * 0.28, accent.darkened(0.3))
	draw_circle(Vector2.ZERO, r.size.x * 0.22, K.CARD_FACE)
	_text(Vector2(0, -2), glyph, int(r.size.x * 0.22), accent.darkened(0.3), r.size.x)


## Blind chip: a coin in the blind's colour with a notched rim and a centre glyph.
func _draw_chip(r: Rect2) -> void:
	var rr: float = min(r.size.x, r.size.y) * 0.5
	draw_circle(Vector2.ZERO, rr, accent.darkened(0.3))
	draw_circle(Vector2.ZERO, rr * 0.9, accent)
	for i in 12:
		var a := TAU * i / 12.0 + _t * 0.3 * (0.0 if reduced_motion else 1.0)
		draw_circle(Vector2(cos(a), sin(a)) * rr * 0.78, rr * 0.07, accent.lightened(0.35))
	draw_circle(Vector2.ZERO, rr * 0.58, accent.darkened(0.15))
	_fit_text(Vector2(0, -1), glyph, int(rr * 0.62), Color.WHITE, rr * 1.1)


func _draw_locked(r: Rect2, rad: int) -> void:
	var body := K.sb(Color("5b6970"), rad, 0)
	body.set_border_width_all(4)
	body.border_color = Color("48555b")
	draw_style_box(body, r)
	_text(Vector2(0, -4), "?", int(r.size.y * 0.38), Color("8d9ba1"), r.size.x)


## Shrinks the font until the text fits the width.
func _fit_text(c: Vector2, text: String, size: int, color: Color, width: float) -> void:
	var f := K.font()
	var sz := size
	while sz > 10 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > width:
		sz -= 1
	_text(c, text, sz, color, width)
