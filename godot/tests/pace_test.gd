extends Node3D
## How a race plays: its length, and how long the first, the middle and the last racer to go through need, how often everybody
## falls and gets hit. The bounds are those of a party-game race that is meant to be a challenge.
## godot --headless --fixed-fps 60 --path . res://tests/pace_test.tscn -- <course> [seconds]

var rnd: Round
var t := 0.0
var limit := 170.0
var cid := "whirly"
var times: Array[float] = []

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		cid = args[0]
	if args.size() > 1:
		limit = float(args[1])
	seed(11)
	add_child(Fx.new())
	var list := []
	var names := G.random_names(32)
	for i in 32:
		var c := Contestant.new()
		c.setup(i, names[i], G.random_look(), i == 0)
		c.persona = G.make_persona("normal")
		list.append(c)
	rnd = Round.new()
	rnd.setup(cid, list, 32, false, null, true)
	rnd.target = 32
	add_child(rnd)
	rnd.build()
	rnd.start_countdown()
	rnd.countdown = 0.05

func _physics_process(dt: float) -> void:
	t += dt
	while times.size() < rnd.qualified.size():
		times.append(t)
	if times.size() < 20 and t < limit and rnd.phase != "over":
		return
	var falls := 0
	var knocks := 0
	for c in rnd.contestants:
		falls += c.stats.falls
		knocks += c.stats.knocks
	var at := func(n: int) -> float: return times[n - 1] if times.size() >= n else INF
	print("PACE %-13s length %4.0f m  first %5.1f s  10th %5.1f s  20th %5.1f s  falls %.1f  hits %.1f each" % [cid, absf(rnd.course.finish_z), at.call(1), at.call(10), at.call(20), falls / 32.0, knocks / 32.0])
	set_physics_process(false)
	get_tree().quit()
