shader_type spatial;
// Clouds with a body. They are solid, and their edges take the colour of the sky behind them, which makes them look soft.
render_mode unshaded, shadows_disabled, fog_disabled;
#include "heaven.gdshaderinc"
uniform sampler2D heaps : filter_linear_mipmap, repeat_enable;
uniform float show = 1.0;
uniform float drift = 1.0;
uniform float ring = 0.0;  // 1 for the banks along the horizon, which stay as far away as the sky
varying vec3 place;
varying vec3 facing_;

void vertex() {
	float mine = INSTANCE_CUSTOM.r;
	// A cloud that leaves shrinks to nothing, the small ones first.
	VERTEX *= smoothstep(0.0, 0.55, show - 0.45 * mine);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	p.xz += drift * vec2(sin(TIME * 0.05 + mine * 40.0), cos(TIME * 0.041 + mine * 23.0)) * mix(1.1, 6.0, ring);
	p.xz += ring * CAMERA_POSITION_WORLD.xz;
	place = p;
	facing_ = normalize(mat3(MODEL_MATRIX) * (NORMAL / vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz))));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	vec3 way = normalize(place - CAMERA_POSITION_WORLD);
	float far = distance(place, CAMERA_POSITION_WORLD);
	float size = mix(0.12, 0.022, ring);
	vec3 n = normalize(facing_);
	vec2 tops = texture(heaps, place.xz * size).gb - 0.5;
	vec2 sides = texture(heaps, vec2(place.x + place.z, place.y) * size).gb - 0.5;
	n = normalize(n - 1.6 * (vec3(tops.x, 0.0, tops.y) * abs(n.y) + vec3(sides.x, sides.y, -sides.x) * (1.0 - abs(n.y))));
	float open_ = COLOR.r;
	float lit = clamp(0.36 + 0.62 * dot(n, sun_way), 0.0, 1.0) * mix(0.2, 1.0, smoothstep(0.35, 1.0, open_));
	vec3 c = fleece(lit);
	// Light from below comes off the sea of cloud, and an edge towards the sun shines through.
	c = mix(c, mix(shade, haze, 0.55), 0.5 * smoothstep(0.25, -0.7, n.y));
	float edge = 1.0 - max(dot(normalize(facing_), -way), 0.0);
	c = mix(c, mix(glow, cream, 0.55), 0.7 * pow(edge, 3.0) * max(dot(way.xz, sun_way.xz), 0.0));
	vec3 behind = heaven(way);
	c = mix(c, mix(cream, behind, 0.5 + 0.4 * dark), 0.4 * smoothstep(0.6, 1.0, edge));
	ALBEDO = mix(c, behind, max(smoothstep(45.0, 270.0, far) * 0.9, ring * 0.62));
}
