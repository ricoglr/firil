class_name Kit
## Arayüz dili: mürekkep yeşili, krem, kadife çiçeği. Tüm ekranlar bu parçalarla kurulur.
const INK := Color("15363d")
const CREAM := Color("fff4dc")
const GOLD := Color("ffbe4d")
const CORAL := Color("ef6548")
static var _t: Theme
static var head: Font
static var body: Font

static func fonts() -> void:
	if head: return
	head = _pair("grandstander-latin-800-normal", "grandstander-latin-ext-800-normal"); body = _pair("alegreya-sans-latin-700-normal", "alegreya-sans-latin-ext-700-normal")
static func _pair(a: String, b: String) -> Font:
	var f := FontVariation.new(); f.base_font = load("res://assets/fonts/%s.woff2" % a); f.fallbacks = [load("res://assets/fonts/%s.woff2" % b)]; return f

static func box(c: Color, r := 18, pad := 16, border := 0, bc := Color.WHITE) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c
	s.corner_radius_top_left = r; s.corner_radius_top_right = r + 6; s.corner_radius_bottom_right = r - 2; s.corner_radius_bottom_left = r + 4
	s.content_margin_left = pad * 1.4; s.content_margin_right = pad * 1.4; s.content_margin_top = pad * 0.62; s.content_margin_bottom = pad * 0.62
	if border: s.set_border_width_all(border); s.border_color = bc
	s.anti_aliasing = true; return s

static func theme() -> Theme:
	if _t: return _t
	fonts(); _t = Theme.new(); _t.default_font = body; _t.default_font_size = 27
	_t.set_color("font_color", "Label", CREAM)
	for st in [["normal", CREAM, 0], ["hover", Color("ffffff"), 0], ["pressed", GOLD, 0], ["disabled", Color(0.6, 0.7, 0.7, 0.5), 0]]:
		_t.set_stylebox(st[0], "Button", box(st[1], 18, 18))
	_t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), 20, 18, 4, GOLD))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: _t.set_color(c, "Button", INK)
	_t.set_color("font_disabled_color", "Button", Color(INK, 0.6)); _t.set_font("font", "Button", head); _t.set_font_size("font_size", "Button", 27)
	_t.set_stylebox("panel", "PanelContainer", box(Color("123038f0"), 30, 26))
	var g := box(Color(1, 1, 1, 0.22), 8, 0); g.content_margin_top = 6; g.content_margin_bottom = 6
	var a := box(GOLD, 8, 0); a.content_margin_top = 6; a.content_margin_bottom = 6
	_t.set_stylebox("slider", "HSlider", g); _t.set_stylebox("grabber_area", "HSlider", a); _t.set_stylebox("grabber_area_highlight", "HSlider", a)
	var img := GradientTexture2D.new(); img.fill = GradientTexture2D.FILL_RADIAL; img.fill_from = Vector2(0.5, 0.5); img.fill_to = Vector2(1.0, 0.5); img.width = 40; img.height = 40
	var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, 0.9, 1.0]); gr.colors = PackedColorArray([CREAM, CREAM, Color(CREAM, 0)]); img.gradient = gr
	for n in ["grabber", "grabber_highlight"]: _t.set_icon(n, "HSlider", img)
	return _t

static func button(text: String, cb: Callable, primary := false, minw := 0.0) -> Button:
	var b := Button.new(); b.text = text; b.custom_minimum_size = Vector2(minw, 62)
	if primary:
		b.add_theme_stylebox_override("normal", box(CORAL, 20, 20)); b.add_theme_stylebox_override("hover", box(CORAL.lightened(0.12), 20, 20)); b.add_theme_stylebox_override("pressed", box(GOLD, 20, 20))
		for c in ["font_color", "font_hover_color", "font_focus_color"]: b.add_theme_color_override(c, Color.WHITE)
	b.pressed.connect(func() -> void: Sfx.play("ui", randf_range(0.95, 1.05)); cb.call())
	return b
static func label(text: String, size := 27, font: Font = null, col := CREAM) -> Label:
	var l := Label.new(); l.text = text; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col)
	if font: l.add_theme_font_override("font", font)
	return l
static func vbox(sep := 14) -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v
static func hbox(sep := 14) -> HBoxContainer: var v := HBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v
static func center(c: Control) -> CenterContainer:
	var x := CenterContainer.new(); x.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); x.add_child(c); return x
static func slider(v: float, lo: float, hi: float, cb: Callable) -> HSlider:
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = 0.01; s.value = v; s.custom_minimum_size = Vector2(300, 46); s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(cb); return s
static func clock(t: float) -> String: return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)]

## Çentik/kamera deliği payı (tuval birimiyle): x sol, y üst, z sağ, w alt
static func safe(vp: Vector2) -> Vector4:
	if not OS.has_feature("mobile"): return Vector4.ZERO
	var win := Vector2(DisplayServer.window_get_size()); var r := DisplayServer.get_display_safe_area()
	if win.x <= 0 or r.size.x <= 0: return Vector4.ZERO
	var k := vp.x / win.x
	return Vector4(maxf(r.position.x, 0), maxf(r.position.y, 0), maxf(win.x - r.end.x, 0), maxf(win.y - r.end.y, 0)) * k
