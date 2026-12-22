class_name Palette
extends RefCounted
## Every colour in the game. docs/DESIGN.md gives the reason for each one.

const PAPER := Color("eadfcb")
const PAPER_DEEP := Color("d9c9ad")
const INK := Color("3a2a20")
const INK_SOFT := Color("6b5443")
const BONE := Color("fbf4e6")

const WOOD := Color("b08e68")
const PLAYER := Color("c93a25")
const CRATE := Color("f0b22e")
const GREEN := Color("3f8236")
const NIGHT := Color("2b2447")
const STAR := Color("f6e7b8")
const ASH := Color("5a493d")
const IRON := Color("454c57")

const ROOMS := {
	"O": WOOD,
	"A": Color("3579b4"),
	"B": Color("8a5a9e"),
	"C": Color("257a72"),
	"D": Color("c4703a"),
}


static func room(room_name: String) -> Color:
	if room_name in ["v", "w"]:
		return NIGHT
	return ROOMS.get(room_name, ASH)


static func floor_of(room_name: String) -> Color:
	match room_name:
		"v", "w": return NIGHT
		"O": return Color("f3e9d6")
	return room(room_name).lerp(BONE, 0.74)


static func box(kind: Puzzle.Kind, box_name: String, room_name: String) -> Color:
	match kind:
		Puzzle.Kind.PLAYER: return PLAYER
		Puzzle.Kind.CRATE: return CRATE
		Puzzle.Kind.GREEN: return GREEN
		Puzzle.Kind.INF: return NIGHT
		Puzzle.Kind.EPS: return ASH
		Puzzle.Kind.TWIN: return room(room_name)
	return room(box_name)


## Ink or bone, whichever reads better on this colour.
static func text_on(color: Color) -> Color:
	var l := color.srgb_to_linear().get_luminance()
	var with_ink := (l + 0.05) / (INK.srgb_to_linear().get_luminance() + 0.05)
	var with_bone := (BONE.srgb_to_linear().get_luminance() + 0.05) / (l + 0.05)
	return INK if with_ink >= with_bone else BONE
