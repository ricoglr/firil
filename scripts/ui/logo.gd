class_name Logo extends Control
var t := 0.0
func _process(d: float) -> void: t += d; queue_redraw()
func _draw() -> void:
	var s := Kit.safe(size); var x := 84.0 + s.x; var y := size.y * 0.36; var fs := 158
	for c in "FIRIL":
		var w := Kit.head.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var o := sin(t * 1.6 + x * 0.01) * 4.0
		if c == "I":        # noktasız I'ların tepesinde dönen tohum kanatları
			for k in 2:
				var a := cos(t * 2.4 + x + k * PI); draw_set_transform(Vector2(x + w * 0.5, y - fs * 0.80 + o), -0.24 * signf(a), Vector2(a * 1.05, 0.95)); draw_texture_rect(Art.tex("hero_wing"), Rect2(-4, -17, 78, 34), false)
			draw_set_transform(Vector2.ZERO)
		draw_string_outline(Kit.head, Vector2(x, y + o + 6), c, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 26, Color(Kit.INK, 0.9)); draw_string_outline(Kit.head, Vector2(x, y + o), c, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 22, Kit.INK); draw_string(Kit.head, Vector2(x, y + o), c, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Kit.CREAM if c != "I" else Kit.GOLD); x += w + 5
	draw_string_outline(Kit.body, Vector2(90 + s.x, y + 48), "Rüzgârın Tohumu", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, 10, Kit.INK); draw_string(Kit.body, Vector2(90 + s.x, y + 48), "Rüzgârın Tohumu", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Kit.CREAM)
