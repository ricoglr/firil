class_name Hud extends Control
## Oyun içi göstergeler: yaprak canlar, polen, çanlar, süre, bağlamsal ipucu, boss sağlığı.
var g: Game
var tip := ""
var tipa := 0.0
var tippos := Vector2.ZERO
var banner := ""
var banner2 := ""
var bt := 0.0
var pop := {}

func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
func say(a: String, b: String, sec := 3.4) -> void: banner = a; banner2 = b; bt = sec
func bump(k: String) -> void: pop[k] = 0.3

func _process(dt: float) -> void:
	if g == null or g.world == null: return
	bt -= dt
	for k in pop: pop[k] = maxf(pop[k] - dt, 0.0)
	var want := ""
	for e in g.world.active:
		if e.k == Ent.HINT and absf(e.x - g.world.p.x) < 150.0 and absf(e.y - g.world.p.y) < 130.0: want = e.d.h; tippos = g.to_screen(Vector2(e.x, e.y - 66.0))
		elif e.k == Ent.DOOR and absf(e.x - g.world.p.x) < 44.0 and absf(e.y - g.world.p.y) < 60.0: want = "door"; tippos = g.to_screen(Vector2(e.x, e.y - 100.0))
	if want: tip = want
	tipa = move_toward(tipa, 1.0 if want else 0.0, dt * 5.0)
	queue_redraw()

func hint_text(id: String) -> String:
	var tm := Ctl.touch_mode
	var j := "Zıpla" if tm else Ctl.label("jump"); var d := "Sarmal düğme" if tm else Ctl.label("down"); var s := "Çift ok" if tm else Ctl.label("dash"); var a := "E düğmesi" if tm else Ctl.label("act")
	match id:
		"move": return "Oklarla koş" if tm else "%s ve %s ile koş" % [Ctl.label("left"), Ctl.label("right")]
		"jump": return "%s: zıpla. Basılı tutarsan daha yükseğe" % j
		"double": return "Havadayken bir kez daha %s" % j
		"roll": return "Yokuşta %s basılı tut: yuvarlan, kütüğü kır" % d
		"dash": return "%s: rüzgâr atılımı. Havada da olur" % s
		"snail": return "Dikenlinin üstüne basma, yuvarlanıp çarp (%s)" % d
		"stream": return "Rüzgâr Yolu yalnız hızlıları taşır. Yokuşta yuvarlan!"
		"skim": return "Hızla yuvarlanırsan suyun üstünde sekersin"
		"glide": return "Çift zıpladıktan sonra %s basılı tut: süzül" % j
		"chime": return "Çan çiçekleri: büyükten küçüğe dokun"
		"timer": return "Çiçek kapıyı kısa süre açar. Yokuşu kullan!"
		"wall": return "Duvara yaslan, %s: sekerek tırman" % j
		"boss": return "Boğum yamaca saplanınca özü açılır. Yuvarlanıp vur!"
		"door": return "%s: içeri gir" % a
	return ""

func _text(p: Vector2, s: String, size: int, col: Color, f: Font = null, out := 7) -> void:
	var fo: Font = f if f else Kit.head
	draw_string_outline(fo, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, out, Color(Kit.INK, col.a * 0.85)); draw_string(fo, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
func _img(n: String, c: Vector2, s: Vector2, col := Color.WHITE) -> void: draw_texture_rect(Art.tex(n), Rect2(c - s * 0.5, s), false, col)

func _draw() -> void:
	if g == null or g.world == null or g.attract: return
	var w := g.world; var sa := Kit.safe(size); var o := Vector2(26 + sa.x, 22 + sa.y)
	for i in 3:
		var k: float = 1.0 + pop.get("hp", 0.0) * 0.8
		_img("heart", o + Vector2(26 + i * 50, 28), Vector2(62, 62) * k, Color.WHITE if i < w.p.hp else Color(0.1, 0.2, 0.25, 0.4))
	_img("pollen", o + Vector2(26, 82), Vector2(50, 50) * (1.0 + pop.get("pollen", 0.0) * 0.9)); _text(o + Vector2(54, 95), str(w.pollen_n), 34, Kit.CREAM)
	var x := size.x - sa.z - 108.0
	for i in 3:
		var got := bool((w.bells | int(Save.level(w.level.id).bells)) >> i & 1)
		_img("bell", Vector2(x - (2 - i) * 46.0 - 12, o.y + 30), Vector2(48, 60) * (1.0 + pop.get("bell", 0.0)), Color.WHITE if got else Color(0.08, 0.2, 0.26, 0.45))
	var ts := Kit.clock(w.time); _text(Vector2(x - 118, o.y + 92), ts, 26, Color(Kit.CREAM, 0.9), Kit.body, 6)
	if tipa > 0.0 and tip:
		var s := hint_text(tip); var fs := 26; var tw := Kit.body.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2(clampf(tippos.x, tw * 0.5 + 40 + sa.x, size.x - tw * 0.5 - 40 - sa.z), clampf(tippos.y, 150, size.y - 60))
		var r := Rect2(p.x - tw * 0.5 - 22, p.y - 50 - tipa * 8, tw + 44, 50)
		draw_style_box(Kit.box(Color(Kit.CREAM, 0.96 * tipa), 16, 0), r); draw_colored_polygon(PackedVector2Array([Vector2(tippos.x - 9, r.end.y - 1), Vector2(tippos.x + 9, r.end.y - 1), Vector2(tippos.x, r.end.y + 11)]), Color(Kit.CREAM, 0.96 * tipa))
		draw_string(Kit.body, Vector2(r.position.x + 22, r.position.y + 34), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Kit.INK, tipa))
	if bt > 0.0:
		var a := clampf(minf(bt, 1.0) * 1.5, 0.0, 1.0)
		var tw := Kit.head.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x; var tw2 := Kit.body.get_string_size(banner2, HORIZONTAL_ALIGNMENT_LEFT, -1, 29).x
		_text(Vector2((size.x - tw) * 0.5, size.y * 0.21), banner, 58, Color(Kit.CREAM, a), null, 14); _text(Vector2((size.x - tw2) * 0.5, size.y * 0.21 + 44), banner2, 29, Color(Color("ffe2a0"), a), Kit.body, 8)
	if w.boss_on:
		for e in w.active:
			if e.k == Ent.BOSS:
				var c := Vector2(size.x * 0.5, size.y - sa.w - 44)
				_text(c + Vector2(-46, -26), "Boğum", 28, Kit.CREAM)
				for i in 4: draw_style_box(Kit.box(Kit.CORAL if i < e.hp else Color(Kit.INK, 0.6), 8, 0, 3, Kit.CREAM), Rect2(c.x - 158 + i * 80, c.y - 12, 74, 20))
