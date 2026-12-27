class_name Game extends Node2D
## Simülasyonu ekrana, sese ve kameraya bağlar. Kurallar World'de, burada yalnızca sunum var.
signal finished(w: World)
var world: World
var attract := false
var running := false
var root := Node2D.new()
var back: Backdrop
var terrain: TerrainView
var actors: ActorView
var hero: HeroView
var fx: Fx
var hud: Hud
var cam := Vector2.ZERO
var zoom := 1.4
var look := 0.0
var shake := 0.0
var prev := Vector2.ZERO
var cur := Vector2.ZERO
var chain := 0
var chain_t := 0.0
var freeze := 0.0
var flash: ColorRect
var fade := 1.0
var wslide := 0.0
var slow_t := 0.0
var auto_low := false
var windt := 0.0
var end_sent := false
var hx := 0.0
var demo := PackedInt32Array()     ## yalnızca hata ayıklama: kayıtlı oyunu cihazda oynatır
var demo_i := 0
var stat := [0.0, 0, 0.0]
var hy := 0.0

func start(id: String, resume := {}, is_attract := false) -> void:
	attract = is_attract
	var l := Levels.make(id)
	world = World.new(l, Save.data.dash, Save.data.glide); world.assist = Save.opt("assist"); world.quiet = false
	if resume: world.from_save(resume)
	if attract: world._place(150.0, 0.0)
	var low := is_low()
	var cl := CanvasLayer.new(); cl.layer = -10; add_child(cl)
	back = Backdrop.new(); cl.add_child(back); back.setup(l.theme, l.start.y, low)
	add_child(root)
	terrain = TerrainView.new(); root.add_child(terrain); terrain.build(l, low)
	actors = ActorView.new(); actors.w = world; actors.z_index = 5; actors.old_bells = int(Save.level(id).bells); root.add_child(actors)
	hero = HeroView.new(); hero.z_index = 8; root.add_child(hero)
	fx = Fx.new(); fx.z_index = 10; root.add_child(fx)
	var fl := CanvasLayer.new(); fl.layer = 1; add_child(fl)
	flash = ColorRect.new(); flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); flash.color = Kit.INK; flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; fl.add_child(flash)
	prev = Vector2(world.p.x, world.p.y); cur = prev; cam = cur + Vector2(120, -70)
	Sfx.start("menu" if attract else l.theme); running = true
	if not attract and resume.is_empty() and hud: hud.say(l.title, l.sub)

func is_low() -> bool: return int(Save.opt("quality")) == 1 or auto_low
func to_screen(p: Vector2) -> Vector2: return root.transform * p

func _physics_process(_dt: float) -> void:
	if world == null or not running: return
	if freeze > 0.0: freeze -= World.DT; return
	prev = cur
	var inp := 0 if attract else Ctl.bits()
	if demo_i < demo.size(): inp = demo[demo_i]; demo_i += 1
	world.step(inp)
	cur = Vector2(world.p.x, world.p.y)
	if prev.distance_squared_to(cur) > 3600.0: prev = cur; cam = cur + Vector2(0, -60) if absf(cam.y - cur.y) > 900.0 else cam
	for e: Array in world.events: _event(e)
	world.events.clear()
	if world.phase == World.WIN and world.phase_t > 2.6 and not end_sent: end_sent = true; finished.emit(world)

func _process(dt: float) -> void:
	if world == null: return
	var p := world.p
	if demo.size(): _stats(dt)
	if not running: dt = 0.0
	dt = minf(dt, 0.05)
	var h := prev.lerp(cur, Engine.get_physics_interpolation_fraction())
	hx = h.x; hy = h.y
	hero.position = h; hero.update(p, dt, world.phase == World.WIN); hero.visible = world.phase != World.DEAD
	chain_t -= dt
	if chain_t <= 0.0: chain = 0
	fade = move_toward(fade, 0.0, dt * 2.2); flash.color.a = fade
	_camera(dt)
	var vs := get_viewport_rect().size / zoom
	actors.view = Rect2(cam - vs * 0.5, vs).grow(30.0); actors.update(dt)
	terrain.update(p, h.x, h.y)
	_ambient(dt, p, vs)
	if not attract:
		var wd := 0.0
		for f in world.level.falls: wd = maxf(wd, 1.0 - clampf(absf(f.x - h.x) / 700.0, 0.0, 1.0))
		for f in world.level.waters: wd = maxf(wd, 0.7 if h.x > f.x0 - 200.0 and h.x < f.x1 + 200.0 and absf(f.y - h.y) < 400.0 else 0.0)
		Sfx.update(p.flow if not world.boss_on else 1.0, clampf(p.speed() / 800.0, 0.0, 1.0), wd)
		# Otomatik kalite: sürekli yavaşsa çözünürlüğü düşür
		if running and int(Save.opt("quality")) == 0 and not auto_low:
			slow_t = slow_t + dt if Engine.get_frames_per_second() < 48.0 and Engine.get_process_frames() > 300 else 0.0
			if slow_t > 4.0: auto_low = true; get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT

func _stats(dt: float) -> void:
	stat[0] += dt; stat[1] += 1; stat[2] = maxf(stat[2], dt)
	if stat[0] >= 4.0:
		print("FIRIL-FPS %s t=%.1f x=%d fps=%.1f en_uzun=%.1fms isleme=%.1fms fizik=%.1fms cizim=%d bellek=%.0fMB can=%d" % [world.level.id, world.time, world.p.x, stat[1] / stat[0], stat[2] * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6 + Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6, world.p.hp])
		stat = [0.0, 0, 0.0]

func _camera(dt: float) -> void:
	var vp := get_viewport_rect().size; var p := world.p
	var z := minf(vp.y / 500.0, vp.x / 860.0) * lerpf(1.0, 0.82, p.flow)
	var l := world.level; var arena: Dictionary = l.boss
	if world.boss_on: z = minf(z, vp.x / (arena.x1 - arena.x0 + 40.0))
	zoom = lerpf(zoom, z, 1.0 - exp(-2.2 * dt)) if fade < 0.95 else z
	var v := p.gs * cos(p.ang) if p.ground else p.vx
	look = lerpf(look, clampf(v * 0.36, -210.0, 210.0) + p.face * 34.0, 1.0 - exp(-2.6 * dt))
	var tgt := Vector2(hx + look, hy - 62.0 + clampf(p.vy * 0.10, -30.0, 110.0) + (70.0 if p.ground and p.pin & Hero.DOWN and absf(p.gs) < 20.0 else 0.0))
	if attract: tgt = Vector2(30.0 + sin(Time.get_ticks_msec() * 0.0002) * 40.0, hy - 96.0)
	if world.boss_on: tgt.x = (arena.x0 + arena.x1) * 0.5; tgt.y = hy * 0.4 + 0.6 * (arena.y0 + 700.0) - 40.0
	cam.x = lerpf(cam.x, tgt.x, 1.0 - exp(-(9.0 + absf(v) * 0.008) * dt)); cam.y = lerpf(cam.y, tgt.y, 1.0 - exp(-(5.0 + absf(hy - 62.0 - cam.y) * 0.035) * dt))
	var b := l.bounds
	for r in l.rooms: if r.has_point(Vector2(hx, hy - 10.0)): b = r
	var hv := vp / zoom * 0.5
	var c := cam
	c.x = clampf(c.x, b.position.x + hv.x, b.end.x - hv.x) if b.size.x > hv.x * 2.0 else b.get_center().x
	c.y = clampf(c.y, b.position.y + hv.y, b.end.y - hv.y) if b.size.y > hv.y * 2.0 else b.get_center().y
	cam = c
	shake = maxf(shake - dt * 26.0, 0.0)
	var o := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake if Save.opt("shake") else Vector2.ZERO
	root.scale = Vector2.ONE * zoom; root.position = vp * 0.5 - (c + o) * zoom
	back.cam = c

func _ambient(dt: float, p: Hero, vs: Vector2) -> void:
	windt -= dt
	if windt <= 0.0 and dt > 0.0:
		windt = 0.3 if is_low() else 0.13
		var th := world.level.theme; var e := cam + Vector2(randf_range(-0.6, 0.6) * vs.x, randf_range(-0.55, 0.3) * vs.y)
		if randf() < 0.3 and th != "gece": fx.add(e.x, e.y, randf_range(-25, 25), randf_range(-14, 10), 4.0, 9.0, "butterfly", [Color("fff0b0"), Color("ffb0a0"), Color("c0e8ff")][randi() % 3], 0.0, 1.5)
		elif th == "gece" or th == "gunbatimi" and randf() < 0.5: fx.add(e.x, e.y, randf_range(-9, 9), randf_range(-16, -3), 3.5, 7.0, "glow", Color("fff0a0") if th == "gunbatimi" else Color("a0ffe8"))
		else: fx.add(e.x + vs.x * 0.2, e.y - vs.y * 0.2, randf_range(-90, -30), randf_range(14, 46), 5.0, randf_range(4, 7), "leafbit", Art.TINT[th], 0.0, 2.6)
	if p.ground and p.speed() > 300.0 and randf() < dt * p.speed() * 0.045: fx.dust(hx, hy, signf(p.gs), 1, clampf(p.speed() / 600.0, 0.5, 1.2))
	if p.flow > 0.55 and randf() < dt * 26.0:
		fx.add(cam.x + signf(p.vx if not p.ground else p.gs) * vs.x * 0.55, cam.y + randf_range(-0.5, 0.5) * vs.y, -signf(p.vx if not p.ground else p.gs) * randf_range(900, 1500), 0.0, 0.5, 3.0, "streak", Color(1, 1, 1, 0.45 * p.flow))
	if p.stream >= 0: fx.add(hx + randf_range(-14, 14), hy - 16 + randf_range(-14, 14), 0, 0, 0.6, randf_range(6, 14), "glow", Color("d8fbff"))
	if p.glide and randf() < dt * 14.0: fx.add(hx, hy - 44, randf_range(-60, 60), 50, 0.5, 5.0, "leafbit", Color("ffd98a"), 0, 6)

func _event(e: Array) -> void:
	var x: float = e[1]; var y: float = e[2]; var v: Variant = e[3]
	var tint: Color = Art.TINT[world.level.theme]
	match e[0]:
		"jump": Sfx.play("jump", randf_range(0.96, 1.05), -5); hero.kick(5.0); fx.dust(x, y, 0, 4)
		"double": Sfx.play("double", 1.0, -5); hero.dspin = 1.0; hero.kick(4.0); fx.burst(x, y + 16, 7, 130, "leafbit", Color("ffc46a"), 6, 220, 0.6)
		"walljump": Sfx.play("walljump", 1.0, -4); hero.kick(4.0); fx.burst(x, y, 6, 130, "puff", Color(1, 1, 1, 0.7), 10, 0, 0.35)
		"wallslide":
			if world.tick % 9 == 0: fx.add(x, y, -v * 20.0, -30, 0.4, 9, "puff", Color(1, 1, 1, 0.5))
		"land":
			var k := clampf(v / 800.0, 0.0, 1.0)
			if v > 120.0: Sfx.play("land", randf_range(0.9, 1.1), lerpf(-20, -5, k)); hero.kick(-7.0 * k - 1.0); fx.dust(x, y, 1, int(2 + k * 4)); fx.dust(x, y, -1, int(2 + k * 4))
		"roll": Sfx.play("roll", randf_range(0.95, 1.1), -10, 0.2)
		"skid": 
			Sfx.play("skid", 1.0, -14, 0.22)
			if world.tick % 5 == 0: fx.dust(x, y, -v, 1)
		"dash":
			Sfx.play("dash", 1.0, -3); Ctl.buzz(18); shake = 3.0; hero.kick(-3.0)
			for i in 9: fx.add(x - v * i * 7, y + randf_range(-14, 14), -v * randf_range(150, 420), 0, 0.35, 4, "streak", Color("fff0c0"))
		"pollen":
			chain = chain + 1 if chain_t > 0.0 else 0; chain_t = 0.9
			Sfx.play("pollen", [1.0, 1.122, 1.26, 1.335, 1.498, 1.682, 1.888, 2.0][mini(chain, 7)], -9, 0.02); hud_bump("pollen")
			fx.add(x, y, 0, -30, 0.3, 24, "glow", Color("ffe9a0"), 0, 0, 60); fx.burst(x, y, 2, 80, "glow", Color("fff2b0"), 5, 0, 0.4)
		"bell":
			Sfx.play("bell"); Sfx.duck = 0.8; Ctl.buzz(30); freeze = 0.06; shake = 3.0; hero.joy = 1.4; hud_bump("bell")
			fx.burst(x, y, 22, 260, "glow", Color("bdf6ff"), 12, 60, 0.9)
			var n := 0
			for i in 3: if (world.bells | actors.old_bells) >> i & 1: n += 1
			say("Rüzgâr çanı", "%d / 3" % n, 2.2)
		"spring": Sfx.play("spring", randf_range(0.95, 1.05), -4); actors.bounce[v] = 0.5; hero.kick(8.0); Ctl.buzz(12); fx.burst(x, y - 20, 6, 150, "leafbit", tint, 6)
		"foe": Sfx.play("foe", 1.0 + chain * 0.03, -3); freeze = 0.045; shake = 4.0; Ctl.buzz(20); fx.burst(x, y, 10, 210, "puff", Color(1, 0.97, 0.88, 0.9), 13, 0, 0.4); fx.burst(x, y, 6, 200, "leafbit", tint, 7)
		"pop": Sfx.play("foe", 1.5, -12); fx.burst(x, y, 5, 120, "puff", Color("ffb08a"), 8, 0, 0.3)
		"hurt": Sfx.play("hurt"); shake = 9.0; freeze = 0.08; Ctl.buzz(60); hero.wow = 0.8; hud_bump("hp"); fx.burst(x, y - 20, 8, 200, "leafbit", Color("ff7a5a"), 8)
		"pit": Sfx.play("hurt", 0.8); fade = 1.0; hero.wow = 0.8
		"dead": Sfx.play("dead"); Sfx.duck = 1.0; fx.burst(x, y - 20, 18, 240, "leafbit", Color("ffb060"), 9)
		"respawn": fade = 1.0; cam = cur
		"heal": Sfx.play("heal"); hud_bump("hp"); fx.burst(x, y - 20, 8, 110, "glow", Color("ffb0b0"), 9, -80)
		"break": Sfx.play("break"); shake = 7.0; freeze = 0.05; Ctl.buzz(35); fx.burst(x, y, 16, 330, "leafbit", Color("b98a5a"), 14, 800, 0.9); fx.burst(x, y, 8, 160, "puff", Color(1, 0.95, 0.85, 0.8), 18, 0, 0.5)
		"check":
			Sfx.play("check"); actors.bounce[v] = 0.9; hud_bump("hp"); fx.burst(x, y - 82, 14, 200, "leafbit", Color("ffd45c"), 8)
			if not attract: Save.data.run = world.to_save(); Save.flush()
		"shrine":
			Sfx.play("shrine"); Sfx.duck = 1.0; shake = 5.0; hero.joy = 2.0; fx.burst(x, y - 70, 30, 320, "glow", Color("ffe2a0"), 14, 0, 1.2)
			Save.data[v] = true; Save.flush()
			say("Rüzgâr Atılımı" if v == "dash" else "Tohum Süzülüşü", "Yeni yetenek kazandın", 3.6)
		"door": Sfx.play("door"); fade = 1.0; cur = Vector2(v[0], v[1]); prev = cur; cam = cur + Vector2(0, -60)
		"switch": Sfx.play("switch"); actors.bounce[0] = 0.0
		"chime": Sfx.play("chime", [0.75, 1.0, 1.335][int(v[0]) % 3], -2); fx.burst(x, y, 6, 110, "glow", Color("e0d0ff") if v[1] else Color("ff9090"), 9, 0)
		"solved": Sfx.play("check", 1.2); say("Melodi tamam", "Yukarıda bir kapı açıldı", 2.6)
		"gate": Sfx.play("gate", 1.0, -4)
		"leaf": Sfx.play("roll", 0.7, -12)
		"splash": Sfx.play("splash", randf_range(0.9, 1.1), -5); fx.burst(x, y - 8, 12, 230, "glow", Color(0.9, 1, 1, 0.9), 8, 900, 0.6)
		"skim": Sfx.play("skim", randf_range(0.95, 1.15), -4); fx.burst(x, y, 9, 200, "glow", Color.WHITE, 7, 800, 0.45); Ctl.buzz(10)
		"swim": Sfx.play("swim", 1.0, -6); fx.burst(x, y, 4, 60, "glow", Color(1, 1, 1, 0.6), 5, -120, 0.7)
		"stream": Sfx.play("stream"); shake = 4.0; Ctl.buzz(40); fx.burst(x, y - 16, 16, 260, "glow", Color("c8f8ff"), 12, 0, 0.7)
		"streamout": Sfx.play("double", 0.8, -4); hero.dspin = 1.0
		"spit": Sfx.play("spit", 1.0, -8)
		"bonk": Sfx.play("clang", 1.4, -14)
		"clang": Sfx.play("clang"); shake = 4.0
		"roar": Sfx.play("roar"); Sfx.start("boss"); shake = 12.0; say("Boğum", "Köklerin düğümü", 2.6)
		"leap", "charge": Sfx.play("roar", 1.7, -10)
		"crash": Sfx.play("crash"); shake = 13.0; Ctl.buzz(50); fx.burst(x, y, 16, 280, "puff", Color(1, 0.9, 0.8, 0.8), 20, 0, 0.6)
		"bosshit": Sfx.play("foe", 0.6); Sfx.play("break"); shake = 14.0; freeze = 0.14; Ctl.buzz(80); fx.burst(x, y, 24, 380, "leafbit", Color("ffb050"), 14)
		"bossdie": Sfx.play("roar", 0.7); Sfx.start(world.level.theme); shake = 18.0; freeze = 0.25; fx.burst(x, y, 40, 460, "leafbit", Color("ffb050"), 15, 400, 1.6)
		"bossgone": Sfx.play("bell"); fx.burst(x, y - 58, 40, 420, "glow", Color("ffe9a0"), 16, -60, 1.6); say("Boğum çözüldü", "Kökler yeniden nefes alıyor", 3.2)
		"win": Sfx.start(""); Sfx.play("win"); hero.joy = 9.0; shake = 4.0; Ctl.buzz(60); fx.burst(x, y - 184, 40, 420, "leafbit", Color("ffd45c"), 12, 160, 2.0)

func hud_bump(k: String) -> void: if hud: hud.bump(k)
func say(a: String, b: String, s := 3.0) -> void: if hud: hud.say(a, b, s)
