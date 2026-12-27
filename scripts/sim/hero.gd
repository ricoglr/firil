class_name Hero extends RefCounted
## Fırıl'ın hareket modeli. Zeminde eğim boyunca hız (gs), havada vektör hız kullanır.
## Girdi bit maskesi: ekrandan bağımsızdır; test botu da aynı kodu oynatır.
const L := 1
const R := 2
const JUMP := 4
const DOWN := 8
const DASH := 16
const ACT := 32

const W := 12.0
const H_STAND := 42.0
const H_ROLL := 26.0
const RUN_TOP := 345.0
const ACC := 760.0
const BRAKE := 1900.0
const FRICTION := 640.0
const SLOPE_RUN := 520.0
const SLOPE_DOWN := 980.0     ## yuvarlanırken yokuş aşağı
const SLOPE_UP := 560.0       ## yuvarlanırken yokuş yukarı
const MAX_SPEED := 980.0
const JUMP_V := 570.0
const DOUBLE_V := 505.0
const G_UP := 1500.0
const G_DOWN := 1780.0
const COYOTE := 0.10
const BUFFER := 0.13

var x := 0.0
var y := 0.0
var vx := 0.0
var vy := 0.0
var gs := 0.0
var ang := 0.0
var ground := false
var slab: Slab = null
var roll := false
var face := 1
var coy := 0.0
var jbuf := 0.0
var jumping := false
var dbl := true
var wall := 0
var wallt := 0.0
var lock := 0.0
var dasht := 0.0
var dashcd := 0.0
var adash := true
var glide := false
var inv := 0.0
var hp := 3
var flow := 0.0
var water := false
var pin := 0
var stream := -1
var ss := 0.0
var sp := 0.0
var safex := 0.0
var safey := 0.0
var safet := 0.0
var dropt := 0.0
var sinkt := 0.0

func copy_from(o: Hero) -> void:
	x = o.x; y = o.y; vx = o.vx; vy = o.vy; gs = o.gs; ang = o.ang; ground = o.ground; slab = o.slab
	roll = o.roll; face = o.face; coy = o.coy; jbuf = o.jbuf; jumping = o.jumping; dbl = o.dbl
	wall = o.wall; wallt = o.wallt; lock = o.lock; dasht = o.dasht; dashcd = o.dashcd; adash = o.adash
	glide = o.glide; inv = o.inv; hp = o.hp; flow = o.flow; water = o.water; pin = o.pin
	stream = o.stream; ss = o.ss; sp = o.sp; safex = o.safex; safey = o.safey; safet = o.safet
	dropt = o.dropt; sinkt = o.sinkt

func height() -> float: return H_ROLL if roll else H_STAND
func speed() -> float: return absf(gs) if ground else sqrt(vx * vx + vy * vy)
func attacking() -> bool: return roll or dasht > 0.0 or stream >= 0

func launch(nvx: float, nvy: float) -> void:
	vx = nvx; vy = nvy; ground = false; slab = null; coy = 0.0; jumping = false
	dbl = true; adash = true; stream = -1; glide = false

func step(w: World, inp: int) -> void:
	const DT := World.DT
	var hit := inp & ~pin
	pin = inp
	var dir := (1 if inp & R else 0) - (1 if inp & L else 0)
	coy -= DT; dashcd -= DT; inv -= DT; wallt -= DT; dropt -= DT; jbuf -= DT; lock -= DT
	if dasht > 0.0: dasht -= DT
	if lock > 0.0: dir = 0
	if hit & JUMP: jbuf = BUFFER
	if dir != 0 and (not roll or absf(gs) < 60.0 or not ground): face = dir

	if stream >= 0:
		_ride(w, hit)
		_flow(DT)
		return

	# Özel hız hareketi
	if hit & DASH and w.has_dash and dashcd <= 0.0 and (ground or adash):
		var dd := dir if dir != 0 else face
		face = dd
		var cur := gs if ground else vx
		var v := clampf(maxf(absf(cur) + 150.0, 640.0) if cur * dd > 0.0 else 640.0, 0.0, MAX_SPEED)
		dasht = 0.2; dashcd = 0.65
		if ground: gs = v * dd
		else:
			adash = false; vx = v * dd; vy = minf(vy * 0.1, 0.0); jumping = false
		w.emit("dash", x, y - 20.0, dd)

	var was_water := water
	water = false
	var flowx := 0.0
	for r in w.level.waters:
		if x > r.x0 and x < r.x1 and y - 16.0 > r.y and y - 40.0 < r.y1:
			water = true; flowx = r.flow
	if water and not was_water:
		# Taş sektirme: yuvarlanarak hızlı girersen suyun üstünde sekersin
		if not ground and roll and absf(vx) > 330.0 and vy > 0.0 and vy < 760.0:
			vy = -clampf(vy * 0.62, 190.0, 330.0); vx *= 0.975; water = false; y -= 3.0
			dbl = true; adash = true
			w.emit("skim", x, y, 0)
		else:
			w.emit("splash", x, y, 0); vy *= 0.35; vx *= 0.6; roll = false; dbl = true
	elif was_water and not water: w.emit("splash", x, y, 0)

	if ground: _ground(w, inp, hit, dir)
	else: _air(w, inp, hit, dir)

	if water:
		dbl = true; adash = true
		if not ground:
			vx = move_toward(vx, flowx + dir * 235.0, (820.0 if dir != 0 else 300.0) * DT)
		elif absf(gs) > 250.0: gs = move_toward(gs, signf(gs) * 250.0, 900.0 * DT)
	_flow(DT)
	if ground and slab and slab.ent == null and not slab.ow and not water:
		safet += DT
		if safet > 0.25 and x > slab.x0 + 50.0 and x < slab.x1 - 50.0 and not w.near_thorn(x, y):
			safex = x; safey = y; safet = 0.0
	else: safet = 0.0

func _flow(dt: float) -> void:
	var target := clampf((speed() - 230.0) / 380.0, 0.0, 1.0)
	flow = move_toward(flow, target, (0.9 if target > flow else 0.55) * dt)

func _ground(w: World, inp: int, hit: int, dir: int) -> void:
	const DT := World.DT
	# Hareketli platform taşır
	if slab.ent: x += slab.dvx; y += slab.dvy
	var sn := sin(ang)
	if hit & DOWN and not roll:
		if absf(gs) > 50.0 or absf(ang) > 0.12:
			roll = true
			if absf(gs) < 90.0: gs += signf(sn if absf(gs) < 20.0 else gs) * 60.0
			w.emit("roll", x, y, 0)
	if roll:
		var down := sn * gs > 0.0
		gs += sn * (SLOPE_DOWN if down else SLOPE_UP) * DT
		if dasht <= 0.0: gs = move_toward(gs, 0.0, 48.0 * DT)
		if dir != 0 and dir * gs < 0.0: gs = move_toward(gs, 0.0, 520.0 * DT)
		var low := w.ceiling_over(x, y)
		if low:
			if absf(gs) < 130.0 and dir != 0: gs = move_toward(gs, dir * 130.0, 900.0 * DT)
		elif (not (inp & DOWN) and absf(gs) < 330.0 and dasht <= 0.0) or absf(gs) < 25.0:
			roll = false
	else:
		var cr := (inp & DOWN) and absf(gs) < 50.0
		gs += sn * SLOPE_RUN * DT
		if dir != 0 and not cr:
			if dir * gs < 0.0:
				gs = move_toward(gs, 0.0, BRAKE * DT)
				if absf(gs) > 220.0: w.emit("skid", x, y, face)
			elif absf(gs) < RUN_TOP:
				# İlk adım çevik, son hız kademeli
				var a := ACC * (1.45 - 0.95 * absf(gs) / RUN_TOP)
				gs = clampf(gs + dir * a * DT, -RUN_TOP - 2.0, RUN_TOP + 2.0) 
			elif dasht <= 0.0: gs = move_toward(gs, signf(gs) * RUN_TOP, 85.0 * DT)
		else:
			gs = move_toward(gs, 0.0, FRICTION * DT)
			if absf(gs) < 30.0 and absf(ang) < 0.7: gs = 0.0
	gs = clampf(gs, -MAX_SPEED, MAX_SPEED)

	if jbuf > 0.0:
		if inp & DOWN and slab.ow and absf(gs) < 60.0:
			jbuf = 0.0; ground = false; slab = null; dropt = 0.2; vx = gs; vy = 40.0; y += 3.0
			return
		_jump_from_ground(w)
		_fly(w)
		return

	var cs := cos(ang)
	var nx := x + gs * cs * DT
	var ey := y + gs * sin(ang) * DT
	var best: Slab = null
	var bd := 1e9
	var margin := 0.0 if absf(gs) > 200.0 else 9.0
	for arr in [w.level.near(nx), w.dyn]:
		for s: Slab in arr:
			if nx < s.x0 - margin or nx > s.x1 + margin: continue
			var ty := s.top_at(nx)
			var dd := ty - ey
			if dd < -14.0 or dd > 16.0: continue
			if s.ow and s != slab and ty < y - 3.0: continue
			var c := absf(dd) + (0.0 if s == slab else 0.5)
			if c < bd: bd = c; best = s
	x = nx
	if best == null:
		ground = false
		vx = gs * cs + (slab.dvx / DT if slab.ent else 0.0)
		vy = gs * sin(ang); slab = null; coy = COYOTE
		_walls(w)
		return
	slab = best
	y = best.top_at(nx)
	ang = atan(best.slope_at(nx))
	_walls(w)

func _jump_from_ground(w: World) -> void:
	var pv := Vector2.ZERO
	if slab and slab.ent: pv = Vector2(slab.dvx, slab.dvy) / World.DT
	vx = gs * cos(ang) + pv.x
	vy = minf(gs * sin(ang), 0.0) * 0.85 + minf(pv.y, 0.0) - JUMP_V * (0.8 if water else 1.0)
	ground = false; slab = null; jumping = true; jbuf = 0.0; coy = 0.0
	dbl = true; adash = true
	w.emit("jump", x, y, 0)

func _air(w: World, inp: int, hit: int, dir: int) -> void:
	const DT := World.DT
	if hit & DOWN and not roll and not water:
		roll = true; w.emit("roll", x, y, 0)
	if roll and not (inp & DOWN) and not w.ceiling_over(x, y) and absf(vx) < 330.0: roll = false

	if jbuf > 0.0:
		if coy > 0.0:
			gs = vx; ang = 0.0; _jump_from_ground(w)
		elif water:
			vy = -330.0 if not w.at_surface(x, y) else -JUMP_V * 0.97
			jumping = true; jbuf = 0.0; w.emit("swim", x, y, 0)
		elif wallt > 0.0 and wall != 0:
			vx = -wall * 375.0; vy = -535.0; face = -wall; lock = 0.13; wallt = 0.0
			jumping = true; jbuf = 0.0; dbl = true; adash = true; roll = false
			w.emit("walljump", x + wall * 12.0, y - 20.0, wall)
		elif dbl:
			dbl = false; vy = -DOUBLE_V; jumping = true; jbuf = 0.0
			if dir != 0 and dir * vx < 120.0: vx = dir * 170.0
			w.emit("double", x, y - 20.0, 0)

	var g := G_UP if vy < 0.0 else G_DOWN
	if jumping and vy < -210.0 and not (inp & JUMP): vy = -210.0; jumping = false
	if roll and inp & DOWN: g *= 1.35      # dalış: yokuşa zamanlayıp hız kazan
	if dasht > 0.0: g *= 0.12
	if water: g = 430.0
	var up := w.draft_at(x, y)
	glide = w.has_glide and not roll and not water and dasht <= 0.0 and ((inp & JUMP and not dbl and (vy > 0.0 or up > 0.0)) or inp & ACT != 0)
	if glide:
		if up > 0.0: vy = move_toward(vy, -up, 1900.0 * DT)
		elif vy > 95.0: vy = move_toward(vy, 95.0, 3200.0 * DT)
		else: vy += g * 0.55 * DT
	else:
		if up > 0.0: g *= 0.55
		vy += g * DT
	vy = minf(vy, 190.0 if water else (1050.0 if roll else 860.0))

	if not water:
		if dir != 0:
			if dir * vx < 0.0: vx += dir * 1250.0 * DT
			elif absf(vx) < RUN_TOP: vx = clampf(vx + dir * 930.0 * DT, -RUN_TOP - 8.0, RUN_TOP + 8.0)
			elif dasht <= 0.0: vx = move_toward(vx, signf(vx) * RUN_TOP, 45.0 * DT)
		elif lock <= 0.0: vx = move_toward(vx, 0.0, 190.0 * DT)
	_fly(w)
	# Duvarda kayma
	if not ground and wallt > 0.05 and dir == wall and vy > 130.0 and not water:
		vy = move_toward(vy, 130.0, 5200.0 * DT); roll = false
		w.emit("wallslide", x + wall * 12.0, y - 14.0, wall)

func _fly(w: World) -> void:
	const DT := World.DT
	var px := x
	var py := y
	var h := height()
	x += vx * DT
	y += vy * DT
	for arr in [w.level.near(x), w.dyn]:
		for s: Slab in arr:
			if x < s.x0 - 9.0 or x > s.x1 + 9.0: continue
			var inside := x >= s.x0 and x <= s.x1
			var ty := s.top_at(x)
			if y >= ty:
				var sl := s.slope_at(x) if inside else 0.0
				if vy - vx * sl - s.dvy / DT >= -1.0:
					if s.ow:
						if dropt <= 0.0 and vy >= 0.0 and py <= s.top_at(px) + 5.0 + absf(s.dvy): _land(w, s, ty, sl); return
					elif py <= s.top_at(px) + 6.0 + absf(s.dvy) or (inside and y - ty < 20.0 and s.bot_at(x) - ty > 24.0):
						_land(w, s, ty, sl); return
			if s.ow or not inside: continue
			var by := s.bot_at(x)
			if y - h < by and y > by and py - h >= s.bot_at(px) - 9.0:
				y = by + h
				if vy < 0.0: vy = 0.0; jumping = false
	_walls(w)

func _land(w: World, s: Slab, ty: float, sl: float) -> void:
	var imp := vy
	ang = atan(sl)
	var cs := cos(ang)
	var sn := sin(ang)
	var v := vx - s.dvx / World.DT
	gs = v * cs + vy * sn
	if absf(v) > 50.0 and gs * v < 0.0: gs = v * 0.4
	if roll and gs * sn > 0.0: gs *= 1.06     # eğime iyi oturan dalış ödülü
	gs = clampf(gs, -MAX_SPEED, MAX_SPEED)
	y = ty; vy = 0.0; ground = true; slab = s; jumping = false; glide = false
	dbl = true; adash = true; wallt = 0.0
	w.emit("land", x, y, imp)

func _walls(w: World) -> void:
	var h := height()
	var tol := 10.0 + W * absf(tan(ang)) if ground else 14.0
	for arr in [w.level.near(x), w.dyn]:
		for s: Slab in arr:
			if s.ow: continue
			var side := 0
			var n := s.top.size() - 1
			if x < s.x0 and x + W > s.x0: side = 1
			elif x > s.x1 and x - W < s.x1: side = -1
			elif x >= s.x0 and x <= s.x1:
				# Güvenlik: bir şekilde gömüldüyse en yakın yüzeye çıkar
				var ty := s.top_at(x)
				if y > ty + 22.0 and y - h * 0.5 < s.bot_at(x) and y - h * 0.5 > ty:
					side = 1 if x - s.x0 < s.x1 - x else -1
					if minf(x - s.x0, s.x1 - x) > 24.0: 
						if s.ent == null: y = ty; vy = 0.0
						continue
			if side == 0: continue
			var t := s.top[0] if side == 1 else s.top[n]
			var b := s.bot[0] if side == 1 else s.bot[n]
			if y <= t + tol or y - h >= b - 3.0: continue
			x = s.x0 - W if side == 1 else s.x1 + W
			if ground:
				if gs * side > 0.0:
					if absf(gs) > 300.0: w.emit("bonk", x + side * 12.0, y - 16.0, side)
					gs = -gs * 0.3 if roll and absf(gs) > 300.0 else 0.0
			else:
				if vx * side > 0.0: vx = 0.0
				if y - h * 0.5 > t and y - h * 0.5 < b: wall = side; wallt = 0.1

## Rüzgâr Yolu: yeterince hızlıysan seni içine alan akıntı
func _ride(w: World, hit: int) -> void:
	const DT := World.DT
	var s: Dictionary = w.level.streams[stream]
	ss += sp * DT
	sp = move_toward(sp, 760.0, 240.0 * DT)
	var a := LevelData.stream_at(s, ss)
	var tan := LevelData.stream_dir(s, ss)
	x = a.x; y = a.y + 16.0; ang = tan.angle(); vx = tan.x * sp; vy = tan.y * sp
	face = 1 if tan.x >= 0.0 else -1
	roll = true
	if ss >= s.len or hit & JUMP:
		var v := tan * sp
		if hit & JUMP: v.y -= 330.0
		launch(v.x, v.y); ang = 0.0; roll = false; jbuf = 0.0
		for q: Slab in w.level.near(x):     # akıntı araziye teğetse yüzeye çıkar
			if not q.ow and x >= q.x0 and x <= q.x1 and y > q.top_at(x) and y - 40.0 < q.bot_at(x): y = q.top_at(x) - 1.0
		w.emit("streamout", x, y - 16.0, 0)
