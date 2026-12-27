class_name Backdrop
extends SubViewport
## One soft picture of an island, taken once and shown round the bench. The islands do not have
## to be drawn again while a pane lies on it.

const HIGH := 180
const AWAY := 15.0  # more for a large island
const PITCH := 0.5
const BLUR := """shader_type canvas_item;
void fragment() {
	vec3 sum = vec3(0.0);
	float all = 0.0;
	for (int y = -3; y <= 3; y++) {
		for (int x = -3; x <= 3; x++) {
			float w = exp(-float(x * x + y * y) / 7.0);
			sum += w * textureLod(TEXTURE, UV + vec2(float(x), float(y)) * 0.6 * TEXTURE_PIXEL_SIZE, 0.0).rgb;
			all += w;
		}
	}
	COLOR = vec4(sum / all, 1.0);
}"""

static var _soft: ShaderMaterial

var _scene: SubViewport
var _eye: Camera3D
var _sheet: TextureRect


func _init() -> void:
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_scene = SubViewport.new()
	_scene.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_scene)
	_eye = Camera3D.new()
	_eye.fov = 42
	_eye.far = World.FAR
	_scene.add_child(_eye)
	if _soft == null:
		_soft = ShaderMaterial.new()
		_soft.shader = Shader.new()
		_soft.shader.code = BLUR
	_sheet = TextureRect.new()
	_sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet.material = _soft
	_sheet.texture = _scene.get_texture()
	add_child(_sheet)


## An island from the side that the player looks from. The bench hides the middle, so the
## picture has to have something to show at both sides of it.
func take(world: World, island: int, by: Vector3, yaw: float) -> void:
	var land: Dictionary = Atlas.SPOTS[island]
	var at := by.lerp(Vector3(land.at.x, by.y, land.at.y), 0.75)
	var away := clampf(land.r * 1.3, AWAY, AWAY * 1.6)
	var page: Vector2 = get_parent().get_viewport().get_visible_rect().size
	_scene.size = Vector2i(roundi(HIGH * page.x / page.y), HIGH)
	size = _scene.size / 2
	_sheet.size = size
	_eye.current = true
	_eye.look_at_from_position(at + Vector3(0, sin(PITCH), cos(PITCH)).rotated(Vector3.UP, yaw) * away, at + Vector3(0, 1.5, 0))
	# The sheet has its size only from the next frame on.
	await get_tree().process_frame
	if not is_inside_tree():
		return
	world.sit()
	_scene.render_target_update_mode = SubViewport.UPDATE_ONCE
	render_target_update_mode = SubViewport.UPDATE_ONCE
