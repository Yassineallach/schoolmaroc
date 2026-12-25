extends Node3D
## Picture sheets of the playable character: every move, hat, extra, pattern and costume colour.
##   godot --path . --rendering-driver opengl3 res://tests/look_test.tscn -- <out_dir>

var stage: Stage
var cam: Camera3D
var out := "/tmp"
var row: Array = []
var only := ""

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	only = args[1] if args.size() > 1 else ""
	stage = Stage.new()
	add_child(stage)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	floor_mesh.mesh = pm
	floor_mesh.material_override = Mats.mat(Color("ffe3f1"), 0.6)
	add_child(floor_mesh)
	cam = Camera3D.new()
	cam.fov = 30
	add_child(cam)
	cam.current = true
	var moves := [
		{"n": "Idle"}, {"n": "Walk", "speed": 2.0}, {"n": "Run", "speed": 8.0}, {"n": "Jump", "grounded": false, "vy": 6.0}, {"n": "Fall", "grounded": false, "vy": -4.0},
		{"n": "Dive", "state": "dive", "grounded": false}, {"n": "Get up", "state": "getup"}, {"n": "Stun", "state": "stun"}, {"n": "Tumble", "state": "tumble"},
		{"n": "Grab", "grabbing": true}, {"n": "Pull", "grabbing": true, "speed": 4.0}, {"n": "Happy", "celebrate": true}, {"n": "Sad", "sad": true},
		{"n": "Slide", "state": "dive"}, {"n": "Climb", "state": "climb"}, {"n": "Stretch", "fidget": "Stretch"}, {"n": "Ready", "fidget": "Ready"}]
	for skin in ["classic", "dino"]:
		var looks := []
		for m in moves:
			looks.append({"skin": skin})
		await _sheet("moves_" + skin, looks, moves, 0.5, 1.6)
	await _sheet("hats", G.HATS.map(func(h): return {"hat": h.id}), [], 0.35)
	await _sheet("extras", G.ACCESSORIES.map(func(h): return {"accessory": h.id}), [], 0.5)
	await _sheet("extras_back", G.ACCESSORIES.map(func(h): return {"accessory": h.id}), [], 2.6)
	await _sheet("patterns", G.PATTERNS.map(func(p): return {"upper": "pink", "lower": "purple", "pattern": p.id, "lower_pattern": p.id}), [], 0.35)
	await _sheet("suits", G.COLOR_ITEMS.map(func(c): return {"skin": "dino", "suit": c.id}), [], 0.35)
	var costumes: Array = MascotModel.COSTUMES.keys().map(func(c): return {"skin": c})
	for v in [["front", 0.5], ["side", 1.57], ["back", 2.7]]:
		await _sheet("costumes_" + v[0], costumes, [], v[1], 0.3, 4, true)
	await _sheet("costumes_run", costumes, range(8).map(func(_i): return {"speed": 8.0}), 0.9, 0.7, 4)
	await _sheet("costumes_dyed", costumes.map(func(c): return c.merged({"suit": ["hotpink", "teal", "yellow", "sky", "purple", "red", "orange", "white"].pick_random(), "upper": ["pink", "sky", "white", "green"].pick_random()})), [], 0.4, 0.3, 4)
	await _sheet("emotes", G.EMOTES.map(func(e): return {"skin": {"Wave": "dino", "Dance": "octopus", "Victory": "bumble", "Twirl": "axolotl", "Giggle": "toadstool", "Drums": "cactus", "Flex": "shark", "Nap": "dino", "Backflip": "diver", "Rocket": "toucan"}[e.id], "suit": "purple" if e.id == "Nap" else "suit_green"}),
		G.EMOTES.map(func(e): return {"fidget": e.id}), 0.4, 1.1, 5, true)
	var prizes: Array = [{"hat": "laurel", "pattern_color": "red"}, {"hat": "tiara", "upper": "lilac", "lower": "lilac"}, {"hat": "beacon", "upper": "sky", "lower": "sky"}, {"accessory": "sash"},
		{"accessory": "banner", "upper": "yellow", "lower": "yellow"}, {"accessory": "rosette", "upper": "mint", "lower": "mint"}, {"pattern": "argyle", "lower_pattern": "argyle", "upper": "teal", "lower": "teal"}, {"skin": "peacock"}]
	await _sheet("prizes_front", prizes, [], 0.4, 0.3, 4, true)
	await _sheet("prizes_back", prizes, [], 2.7, 0.3, 4, true)
	await _sheet("rivals", League.RIVALS.map(func(r): return League.look(r)), [], 0.4, 0.3, 4, true)
	await _sheet("bots", range(24).map(func(_i): return G.random_look()), [], 0.35)
	get_tree().quit()

func _sheet(title: String, looks: Array, moves: Array, turn: float, seconds := 0.3, per_row := 0, fine := false) -> void:
	if only != "" and not title.begins_with(only):
		return
	for m in row:
		m.queue_free()
	row = []
	var per := per_row if per_row else (7 if looks.size() <= 21 else 10)
	var rows := ceili(looks.size() / float(per))
	for i in looks.size():
		var m := MascotModel.new(looks[i], fine)
		m.position = Vector3((i % per - (per - 1) / 2.0) * 1.9, 0.85, -(i / per) * 3.4)
		m.rotation.y = turn
		add_child(m)
		row.append(m)
	cam.position = Vector3(0, 2.5 + rows * 1.6, 2.0 + per * 1.55)
	cam.look_at(Vector3(0, 0.8, -(rows - 1) * 1.7))
	if per_row:
		for i in row.size():
			row[i].position = Vector3((i % per - (per - 1) / 2.0) * 2.0, 0.85 + (1 - i / per) * (2.15 if per <= 4 else 2.7), 0)
		cam.position = Vector3(0, 2.6 if per <= 4 else 3.1, 2.35 * per)
		cam.look_at(Vector3(0, 1.95 if per <= 4 else 2.35, 0))
	var steps := int(seconds * 30)
	for s in steps:
		for i in row.size():
			var st: Dictionary = moves[i].duplicate() if i < moves.size() else {}
			# one-shots start late so the picture catches them half way
			if st.get("state", "") in ["dive", "getup", "stun", "climb"] and s < steps - {"dive": 9, "getup": 4, "stun": 6, "climb": 6}[st.state]:
				st = {} if st.state != "getup" else {"state": "dive"}
			row[i].animate(1.0 / 30.0, st)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, title])
	print("sheet ", title)
