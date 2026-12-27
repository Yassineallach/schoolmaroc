// The painted sky all round the islands. Closed islands and the edges of clouds fade into it.
uniform sampler2D heaven_map : filter_linear_mipmap, repeat_disable;  // lightness, cloud, gold; straight down is in its middle
uniform vec3 top : source_color = vec3(0.31, 0.7, 0.81);  // open sky towards the bright side
uniform vec3 deep : source_color = vec3(0.06, 0.34, 0.7);  // and away from it
uniform vec3 low : source_color = vec3(0.96, 0.89, 0.85);  // the pale middle
uniform vec3 cream : source_color = vec3(1.0, 0.94, 0.86);
uniform vec3 rose : source_color = vec3(0.96, 0.56, 0.57);
uniform vec3 shade : source_color = vec3(0.72, 0.41, 0.54);
uniform vec3 glow : source_color = vec3(0.99, 0.7, 0.4);
uniform float dark = 0.0;  // 1 at night
const float REACH = 2.0595;  // how far the map goes from straight down
const vec3 BLUE = vec3(0.803, -0.421, 0.421);  // the middle of the open side

vec3 open_sky(vec3 way) {
	float k = dot(way, BLUE);
	return mix(mix(low, top, smoothstep(0.1, 0.62, k)), deep, smoothstep(0.52, 1.0, k));
}

// Paint from full shade to full light, by way of rose or gold.
vec3 fleece(float light, float gold) {
	vec3 c = mix(shade, mix(rose, glow, 0.85 * gold), smoothstep(0.04, 0.36, light));
	c = mix(c, mix(low, cream, 0.5), smoothstep(0.42, 0.78, light));
	return mix(c, cream, smoothstep(0.75, 1.0, light));
}

vec2 heaven_at(vec3 way) {
	return way.xz / max(length(way.xz), 0.0001) * acos(clamp(-way.y, -1.0, 1.0)) / REACH * 0.5 + 0.5;
}
