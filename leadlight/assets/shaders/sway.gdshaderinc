// What moves by itself on an island. The line around it has to move along, so both shaders use this.
uniform int moves = 0;  // 1 steam, 2 flames, 3 flags, 4 a bridge that is being laid, 5 one of stone
uniform float wind = 1.0;
uniform vec3 deck_from = vec3(0.0);
uniform vec3 deck_to = vec3(1.0, 0.0, 0.0);
uniform float planks = 10.0;
uniform float laid = 1.0;

vec3 sway(vec3 v, vec3 n, vec2 uv, vec4 c, float now) {
	if (moves == 1) {
		// A ball of steam rises, swells and is gone. UV is (start, way up), COLOR.a its radius.
		float t = fract(uv.x + now * 0.17 * wind);
		float size = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.55, 1.0, t)) * 1.2;
		v += n * c.a * (size - 1.0);
		v += vec3(sin(t * 5.0 + uv.x * 21.0) * 0.13, t, cos(t * 4.0 + uv.x * 17.0) * 0.09) * uv.y;
	} else if (moves == 2) {
		float high = sqrt(max(0.0, -uv.y));  // so that a candle flickers too
		float beat = v.x * 2.0 + v.z * 1.4;
		v.xz += vec2(sin(now * 6.1 + beat), cos(now * 5.3 + beat * 1.3)) * 0.075 * high * wind;
		v.y += high * 0.13 * sin(now * 8.7 + beat * 1.7) * wind;
	} else if (moves == 3) {
		// UV is (metres from the pole, start).
		v += vec3(0.35, 0.12, 0.94) * sin(now * 5.0 - uv.x * 8.0 + uv.y) * 0.24 * uv.x * wind;
	}
	if (moves == 4 && laid < 1.0) {
		// Plank after plank comes up from below, and goes a little too high at first.
		vec3 way = deck_to - deck_from;
		float at = floor(dot(v - deck_from, way) / dot(way, way) * planks + 0.5) / planks;
		float f = clamp((laid * 1.2 - at) / 0.2, 0.0, 1.0);
		float up = 1.0 + 2.7 * pow(f - 1.0, 3.0) + 1.7 * pow(f - 1.0, 2.0);
		vec3 mid = deck_from + way * at;
		v = f <= 0.0 ? vec3(mid.x, -500.0, mid.z) : mix(vec3(mid.x, v.y - 2.4, mid.z), v, up);
	}
	if (moves == 5 && laid < 1.0) {
		// Stones that belong together share COLOR.a, how far along the bridge they are.
		float f = clamp((laid * 1.2 - c.a) / 0.2, 0.0, 1.0);
		float up = 1.0 + 2.7 * pow(f - 1.0, 3.0) + 1.7 * pow(f - 1.0, 2.0);
		v = f <= 0.0 ? vec3(0.0, -500.0, 0.0) : v - vec3(0.0, 3.4 * (1.0 - up), 0.0);
	}
	return v;
}
