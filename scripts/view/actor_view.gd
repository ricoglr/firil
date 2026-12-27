class_name ActorView extends Node2D
## Düşmanlar, mekanizmalar, toplanabilirler. `front` ikinci katmanı çizer.
var w: World
var t := 0.0
var view := Rect2()
var bounce := {}        # nesne kimliği -> kalan zıplama zamanı
var old_bells := 0      # önceki oyunlarda bulunan çanlar soluk görünür
var bossroll := 0.0
var bossx := 0.0

func _i(n: String, x: float, y: float, sw: float, sh: float, ax := 0.5, ay := 1.0, rot := 0.0, sx := 1.0, sy := 1.0, c := Color.WHITE) -> void:
	draw_set_transform(Vector2(x, y), rot, Vector2(sx, sy))
	draw_texture_rect(Art.tex(n), Rect2(-sw * ax, -sh * ay, sw, sh), false, c)

func update(dt: float) -> void:
	t += dt
	for k in bounce.keys():
		bounce[k] -= dt
		if bounce[k] <= 0.0: bounce.erase(k)
	queue_redraw()

func _draw() -> void:
	if w == null: return
	for r in w.level.drafts:
		if r.x1 < view.position.x or r.x0 > view.end.x: continue
		for i in 15:
			var x := lerpf(r.x0 + 10, r.x1 - 10, fposmod(i * 0.618, 1.0)); var h: float = r.y1 - r.y0
			var y: float = r.y1 - fposmod(t * (r.pow * 0.9 + i % 4 * 40) + i * h * 0.37, h)
			var e := minf(1.0, minf(r.y1 - y, y - r.y0) / 120.0)
			_i("streak", x + sin(t * 2.0 + i) * 7.0, y, 84, 6, 0.5, 0.5, -PI * 0.5, 1, 1, Color(1, 1, 1, 0.55 * e))
			if i % 4 == 0: _i("leafbit", x + sin(t * 3.0 + i) * 16.0, y, 9, 5, 0.5, 0.5, t * 4.0 + i, 1, 1, Color(Art.TINT[w.level.theme], 0.85 * e))
	for q in range(floori(view.position.x / 256.0), floori(view.end.x / 256.0) + 1):
		if not w.level.pbucket.has(q): continue
		for i: int in w.level.pbucket[q]:
			if w.taken[i]: continue
			var p := w.level.pollen[i]
			if p.y < view.position.y or p.y > view.end.y: continue
			var s := 1.0 + 0.09 * sin(t * 4.0 + p.x * 0.03)
			_i("pollen", p.x, p.y + sin(t * 2.6 + p.x * 0.02) * 2.5, 25, 25, 0.5, 0.5, 0.0, s, s)
	for e in w.ents:
		if e.x < view.position.x - 120.0 or e.x > view.end.x + 120.0 or e.y < view.position.y - 100.0 or e.y > view.end.y + 460.0: continue
		_ent(e)
	for s in w.shots:
		if s[4] == 1:
			for k in 3: _i("thorn", s[0] - signf(s[2]) * k * 13.0, s[1] + 4.0, 34 - k * 7, 30 - k * 8, 0.5, 1.0, 0.0, 1.0, 1.0 + 0.2 * sin(t * 30 + k))
		else: _i("seed", s[0], s[1], 17, 17, 0.5, 0.5, t * 9.0)
	draw_set_transform(Vector2.ZERO)

func _ent(e: Ent) -> void:
	var b: float = bounce.get(e.id, 0.0)
	match e.k:
		Ent.WALKER:
			if e.st == 0:
				var a := e.t * 11.0
				_i("kfoot", e.x - 6 + cos(a) * 5, e.y - maxf(0, sin(a)) * 5, 13, 8.4, 0.5, 1.0, 0, e.dir); _i("kfoot", e.x + 6 - cos(a) * 5, e.y - maxf(0, -sin(a)) * 5, 13, 8.4, 0.5, 1.0, 0, e.dir)
				_i("kozalak", e.x, e.y - 3 - absf(sin(a)) * 2, 37, 34, 0.5, 1.0, sin(a) * 0.07, e.dir)
			elif e.t < 1.4: _i("kozalak", e.x, e.y - 17, 37, 34, 0.5, 0.5, e.t * 13.0, e.dir, 1, Color(1, 1, 1, 1.4 - e.t))
		Ent.SNAIL:
			if e.st == 0: _i("diken", e.x, e.y + 1, 54, 41, 0.5, 1.0, 0, e.dir * (1 + 0.05 * sin(e.t * 9)), 1 - 0.04 * sin(e.t * 9))
			elif e.t < 1.4: _i("diken", e.x, e.y - 18, 54, 41, 0.5, 0.5, e.t * 11.0, e.dir, 1, Color(1, 1, 1, 1.4 - e.t))
		Ent.FLYER:
			if e.st == 0:
				var f := 0.5 + 0.5 * absf(sin(t * 38.0 + e.id))
				_i("vwing", e.x - e.dir * 2, e.y - 8, 26, 14, 0.0, 1.0, -1.1 * e.dir, e.dir * -0.8, f); _i("vizviz", e.x, e.y, 43, 36, 0.5, 0.5, sin(t * 3 + e.id) * 0.1, e.dir); _i("vwing", e.x + e.dir, e.y - 8, 26, 14, 0.0, 1.0, -0.3 * e.dir, e.dir * -0.9, f)
			elif e.t < 1.2: _i("vizviz", e.x, e.y, 43, 36, 0.5, 0.5, e.t * 12.0, e.dir, 1, Color(1, 1, 1, 1.2 - e.t))
		Ent.SPITTER:
			if e.st == 0:
				var c := clampf((e.t - 1.7) / 0.6, 0.0, 1.0)
				_i("puskul_stem", e.x, e.y + 2, 36, 45); _i("puskul_head", e.x + e.dir * (2 - c * 5), e.y - 45 + sin(t * 2.4 + e.id) * 2, 41, 37.5, 0.45, 0.5, -0.45 * e.dir * c, e.dir * (1 + c * 0.14), 1 + c * 0.14)
			elif e.t < 1.0: _i("puskul_stem", e.x, e.y + 2, 36, 45 * (1 - e.t * 0.7), 0.5, 1.0, 0, 1, 1, Color(1, 1, 1, 1 - e.t))
		Ent.SPRING:
			var s := 1.0 + sin(b * 34.0) * b * 1.6
			_i("spring", e.x, e.y + 3, 60, 52, 0.5, 1.0, (0.5 * signf(e.d.dx)) if e.d.dx != 0.0 else 0.0, 1.0 / maxf(s, 0.4), s)
		Ent.CHECK:
			_i("post", e.x, e.y + 3, 38, 104); _i("wheel_on" if e.st else "wheel_off", e.x, e.y - 82, 58, 58, 0.5, 0.5, t * 3.4 + b * 22.0 if e.st else 0.3, 1, 1)
		Ent.GOAL:
			_i("glow", e.x, e.y - 190, 330, 330, 0.5, 0.5, 0, 1, 1, Color(1, 0.9, 0.55, 0.42 + 0.1 * sin(t * 3)))
			_i("goal", e.x, e.y + 4, 120, 230); var g := t * 1.6 + (w.phase_t * (6.0 + w.win_speed * 0.05) * maxf(0.25, 1.0 - w.phase_t * 0.12) if e.st else 0.0)
			_i("wheel_on", e.x, e.y - 184, 170, 170, 0.5, 0.5, g); _i("wheel_on", e.x, e.y - 184, 92, 92, 0.5, 0.5, -g * 1.5)
		Ent.SHRINE:
			var on := 1.0 if e.st == 0 else 0.55
			_i("shrine_" + e.d.ab, e.x, e.y + 4, 110, 130, 0.5, 1.0, 0, 1, 1, Color(on, on, on))
			if e.st == 0: _i("glow", e.x, e.y - 72, 150 + sin(t * 3) * 16, 150 + sin(t * 3) * 16, 0.5, 0.5, 0, 1, 1, Color(1, 0.9, 0.6, 0.35))
		Ent.BELL:
			if e.st == 0:
				var ghost := bool(old_bells >> int(e.d.n) & 1)
				_i("bell", e.x, e.y + sin(t * 2.2) * 4, 46, 58, 0.5, 0.5, sin(t * 3.1) * 0.13, 1, 1, Color(1, 1, 1, 0.45 if ghost else 1.0))
		Ent.HEART:
			if e.st == 0: _i("heart", e.x, e.y + sin(t * 2.7) * 4, 34, 34, 0.5, 0.5, 0, 1 + 0.06 * sin(t * 6), 1 + 0.06 * sin(t * 6), Color(1, 1, 1, 1.0 if w.p.hp < 3 else 0.55))
		Ent.GATE:
			var open := 1.0 if e.st == 0 else 0.0
			e.d.vis = move_toward(e.d.get("vis", open), open, 0.05)
			var v: float = e.d.vis
			var y0: float = e.y - e.d.h
			var y := e.y
			while y > y0 and v > 0.01:
				var hh := minf(150.0, y - y0)
				draw_set_transform(Vector2(e.x, y0 - (1.0 - v) * 40.0 + (y - y0) * v), 0.0, Vector2(1.15, v))
				draw_texture_rect_region(Art.tex("gate"), Rect2(-16, -hh, 32, hh), Rect2(0, 480.0 - hh * 3.0 - 6.0, 96, hh * 3.0), Color(1, 1, 1, clampf(v * 2, 0, 1)))
				y -= 148.0
		Ent.SWITCH:
			_i("switch_on" if e.t > 0.0 else "switch_off", e.x, e.y + 24, 48, 56, 0.5, 1.0, sin(t * 2) * 0.05, 1, 1 - b * 0.5)
			if e.t > 0.0: draw_arc(Vector2(0, -34), 25.0, -PI * 0.5, -PI * 0.5 + TAU * e.t / e.d.dur, 28, Color("7bf0a0"), 4.0, true)
		Ent.CHIME:
			var c: Color = [Color("8fb8ff"), Color("d6a2ff"), Color("ffb0c8")][int(e.d.n) % 3]; var sz: float = [1.45, 1.12, 0.82][int(e.d.n) % 3]
			if e.st: _i("glow", e.x, e.y + 4, 110, 110, 0.5, 0.5, 0, 1, 1, Color(c, 0.75))
			_i("chime", e.x, e.y - 30, 46, 57, 0.5, 0.0, sin(t * 1.7 + e.id) * 0.07 + sin(b * 26.0) * b * 0.8, sz, sz, c.lerp(Color.WHITE, 0.45 if e.st else 0.15))
		Ent.DOOR: 
			_i("door", e.x, e.y + 5, 78, 95); _i("glow", e.x, e.y - 34, 84, 84 + 8 * sin(t * 2.5), 0.5, 0.5, 0, 1, 1, Color(0.6, 1, 0.95, 0.4))
		Ent.BREAK:
			if e.st == 0:
				var yy := e.y
				var n := maxi(int(e.d.h / 100.0), 1)
				for i in n: _i("log", e.x, yy + 3, e.d.w * 1.12, e.d.h / n + 4); yy -= e.d.h / n
		Ent.PLAT: _i("plat", e.x, e.y - 5, e.d.w * 1.05, 36, 0.5, 0.0)
		Ent.LEAF: 
			if e.st != 2 or e.t < 1.6: _i("leafp", e.x + (sin(t * 60) * 1.5 if e.st == 1 else 0.0), e.y - 5, e.d.w * 1.12, 34, 0.5, 0.0, sin(t * 1.5 + e.id) * 0.03 + (0.2 * e.t if e.st == 2 else 0.0), 1, 1, Color(1, 1, 1, 1.0 if e.st != 2 else 1.6 - e.t))
		Ent.HINT: _i("sign", e.x, e.y + 5, 46, 50)
		Ent.THORN:
			var x: float = e.x - e.d.w * 0.5; var n := maxi(roundi(e.d.w / 52.0), 1)
			for i in n: _i("thorn", x + e.d.w * i / n, e.y + 5, e.d.w / n * 1.06, 32, 0.0)
		Ent.BOSS: _boss(e)

func _boss(e: Ent) -> void:
	if e.st == BossSim.GONE: return
	bossroll += (e.x - bossx) / BossSim.R; bossx = e.x
	var cy := e.y - BossSim.R
	var sh := Vector2.ZERO; var s := 1.0; var col := Color.WHITE; var dz := e.st == BossSim.DAZED
	if e.st in [BossSim.ROAR, BossSim.AIM]: sh = Vector2(sin(t * 50), cos(t * 43)) * (2.5 if e.st == BossSim.ROAR else 1.2 + e.t * 2.0)
	if e.st == BossSim.HURT: col = Color(1, 0.55 + 0.45 * sin(t * 40), 0.55 + 0.45 * sin(t * 40))
	if e.st == BossSim.DYING: s = maxf(1.0 - e.t / 2.4, 0.0); sh = Vector2(sin(t * 70), cos(t * 61)) * 5.0; _i("glow", e.x, cy, 340, 340, 0.5, 0.5, 0, 1, 1, Color(1, 0.9, 0.6, minf(e.t, 1.0)))
	if e.st == BossSim.SLEEP: s = 1.0 + 0.02 * sin(t * 2)
	_i("boss_body", e.x + sh.x, cy + sh.y, 138, 138, 0.5, 0.5, bossroll, s, s * ((1.0 - 0.06 * absf(sin(t * 8))) if dz else 1.0), col)
	if dz or e.st == BossSim.HURT or e.st == BossSim.DYING: _i("boss_core", e.x + sh.x, cy, 120 + 14 * sin(t * 9), 120 + 14 * sin(t * 9), 0.5, 0.5, 0, s, s)
	if e.st != BossSim.CHARGE: _i("boss_dazed" if dz or e.st in [BossSim.HURT, BossSim.DYING, BossSim.SLEEP] else "boss_angry", e.x + sh.x + e.dir * 13, cy - 16 + sh.y, 76, 54, 0.5, 0.5, 0, s, s, col)
	if dz: 
		for i in 3: _i("pollen", e.x + cos(t * 4 + i * 2.09) * 52, cy - 66 + sin(t * 4 + i * 2.09) * 12, 22, 22, 0.5, 0.5)
