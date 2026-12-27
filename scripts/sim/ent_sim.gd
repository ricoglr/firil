class_name EntSim
## Düşmanlar, mekanizmalar ve toplanabilirlerin davranışları.

## Oyuncu hareketinden önce: hareketli yüzeyler
static func pre(w: World, e: Ent) -> void:
	const DT := World.DT
	match e.k:
		Ent.PLAT:
			var a: float = TAU * (w.tick * DT / e.d.per + e.d.ph)
			var nx: float = e.d.ox + sin(a) * e.d.ax
			var ny: float = e.d.oy + sin(a) * e.d.ay
			_move_box(e, nx, ny); w.dyn.append(e.box)
		Ent.LEAF:
			# Üstüne basınca titrer, sonra süzülerek düşer
			if e.st == 1:
				e.t += DT
				if e.t > 0.55: e.st = 2; e.t = 0.0
			elif e.st == 2:
				e.t += DT; e.vy = minf(e.vy + 700.0 * DT, 420.0)
				if e.t > 2.2: e.st = 0; e.t = 0.0; e.vy = 0.0; e.y = e.d.oy
			_move_box(e, e.x, e.y + e.vy * DT)
			if e.st != 2 or e.t < 0.35: w.dyn.append(e.box)
		Ent.GATE:
			if e.st == 1:
				if e.t > 0.0:
					e.t -= DT
					if e.t <= 0.0:
						if absf(w.p.x - e.x) < e.d.w + 14.0 and w.p.y > e.y - e.d.h: e.t = 0.1
						else: e.st = 0; w.emit("gate", e.x, e.y, 0)
			else: _sync_box(e); w.dyn.append(e.box)
		Ent.BREAK:
			if e.st == 0:
				var p := w.p
				var v := absf(p.gs * cos(p.ang)) if p.ground else p.speed()
				if p.attacking() and v > 200.0 and absf(p.x - e.x) < e.d.w * 0.5 + 24.0 and p.y > e.y - e.d.h - 20.0 and p.y - 26.0 < e.y + 14.0:
					e.st = 1; w.emit("break", e.x, e.y - e.d.h * 0.5, e.id)
				else: _sync_box(e); w.dyn.append(e.box)

static func _sync_box(e: Ent) -> void:
	e.box.dvx = 0.0; e.box.dvy = 0.0

static func _move_box(e: Ent, nx: float, ny: float) -> void:
	# Durum geri yüklendiğinde de doğru kalsın diye fark kutudan değil nesneden alınır
	e.box.dvx = nx - e.x; e.box.dvy = ny - e.y
	if absf(e.box.dvx) > 20.0 or absf(e.box.dvy) > 20.0: e.box.dvx = 0.0; e.box.dvy = 0.0
	e.x = nx; e.y = ny
	e.box.x0 = nx - e.d.w * 0.5; e.box.x1 = nx + e.d.w * 0.5
	e.box.top[0] = ny; e.box.top[1] = ny; e.box.bot[0] = ny + 14.0; e.box.bot[1] = ny + 14.0

static func _touch(p: Hero, x: float, y0: float, y1: float, r: float) -> bool:
	return absf(p.x - x) < r + Hero.W and p.y > y0 and p.y - p.height() < y1

static func step(w: World, inp: int, prev_y: float) -> void:
	const DT := World.DT
	var p := w.p
	var act := inp & Hero.ACT and not (w.tick % 6)
	for e in w.active:
		match e.k:
			Ent.WALKER, Ent.SNAIL:
				if e.st == 1:
					e.t += DT; e.vy += 1400.0 * DT; e.x += e.vx * DT; e.y += e.vy * DT
					continue
				if e.st == 2: continue
				# Kozalak: yaklaşınca büzülür ve hızla yuvarlanır; Dikenkabuk ağır ağır yürür
				var sp := 46.0
				if e.k == Ent.WALKER and absf(p.x - e.x) < 190.0 and absf(p.y - e.y) < 70.0 and signf(p.x - e.x) == e.dir: sp = 105.0
				elif e.k == Ent.SNAIL: sp = 26.0
				e.x += e.dir * sp * DT; e.t += DT * sp / 46.0
				if e.x > e.d.x1: e.dir = -1
				elif e.x < e.d.x0: e.dir = 1
				e.y = w.level.floor_at(e.x, e.d.gy - 60.0)
				if _touch(p, e.x, e.y - 30.0, e.y, 15.0): _foe(w, e, prev_y, e.k == Ent.SNAIL, 30.0)
			Ent.FLYER:
				if e.st != 0:
					e.t += DT; e.vy += 1400.0 * DT; e.x += e.vx * DT; e.y += e.vy * DT
					if e.t > 5.0 and absf(p.x - e.d.ox) > 420.0: e.st = 0; e.t = 0.0
					continue
				var a: float = w.tick * DT * TAU / e.d.per + e.id
				var nx: float = e.d.ox + sin(a) * e.d.ax
				e.dir = 1 if nx >= e.x else -1
				e.x = nx; e.y = e.d.oy + sin(a * 2.0) * 9.0 + cos(a) * e.d.ay
				if _touch(p, e.x, e.y - 15.0, e.y + 16.0, 15.0): _foe(w, e, prev_y, false, 16.0)
			Ent.SPITTER:
				if e.st == 0:
					e.dir = 1 if p.x > e.x else -1
					if absf(p.x - e.x) < 430.0 and absf(p.y - e.y) < 260.0:
						e.t += DT
						if e.t > 2.3:
							e.t = 0.0
							w.shots.append([e.x + e.dir * 12.0, e.y - 44.0, e.dir * 190.0, -270.0, 0, 3.0])
							w.emit("spit", e.x, e.y - 44.0, e.dir)
					else: e.t = minf(e.t, 1.2)
					if _touch(p, e.x, e.y - 46.0, e.y, 14.0): _foe(w, e, prev_y, false, 46.0)
				elif e.st == 1: e.t += DT
			Ent.SPRING:
				if e.t > 0.0: e.t -= DT
				elif absf(p.x - e.x) < 30.0 and p.y > e.y - 26.0 and p.y - p.height() < e.y + 6.0 and p.stream < 0 and (p.vy >= -40.0 or p.ground or e.d.dx != 0.0):
					var keep := p.vx if not p.ground else p.gs * cos(p.ang)
					p.roll = false
					p.launch(e.d.dx if e.d.dx != 0.0 else keep * 0.9, e.d.dy)
					if e.d.dx != 0.0: p.lock = 0.22; p.face = 1 if e.d.dx > 0.0 else -1
					p.y -= 4.0; e.t = 0.25
					w.emit("spring", e.x, e.y, e.id)
			Ent.CHECK:
				if e.st == 0 and absf(p.x - e.x) < 46.0 and absf(p.y - e.y) < 130.0 and p.stream < 0:
					e.st = 1; w.cp = Vector2(e.x, e.y); w.cp_id = e.id
					if p.hp < 3: p.hp += 1
					w.emit("check", e.x, e.y, e.id)
			Ent.GOAL:
				if e.st == 0 and w.phase == World.PLAY and p.x > e.x - 14.0 and p.x < e.x + 160.0 and absf(p.y - e.y) < 420.0:
					e.st = 1; w.phase = World.WIN; w.phase_t = 0.0; w.win_speed = p.speed()
					w.emit("win", e.x, e.y, p.speed())
			Ent.SHRINE:
				if e.st == 0 and absf(p.x - e.x) < 40.0 and absf(p.y - e.y) < 90.0:
					e.st = 1
					if e.d.ab == "dash": w.has_dash = true
					else: w.has_glide = true
					w.emit("shrine", e.x, e.y, e.d.ab)
			Ent.BELL:
				if e.st == 0 and absf(p.x - e.x) < 34.0 and absf(p.y - 20.0 - e.y) < 44.0:
					e.st = 1; w.bells |= 1 << int(e.d.n); w.emit("bell", e.x, e.y, e.d.n)
			Ent.HEART:
				if e.st == 0 and p.hp < 3 and absf(p.x - e.x) < 28.0 and absf(p.y - 20.0 - e.y) < 38.0:
					e.st = 1; p.hp += 1; w.emit("heal", e.x, e.y, 0)
			Ent.SWITCH:
				if e.t > 0.0: e.t -= DT
				elif absf(p.x - e.x) < 30.0 and absf(p.y - 20.0 - e.y) < 44.0:
					e.t = e.d.dur; w.emit("switch", e.x, e.y, e.d.dur); w.open_gate(e.d.gid, e.d.dur)
			Ent.CHIME:
				if e.t > 0.0: e.t -= DT
				if e.st == 0 and e.t <= 0.0 and absf(p.x - e.x) < 30.0 and absf(p.y - 20.0 - e.y) < 50.0 and (act or p.attacking() or absf(p.vy) > 60.0):
					_chime(w, e)
			Ent.DOOR:
				if e.t > 0.0: e.t -= DT
				if act and e.t <= 0.0 and absf(p.x - e.x) < 34.0 and absf(p.y - e.y) < 50.0:
					e.t = 0.6
					for o in w.ents:
						if o.k == Ent.DOOR and o.id != e.id and o.d.pair == e.d.pair: 
							o.t = 0.6; w._place(o.x, o.y)
					w.emit("door", e.x, e.y, [p.x, p.y])
			Ent.LEAF:
				if e.st == 0 and p.ground and p.slab == e.box: e.st = 1; e.t = 0.0; w.emit("leaf", e.x, e.y, 0)
			Ent.THORN:
				if absf(p.x - e.x) < e.d.w * 0.5 + 6.0 and p.y > e.y - 17.0 and p.y - p.height() < e.y: w.hurt(e.x)
			Ent.BOSS: BossSim.step(w, e, prev_y)
	_shots(w)

static func _chime(w: World, e: Ent) -> void:
	var g: String = e.d.gid
	var want: int = w.chime_seq.get(g, 0)
	e.t = 0.5
	w.emit("chime", e.x, e.y, [e.d.n, e.d.n == want])
	if e.d.n == want:
		e.st = 1; w.chime_seq[g] = want + 1
		if want + 1 >= int(e.d.of): w.open_gate(g, -1.0); w.emit("solved", e.x, e.y, 0)
	else:
		w.chime_seq[g] = 0
		for o in w.ents:
			if o.k == Ent.CHIME and o.d.gid == g: o.st = 0

static func _foe(w: World, e: Ent, prev_y: float, spiky: bool, hh: float) -> void:
	var p := w.p
	if w.phase != World.PLAY: return
	var above := not p.ground and p.vy > 0.0 and prev_y < e.y - hh * 0.45 + (0.0 if e.k != Ent.FLYER else 10.0)
	if p.attacking() or (above and not spiky):
		e.st = 1; e.t = 0.0; e.vy = -300.0
		e.vx = signf(e.x - p.x) * 120.0 + (p.gs if p.ground else p.vx) * 0.5
		if not p.ground and p.stream < 0:
			p.vy = -470.0 if p.pin & Hero.JUMP else -330.0
			p.jumping = false; p.dbl = true; p.adash = true
		w.emit("foe", e.x, e.y - hh * 0.5, e.id)
	else: w.hurt(e.x)

static func _shots(w: World) -> void:
	const DT := World.DT
	var i := w.shots.size() - 1
	while i >= 0:
		var s: Array = w.shots[i]
		s[5] -= DT
		if s[4] == 1:                      # zemin dalgası
			s[0] += s[2] * DT
			s[1] = w.level.floor_at(s[0], s[1] - 60.0)
			if absf(w.p.x - s[0]) < 20.0 and w.p.y > s[1] - 24.0 and w.p.y < s[1] + 8.0: w.hurt(s[0])
		else:
			s[3] += 620.0 * DT; s[0] += s[2] * DT; s[1] += s[3] * DT
			if absf(w.p.x - s[0]) < 20.0 and s[1] > w.p.y - w.p.height() - 6.0 and s[1] < w.p.y + 4.0:
				if w.p.attacking(): s[5] = -1.0; w.emit("pop", s[0], s[1], 0)
				else: w.hurt(s[0]); s[5] = -1.0
			elif s[1] > w.level.floor_at(s[0], s[1] - 30.0) + 4.0: s[5] = -1.0; w.emit("pop", s[0], s[1], 0)
		if s[5] <= 0.0: w.shots.remove_at(i)
		i -= 1
