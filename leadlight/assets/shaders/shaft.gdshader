shader_type spatial;
// A shaft of sunlight between the clouds. It turns about its length to face the camera.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
uniform vec3 light : source_color = vec3(1.0, 0.82, 0.56);
uniform float much = 0.09;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 aside = normalize(cross(NORMAL, CAMERA_POSITION_WORLD - at));
	VERTEX = at + aside * (UV.x - 0.5) * UV2.x;
	MODELVIEW_MATRIX = VIEW_MATRIX;
}

void fragment() {
	float across = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.55, UV.x);
	float along = smoothstep(0.0, 0.45, UV.y) * smoothstep(1.0, 0.7, UV.y);
	ALBEDO = light;
	ALPHA = across * along * much;
}
