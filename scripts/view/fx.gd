class_name Fx extends Node2D
## Hafif parçacık havuzu (sabit bellek).
const MAX := 220
var a: Array = []      # [x,y,vx,vy,life,max,size,tex,color,grav,rot,vr,grow]
var t := 0.0
func add(x: float, y: float, vx: float, vy: float, life: float, size: float, tex: String, col: Color, g := 0.0, vr := 0.0, grow := 0.0) -> void:
	if a.size() >= MAX: a.pop_front()
	a.append([x, y, vx, vy, life, life, size, tex, col, g, randf() * TAU if vr != 0.0 else 0.0, vr, grow])
func burst(x: float, y: float, n: int, sp: float, tex: String, col: Color, size := 8.0, g := 500.0, life := 0.7) -> void:
	for i in n:
		var d := Vector2.from_angle(randf() * TAU) * sp * randf_range(0.35, 1.0)
		add(x, y, d.x, d.y - sp * 0.35, life * randf_range(0.6, 1.1), size * randf_range(0.6, 1.2), tex, col, g, randf_range(-9, 9))
func dust(x: float, y: float, dir: float, n := 3, k := 1.0) -> void:
	for i in n: add(x + randf_range(-6, 6), y - 3.0, -dir * randf_range(20, 90) * k, randf_range(-46, -8), randf_range(0.25, 0.5), randf_range(7, 14) * k, "puff", Color(1, 0.98, 0.9, 0.62), -30.0, 0.0, 14.0)
func _process(dt: float) -> void:
	t += dt
	var i := a.size() - 1
	while i >= 0:
		var p: Array = a[i]
		p[4] -= dt
		if p[4] <= 0.0: a.remove_at(i)
		else: p[3] += p[9] * dt; p[0] += p[2] * dt; p[1] += p[3] * dt; p[10] += p[11] * dt; p[6] += p[12] * dt
		i -= 1
	queue_redraw()
func _draw() -> void:
	for p in a:
		var u: float = p[4] / p[5]
		var tx := Art.tex(p[7]); var ts := tx.get_size(); var h: float = p[6]; var w := h * ts.x / ts.y
		var c: Color = p[8]
		draw_set_transform(Vector2(p[0], p[1]), p[10])
		draw_texture_rect(tx, Rect2(-w * 0.5, -h * 0.5, w, h), false, Color(c, c.a * minf(1.0, u * 2.0)))
	draw_set_transform(Vector2.ZERO)
