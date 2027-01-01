class_name Moving
extends Node3D
## A part of an island that turns, rocks or travels. With reduced motion it rests.

static var clock := 0.0  # shared, so that a wheel and its cabins stay together; the world winds it

var rest := Transform3D.IDENTITY
var how := {}  # "kind", and what that kind needs


func _init(at: Transform3D, moves: Dictionary) -> void:
	rest = at
	how = moves
	transform = pose(0.0)


func _process(_dt: float) -> void:
	if is_visible_in_tree():
		transform = pose(0.0 if Motion.still() else clock)


## Where the part is after some seconds.
func pose(t: float) -> Transform3D:
	var phase: float = how.get("phase", 0.0)
	match how.kind:
		"turn":
			var bob: float = how.get("bob", 0.0) * sin(t * 1.9 + how.get("beat", 0.0))
			return rest * Transform3D(Basis(how.axis, fposmod(t * how.speed, TAU)), Vector3(0, bob, 0))
		"orbit":
			var a: float = phase + fposmod(t * how.speed, TAU)
			return Transform3D(rest.basis, rest.origin + how.u * cos(a) + how.v * sin(a))
		"rock":
			var tilt := Basis(Vector3.BACK, sin(t * 0.9 + phase) * how.size) * Basis(Vector3.RIGHT, sin(t * 0.7 + phase * 2.0) * how.size * 0.6)
			return rest * Transform3D(tilt, Vector3(0, sin(t * 1.1 + phase) * how.get("bob", 0.0), 0))
		"veer":
			return rest * Transform3D(Basis(Vector3.UP, 0.5 * sin(t * 0.43 + phase) + 0.3 * sin(t * 1.1 + phase)), Vector3.ZERO)
		"travel":
			# From one end to the other, with a rest at both.
			var f := smoothstep(-0.75, 0.75, sin(t * how.speed))
			return rest.translated(how.way * (f - 0.5) + Vector3(0, 0.02 * sin(t * 1.3), 0))
		"fish":
			# A heron looks about, and now and then its beak darts into the water.
			var f := fposmod(t / 8.0 + phase, 1.0) if t > 0 else 0.0
			var down := smoothstep(0.6, 0.63, f) * (1.0 - smoothstep(0.72, 0.8, f))
			var look := sin(f * TAU * 2.0) * 0.5 * (1.0 - smoothstep(0.45, 0.55, f))
			return rest * Transform3D(Basis(Vector3.UP, look) * Basis(Vector3.RIGHT, down * 1.55), Vector3.ZERO)
	return rest
