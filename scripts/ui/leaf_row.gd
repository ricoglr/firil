class_name LeafRow extends Control
## Bölüm değerlendirmesi: üç rüzgâr yaprağı (bitiren, kâşif, yel)
const COL := [Color("7cc64c"), Color("4fc4d8"), Color("ff8a4d")]
const NAME := ["Vardın", "Üç çan", "Yel gibi"]
var leaves := 0
var old := 0
var t := 0.0
static func leaf(c: CanvasItem, p: Vector2, r: float, i: int, on: bool) -> void:
	c.draw_set_transform(p, -0.7, Vector2(r / 7.0, r / 7.0)); c.draw_texture_rect(Art.tex("leafbit"), Rect2(-10, -6, 20, 12), false, COL[i] if on else Color(0.3, 0.45, 0.5, 0.35)); c.draw_set_transform(Vector2.ZERO)
func _process(d: float) -> void:
	var n := int(t / 0.45); t += d
	if int(t / 0.45) != n and n < 3 and leaves >> n & 1: Sfx.play("check", 1.0 + n * 0.15)
	queue_redraw()
func _draw() -> void:
	for i in 3:
		var p := Vector2(size.x * (0.2 + i * 0.3), 62); var a := clampf((t - i * 0.45) / 0.3, 0.0, 1.0)
		leaf(self, p, 38.0, i, false)
		if leaves >> i & 1 and a > 0.0: leaf(self, p, 38.0 * (1.0 + (1.0 - a) * 1.6), i, true)
		var w := Kit.body.get_string_size(NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x; draw_string(Kit.body, Vector2(p.x - w * 0.5, 142), NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Kit.CREAM if leaves >> i & 1 else Color(Kit.CREAM, 0.5))
