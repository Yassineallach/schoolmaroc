// Opens a hole in whatever stands between the camera and the hero: narrow around him, wide close to the camera.
global uniform vec4 see_at;  // his chest, and how far the hole is open

// The hole's radius beside him, for things at some share of the way from the camera.
float hole(float along) {
	return 28.0 * smoothstep(0.46, 0.32, along);
}

float grit(vec2 pixel) {
	return 0.02 + 0.96 * fract(52.98 * fract(dot(floor(pixel), vec2(0.0671, 0.00584))));
}

// How much a ball hides of him, for trees that go as a whole.
float hides(vec3 ball, float size, mat4 view) {
	vec3 he = (view * vec4(see_at.xyz, 1.0)).xyz;
	float along = ball.z / he.z;
	float edge = size / max(along, 0.05) + hole(along);
	return smoothstep(edge + 0.8, edge + 0.3, length(ball.xy / along - he.xy)) * smoothstep(0.0, 0.7, ball.z - he.z) * step(0.0, along) * see_at.w;
}

bool gone(vec3 at, vec2 pixel, mat4 view, mat4 back) {
	vec3 he = (view * vec4(see_at.xyz, 1.0)).xyz;
	float along = at.z / he.z;
	float wide = 2.1 + hole(along);
	vec2 off = at.xy / along - he.xy;
	float open = smoothstep(wide, wide * 0.72, length(off)) * smoothstep(0.5, 1.0, at.z - he.z);
	// The foot of things stays, to show where nobody can walk.
	open *= smoothstep(-0.1, 0.5, (back * vec4(at, 1.0)).y - see_at.y) * see_at.w;
	return open > grit(pixel);
}
