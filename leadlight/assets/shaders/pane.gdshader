shader_type spatial;
// Glass in the great windows and on the altars. It shines by itself, with slanted glints.
render_mode unshaded, cull_disabled, shadows_disabled;
varying float slant;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	slant = at.x * 0.8 + (at.y - at.z) * 0.6;
}

void fragment() {
	float k = fract(slant * 0.42);
	float glint = step(0.16, k) * step(k, 0.4) + step(0.47, k) * step(k, 0.54);
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c * (1.12 + glint * 0.35) + glint * 0.035;
}
