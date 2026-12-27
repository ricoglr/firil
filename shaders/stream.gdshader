shader_type canvas_item;
uniform float power = 0.4;
void fragment() {
	float v = abs(UV.y - 0.5) * 2.0;
	float x = UV.x;
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		float y = 0.5 + 0.30 * sin(x * (5.0 + f * 1.7) - TIME * (5.0 + f) + f * 2.1);
		a += smoothstep(0.10, 0.0, abs(UV.y - y)) * (0.45 + 0.55 * sin(x * 9.0 - TIME * 13.0 + f * 2.0));
	}
	a = clamp(a, 0.0, 1.0) * (1.0 - v * v) + (1.0 - v) * 0.22;
	COLOR = vec4(mix(COLOR.rgb, vec3(1.0), 0.45 * a), a * (0.25 + 0.75 * power) * COLOR.a);
}
