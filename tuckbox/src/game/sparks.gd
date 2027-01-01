class_name Sparks
extends Control
## Everything that flies: chips of paint, stars, rings, and words that float up. A board has one on
## top of it, and so has a notice. All pieces are made once and used again, and when nothing
## flies this costs nothing.

enum Shape { CHIP, STAR, RING }

const MOST := 140  # at once. More than this is not more joy
const DRAG := 3.2


class Piece:
	var room: int  # of a board, or -1 for a place on this control
	var at: Vector2
	var speed: Vector2
	var pull: float
	var turn: float
	var spin: float
	var side: float
	var color: Color
	var shape: Shape
	var age: float  # below zero while it waits
	var life: float


class Words:
	var text: String
	var room: int
	var at: Vector2
	var side: float
	var age := 0.0
	var life := 1.1


## Gives x, y and the size of one cell for a room, and whether it is seen in a mirror in `w`.
## Nothing for places on this control.
var where := Callable()
var ink := Palette.INK  # round the words, so that they read on any paint
var light := Palette.BONE
var off := false  # nothing flies. Words still go up
var _pieces: Array[Piece] = []
var _flying := 0  # the first so many of the pieces
var _words: Array[Words] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)


func count() -> int:
	return _flying + _words.size()


func clear() -> void:
	_flying = 0
	_words.clear()
	queue_redraw()


## Words that are still up make way.
func hush() -> void:
	_words.clear()


## Sizes and speeds are in cells, or in pixels where there is no room.
func add(room: int, at: Vector2, speed: Vector2, side: float, color: Color, life: float, shape := Shape.CHIP, wait := 0.0, pull := 0.0) -> void:
	if off or _flying >= MOST:
		return
	if _flying == _pieces.size():
		_pieces.push_back(Piece.new())
	var p := _pieces[_flying]
	_flying += 1
	p.room = room
	p.at = at
	p.speed = speed
	p.pull = pull
	p.turn = randf() * TAU if shape == Shape.CHIP else 0.0
	p.spin = randf_range(-7.0, 7.0) if shape == Shape.CHIP else 0.0
	p.side = side
	p.color = color
	p.shape = shape
	p.age = -wait
	p.life = life
	set_process(true)


## Pieces going out from a place to all sides.
func burst(room: int, at: Vector2, n: int, size_of: float, speed: float, colors: Array, shape := Shape.CHIP, wait := 0.0) -> void:
	var first := randf() * TAU
	for i in n:
		var way := Vector2.from_angle(first + TAU * i / n + randf_range(-0.2, 0.2))
		add(room, at + way * size_of * 2.0, way * speed * randf_range(0.6, 1.15), size_of * randf_range(0.6, 1.25), colors[i % colors.size()], randf_range(0.4, 0.7), shape, wait)


## A few pieces thrown one way, as from under a shoe.
func spray(room: int, at: Vector2, way: Vector2, n: int, size_of: float, speed: float, colors: Array) -> void:
	for i in n:
		var to := way.rotated(randf_range(-1.1, 1.1))
		add(room, at, to * speed * randf_range(0.5, 1.2), size_of * randf_range(0.6, 1.2), colors[i % colors.size()], randf_range(0.25, 0.45))


## An outline that grows and fades. `side` is where it starts.
func ring(room: int, at: Vector2, side: float, grow: float, color: Color, wait := 0.0) -> void:
	add(room, at, Vector2(grow, 0), side, color, 0.45, Shape.RING, wait)


func say(room: int, at: Vector2, side: float, text: String) -> void:
	var w := Words.new()
	w.room = room
	w.at = at
	w.side = side
	w.text = text
	_words.push_back(w)
	set_process(true)


## Paint chips coming down over the whole view.
func rain(n: int, colors: Array) -> void:
	for i in n:
		var side := size.y * randf_range(0.011, 0.024)
		add(-1, Vector2(randf() * size.x, -size.y * 0.04), Vector2(randf_range(-0.1, 0.1), randf_range(0.5, 0.85)) * size.y, side,
				colors[i % colors.size()], randf_range(1.5, 2.1), Shape.CHIP, randf_range(0.0, 0.9), size.y * 1.1)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var i := 0
	while i < _flying:
		var p := _pieces[i]
		p.age += delta
		if p.age >= p.life:
			_flying -= 1  # the last one takes its place, and this one waits to be used again
			_pieces[i] = _pieces[_flying]
			_pieces[_flying] = p
			continue
		if p.age > 0.0 and p.shape != Shape.RING:
			p.at += p.speed * delta
			p.speed *= exp(-DRAG * delta)
			p.speed.y += p.pull * delta
			p.turn += p.spin * delta
		i += 1
	for w in _words:
		w.age += delta
	while not _words.is_empty() and _words[0].age >= _words[0].life:
		_words.pop_front()
	if count() == 0:
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if count() == 0:
		return
	for i in _flying:
		var p := _pieces[i]
		if p.age <= 0.0:
			continue
		var spot := _spot(p.room)
		if spot.z <= 0.0:
			continue
		var left := 1.0 - p.age / p.life
		var at := _place(p.room, p.at, spot)
		if p.shape == Shape.RING:
			var out := 1.0 - left * left * left
			var wide := (p.side + p.speed.x * out) * spot.z
			draw_set_transform(Vector2.ZERO)  # the chip before it was turned
			draw_rect(Rect2(at - Vector2.ONE * wide * 0.5, Vector2.ONE * wide), Color(p.color, left * 0.85), false, maxf(1.0, spot.z * 0.05 * left))
			continue
		var side := p.side * spot.z * minf(1.0, left * 2.0)
		if side < 0.6:
			continue
		draw_set_transform(at, p.turn)
		if p.shape == Shape.STAR:  # four points: two thin diamonds, one across the other
			for turned in 2:
				var long := Vector2(side, 0) if turned else Vector2(0, side)
				var thin := Vector2(0, side * 0.24) if turned else Vector2(side * 0.24, 0)
				draw_primitive(PackedVector2Array([long, thin, -long, -thin]), PackedColorArray([p.color, p.color, p.color, p.color]), PackedVector2Array())
		else:
			draw_rect(Rect2(Vector2.ONE * side * -0.5, Vector2(side, side)), p.color)
	for w in _words:
		var spot := _spot(w.room)
		if spot.z <= 0.0:
			continue
		var t := w.age / w.life
		var up := 1.0 - pow(1.0 - t, 3.0)
		var grown := minf(1.0, w.age / 0.12)
		var font_size := 48  # one size, scaled, so that the letters are only made once
		var wide := Kit.DISPLAY.get_string_size(w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var k := clampf(w.side * spot.z, 20.0, 64.0) / font_size
		var at := _place(w.room, w.at, spot) - Vector2(0, up * maxf(0.55 * spot.z, 22.0))
		at.x = clampf(at.x, wide * k * 0.5 + 8.0, size.x - wide * k * 0.5 - 8.0)
		at.y = maxf(at.y, font_size * k + 6.0)
		var fade := 1.0 - smoothstep(0.65, 1.0, t)
		draw_set_transform(at, 0.0, Vector2.ONE * k * (1.3 - 0.3 * grown))
		draw_string_outline(Kit.DISPLAY, Vector2(-wide * 0.5, 0), w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 14, Color(ink, fade * grown))
		draw_string(Kit.DISPLAY, Vector2(-wide * 0.5, 0), w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(light, fade * grown))
	draw_set_transform(Vector2.ZERO)


func _spot(room: int) -> Vector4:
	return where.call(room) if room >= 0 and where.is_valid() else Vector4(0, 0, 1, 0)


func _place(room: int, at: Vector2, spot: Vector4) -> Vector2:
	if room >= 0 and spot.w > 0.0:
		at.x = spot.w - at.x  # the width of a room that is seen in a mirror
	return Vector2(spot.x, spot.y) + at * spot.z
