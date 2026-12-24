// Lamplight on whatever stands near a lamp, read from the painted map of the ground.
uniform sampler2D worn_map : filter_linear, repeat_disable;
uniform vec3 area = vec3(0.0, 0.0, 1.0);  // the corner of the map and its width
uniform float lamps = 0.0;
uniform float ground = 0.0;  // the height of the island

vec3 lamplight(vec3 at) {
	if (lamps <= 0.0) {
		return vec3(0.0);
	}
	vec2 uv = (at.xz - area.xy) / area.z;
	float k = texture(worn_map, uv).a * step(max(abs(uv.x - 0.5), abs(uv.y - 0.5)), 0.495);
	return vec3(1.0, 0.55, 0.27) * k * lamps * smoothstep(5.5, 0.4, at.y - ground) * smoothstep(-4.0, -0.6, at.y - ground);
}
