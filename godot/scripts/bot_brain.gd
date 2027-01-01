class_name BotBrain
extends RefCounted
## AI for one bot: follows the course's navigation path, reads hazards ahead of time,
## jumps gaps, waits for moving platforms, gets unstuck and grabs rivals.
##
## Nav node keys: p (Vector3) or pf (Callable(t, brain) -> Vector3), w (lateral spread),
## lanes (Array of x), jump, jump_dist, wait (Callable(brain, t) -> bool), wait_dist,
## speed, reach, final. A branch is { "choose": [[nodes], [nodes]], "weights": [...] }.

const TAUS := [0.1, 0.2, 0.3, 0.4, 0.5, 0.65, 0.8]

var c: Contestant
var round_ref
var course: Course
var p: Dictionary
var path: Array = []
var xs: Array = []
var idx := 0
var think_t := randf() * 0.1
var decision := "go"
var reckless_t := 0.0
var jumped_idx := -1
var best_prog := -INF
var stuck_t := 0.0
var unstick_t := 0.0
var unstick_dir := 1.0
var grab_t := 0.0
var wander_ph := randf() * 10.0
var retarget_t := 0.0
var target = null
var memo := {}
static var trace := Vector2.ZERO

static func gauss() -> float:
	return (randf() + randf() + randf() - 1.5) / 1.5

func _init(contestant: Contestant, rnd, persona: Dictionary) -> void:
	c = contestant
	round_ref = rnd
	course = rnd.course
	p = persona
	if not course.nav.is_empty():
		resolve_path()

func resolve_path() -> void:
	path = []
	_walk(course.nav)
	xs = []
	var lane = null
	var lane_src = null
	for n in path:
		if n.has("lanes"):
			# keep the same lane through a section so bots do not cut across obstacles
			if lane_src == null or not n.lanes.has(lane) or lane_src != n.lanes:
				lane = n.lanes.pick_random()
			lane_src = n.lanes
			xs.append(float(lane) + gauss() * 0.4)
		else:
			var px: float = n.p.x if n.has("p") else 0.0
			xs.append(px + gauss() * n.get("w", 0.0) * (0.5 + p.wobble * 0.5))

func _walk(list: Array) -> void:
	for n in list:
		if n.has("choose"):
			var w: Array = n.get("weights", [])
			if w.is_empty():
				for _i in n.choose.size():
					w.append(1.0)
			var total := 0.0
			for x in w:
				total += x
			var r := randf() * total
			var k := 0
			while k < w.size():
				r -= w[k]
				if r <= 0:
					break
				k += 1
			_walk(n.choose[mini(k, n.choose.size() - 1)])
		else:
			path.append(n)

func node_pos(n: Dictionary, t: float) -> Vector3:
	return n.pf.call(t, self) if n.has("pf") else n.p

func on_respawn(z: float) -> void:
	if path.is_empty():
		return
	var i := 0
	var t: float = round_ref.kit_time()
	while i < path.size() - 1 and node_pos(path[i], t).z > z + 0.5:
		i += 1
	idx = i
	jumped_idx = -1
	stuck_t = 0.0
	best_prog = -INF

func ground_at(pt: Vector3, depth := 3.5) -> bool:
	var space: PhysicsDirectSpaceState3D = c.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(pt + Vector3(0, 0.2, 0), pt + Vector3(0, -depth, 0), Kit.L_WORLD | Kit.L_OBST)
	return not space.intersect_ray(q).is_empty()

func hazard_check(pos: Vector3, dir: Vector2, speed: float, t: float) -> Dictionary:
	var threat := -1.0
	var jumpable := false
	for h in course.kit.hazards:
		if h.no_jump or h.get("static", false):
			continue
		var ctr: Vector3 = h.center
		if Vector2(ctr.x - pos.x, ctr.z - pos.z).length() > h.radius + 6:
			continue
		for tau in TAUS:
			var q: Vector3 = pos + Vector3(dir.x, 0, dir.y) * speed * tau
			if Kit.occupies(h, q, t + tau, 0.65):
				if threat < 0 or tau < threat:
					threat = tau
					jumpable = h.jumpable
				break
	return {"t": threat, "jumpable": jumpable}

func spot_safe(pt: Vector3, t: float, horizon := 0.8) -> bool:
	for h in course.kit.hazards:
		if h.jumpable or h.no_jump:
			continue
		var ctr: Vector3 = h.center
		if Vector2(ctr.x - pt.x, ctr.z - pt.z).length() > h.radius + 4:
			continue
		for tau in TAUS:
			if tau > horizon:
				break
			if Kit.occupies(h, pt, t + tau, 0.7):
				return false
	return true

## Is a hazard that punishes jumping (a high bar) about to pass over this spot?
func high_threat(pt: Vector3, t: float) -> bool:
	for h in course.kit.hazards:
		if not h.no_jump:
			continue
		for tau in [0.15, 0.3, 0.45, 0.6]:
			if Kit.occupies(h, pt + Vector3(0, 1.6, 0), t + tau, 0.5):
				return true
	return false

func jump() -> bool:
	if not c.grounded and c.coyote <= 0.0:
		return false
	if randf() < p.mistake * 0.5:
		return false
	c.input.jump = true
	if idx < path.size() and path[idx].get("jump", false):
		var np := node_pos(path[idx], round_ref.kit_time())
		if c.global_position.z - np.z < path[idx].get("jump_dist", 1.2) + 1.0:
			jumped_idx = idx
	return true

func update(dt: float, t: float) -> void:
	var inp := c.input
	if c.state == "tumble":
		inp.x = 0.0
		inp.z = 0.0
		inp.grab = false
		return
	think_t -= dt
	reckless_t -= dt
	var think := think_t <= 0.0
	if think:
		think_t = 0.09 + randf() * 0.04
	var m := Vector2.ZERO
	if c.status == "qualified":
		m = idle_around(dt, course.finish_area)
		c.celebrate = m.length() < 0.1
	elif course.custom_ai:
		m = course.bot_think(self, dt, t, think)
	else:
		m = race_think(dt, t, think)

	if course.action != "":
		inp.grab = false              # the course gives this button its own meaning and asks its bots itself
	elif grab_t > 0.0:
		grab_t -= dt
		inp.grab = grab_t > 0.0
	elif think and p.aggression > 0.05 and c.status == "active" and randf() < p.aggression * 0.06:
		var f := c.facing()
		var pos := c.global_position
		for o in round_ref.contestants:
			if o == c or c.is_mate(o) or o.hidden_out or o.status != "active":
				continue
			var d3: Vector3 = o.global_position - pos
			var d := Vector2(d3.x, d3.z).length()
			if d < 1.4 and d > 0.01 and (d3.x * f.x + d3.z * f.z) / d > 0.2:
				grab_t = randf_range(0.5, 1.6)
				break
	else:
		inp.grab = false
	if think and c.crew and c.five_cd <= 0.0 and c.grounded and c.state == "normal" and c.status == "active" and randf() < 0.05:
		var pal := c.mate_near(1.9)
		if pal and pal.five_cd <= 0.0 and pal.grounded and pal.state == "normal" and pal.grab_target == null:
			c.high_five(pal)
	if think and c.grabbed_by and randf() < 0.1 + 0.25 * p.skill:
		inp.jump = true          # wriggle free
	inp.x = m.x
	inp.z = m.y

func idle_around(dt: float, area: Dictionary) -> Vector2:
	var pos := c.global_position
	retarget_t -= dt
	if not (target is Vector2) or retarget_t <= 0.0:
		retarget_t = randf_range(2, 5)
		if area.is_empty():
			target = Vector2(pos.x, pos.z)
		else:
			target = Vector2(randf_range(area.x[0], area.x[1]), randf_range(area.z[0], area.z[1]))
	var d: Vector2 = target - Vector2(pos.x, pos.z)
	if d.length() < 0.8:
		return Vector2.ZERO
	return d.normalized() * 0.5

## Move toward a point with an optional throttle (used by custom survival AI).
func seek(x: float, z: float, throttle := 1.0) -> Vector2:
	var pos := c.global_position
	var d := Vector2(x - pos.x, z - pos.z)
	if d.length() < 0.3:
		return Vector2.ZERO
	return d.normalized() * throttle * minf(1.0, d.length() / 1.2 + 0.3)

## For rounds with their own AI: hops over a hole in the floor and over a low bar that is about to arrive.
func hop(m: Vector2, t: float) -> void:
	if not c.grounded:
		return
	var pos := c.global_position
	var hz := hazard_check(pos, m.normalized() if m.length() > 0.1 else Vector2.ZERO, 8.0 * m.length(), t)
	if hz.t >= 0.0 and hz.jumpable and hz.t < maxf(0.12, 0.27 + gauss() * (1.0 - p.skill) * 0.2):
		jump()
		return
	var v := Vector2(c.linear_velocity.x - c.ground_vel.x, c.linear_velocity.z - c.ground_vel.z)
	if v.length() > 2.5 and m.length() > 0.2:
		var a := pos + Vector3(v.x, 0, v.y).normalized() * 1.05
		a.y -= 0.85
		if not ground_at(a) and randf() > p.mistake:
			jump()

func race_think(dt: float, t: float, think: bool) -> Vector2:
	var pos := c.global_position
	while idx < path.size() - 1:
		var n0: Dictionary = path[idx]
		var np0 := node_pos(n0, t)
		var passed: bool = pos.z < np0.z + n0.get("reach", 0.5) and pos.y > np0.y - 2.5
		# a jump node is cleared by jumping at it, by being past it in the air, or by being well past it
		if n0.get("jump", false) and jumped_idx != idx and c.grounded and not (pos.z < np0.z - 1.5):
			break
		if not passed:
			break
		idx += 1
	var n: Dictionary = path[idx]
	var np := node_pos(n, t)
	if trace != Vector2.ZERO and think and c.cid < 4 and pos.z < trace.x and pos.z > trace.y:
		print("TR %d t=%.2f pos=(%.2f,%.2f,%.2f) v=%s idx=%d node=%s gr=%s st=%s dec=%s" % [c.cid, t, pos.x, pos.y, pos.z, c.linear_velocity.snapped(Vector3.ONE * 0.1), idx, np.snapped(Vector3.ONE * 0.1), c.grounded, c.state, decision])
	var tx: float = np.x if n.has("pf") else xs[idx] + sin(t * 0.7 + wander_ph) * p.wobble * minf(1.0, n.get("w", 0.0)) * 0.8
	var dir := Vector2(tx - pos.x, np.z - pos.z)
	var dist := dir.length()
	if dist < 2.5 and idx < path.size() - 1 and not n.get("jump", false) and not n.has("wait"):
		var nn: Dictionary = path[idx + 1]
		var nnp := node_pos(nn, t)
		var nx: float = nnp.x if nn.has("pf") else xs[idx + 1]
		var b := Vector2(nx - pos.x, nnp.z - pos.z).normalized()
		var k := 1.0 - dist / 2.5
		dir = (dir / maxf(dist, 0.001)) * (1.0 - k) + b * k
		dist = dir.length()
	if dist < 1e-3:
		dir = Vector2(0, -1)
		dist = 1.0
	dir /= dist
	var throttle: float = p.speed * n.get("speed", 1.0)
	if n.get("final", false) or not c.grounded:
		throttle = p.speed

	var waiting := false
	if n.has("wait"):
		var d := Vector2(np.x - pos.x, np.z - pos.z).length()
		if d < n.get("wait_dist", 2.2) and n.wait.call(self, t):
			waiting = true
			throttle = 0.0

	if n.get("jump", false) and not waiting and jumped_idx != idx:
		var ahead := pos.z - np.z
		if ahead < n.get("jump_dist", 1.2) and c.grounded:
			if randf() > p.mistake * 0.6 or ahead < 0.2:
				if jump():
					jumped_idx = idx

	if think:
		var sp := 8.2 * maxf(0.4, throttle)
		var hz := hazard_check(pos, dir, sp, t)
		decision = "go"
		if hz.t >= 0.0 and reckless_t <= 0.0:
			if hz.jumpable:
				var window: float = 0.22 + gauss() * (1.0 - p.skill) * 0.25
				if hz.t <= maxf(0.1, window):
					decision = "jump"
			else:
				if spot_safe(pos, t):
					if randf() < p.caution + 0.3:
						decision = "stop"
					elif randf() < p.mistake:
						reckless_t = 0.6
				else:
					var back := pos - Vector3(dir.x, 0, dir.y) * 1.6
					decision = "back" if spot_safe(back, t, 0.6) else "go"
		if c.grounded and throttle > 0.2:
			var v := c.linear_velocity
			var hs := Vector2(v.x, v.z).length()
			if hs > 2.5:
				var a := pos + Vector3(v.x / hs, 0, v.z / hs) * 1.05
				a.y -= 0.85
				if not ground_at(a) and randf() > p.mistake:
					decision = "jump"
		var prog := -pos.z
		if prog > best_prog + 0.4:
			best_prog = prog
			stuck_t = 0.0
		elif not waiting and decision != "stop":
			stuck_t += 0.1
		if stuck_t > 2.6 and unstick_t <= 0.0:
			unstick_t = 0.7
			unstick_dir = -1.0 if randf() < 0.5 else 1.0
			stuck_t = 1.2
			jump()
			if randf() < 0.5:
				xs[idx] = (n.p.x if n.has("p") else pos.x) + gauss() * n.get("w", 1.0)
		if c.grounded and n.get("final", false) and Vector2(np.x - pos.x, np.z - pos.z).length() < 5 and randf() < p.dive * 0.5:
			c.input.dive = true

	if unstick_t > 0.0:
		unstick_t -= dt
		dir = dir * 0.3 + Vector2(-dir.y, dir.x) * unstick_dir
	if decision == "jump":
		if not high_threat(pos, t):
			jump()
		decision = "go"
	if decision == "stop":
		throttle = 0.0
	elif decision == "back":
		dir = -dir
		throttle = 0.7
	var out := dir * throttle
	# narrow paths (logs, beams): hold the line laterally instead of aiming at a far node
	if c.grounded and n.get("w", 1.0) < 0.3 and absf(np.z - pos.z) > 3.0 and throttle > 0.0:
		out.x += clampf((tx - pos.x) * 0.9, -0.6, 0.6)
	# cancel the drift of moving floors (rolling logs, conveyors) sideways to our heading
	if c.grounded and c.ground_vel.length_squared() > 0.04 and throttle > 0.0:
		var g := Vector2(c.ground_vel.x, c.ground_vel.z) / 8.2
		var fwd := dir
		var side := g - fwd * g.dot(fwd)
		out -= side * (0.6 + 0.6 * p.skill)
	return out
