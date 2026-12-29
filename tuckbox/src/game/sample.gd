class_name Sample
extends BoardView
## One thing from a puzzle, drawn as the puzzle draws it, for the buttons of the maker.

const ROOM := "room %s\n###\n#..\n###\n"

var what := ""


static func make(thing: String, coat: int) -> Sample:
	var s := Sample.new()
	s.what = thing
	s.preview = true
	s.puzzle = LevelFile.build(LevelFile.parse(_text(thing))[0])
	s.scheme = coat
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


static func _text(thing: String) -> String:
	var box := "room O\n%s..\n..p\n...\n"
	match thing:
		"block": return "level s\n" + box % "y"
		"stubborn": return "level s\n" + box % "w"
		"player": return "level s\nroom O\np\n"
		"flip": return "level s\nflip A\n" + box % "A" + ROOM % "A"
		"eyes": return "level s\n" + box % "z"
		"endless": return "level s\ninf i A\n" + box % "i" + ROOM % "A"
		"bottom": return "level s\neps B A\n" + box % "B" + ROOM % "A" + ROOM % "B"
		"room O": return "level s\nroom O\n###\nOp.\n###\n"
	if thing.begins_with("room "):
		return "level s\n" + box % thing[5] + ROOM % thing[5]
	return "level s\n" + box % "."


func _draw() -> void:
	match what:
		"wall":
			_solid_wall()
		"floor":
			draw_rect(Rect2(Vector2.ZERO, size), _floor_color(0))
			draw_rect(Rect2(Vector2.ZERO, size * 0.5), _floor_color(0).darkened(0.13))
			draw_rect(Rect2(size * 0.5, size * 0.5), _floor_color(0).darkened(0.13))
		"goal", "goal @":
			draw_rect(Rect2(Vector2.ZERO, size), _floor_color(0))
			var goal := Puzzle.Goal.new()
			goal.type = "@" if what == "goal @" else "*"
			_draw_goal(goal, Vector2.ZERO, size.x, _floor_color(0))
		_:
			for b in puzzle.boxes.size():
				if (puzzle.boxes[b].kind == Puzzle.Kind.PLAYER) == (what == "player"):
					_draw_box(b, Vector3(0, 0, 1), Vector2.ZERO, size.x, 0, false)
					return


## The marks on a lid belong on the picture, however much of the button it fills.
func _seen_from_outside(_side: float) -> bool:
	return true


func _solid_wall() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _room_color(0).darkened(0.24))
	draw_rect(Rect2(Vector2.ZERO, size * Vector2(1.0, 0.83)), _room_color(0))
