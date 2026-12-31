extends Node3D
## Costumes and emotes: everything loads, takes its colour, swings without flying off, and the player's choice is used.
##   godot --headless --fixed-fps 60 --path . res://tests/skins_test.tscn

var failed := 0

func _ok(what: String, good: bool, note := "") -> void:
	if not good:
		failed += 1
	print("%s %s %s" % ["ok  " if good else "FAIL", what, note])

func _ready() -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1, 6)
	add_child(cam)
	cam.current = true
	_items()
	for s in G.SKINS:
		if s.id != "classic":
			await _costume(s.id)
	_bots()
	_news()
	await _choice()
	_controls()
	print("SKINS TEST ", "PASS" if failed == 0 else "FAIL (%d)" % failed)
	get_tree().quit(failed)

func _items() -> void:
	var ids := {}
	for it in G.all_items():
		_ok_quiet("double id " + it.id, not ids.has(it.id) or it.id == "none")
		ids[it.id] = true
	for s in G.SKINS:
		_ok_quiet("no picture for " + s.id, UIKit.portrait("skin_" + s.id) != null)
	for e in G.EMOTES:
		_ok_quiet("no picture for " + e.id, UIKit.portrait("emote_" + e.id) != null)
	for list in [["hat_", G.HATS], ["extra_", G.ACCESSORIES], ["pattern_", G.PATTERNS]]:
		for it in list[1]:
			_ok_quiet("no picture for " + it.id, it.id == "none" or UIKit.portrait(list[0] + it.id) != null)
	for slot in ["emote1", "emote2", "emote3", "emote4", "cheer"]:
		var it: Array = G.EMOTES.filter(func(e): return e.id == G.DEFAULT_LOOK[slot])
		_ok_quiet("%s is locked at the start" % slot, it.size() == 1 and G.is_unlocked(it[0], {"level": 1}))
	_ok("%d skins, %d emotes: names, pictures, unlocks" % [G.SKINS.size(), G.EMOTES.size()], true)

func _ok_quiet(what: String, good: bool) -> void:
	if not good:
		_ok(what, false)

func _costume(id: String) -> void:
	for hq in [true, false]:
		var m := MascotModel.new({"skin": id, "suit": "pink"}, hq)
		add_child(m)
		_ok_quiet("%s did not load" % id, m.skin == id)
		for e in G.EMOTES:
			_ok_quiet("%s has no %s" % [id, e.id], m.player.has_animation(e.id) and m.player.get_animation(e.id).loop_mode == Animation.LOOP_LINEAR)
		var a: Material = m.mesh.get_active_material(0)
		m.set_look({"skin": id, "suit": "teal"})
		_ok_quiet("%s does not change colour" % id, a != m.mesh.get_active_material(0))
		m.free()
	# thrown about: starts, stops, turns, jumps
	var m := MascotModel.new({"skin": id}, false)
	add_child(m)
	var most := 0.0
	var moved := 0.0
	var rest := {}
	var held := true
	for i in 420:
		var t := i / 60.0
		var fast := fmod(t, 2.0) < 1.0
		m.position.x += (8.0 if fast else 0.0) / 60.0 * (1.0 if int(t / 2.0) % 2 == 0 else -1.0)
		m.position.y = 0.85 + maxf(0.0, sin(t * 5.0)) * 1.5
		m.rotation.y = PI / 2 * (1.0 if int(t / 2.0) % 2 == 0 else -1.0)
		if i == 300:
			m.position += Vector3(0, 30, -40)                 # put somewhere else, like after a fall
		m.animate(1.0 / 60.0, {"speed": 8.0 if fast else 0.0, "grounded": m.position.y < 0.9, "vy": 0.0})
		for l in m.loose:
			var pose := m.skeleton.get_bone_global_pose(l.bone)
			held = held and pose.is_finite()
			if l.own:
				var off: float = m.skeleton.get_bone_rest(l.bone).basis.get_rotation_quaternion().angle_to(m.skeleton.get_bone_pose_rotation(l.bone))
				var limit: float = (l.how[3] + (0.45 if l.wing != 0.0 else 0.0)) * 1.4       # a squashed body bends the angle a little
				held = held and off <= limit
				most = maxf(most, off / limit)
			if rest.has(l.bone):
				moved = maxf(moved, rest[l.bone].angle_to(m.skeleton.get_bone_pose_rotation(l.bone)))
			else:
				rest[l.bone] = m.skeleton.get_bone_pose_rotation(l.bone)
	_ok("%s: %d loose parts" % [id, m.loose.size()], held and moved > 0.04 and not m.loose.is_empty(), "swing up to %.0f degrees, %.0f %% of the limit" % [rad_to_deg(moved), most * 100])
	m.free()
	await get_tree().process_frame

func _bots() -> void:
	var skins := {}
	var good := true
	var sporty := 0
	for i in 4000:
		var look := G.random_look()
		skins[look.skin] = skins.get(look.skin, 0) + 1
		if look.skin in G.SPORTS or [look.hat, look.accessory, look.pattern].any(func(x): return G.SPORT_WEAR.values().any(func(l): return x in l)):
			sporty += 1
		good = good and G.EMOTES.any(func(e): return e.id == look.cheer) and not (look.skin == "dino" and look.suit == "suit_green")
	_ok("rivals wear every costume", good and skins.size() == G.SKINS.size(), str(skins))
	_ok("most rivals wear sports gear", sporty > 3200 and sporty < 3900, "%d of 4000" % sporty)

## Somebody who played before the sports line came finds it marked as new, once.
func _news() -> void:
	var was: Dictionary = G.data.duplicate(true)
	G.data.progress.shows = 5
	G.data.progress.level = 10
	G.data.fresh = []
	G.data.wardrobe = 0
	G.write_save()
	G.load_save()
	var first: Array = G.data.fresh.duplicate()
	_ok("older saves: the sports line is marked as new", "racer" in first and "fencer" in first and "racing" in first and not "keeper" in first and not "titan" in first, "%d things" % first.size())
	G.data.fresh = []
	G.data.wardrobe = 1
	G.write_save()
	G.load_save()
	_ok("and only once", G.data.fresh.is_empty())
	G.data = was
	G.write_save()

func _choice() -> void:
	var c := Contestant.new()
	var look: Dictionary = G.DEFAULT_LOOK.duplicate()
	look.cheer = "Rocket"
	look.skin = "octopus"
	c.setup(0, "Test", look, true)
	add_child(c)
	await get_tree().process_frame
	_ok("the winner move is the chosen one", c.model.happy == "Rocket", c.model.happy)
	c.queue_free()

func _controls() -> void:
	var t := TouchControls.new()
	t.show_touch = true
	add_child(t)
	t.show_touch = true
	t.set_anchors_preset(Control.PRESET_TOP_LEFT)
	t.size = Vector2(1280, 720)
	for lefty in [false, true]:
		for k in [0.8, 1.0, 1.3]:
			t.lefty = lefty
			t.scale_k = k
			t.reset()
			t._press("emote", true)
			t._layout()
			var clear := true
			var names: Array = t.buttons.keys()
			for i in names.size():
				var a: Rect2 = t.buttons[names[i]].rect
				clear = clear and Rect2(0, 0, 1280, 720).encloses(a)
				for j in i:
					var b: Rect2 = t.buttons[names[j]].rect
					clear = clear and a.get_center().distance_to(b.get_center()) > (a.size.x + b.size.x) * 0.5
			_ok_quiet("buttons overlap or leave the screen (left-handed %s, size %.1f)" % [lefty, k], clear)
			t._press("emote3", true)
			_ok_quiet("a bubble picks its emote", t.emote == 3 and t.wheel_t <= 0.0)
	t._layout()
	_ok_quiet("closed bubbles cannot be hit", t._button_at(t.buttons.emote2.rect.get_center()) != "emote2")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_4
	key.pressed = true
	t.emote = 0
	t.enabled = true
	t._input(key)
	_ok("emote button, bubbles and keys", t.emote == 4)
	t.free()
