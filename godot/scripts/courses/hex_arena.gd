class_name HexArena
extends RefCounted
## Hexagon floors that crumble a moment after being stepped on. One MultiMesh per layer.

const SIZE := 1.62 # layout circumradius (includes a hairline gap)
const TILE_R := 1.56

var layers: Array = []
var tiles: Array = []
var shake := 0.5
var radius := 0.0
var dirty := {}

func _init(k: Kit, layer_ys: Array, rings := 6, colors: Array = [], shake_time := 0.5) -> void:
	shake = shake_time
	var mesh := CylinderMesh.new()
	mesh.top_radius = TILE_R
	mesh.bottom_radius = TILE_R * 0.92
	mesh.height = 0.8
	mesh.radial_segments = 6
	mesh.rings = 1
	var hull := PackedVector3Array()
	for i in 6:
		var a := TAU * i / 6.0
		hull.append(Vector3(sin(a) * TILE_R, 0.4, cos(a) * TILE_R))
		hull.append(Vector3(sin(a) * TILE_R, -0.4, cos(a) * TILE_R))
	var shape := ConvexPolygonShape3D.new()
	shape.points = hull
	var coords := []
	for q in range(-rings, rings + 1):
		for r in range(maxi(-rings, -q - rings), mini(rings, -q + rings) + 1):
			coords.append(Vector2i(q, r))
	for li in layer_ys.size():
		var y: float = layer_ys[li]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = coords.size()
		var base: Color = colors[li % colors.size()]
		var map := {}
		var layer := {"y": y, "mm": mm, "tiles": [], "base": base, "map": map}
		for i in coords.size():
			var q: int = coords[i].x
			var r: int = coords[i].y
			var x := sqrt(3.0) * SIZE * (q + r / 2.0)
			var z := 1.5 * SIZE * r
			var ring := maxi(absi(q), maxi(absi(r), absi(-q - r)))
			var col := base
			col.v = clampf(col.v + ((q * 7 + r * 3) % 3) * 0.03 - (ring % 2) * 0.06, 0, 1)
			mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, y, z)))
			mm.set_instance_color(i, col)
			var body := StaticBody3D.new()
			body.collision_layer = Kit.L_WORLD
			body.collision_mask = 0
			body.position = Vector3(x, y, z)
			var cs := CollisionShape3D.new()
			cs.shape = shape
			body.add_child(cs)
			k.root.add_child(body)
			var tile := {"layer": li, "idx": i, "x": x, "y": y, "z": z, "q": q, "r": r, "ring": ring, "state": "idle", "t": 0.0, "col": col, "cs": cs, "neighbors": []}
			body.set_meta("tile", tile)
			layer.tiles.append(tile)
			tiles.append(tile)
			map[Vector2i(q, r)] = tile
		for tile in layer.tiles:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
				var key: Vector2i = Vector2i(tile.q, tile.r) + d
				if map.has(key):
					tile.neighbors.append(map[key])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.35
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.root.add_child(mmi)
		layers.append(layer)
		var rim_r := sqrt(3.0) * SIZE * rings + 1.6
		var rim := TorusMesh.new()
		rim.inner_radius = rim_r - 0.35
		rim.outer_radius = rim_r + 0.35
		rim.rings = 48
		k._mesh(rim, Mats.tex_mat(Mats.stripe_tex(base, Color.WHITE, 8, true), 0.4), Transform3D(Basis(), Vector3(0, y - 0.3, 0)))
	radius = sqrt(3.0) * SIZE * rings + TILE_R

func touch(tile: Dictionary) -> void:
	if tile.state != "idle":
		return
	tile.state = "shake"
	tile.t = 0.0
	dirty[tile.layer * 10000 + tile.idx] = tile
	Sfx.play("crack", Vector3(tile.x, tile.y, tile.z), 0.35, 0.2)

func update(dt: float) -> void:
	for key in dirty.keys():
		var tile: Dictionary = dirty[key]
		tile.t += dt
		var layer: Dictionary = layers[tile.layer]
		var mm: MultiMesh = layer.mm
		var y: float = tile.y
		var x: float = tile.x
		if tile.state == "shake":
			var k := minf(1.0, tile.t / shake)
			mm.set_instance_color(tile.idx, tile.col.lerp(Color.WHITE, 0.35 + k * 0.5))
			x += sin(tile.t * 70) * 0.05
			y -= k * 0.12
			if tile.t > shake:
				tile.state = "fall"
				tile.t = 0.0
				tile.cs.set_deferred("disabled", true)
		elif tile.state == "fall":
			y = tile.y - 0.12 - 7 * tile.t * tile.t
			if tile.t > 0.9:
				tile.state = "gone"
				dirty.erase(key)
				mm.set_instance_transform(tile.idx, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(x, y, tile.z)))
				continue
		mm.set_instance_transform(tile.idx, Transform3D(Basis(), Vector3(x, y, tile.z)))

## Tile under a world point on a layer (axial hex rounding), or null.
func tile_at(layer: int, x: float, z: float):
	var rf := z / (1.5 * SIZE)
	var qf := x / (sqrt(3.0) * SIZE) - rf / 2.0
	var sf := -qf - rf
	var q := roundi(qf)
	var r := roundi(rf)
	var s := roundi(sf)
	var dq := absf(q - qf)
	var dr := absf(r - rf)
	var ds := absf(s - sf)
	if dq > dr and dq > ds:
		q = -r - s
	elif dr > ds:
		r = -q - s
	return layers[layer].map.get(Vector2i(q, r))

## Is the straight walk between two points over intact tiles?
func path_clear(layer: int, a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var n := int(d.length() / 0.9) + 1
	for i in range(1, n + 1):
		var p := a + d * (float(i) / n)
		var t = tile_at(layer, p.x, p.y)
		if t == null or t.state != "idle":
			return false
	return true

func layer_at(y: float) -> int:
	var best := -1
	var bd := INF
	for i in layers.size():
		var d := absf(y - 0.85 - (layers[i].y + 0.4))
		if d < bd:
			bd = d
			best = i
	return best if bd < 3.0 else -1

func idle_count(layer: int) -> int:
	var n := 0
	for t in layers[layer].tiles:
		if t.state == "idle":
			n += 1
	return n

## AI helper: pick a nearby intact tile with intact neighbours.
func pick_target(x: float, z: float, layer: int, caution: float):
	if layer < 0:
		return null
	var best = null
	var bs := -INF
	for t in layers[layer].tiles:
		if t.state != "idle":
			continue
		var d := Vector2(t.x - x, t.z - z).length()
		if d < 1.2 or d > 7.5:
			continue
		var ni := 0
		for n in t.neighbors:
			if n.state == "idle":
				ni += 1
		var s: float = ni * (0.6 + caution) - d * 0.25 - Vector2(t.x, t.z).length() * 0.08 * caution + randf() * 2.2
		if s > bs and path_clear(layer, Vector2(x, z), Vector2(t.x, t.z)):
			bs = s
			best = t
	if best == null:
		var bd := INF
		for t in layers[layer].tiles:
			if t.state != "idle":
				continue
			var d := Vector2(t.x - x, t.z - z).length()
			if d < bd:
				bd = d
				best = t
	return best

func random_idle_on_top():
	for l in layers:
		var idle: Array = l.tiles.filter(func(t): return t.state == "idle")
		if not idle.is_empty():
			return idle.pick_random()
	return null

## Shared bot behaviour on hex floors: keep moving between safe tiles, hop gaps.
func bot_think(b: BotBrain, _dt: float, _t: float, think: bool) -> Vector2:
	var c := b.c
	var p := c.global_position
	var layer := layer_at(p.y)
	if think:
		b.retarget_t -= 0.1
		var tgt = b.target
		var bad: bool = tgt == null or not (tgt is Dictionary) or tgt.state != "idle" or tgt.layer != layer
		var reached: bool = not bad and Vector2(tgt.x - p.x, tgt.z - p.z).length() < 0.7
		if reached and not b.memo.has("pause"):
			# pause on the tile for a moment: fewer steps means fewer broken tiles
			b.memo.pause = randf_range(0.15, 0.55) * (0.5 + b.p.caution)
		if bad or reached or b.retarget_t <= 0.0:
			b.target = pick_target(p.x, p.z, layer, b.p.caution)
			b.retarget_t = 0.8 + randf() * 1.5
		if c.grounded:
			var v := c.linear_velocity
			var hs := Vector2(v.x, v.z).length()
			if hs > 1.5:
				var a := p + Vector3(v.x / hs, 0, v.z / hs) * 1.0
				a.y -= 0.85
				if not b.ground_at(a, 2.0) and randf() > b.p.mistake:
					b.jump()
			if c.ground_collider and is_instance_valid(c.ground_collider) and c.ground_collider.has_meta("tile"):
				var gt: Dictionary = c.ground_collider.get_meta("tile")
				if gt.state == "shake" and randf() < 0.15 * b.p.skill:
					b.jump()
	if b.memo.has("pause"):
		b.memo.pause -= _dt
		var standing = c.ground_collider.get_meta("tile") if c.grounded and c.ground_collider and is_instance_valid(c.ground_collider) and c.ground_collider.has_meta("tile") else null
		if b.memo.pause <= 0.0 or (standing != null and standing.state == "shake" and standing.t > shake * 0.55):
			b.memo.erase("pause")
		else:
			return Vector2.ZERO
	var tg = b.target
	if tg == null or not (tg is Dictionary):
		return Vector2.ZERO
	var d := Vector2(tg.x - p.x, tg.z - p.z)
	# careful feet: slow walking breaks fewer tiles
	var sp: float = 0.3 + b.p.speed * 0.15 + (0.25 if d.length() > 3.0 else 0.0)
	return d.normalized() * sp
