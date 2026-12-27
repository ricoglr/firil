extends SceneTree
func _init() -> void:
	for id in Levels.ORDER:
		var l := Levels.make(id)
		var w := World.new(l, true, true); w.quiet = true
		var t0 := Time.get_ticks_usec()
		for i in 12000: w.step(Hero.R | (Hero.JUMP if (i / 60) % 2 == 0 else 0))
		print(id, " slabs=", l.slabs.size(), " ents=", l.ents.size(), " pollen=", l.pollen.size(), " bounds=", l.bounds, " us/step=", (Time.get_ticks_usec() - t0) / 12000.0, " x=", w.p.x)
	quit()
