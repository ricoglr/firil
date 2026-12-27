class_name LevelPic extends Control
var theme_id := "sabah"
var open := true
func _draw() -> void:
	var s: Array = Art.SKY[theme_id]; var m := Color.WHITE if open else Color(0.6, 0.65, 0.7)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([s[0] * m, s[0] * m, s[2] * m, s[2] * m]))
	for q in [["far", 0.05], ["mid", 0.24], ["near", 0.40]]: draw_texture_rect_region(Art.tex("%s_bg_%s" % [theme_id, q[0]]), Rect2(0, size.y * q[1], size.x, size.x * 0.62), Rect2(120, 0, 900, 558), m)
	if not open: draw_string(Kit.head, Vector2(size.x * 0.5 - 40, size.y * 0.62), "kilitli", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Kit.CREAM)
