shader_type canvas_item;
uniform vec2 size = vec2(100.0, 400.0);
uniform vec4 col : source_color = vec4(0.62, 0.92, 0.96, 0.86);
void fragment() {
	vec2 p = UV * size;
	float e = 6.0 + 4.0 * sin(p.y * 0.03 - TIME * 5.0);
	float a = smoothstep(0.0, e, p.x) * smoothstep(0.0, e, size.x - p.x);
	float s = sin(p.x * 0.23 + sin(p.y * 0.01 - TIME * 3.0) * 0.8) * 0.5 + 0.5;
	float s2 = sin(p.x * 0.11 + 2.0 + sin(p.y * 0.016 - TIME * 4.4)) * 0.5 + 0.5;
	float run = sin(p.y * 0.045 - TIME * 11.0 + p.x * 0.4) * 0.5 + 0.5;
	vec3 c = mix(col.rgb * 0.82, vec3(1.0), s * 0.35 + step(0.72, s2 * (0.6 + 0.4 * run)) * 0.4);
	COLOR = vec4(c, a * col.a);
}
