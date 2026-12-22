shader_type spatial;
// The dark line around solid things: the same shape, a little larger and inside out.
render_mode unshaded, cull_front, shadows_disabled;
#include "sway.gdshaderinc"
uniform vec3 ink : source_color = vec3(0.09, 0.08, 0.14);
uniform float width = 0.0021;
uniform float own_normals = 0.0;  // 1 for moving figures, whose smooth normals would not follow

vec3 unfold(vec2 e) {
	vec2 f = e * 2.0 - 1.0;
	vec3 n = vec3(f, 1.0 - abs(f.x) - abs(f.y));
	float t = max(-n.z, 0.0);
	n.xy += vec2(n.x >= 0.0 ? -t : t, n.y >= 0.0 ? -t : t);
	return normalize(n);
}

void vertex() {
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * mix(unfold(UV2), NORMAL, own_normals));
	vec4 at = MODELVIEW_MATRIX * vec4(sway(VERTEX, NORMAL, UV, COLOR, TIME), 1.0);
	// The same width on screen at any distance, and thinner far away.
	at.xyz += n * width * min(-at.z, 26.0);
	// Lines cast no shadow.
	POSITION = IN_SHADOW_PASS ? vec4(2.0, 2.0, 2.0, 1.0) : PROJECTION_MATRIX * at;
}

void fragment() {
	ALBEDO = ink;
}
