shader_type spatial;
// Solid things on the islands: stone, wood, bark, rock.
render_mode specular_disabled;
#include "cel.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float size = 1.0;  // repeats of the picture per unit
uniform float painted = 0.0;  // 1 when the vertex colour is a tint
uniform float steps = 5.0;
uniform float soft = 1.2;  // drops the finest detail of the picture
uniform float glow = 0.0;

void fragment() {
	vec3 c = flat_tones(texture(skin, UV * size, soft).rgb * tint, steps);
	c *= mix(vec3(1.0), pow(COLOR.rgb, vec3(2.2)), painted);
	ALBEDO = dim(c);
	EMISSION = c * glow;
	ROUGHNESS = 1.0;
}

#include "cel_light.gdshaderinc"
