class_name Dress
extends RefCounted
## The styles a level can be drawn in. All but a few in the Gallery are painted wood.

const STYLES := ["", "letters", "pencil", "plain"]


static func board(style: String) -> BoardView:
	match style:
		"letters": return LettersBoard.new()
		"pencil": return PencilBoard.new()
		"plain": return PlainBoard.new()
	return BoardView.new()
