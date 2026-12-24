shader_type spatial;
// A thin beam that stands on each pane still to be mended. It turns to face the camera.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add, skip_vertex_transform;
global uniform float bloom;  // 1 where bright things shine beyond white, for the glow to pick up
uniform vec3 light : source_color = vec3(1.0, 0.8, 0.45);

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(0.0, VERTEX.y, 0.0, 1.0)).xyz;
	vec3 aside = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - at));
	VERTEX = (VIEW_MATRIX * vec4(at + aside * VERTEX.x, 1.0)).xyz;
}

void fragment() {
	float off = abs(UV.x - 0.5) * 2.0;
	float beam = smoothstep(0.42, 0.0, off) * 0.5 + smoothstep(0.12, 0.0, off) * 0.4;
	float pool = exp((UV.y - 1.0) * 16.0) * smoothstep(1.0, 0.0, off);
	ALBEDO = light;
	ALPHA = clamp(beam * pow(UV.y, 1.6) + pool * 0.6, 0.0, 1.0);
}
