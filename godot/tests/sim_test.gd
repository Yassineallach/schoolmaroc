extends Node3D
## Headless simulation: 32 bots run a course; prints finish/elimination stats.
## Usage: godot --headless --fixed-fps 60 res://tests/sim_test.tscn -- <course> [seconds] [racers] [places]

var rnd: Round
var t := 0.0
var limit := 160.0
var cid := "whirly"
var last_print := 0.0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		cid = args[0]
	if args.size() > 1:
		limit = float(args[1])
	var count := 32
	if args.size() > 2:
		count = int(args[2])
	if OS.has_environment("WOB_TRACE"):
		var a := OS.get_environment("WOB_TRACE").split(",")
		BotBrain.trace = Vector2(float(a[0]), float(a[1]))
	var fx := Fx.new()
	add_child(fx)
	var list := []
	var names := G.random_names(count)
	for i in count:
		var c := Contestant.new()
		c.setup(i, names[i], G.random_look(), i == 0)
		c.persona = G.make_persona("normal")
		list.append(c)
	rnd = Round.new()
	var info := Courses.info(cid)
	rnd.setup(cid, list, count, info.type == "final", null, true)
	rnd.target = {"race": count, "survival": 1, "points": 16, "team": 16}[rnd.mode]
	if args.size() > 3:
		rnd.target = int(args[3])
	add_child(rnd)
	rnd.build()
	rnd.start_countdown()
	rnd.countdown = 0.05

func _physics_process(dt: float) -> void:
	t += dt
	if t - last_print > 10.0:
		last_print = t
		var zs := []
		var stuck := {}
		for c in rnd.contestants:
			if c.status == "active":
				zs.append(snappedf(c.global_position.z, 1))
		zs.sort()
		if rnd.mode == "survival":
			var ls := []
			for l in rnd.course.get("arena").layers if rnd.course.get("arena") else []:
				ls.append(l.tiles.filter(func(x): return x.state == "idle").size())
			print("  tiles idle per layer: ", ls)
		if rnd.mode == "points" or rnd.mode == "team":
			var sc := rnd.contestants.map(func(c): return c.score)
			sc.sort()
			print("  scores ", sc, "  tiles " + str(rnd.course.counts) if rnd.mode == "team" else "")
		if rnd.course.id == "memory":
			print("  wave ", rnd.course.wave, " ", rnd.course.step)
		print("t=%d q=%d elim=%d alive=%d  zs=%s" % [t, rnd.qualified.size(), rnd.eliminated.size(), rnd.alive_count(), str(zs)])
	if rnd == null or t > limit or rnd.phase == "over":
		for c in rnd.contestants:
			if c.status != "qualified":
				var b: BotBrain = c.brain
				print("  %s z=%.1f y=%.1f st=%s %s idx=%d dec=%s persona=%s" % [c.display_name, c.global_position.z, c.global_position.y, c.state, str(c.stats), b.idx, b.decision, b.p.type])
		print("DONE t=%.1f qualified=%d eliminated=%d phase=%s" % [t, rnd.qualified.size(), rnd.eliminated.size(), rnd.phase])
		get_tree().quit()
