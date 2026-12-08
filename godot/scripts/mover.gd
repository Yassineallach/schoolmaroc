class_name Mover
extends AnimatableBody3D
## Kinematic obstacle driven by an analytic motion function: motion.call(t) -> Transform3D.

var motion: Callable
var prev_xf := Transform3D.IDENTITY
var hit_power := 0.0
var hit_up := 0.5
var surface := {}
var step_dt := 1.0 / 60.0

func setup(m: Callable) -> void:
	motion = m
	sync_to_physics = false
	collision_layer = 4
	collision_mask = 0
	transform = motion.call(0.0)
	prev_xf = transform

func advance(t: float, dt: float) -> void:
	prev_xf = global_transform
	step_dt = dt
	global_transform = motion.call(t)

## Velocity of a world point carried by this body during the last step.
func velocity_at(p: Vector3) -> Vector3:
	var before := prev_xf * (global_transform.affine_inverse() * p)
	return (p - before) / step_dt
