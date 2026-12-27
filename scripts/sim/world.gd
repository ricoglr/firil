class_name World extends RefCounted
## Oyunun tüm kuralları. Sabit 120 Hz adımla ilerler, belirlenimcidir (aynı girdi = aynı sonuç),
## ekrandan ve sesten habersizdir; dışarıya yalnızca `events` ile haber verir.
const DT := 1.0 / 120.0
enum { PLAY, DEAD, WIN }

var level: LevelData
var p := Hero.new()
var ents: Array[Ent]
var dyn: Array[Slab] = []
var shots: Array = []            ## [x, y, vx, vy, tür, ömür]
var taken := PackedByteArray()
var pollen_n := 0
var bells := 0                   ## bu oyunda toplanan çanlar (bit)
var hits := 0
var time := 0.0
var tick := 0
var phase := PLAY
var phase_t := 0.0
var cp := Vector2.ZERO
var cp_id := -1
var has_dash := false
var has_glide := false
var assist := false
var win_speed := 0.0
var quiet := false               ## bot testlerinde olay üretme
var events: Array = []
var active: Array[Ent] = []
var chime_seq := {}              ## grup -> sıradaki nota
var boss_on := false

func _init(l: LevelData, dash := false, glide := false) -> void:
	level = l
	has_dash = dash; has_glide = glide
	ents = l.ents
	taken.resize(l.pollen.size())
	p.x = l.start.x; p.y = l.start.y
	p.safex = p.x; p.safey = p.y
	cp = l.start
	for e in ents:
		if e.k in [Ent.GATE, Ent.BREAK]:
			e.box = Slab.box(e.x - e.d.w * 0.5, e.x + e.d.w * 0.5, e.y - e.d.h, e.y); e.box.ent = e
		elif e.k in [Ent.PLAT, Ent.LEAF]:
			e.box = Slab.box(e.x - e.d.w * 0.5, e.x + e.d.w * 0.5, e.y, e.y + 14.0, true); e.box.ent = e
	_refresh_active()

func emit(n: String, x: float, y: float, v: Variant) -> void:
	if not quiet: events.append([n, x, y, v])

func step(inp: int) -> void:
	tick += 1
	if phase == PLAY: time += DT
	else: phase_t += DT
	if phase == DEAD:
		if phase_t > 1.0: _respawn()
		return
	if tick % 12 == 1: _refresh_active()
	dyn.clear()
	for e in active: EntSim.pre(self, e)
	var before := p.y
	p.step(self, inp if phase == PLAY else 0)
	_streams()
	EntSim.step(self, inp, before)
	_collect()
	if p.y > level.kill_y and phase == PLAY: _pit()

func _refresh_active() -> void:
	active.clear()
	for e in ents:
		if absf(e.x - p.x) < 1100.0 and absf(e.y - p.y) < 1200.0 or e.k == Ent.BOSS or (e.k == Ent.PLAT and absf(e.d.ox - p.x) < 1500.0) \
			or (e.k == Ent.GATE and e.st != 0): active.append(e)

func _streams() -> void:
	if p.stream >= 0: return
	for i in level.streams.size():
		var s: Dictionary = level.streams[i]
		var a: Vector2 = s.pts[0]
		if absf(p.x - a.x) < 40.0 and absf(p.y - 18.0 - a.y) < 58.0:
			var d := LevelData.stream_dir(s, 0.0)
			var v := Vector2(p.gs * cos(p.ang), p.gs * sin(p.ang)) if p.ground else Vector2(p.vx, p.vy)
			if v.dot(d) >= s.min:
				p.stream = i; p.ss = 0.0; p.sp = maxf(v.length(), 640.0); p.ground = false; p.slab = null
				emit("stream", p.x, p.y, i)

func _collect() -> void:
	var r := 30.0 + p.flow * 34.0
	var cy := p.y - p.height() * 0.5
	var b := floori(p.x / LevelData.BUCKET)
	for bb in [b - 1, b, b + 1]:
		if not level.pbucket.has(bb): continue
		for i: int in level.pbucket[bb]:
			if taken[i]: continue
			var q := level.pollen[i]
			if absf(q.x - p.x) < r and absf(q.y - cy) < r:
				taken[i] = 1; pollen_n += 1
				emit("pollen", q.x, q.y, i)
				if pollen_n % 50 == 0 and p.hp < 3:
					p.hp += 1; emit("heal", p.x, p.y, 0)

func hurt(from_x: float) -> void:
	if p.inv > 0.0 or phase != PLAY or p.stream >= 0: return
	p.inv = 1.6; hits += 1
	if not assist: p.hp -= 1
	var s := 1.0 if p.x >= from_x else -1.0
	p.roll = false; p.dasht = 0.0
	p.launch(s * 230.0, -330.0); p.lock = 0.28
	emit("hurt", p.x, p.y, 0)
	if p.hp <= 0: phase = DEAD; phase_t = 0.0; emit("dead", p.x, p.y, 0)

func _pit() -> void:
	hits += 1
	if not assist: p.hp -= 1
	emit("pit", p.x, p.y, 0)
	if p.hp <= 0: phase = DEAD; phase_t = 0.0; emit("dead", p.x, p.y, 0); return
	_place(p.safex, p.safey)
	p.inv = 1.6

func _place(x: float, y: float) -> void:
	p.launch(0.0, 0.0)
	p.x = x; p.y = y - 2.0; p.roll = false; p.flow = 0.0; p.gs = 0.0; p.ang = 0.0; p.water = false; p.dasht = 0.0

func _respawn() -> void:
	p.hp = 3; phase = PLAY; phase_t = 0.0
	_place(cp.x, cp.y); p.safex = cp.x; p.safey = cp.y; p.inv = 1.0
	shots.clear()
	for e in ents:
		if e.k == Ent.BOSS and e.st != BossSim.GONE:
			BossSim.reset(self, e)
	emit("respawn", p.x, p.y, 0)

func ceiling_over(x: float, y: float) -> bool:
	for arr in [level.near(x), dyn]:
		for s: Slab in arr:
			if s.ow or x < s.x0 - 11.0 or x > s.x1 + 11.0: continue
			var b := s.bot_at(x)
			if b > y - Hero.H_STAND + 1.0 and b < y - 8.0 and s.top_at(x) < y - 20.0: return true
	return false

func draft_at(x: float, y: float) -> float:
	for r in level.drafts:
		if x > r.x0 and x < r.x1 and y > r.y0 and y < r.y1: return r.pow
	return 0.0

func at_surface(x: float, y: float) -> bool:
	for r in level.waters:
		if x > r.x0 and x < r.x1 and y - 40.0 < r.y + 14.0 and y > r.y: return true
	return false

func near_thorn(x: float, y: float) -> bool:
	for e in active:
		if e.k == Ent.THORN and absf(e.x - x) < e.d.w * 0.5 + 70.0 and absf(e.y - y) < 90.0: return true
	return false

func open_gate(gid: String, dur: float) -> void:
	for e in ents:
		if e.k == Ent.GATE and e.d.gid == gid and e.st == 0:
			e.st = 1; e.t = dur
			emit("gate", e.x, e.y, 1)
	_refresh_active()

func close_gate(gid: String) -> void:
	for e in ents:
		if e.k == Ent.GATE and e.d.gid == gid: e.st = 0
	_refresh_active()

# --- Anlık görüntü: hem kayıt sistemi hem test botu kullanır ---
func snap() -> Dictionary:
	var h := Hero.new(); h.copy_from(p)
	var a := PackedFloat32Array()
	for e in ents: e.pack(a)
	return {"p": h, "e": a, "sh": shots.duplicate(true), "tk": taken.duplicate(), "n": [pollen_n, bells, hits, time, tick, phase, phase_t, cp, cp_id, has_dash, has_glide, boss_on], "c": chime_seq.duplicate()}

func restore(s: Dictionary) -> void:
	p.copy_from(s.p)
	for i in ents.size(): ents[i].unpack(s.e, i * 8)
	shots = s.sh.duplicate(true); taken = s.tk.duplicate(); chime_seq = s.c.duplicate()
	var n: Array = s.n
	pollen_n = n[0]; bells = n[1]; hits = n[2]; time = n[3]; tick = n[4]; phase = n[5]; phase_t = n[6]
	cp = n[7]; cp_id = n[8]; has_dash = n[9]; has_glide = n[10]; boss_on = n[11]
	_refresh_active()

## Diske yazılabilir kayıt: son kontrol noktasından devam için
func to_save() -> Dictionary:
	var done: Array = []
	for e in ents:
		if e.st != 0 and e.k in [Ent.CHECK, Ent.SHRINE, Ent.BELL, Ent.BREAK, Ent.CHIME] or (e.k == Ent.GATE and e.st == 1 and e.t < 0.0): done.append([e.id, e.st])
	var tk: Array = []
	for i in taken.size(): if taken[i]: tk.append(i)
	return {"level": level.id, "size": [ents.size(), taken.size()], "cp": [cp.x, cp.y], "cp_id": cp_id, "hp": p.hp, "time": time, "hits": hits, "bells": bells, "taken": tk, "done": done}

func from_save(d: Dictionary) -> bool:
	if d.get("level", "") != level.id or int(d.size[0]) != ents.size() or int(d.size[1]) != taken.size(): return false
	for a in d.done:
		ents[int(a[0])].st = int(a[1])
		if ents[int(a[0])].k == Ent.GATE: ents[int(a[0])].t = -1.0
	for i in d.taken: taken[int(i)] = 1
	pollen_n = d.taken.size(); bells = int(d.bells); hits = int(d.hits); time = float(d.time)
	cp = Vector2(d.cp[0], d.cp[1]); cp_id = int(d.cp_id)
	_place(cp.x, cp.y); p.hp = clampi(int(d.hp), 1, 3); p.safex = cp.x; p.safey = cp.y
	_refresh_active()
	return true
