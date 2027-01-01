shader_type spatial;
// Coloured daylight that spreads over an island from its great window.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 from;
uniform float reach = 0.0;
uniform float strength = 0.0;
uniform vec3 tints[8] : source_color;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 d = place.xz - from.xz;
	float far = length(d);
	float turn = (atan(d.x, d.y) / TAU + 0.5) * 16.0 + sin(far * 0.8) * 0.4;
	int a = int(turn) % 8;
	vec3 tint = mix(tints[a], tints[(a + 1) % 8], smoothstep(0.35, 0.65, fract(turn)));
	float front = smoothstep(reach, reach - 0.6, far) * smoothstep(reach - 7.0, reach - 0.6, far);
	ALBEDO = tint * front * strength;
}
