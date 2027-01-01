shader_type spatial;
// Low leaves and small flowers of plain colour.
// Vertex colour: red is the light, green 1 on petals, blue 1 in the middle of a flower.
render_mode cull_disabled, specular_disabled;
#include "paint.gdshaderinc"
#include "wind.gdshaderinc"
#include "lamp.gdshaderinc"
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec3 petals : source_color;
varying float kin;

void vertex() {
	VERTEX = blow(VERTEX, MODEL_MATRIX);
	kin = INSTANCE_CUSTOM.r - 0.5;
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float tone = COLOR.r + 0.16 * kin;
	vec3 leaf = mix(mix(low * 0.62, low, smoothstep(0.1, 0.4, tone)), high * vec3(1.06, 1.04, 0.92), smoothstep(0.35, 0.95, tone));
	vec3 bloom_ = petals * mix(0.72 + 0.4 * tone, 0.55, COLOR.b);
	vec3 c = mix(leaf, bloom_, step(0.5, COLOR.g));
	ALBEDO = dim(c);
	EMISSION = veiled(c * lamplight((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	ROUGHNESS = 1.0;
}

#include "light.gdshaderinc"
