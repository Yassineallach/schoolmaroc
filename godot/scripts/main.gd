extends Node3D
## Game orchestrator: menu stage, show flow, rounds, camera, spectating, rewards.

var stage: Stage
var fx: Fx
var cam: FollowCam
var ui: GameUI
var player: Contestant
var menu_stage: Node3D
var menu_hero: MascotModel
var menu_bots: Array = []
var menu_pod: Node3D
var pals: Array = []           # the partners on the stage before a crew show
var pals_t := 0.0
var menu_trophy: Node3D
var stage_mode := "menu"
var stage_yaw := 0.0
var preview_clip := ""
var preview_t := 0.0
var clock := 0.0

var state := "boot"
var show: Dictionary = {}
var rnd: Round
var intro_t := 0.0
var cam_on: Contestant = null  # who the camera followed last, and how often that racer had been moved: tells when to cut
var cam_moves := 0
var scene: Interlude           # the scene between two rounds, or the winner's
var last_count := -1
var spec: Contestant
var fast := false
var hud_t := 0.0
var fps_t := 0.0
var fps_frames := 0
var slow_secs := 0
var quality := "high"
var autoplay := false
var cust_drag := false

func _ready() -> void:
	autoplay = OS.get_cmdline_user_args().has("--autoplay")
	# the racers move 60 times a second. On a faster display the camera would move in between, and everybody would seem to shiver
	if DisplayServer.screen_get_refresh_rate() > 75.0:
		Engine.max_fps = 60
	stage = Stage.new()
	add_child(stage)
	fx = Fx.new()
	add_child(fx)
	cam = FollowCam.new()
	add_child(cam)
	cam.current = true
	ui = GameUI.new(self)
	add_child(ui)
	ui.tags.cam = cam
	ui.tags.keep_off = func() -> Array: return ui.busy_corners()
	ui.tags.list = _mate_tags
	ui.show_screen("loading")
	ui.set_loading(0.1, "Inflating contestants...")
	await get_tree().process_frame
	player = Contestant.new()
	player.setup(0, G.data.name, G.data.look.duplicate(), true)
	player.persona = G.make_persona("hard")
	ui.set_loading(0.45, "Building the stage...")
	await get_tree().process_frame
	_build_menu_stage()
	_apply_settings()
	G.settings_changed.connect(_apply_settings)
	ui.set_loading(0.8, "Filling the lagoon...")
	await get_tree().process_frame
	World.fetch()
	await get_tree().process_frame
	ui.set_loading(1.0, "Ready!")
	await get_tree().create_timer(0.35).timeout
	to_menu()
	if OS.get_cmdline_user_args().has("--autoshow"):
		start_show("classic")
	elif not autoplay and not G.data.progress.get("learned", false) and G.data.progress.shows == 0:
		ui.offer_school()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if state == "round" or state == "intro":
			pause()
		G.write_save()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()

func _back() -> void:
	if ui.current == "pause":
		resume()
	elif state == "round" or state == "intro":
		pause()
	elif ui.current == "confirm":
		ui.screens.confirm.get_meta("no").call()
	elif ui.current == "menu":
		ui.confirm("LEAVE THE GAME?", "Everything you have earned is saved.", leave_game, "LEAVE", "STAY")
	elif ui.current == "rewards":
		to_menu()
	elif ui.current == "keys":
		ui.show_screen("settings")
	elif ui.current == "settings" and ui.settings_return == "pause":
		ui.show_screen("pause")
	elif state == "crew":
		to_menu()
	elif ui.current == "cabinet" or (ui.current == "standings" and state == "menu"):
		ui.show_screen("league")
	elif ui.current in ["shows", "practice", "settings", "goals", "league"]:
		ui.show_screen("menu")
	elif ui.current == "customize":
		close_customize()

func leave_game() -> void:
	G.write_save()
	get_tree().quit()

# ------------------------------------------------------------------ menu stage

func _build_menu_stage() -> void:
	menu_stage = Node3D.new()
	add_child(menu_stage)
	var floor := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 16
	fm.bottom_radius = 15
	fm.height = 1
	fm.radial_segments = 48
	floor.mesh = fm
	floor.material_override = Mats.tex_mat(Mats.stripe_tex(Color("4a41b8"), Color("5a4fd0"), 12, true), 0.5)
	floor.position.y = -0.5
	menu_stage.add_child(floor)
	var rim := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 15.6
	rm.outer_radius = 16.6
	rm.rings = 64
	rim.mesh = rm
	rim.material_override = Mats.mat(Mats.EDGE)
	menu_stage.add_child(rim)
	var pod := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 1.6
	pm.bottom_radius = 1.8
	pm.height = 0.7
	pm.radial_segments = 32
	pod.mesh = pm
	pod.material_override = Mats.tex_mat(Mats.stripe_tex(Mats.NAVY, Color("353b86"), 6), 0.4)
	pod.position.y = 0.35
	menu_stage.add_child(pod)
	menu_pod = pod
	menu_hero = MascotModel.new(G.data.look, true)
	menu_hero.position = Vector3(0, 1.55, 0)
	menu_stage.add_child(menu_hero)
	for i in 7:
		var m := MascotModel.new(G.random_look())
		var a := -0.4 + i / 6.0 * (PI + 0.8) + PI
		var r := 4.2 + (i % 2) * 1.6
		m.position = Vector3(cos(a) * r, 0.85, sin(a) * r - 1.5)
		m.rotation.y = atan2(-m.position.x, -m.position.z + 3)
		m.set_meta("hop", randf() * 6)
		m.set_meta("dance", i % 3)
		menu_stage.add_child(m)
		menu_bots.append(m)

func _show_menu_stage(on: bool) -> void:
	if on and not menu_stage.visible:
		cam.global_position = Vector3(-0.4, 3.6, 9.4)          # not all the way back from the end of the last course
	menu_stage.visible = on
	if on:
		stage.set_sea(-14)
		stage.set_end(-100.0)
		stage.follow(Vector3.ZERO)

func preview_look() -> void:
	menu_hero.set_look(G.data.look)

## Shows a move on the big character in the wardrobe.
func preview_emote(clip: String) -> void:
	preview_clip = clip
	preview_t = menu_hero.player.get_animation(clip).length * (2.0 if menu_hero.player.get_animation(clip).length < 1.65 else 1.0)

func open_customize() -> void:
	stage_mode = "custom"
	for m in menu_bots:
		m.visible = not (m is MascotModel)
	stage_yaw = 0.0
	ui.show_screen("customize")

func close_customize() -> void:
	stage_mode = "menu"
	for m in menu_bots:
		m.visible = true
	player.setup(0, G.data.name, G.data.look.duplicate(), true)
	G.write_save()
	ui.show_screen("menu")

func _update_menu_stage(dt: float) -> void:
	if stage_mode == "crew":
		_tick_crew(dt)
		return
	var t := clock
	var rewards := stage_mode == "rewards"
	var champion: bool = rewards and show.get("won", false)
	menu_hero.rotation.y = stage_yaw if stage_mode == "custom" else ((stage_yaw + sin(t * 0.7) * 0.12) if rewards else sin(t * 0.6) * 0.35)
	preview_t -= dt
	menu_hero.animate(dt, {"speed": 0.0, "grounded": true, "state": "normal", "celebrate": stage_mode == "menu" and sin(t * 0.5) > 0.7,
		"fidget": preview_clip if stage_mode == "custom" and preview_t > 0.0 else "Hoist" if champion else (["Wave", "LookAround", "Dance"][int(t / 4.0) % 3] if rewards else "")})
	if champion and menu_trophy == null:
		menu_trophy = Interlude.make_trophy(null, menu_stage)
	if menu_trophy:
		menu_trophy.visible = champion
		if champion:
			menu_trophy.global_position = Interlude.over_hands(menu_hero)
			menu_trophy.rotation = Vector3(0, menu_hero.rotation.y, sin(t * 3.9) * 0.07)
	for m in menu_bots:
		if m is MascotModel:
			var ph: float = m.get_meta("hop") + dt
			m.set_meta("hop", ph)
			match m.get_meta("dance"):
				0:
					var h := maxf(0.0, sin(ph * 4)) * 0.6
					m.position.y = 0.85 + h
					m.animate(dt, {"speed": 0.0, "grounded": h < 0.05, "state": "normal"})
				1:
					m.animate(dt, {"speed": 0.0, "grounded": true, "state": "normal", "celebrate": true})
				_:
					m.rotation.y += dt * 1.2
					m.animate(dt, {"speed": 4.0, "grounded": true, "state": "normal"})
	var vp := get_viewport().get_visible_rect().size
	if stage_mode in ["custom", "rewards"]:
		var tx := 2.3 * clampf(vp.x / vp.y / 1.78, 0.8, 1.4)
		cam.global_position = cam.global_position.lerp(Vector3(tx, 2.1, 5.2 if not rewards else 6.0), minf(1.0, dt * 4))
		cam.look_at(Vector3(tx, 1.45 if not rewards else 1.9, 0))
	else:
		var a := sin(t * 0.15) * 0.3
		cam.global_position = cam.global_position.lerp(Vector3(sin(a) * 7.6 - 0.4, 3.1, cos(a) * 7.6), minf(1.0, dt * 2))
		cam.look_at(Vector3(-0.4, 1.75, 0))
		if randf() < dt * 0.4:
			Fx.confetti(Vector3(randf_range(-4, 4), 4, -3), 18, 3.0)

func _unhandled_input(event: InputEvent) -> void:
	if stage_mode == "custom" and ui.current == "customize":
		if event is InputEventScreenDrag:
			stage_yaw += event.relative.x * 0.01

# ------------------------------------------------------------------ flow

func to_menu() -> void:
	_end_round()
	_free_pals()
	_free_bots()
	show = {}
	state = "menu"
	stage_mode = "menu"
	_set_fast(false)
	Sfx.set_crowd(0.0)
	stage.set_mood(home_mood)
	_show_menu_stage(true)
	ui.set_hud(false)
	ui.set_spectate(false)
	ui.show_eliminated(false)
	Sfx.play_music("menu")
	ui.show_screen("menu")

func _end_round() -> void:
	get_tree().paused = false
	_end_scene()
	if rnd:
		rnd.release()
		rnd.set_physics_process(false)
		rnd.queue_free()
		rnd = null
	fx.clear()
	spec = null

## The course makes room for a scene; the racers' models play in it.
func _stage_scene() -> Interlude:
	_end_scene()
	rnd.visible = false
	rnd.process_mode = Node.PROCESS_MODE_DISABLED
	fx.clear()
	stage.set_sea(Interlude.SEA)
	stage.set_end(-100.0)
	stage.follow(Vector3.ZERO)
	cam.shake_amt = 0.0
	cam.fov_kick = 0.0
	cam.fov_v = 0.0
	scene = Interlude.new()
	add_child(scene)
	return scene

func _end_scene() -> void:
	if scene:
		scene.end()
		scene = null

## The computer players; `rivals` of them are the ones from the league.
func _make_bots(n: int, rivals := []) -> Array:
	var names := G.random_names(n + 1).filter(func(x): return x != G.data.name)
	var out := []
	for i in n:
		var c := Contestant.new()
		if i < rivals.size():
			c.setup(i + 1, rivals[i].name, League.look(rivals[i]))
			c.persona = League.persona(rivals[i])
			c.rival = rivals[i].id
		else:
			c.setup(i + 1, names[i], G.random_look())
			c.persona = G.make_persona()
		out.append(c)
	return out

func _free_bots() -> void:
	if show.is_empty():
		return
	for c in show.all:
		if is_instance_valid(c) and not c.is_player:
			if c.get_parent():
				c.get_parent().remove_child(c)
			c.queue_free()
	MascotModel.tidy.call_deferred()

func start_show(kind: String) -> void:
	var s := {"kind": kind, "practice": false, "plan": G.plan_show(kind)}
	if G.crew_size(kind) > 1:
		s.crew = G.crew_size(kind)
	else:
		# some of the rivals drop in on every show where everybody plays alone
		var some := League.RIVALS.duplicate()
		some.shuffle()
		s.rivals = some.slice(0, 3)
	_start(s)

## The next show of this week's cup, against all the rivals.
func start_cup() -> void:
	League.cup()
	if not League.open() or League.finished():
		ui.show_screen("league")
		return
	var no := League.shows_done()
	_start({"kind": "cup", "practice": false, "plan": League.plan(no), "cup": League.cup().week, "cup_show": no, "theme": League.theme(), "rivals": League.RIVALS.duplicate()})

func start_practice(id: String) -> void:
	var t: String = Courses.info(id).type
	var target := 1 if t == "final" else (20 if t in ["race", "glide"] else 16)
	# a final is practised with as many racers as get there in a show
	_start({"kind": "practice", "practice": true, "practice_id": id, "field": FINALISTS if t == "final" else 32, "plan": [{"id": id, "target": target, "final": t == "final"}]})

## The introduction: the player and a coach, nobody else.
func start_school() -> void:
	learned()
	_start({"kind": "school", "practice": true, "school": true, "plan": [{"id": "warmup", "target": 1, "final": false}]})

func learned() -> void:
	if not G.data.progress.get("learned", false):
		G.data.progress.learned = true
		G.write_save()

func _make_coach() -> Array:
	var c := Contestant.new()
	c.setup(1, "Coach", G.DEFAULT_LOOK.merged({"upper": "sky", "lower": "sky", "hat": "backcap", "accessory": "whistle"}, true))
	c.persona = {"type": "steady", "speed": 1.0, "skill": 1.0, "caution": 0.0, "aggression": 0.0, "mistake": 0.0, "wobble": 0.0, "dive": 0.0}
	return [c]

func _start(s: Dictionary) -> void:
	_end_round()
	_free_bots()
	player.setup(0, G.data.name, G.data.look.duplicate(), true)
	player.display_name = G.data.name
	var bots := _make_coach() if s.has("school") else _make_bots(s.get("field", 32) - 1, s.get("rivals", []))
	var all := [player] + bots
	player.crew = null
	if s.has("crew"):
		for c in bots.slice(0, s.crew - 1):
			c.persona = G.make_persona("", true)
		Crew.split(all, s.crew)
	if not s.practice:
		var stars: int = League.state().stars
		for c in bots:
			League.sharpen(c.persona, stars)
	s.merge({"places": {}, "idx": 0, "alive": all.duplicate(), "all": all, "qualified_rounds": 0, "won": false, "reached_final": false, "out": false})
	show = s
	if s.has("crew") and not autoplay:
		_meet_crew()
	else:
		_next_round()

## Before a crew show starts, the partners introduce themselves.
func _meet_crew() -> void:
	_free_pals()
	state = "crew"
	stage_mode = "crew"
	stage.set_mood(home_mood)
	_show_menu_stage(true)
	menu_pod.visible = false
	for m in menu_bots:
		m.visible = not (m is MascotModel)
	var n := player.crew.members.size()
	for i in range(1, n):
		var m := MascotModel.new(player.crew.members[i].look)
		m.happy = ["Victory", "Dance", "Wave"][(i + randi()) % 3]
		menu_stage.add_child(m)
		pals.append(m)
	pals_t = 0.0
	cam.global_position = _crew_view()
	cam.fov = 50.0
	ui.tags.list = _crew_names
	ui.show_crew(player.crew, show.all.size() / n - 1)
	Sfx.play("unlock", null, 0.7)

func _crew_view() -> Vector3:
	return Vector3(0, 1.9, 5.0 if show.crew == 2 else 6.7)

## Where member i of the crew stands on the stage; the player is number 0.
func _pal_spot(i: int) -> Vector3:
	if show.crew == 2:
		return Vector3([-1.25, 1.25][i], 0.85, 0)
	return Vector3([-1.15, 1.15, -3.5, 3.5][i], 0.85, 0.0 if i < 2 else -0.5)

func _crew_names() -> Array:
	var out := []
	if state == "crew":
		for i in player.crew.members.size():
			out.append({"p": _pal_spot(i) + Vector3(0, -0.92, 0.4), "text": "YOU" if i == 0 else player.crew.members[i].display_name, "color": player.crew.color, "edge": false, "under": true, "most": 26})
	return out

## Changes places with somebody from another crew.
func swap_partners() -> void:
	if state != "crew":
		return
	var mine := player.crew
	var others: Array = show.all.filter(func(c): return c.crew != mine)
	others.shuffle()
	for i in range(1, mine.members.size()):
		var old: Contestant = mine.members[i]
		var fresh: Contestant = others[i]
		var q := fresh.crew
		q.members[q.members.find(fresh)] = old
		mine.members[i] = fresh
		old.crew = q
		fresh.crew = mine
		var p := old.persona
		old.persona = fresh.persona
		fresh.persona = p
	Sfx.play("swish")
	_meet_crew()

func crew_go() -> void:
	if state == "crew":
		_free_pals()
		_next_round()

func _free_pals() -> void:
	for m in pals:
		m.queue_free()
	pals.clear()
	if stage_mode == "crew":
		stage_mode = "menu"
		menu_pod.visible = true
		menu_hero.position = Vector3(0, 1.55, 0)
		menu_hero.happy = menu_hero.look.get("cheer", "Victory")
		for m in menu_bots:
			m.visible = true
	ui.tags.list = _mate_tags

## The partners of the player, or the rivals close by, for the names above their heads.
func _mate_tags() -> Array:
	var out := []
	if state != "round" or rnd == null or scene:
		return out
	if rnd.crews.is_empty():
		if rnd.phase == "play" or rnd.phase == "countdown":
			for c in rnd.contestants:
				if c.rival != "" and not c.hidden_out and c.fall_t == 0.0 and c.status == "active" and c.global_position.distance_to(player.global_position) < 24.0:
					out.append({"p": c.global_position + Vector3(0, 1.62 if c.look.get("hat", "none") == "none" and c.look.get("skin", "classic") == "classic" else 2.05, 0), "text": c.display_name, "color": UIKit.YELLOW, "edge": false, "most": 18})
		return out
	for c in player.crew.members:
		if c != player and not c.hidden_out and c.fall_t == 0.0:
			out.append({"p": c.global_position + Vector3(0, 1.62 if c.look.get("hat", "none") == "none" else 2.0, 0), "text": c.display_name, "color": player.crew.color, "edge": rnd.mode != "race" or c.status == "active"})
	return out

func _tick_crew(dt: float) -> void:
	pals_t += dt
	var t := pals_t
	var list: Array = [menu_hero] + pals
	for i in list.size():
		var m: MascotModel = list[i]
		var home := _pal_spot(i)
		# they drop in one after the other
		var since := t - i * 0.22
		var up := maxf(0.0, 7.0 - 14.0 * since * since) if since > 0.0 else 7.0
		if G.calm():
			up = 0.0
		m.position = home + Vector3(0, up, 0)
		m.rotation.y = -home.x * 0.07 + sin(t * 0.8 + i) * 0.06
		if up == 0.0 and not m.has_meta("down") and i > 0:
			m.set_meta("down", true)
			m.kick(4.0)
			Sfx.play("land", null, 0.6, 0.05, 1.0 + i * 0.08)
			Fx.poof(menu_stage, home + Vector3(0, -0.7, 0))
		var turn := fmod(t * 0.55 + i * 1.7, 4.0)
		m.animate(dt, {"speed": 0.0, "grounded": up < 0.05, "state": "normal", "celebrate": up == 0.0 and turn < 1.6, "fidget": "" if turn < 1.6 else ["LookAround", "Wave", "Stretch", "LookAround"][i]})
	cam.global_position = cam.global_position.lerp(_crew_view() + Vector3(sin(t * 0.3) * 0.7, 0, 0), minf(1.0, dt * 3.0))
	cam.look_at(Vector3(0, 1.42, 0))


func _next_round() -> void:
	# with one or two racers left there is nothing to thin out any more: straight to the final
	var size: int = show.get("crew", 1)
	if show.alive.size() <= 2 * size and not show.practice:
		show.idx = show.plan.size() - 1
	var r := G.fit_round(show.plan, show.idx, show.alive.size(), size)
	show.plan[show.idx] = r
	_end_round()
	_show_menu_stage(false)
	state = "intro"
	for c in show.alive:
		c.celebrate = false
		c.sad = false
	rnd = Round.new()
	rnd.setup(r.id if ":" in r.id else "%s:%d" % [r.id, G.next_layout(r.id)], show.alive, r.target, r.final, stage, autoplay)
	add_child(rnd)
	if show.has("school"):
		rnd.contestants = show.alive.duplicate()          # the player at the front, the coach beside
	rnd.build()
	if not show.has("school"):
		Interlude.prepare(show.alive.size(), r.final, size)
	rnd.watch = player
	rnd.went.connect(_on_go)
	rnd.jolted.connect(_on_jolt)
	rnd.teamwork.connect(_on_teamwork)
	rnd.settled.connect(_on_settled)
	rnd.announce.connect(func(text: String, color: Color) -> void:
		# a plus in front means: small and short. It is only written out before points
		var small := text.begins_with("+")
		ui.big(text if not small or text.substr(1).is_valid_int() else text.substr(1).strip_edges(), color, 0.35 if small else 1.0, 60 if small else 96))
	# the camera only turns back to "forward" where there is a forward
	cam.auto_align = bool(G.setting("auto_cam")) and rnd.mode == "race"
	cam.ignore = rnd.kit.unseen()
	cam.dodge = not rnd.course.id in ["honeycomb", "finalfall"]          # floors above floors: rising would go through them
	# falling between floors is part of these two rounds, elsewhere it means you are out of the course
	cam.hold_height = not rnd.course.id in ["honeycomb", "finalfall", "glide", "flume"]
	ui.controls.set_action(rnd.course.action)
	rnd.player_qualified.connect(_on_player_qualified)
	rnd.player_eliminated.connect(_on_player_eliminated)
	rnd.over.connect(_on_round_over)
	rnd.ended.connect(_on_round_end)
	if r.final:
		show.reached_final = true
	cam.shake_amt = 0.0
	# the intro card covers the lower half, so arenas sit a little higher in the picture
	var race := rnd.mode == "race"
	var places := rnd.course.sights()
	intro_t = (6.2 if places.size() < 4 and rnd.course.finish_z > -250.0 else 7.0) if race else 4.8
	cam.dist = FollowCam.DIST
	if race:
		cam.start_flyover(rnd.course.way(), intro_t, null, player.global_position, places)
	else:
		cam.start_flyover(rnd.course.flyover, intro_t - 0.2, Vector3(0, -5, 0))
	var info := Courses.info(r.id)
	Sfx.play_music(rnd.course.own_music if rnd.course.own_music != "" else Sfx.world_music("final" if r.final else {"race": "race", "glide": "race", "points": "bounce", "chase": "bounce", "team": "bounce", "bumper": "bounce", "splash": "bounce", "delivery": "bounce", "boss": "final", "rhythm": ""}.get(info.type, "survival")))
	Sfx.set_crowd(0.5)
	stage.set_mood(info.get("mood", "day"))
	home_mood = info.get("mood", "day")
	last_tick = -1
	hurried = false
	Sfx.play("whoosh")
	ui.set_hud(false)
	ui.set_spectate(false)
	ui.show_eliminated(false)
	last_count = -1
	rnd.phase = "intro"
	if show.has("school"):
		_begin_play()
		rnd.phase = "play"          # no countdown, nobody is racing
		Sfx.set_crowd(0.25)
		return
	ui.show_intro(rnd, show.idx, show.plan.size(), show.practice)

func _begin_play() -> void:
	state = "round"
	cam.mode = "follow"
	cam.dist = FollowCam.DIST
	cam.snap(player.global_position, 0.0)
	cam_on = player
	cam_moves = player.teleports
	rnd.start_countdown()
	ui.show_screen("")
	ui.set_hud(true)
	ui.update_hud(rnd, show.idx, show.plan.size(), show.practice)

const FINALISTS := 8               # racers in a final that is played for practice
const MOVE_TIPS := ["Hold JUMP to jump higher, tap it for a short hop", "Hold GRAB at a ledge to climb up", "Knocked over? Press JUMP to get up sooner", "Press JUMP while sliding on your belly to spring up", "Somebody holding you? Tap JUMP to wriggle free", "Waiting for GO? JUMP, DIVE and GRAB play your emotes"]

const CREW_TIPS := ["GRAB next to a partner is a high five: both of you run faster", "Knocked over? A partner nearby gets you up sooner", "Fallen? Your crew can still take you through"]

func _on_teamwork(what: String, a: Contestant, b: Contestant) -> void:
	if a != player and b != player:
		return
	if what == "five":
		player.stats.fives += 1
		ui.big("HIGH FIVE!", player.crew.color, 0.4, 64)
		_buzz(30)
	else:
		Sfx.play("help", null, 0.8)
		ui.toast("%s helps you up" % a.display_name if b == player else "You help %s up" % b.display_name, 1.4)

## News from the partners.
func _on_settled(c: Contestant) -> void:
	if not c.is_mate(player) or rnd.phase != "play" or rnd.is_final:
		return
	if c.status == "eliminated":
		ui.toast("%s is out" % c.display_name)
	elif rnd.mode == "race":
		ui.toast("%s is home as number %d" % [c.display_name, c.placement])
		Sfx.play("ding", null, 0.7, 0.0, 1.2)

func _on_go() -> void:
	if not rnd.crews.is_empty() and not autoplay:
		ui.toast(CREW_TIPS[int(show.idx) % CREW_TIPS.size()], 4.2)
	elif not autoplay:
		ui.toast(MOVE_TIPS[(int(G.data.progress.shows) + int(show.idx)) % MOVE_TIPS.size()], 3.4)
	ui.big("GO!", UIKit.YELLOW, 0.6)
	Sfx.play("go")
	Sfx.play("cheer", null, 0.45)
	cam.kick(46.0)
	_buzz(40)
	if not G.calm():
		for s in [-1, 1]:
			Fx.cannon(player.global_position + Vector3(s * 9.0, 0.5, -5), Vector3(-s * 0.35, 1.0, -0.2), 26)

func _on_player_qualified(_c) -> void:
	if rnd.mode == "race" or (rnd.mode == "points" and rnd.phase == "play"):
		var alone := rnd.crews.is_empty() or rnd.mode != "race"
		ui.big("YOU DID IT!" if show.has("school") else "WINNER!" if rnd.is_final else ("QUALIFIED!" if alone else "%s HOME!" % Crew.nth(player.placement).to_upper()), UIKit.GREEN, 1.4, 100)
		Sfx.play("qualify")
		Sfx.play("cheer", null, 0.9)
		Sfx.voice("yay", player, 0.9)
		Fx.confetti(player.global_position + Vector3(0, 1, 0), 50, 4.0)
		for s in [-1, 1]:
			Fx.cannon(player.global_position + Vector3(s * 5.0, 0, -2), Vector3(-s * 0.4, 1.0, 0.0), 34)
		cam.kick(60.0)
		_buzz(90)
		slow_motion(0.35, 0.9 if rnd.is_final else 0.4)
		player.celebrate = true
		if not rnd.is_final:
			var r := rnd.get_instance_id()
			get_tree().create_timer(2.2).timeout.connect(func() -> void:
				if rnd and rnd.get_instance_id() == r and rnd.phase == "play":
					ui.set_spectate(true, player.display_name)
					if not rnd.crews.is_empty() and rnd.mode == "race" and not autoplay:
						spec_cycle(1)
						return
					ui.toast("Watch the others or press >> to fast-forward"))

func _on_player_eliminated(_c, at_end: bool) -> void:
	player.sad = true
	if not at_end:
		Sfx.play("eliminated")
		Sfx.play("aww", null, 0.8)
		Sfx.want_muffled = true
		get_tree().create_timer(1.6).timeout.connect(func() -> void: Sfx.want_muffled = false)
		slow_motion(0.4, 0.5)
		ui.big("ELIMINATED" if rnd.crews.is_empty() else "YOU ARE OUT", UIKit.RED, 1.2, 100)
		var r := rnd.get_instance_id()
		get_tree().create_timer(1.7).timeout.connect(func() -> void:
			if rnd and rnd.get_instance_id() == r and rnd.phase == "play":
				ui.controls.enabled = false
				if rnd.crews.is_empty():
					ui.show_eliminated(true)
				else:
					# the crew plays on, so watch it
					spectate_on()
					var left := player.crew.alive()
					ui.toast("Your partner is still in!" if left == 1 else ("%d partners are still in!" % left if left > 1 else "Now the others decide where your crew ends up"), 3.4))

func _on_round_over() -> void:
	if rnd.mode != "team" and not show.has("school"):
		ui.big("ROUND OVER!", Color.WHITE, 1.8, 96)
	Sfx.play("whistle")
	Sfx.play("cheer", null, 0.7)
	Sfx.hurry(false)
	ui.controls.enabled = false
	ui.controls.reset()
	ui.show_eliminated(false)

func _on_round_end() -> void:
	if show.is_empty():
		return
	_set_fast(false)
	if show.has("school"):
		to_menu()
		ui.school_done()
		return
	_tally_round()
	_note_places()
	var player_q := player.status == "qualified"
	if rnd.is_final and player_q:
		_start_victory()
		return
	if player_q:
		show.qualified_rounds += 1
	else:
		show.out = true
	state = "results"
	Sfx.play_music("results")
	Sfx.set_crowd(0.25)
	ui.set_hud(false)
	var next := "CONTINUE"
	if show.practice or show.out or rnd.is_final:
		next = "SEE REWARDS" if not show.has("cup") else "CUP TABLE"
	elif show.idx + 1 < show.plan.size():
		next = "FINAL ROUND" if show.plan[show.idx + 1].final else "NEXT ROUND"
	_stage_scene().begin_stand(rnd.contestants, rnd.qualified, player, cam, rnd.crews)
	scene.verdict.connect(ui.results_verdict)
	ui.show_results(rnd, player_q, next)

func results_continue() -> void:
	if show.is_empty():
		to_menu()
		return
	if show.practice or show.out or rnd.is_final:
		to_rewards()
		return
	show.alive = rnd.qualified.duplicate()
	# eliminated contestants are no longer needed
	for c in rnd.contestants:
		if not show.alive.has(c):
			c.hide_out()
	show.idx += 1
	_next_round()

func _start_victory() -> void:
	show.won = true
	state = "victory"
	Sfx.stop_music()
	Sfx.set_crowd(0.5)
	# the drums get faster until the whale blows
	for i in 9:
		var at := Interlude.ERUPT * (1.0 - pow(1.0 - i / 9.0, 1.6))
		get_tree().create_timer(at + 0.02).timeout.connect(func() -> void:
			if state == "victory":
				Sfx.play("drum_low", null, 0.5 + i * 0.05, 0.0, 1.0 + i * 0.03))
	stage.set_mood("sunset")
	_stage_scene().begin_crown(player, rnd.contestants, cam)
	scene.verdict.connect(func() -> void:
		Sfx.play("victory")
		Sfx.play("cheer", null, 1.0)
		Sfx.set_crowd(0.8)
		_buzz(120)
		ui.victory_verdict()
		get_tree().create_timer(3.2).timeout.connect(func() -> void:
			if state == "victory":
				Sfx.play_music("results")))
	ui.set_hud(false)
	ui.clear_toasts()
	ui.show_screen("victory")

## Counts one round of the player for the goals. Called once for every round of a show that is over for the player.
func _tally_round() -> void:
	if show.is_empty() or show.practice or rnd == null or show.get("tallied", -1) == show.idx:
		return
	show.tallied = show.idx
	var t: Dictionary = show.get_or_add("tally", {})
	var add := func(k: String, n := 1) -> void: t[k] = t.get(k, 0) + n
	add.call("rounds")
	for k in ["jumps", "dives", "emotes", "fives"]:
		add.call(k, player.stats[k])
	if player.status != "qualified":
		return
	var info := Courses.info(rnd.course.id)
	add.call("through")
	if show.has("crew"):
		add.call("crew")
	add.call("races" if rnd.mode == "race" else "others")
	add.call(Stage.world_of(info.get("mood", "day")))
	if player.stats.falls == 0:
		add.call("clean")
	if player.placement >= 1 and player.placement <= 8:
		add.call("top")

## The place in the whole show for everybody who went out in this round.
func _note_places() -> void:
	var gone: Array = rnd.eliminated.duplicate()
	gone.reverse()
	for i in gone.size():
		show.places[gone[i]] = rnd.qualified.size() + i + 1
	if rnd.is_final and not rnd.qualified.is_empty():
		show.places[rnd.qualified[0]] = 1

## The show goes on without the player: who comes in where is drawn, and good racers have the better chances.
func _finish_places() -> void:
	var left: Array = show.all.filter(func(c): return not show.places.has(c))
	if left.is_empty():
		return
	if left.has(player) and rnd and player.status == "eliminated":
		# out of a round that is still running: behind everybody who is in it, in front of those who went before
		show.places[player] = clampi(rnd.contestants.size() - rnd.eliminated.find(player), 1, show.all.size())
		left.erase(player)
	var luck := {}
	for c in left:
		var gone: int = rnd.eliminated.find(c) if rnd else -1
		luck[c] = -100.0 + gone if gone >= 0 else (-50.0 if c == player else League.strength(c.persona) + randf_range(-0.35, 0.35))
	left.sort_custom(func(a, b): return luck[a] > luck[b])
	var place := 0
	for c in left:
		place += 1
		while show.places.values().has(place):
			place += 1
		show.places[c] = place

## The table of the cup after a show. After the third one follows the podium.
func to_table() -> void:
	show.tabled = true
	_set_fast(false)
	Sfx.want_muffled = false
	_finish_places()
	var places := {}
	for c in show.all:
		if c.rival != "":
			places[c.rival] = show.places[c]
	var before := League.table()
	if G.data.league.cup.week == show.cup and League.table()[0].points.size() == show.cup_show:
		League.count(show.places[player], places)
	G.write_save()
	state = "table"
	if scene == null and rnd:
		rnd.process_mode = Node.PROCESS_MODE_DISABLED
	ui.controls.enabled = false
	ui.set_hud(false)
	ui.set_spectate(false)
	ui.show_eliminated(false)
	ui.clear_toasts()
	Sfx.play("whoosh")
	ui.show_table(before, show.places[player])

func table_continue() -> void:
	if state != "table":
		return
	if League.finished() and show.cup_show == League.SHOWS - 1:
		League.settle()
		show.medal = G.data.league.last
		show.medal.seen = true
		G.write_save()
		_start_podium()
	else:
		to_rewards()

## The three best of the cup climb the podium.
func _start_podium() -> void:
	state = "podium"
	Sfx.stop_music()
	Sfx.set_crowd(0.5)
	stage.set_mood("sunset")
	var who := {"you": player}
	for c in show.all:
		if c.rival != "":
			who[c.rival] = c
	var order: Array = League.table().map(func(r): return who[r.id])
	for c in order:
		c.model.set_team(null)               # the last round may have been one with two sides
	_stage_scene().begin_podium(order, player, cam, show.theme)
	scene.stepped.connect(ui.podium_step)
	scene.verdict.connect(func() -> void:
		Sfx.play("victory")
		Sfx.play("cheer", null, 1.0)
		Sfx.set_crowd(0.8)
		_buzz(120)
		ui.podium_verdict()
		get_tree().create_timer(3.2).timeout.connect(func() -> void:
			if state == "podium":
				Sfx.play_music("results")))
	ui.show_podium(show.theme, League.table())

## What the show brought in the league: stars for the usual shows, and for a medal in the cup.
func _league_result() -> Dictionary:
	if show.has("cup"):
		var place: int = show.get("medal", {}).get("place", 99)
		return League.move(League.MEDAL_STARS[place - 1]) if place <= 3 else {}
	var of: int = show.plan.size() - 1
	return League.move(League.worth(League.state().stars, show.qualified_rounds, of, show.reached_final, show.won))

func to_rewards() -> void:
	if state == "rewards":          # one show is counted once, however often the button is pressed
		return
	if show.has("cup") and not show.has("tabled"):
		to_table()
		return
	var lines := []
	var xp := 0
	var unlocked := []
	var levels := 0
	var league := {}
	var p: Dictionary = G.data.progress
	var before := G.earned()
	var played: bool = not show.is_empty() and not show.practice
	var left: bool = show.get("left", false)
	if left:
		lines.append(["Left early (no XP)", 0])
	elif played:
		lines.append(["Show played", 40])
		if show.qualified_rounds > 0:
			lines.append(["Rounds qualified x%d" % show.qualified_rounds, show.qualified_rounds * 60])
		if show.reached_final:
			lines.append(["Reached the final", 100])
		if show.won:
			lines.append(["Show winner!", 500])
		_tally_round()
		var t: Dictionary = show.get_or_add("tally", {})
		t.shows = 1
		t.finals = 1 if show.reached_final else 0
		t.wins = 1 if show.won else 0
		var reached := Goals.count(t)
		if reached.size() > 3:            # a very good day: one line is enough
			lines.append(["%d goals reached" % reached.size(), reached.reduce(func(a, g): return a + g[1], 0), "daily"])
		else:
			lines += reached
		p.shows += 1
		p.rounds_qualified += show.qualified_rounds
		if show.won:
			p.wins += 1
	else:
		lines.append(["Practice run (no XP)", 0])
	if played:
		if show.get("medal", {}).get("place", 99) <= 3:
			var m: int = show.medal.place - 1
			lines.insert(mini(lines.size(), 1), ["%s medal: %s" % [League.MEDALS[m].capitalize(), show.theme.name.capitalize()], League.MEDAL_XP[m]])
		for l in lines:
			xp += l[1]
		levels = G.add_xp(xp)
		league = _league_result()
		var now := G.earned()
		for r in G.rewards():
			if not G.is_unlocked(r.item, before) and G.is_unlocked(r.item, now):
				unlocked.append(r)
				G.data.fresh.append(r.item.id)
		# the rare ones first
		unlocked.sort_custom(func(a, b): return a.at > b.at)
		if levels > 0 or not unlocked.is_empty() or league.get("up", false):
			Sfx.play("unlock")
	G.write_save()
	_set_fast(false)
	state = "rewards"
	if rnd:
		_end_round()
	Sfx.set_crowd(0.0)
	stage.set_mood(home_mood)
	_show_menu_stage(true)
	stage_mode = "rewards"
	stage_yaw = 0.12
	cam.global_position = Vector3(3.2, 2.2, 7.4)
	ui.set_hud(false)
	ui.set_spectate(false)
	ui.show_eliminated(false)
	Sfx.play_music("menu")
	ui.show_rewards({"lines": lines, "xp": xp, "level": p.level, "xp_now": p.xp, "levels": levels, "unlocked": unlocked, "won": show.get("won", false), "practice": show.get("practice", false),
		"league": league, "place": show.get("places", {}).get(player, 0) if not show.get("practice", false) else 0, "cup": show.has("cup"), "field": show.get("all", []).size()})

func play_again() -> void:
	if show.get("practice", false):
		start_practice(show.practice_id)
	elif show.get("kind", "") == "cup":
		if League.shows_done() < League.SHOWS and League.open():
			start_cup()
		else:
			to_menu()
			ui.show_screen("league")
	else:
		start_show(show.get("kind", "classic"))

# ------------------------------------------------------------------ pause / spectate

func pause() -> void:
	if state != "round" and state != "intro":
		return
	get_tree().paused = true
	ui.controls.reset()
	ui.show_screen("pause")

func resume() -> void:
	get_tree().paused = false
	ui.show_screen("" if state == "round" else "intro")

## What leaving now would mean.
func quit_text() -> String:
	if show.has("cup"):
		return "This show counts for the cup with the place you have now."
	if show.idx == 0 and player.status == "active" and League.tier(League.state().stars) > 0:
		return "Leaving in the first round brings no XP and costs a star."
	return "You will get XP for the rounds you completed."

## The medal of a cup that ended while the player was away. Returns { xp }.
func cash_last_cup() -> Dictionary:
	var last: Dictionary = League.state().last
	if last.get("seen", true):
		return {"xp": 0}
	last.seen = true
	var xp := 0
	if last.place <= 3:
		xp = League.MEDAL_XP[last.place - 1]
		var before := G.earned()
		G.add_xp(xp)
		League.move(League.MEDAL_STARS[last.place - 1])
		for r in G.rewards():
			if not G.is_unlocked(r.item, before) and G.is_unlocked(r.item):
				G.data.fresh.append(r.item.id)
	G.write_save()
	return {"xp": xp}

func quit_show() -> void:
	get_tree().paused = false
	if show.is_empty() or show.practice:
		to_menu()
		return
	# walking out before the first round is over earns nothing
	show.left = show.idx == 0 and player.status == "active"
	show.out = true
	Sfx.hurry(false)
	to_rewards()

func spec_cycle(dir: int) -> void:
	if rnd == null:
		return
	var list: Array = rnd.contestants.filter(func(c): return not c.hidden_out and c.status != "eliminated")
	# those who are still playing are the ones worth watching
	var busy := list.filter(func(c): return c.status == "active")
	if not busy.is_empty():
		list = busy
	if list.is_empty():
		return
	# partners come first
	list = list.filter(func(c): return c.is_mate(player)) + list.filter(func(c): return not c.is_mate(player))
	var cur: Contestant = spec if spec else player
	var i := list.find(cur)
	i = posmod(i + dir, list.size()) if i >= 0 else 0
	spec = null if list[i] == player else list[i]
	rnd.watch = spec if spec else player
	ui.set_spectate(true, (spec if spec else player).display_name)

func spectate_on() -> void:
	ui.show_eliminated(false)
	if spec and is_instance_valid(spec) and not spec.hidden_out:
		ui.set_spectate(true, spec.display_name)      # the camera has already found somebody
	else:
		spec_cycle(1)

func toggle_fast() -> void:
	_set_fast(not fast)

func _set_fast(on: bool) -> void:
	fast = on
	if hold_t > 0.0 and not get_tree().paused:
		PhysicsServer3D.set_active(true)
	hold_t = 0.0
	Engine.time_scale = 3.0 if on else 1.0
	Engine.physics_ticks_per_second = 180 if on else 60
	Engine.max_physics_steps_per_frame = 12 if on else 4
	ui.set_fast(on)

func leave_show() -> void:
	if show.is_empty():
		to_menu()
		return
	if player.status == "qualified" and rnd and rnd.phase != "over":
		# qualified players can skip ahead: the open places go to whoever is in front
		rnd.finish_early()
		return
	if show.has("crew") and rnd and rnd.phase == "play" and not show.out:
		ui.confirm("Leave the show?", "Your crew can still take you to the next round.", func() -> void:
			show.out = true
			to_rewards(), "LEAVE", "KEEP WATCHING", UIKit.RED, func() -> void: ui.show_screen(""))
		return
	show.out = true
	ui.show_eliminated(false)
	to_rewards()

# ------------------------------------------------------------------ impact

var hold_t := 0.0             # real seconds left of a hit-pause or slow motion
var hold_scale := 1.0
var last_tick := -1
var hurried := false
var home_mood := "day"       # the menu shows the place of the last round
var filming := false          # clip recorder: keep the slow motion although the player is on autopilot

## Freezes or slows the whole game for a moment. Skipped with reduced motion and while fast-forwarding.
func slow_motion(scale: float, seconds: float) -> void:
	if G.calm() or fast or (autoplay and not filming):
		return
	hold_scale = scale
	hold_t = maxf(hold_t, seconds)

func _buzz(ms: int) -> void:
	if not bool(G.setting("vibration")) or autoplay:
		return
	Input.vibrate_handheld(ms)
	Input.start_joy_vibration(0, 0.5, 0.7, ms / 1000.0)

func _on_jolt(kind: String, force: float) -> void:
	match kind:
		"hit":
			cam.shake(0.45 + 0.5 * force)
			cam.kick(-34.0 * force)
			slow_motion(0.05, 0.05 + 0.05 * force)
			_buzz(int(45 + 50 * force))
			if force > 0.7:
				Sfx.play("ooh", null, 0.5)
		"land":
			cam.shake(0.25 * force)
			cam.kick(0.0, 5.0 * force)
			_buzz(20)
		"bounce":
			cam.kick(52.0, 3.0)
			_buzz(35)
		"dive":
			cam.kick(38.0)
		"fall":
			cam.shake(0.4)
			_buzz(80)

func _apply_settings() -> void:
	cam.sensitivity = float(G.setting("sensitivity"))
	cam.invert = bool(G.setting("invert_cam"))
	cam.auto_align = bool(G.setting("auto_cam")) and (rnd == null or rnd.mode == "race")
	var q: String = G.setting("quality")
	if q == "auto":
		q = "medium" if OS.has_feature("mobile") else "high"
		if quality != "high" and quality != q:
			q = quality
	_set_quality(q)

func _set_quality(q: String) -> void:
	quality = q
	stage.apply_quality(q)
	var vp := get_viewport()
	vp.scaling_3d_scale = 0.7 if q == "low" else (0.85 if q == "medium" else 1.0)
	vp.msaa_3d = Viewport.MSAA_DISABLED if q != "high" else Viewport.MSAA_2X
	for c in (show.get("all", []) if not show.is_empty() else [player]):
		if is_instance_valid(c) and c.model:
			c.model.set_shadows(q == "high")

# ------------------------------------------------------------------ main loop

func _process(dt: float) -> void:
	var real_dt := dt / Engine.time_scale
	clock += real_dt
	if hold_t > 0.0 and not fast:
		hold_t -= real_dt
		var on := hold_t > 0.0 and not get_tree().paused
		Engine.time_scale = hold_scale if on else 1.0
		# Slowing time makes physics steps shorter. In a hit-pause they would last under a millisecond, and
		# bodies that touch get thrown away at crazy speeds. So bodies stand still in a hit-pause (catching up
		# afterwards would make them jump), and slow motion takes fewer steps of the usual length.
		var still := on and hold_scale < 0.2
		if not get_tree().paused:
			PhysicsServer3D.set_active(not still)
		Engine.physics_ticks_per_second = 60 if still else roundi(60.0 * Engine.time_scale)
	_track_fps(real_dt)
	if get_tree().paused:
		return
	if rnd == null or state in ["menu", "rewards", "boot"]:
		if menu_stage and menu_stage.visible:
			_update_menu_stage(real_dt)
		return
	if state == "table" and scene == null:
		return
	if state == "intro":
		intro_t -= real_dt
		if intro_t <= 0.0:
			_begin_play()
	if scene:
		scene.tick(real_dt)
		cam.staged(real_dt)
		Sfx.listener = cam.global_position
		return
	# player input
	if state == "round" and ui.controls.enabled and not autoplay and player.status == "active":
		var m := ui.controls.sample()
		var f := cam.forward()
		var r := cam.right()
		var w := r * m.x + f * m.y
		player.input.x = w.x
		player.input.z = w.y
		if rnd.phase == "countdown":
			# nobody can run yet, so the buttons are for showing off
			for b in [["jump", "emote1"], ["dive", "emote2"], ["grab", "emote3"]]:
				var clip: String = G.data.look[b[1]]
				if ui.controls.get(b[0]) and not (b[0] == "grab" and player.fidget == clip):
					player.emote(clip)
			ui.controls.jump = false
			ui.controls.dive = false
		if ui.controls.emote > 0:
			player.emote(G.data.look["emote%d" % ui.controls.emote])
			ui.controls.emote = 0
		if ui.controls.jump:
			player.input.jump = true
			ui.controls.jump = false
		player.input.hold = ui.controls.jump_held
		if ui.controls.dive:
			player.input.dive = true
			ui.controls.dive = false
		player.input.grab = ui.controls.grab and rnd.phase != "countdown"
		var jc := ui.controls.joy_camera()
		if jc != Vector2.ZERO:
			cam.rotate_by(jc.x * 900 * real_dt, jc.y * 600 * real_dt)
	elif not autoplay:
		player.input.x = 0.0
		player.input.z = 0.0
		player.input.grab = false
	# countdown
	if state == "round" and rnd.phase == "countdown":
		var n := int(ceil(rnd.countdown))
		if n != last_count and n > 0 and n <= 3:
			last_count = n
			ui.big(str(n), Color.WHITE, 0.45, 150)
			Sfx.play("beep", null, 1.0, 0.0, [1.0, 1.26, 1.12, 1.0][n])
			cam.kick(-16.0)
			_buzz(15)
	# last seconds: ticking clock and faster music
	if state == "round" and rnd.phase == "play" and not show.out:
		var left: float = rnd.hud_status().time_left
		if left < 20.0 and not hurried:
			hurried = true
			Sfx.hurry(true)
		if left < 10.0 and int(left) != last_tick:
			last_tick = int(left)
			Sfx.play("tick", null, 0.8, 0.0, 1.0 if last_tick % 2 else 0.85)
			ui.bump(ui.timer_label.get_parent())
	# camera
	var tg: Contestant = player if spec == null or not is_instance_valid(spec) or spec.hidden_out else spec
	if tg.hidden_out or (tg == spec and tg.status != "active" and rnd.phase == "play" and rnd.alive_count() > 0):
		# the watched contestant left or is through: pick someone else
		spec_cycle(1)
		tg = spec if spec else player
	if state == "round" and (tg != cam_on or tg.teleports != cam_moves):
		cam.cut(tg.global_position, 0.0 if rnd.mode == "race" else null)
	cam_on = tg
	cam_moves = tg.teleports
	var v := tg.linear_velocity
	if tg.grounded or rnd.course.glide or cam.mode != "follow":
		cam.ground_y = tg.global_position.y
	cam.follow(real_dt, tg.global_position, false, Vector2(v.x, v.z).length() > 2.0 and tg.status == "active", v)
	cam.clear_lens(rnd.contestants, tg)
	rnd.kit.clear_view(cam.global_position, tg.global_position)
	stage.follow(cam.smooth)
	Sfx.listener = tg.global_position
	hud_t -= real_dt
	if hud_t <= 0.0 and state == "round":
		hud_t = 0.2
		ui.update_hud(rnd, show.idx, show.plan.size(), show.practice)

func _track_fps(dt: float) -> void:
	fps_frames += 1
	fps_t += dt
	if fps_t >= 1.0:
		var fps := int(round(fps_frames / fps_t))
		fps_t = 0.0
		fps_frames = 0
		ui.set_fps(fps)
		# auto quality: step down when a round runs slowly for several seconds
		if G.setting("quality") == "auto" and state == "round" and not get_tree().paused and not fast:
			slow_secs = slow_secs + 1 if fps < 40 else 0
			if slow_secs >= 4 and quality != "low":
				_set_quality("medium" if quality == "high" else "low")
				slow_secs = 0
				ui.toast("Graphics lowered for smoother play")
