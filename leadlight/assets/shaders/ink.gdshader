shader_type spatial;
// The thin line around solid things: the same shape, a little larger and inside out.
render_mode unshaded, cull_front, shadows_disabled;
#include "paint.gdshaderinc"
#include "sway.gdshaderinc"
uniform vec3 ink : source_color = vec3(0.24, 0.17, 0.27);
uniform float width = 0.00126;
uniform float behind = 0.0;  // sets the line back in metres, so it does not come through thin cloth
uniform float own_normals = 0.0;  // 1 for moving figures, whose smooth normals would not follow

void vertex() {
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * mix(unfold(UV2), NORMAL, own_normals));
	vec4 at = MODELVIEW_MATRIX * vec4(sway(VERTEX, NORMAL, UV, COLOR, TIME), 1.0);
	// The same width on screen at any distance, and thinner far away.
	at.xyz += n * width * min(-at.z, 26.0);
	at.xyz += normalize(at.xyz) * behind;
	// Lines cast no shadow.
	POSITION = IN_SHADOW_PASS ? vec4(2.0, 2.0, 2.0, 1.0) : PROJECTION_MATRIX * at;
}

void fragment() {
	ALBEDO = ink;
}
