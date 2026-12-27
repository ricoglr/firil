shader_type canvas_item;
// Kostüm renkleri: dokuyu değiştirmeden ton çevirir
uniform float hue = 0.0;
uniform float sat = 1.0;
uniform float val = 1.0;
uniform float flash = 0.0;
void fragment() {
	vec4 c = COLOR;
	const mat3 y = mat3(vec3(0.299, 0.596, 0.211), vec3(0.587, -0.274, -0.523), vec3(0.114, -0.322, 0.312));
	const mat3 r = mat3(vec3(1.0, 1.0, 1.0), vec3(0.956, -0.272, -1.106), vec3(0.621, -0.647, 1.703));
	vec3 q = y * c.rgb;
	float cs = cos(hue); float sn = sin(hue);
	q.yz = mat2(vec2(cs, sn), vec2(-sn, cs)) * q.yz * sat;
	q.x *= val;
	c.rgb = mix(clamp(r * q, 0.0, 1.0), vec3(1.0), flash);
	COLOR = c;
}
