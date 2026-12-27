class_name Backdrop extends Node2D
## Paralaks arka plan: gökyüzü, güneş/ay, bulutlar, üç tekrar eden tepe katmanı, ışık hüzmeleri.
var theme := "sabah"
var cam := Vector2.ZERO
var ground_y := 0.0
var t := 0.0
var _sky: GradientTexture2D
var _clouds: Array = []
var _stars := PackedVector2Array()
var _birds: Array = []
var low := false

func setup(th: String, gy: float, q_low: bool) -> void:
	theme = th; ground_y = gy; low = q_low
	var g := Gradient.new(); var s: Array = Art.SKY[th]
	g.colors = PackedColorArray([s[0], s[1], s[2]]); g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	_sky = GradientTexture2D.new(); _sky.gradient = g; _sky.fill_to = Vector2(0, 1); _sky.width = 4; _sky.height = 256
	var r := RandomNumberGenerator.new(); r.seed = 5
	_clouds.clear(); _stars.clear(); _birds.clear()
	for i in 9: _clouds.append([r.randf() * 2400.0, r.randf_range(20, 330), r.randf_range(0.55, 1.5), r.randi() % 3, r.randf_range(0.03, 0.11)])
	for i in 110: _stars.append(Vector2(r.randf(), r.randf() * 0.7))
	for i in 5: _birds.append([r.randf() * 2000.0, r.randf_range(60, 240), r.randf_range(24, 46)])
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

func _process(dt: float) -> void: t += dt; queue_redraw()

func _draw() -> void:
	if _sky == null: return
	var vp := get_viewport_rect().size
	var s: Array = Art.SKY[theme]
	draw_texture_rect(_sky, Rect2(Vector2(-8, -8), vp + Vector2(16, 16)), false)
	var sun: Vector2 = s[3] * vp
	var glow := Art.tex("glow")
	if theme == "gece":
		for i in _stars.size():
			var q := _stars[i] * vp; var a := 0.45 + 0.45 * sin(t * 1.4 + i * 1.7)
			draw_texture_rect(glow, Rect2(q - Vector2.ONE * 4.0, Vector2.ONE * (6.0 + i % 4 * 2)), false, Color(1, 1, 1, a))
	var sc: Color = s[4]
	draw_texture_rect(glow, Rect2(sun - Vector2.ONE * 330.0, Vector2.ONE * 660.0), false, Color(sc, 0.55))
	draw_texture_rect(glow, Rect2(sun - Vector2.ONE * 130.0, Vector2.ONE * 260.0), false, Color(sc, 0.9))
	draw_circle(sun, 46.0, sc.lerp(Color.WHITE, 0.55), true, -1.0, true)
	var cl := Color(1, 1, 1, 0.85) if theme != "gece" else Color(0.45, 0.48, 0.85, 0.5)
	if theme == "gunbatimi": cl = Color(1.0, 0.72, 0.62, 0.75)
	for c in (_clouds.slice(0, 4) if low else _clouds):
		var w: float = 320.0 * c[2]
		var x := fposmod(c[0] + t * 9.0 * c[2] - cam.x * c[4], vp.x + w + 200.0) - w - 60.0
		draw_texture_rect(Art.tex("cloud%d" % c[3]), Rect2(x, c[1] - (cam.y - ground_y) * c[4] * 0.6, w, 130.0 * c[2]), false, Color(cl, cl.a * (0.55 + c[4] * 4.0)))
	if theme != "gece":
		for b in _birds:
			var x := fposmod(b[0] + t * b[2] - cam.x * 0.12, vp.x + 200.0) - 100.0
			var f := sin(t * 7.0 + b[0]) * 5.0
			draw_polyline(PackedVector2Array([Vector2(x - 11, b[1] - f), Vector2(x - 4, b[1] - 2), Vector2(x, b[1] + 1), Vector2(x + 4, b[1] - 2), Vector2(x + 11, b[1] - f)]), Color(s[0].darkened(0.35), 0.7), 2.0, true)
	# Öndeki katmanın kapattığı alt kısımlar çizilmez (mobil dolgu maliyeti)
	var yn := _top("near", 0.33, vp, 0.60, 1.2); var ym := _top("mid", 0.17, vp, 0.52, 1.25)
	_layer("far", 0.09, 0.07, vp, 0.46, 1.15, ym + 560.0 * 1.25 * vp.y / 720.0 * 0.66)
	_layer("mid", 0.22, 0.17, vp, 0.52, 1.25, yn + 560.0 * 1.2 * vp.y / 720.0 * 0.76)
	_layer("near", 0.42, 0.33, vp, 0.60, 1.2, vp.y)

func _top(_n: String, py: float, vp: Vector2, base: float, sc: float) -> float:
	return maxf(vp.y * base - 560.0 * sc * vp.y / 720.0 * 0.42 - (cam.y - ground_y) * py, vp.y * 0.1)

func _layer(n: String, px: float, py: float, vp: Vector2, base: float, sc: float, bottom: float) -> void:
	var tex := Art.tex("%s_bg_%s" % [theme, n])
	var k := sc * vp.y / 720.0
	var y := _top(n, py, vp, base, sc)
	var th := tex.get_height()
	var h := minf(th * k, minf(bottom, vp.y) - y)
	if h <= 0.0: return
	var u := cam.x * px / k
	draw_texture_rect_region(tex, Rect2(0, y, vp.x, h), Rect2(u, 0, vp.x / k, h / k))
	if n == "near" and y + th * k < vp.y:
		draw_texture_rect_region(tex, Rect2(0, y + th * k - 1.0, vp.x, vp.y - y - th * k + 1.0), Rect2(u, th - 3, vp.x / k, 2))
