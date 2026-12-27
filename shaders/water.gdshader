shader_type canvas_item;
uniform vec4 top_col : source_color = vec4(0.45, 0.9, 0.92, 0.72);
uniform vec4 deep_col : source_color = vec4(0.05, 0.3, 0.5, 0.82);
uniform vec2 size = vec2(500.0, 160.0);
uniform float flow = 0.0;
void fragment() {
	vec2 p = UV * size;
	float t = TIME;
	float s = 5.0 + 2.2 * sin(p.x * 0.035 + t * 1.8 - flow * t * 0.03) + 1.3 * sin(p.x * 0.09 - t * 2.6);
	float d = p.y - s;
	if (d < 0.0) discard;
	vec4 c = mix(top_col, deep_col, clamp(d / size.y * 1.2, 0.0, 1.0));
	float band = sin((p.x - flow * t) * 0.045 + sin(d * 0.09 + t) * 1.6) * sin(d * 0.16 - t * 0.5 + p.x * 0.01);
	c.rgb += smoothstep(0.72, 0.9, band) * 0.10 * (1.0 - d / size.y);
	c = mix(vec4(1.0, 1.0, 1.0, 0.95), c, smoothstep(1.6, 3.2, d));
	c = mix(vec4(0.8, 1.0, 1.0, c.a), c, 0.65 + 0.35 * smoothstep(4.0, 12.0, d));
	COLOR = c;
}
