uniform float sway = 0.05;
uniform float tall = 6.0;
uniform float wind = 1.0;

vec3 blow(vec3 v, mat4 model) {
	vec3 at = (model * vec4(v, 1.0)).xyz;
	float gust = sin(TIME * 1.1 + at.x * 0.5 + at.z * 0.4) + 0.4 * sin(TIME * 2.7 + at.x * 1.9 + at.y * 1.3);
	v.xz += vec2(gust, gust * 0.6) * sway * clamp(v.y / tall, 0.0, 1.0) * wind;
	return v;
}
