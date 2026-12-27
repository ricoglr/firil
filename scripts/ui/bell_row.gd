class_name BellRow extends Control
var bells := 0
var leaves := 0
func _draw() -> void:
	for i in 3: draw_texture_rect(Art.tex("bell"), Rect2(i * 34 - 4, 4, 42, 53), false, Color.WHITE if bells >> i & 1 else Color(0.1, 0.25, 0.3, 0.22))
	for i in 3: LeafRow.leaf(self, Vector2(140 + i * 36, 32), 15.0, i, bool(leaves >> i & 1))
