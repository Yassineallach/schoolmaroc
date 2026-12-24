shader_type spatial;
// Solid things on the islands: stone, wood, bark, rock.
render_mode specular_disabled;
#include "paint.gdshaderinc"
#include "sway.gdshaderinc"
#include "lamp.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float size = 1.0;  // repeats of the picture per unit
uniform float painted = 0.0;  // 1 when the vertex colour is a tint
uniform float steps = 5.0;
uniform float soft = 1.2;  // drops the finest detail of the picture
uniform float glow = 0.0;
uniform float own_normals = 0.0;  // 1 for moving figures, which have no smooth normals
uniform float snow = 2.0;  // snow lies where a surface points up more than this

varying vec3 smooth_;

void vertex() {
	smooth_ = MODELVIEW_NORMAL_MATRIX * mix(unfold(UV2), NORMAL, own_normals);
	VERTEX = sway(VERTEX, NORMAL, UV, COLOR, TIME);
}

void fragment() {
	vec3 c = paint(texture(skin, UV * size, soft).rgb * tint, steps);
	c *= mix(vec3(1.0), pow(COLOR.rgb, vec3(2.2)), painted);
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y + (grey(texture(skin, UV * size, 2.0).rgb) - 0.4) * 0.35;
	vec3 white = mix(vec3(0.44, 0.56, 0.72), vec3(0.6, 0.7, 0.8), smoothstep(0.3, 0.33, grey(texture(skin, UV * size * 0.35, 1.0).rgb)));
	c = mix(c, white, smoothstep(snow, snow + 0.03, up));
	// Corners are rounded by the light, and their edges are worn bright.
	vec3 round_ = normalize(smooth_);
	c *= 1.0 + 0.2 * smoothstep(0.08, 0.36, 1.0 - dot(round_, NORMAL));
	c *= mix(vec3(0.8, 0.78, 0.88), vec3(1.06, 1.03, 0.97), smoothstep(-0.6, 0.8, up));
	NORMAL = normalize(mix(NORMAL, round_, 0.22));
	ALBEDO = dim(c);
	EMISSION = c * glow + c * lamplight((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	ROUGHNESS = 1.0;
}

#include "light.gdshaderinc"
