shader_type spatial;
// The dark line around solid things: the same shape, a little larger and inside out.
render_mode unshaded, cull_front, shadows_disabled;
#include "cel.gdshaderinc"
#include "sway.gdshaderinc"
uniform vec3 ink : source_color = vec3(0.09, 0.08, 0.14);
uniform vec3 thin_ink : source_color = vec3(0.24, 0.17, 0.27);  // for the painted look
uniform float width = 0.0021;
uniform float own_normals = 0.0;  // 1 for moving figures, whose smooth normals would not follow

void vertex() {
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * mix(unfold(UV2), NORMAL, own_normals));
	vec4 at = MODELVIEW_MATRIX * vec4(sway(VERTEX, NORMAL, UV, COLOR, TIME), 1.0);
	// The same width on screen at any distance, and thinner far away.
	at.xyz += n * width * (painted_look > 0.5 ? 0.6 : 1.0) * min(-at.z, 26.0);
	// Lines cast no shadow.
	POSITION = IN_SHADOW_PASS ? vec4(2.0, 2.0, 2.0, 1.0) : PROJECTION_MATRIX * at;
}

void fragment() {
	ALBEDO = painted_look > 0.5 ? thin_ink : ink;
}
