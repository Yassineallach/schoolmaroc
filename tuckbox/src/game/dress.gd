class_name Dress
extends RefCounted
## The styles a level can be drawn in. All but a few in the Gallery are painted wood, unless
## the player would rather have another.

const NAMES := {"": "Painted wood", "letters": "Letters", "pencil": "Pencil", "plain": "Plain blocks"}


## A level that has a style of its own keeps it: that is what it is about.
static func style_of(level: Dictionary) -> String:
	return level.style if level.style != "" else Progress.style


static func board(style: String) -> BoardView:
	match style:
		"letters": return LettersBoard.new()
		"pencil": return PencilBoard.new()
		"plain": return PlainBoard.new()
	return BoardView.new()
