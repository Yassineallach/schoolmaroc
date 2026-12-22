class_name Motion
## Every duration and curve in the game, so that all of it keeps one rhythm.
##
## With "Reduce motion" nothing travels, grows or shakes: what is left is a short fade, or
## the end state at once. No effect holds up a touch.

const FADE := 0.15
const _LIN := Tween.TRANS_LINEAR
const _CUB := Tween.TRANS_CUBIC
const _SIN := Tween.TRANS_SINE
const _IN := Tween.EASE_IN
const _OUT := Tween.EASE_OUT
const _BOTH := Tween.EASE_IN_OUT

## name: [seconds, curve, ease, seconds with Reduce motion]
const TABLE := {
	# On the pane
	"settle": [0.12, _CUB, _OUT, 0.0],  # new glass is bright for a moment
	"ghost": [0.10, _LIN, _OUT, 0.0],  # glass that is taken away
	"fits": [0.30, _SIN, _BOTH, 0.0],  # a piece that obeys its rules clears up
	"lead": [0.08, _CUB, _OUT, 0.0],  # lead grows or shrinks along its line
	"join": [0.08, _CUB, _OUT, 0.0],  # dashes draw back to small ticks
	"refuse": [0.35, _SIN, _OUT, 0.35],  # fixed lead glints when it is touched
	"whole": [0.20, _CUB, _OUT, 0.0],
	# Marks
	"pen": [0.25, _CUB, _OUT, FADE],
	"rub_out": [0.12, _CUB, _IN, 0.12],
	"tick": [0.15, _CUB, _OUT, FADE],
	# Solving
	"glow_up": [0.15, _CUB, _OUT, 0.15],
	"glow_down": [1.50, Tween.TRANS_EXPO, _OUT, 1.0],
	"solder": [0.80, _LIN, _OUT, 0.0],  # from the last touch to the farthest seam
	"shimmer": [0.45, _SIN, _BOTH, 0.0],
	"bench_light": [0.60, _SIN, _OUT, FADE],
	"rise": [0.15, _CUB, _OUT, FADE],  # the way on, once a pane is solved
	# Buttons and panels
	"press": [0.06, _CUB, _OUT, 0.0],
	"release": [0.12, _CUB, _OUT, 0.0],
	"tool": [0.12, _CUB, _OUT, 0.0],
	"shelf": [0.12, _CUB, _OUT, 0.12],
	"unroll": [0.25, _CUB, _OUT, FADE],
	"roll_up": [0.16, _CUB, _IN, FADE],
	# Between screens
	"dive": [0.45, _CUB, _BOTH, 0.0],
	"page": [0.15, _CUB, _OUT, FADE],  # over the last part of the dive
	# On the islands
	"beam": [0.40, _CUB, _BOTH, 0.0],
	"flight": [0.80, _CUB, _BOTH, 0.0],
	"window": [2.50, _CUB, _OUT, 0.0],
	"mist": [1.80, _SIN, _BOTH, 0.0],
	"weather": [2.50, _SIN, _BOTH, 0.0],  # the sky of another chapter
	"watch": [0.50, _SIN, _BOTH, 0.0],
	"visit": [0.90, _SIN, _BOTH, 0.0],  # each window of the finale
}
const PRESSED := 0.96  # size of a button under a finger
const TOOL := 1.3  # size of the icon of the tool in hand
const WAVE_GAP := 0.05  # between one piece and the next in the shimmer
const WAVE_ALL := 0.75  # and between the first and the last at most
const FLIGHT_GAP := 0.25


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


## A button gives way under the finger. Only its picture shrinks, not the area to touch.
static func answer(b: BaseButton) -> void:
	b.offset_transform_enabled = true
	b.offset_transform_visual_only = true
	b.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	var to := func(size: float, id: String) -> void:
		if b.is_inside_tree() and secs(id) > 0:
			var from := b.offset_transform_scale.x
			play(b, id, func(k: float) -> void: b.offset_transform_scale = Vector2.ONE * lerpf(from, size, k))
	b.button_down.connect(to.bind(PRESSED, "press"))
	b.button_up.connect(to.bind(1.0, "release"))
