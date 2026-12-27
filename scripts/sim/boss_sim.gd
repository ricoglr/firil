class_name BossSim
## Boğum: köklerin düğümlenmesiyle doğmuş dev. Çanak biçimli arenada yuvarlanır.
## Yamaca saplanınca özü açığa çıkar: yokuştan hız al, yuvarlanarak vur.
enum { SLEEP, ROAR, AIM, CHARGE, DAZED, LEAP, SPIT, HURT, DYING, GONE }
const R := 58.0

static func reset(w: World, e: Ent) -> void:
	e.st = SLEEP; e.t = 0.0; e.x = e.d.ox; e.vx = 0.0; e.vy = 0.0; e.hp = 4; e.dir = -1
	e.y = w.level.floor_at(e.x, e.d.gy - 300.0)
	w.boss_on = false; w.shots.clear()
	w.open_gate("boss_in", -1.0)

static func step(w: World, e: Ent, prev_y: float) -> void:
	const DT := World.DT
	var p := w.p
	var a: Dictionary = w.level.boss
	if e.st == GONE: return
	e.t += DT
	var rage := 4 - e.hp
	match e.st:
		SLEEP:
			if p.x > a.x0 + 150.0 and p.x < a.x1 and absf(p.y - e.y) < 500.0:
				_go(e, ROAR); w.boss_on = true
				w.close_gate("boss_in"); w.close_gate("boss_out")
				w.emit("roar", e.x, e.y, 0)
		ROAR:
			if e.t > 1.3: _go(e, AIM)
		AIM:
			e.dir = 1 if p.x > e.x else -1
			if e.t > 0.95 - rage * 0.13:
				var pick := (w.tick / 97 + rage) % 3
				if pick == 0 and rage > 0: _go(e, LEAP); e.vy = -900.0; e.vx = clampf((p.x - e.x) / 1.1, -460.0, 460.0); w.emit("leap", e.x, e.y, 0)
				elif pick == 1 and rage > 1: _go(e, SPIT)
				else: _go(e, CHARGE); e.vx = e.dir * 120.0; w.emit("charge", e.x, e.y, 0)
		CHARGE:
			var top := 430.0 + rage * 55.0
			e.vx = move_toward(e.vx, e.dir * top, 620.0 * DT)
			e.x += e.vx * DT
			if e.x < a.x0 + 95.0 or e.x > a.x1 - 95.0:
				e.x = clampf(e.x, a.x0 + 95.0, a.x1 - 95.0); e.vx = 0.0; _go(e, DAZED); w.emit("crash", e.x, e.y, 0)
		DAZED:
			if e.t > 3.0 - rage * 0.3: _go(e, AIM)
		LEAP:
			e.vy += 1640.0 * DT; e.x = clampf(e.x + e.vx * DT, a.x0 + 95.0, a.x1 - 95.0); e.y += e.vy * DT
			var f := w.level.floor_at(e.x, a.y0)
			if e.vy > 0.0 and e.y >= f:
				e.y = f; e.vy = 0.0; e.vx = 0.0
				w.shots.append([e.x - 60.0, e.y - 20.0, -300.0, 0.0, 1, 1.7])
				w.shots.append([e.x + 60.0, e.y - 20.0, 300.0, 0.0, 1, 1.7])
				_go(e, DAZED); e.t = 1.2; w.emit("crash", e.x, e.y, 1)
		SPIT:
			var n := int(e.t / 0.22)
			if n > e.d.get("sn", 0) and n <= 5:
				e.d.sn = n
				w.shots.append([e.x, e.y - 90.0, e.dir * (70.0 + n * 75.0), -430.0, 0, 4.0]); w.emit("spit", e.x, e.y - 90.0, e.dir)
			if e.t > 1.5: e.d.sn = 0; _go(e, DAZED); e.t = 0.9
		HURT:
			if e.t > 1.0: _go(e, AIM)
		DYING:
			if e.t > 2.4:
				e.st = GONE; w.boss_on = false; w.shots.clear()
				w.open_gate("boss_in", -1.0); w.open_gate("boss_out", -1.0); w.emit("bossgone", e.x, e.y, 0)
			return
	if e.st != LEAP: e.y = w.level.floor_at(e.x, a.y0)
	if e.st == SLEEP or e.st == HURT: return
	var cy := e.y - R
	var dx := p.x - e.x
	var dy := p.y - p.height() * 0.5 - cy
	if dx * dx + dy * dy < (R + 14.0) * (R + 14.0) and w.phase == World.PLAY:
		var s := 1.0 if dx >= 0.0 else -1.0
		var strike := p.attacking() or (not p.ground and p.vy > 60.0 and prev_y < cy)
		if e.st == DAZED and strike and p.inv < 1.2:
			e.hp -= 1; p.launch(s * 380.0, -430.0); p.lock = 0.25; p.roll = false; p.dasht = 0.0; p.inv = maxf(p.inv, 0.7)
			if e.hp <= 0: _go(e, DYING); w.shots.clear(); w.emit("bossdie", e.x, cy, 0)
			else: _go(e, HURT); w.emit("bosshit", e.x, cy, e.hp)
		elif strike and e.st != CHARGE and e.st != LEAP:
			p.launch(s * 360.0, -330.0); p.lock = 0.2; p.roll = false; p.dasht = 0.0; w.emit("clang", p.x, p.y - 20.0, 0)
		elif e.st != DAZED: w.hurt(e.x)

static func _go(e: Ent, st: int) -> void:
	e.st = st; e.t = 0.0
