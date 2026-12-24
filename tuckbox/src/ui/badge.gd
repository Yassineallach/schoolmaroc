class_name Badge
extends Control
## A little toy for each achievement. Until it is earned there is only the empty frame that
## marks a place to fill in the puzzles too.

var _art := ""
var _color := Palette.WOOD


static func make(a: Dictionary, earned: bool, side: float) -> Badge:
	var badge := Badge.new()
	badge.custom_minimum_size = Vector2(side, side)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge._color = Achievements.color(a)
	badge._art = a.art if earned else ""
	return badge


func _draw() -> void:
	var u := size.x / 10.0
	if _art == "":
		_frame(Rect2(u * 1.2, u * 1.2, u * 7.6, u * 7.6), Palette.INK_SOFT)
		return
	# Each piece is a letter, a place and a size, on a square of ten by ten.
	for piece in _art.split(" "):
		var word := piece.split(":")
		var at := Vector2(float(word[1]), float(word[2])) * u
		var s := float(word[3]) * u
		var rect := Rect2(at, Vector2(s, s))
		match word[0]:
			"o":  # an open box
				_block(rect, _color)
				_style(rect.grow(-s * 0.17), Palette.deep(_color), s * 0.06)
			"b": _block(rect, _color)
			"n":  # the night
				_style(rect, Palette.NIGHT, s * 0.12)
				for star: Vector2 in [Vector2(0.75, 0.2), Vector2(0.18, 0.72), Vector2(0.6, 0.86), Vector2(0.44, 0.14)]:
					draw_circle(rect.position + star * s, u * 0.22, Palette.STAR, true, -1.0, true)
			"c":  # a crate
				_block(rect, Color("f5cd43"))
				draw_line(rect.position + Vector2(s * 0.12, s * 0.46), rect.position + Vector2(s * 0.88, s * 0.46), Color("f5cd43").darkened(0.3), maxf(1.0, s * 0.07))
			"f": _face(rect, Palette.PLAYER, false)
			"e": _face(rect, _color, true)
			"w": _face(rect, _color.lightened(0.12), false)
			"g": _frame(rect, Palette.INK_SOFT)
			"l": draw_line(at, at + Vector2(s, 0), Palette.INK_SOFT, u * 0.55)
			"v": draw_line(at, at + Vector2(0, s), Palette.INK_SOFT, u * 0.55)
			"i":  # round a loop for ever
				var loop := PackedVector2Array()
				for i in 41:
					var a := TAU * i / 40.0
					loop.push_back(at + Vector2(sin(a), sin(a) * cos(a) * 1.1) * s)
				draw_polyline(loop, Palette.STAR, u * 0.75, true)
			"r": draw_colored_polygon(PackedVector2Array([at, at + Vector2(s * 0.5, s * 0.46), at + Vector2(-s * 0.5, s * 0.46)]), Palette.PLAYER)
			"a":  # a nut in its cap
				draw_circle(at, s, Palette.WOOD, true, -1.0, true)
				draw_colored_polygon(PackedVector2Array([at + Vector2(-0.6, 0.72) * s, at + Vector2(0.6, 0.72) * s, at + Vector2(0, 1.3) * s]), Palette.WOOD)
				_style(Rect2(at + Vector2(-1.15, -1.05) * s, Vector2(2.3, 0.95) * s), Palette.INK_SOFT, s * 0.4)
				draw_line(at + Vector2(0, -1.0) * s, at + Vector2(0.15, -1.4) * s, Palette.INK_SOFT, s * 0.24)


func _block(rect: Rect2, color: Color) -> void:
	_style(rect, color.darkened(0.26), rect.size.x * 0.12)
	_style(Rect2(rect.position, rect.size - Vector2(0, rect.size.y * 0.09)), color, rect.size.x * 0.12)


func _face(rect: Rect2, color: Color, empty: bool) -> void:
	_block(rect, color)
	var s := rect.size.x
	for x: float in [0.3, 0.7]:
		var eye := rect.position + Vector2(x, 0.42) * s
		draw_circle(eye, s * 0.13, Palette.BONE, true, -1.0, true)
		if not empty:
			draw_circle(eye, s * 0.065, Palette.INK, true, -1.0, true)


func _frame(rect: Rect2, color: Color) -> void:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = color
	s.set_border_width_all(maxi(2, int(rect.size.x * 0.09)))
	s.set_corner_radius_all(int(rect.size.x * 0.16))
	draw_style_box(s, rect)


func _style(rect: Rect2, color: Color, radius: float) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(int(radius))
	draw_style_box(s, rect)
