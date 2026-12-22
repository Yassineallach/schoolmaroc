class_name Palette
extends RefCounted
## Every colour in the game. docs/DESIGN.md gives the reason for each one.

const PAPER := Color("eadfcb")
const PAPER_DEEP := Color("d9c9ad")
const INK := Color("3a2a20")
const INK_SOFT := Color("6b5443")
const BONE := Color("fbf4e6")

const WOOD := Color("9a6b45")
const PLAYER := Color("c93a25")
const GREEN := Color("3f8236")
const NIGHT := Color("1b1433")
const STAR := Color("f6e7b8")
const ASH := Color("847b91")
const IRON := Color("c2c9d3")

## A coat of paint for a level: walls outside, rooms A to D, crate, player. Any two in a row
## differ enough to tell apart, and all of them stand out on every floor (tests check both).
const SCHEMES := [
	["ee9144", "428cdb", "4eb05e", "8e71d6", "28a6a0", "b2d546", "d23c8d"],
	["428cdb", "ee9144", "b59ce3", "4eb05e", "73d4ac", "f5cd43", "e24134"],
	["8f9fbb", "ee9144", "28a6a0", "8e71d6", "b2d546", "f5cd43", "d23c8d"],
	["4eb05e", "68bde4", "8e71d6", "ee9144", "e98095", "f5cd43", "d23c8d"],
	["8e71d6", "28a6a0", "ee9144", "b2d546", "68bde4", "f5cd43", "e24134"],
	["28a6a0", "f0ad7f", "8e71d6", "b2d546", "428cdb", "f5cd43", "e24134"],
	["f0ad7f", "428cdb", "28a6a0", "8e71d6", "4eb05e", "b2d546", "d23c8d"],
	["b2d546", "428cdb", "8e71d6", "ee9144", "28a6a0", "68bde4", "d23c8d"],
	["e98095", "28a6a0", "428cdb", "b2d546", "ee9144", "f5cd43", "a357d3"],
	["a28da7", "b2d546", "428cdb", "ee9144", "28a6a0", "f5cd43", "e24134"],
	["68bde4", "8e71d6", "ee9144", "4eb05e", "e98095", "f5cd43", "d23c8d"],
	["b59ce3", "4eb05e", "428cdb", "f0ad7f", "28a6a0", "f5cd43", "e24134"],
]
const PARTS := ["O", "A", "B", "C", "D", "crate", "player"]

static var _deep := {}


## The paint of one part: a room by its name, "crate" or "player".
static func paint(scheme: int, part: String) -> Color:
	if part in ["v", "w"]:
		return NIGHT
	var i := PARTS.find(part)
	return Color(SCHEMES[scheme][i] as String) if i >= 0 else ASH


## The same colour in shadow: what a floor looks like down inside its walls.
static func deep(color: Color, light := 0.19) -> Color:
	var key := color.to_rgba32() * 100 + int(light * 100.0)
	if not _deep.has(key):
		_deep[key] = Color.from_ok_hsl(color.ok_hsl_h, color.ok_hsl_s * 0.72, light)
	return _deep[key]


## Ink or bone, whichever reads better on this colour.
static func text_on(color: Color) -> Color:
	var l := color.srgb_to_linear().get_luminance()
	var with_ink := (l + 0.05) / (INK.srgb_to_linear().get_luminance() + 0.05)
	var with_bone := (BONE.srgb_to_linear().get_luminance() + 0.05) / (l + 0.05)
	return INK if with_ink >= with_bone else BONE
