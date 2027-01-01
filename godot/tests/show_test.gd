extends Node
## Plays whole shows with the player on autopilot and checks the tournament flow.
## godot --headless --fixed-fps 60 --path . res://tests/show_test.tscn -- [shows] [show kind, or round ids with commas]
## or a weekly cup up to the podium:  -- 3 cup:<number of the theme> [stars in the league]

var main
var shows := 1
var kind := "classic"
var plan_ids: Array = []
var done := 0
var last_state := ""
var t := 0.0
var state_t := 0.0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		shows = int(args[0])
	if args.size() > 1:
		if args[1].begins_with("cup"):
			kind = "cup"
			var d := 20300 + 7 * int(args[1].get_slice(":", 1))
			while Goals.week_of(d) == Goals.week_of(d - 1):
				d += 1
			Goals.day_is = d + 5
			G.data.league = {"stars": int(args[2]) if args.size() > 2 else 0}
		elif G.SHOWS.has(args[1]):
			kind = args[1]
		else:
			plan_ids = args[1].split(",")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.autoplay = true
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 16

func _process(dt: float) -> void:
	t += dt
	# a hit-pause in the game sets these back to normal speed
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	state_t += dt
	if main.state != last_state:
		last_state = main.state
		state_t = 0.0
		var extra := ""
		if not main.show.is_empty():
			extra = "round %d/%d alive=%d" % [main.show.idx + 1, main.show.plan.size(), main.show.alive.size()]
			if main.rnd and main.state != "intro":
				extra += " %s q=%d status=%s" % [main.show.plan[main.show.idx].id, main.rnd.qualified.size(), main.player.status]
		print("[%6.1f] state=%s %s" % [t, main.state, extra])
	if main.state == "round" and int(state_t * 2.0) != int((state_t - dt) * 2.0) and int(state_t) % 5 == 0 and fmod(state_t, 1.0) < 0.5:
		var pl = main.player
		var zs := []
		for c in main.rnd.contestants:
			if c.status == "active" and not c.is_player:
				zs.append("%s/%s" % [snappedf(c.global_position.z, 1.0), c.state])
		print("   bots ", zs)
		print("   t=%.0f player %s %s pos=%s brain=%s input=%s" % [state_t, pl.status, pl.state, pl.global_position.snapped(Vector3.ONE * 0.1), pl.brain != null, pl.input])
	if not plan_ids.is_empty() and main.state == "round" and main.rnd and main.rnd.phase == "play":
		main.player.hit_immune = 1.0
		if main.rnd.mode == "race" and main.player.status == "active" and main.rnd.play_time > 8.0:
			main.rnd.qualify(main.player)
		if main.rnd.mode == "points" and main.player.status == "active" and main.rnd.play_time > 8.0:
			main.rnd.add_points(main.player, 3)
	if main.state == "menu" and state_t > 1.0:
		if done >= shows:
			print("DONE shows=", done, " progress=", G.data.progress)
			get_tree().quit()
			return
		done += 1
		if plan_ids.is_empty():
			if kind == "cup":
				main.start_cup()
			else:
				main.start_show(kind)
			print("PLAN ", main.show.plan.map(func(p): return "%s>%d" % [p.id, p.target]))
		else:
			var targets := [20, 12, 6, 1]
			var plan := []
			for i in plan_ids.size():
				var last: bool = i == plan_ids.size() - 1
				plan.append({"id": plan_ids[i], "target": 1 if last else targets[i], "final": last})
			main._start({"kind": "classic", "practice": false, "plan": plan})
			main.player.persona = {"type": "steady", "speed": 1.03, "skill": 1.0, "caution": 0.9, "aggression": 0.0, "mistake": 0.0, "wobble": 0.0, "dive": 0.3}
			main.rnd.player.brain = BotBrain.new(main.player, main.rnd, main.player.persona)
	elif main.state == "results" and state_t > 2.0:
		main.results_continue()
	elif main.state == "victory" and state_t > 3.0:
		print("  VICTORY screen reached")
		main.to_rewards()
	elif main.state == "table" and state_t > 1.0:
		print("TABLE after show %d, player %d. of the show:  " % [League.table()[0].points.size(), main.show.places[main.player]], ", ".join(League.table().map(func(r): return "%s %d" % [r.name, r.sum])))
		main.table_continue()
	elif main.state == "podium" and state_t > 9.0:
		print("  PODIUM reached: ", main.ui.screens.podium.get_meta("parts").head.text)
		main.to_rewards()
	elif main.state == "rewards" and state_t > 1.0:
		print("  rewards ok, %d stars" % League.state().stars)
		main.to_menu()
	if t > 3000:
		print("TIMEOUT state=", main.state)
		get_tree().quit()
