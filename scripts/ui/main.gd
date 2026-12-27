extends Node
## Uygulama akışı: menü, harita, dolap, ayarlar, oyun, duraklatma, sonuç.
var game: Game
var ui := CanvasLayer.new()
var screen: Control
var hud: Hud
var pad: TouchPad
var pause_btn: Button
var mode := ""
var ret: Callable
var rebinding := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = true
	Engine.max_fps = 60 if OS.has_feature("mobile") else 0      # pil ve ısınma
	ui.layer = 5; add_child(ui)
	_apply_quality(); title()
	Ctl.device_changed.connect(_device)
	if OS.is_debug_build() and FileAccess.file_exists("user://demo.json"): _demo()

## Cihaz ölçümü (yalnızca hata ayıklama sürümü): user://demo.json = [bölüm, atılım, süzülme, [[girdi, adım], …]]
func _demo() -> void:
	var d: Array = JSON.parse_string(FileAccess.get_file_as_string("user://demo.json"))
	var kind := int(d[4]) if d.size() > 4 else 0      # 1: katman ölçümü, 2: gerçek kayda yazar (kapat/aç sınaması), 3: 2 + çizim kapalı (iOS simülatörü yazılımsal çizer)
	Save.locked = kind < 2; RenderingServer.render_loop_enabled = kind != 3; Save.data.dash = bool(d[1]); Save.data.glide = bool(d[2]); play(d[0])
	for m in d[3]: for i in int(m[1]): game.demo.append(int(m[0]))
	if kind == 1: _layers()
	game.finished.connect(func(w: World) -> void: print("FIRIL-BITTI %s sure=%.2f" % [w.level.id, w.time]))

## Katmanları sırayla gizleyip kare süresini yazar: çizim maliyetinin nereden geldiğini gösterir.
func _layers() -> void:
	await get_tree().create_timer(3.0).timeout
	game.demo.clear()
	var all := [game.back, game.terrain, game.actors, game.hero, game.fx, ui]
	for part: Array in [["tam", []], ["arkaplan", [0]], ["arazi", [1]], ["nesneler", [2]], ["parcacik", [4]], ["arayuz", [5]], ["hepsi", [0, 1, 2, 3, 4, 5]]]:
		for i: int in part[1]: all[i].visible = false
		await get_tree().create_timer(0.4).timeout
		var t := Time.get_ticks_usec(); var f := Engine.get_frames_drawn(); await get_tree().create_timer(2.0).timeout
		print("FIRIL-KATMAN %s gizli: %.1f ms" % [part[0], (Time.get_ticks_usec() - t) / 1000.0 / maxi(1, Engine.get_frames_drawn() - f)])
		for i: int in part[1]: all[i].visible = true

func _apply_quality() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if int(Save.opt("quality")) == 1 else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS

func _notification(n: int) -> void:
	if n in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		if mode == "play": pause()
		if game and not game.attract and game.world.phase != World.WIN and game.world.cp_id >= 0: Save.data.run = game.world.to_save()
		if n != NOTIFICATION_APPLICATION_FOCUS_OUT or mode == "pause": Save.flush()
		if pad: pad.release()
		Ctl.clear()
	elif n == NOTIFICATION_WM_GO_BACK_REQUEST: _back()

func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo():
		if rebinding: _bind(e as InputEventKey); get_viewport().set_input_as_handled()
		elif e.physical_keycode == KEY_ESCAPE or e.physical_keycode == KEY_P and mode in ["play", "pause"]: _back()
func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START: _back()
	if rebinding and e is InputEventKey and e.pressed and not e.is_echo(): _bind(e); get_viewport().set_input_as_handled()

func _back() -> void:
	match mode:
		"play": pause()
		"pause": resume()
		"title": if OS.get_name() == "Android": Save.flush(); get_tree().quit()
		"result": map()
		_: if ret.is_valid(): ret.call()

# --- sahne yönetimi ---
func _show(m: String, c: Control) -> void:
	if screen: screen.queue_free()
	mode = m; screen = c
	if c:
		c.theme = Kit.theme(); ui.add_child(c); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_focus.call_deferred(c)
func _focus(c: Control) -> void:
	if Ctl.touch_mode or not is_instance_valid(c): return
	for b in c.find_children("*", "Button", true, false):
		if not b.disabled and b.is_visible_in_tree() and not b.has_meta("skip"): b.grab_focus(); return
func _load(id: String, res := {}, attract := false) -> void:
	for n in [game, hud, pad, pause_btn]: if is_instance_valid(n): n.queue_free()
	hud = null; pad = null; pause_btn = null
	game = Game.new(); add_child(game)
	if not attract:
		hud = Hud.new(); hud.g = game; hud.theme = Kit.theme(); ui.add_child(hud)
		pad = TouchPad.new(); ui.add_child(pad); game.hud = hud
		pause_btn = Kit.button("II", pause); pause_btn.theme = Kit.theme(); pause_btn.set_meta("skip", true); pause_btn.focus_mode = Control.FOCUS_NONE; pause_btn.custom_minimum_size = Vector2(66, 62); ui.add_child(pause_btn)
		game.finished.connect(_result)
	game.start(id, res, attract)
	_device()
func _device() -> void: if is_instance_valid(pad): pad.visible = Ctl.touch_mode and mode == "play"; pad.queue_redraw()

func _process(_dt: float) -> void:
	if is_instance_valid(pause_btn):
		var vp := get_viewport().get_visible_rect().size; var s := Kit.safe(vp)
		pause_btn.position = Vector2(vp.x - s.z - 92, 22 + s.y); pause_btn.visible = mode == "play"
	if is_instance_valid(pad) and mode == "play" and game.world:
		var a := game.world.has_glide and false
		for e in game.world.active: if e.k in [Ent.DOOR, Ent.CHIME] and absf(e.x - game.world.p.x) < 60.0 and absf(e.y - game.world.p.y) < 90.0: a = true
		if a != pad.act_on or game.world.has_dash != pad.dash_on: pad.act_on = a; pad.dash_on = game.world.has_dash; pad.queue_redraw()

func play(id: String, res := {}) -> void:
	_show("play", null); _load(id, res); mode = "play"; _device()
func pause() -> void:
	if mode != "play" or game.world.phase == World.WIN: return
	game.running = false; mode = "pause"; pad.release(); _device(); Sfx.quiet_ambience(); Sfx.music.stream_paused = true
	if game.world.cp_id >= 0: Save.data.run = game.world.to_save(); Save.flush()
	pause_screen()
func resume() -> void: _show("play", null); game.running = true; Ctl.clear(); Sfx.music.stream_paused = false; _device()
func _leave() -> void: Sfx.music.stream_paused = false; Sfx.quiet_ambience()

# --- ekranlar ---
func _dim(a := 0.55) -> ColorRect: var r := ColorRect.new(); r.color = Color(Kit.INK, a); return r

func title() -> void:
	_leave()
	if not is_instance_valid(game) or not game.attract: _load("1-1", {}, true)
	var c := Control.new(); var logo := Logo.new(); logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); logo.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(logo)
	var v := Kit.vbox(13); var s := Kit.safe(get_viewport().get_visible_rect().size)
	v.set_anchors_preset(Control.PRESET_CENTER_LEFT); v.position = Vector2(86 + s.x, 10); v.offset_left = 86 + s.x; v.offset_top = 6; c.add_child(v)
	var run: Dictionary = Save.data.run
	if run: v.add_child(Kit.button("Devam et", func() -> void: play(run.level, run), true, 300)); 
	var fresh: bool = Save.data.levels.is_empty() and run.is_empty()
	v.add_child(Kit.button("Oyna" if fresh else "Harita", (func() -> void: play("1-1")) if fresh else map, run.is_empty(), 300))
	var h := Kit.hbox(12); h.add_child(Kit.button("Dolap", wardrobe)); h.add_child(Kit.button("Ayarlar", func() -> void: settings(title))); v.add_child(h)
	_show("title", c)

func map() -> void:
	_leave(); ret = title
	if not is_instance_valid(game) or not game.attract: _load("1-1", {}, true)
	var c := Control.new(); c.add_child(_full(_dim(0.62)))
	var v := Kit.vbox(20); c.add_child(Kit.center(v))
	var top := Kit.hbox(26); top.add_child(Kit.label("Yeşil Vadiler", 50, Kit.head)); 
	var st := Kit.label("%d çan   %d polen" % [Save.bell_count(), int(Save.data.wallet)], 28, null, Kit.GOLD); st.size_flags_vertical = Control.SIZE_SHRINK_CENTER; top.add_child(st); v.add_child(top)
	var row := Kit.hbox(16); v.add_child(row)
	for id: String in Levels.ORDER: row.add_child(_card(id))
	var next := Kit.label("Sıradaki diyarlar henüz yapım aşamasında: Gökyüzü Adaları, Kristal Mağaralar, Su Altı Krallığı, Mekanik Şehir, Gizemli Orman", 21, null, Color(Kit.CREAM, 0.72))
	next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; next.custom_minimum_size.x = 1000; v.add_child(next)
	var b := Kit.hbox(); b.alignment = BoxContainer.ALIGNMENT_CENTER; b.add_child(Kit.button("Geri", title)); b.add_child(Kit.button("Dolap", wardrobe)); v.add_child(b)
	_show("map", c)

func _full(x: Control) -> Control: x.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); x.mouse_filter = Control.MOUSE_FILTER_STOP; return x

func _card(id: String) -> Control:
	var info: Dictionary = Levels.INFO[id]; var d := Save.level(id); var open := Save.unlocked(id)
	var b := Kit.button("", func() -> void: play(id)); b.custom_minimum_size = Vector2(262, 318); b.disabled = not open; b.clip_contents = true
	var sb := Kit.box(Kit.CREAM, 24, 0); b.add_theme_stylebox_override("normal", sb); b.add_theme_stylebox_override("hover", Kit.box(Color.WHITE, 24, 0)); b.add_theme_stylebox_override("disabled", Kit.box(Color(0.55, 0.66, 0.66, 0.55), 24, 0))
	var pic := LevelPic.new(); pic.theme_id = info.theme; pic.open = open; pic.position = Vector2(12, 12); pic.size = Vector2(238, 132); pic.mouse_filter = Control.MOUSE_FILTER_IGNORE; pic.clip_contents = true; b.add_child(pic)
	var v := Kit.vbox(3); v.position = Vector2(18, 152); v.custom_minimum_size.x = 226; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(v)
	v.add_child(Kit.label(info.title, 25, Kit.head, Kit.INK))
	if open:
		var s := Kit.label(info.sub, 18, null, Color(Kit.INK, 0.75)); v.add_child(s)
		var h := BellRow.new(); h.bells = int(d.bells); h.leaves = int(d.leaves); h.custom_minimum_size = Vector2(226, 62); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(h)
		v.add_child(Kit.label("En iyi %s" % Kit.clock(d.time) if d.done else "Hedef %s" % Kit.clock(Levels_par(id)), 20, null, Kit.INK))
	else:
		var s := Kit.label("%d çan topla (%d/%d)" % [Levels.BONUS_BELLS, Save.bell_count(), Levels.BONUS_BELLS] if id == "1-B" else "Önceki bölümü bitir", 20, null, Kit.INK); s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; s.custom_minimum_size.x = 226; v.add_child(s)
	return b
func Levels_par(id: String) -> float: return {"1-1": 75.0, "1-2": 80.0, "1-3": 120.0, "1-B": 48.0}[id]

func wardrobe() -> void:
	ret = map if mode == "map" else title
	var back := ret
	var c := Control.new(); c.add_child(_full(_dim(0.62))); var v := Kit.vbox(22); c.add_child(Kit.center(v))
	var top := Kit.hbox(24); top.add_child(Kit.label("Dolap", 50, Kit.head)); var wl := Kit.label("%d polen" % int(Save.data.wallet), 28, null, Kit.GOLD); wl.size_flags_vertical = Control.SIZE_SHRINK_CENTER; top.add_child(wl); v.add_child(top)
	var row := Kit.hbox(14); v.add_child(row)
	for s: Dictionary in Save.SKINS:
		var own: bool = Save.data.skins.has(s.id); var on: bool = Save.data.skin == s.id
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Kit.box(Color(Kit.CREAM, 0.97 if on else 0.8), 24, 14, 5 if on else 0, Kit.GOLD)); var q := Kit.vbox(8); p.add_child(q)
		var pic := SkinPic.new(); pic.skin = s.id; pic.custom_minimum_size = Vector2(160, 150); q.add_child(pic)
		var l := Kit.label(s.name, 25, Kit.head, Kit.INK); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; q.add_child(l)
		var wear := func() -> void:
			if not own: Save.data.wallet = int(Save.data.wallet) - int(s.cost); Save.data.skins.append(s.id); Sfx.play("shrine")
			Save.data.skin = s.id; Save.flush(); if is_instance_valid(game): game.hero.reskin()
			wardrobe(); ret = back
		var b := Kit.button("Üstünde" if on else ("Giy" if own else "%d polen" % s.cost), wear, own and not on)
		b.disabled = on or (not own and int(Save.data.wallet) < int(s.cost)); q.add_child(b); row.add_child(p)
	var h := Kit.hbox(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(Kit.button("Geri", func() -> void: back.call())); v.add_child(h)
	_show("wardrobe", c); ret = back

func pause_screen() -> void:
	var c := Control.new(); c.add_child(_full(_dim())); var p := PanelContainer.new(); c.add_child(Kit.center(p)); var v := Kit.vbox(14); p.add_child(v)
	var l := Kit.label("Mola", 46, Kit.head); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	v.add_child(Kit.button("Devam et", resume, true, 340)); v.add_child(Kit.button("Ayarlar", func() -> void: settings(pause_screen)))
	v.add_child(Kit.button("Baştan başla", func() -> void: Save.data.run = {}; Sfx.music.stream_paused = false; Sfx.song = ""; play(game.world.level.id))); v.add_child(Kit.button("Haritaya dön", map))
	_show("pause", c)

func settings(back: Callable, tab := 0) -> void:
	var c := Control.new(); c.add_child(_full(_dim(0.7))); var p := PanelContainer.new(); c.add_child(Kit.center(p)); var v := Kit.vbox(16); p.add_child(v); p.custom_minimum_size = Vector2(860, 0)
	var tabs := Kit.hbox(10); v.add_child(tabs)
	var i := 0
	for t in ["Ses", "Oyun", "Tuşlar", "Dokunmatik"]:
		var k := i; tabs.add_child(Kit.button(t, func() -> void: settings(back, k), k == tab)); i += 1
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 40); g.add_theme_constant_override("v_separation", 12); g.custom_minimum_size.y = 330; v.add_child(g)
	var row := func(n: String, x: Control) -> void: var l := Kit.label(n); l.custom_minimum_size.x = 340; g.add_child(l); g.add_child(x)
	var flag := func(n: String, k: String) -> void:
		var flip := func() -> void:
			Save.set_opt(k, not Save.opt(k))
			if is_instance_valid(game): game.world.assist = Save.opt("assist")
			settings(back, tab)
		row.call(n, Kit.button("Açık" if Save.opt(k) else "Kapalı", flip, false, 160))
	match tab:
		0:
			for q in [["Müzik", "music"], ["Efektler", "sfx"]]: row.call(q[0], Kit.slider(Save.opt(q[1]), 0, 1, func(x: float) -> void: Save.data.opts[q[1]] = x; Sfx.apply()))
		1:
			var qn: Array = ["Otomatik", "Düşük (pil dostu)", "Yüksek"]
			row.call("Grafik", Kit.button(qn[int(Save.opt("quality"))], func() -> void: Save.set_opt("quality", (int(Save.opt("quality")) + 1) % 3); _apply_quality(); settings(back, tab)))
			flag.call("Ekran sarsıntısı", "shake"); flag.call("Yardımcı mod: can azalmaz", "assist"); flag.call("Titreşim (mobil)", "haptics")
		2:
			for a in Ctl.ACTIONS: row.call(a[1], Kit.button("Bir tuşa bas…" if rebinding == a[0] else ", ".join(Ctl.keys_of(a).map(func(k: int) -> String: return Ctl.key_name(k))), func() -> void: rebinding = a[0]; settings(back, tab)))
		3:
			row.call("Düğme boyutu", Kit.slider(Save.opt("tscale"), 0.7, 1.4, func(x: float) -> void: Save.data.opts.tscale = x)); row.call("Görünürlük", Kit.slider(Save.opt("talpha"), 0.15, 1.0, func(x: float) -> void: Save.data.opts.talpha = x))
			flag.call("Sol el düzeni", "lefty"); row.call("Yerleşim", Kit.button("Düğmeleri taşı", func() -> void: touch_edit(back)))
	var h := Kit.hbox(); v.add_child(h); h.add_child(Kit.button("Tamam", func() -> void: rebinding = ""; Save.flush(); back.call(), true))
	if tab == 2: h.add_child(Kit.button("Varsayılana dön", func() -> void: Save.set_opt("keys", {}); settings(back, 2)))
	set_meta("sback", back); _show("settings", c); ret = func() -> void: rebinding = ""; Save.flush(); back.call()

func _bind(e: InputEventKey) -> void:
	if e.physical_keycode != KEY_ESCAPE:
		var ks: Dictionary = Save.opt("keys").duplicate(); var code := int(e.physical_keycode if e.physical_keycode else e.keycode)
		for a in Ctl.ACTIONS:         # aynı tuş iki işe atanmasın
			var cur := Ctl.keys_of(a)
			if cur.has(code): cur.erase(code); ks[a[0]] = cur
		ks[rebinding] = [code]; Save.set_opt("keys", ks)
	rebinding = ""; Ctl.clear(); settings(get_meta("sback"), 2)

func touch_edit(back: Callable) -> void:
	var c := Control.new(); c.add_child(_full(_dim(0.72))); var t := TouchPad.new(); t.edit = true; c.add_child(t)
	var v := Kit.vbox(); c.add_child(Kit.center(v)); v.add_child(Kit.label("Düğmeleri sürükleyerek yerleştir", 32, Kit.head)); var h := Kit.hbox(); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h)
	h.add_child(Kit.button("Tamam", func() -> void: Save.flush(); settings(back, 3), true)); h.add_child(Kit.button("Sıfırla", func() -> void: Save.set_opt("tpos", {}); Save.set_opt("tscale", 1.0); touch_edit(back)))
	_show("touch", c); ret = func() -> void: Save.flush(); settings(back, 3)

func _result(w: World) -> void:
	var r := Save.complete(w); mode = "result"; _device(); Sfx.quiet_ambience()
	var c := Control.new(); c.add_child(_full(_dim(0.5))); var p := PanelContainer.new(); c.add_child(Kit.center(p)); var v := Kit.vbox(12); p.add_child(v); p.custom_minimum_size.x = 640
	var l := Kit.label(w.level.title + " tamam", 44, Kit.head); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	var lv := LeafRow.new(); lv.leaves = r.leaves; lv.old = r.old_leaves; lv.custom_minimum_size = Vector2(600, 158); v.add_child(lv)
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 60); v.add_child(g)
	for q in [["Süre", Kit.clock(w.time) + ("   yeni rekor" if r.new_best and r.old_leaves else "")], ["Hedef süre", Kit.clock(w.level.par)], ["Işık poleni", "%d / %d" % [w.pollen_n, w.level.pollen.size()]], ["Varış hızı ödülü", "+%d polen" % int(w.win_speed / 40.0)]]:
		g.add_child(Kit.label(q[0], 26, null, Color(Kit.CREAM, 0.75))); g.add_child(Kit.label(q[1], 26))
	var h := Kit.hbox(); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h)
	var i := Levels.ORDER.find(w.level.id); var nx: String = Levels.ORDER[i + 1] if i + 1 < Levels.ORDER.size() else ""
	if nx and Save.unlocked(nx): h.add_child(Kit.button("Sonraki bölüm", func() -> void: play(nx), true))
	h.add_child(Kit.button("Yeniden", func() -> void: play(w.level.id))); h.add_child(Kit.button("Harita", map))
	_show("result", c)
