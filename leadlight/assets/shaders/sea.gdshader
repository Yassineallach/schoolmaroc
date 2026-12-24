shader_type spatial;
// The sea of clouds far below the islands.
render_mode unshaded, shadows_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 lit : source_color = vec3(1.0, 0.98, 0.94);
uniform vec3 shade : source_color = vec3(0.36, 0.63, 0.86);
uniform vec3 glow : source_color = vec3(1.0);  // a second light, in some places only
uniform float much = 0.0;
uniform float drift = 1.0;
uniform sampler2D banks : filter_linear_mipmap, repeat_enable;  // banks of cloud, for a story sky
uniform float story = 0.0;
uniform vec3 cream : source_color = vec3(1.0, 0.95, 0.88);
uniform vec3 rose : source_color = vec3(1.0, 0.7, 0.6);
uniform vec3 dusk : source_color = vec3(0.74, 0.44, 0.58);
uniform vec3 blue : source_color = vec3(0.19, 0.53, 0.73);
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
	vec3 light = mix(lit, glow, much * smoothstep(0.42, 0.62, texture(noise, place.xz * 0.0052).g));
	ALBEDO = mix(shade, light, smoothstep(0.32, 0.86, k));
	if (story > 0.0) {
		vec2 p = place.xz * mat2(vec2(0.0088, -0.0021), vec2(0.0021, 0.0088)) + vec2(TIME * 0.0004 * drift, 0.0);
		vec3 b = texture(banks, p, -0.6).rgb;
		vec3 wide = texture(noise, place.xz * 0.0042).rgb;
		// The gaps show blue depths, with a pale haze over some of them.
		vec3 c = mix(blue, mix(cream, rose, 0.35), 0.6 * smoothstep(0.45, 0.75, wide.r));
		float warm = smoothstep(0.36, 0.4, b.g + (wide.b - 0.5) * 0.12);
		vec3 bank = mix(mix(dusk, rose, smoothstep(0.1, 0.62, b.r)), mix(rose * vec3(0.96, 0.86, 0.9), cream, smoothstep(0.08, 0.6, b.r)), warm);
		bank = mix(bank, vec3(1.0, 0.66, 0.36), (1.0 - warm) * smoothstep(0.6, 0.95, b.r + (wide.g - 0.5) * 0.4));
		c = mix(c, bank, smoothstep(0.35, 0.65, b.b));
		ALBEDO = mix(ALBEDO, c, story);
	}
}
