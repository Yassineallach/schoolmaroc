shader_type spatial;
// The sea of clouds far below the islands: lit banks with blue depths between them.
render_mode unshaded, shadows_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D banks : filter_linear_mipmap, repeat_enable;
uniform vec3 cream : source_color = vec3(1.0, 0.95, 0.88);  // where the light falls
uniform vec3 rose : source_color = vec3(1.0, 0.7, 0.6);
uniform vec3 shade : source_color = vec3(0.74, 0.44, 0.58);
uniform vec3 deep : source_color = vec3(0.19, 0.53, 0.73);  // the gaps
uniform vec3 glow : source_color = vec3(1.0, 0.66, 0.36);
uniform float drift = 1.0;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = place.xz * mat2(vec2(0.0088, -0.0021), vec2(0.0021, 0.0088)) + vec2(TIME * 0.0004 * drift, 0.0);
	vec3 b = texture(banks, p, -0.6).rgb;
	vec3 wide = texture(noise, place.xz * 0.0042).rgb;
	vec3 c = mix(deep, mix(cream, rose, 0.35), 0.6 * smoothstep(0.45, 0.75, wide.r));
	float warm = smoothstep(0.36, 0.4, b.g + (wide.b - 0.5) * 0.12);
	vec3 bank = mix(mix(shade, rose, smoothstep(0.1, 0.62, b.r)), mix(rose * vec3(0.96, 0.86, 0.9), cream, smoothstep(0.08, 0.6, b.r)), warm);
	bank = mix(bank, glow, (1.0 - warm) * smoothstep(0.6, 0.95, b.r + (wide.g - 0.5) * 0.4));
	ALBEDO = mix(c, bank, smoothstep(0.35, 0.65, b.b));
}
