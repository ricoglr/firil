extends Node
## Masaüstü profil: tools/prof.sh 1-1  — her görünümün kare başı maliyeti (µs)
func _ready() -> void:
	Save.locked = true; Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var m: Node = load("res://scenes/main.tscn").instantiate(); add_child(m)
	var id: String = OS.get_cmdline_user_args()[0]; var tr: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/replays/%s.json" % id))
	Save.data.dash = bool(tr[0]); Save.data.glide = bool(tr[1]); m.play(id); m.mode = "olcum"; var g: Game = m.game
	for x in tr[2]: for i in int(x[1]): g.demo.append(int(x[0]))
	await get_tree().create_timer(4.0).timeout
	g.demo.clear(); g.set_physics_process(false)
	var ms := func() -> float:
		await get_tree().create_timer(0.3).timeout
		var a := Time.get_ticks_usec(); var f := Engine.get_process_frames(); await get_tree().create_timer(1.0).timeout
		return (Time.get_ticks_usec() - a) / 1000.0 / (Engine.get_process_frames() - f)
	var base: float = await ms.call(); print("FIRIL kare %.2f ms (%s)" % [base, get_window().size])
	var parts := {"arkaplan": g.back, "arazi": g.terrain, "nesneler": g.actors, "kahraman": g.hero, "parcacik": g.fx, "hud": g.hud, "arazi_geri": g.terrain._back, "arazi_orta": g.terrain._mid, "arazi_on": g.terrain._front}
	for n: String in parts:
		parts[n].visible = false; var v: float = await ms.call(); parts[n].visible = true; print("  us %-11s %.2f ms" % [n, base - v])
	get_window().size = Vector2i(800, 360); print("  us kucuk pencere %.2f ms" % (await ms.call()))
	get_tree().quit()
