// The sky and how far things fade into it. The sky itself, the sea of cloud and the clouds share it, so no edge shows.
global uniform vec3 sun_way;
uniform vec3 top : source_color = vec3(0.31, 0.55, 0.74);
uniform vec3 low : source_color = vec3(1.0, 0.86, 0.71);
uniform vec3 haze : source_color = vec3(0.94, 0.81, 0.75);
uniform vec3 cream : source_color = vec3(1.0, 0.95, 0.88);  // where the light falls
uniform vec3 rose : source_color = vec3(1.0, 0.7, 0.6);
uniform vec3 shade : source_color = vec3(0.74, 0.44, 0.58);
uniform vec3 deep : source_color = vec3(0.19, 0.53, 0.73);  // open sky below
uniform vec3 glow : source_color = vec3(1.0, 0.66, 0.36);
uniform float dark = 0.0;  // 1 at night
const float DIP = -0.17;  // the horizon lies this far down, because the sea of cloud bends away

vec3 heaven(vec3 way) {
	float up = way.y - DIP;
	float near_sun = 0.5 + 0.5 * dot(normalize(way.xz + 0.0001), normalize(sun_way.xz));
	vec3 band = mix(haze, low, 0.35 + 0.45 * near_sun);
	band = mix(band, mix(glow, cream, 0.35), (0.6 - 0.35 * dark) * pow(near_sun, 5.0));
	vec3 c = mix(band, mix(haze, top, 0.55), smoothstep(0.0, 0.3, up));
	return mix(c, top, smoothstep(0.2, 0.8, up));
}

// Light from full shade (0) to full sun (1), through the warm tone between them.
vec3 fleece(float lit) {
	vec3 c = mix(shade, rose, smoothstep(0.05, 0.42, lit));
	return mix(c, mix(cream, rose, 0.8 * dark), smoothstep(0.42, 0.95, lit));
}
