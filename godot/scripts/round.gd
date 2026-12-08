class_name Round
extends Node3D
## One round: builds the course, runs the rules, and reports results.

signal went
signal player_qualified(c: Contestant)
signal player_eliminated(c: Contestant, at_end: bool)
signal over
signal ended

var course: Course
var kit: Kit
var contestants: Array = []
var target := 1
var is_final := false
var mode := "race"
var time := 0.0
var play_time := 0.0
var phase := "loading"
var countdown := 0.0
var qualified: Array = []
var eliminated: Array = []
var over_t := 0.0
var done := false
var player: Contestant
var autoplay := false
var watch: Contestant
var stage: Stage

func setup(course_id: String, list: Array, tgt: int, final: bool, stg: Stage, auto := false) -> void:
	contestants = list
	target = clampi(tgt, 1, list.size())
	is_final = final
	stage = stg
	autoplay = auto
	course = Courses.create(course_id)
	mode = course.mode
	name = "Round"

func build() -> void:
	kit = Kit.new(self)
	course.kit = kit
	course.build(kit, self)
	if stage:
		stage.set_sea(course.sea_y)
	var sp := course.spawns(contestants.size())
	for i in contestants.size():
		var c: Contestant = contestants[i]
		if c.get_parent():
			c.get_parent().remove_child(c)
		c.reset_state()
		c.collision_layer = Kit.L_CHAR
		c.collision_mask = Kit.L_WORLD | Kit.L_CHAR | Kit.L_OBST
		c.place(sp[i].pos, sp[i].yaw)
		add_child(c)
		c.round_ref = self
		c.celebrate = false
		c.sad = false
		c.brain = null if (c.is_player and not autoplay) else BotBrain.new(c, self, c.persona)
		if c.is_player:
			player = c
	kit.update(0.0, 1.0 / 60.0)

func release() -> void:
	for c in contestants:
		c.brain = null
		c.round_ref = null
		c.release_grab()
		c.grabbed_by = null
		if c.get_parent() == self:
			remove_child(c)

func start_countdown() -> void:
	phase = "countdown"
	countdown = 3.2

func _physics_process(dt: float) -> void:
	if phase == "loading":
		return
	time += dt
	if phase == "countdown":
		countdown -= dt
		if countdown <= 0.0:
			phase = "play"
			went.emit()
	elif phase == "play":
		play_time += dt
	var kt := kit_time()
	kit.update(kt, dt)
	course.update(kt, dt, self)
	var can_move := phase == "play" or phase == "over"
	for c in contestants:
		if c.hidden_out:
			continue
		if c.brain and can_move:
			c.brain.update(dt, kt)
		if not can_move:
			c.input.x = 0.0
			c.input.z = 0.0
			c.input.jump = false
			c.input.dive = false
	_rules(dt)

func kit_time() -> float:
	return play_time if course.freeze_until_go else time

func knock_from_hitter(c: Contestant, hit: Mover) -> void:
	var p := c.global_position
	var v := hit.velocity_at(p)
	var sp := v.length()
	if sp < 1.2:
		return
	var h := Vector2(v.x, v.z)
	if h.length() < 0.5:
		var hp := hit.global_position
		h = Vector2(p.x - hp.x, p.z - hp.z)
	h = h.normalized()
	var power := hit.hit_power * clampf(sp / 7.0, 0.6, 1.35)
	if OS.has_environment("WOB_DEBUG"):
		print("HIT %s y=%.2f z=%.1f gr=%s st=%s sp=%.1f mover=%s t=%.2f" % [c.display_name, p.y, p.z, c.grounded, c.state, sp, hit.global_position, time])
	c.knock(Vector3(h.x * power, 3.0 + hit.hit_up * power * 0.7, h.y * power), sp > 3.0)
	if c == watch and get_parent().has_method("shake"):
		get_parent().shake(0.35)

func char_bump(a: Contestant, b: Contestant) -> void:
	var va := a.linear_velocity
	var vb := b.linear_velocity
	var rel := Vector2(va.x - vb.x, va.z - vb.z).length()
	if rel < 7.0:
		return
	var hitter := a
	var victim := b
	if Vector2(vb.x, vb.z).length() > Vector2(va.x, va.z).length():
		hitter = b
		victim = a
	if hitter.state != "dive" and rel < 10.0:
		return
	var hv := Vector2(hitter.linear_velocity.x, hitter.linear_velocity.z).normalized()
	victim.knock(Vector3(hv.x * 5, 3.5, hv.y * 5), rel > 11.0)

func on_tile(tile, c: Contestant) -> void:
	# floors only start crumbling once the round is live (not during intro/countdown)
	if phase == "play" or phase == "over":
		course.on_tile(tile, c)

func respawn_spot(c: Contestant) -> Dictionary:
	if c.cp >= 0 and c.cp < course.checkpoints.size():
		return Course.in_region(course.checkpoints[c.cp].spawn)
	return course.spawns(1)[0]

func _rules(dt: float) -> void:
	for c in contestants:
		if c.hidden_out or c.status == "eliminated":
			continue
		var p: Vector3 = c.global_position
		if p.y < course.kill_y and c.fall_t == 0.0:
			c.fall_t = 0.001
			c.stats.falls += 1
			if OS.has_environment("WOB_DEBUG"):
				print("FALL %s x=%.1f z=%.1f st=%s" % [c.display_name, p.x, p.z, c.state])
			Fx.splash(Vector3(p.x, course.sea_y + 0.4, p.z))
			Sfx.play("splash", p)
			if mode == "survival" and c.status == "active":
				eliminate(c)
				continue
		if c.fall_t > 0.0:
			c.fall_t += dt
			if c.fall_t > 0.8:
				c.fall_t = 0.0
				var s := respawn_spot(c)
				c.respawn(s.pos, PI)
				if c.brain:
					c.brain.on_respawn(s.pos.z)
			continue
		if mode == "race" and c.status == "active" and phase == "play":
			for i in range(c.cp + 1, course.checkpoints.size()):
				if course.checkpoints[i].test.call(p):
					c.cp = i
			if course.finish_test(p):
				qualify(c)

	if phase == "over":
		over_t += dt
		if over_t > 2.8 and not done:
			done = true
			ended.emit()
		return
	if phase != "play":
		return
	if mode == "race":
		if qualified.size() >= target or play_time >= course.time_limit:
			end()
	else:
		if alive_count() <= target or play_time >= course.duration:
			end()

func alive_count() -> int:
	var n := 0
	for c in contestants:
		if c.status == "active":
			n += 1
	return n

func qualify(c: Contestant) -> void:
	if c.status != "active":
		return
	c.status = "qualified"
	c.placement = qualified.size() + 1
	qualified.append(c)
	if c.grabbed_by:
		c.grabbed_by.release_grab()
	c.release_grab()
	if c.is_player:
		player_qualified.emit(c)
	elif watch and c.global_position.distance_to(watch.global_position) < 25:
		Sfx.play("ding", c.global_position, 0.6)
	if mode == "race":
		Fx.confetti(c.global_position + Vector3(0, 1, 0), 14, 2.0)

func eliminate(c: Contestant, at_end := false) -> void:
	if c.status == "eliminated":
		return
	c.status = "eliminated"
	eliminated.append(c)
	if not at_end:
		c.hide_out()
	else:
		c.sad = true
	if c.is_player:
		player_eliminated.emit(c, at_end)

func end() -> void:
	if phase == "over":
		return
	phase = "over"
	over_t = 0.0
	var left: Array = contestants.filter(func(c): return c.status == "active")
	if mode == "race":
		if is_final and qualified.is_empty() and not left.is_empty():
			left.sort_custom(func(a, b): return course.progress(a) > course.progress(b))
			qualify(left[0])
		for c in contestants:
			if c.status == "active":
				eliminate(c, true)
	else:
		if is_final and left.size() > 1:
			left.sort_custom(func(a, b): return a.global_position.y > b.global_position.y)
			for i in range(1, left.size()):
				eliminate(left[i], true)
			left = [left[0]]
		for c in left:
			c.status = "qualified"
			qualified.append(c)
			c.celebrate = true
			if c.is_player:
				player_qualified.emit(c)
	over.emit()

## Status for the HUD.
func hud_status() -> Dictionary:
	if mode == "race":
		return {"kind": "race", "qualified": qualified.size(), "target": target, "time_left": maxf(0.0, course.time_limit - play_time)}
	return {"kind": "survival", "alive": alive_count(), "target": target, "time_left": maxf(0.0, course.duration - play_time)}
