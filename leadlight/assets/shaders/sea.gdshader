shader_type spatial;
// The sea of clouds far below the islands.
render_mode unshaded, shadows_disabled;
global uniform float painted_look;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 lit : source_color = vec3(1.0, 0.98, 0.94);
uniform vec3 shade : source_color = vec3(0.36, 0.63, 0.86);
uniform float drift = 1.0;
varying vec3 place;

float height(vec2 p) {
	float t = TIME * 0.0011 * drift;
	return texture(noise, p * 0.0085 + vec2(t, 0.0)).r * 0.8 + texture(noise, p * 0.027 - vec2(t * 1.6, t)).b * 0.22;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float h = height(place.xz);
	float slope = h - height(place.xz + vec2(-2.2, 2.2));
	float k = h + slope * 1.2;
	if (painted_look > 0.5) {
		ALBEDO = mix(shade, lit, smoothstep(0.32, 0.86, k));
	} else {
		ALBEDO = mix(shade, lit, (smoothstep(0.4, 0.42, k) + smoothstep(0.56, 0.58, k) + smoothstep(0.74, 0.76, k)) / 3.0);
	}
}
