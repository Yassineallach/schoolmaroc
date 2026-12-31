class_name BeatStrip
extends Control
## The eight beats of a rhythm round, big and close to your racer: arrow up = jump, bar = stay down.

var main
var data := {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.full(self)

func _process(_dt: float) -> void:
	var before := data.is_empty()
	var rnd = main.rnd if main else null
	data = rnd.course.strip if rnd != null and is_instance_valid(rnd) and rnd.course and main.state == "round" and not main.show.out else {}
	if not data.is_empty() or not before:
		queue_redraw()

func _draw() -> void:
	if data.is_empty() or str(data.tune).length() < 8:
		return
	var gap := 66.0
	var mid := Vector2(size.x / 2.0, size.y - 128.0)
	var w := gap * 8.0 + 26.0
	var mine: bool = data.mine
	var edge: Color = UIKit.YELLOW if mine else UIKit.SKY
	var box := UIKit.disc(Color("1c1f4a", 0.92), 10, 3, edge, 0, 0)
	draw_style_box(box, Rect2(mid - Vector2(w / 2.0, 41), Vector2(w, 82)))
	var font := UIKit.title_font
	var word: String = data.word
	var fs := 34
	var tw := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string_outline(font, mid + Vector2(-tw / 2.0, -52), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, UIKit.INK)
	draw_string(font, mid + Vector2(-tw / 2.0, -52), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, edge if data.at >= 0.0 else Color.WHITE)
	var at: float = data.at
	for i in 8:
		var c := mid + Vector2((i - 3.5) * gap, 0)
		var kind: String = str(data.tune)[i]
		var hot := at >= i and at < i + 1.0
		var r := 25.0 + (7.0 * (1.0 - (at - i)) if hot else 0.0)
		if at > i + 0.6 and mine:
			r = 19.0
		match kind:
			"L":
				draw_circle(c, r, UIKit.YELLOW)
				var a := r * 0.62
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -a), c + Vector2(a * 0.9, a * 0.1), c + Vector2(-a * 0.9, a * 0.1)]), UIKit.INK)
				draw_rect(Rect2(c + Vector2(-a * 0.3, 0), Vector2(a * 0.6, a * 0.85)), UIKit.INK)
			"H":
				draw_circle(c, r, UIKit.PINK)
				draw_rect(Rect2(c + Vector2(-r * 0.6, r * 0.05), Vector2(r * 1.2, r * 0.32)), Color.WHITE)
			"A", "B":
				# only one half kicks: get over to the other one
				var left := kind == "A"
				draw_circle(c, r, Color("2f8cff") if left else Color("ff8c33"))
				var a := (r * 0.62) * (1.0 if left else -1.0)
				draw_colored_polygon(PackedVector2Array([c + Vector2(a, 0), c + Vector2(-a * 0.1, absf(a) * 0.9), c + Vector2(-a * 0.1, -absf(a) * 0.9)]), Color.WHITE)
				draw_rect(Rect2(c + Vector2(minf(0.0, -a * 0.85), -absf(a) * 0.3), Vector2(absf(a) * 0.85, absf(a) * 0.6)), Color.WHITE)
			"D":
				draw_circle(c, r, UIKit.YELLOW if not mine else UIKit.PINK)
				draw_circle(c, r * 0.62, Color.WHITE)
				draw_circle(c, r * 0.3, UIKit.INK)
			"?":
				draw_circle(c, 21.0, Color(1, 1, 1, 0.16))
				var q := font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
				draw_string(font, c + Vector2(-q / 2.0, 9), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1, 0.7))
			_:
				draw_circle(c, 7.0, Color(1, 1, 1, 0.28))
	if at >= 0.0:
		# the marker runs along; a beat counts when it reaches the left edge of its slot
		var x := mid.x + (at - 3.5) * gap
		draw_colored_polygon(PackedVector2Array([Vector2(x - 11, mid.y - 45), Vector2(x + 11, mid.y - 45), Vector2(x, mid.y - 27)]), Color.WHITE)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 11, mid.y + 45), Vector2(x + 11, mid.y + 45), Vector2(x, mid.y + 27)]), Color.WHITE)
