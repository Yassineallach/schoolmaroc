shader_type spatial;
// The sky far below the islands: heaps of lit cloud over open blue, drawn out by the wind.
render_mode unshaded, shadows_disabled, fog_disabled;
global uniform float bloom;  // 1 where bright things shine beyond white, for the glow to pick up
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D banks : filter_linear_mipmap, repeat_enable;  // light, where a second layer lies, cover, bright rims
uniform vec3 cream : source_color = vec3(1.0, 0.95, 0.88);  // where the light falls
uniform vec3 rose : source_color = vec3(1.0, 0.7, 0.6);
uniform vec3 shade : source_color = vec3(0.74, 0.44, 0.58);
uniform vec3 deep : source_color = vec3(0.19, 0.53, 0.73);  // the gaps
uniform vec3 glow : source_color = vec3(1.0, 0.66, 0.36);
uniform float drift = 1.0;
uniform float stars = 0.0;
uniform vec3 haze : source_color = vec3(1.0);
uniform float veil = 0.0;  // how much of the far sky goes under in the haze
uniform float clear = 0.0;  // how much of the cloud is gone
varying vec3 place;

float star(vec2 at) {
	vec2 cell = floor(at);
	vec3 h = fract(sin(vec3(dot(cell, vec2(12.99, 78.23)), dot(cell, vec2(39.35, 11.14)), dot(cell, vec2(73.16, 52.24)))) * 4375.85);
	float away = length(fract(at) - 0.2 - 0.6 * h.xy);
	return step(0.72, h.z) * smoothstep(0.05 + 0.12 * (h.z - 0.72), 0.0, away) * (0.4 + 0.6 * h.x);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = place.xz * mat2(vec2(0.0128, -0.0036), vec2(0.0036, 0.0128)) + vec2(TIME * 0.0004 * drift, 0.0);
	vec4 b = texture(banks, p, -0.6 + 4.0 * veil);
	vec3 wide = texture(noise, place.xz * 0.0031 + 0.13).rgb;
	vec3 fine = texture(noise, place.xz * 0.05).rgb;
	// Open sky, paler where cloud is near, with long faint streaks.
	float streak = texture(noise, vec2(place.x * 0.011 + place.z * 0.009, (place.x - place.z) * 0.0011)).b;
	vec3 sky = mix(deep, mix(cream, rose, max(0.25, clear)), 0.34 * smoothstep(0.45, 0.85, wide.r + 0.25 * b.b));
	sky *= 1.0 + 0.2 * (streak - 0.5);
	sky += vec3(0.85, 0.88, 1.0) * stars * (1.0 + 1.2 * bloom) * (star(place.xz * 0.55) + 0.8 * star(place.xz * 1.1 + 7.0));
	// Rose where the light is low, cream where it falls full, and shade in the folds.
	float warm = smoothstep(0.38, 0.78, b.g * 0.5 + wide.b * 0.6 - 0.08);
	vec3 bank = mix(shade, rose, smoothstep(0.08, 0.5, b.r));
	bank = mix(bank, mix(rose, cream, 0.15 + 0.75 * warm), smoothstep(0.38, 0.78, b.r + 0.18 * warm));
	bank = mix(bank, mix(glow, cream, 0.45), 0.8 * b.a);
	bank *= 0.96 + 0.08 * fine.r;
	float soft = veil * 0.45;
	ALBEDO = mix(sky, bank, smoothstep(0.2 - soft, 0.75 + soft, b.b + 2.0 * soft * (fine.g + wide.b - 1.0) - clear * (0.5 + 0.9 * smoothstep(0.62, 0.4, wide.g))));
	ALBEDO = mix(ALBEDO, haze, veil * smoothstep(30.0, 110.0, -VERTEX.z));
}
