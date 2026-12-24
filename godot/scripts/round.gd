class_name Round
extends Node3D
## One round: builds the course, runs the rules, and reports results.

signal went
signal player_qualified(c: Contestant)
signal player_eliminated(c: Contestant, at_end: bool)
signal over
signal ended
## Big message for the player (text, colour).
signal announce(text: String, color: Color)
## Something physical happened to the watched racer: "hit", "land", "bounce", "dive", "fall" (0..1).
signal jolted(kind: String, force: float)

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

const TEAM_NAMES := ["TRIANGLE", "CIRCLE"]

func setup(course_id: String, list: Array, tgt: int, final: bool, stg: Stage, auto := false) -> void:
	# a fresh order every round, so no rule can favour whoever happens to be first
	contestants = list.duplicate()
	contestants.shuffle()
	target = clampi(tgt, 1, list.size())
	is_final = final
	stage = stg
	autoplay = auto
	course = Courses.create(course_id)
	mode = course.mode
	name = "Round"

func build() -> void:
	Mats.world = Stage.world_of(Courses.INFO[course.id].get("mood", "day")) if Courses.INFO.has(course.id) else "lagoon"
	kit = Kit.new(self)
	course.kit = kit
	course.build(kit, self)
	Trim.dress(kit)
	if stage:
		stage.set_sea(course.sea_y)
		stage.set_end(course.finish_z)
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
	if mode == "team":
		# spawns alternate between the two sides
		for i in contestants.size():
			contestants[i].team = i % 2
			contestants[i].model.set_team("team_a" if i % 2 == 0 else "team_b")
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
		if not kit.winds.is_empty():
			c.wind = kit.wind_at(c.global_position)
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
	var before := c.hit_immune
	c.knock(Vector3(h.x * power, 3.0 + hit.hit_up * power * 0.7, h.y * power), sp > 3.0)
	if c == watch and before <= 0.0:
		jolt("hit", clampf(power / 15.0, 0.5, 1.0))

func jolt(kind: String, force: float) -> void:
	jolted.emit(kind, force)

func char_bump(a: Contestant, b: Contestant) -> void:
	var va := a.linear_velocity
	var vb := b.linear_velocity
	var rel := Vector2(va.x - vb.x, va.z - vb.z).length()
	if course.rings:
		_ring_bump(a, b, rel)
		return
	if rel < 7.0:
		_shove(a, b, rel)
		return
	var hitter := a
	var victim := b
	if Vector2(vb.x, vb.z).length() > Vector2(va.x, va.z).length():
		hitter = b
		victim = a
	if hitter.state != "dive" and rel < 10.0:
		_shove(a, b, rel)
		return
	var hv := Vector2(hitter.linear_velocity.x, hitter.linear_velocity.z).normalized()
	victim.knock(Vector3(hv.x * 5, 3.5, hv.y * 5), rel > 11.0)

## Rubber rings: both fly apart, the slower one further, and both stay on their feet.
func _ring_bump(a: Contestant, b: Contestant, rel: float) -> void:
	if rel < 1.5 or a.shove_cd > 0.0 or b.shove_cd > 0.0:
		return
	var d := b.global_position - a.global_position
	d.y = 0.0
	if d.length() < 0.05:
		return
	d = d.normalized()
	var ga := a.last_hv.dot(Vector2(d.x, d.z))          # how fast each one was going at the other
	var gb := -b.last_hv.dot(Vector2(d.x, d.z))
	var force := clampf(rel * 0.95 + 3.0, 5.0, 17.0)
	for pair in [[a, -d, gb - ga], [b, d, ga - gb]]:
		var c: Contestant = pair[0]
		c.shove_cd = 0.18
		var k: float = clampf(0.75 + pair[2] * 0.045, 0.4, 1.25)
		if c.state == "dive":
			k *= 0.5
		c.linear_velocity = pair[1] * force * k + Vector3(0, 2.4 * k, 0)
		c.model.kick(-3.0 * k)
	course.on_ring_bump(a, b, force)
	if watch and a.global_position.distance_to(watch.global_position) < 14.0:
		Fx.ring(a.global_position + d * 0.7, Color("fff4fb"), 1.0 + force * 0.06, 0.2)
	if a == watch or b == watch or force > 11.0:
		Sfx.play("bounce", a.global_position, clampf(force / 17.0, 0.35, 0.9), 0.08, 1.25)
	if a == watch or b == watch:
		jolt("hit", force / 24.0)

## Running into each other: both wobble and squeak, nobody loses control.
func _shove(a: Contestant, b: Contestant, rel: float) -> void:
	if rel < 2.5 or a.shove_cd > 0.0 or b.shove_cd > 0.0:
		return
	var d := b.global_position - a.global_position
	d.y = 0.0
	if d.length() < 0.05:
		return
	d = d.normalized()
	for pair in [[a, -d], [b, d]]:
		var c: Contestant = pair[0]
		var f: Vector3 = c.facing()
		c.shove_cd = 0.35
		var k: float = clampf(rel * 0.55, 1.2, 4.0)
		c.model.flop((pair[1].x * f.z - pair[1].z * f.x) * k, (pair[1].x * f.x + pair[1].z * f.z) * k)
		if c.state == "normal":
			c.linear_velocity += pair[1] * minf(rel * 0.22, 1.5)
	if a == watch or b == watch:
		Sfx.play("bump", a.global_position, clampf(rel / 9.0, 0.3, 0.7))

func on_tile(tile, c: Contestant) -> void:
	# floors only start crumbling once the round is live (not during intro/countdown)
	if phase == "play" or phase == "over":
		course.on_tile(tile, c)

func add_points(c: Contestant, n: int) -> void:
	if phase != "play" or c.status != "active":
		return
	c.score += n
	c.score_t = play_time
	if c == watch:
		# each star rings a little higher than the last
		Sfx.play("star", null, 0.9, 0.0, 1.0 + 0.05 * minf(c.score, 12))
		if c.is_player:
			announce.emit("+%d" % n, Color("ffd23f"))
	if c.score >= course.points_goal and qualified.size() < target:
		qualify(c)
		if not c.is_player:
			c.hide_out()

func respawn_spot(c: Contestant) -> Dictionary:
	if mode == "team":
		return course.spawns(contestants.size())[contestants.find(c)]
	if c.cp >= 0 and c.cp < course.checkpoints.size():
		var spots := []
		for i in 12:
			spots.append(Course.in_region(course.checkpoints[c.cp].spawn))
		return _free_spot(spots, c)
	return _free_spot(course.spawns(contestants.size()), c)

## The roomiest of these places, so nobody comes back on top of somebody else.
func _free_spot(spots: Array, c: Contestant) -> Dictionary:
	var best := {}
	var room := -1.0
	for s in spots:
		var near := 99.0
		for o in contestants:
			if o != c and not o.hidden_out:
				near = minf(near, o.global_position.distance_to(s.pos))
		if near > room:
			room = near
			best = s
	return best

## How far a racer has really got: somebody who is falling only counts from their last checkpoint.
func standing(c: Contestant) -> float:
	var far := course.progress(c)
	if c.fall_t > 0.0 or c.global_position.y < course.kill_y:
		var back := -999.0
		if c.cp >= 0 and c.cp < course.checkpoints.size():
			back = -course.checkpoints[c.cp].spawn.z[0]
		return minf(far, back)
	return far

func _rules(dt: float) -> void:
	var fell: Array = []
	var home: Array = []
	for c in contestants:
		if c.hidden_out or c.status == "eliminated":
			continue
		var p: Vector3 = c.global_position
		if p.y < course.kill_y and c.fall_t == 0.0:
			c.fall_t = 0.001
			c.stats.falls += 1
			if OS.has_environment("WOB_DEBUG"):
				print("FALL %s x=%.1f z=%.1f st=%s" % [c.display_name, p.x, p.z, c.state])
			if Mats.world == "alps":
				Fx.cloud(Vector3(p.x, course.sea_y + 1.6, p.z))
				Sfx.play("cloud", p)
			else:
				Fx.splash(Vector3(p.x, course.sea_y + 0.4, p.z), {"fair": Color("a4dcff"), "alps": Color("f4f9ff")}.get(Mats.world, Color("a8f4ee")))
				Sfx.play("splash", p)
			Sfx.voice("fall", c, 0.7 if c == watch else 0.45)
			if c == watch:
				jolt("fall", 1.0)
			if mode == "survival" and c.status == "active":
				fell.append(c)
				continue
		if c.fall_t > 0.0:
			c.fall_t += dt
			if c.fall_t > 0.8:
				c.fall_t = 0.0
				var s := respawn_spot(c)
				c.respawn(s.pos, s.yaw)
				if c.brain:
					c.brain.on_respawn(s.pos.z)
			continue
		if mode == "race" and c.status == "active" and phase == "play":
			# a checkpoint counts once you stand on it, not while you fly past
			if c.grounded:
				for i in range(c.cp + 1, course.checkpoints.size()):
					if course.checkpoints[i].test.call(p):
						c.cp = i
			if course.finish_test(p) and p.x > course.finish_area.x[0] - 5.0 and p.x < course.finish_area.x[1] + 5.0:
				home.append(c)
	# several can fall or finish in the same moment: the lowest is out first, the furthest is in first,
	# and there are never more or fewer places than promised
	fell.sort_custom(func(a, b): return a.global_position.y < b.global_position.y)
	for c in fell:
		if phase == "play" and alive_count() > target:
			eliminate(c)
	home.sort_custom(func(a, b): return course.progress(a) > course.progress(b))
	for c in home:
		if qualified.size() < target:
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
	elif mode == "points":
		if qualified.size() >= target or play_time >= course.duration:
			end()
	elif mode == "team":
		# a draw plays on until somebody paints one more tile
		if play_time >= course.duration and (course.counts[0] != course.counts[1] or play_time > course.duration + 15.0):
			end()
	elif alive_count() <= target or play_time >= course.duration:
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
	# qualified racers step out of the way: they still stand on the floor, but block nobody
	if phase == "play":
		c.collision_layer = 0
		c.collision_mask = Kit.L_WORLD | Kit.L_OBST
	if c.is_player:
		player_qualified.emit(c)
	elif watch and c.global_position.distance_to(watch.global_position) < 25:
		Sfx.play("ding", c.global_position, 0.6)
		Sfx.voice("yay", c, 0.5)
	Kit.cheer = minf(1.0, Kit.cheer + (1.0 if c.is_player else 0.35))
	if mode == "race" or mode == "points":
		Fx.confetti(c.global_position + Vector3(0, 1, 0), 14, 2.0)

func eliminate(c: Contestant, at_end := false) -> void:
	if c.status == "eliminated":
		return
	c.status = "eliminated"
	eliminated.append(c)
	c.release_grab()
	if c.grabbed_by:
		c.grabbed_by.release_grab()
	if not at_end:
		c.hide_out()
	else:
		c.sad = true
	if c.is_player:
		player_eliminated.emit(c, at_end)

## The player is through and does not want to watch: the places that are left go to whoever is ahead right now.
func finish_early() -> void:
	end(true)

func end(early := false) -> void:
	if phase == "over":
		return
	phase = "over"
	over_t = 0.0
	var left: Array = contestants.filter(func(c): return c.status == "active")
	if mode == "race":
		left.sort_custom(func(a, b): return standing(a) > standing(b))
		# Time is up: only finishers go through. A round nobody could finish still sends the leaders on,
		# otherwise the show would run out of players.
		var places := target if early else (1 if is_final else ceili(target / 2.0))
		for c in left:
			if qualified.size() < places:
				qualify(c)
		# last place goes out first, so the results list reads from best to worst
		left.reverse()
		for c in left:
			if c.status == "active":
				eliminate(c, true)
	elif mode == "points" or mode == "team":
		left.shuffle()
		var win := 0
		if mode == "team":
			win = randi() % 2 if course.counts[0] == course.counts[1] else (0 if course.counts[0] > course.counts[1] else 1)
			# the whole winning team goes through and the whole losing team is out
			target = left.filter(func(c): return c.team == win).size()
			announce.emit("%s TEAM WINS!" % TEAM_NAMES[win], G.COLORS[["team_a", "team_b"][win]])
		left.sort_custom(func(a, b):
			if mode == "team" and a.team != b.team:
				return a.team == win
			# same score: whoever got there first
			return a.score > b.score if a.score != b.score else a.score_t < b.score_t)
		for c in left:
			if qualified.size() < target:
				qualify(c)
				c.celebrate = true
		left.reverse()
		for c in left:
			if c.status == "active":
				eliminate(c, true)
	else:
		if is_final and left.size() > 1:
			# highest floor wins; on the same floor, whoever was knocked about less
			left.shuffle()
			left.sort_custom(func(a, b):
				if absf(a.global_position.y - b.global_position.y) > 2.0:
					return a.global_position.y > b.global_position.y
				return a.stats.knocks < b.stats.knocks)
			for i in range(left.size() - 1, 0, -1):
				eliminate(left[i], true)
			left = [left[0]]
		for c in left:
			c.status = "qualified"
			qualified.append(c)
			c.placement = qualified.size()
			c.celebrate = true
			if c.is_player:
				player_qualified.emit(c)
	over.emit()

## Status for the HUD.
func hud_status() -> Dictionary:
	if mode == "race":
		return {"kind": "race", "qualified": qualified.size(), "target": target, "time_left": maxf(0.0, course.time_limit - play_time)}
	if mode == "points":
		return {"kind": "points", "qualified": qualified.size(), "target": target, "score": watch.score if watch else 0, "goal": course.points_goal, "time_left": maxf(0.0, course.duration - play_time)}
	if mode == "team":
		return {"kind": "team", "counts": course.counts, "mine": watch.team if watch else 0, "time_left": maxf(0.0, course.duration - play_time)}
	return {"kind": "survival", "alive": alive_count(), "target": target, "time_left": maxf(0.0, course.duration - play_time)}
