extends Node
## Ekran görüntüsü aracı: tools/shoot.sh <genişlik>x<yükseklik> title map settings3 1-1@4.5 1-3@50 ...
func _ready() -> void:
	Save.locked = true; Save.data = Save.DEFAULTS.duplicate(true)
	var m: Node = load("res://scenes/main.tscn").instantiate(); add_child(m)
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	var tag := "%d" % get_window().size.x
	for a in OS.get_cmdline_user_args():
		if a.contains("@"):
			var q := a.split("@"); var n := int(float(q[1]) * 120.0)
			var tr: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/replays/%s.json" % q[0]))
			var seq := PackedInt32Array()
			for x in tr[2]: for i in int(x[1]): seq.append(int(x[0]))
			Save.data.dash = bool(tr[0]); Save.data.glide = bool(tr[1])
			m.play(q[0]); var g: Game = m.game; g.running = false; var w := g.world; w.quiet = true
			if q.size() > 3: w._place(float(q[2]), float(q[3])); n = 0; seq.fill(0)
			for i in n: w.step(seq[i])
			g.cur = Vector2(w.p.x, w.p.y); g.prev = g.cur; g.cam = g.cur; g.fade = 0.3; w.quiet = false; g.hero.trail.clear()
			for i in 110:
				if n + i < seq.size(): 
					g.prev = g.cur; w.step(seq[n + i]); g.cur = Vector2(w.p.x, w.p.y)
					for e in w.events: g._event(e)
					w.events.clear()
				if i % 2: g.running = true; g._process(1.0 / 60.0); g.fx._process(1.0 / 60.0); g.running = false
				if i % 12 == 0: await get_tree().process_frame
		elif a.begins_with("settings"): m.settings(m.title, int(a.right(1)))
		elif a == "touch": Ctl.touch_mode = true; m._device(); m.pad.act_on = true
		elif a == "result": m._result(m.game.world)
		elif a == "touch_edit": Ctl.touch_mode = true; m.touch_edit(m.title)
		else: m.call(a)
		for i in 12: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://build/shots/%s_%s.png" % [tag, a.replace("@", "_")])
	get_tree().quit()
