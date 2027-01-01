class_name Motion
## Every duration and curve in the game, so that all of it keeps one rhythm.
##
## With "Reduce motion" nothing travels, grows or shakes: what is left is a short fade, or
## the end state at once. No effect holds up a touch.

const FADE := 0.15
const _LIN := Tween.TRANS_LINEAR
const _CUB := Tween.TRANS_CUBIC
const _SIN := Tween.TRANS_SINE
const _BACK := Tween.TRANS_BACK  # goes a little past its end and comes back
const _IN := Tween.EASE_IN
const _OUT := Tween.EASE_OUT
const _BOTH := Tween.EASE_IN_OUT

## name: [seconds, curve, ease, seconds with Reduce motion]
const TABLE := {
	# On the pane
	"pour": [0.16, _CUB, _OUT, 0.0],  # glass runs over a cell, or shrinks away
	"settle": [0.30, _CUB, _OUT, 0.0],  # new glass is bright for a moment
	"cool": [0.70, _SIN, _BOTH, 0.0],  # new lead is hot
	"gleam": [0.55, _SIN, _BOTH, 0.0],  # light crosses a piece that fits
	"count": [0.26, _LIN, _OUT, 0.0],  # the bubble answers another cell
	"fits": [0.30, _SIN, _BOTH, 0.0],  # a piece that obeys its rules clears up
	"lead": [0.08, _CUB, _OUT, 0.0],  # lead grows or shrinks along its line
	"join": [0.08, _CUB, _OUT, 0.0],  # dashes draw back to small ticks
	"refuse": [0.35, _SIN, _OUT, 0.35],  # fixed lead glints when it is touched
	"whole": [0.20, _CUB, _OUT, 0.0],
	# A pane is laid on the bench
	"land": [0.36, _BACK, _OUT, 0.0],
	"clue": [0.26, _BACK, _OUT, 0.0],
	"columns": [0.30, _CUB, _OUT, 0.0],
	# Marks
	"pen": [0.25, _CUB, _OUT, FADE],
	"rub_out": [0.12, _CUB, _IN, 0.12],
	"tick": [0.22, _CUB, _OUT, FADE],
	# Solving
	"glow_up": [0.15, _CUB, _OUT, 0.15],  # only with Reduce motion, else the seams flare at once
	"flash": [0.40, _CUB, _OUT, 0.0],  # the glass, together with the seams
	"glow_down": [1.50, Tween.TRANS_EXPO, _OUT, 1.0],
	"solder": [0.80, _LIN, _OUT, 0.0],  # from the last touch to the farthest seam
	"shimmer": [0.45, _SIN, _BOTH, 0.0],
	"bench_light": [0.25, _SIN, _OUT, FADE],
	"heave": [0.70, _LIN, _OUT, 0.0],  # the whole pane gives a start
	"rise": [0.34, _BACK, _OUT, FADE],  # the way on, once a pane is solved
	"stamp": [0.20, Tween.TRANS_QUAD, _IN, FADE],  # the seal comes down
	"stamped": [0.40, _LIN, _OUT, 0.0],  # and the wax gives
	"set_in": [0.26, _CUB, _IN, 0.0],  # one more glass in the strip
	"shine": [0.45, _SIN, _OUT, 0.0],  # and it is bright for a moment
	"parade": [0.95, _LIN, _OUT, 0.0],  # light runs along a strip that has reached its mark
	"knock": [0.26, _LIN, _OUT, 0.0],  # the pane gives a little under a blow
	# A piece that fits
	"seam": [0.62, _CUB, _OUT, 0.0],  # the lead round it lights up
	"streak": [0.95, _LIN, _OUT, 0.0],  # how many have fitted in a row
	# Buttons and panels
	"press": [0.06, _CUB, _OUT, 0.0],
	"release": [0.38, _LIN, _OUT, 0.0],  # springs back, see spring()
	"hover": [0.14, _CUB, _OUT, 0.0],
	"no": [0.34, _LIN, _OUT, 0.0],  # a button that is off, or a wrong answer, shakes its head
	"breath": [1.7, _LIN, _OUT, 0.0],  # the button that leads on, when nobody has touched it for a while
	"nod": [0.40, _LIN, _OUT, 0.0],  # the icon of a button that was used
	"tool": [0.22, _BACK, _OUT, 0.0],
	"knob": [0.16, _CUB, _OUT, 0.0],
	"shelf": [0.12, _CUB, _OUT, 0.12],
	"unroll": [0.25, _CUB, _OUT, FADE],
	"scrolls": [0.42, _CUB, _OUT, FADE],  # the rules of a pane unroll one after another
	"roll_up": [0.16, _CUB, _IN, FADE],
	# Between screens
	"dive": [0.45, _CUB, _BOTH, 0.0],
	"page": [0.20, _CUB, _OUT, FADE],  # over the last part of the dive
	"card": [0.28, _CUB, _OUT, 0.0],  # the parts of a page, one after another
	"title": [1.30, _SIN, _BOTH, 0.0],  # solder runs through the letters
	# On the islands
	"beam": [0.40, _CUB, _BOTH, 0.0],
	"ring": [0.55, _CUB, _OUT, 0.0],  # where a finger sent the hero
	"sign": [0.24, _BACK, _OUT, 0.0],
	"told": [0.30, _BACK, _OUT, FADE],  # news slides in
	"heard": [0.18, _CUB, _IN, FADE],  # and out
	"bump": [0.45, _LIN, _OUT, 0.0],  # a count that goes up
	"collect": [0.62, _LIN, _OUT, 0.0],  # lights fly from the window to the count
	"hop": [0.62, _LIN, _OUT, 0.0],
	"flight": [0.80, _CUB, _BOTH, 0.0],
	"window": [2.50, _CUB, _OUT, 0.0],
	"mist": [1.80, _SIN, _BOTH, 0.0],
	"weather": [2.50, _SIN, _BOTH, 0.0],  # the sky of another chapter
	"watch": [0.50, _SIN, _BOTH, 0.0],
	"visit": [0.90, _SIN, _BOTH, 0.0],  # each window of the finale
	# The ending
	"film": [1.80, _SIN, _BOTH, 0.0],
	"sail": [14.0, _SIN, _OUT, 0.0],
	"ashore": [9.0, _LIN, _OUT, 0.0],  # the passengers and their names
}
const TOOL := 1.3  # size of the icon of the tool in hand
const WAVE_GAP := 0.05  # between one piece and the next in the shimmer
const WAVE_ALL := 0.75  # and between the first and the last at most
const FLIGHT_GAP := 0.25
const FLOOD_GAP := 0.05  # between a cell and the next as colour runs through a piece
const FLOOD_ALL := 0.26  # at most, for a whole piece
const MARK_GAP := 0.4  # between one correction and the next
const MARK_ALL := 1.6
const CLUE_GAP := 0.022  # between the clues of a pane that is laid out
const CLUE_ALL := 0.24
const CARD_GAP := 0.035
const CARD_ALL := 0.21


static func still() -> bool:
	return Save.settings.reduced_motion


static func secs(id: String) -> float:
	return TABLE[id][3 if still() else 0]


## How far an effect is after some seconds, from 0 to 1 along its curve.
static func at(id: String, seconds: float) -> float:
	var whole := secs(id)
	if whole <= 0 or seconds >= whole:
		return 1.0
	return Tween.interpolate_value(0.0, 1.0, maxf(0.0, seconds), whole, TABLE[id][1], TABLE[id][2])


## Calls "step" with 0 to 1 along the curve. Null when the effect is over at once.
static func play(on: Node, id: String, step: Callable) -> Tween:
	if secs(id) <= 0 or not on.is_inside_tree():
		step.call(1.0)
		return null
	step.call(0.0)
	var t := on.create_tween()
	add(t, id, step)
	return t


static func add(t: Tween, id: String, step: Callable) -> MethodTweener:
	return t.tween_method(step, 0.0, 1.0, secs(id)).set_trans(TABLE[id][1]).set_ease(TABLE[id][2])


## Swings to both sides and comes to rest: 0 at both ends of k, about 0.6 at its highest.
static func swing(k: float) -> float:
	return sin(k * PI * 3.0) * pow(1.0 - k, 2)


## Lets go of something pressed: from 1 past 0 to the other side, and to rest at 0.
static func spring(k: float) -> float:
	return cos(k * PI * 2.5) * pow(1.0 - k, 2)


## Seconds an effect waits behind the first of its kind.
static func late(place: int, gap: float, most: float) -> float:
	return 0.0 if still() else minf(place * gap, most)


## Shows the parts of a page one after another. They can be used from the first frame.
static func deal(on: Node, parts: Array) -> void:
	if still() or not on.is_inside_tree():
		return
	var shown: Array[Control] = []
	for p: Variant in parts:
		if p is Control and p.visible:
			p.offset_transform_enabled = true
			p.offset_transform_visual_only = true
			shown.append(p)
	if shown.is_empty():
		return
	var whole := secs("card")
	var end := whole + late(shown.size() - 1, CARD_GAP, CARD_ALL)
	var step := func(now: float) -> void:
		for n in shown.size():
			if is_instance_valid(shown[n]):
				var k := at("card", now - late(n, CARD_GAP, CARD_ALL))
				shown[n].modulate.a = k
				shown[n].offset_transform_position.y = 26.0 * (1.0 - k)
	step.call(0.0)
	on.create_tween().tween_method(step, 0.0, end, end)


## Makes a control jump once, from its middle or from another point.
static func bump(c: Control, by := 0.16, pivot := Vector2(0.5, 0.5)) -> void:
	c.offset_transform_enabled = true
	c.offset_transform_visual_only = true
	c.offset_transform_pivot_ratio = pivot
	play(c, "bump", func(k: float) -> void: c.offset_transform_scale = Vector2.ONE * (1.0 + by * 1.6 * swing(k)))


## Gives a button its feel, which goes when the button does.
static func answer(b: BaseButton) -> void:
	b.set_meta("feel", Feel.new(b))


## Shakes the head of a button that could not do what was asked.
static func refuse(b: BaseButton) -> void:
	(b.get_meta("feel") as Feel).refuse()


## Marks the button that leads on. It breathes while nobody touches anything.
static func breathe(b: BaseButton) -> void:
	(b.get_meta("feel") as Feel).breathe()
