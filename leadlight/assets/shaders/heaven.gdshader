shader_type spatial;
// The sky is painted on the inside of a ball that goes with the camera.
render_mode unshaded, shadows_disabled, fog_disabled, cull_front;
#include "heaven.gdshaderinc"
global uniform float bloom;  // 1 where bright things shine beyond white, for the glow to pick up
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 middle;  // of the islands in sight
uniform float stars = 0.0;
uniform float drift = 1.0;
varying vec3 out_;

float star(vec2 at) {
	vec2 cell = floor(at);
	vec3 h = fract(sin(vec3(dot(cell, vec2(12.99, 78.23)), dot(cell, vec2(39.35, 11.14)), dot(cell, vec2(73.16, 52.24)))) * 4375.85);
	float away = length(fract(at) - 0.2 - 0.6 * h.xy);
	return step(0.72, h.z) * smoothstep(0.05 + 0.12 * (h.z - 0.72), 0.0, away) * (0.4 + 0.6 * h.x);
}

void vertex() {
	out_ = VERTEX;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + VERTEX, 1.0);
}

void fragment() {
	// The sky is large but not endless: it moves a little against the islands when the camera does.
	vec3 way = normalize(normalize(out_) * 520.0 + CAMERA_POSITION_WORLD - middle);
	vec2 at = heaven_at(way);
	vec4 breath = texture(noise, at * 2.4 + TIME * 0.0011 * drift);
	vec3 brush = texture(noise, at * 17.0).rgb - 0.5;
	at += (breath.rg - 0.5) * 0.006 + brush.rg * 0.0022;
	vec3 map = texture(heaven_map, at).rgb;
	vec3 sky = open_sky(way);
	// Wide, faint rays run down the open side.
	float ray = texture(noise, vec2(dot(way, vec3(0.44, 0.0, -0.9)) * 0.55, 0.3)).r;
	sky *= 1.0 + 0.22 * (ray - 0.5) * smoothstep(0.2, 0.8, dot(way, BLUE));
	sky += vec3(0.85, 0.88, 1.0) * stars * (1.0 + 1.2 * bloom) * (star(at * 95.0) + 0.8 * star(at * 190.0 + 7.0));
	// At night only the lit heaps stand out, with the stars between them.
	float cloud = map.g * mix(1.0, 0.25 + 0.75 * smoothstep(0.3, 0.6, map.r), dark);
	ALBEDO = mix(sky, fleece(map.r + brush.b * 0.07, map.b), cloud);
}
