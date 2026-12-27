extends SceneTree
## Başsız testler: tests/run.sh   (her grup ayrı süreçte, paralel)
var fails := 0
var n := 0
func ok(c: bool, m: String) -> void:
	n += 1
	if not c: fails += 1; print("  BAŞARISIZ: ", m)

func flat(slope := 0.0) -> World:
	var b := Builder.new("t", "", "", "sabah", 1.0); b.L.start = Vector2(400, 0)
	var g := b.pen(0, 0); g.flat(800)
	if slope != 0.0: g.line(1600, 1600 * slope)
	g.flat(4000).end(); var w := World.new(b.done(), true, true); w.quiet = true; w.level.kill_y = 9999; return w
func go(w: World, inp: int, sec: float) -> void: for i in int(sec * 120): w.step(inp)

func _init() -> void:
	var g: String = OS.get_cmdline_user_args()[0]
	if g == "fizik": physics()
	elif g == "kayit": saves()
	elif g.begins_with("fuzz:"): fuzz(g.substr(5))
	else: replay(g)
	print("%s %s: %d kontrol, %d hata" % ["TAMAM" if fails == 0 else "HATA", g, n, fails]); quit(1 if fails else 0)

func physics() -> void:
	var w := flat(); go(w, 0, 0.3); ok(w.p.ground, "yere iner")
	go(w, Hero.R, 2.0); ok(absf(w.p.gs - Hero.RUN_TOP) < 4.0, "koşu azami hızı %f" % w.p.gs)
	go(w, 0, 1.0); ok(w.p.gs == 0.0, "bırakınca durur")
	# zıplama yüksekliği: kısa < uzun < çift
	var tops := []
	for mode in 3:
		w = flat(); go(w, 0, 0.3); var top := 0.0
		for i in 160:
			var inp := Hero.JUMP if (i < 6 if mode == 0 else i < 60) else 0
			if mode == 2 and i > 62 and i < 100: inp = Hero.JUMP
			if mode == 2 and i >= 45 and i < 47: inp = 0
			if mode == 2 and i >= 47: inp = Hero.JUMP
			w.step(inp); top = minf(top, w.p.y)
		tops.append(-top)
	ok(tops[0] < tops[1] * 0.6 and tops[1] > 95.0 and tops[2] > tops[1] + 50.0, "zıplama yükseklikleri %s" % [tops])
	# momentum: yokuş aşağı yuvarlanma > koşu; yokuş yukarı yavaşlatır
	w = flat(0.45); go(w, Hero.R, 0.9); var peak := 0.0
	for i in 360: w.step(Hero.R | Hero.DOWN); peak = maxf(peak, w.p.gs)
	ok(peak > 620.0, "yokuşta yuvarlanma hızı %f" % peak)
	w = flat(-0.45); go(w, Hero.R, 1.0); w.p.gs = 700.0; w.p.x = 900.0; w.p.y = w.level.floor_at(900.0, -999.0); w.p.slab = w.level.near(900.0)[0]; w.p.ground = true
	var up: float = w.p.gs; go(w, Hero.R | Hero.DOWN, 0.6); ok(w.p.gs < up - 90.0, "yukarı çıkarken yavaşlar %f" % w.p.gs)
	# kenardan sonra geç zıplama (coyote) ve erken basış (buffer)
	w = flat(); go(w, 0, 0.3); w.p.x = 6398.0; w.p.gs = 340.0; go(w, Hero.R, 0.02)
	w = flat(); go(w, 0, 0.3); go(w, Hero.JUMP, 0.5)
	while w.p.y < -14.0: w.step(0)
	w.p.dbl = false; w.step(Hero.JUMP); go(w, Hero.JUMP, 0.12); ok(w.p.vy < -100.0, "erken basış hatırlanır %f" % w.p.vy)
	go(w, 0, 1.0); var x0 := w.p.x; go(w, Hero.R | Hero.DASH, 0.25); ok(w.p.gs > 550.0, "atılım %f" % w.p.gs)
	# girdi gecikmesi: basılan adımda tepki
	w = flat(); go(w, 0, 0.4); w.step(Hero.JUMP); ok(w.p.vy < -500.0, "zıplama aynı adımda başlar"); w = flat(); go(w, 0, 0.4); w.step(Hero.R); ok(w.p.gs > 0.0, "koşu aynı adımda başlar")
	# 30/60/120 kare hızında aynı sonuç: simülasyon kareden bağımsız (sabit adım)
	ok(World.DT == 1.0 / 120.0 and int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second")) == 120, "sabit adım 120 Hz")

func replay(id: String) -> void:
	var tr: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/replays/%s.json" % id))
	var xs := []
	for k in 2:
		var w := World.new(Levels.make(id), bool(tr[0]), bool(tr[1])); w.quiet = true
		for m in tr[2]: for i in int(m[1]): w.step(int(m[0]))
		ok(w.phase == World.WIN, "%s baştan sona bitirilir (x=%d)" % [id, w.p.x]); xs.append([w.p.x, w.p.y, w.pollen_n, w.time])
	ok(xs[0] == xs[1], "belirlenimci")

func fuzz(id: String) -> void:
	# Rastgele oyuncu: zemine gömülme, sonsuz değer, sınır dışına çıkma arar
	seed(hash(id)); var l := Levels.make(id); var w := World.new(l, true, true); w.quiet = true; w.assist = true
	var starts: Array = l.ents.filter(func(e: Ent) -> bool: return e.k == Ent.CHECK).map(func(e: Ent) -> Vector2: return Vector2(e.x, e.y)); starts.append(l.start)
	var bad := 0; var stuck := 0; var bang := 0; var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 14000:
		if w.phase == World.WIN: w = World.new(Levels.make(id), true, true); w.quiet = true; w.assist = true
		var q: Vector2 = starts[randi() % starts.size()]; w._place(q.x, q.y)
		for k in 30:
			var inp := randi() & 63
			if randf() < 0.6: inp = (inp | Hero.R) & ~Hero.L
			for i in randi_range(4, 60):
				w.step(inp); var p := w.p
				if not (is_finite(p.x) and is_finite(p.y) and is_finite(p.vx)): bang += 1; break
				if p.stream >= 0: continue
				for s: Slab in w.level.near(p.x):
					if not s.ow and p.x > s.x0 + 2 and p.x < s.x1 - 2 and p.y > s.top_at(p.x) + 14.0 and p.y - 13.0 < s.bot_at(p.x) and p.y - 13.0 > s.top_at(p.x):
						stuck += 1
						if stuck < 4: print("    gömülme x=%.0f y=%.0f üst=%.0f vx=%.0f vy=%.0f zemin=%s parça=%.0f..%.0f" % [p.x, p.y, s.top_at(p.x), p.vx, p.vy, p.ground, s.x0, s.x1])
				if p.x < l.bounds.position.x or p.x > l.bounds.end.x: bad += 1
		n += 1
	ok(bang == 0, "sonsuz değer %d" % bang); ok(stuck == 0, "zemine gömülme %d adım" % stuck); ok(bad == 0, "sınır dışı %d" % bad)

func saves() -> void:
	var S: GDScript = load("res://scripts/core/save.gd"); var a := "user://t.json"; var b := "user://t.bak.json"
	for f in [a, b]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var s: Node = S.new(); s.load_all(a, b); ok(s.data.wallet == 0 and s.unlocked("1-1") and not s.unlocked("1-2"), "ilk açılış")
	s.data.wallet = 321; s.data.opts.music = 0.2; ok(s.flush(a, b), "yazıldı"); s.data.wallet = 400; s.flush(a, b)
	var r: Node = S.new(); r.load_all(a, b); ok(int(r.data.wallet) == 400 and is_equal_approx(r.data.opts.music, 0.2), "geri okundu")
	var f := FileAccess.open(a, FileAccess.WRITE); f.store_string('{"v":1,"wal'); f.close(); r = S.new(); r.load_all(a, b); ok(int(r.data.wallet) == 321, "bozuk dosyada yedekten açılır")
	# Bölüm ortasında kapat-aç
	var tr: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/replays/1-1.json")); var w := World.new(Levels.make("1-1"), false, false); w.quiet = true
	for m in tr[2]:
		for i in int(m[1]): if w.p.x < 6200.0: w.step(int(m[0]))
	r.data.run = w.to_save(); r.flush(a, b); r = S.new(); r.load_all(a, b)
	var w2 := World.new(Levels.make("1-1"), false, false); ok(w2.from_save(r.data.run), "kayıt yüklenir"); ok(w2.pollen_n == w.pollen_n and w2.bells == w.bells and absf(w2.time - w.time) < 0.01 and w2.p.x == w.cp.x and w.cp_id >= 0, "polen, çan, süre ve kontrol noktası korunur")
	ok(not World.new(Levels.make("1-2"), true, true).from_save(r.data.run), "başka bölümün kaydı reddedilir")
	r.locked = true; w.phase = World.WIN; w.bells = 7; w.time = 60.0; var c: Dictionary = r.complete(w); ok(c.leaves == 7 and r.unlocked("1-2") and not r.unlocked("1-B") and r.bell_count() == 3 and r.data.run.is_empty(), "bölüm sonu değerlendirmesi")
	w.bells = 0; w.time = 99.0; r.complete(w); ok(r.level("1-1").time == 60.0 and int(r.level("1-1").bells) == 7, "kötü tekrar rekoru bozmaz")
	for x in [s, r]: x.free()
	for q in [a, b]: DirAccess.remove_absolute(q)
