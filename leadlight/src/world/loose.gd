class_name Loose
extends SkeletonModifier3D
## Hair, scarf, coat and pouch on springs. They keep the shape of the clip and add what the clip cannot
## know: how he starts, stops, turns, falls and lands, and the wind. The coat lies on his legs.

# Start of the name: swings a second, how fast they die down, share of the push, widest angle, wind, share of the lift.
const KINDS := {
	"cape": [1.6, 0.13, 0.85, 1.15, 1.0, 1.0],
	"skirt": [2.3, 0.3, 0.42, 0.5, 0.3, 1.0],
	"tail": [2.1, 0.28, 0.46, 0.6, 0.4, 1.0],
	"pouch": [2.4, 0.16, 0.4, 0.5, 0.0, 1.0],
	"hair_ahoge": [2.8, 0.1, 0.7, 0.9, 0.6, 0.2],
	"hair": [2.7, 0.16, 0.6, 0.55, 0.4, 0.08],
}
const TIP := 0.075  # length of a bone that ends a chain
const WIND := Vector3(5.0, 0.6, 1.6)
const AIR := 3.5  # how much cloth is held back by the air when he rises or falls
const ARM := 0.085  # how near the scarf comes to the middle of an arm
const HAND := 0.08  # how far a hand keeps the coat from its middle
const BOB := 0.8  # how much of his bobbing chest the scarf feels
# How far the trousers reach from the bone of a leg, with room for what hangs over them.
const LEG := {"skirt": 0.11, "tail": 0.1, "pouch": 0.14}
const BENT := Vector2(0.15, 0.4)  # how far a thigh turns from where it stands, in radians, until it moves the coat
const BAGGY := 0.035  # more of it round a leg that is bent away from where it stands

## One bone that hangs from another.
class Link:
	var bone: int
	var up: int  # the link above it, or -1
	var from: int  # the bone that holds the chain
	var kind: Array
	var side: int  # 0 left, 1 right: the leg and the hand it can meet
	var hang := Transform3D()  # its rest on the bone that holds the chain
	var leg := 0.0  # how far it stays from the bones of the legs, 0 for what does not reach them
	var near := INF  # how far its end is from them at rest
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
var _legs: Array[Vector2i] = []
var _stand: Array[Vector3] = []  # the thighs at rest, on the pelvis
var _hips: int
var _chest: int
var _chest_was := Vector3.ZERO
var _before := Transform3D()
var _fresh := true
var _time := 0.0
var calm := false  # nothing swings, the coat only gives way to the legs
var stands := 0.0  # 1 while he stands: the coat then keeps the shape of the clip, though his free leg is bent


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
			l.leg = LEG.get(start, 0.0)
			l.side = int(s.get_bone_global_rest(i).origin.x < 0.0)
			l.up = at.get(s.get_bone_parent(i), -1)
			l.from = s.get_bone_parent(i) if l.up < 0 else _links[l.up].from
			var kids := s.get_bone_children(i)
			l.size = s.get_bone_rest(kids[0]).origin.length() if kids.size() else TIP
			l.far = l.size + (_links[l.up].far if l.up >= 0 else 0.0)
			l.hang = s.get_bone_global_rest(l.from).affine_inverse() * s.get_bone_global_rest(i)
			l.phase = i * 0.37
			l.walls = _walls(s, start, i, l) if l.up < 0 else _links[l.up].walls
			at[i] = _links.size()
			_links.append(l)
			break
	for side: String in ["_l", "_r"]:
		_arms.append(Vector2i(s.find_bone("lowerarm" + side), s.find_bone("hand" + side)))
		_legs.append(Vector2i(s.find_bone("thigh" + side), s.find_bone("calf" + side)))
		_stand.append(s.get_bone_rest(_legs[-1].x).basis.y.normalized())
	for l in _links:
		if l.leg > 0.0:
			var at_rest := s.get_bone_global_rest(l.bone)
			var hip := s.get_bone_global_rest(_legs[l.side].x).origin
			var knee := s.get_bone_global_rest(_legs[l.side].y)
			var end := at_rest.origin + at_rest.basis.y.normalized() * l.size
			for part: Array in [[hip, knee.origin], [knee.origin, knee.origin + knee.basis.y.normalized() * 0.12]]:
				l.near = minf(l.near, end.distance_to(Geometry3D.get_closest_point_to_segment(end, part[0], part[1])))
	_hips = s.get_bone_parent(_legs[0].x)
	_chest = s.find_bone("spine_03")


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
	var chest := s.get_bone_global_pose(_chest).origin
	var skip := _fresh or calm or dt <= 0.0 or dt > 0.25 or world.origin.distance_to(_before.origin) > 1.5
	if skip:
		_chest_was = chest
	_time += dt
	var gust := 0.55 + 0.3 * sin(_time * 0.9) + 0.25 * sin(_time * 2.3 + 1.0)
	var back := world.basis.inverse()
	var bob := world.basis * (chest - _chest_was) * BOB
	var hips := s.get_bone_global_pose(_hips).basis
	var bent: Array[float] = []
	for k in 2:
		var turn := s.get_bone_global_pose(_legs[k].x).basis.y.angle_to(hips * _stand[k])
		bent.append(smoothstep(BENT.x, BENT.y, turn) * (1.0 - stands))
	for l in _links:
		l.pose = s.get_bone_global_pose(l.bone)
		if l.leg > 0.0:
			# The clip makes room for his hands, but pulls the coat along with the knees and opens its sides.
			l.pose = l.pose.interpolate_with(s.get_bone_global_pose(l.from) * l.hang, maxf(bent[0], bent[1]))
		if skip:
			l.off = Vector3.ZERO
			l.speed = Vector3.ZERO
			l.was = Vector3.ZERO
		else:
			_swing(l, world, bob if l.kind == KINDS["cape"] else Vector3.ZERO, gust, dt)
	_fresh = false
	_chest_was = chest
	var bones := PackedVector3Array()  # from elbow to knuckles, on both sides
	for arm in _arms:
		var hand := s.get_bone_global_pose(arm.y)
		bones.append(s.get_bone_global_pose(arm.x).origin)
		bones.append(hand.origin + hand.basis.y.normalized() * 0.08)
	var legs := PackedVector3Array()  # from hip to knee to calf, on both sides
	for k in 2:
		var leg := _legs[k]
		var calf := s.get_bone_global_pose(leg.y)
		legs.append(s.get_bone_global_pose(leg.x).origin)
		legs.append(calf.origin)
		legs.append(calf.origin + calf.basis.y.normalized() * 0.12)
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
		if l.leg > 0.0:
			to = _over_legs(now.origin, to, l, hold * l.walls[-1], hold.y.normalized(), legs, bent)
			to = _under_hands(now.origin, to, l, hold * l.walls[-1], bones)
		now.basis = Basis(Quaternion(dir, to)) * l.pose.basis if dir.dot(to) > -0.99 else l.pose.basis
		turned.append(now)
	for k in _links.size():
		var l := _links[k]
		var above := turned[l.up] if l.up >= 0 else s.get_bone_global_pose(l.from)
		s.set_bone_pose_rotation(l.bone, (above.basis.inverse() * turned[k].basis).get_rotation_quaternion())
	_before = world


## Moves the end of a link on its spring. It is left behind by every change of speed.
func _swing(l: Link, world: Transform3D, bob: Vector3, gust: float, dt: float) -> void:
	var end := l.pose.origin + l.pose.basis.y.normalized() * l.size
	var speed := (world * end - _before * end + bob) / dt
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
	# All of the hair lifted at once would stand off like a hat.
	off.y = minf(off.y, off.y * l.kind[5])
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


## Turns a link of the coat until its middle and its end lie on the trousers and not in them.
func _over_legs(root: Vector3, to: Vector3, l: Link, out: Vector3, up: Vector3, legs: PackedVector3Array, bent: Array[float]) -> Vector3:
	for _i in 3:
		var before := to
		for reach: float in [0.5, 1.0, 1.35]:
			var p := root + to * l.size * reach
			var q := p
			for k: int in [l.side * 3, l.side * 3 + 1]:
				var near := Geometry3D.get_closest_point_to_segment(q, legs[k], legs[k + 1])
				var gap := q - near
				var wide := minf(l.leg + BAGGY * bent[l.side], l.near + 0.01)
				if gap.length_squared() >= wide * wide:
					continue
				# Out of a leg that hangs, and up over one that is raised.
				var bone := (legs[k + 1] - legs[k]).normalized()
				var way := out + up
				way = (way - bone * way.dot(bone)).normalized()
				var along := gap.dot(way)
				q += way * (sqrt(maxf(along * along + wide * wide - gap.length_squared(), 0.0)) - along)
			if q != p:
				to = (q - root).normalized()
		if to == before:
			break
	return to


## A hand beside him holds the coat back.
func _under_hands(root: Vector3, to: Vector3, l: Link, out: Vector3, bones: PackedVector3Array) -> Vector3:
	for reach: float in [0.5, 1.0, 1.35]:
		var p := root + to * l.size * reach
		var gap := p - Geometry3D.get_closest_point_to_segment(p, bones[l.side * 2], bones[l.side * 2 + 1])
		if gap.length_squared() < HAND * HAND:
			var along := gap.dot(-out)
			p -= out * (sqrt(along * along + HAND * HAND - gap.length_squared()) - along)
			to = (p - root).normalized()
	return to
