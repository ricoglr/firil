shader_type canvas_item;
// Bitkiler: rüzgârda salınır, Fırıl yanından geçince eğilir
uniform float amp = 3.0;
uniform vec2 hero = vec2(-9999.0);
uniform float gust = 0.0;
void vertex() {
	vec2 o = INSTANCE_CUSTOM.xy;
	float k = (1.0 - UV.y) * (1.0 - UV.y);
	float w = sin(TIME * 1.5 + o.x * 0.013) + 0.4 * sin(TIME * 3.7 + o.x * 0.05);
	float d = o.x - hero.x;
	float near = exp(-d * d / 1800.0) * step(abs(o.y - hero.y), 70.0);
	VERTEX.x += k * (w * amp + near * gust * amp * 0.06);
}
