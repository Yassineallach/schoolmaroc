class_name Loose
extends SkeletonModifier3D
## Hair, scarf, coat and pouch on springs. They keep the shape of the clip and add what the clip cannot
## know: how he starts, stops, turns, falls and lands, and the wind.

# Start of the name: swings a second, how fast they die down, share of the push, widest angle, wind.
const KINDS := {
	"cape": [1.5, 0.24, 0.62, 0.95, 1.0],
	"skirt_front": [2.0, 0.24, 0.5, 0.6, 0.45],
	"skirt": [2.3, 0.3, 0.42, 0.5, 0.3],
	"tail": [2.1, 0.28, 0.46, 0.6, 0.4],
	"pouch": [2.4, 0.16, 0.4, 0.5, 0.0],
	"hair_ahoge": [2.8, 0.1, 0.7, 0.9, 0.6],
	"hair": [2.7, 0.16, 0.6, 0.55, 0.4],
}
const TIP := 0.075  # length of a bone that ends a chain
const WIND := Vector3(5.0, 0.6, 1.6)
const AIR := 3.5  # how much cloth is held back by the air when he rises or falls
const ARM := 0.085  # how near the scarf comes to the middle of an arm

## One bone that hangs from another.
class Link:
	var bone: int
	var up: int  # the link above it, or -1
	var from: int  # the bone that holds the chain
	var kind: Array
	var far: float  # from the root of the chain to the end of this bone
	var size: float
	var phase: float
	var walls: Array[Vector3] = []  # ways out of the body, as the bone that holds the chain has them
	var off := Vector3.ZERO  # how far its end is from where the clip has it, in the world
	var speed := Vector3.ZERO
	var was := Vector3.ZERO  # speed of its place on the figure
	var pose := Transform3D()

var _links: Array[Link] = []
var _arms: Array[Vector2i] = []
var _before := Transform3D()
var _fresh := true
var _time := 0.0


func _ready() -> void:
	var s := get_skeleton()
	var at := {}
	for i in s.get_bone_count():
		var id := s.get_bone_name(i)
		for start: String in KINDS:
			if not id.begins_with(start):
				continue
			var l := Link.new()
			l.bone = i
			l.kind = KINDS[start]
			l.up = at.get(s.get_bone_parent(i), -1)
			l.from = s.get_bone_parent(i) if l.up < 0 else _links[l.up].from
			var kids := s.get_bone_children(i)
			l.size = s.get_bone_rest(kids[0]).origin.length() if kids.size() else TIP
			l.far = l.size + (_links[l.up].far if l.up >= 0 else 0.0)
			l.phase = i * 0.37
			l.walls = _walls(s, start, i, l) if l.up < 0 else _links[l.up].walls
			at[i] = _links.size()
			_links.append(l)
			break
	for side: String in ["_l", "_r"]:
		_arms.append(Vector2i(s.find_bone("lowerarm" + side), s.find_bone("hand" + side)))


func _walls(s: Skeleton3D, start: String, i: int, l: Link) -> Array[Vector3]:
	var hold := s.get_bone_global_rest(l.from)
	var out := s.get_bone_global_rest(i).origin - hold.origin
	var all: Array[Vector3] = []
	if start.begins_with("hair"):
		all.append(out - Vector3(0, 0.16, 0))
	elif start == "cape":
		all.append(Vector3.FORWARD)  # one way for all its strips, or the sheet would be pulled wide
	else:
		out.y = 0.0
		all.append(out)
		if start == "tail":
			all.append(Vector3.FORWARD)
		else:
			all.append(Vector3(signf(out.x), 0, 0) if absf(out.x) > absf(out.z) * 1.2 else Vector3.BACK)
	for k in all.size():
		all[k] = (hold.basis.inverse() * all[k]).normalized()
	return all


## Forgets all swings, for when he is put down elsewhere.
func rest() -> void:
	_fresh = true


func _process_modification_with_delta(dt: float) -> void:
	var s := get_skeleton()
	var world := s.global_transform
	if _fresh or dt <= 0.0 or dt > 0.25 or world.origin.distance_to(_before.origin) > 1.5:
		for l in _links:
			l.off = Vector3.ZERO
			l.speed = Vector3.ZERO
			l.was = Vector3.ZERO
		_fresh = false
		_before = world
		return
	_time += dt
	var gust := 0.55 + 0.3 * sin(_time * 0.9) + 0.25 * sin(_time * 2.3 + 1.0)
	var back := world.basis.inverse()
	for l in _links:
		l.pose = s.get_bone_global_pose(l.bone)
		_swing(l, world, gust, dt)
	var bones := PackedVector3Array()  # from elbow to knuckles, on both sides
	for arm in _arms:
		var hand := s.get_bone_global_pose(arm.y)
		bones.append(s.get_bone_global_pose(arm.x).origin)
		bones.append(hand.origin + hand.basis.y.normalized() * 0.08)
	var turned: Array[Transform3D] = []
	for l in _links:
		var now := l.pose
		if l.up >= 0:
			now.origin = turned[l.up] * _links[l.up].pose.affine_inverse() * l.pose.origin
		var dir := l.pose.basis.y.normalized()
		var hold := s.get_bone_global_pose(l.from).basis
		var end := l.pose.origin + dir * l.size + _held(l, back * l.off, hold)
		var to := (end - now.origin).normalized()
		for wall in l.walls:
			var out := hold * wall
			to = (to + out * maxf(dir.dot(out) - to.dot(out), 0.0)).normalized()
		if l.kind == KINDS["cape"]:
			to = (_behind_arms(now.origin + to * l.size, bones) - now.origin).normalized()
		now.basis = Basis(Quaternion(dir, to)) * l.pose.basis if dir.dot(to) > -0.99 else l.pose.basis
		turned.append(now)
	for k in _links.size():
		var l := _links[k]
		var above := turned[l.up] if l.up >= 0 else s.get_bone_global_pose(l.from)
		s.set_bone_pose_rotation(l.bone, (above.basis.inverse() * turned[k].basis).get_rotation_quaternion())
	_before = world


## Moves the end of a link on its spring. It is left behind by every change of speed.
func _swing(l: Link, world: Transform3D, gust: float, dt: float) -> void:
	var end := l.pose.origin + l.pose.basis.y.normalized() * l.size
	var speed := (world * end - _before * end) / dt
	var push: Vector3 = (l.was - speed) * l.kind[2]
	l.was = speed
	# The lower end of a chain is slower than its root, so a swing runs down it like a whip.
	var rate: float = TAU * l.kind[0] * (1.0 - 0.8 * l.far)
	var blow: Vector3 = WIND * (l.kind[4] * gust * (1.0 + 0.5 * sin(_time * 5.0 - l.far * 14.0 + l.phase * 0.2)))
	blow.y -= speed.y * AIR * l.kind[2]
	l.speed += push
	var steps := ceili(dt * 60.0)
	for _i in steps:
		var h := dt / steps
		l.speed += (blow * l.far * 2.0 - l.off * rate * rate - l.speed * 2.0 * l.kind[1] * rate) * h
		l.off += l.speed * h


## What the length of the chain and its stiffness leave of a swing, on the figure.
func _held(l: Link, off: Vector3, hold: Basis) -> Vector3:
	# Cloth that is lifted opens away from the body.
	off += hold * l.walls[0] * maxf(off.y, 0.0) * 0.7
	var most: float = l.far * l.kind[3]
	return off * most / sqrt(most * most + off.length_squared())


## The scarf goes round an arm or a hand on the side of his back.
func _behind_arms(p: Vector3, bones: PackedVector3Array) -> Vector3:
	for i in [0, 2]:
		var near := Geometry3D.get_closest_point_to_segment(p, bones[i], bones[i + 1])
		var aside := Vector2(p.x - near.x, p.y - near.y).length()
		if aside < ARM:
			p.z = minf(p.z, near.z - sqrt(ARM * ARM - aside * aside))
	return p
