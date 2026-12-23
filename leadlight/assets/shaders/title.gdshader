shader_type canvas_item;
// Letters that rise one after another behind a line of running solder.
uniform float wide = 600.0;
uniform float run = 1.0;  // 0 before the first letter, 1 with all in place
varying float at;

void vertex() {
	at = VERTEX.x / wide;
	float up = clamp((run * 1.3 - at) / 0.22, 0.0, 1.0);
	VERTEX.y += 34.0 * pow(1.0 - up, 3.0);
}

void fragment() {
	float front = run * 1.3 - at;
	vec4 c = COLOR;
	c.a *= texture(TEXTURE, UV).a * smoothstep(0.0, 0.01, front);
	float hot = run < 1.0 ? exp(-max(front, 0.0) * 9.0) : 0.0;
	c.rgb = mix(c.rgb, mix(vec3(1.0, 0.55, 0.16), vec3(1.0, 0.95, 0.78), hot), min(1.0, hot * 1.4));
	COLOR = c;
}
