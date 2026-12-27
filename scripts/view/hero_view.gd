class_name HeroView extends Node2D
## Fırıl'ın çizimi: parçalı gövde + yay fizikli iki tohum kanadı. Kareler değil, hareketin kendisi canlandırılır.
var ph := 0.0
var spin := 0.0
var sq := 0.0
var sqv := 0.0
var lean := 0.0
var wa := [-2.5, -2.2]
var wv := [0.0, 0.0]
var blink := 2.0
var dspin := 0.0
var t := 0.0
var joy := 0.0
var wow := 0.0
var lastgs := 0.0
var idle := 0.0
var mat := ShaderMaterial.new()
var trail: PackedVector2Array = []
var state := "idle"
var _p: Hero

func _ready() -> void:
	mat.shader = load("res://shaders/hue.gdshader"); material = mat; reskin()
func reskin(id := "") -> void:
	var s: Dictionary = Save.skin()
	for q in Save.SKINS: if q.id == id: s = q
	mat.set_shader_parameter("hue", s.hue); mat.set_shader_parameter("sat", s.sat); mat.set_shader_parameter("val", s.val)

func kick(v: float) -> void: sqv += v

func update(p: Hero, dt: float, won := false) -> void:
	_p = p; t += dt
	var sp := p.speed()
	var v := p.gs if p.ground else p.vx
	# Yay: sıkışma-esneme
	sqv += (-sq * 420.0 - sqv * 21.0) * dt; sq = clampf(sq + sqv * dt, -0.34, 0.34)
	ph += p.gs * dt * 0.062 if p.ground else dt * 6.0
	spin += v * dt / 15.0 * (1.0 if p.ground else 1.4)
	dspin = maxf(dspin - dt * 2.7, 0.0); joy = maxf(joy - dt, 0.0); wow = maxf(wow - dt, 0.0)
	blink -= dt
	if blink < -0.13: blink = randf_range(1.6, 4.5)
	idle = idle + dt if p.ground and sp < 5.0 else 0.0
	var acc := (v - lastgs) / maxf(dt, 0.001); lastgs = v
	var tl := clampf(v / 900.0 + clampf(acc / 9000.0, -0.16, 0.16), -0.5, 0.5) * p.face
	if not p.ground: tl = clampf(p.vy / 2600.0, -0.2, 0.28)
	if p.water and not p.ground: tl = 0.5 if absf(p.vx) > 60.0 else 0.1
	lean = lerpf(lean, tl, 1.0 - exp(-12.0 * dt))
	state = "run" if sp > 12.0 else "idle"
	if not p.ground: state = "glide" if p.glide else ("wall" if p.wallt > 0.05 and p.vy > 90.0 else ("up" if p.vy < 0.0 else "fall"))
	if p.water and not p.ground: state = "swim"
	if p.roll: state = "slide" if p.ground and sp < 235.0 else "ball"
	if won: state = "win"
	# Kanat açıları (yüz sağa bakarken): havanın yönüne savrulur
	for i in 2:
		var tgt := -2.55 + i * 0.42 + sin(t * 2.1 + i) * 0.07
		match state:
			"run": tgt = lerpf(-2.5, -3.05, clampf(sp / 420.0, 0.0, 1.0)) + i * 0.3 + sin(t * (16.0 + sp * 0.03) + i * 1.3) * (0.05 + sp * 0.00022)
			"up": tgt = -3.5 + i * 0.25
			"fall": tgt = -1.95 + i * 0.5 + sin(t * 24.0 + i * 2.0) * 0.12
			"swim": tgt = -2.9 + i * 0.4 + sin(t * 9.0 + i) * 0.4
			"slide": tgt = -2.9 + i * 0.3
			"wall": tgt = -1.9 + i * 0.4
			"win": tgt = -2.0 + i * 0.9 + sin(t * 10.0 + i * 3.0) * 0.35
		wv[i] += ((tgt - wa[i]) * 260.0 - wv[i] * 17.0) * dt; wa[i] += wv[i] * dt
	mat.set_shader_parameter("flash", 0.55 if p.inv > 0.0 and fmod(p.inv, 0.18) > 0.09 and not won else 0.0)
	trail.insert(0, global_position + Vector2(0, -20))
	if trail.size() > 18: trail.resize(18)
	queue_redraw()

func _tex(n: String, at: Vector2, size: Vector2, rot := 0.0, sc := Vector2.ONE, col := Color.WHITE, base := Transform2D.IDENTITY) -> void:
	draw_set_transform_matrix(base * Transform2D(rot, sc, 0.0, at))
	draw_texture_rect(Art.tex(n), Rect2(-size * 0.5, size), false, col)

func _wing(root: Vector2, a: float, bend: float, ln: float, wd: float, base: Transform2D, shade := 1.0) -> void:
	draw_set_transform_matrix(base)
	var tx := Art.tex("hero_wing")
	var p := root; var ang := a; var col := Color(shade, shade, shade)
	var cols := PackedColorArray([col, col, col, col])
	var n := 5
	var lp := p; var ln2 := Vector2.from_angle(ang + PI * 0.5) * wd
	for i in range(1, n + 1):
		ang += bend / n
		p += Vector2.from_angle(ang) * ln / n
		var nn := Vector2.from_angle(ang + PI * 0.5) * wd
		var u0 := float(i - 1) / n; var u1 := float(i) / n
		draw_primitive(PackedVector2Array([lp - ln2, p - nn, p + nn, lp + ln2]), cols, PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]), tx)
		lp = p; ln2 = nn

func _draw() -> void:
	if _p == null: return
	var p := _p
	var sp := p.speed()
	# Akış şeridi
	if p.flow > 0.25 and trail.size() > 3:
		draw_set_transform_matrix(global_transform.affine_inverse())
		for i in range(1, trail.size()):
			if trail[i].distance_squared_to(trail[i - 1]) > 10000.0: break
			var a := (1.0 - float(i) / trail.size()) * (p.flow - 0.2)
			draw_line(trail[i - 1], trail[i], Color(1.0, 0.86, 0.5, a * 0.5), 20.0 * (1.0 - float(i) / trail.size()))
	var f := float(p.face)
	var gr := p.ang if p.ground else 0.0
	var sx := 1.0 - sq * 0.75; var sy := 1.0 + sq
	var base := Transform2D(gr, Vector2(f * sx, sy), 0.0, Vector2.ZERO)
	if state == "ball":
		var b := Transform2D(gr, Vector2(sx, sy), 0.0, Vector2.ZERO)
		var dirv := Vector2.from_angle(p.ang + (0.0 if p.gs >= 0 else PI)) if p.ground else Vector2(p.vx, p.vy).normalized()
		dirv = dirv.rotated(-gr)
		_wing(Vector2(0, -15) - dirv * 8.0, (-dirv).angle() + 0.22 + sin(t * 30.0) * 0.12, 0.2, 26.0, 7.0, b)
		_wing(Vector2(0, -15) - dirv * 8.0, (-dirv).angle() - 0.25 + sin(t * 30.0 + 2.0) * 0.12, -0.2, 24.0, 7.0, b, 0.86)
		_tex("hero_ball", Vector2(0, -15), Vector2(35, 35), spin, Vector2.ONE, Color.WHITE, b)
		draw_set_transform_matrix(Transform2D.IDENTITY); return
	var bob := 0.0; var body_rot := lean; var by := -23.0
	var ff := [Vector2(-5, -3), Vector2(6, -3)]; var fr := [0.0, 0.0]
	var hh := [Vector2(-13, -19), Vector2(14, -18)]
	match state:
		"idle":
			by += sin(t * 2.6) * 0.7; hh[0].y += sin(t * 2.6 + 0.6); hh[1].y += sin(t * 2.6 + 0.6)
			if p.pin & Hero.DOWN: by += 5.0
		"run":
			var st := clampf(sp / 300.0, 0.25, 1.0)
			for i in 2:
				var a := ph * f + i * PI
				ff[i] = Vector2(cos(a) * 13.0 * st, -3.0 - maxf(0.0, -sin(a)) * 11.0 * st); fr[i] = clampf(sin(a), -0.2, 1.0) * -0.7 * st
				hh[i] = Vector2(-3 + i * 7 + cos(a + PI) * 13.0 * st, -19.0 - absf(cos(a)) * 3.0)
			bob = absf(sin(ph)) * 3.2 * st; by -= bob
			if sp > 430.0: hh = [Vector2(-15, -22), Vector2(-9, -17)]
		"up": ff = [Vector2(-7, -1), Vector2(5, -6)]; fr = [0.5, 0.1]; hh = [Vector2(-12, -29), Vector2(15, -30)]
		"fall": ff = [Vector2(-6, -5), Vector2(7, -3)]; fr = [-0.1, -0.25]; hh = [Vector2(-16, -30 + sin(t * 22.0) * 2.0), Vector2(17, -31 - sin(t * 22.0) * 2.0)]
		"glide": ff = [Vector2(-5, -1 + sin(t * 5.0)), Vector2(4, -2 - sin(t * 5.0))]; fr = [0.5, 0.35]; hh = [Vector2(-13, -26), Vector2(14, -26)]; body_rot = clampf(p.vx / 1400.0 * f, -0.2, 0.25)
		"wall": ff = [Vector2(7, -3), Vector2(8, -12)]; fr = [-0.9, -0.9]; hh = [Vector2(14, -30), Vector2(13, -22)]; body_rot = -0.12
		"slide": by = -14.0; body_rot = -1.0; ff = [Vector2(15, -5), Vector2(18, -9)]; fr = [-0.6, -0.5]; hh = [Vector2(-12, -5), Vector2(4, -22)]
		"swim": ff = [Vector2(-10, -7 + sin(t * 11.0) * 5.0), Vector2(-7, -6 - sin(t * 11.0) * 5.0)]; fr = [0.9, 0.9]; hh = [Vector2(-10 + cos(t * 6.0) * 8, -20), Vector2(12 + cos(t * 6.0) * 8, -21)]
		"win": by -= absf(sin(t * 6.0)) * 9.0; hh = [Vector2(-16, -36 + sin(t * 12.0) * 3.0), Vector2(17, -36 - sin(t * 12.0) * 3.0)]; ff[0].y -= absf(sin(t * 6.0)) * 7.0; ff[1].y -= absf(sin(t * 6.0)) * 7.0
	var tr := base
	if dspin > 0.0: tr = base * Transform2D(-TAU * (1.0 - pow(1.0 - minf(dspin, 1.0), 2.0)), Vector2(0, -22)) * Transform2D(0.0, Vector2(0, 22))
	var bx := Transform2D(body_rot, Vector2(0, by)) * Transform2D(0.0, Vector2(0, 23))      # gövde yereli: tabanı 0
	var rootp := Vector2(-3, -40)
	var rotor := state == "glide" or dspin > 0.05
	if not rotor: _wing(rootp + Vector2(-2, 1), wa[1], clampf(wv[1] * -0.05, -0.7, 0.7) + 0.3, 36.0, 8.2, tr * bx, 0.8)
	_tex("hero_foot", ff[0], Vector2(16, 10.6), fr[0], Vector2.ONE, Color(0.78, 0.78, 0.82), tr)
	_tex("hero_hand", hh[0], Vector2(8.4, 8.4), 0.0, Vector2.ONE, Color(0.82, 0.8, 0.82), tr)
	_tex("hero_body", Vector2(0, -23), Vector2(42, 42), 0.0, Vector2.ONE, Color.WHITE, tr * bx)
	var eye := "hero_eye_open"
	if wow > 0.0 or p.inv > 1.0: eye = "hero_eye_wow"
	elif joy > 0.0 or state == "win": eye = "hero_eye_shut"
	var ey := 0.12 if blink < 0.0 and eye == "hero_eye_open" else 1.0
	_tex(eye, Vector2(7.6, -22.0 + (1.0 if state == "up" else 0.0) * -1.2), Vector2(17, 12), 0.0, Vector2(1, ey), Color.WHITE, tr * bx)
	if state == "run" and sp > 380.0:        # hızda ayaklar çarka dönüşür
		for k in 3: _tex("hero_foot", Vector2(cos(ph * f * 1.7 + k * 2.1) * 12.0, -7.0 + sin(ph * f * 1.7 + k * 2.1) * 6.0), Vector2(16, 10.6), ph * f * 1.7 + k * 2.1, Vector2.ONE, Color(1, 1, 1, 0.55), tr)
	else: _tex("hero_foot", ff[1], Vector2(16, 10.6), fr[1], Vector2.ONE, Color.WHITE, tr)
	_tex("hero_hand", hh[1], Vector2(8.4, 8.4), 0.0, Vector2.ONE, Color.WHITE, tr)
	if rotor:                                 # akçaağaç tohumu gibi döner
		var a := t * (26.0 if state == "glide" else 34.0)
		for i in 2:
			var c := cos(a + i * PI)
			_wing(Vector2(0, -42), 0.0 if c > 0.0 else PI, (-0.35 if c > 0.0 else 0.35), 42.0 * maxf(absf(c), 0.12), 8.0 * (0.55 + 0.45 * absf(sin(a))), tr * bx, 0.9 + 0.1 * sin(a))
	else: _wing(rootp, wa[0], clampf(wv[0] * -0.05, -0.7, 0.7) + 0.25, 40.0, 9.0, tr * bx)
	draw_set_transform_matrix(Transform2D.IDENTITY)
