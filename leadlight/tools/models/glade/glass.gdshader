shader_type spatial;
// Coloured glass, and lit panes where UV.y is 1.
render_mode cull_disabled, specular_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float ripple = texture(noise, vec2(place.x + place.z, place.y) * 0.6).r - 0.5;
	vec3 c = pow(COLOR.rgb, vec3(1.9)) * (1.0 + 0.9 * ripple);
	ALBEDO = c * 0.6;
	EMISSION = c * mix(0.62, 0.95, UV.y);
	ROUGHNESS = 0.4;
}
