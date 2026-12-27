extends SceneTree
## Bölümün gerçekten oynanabildiğini kanıtlayan arama botu.
## Oyunun kendi fiziğini rastgele ama akıllı girdilerle oynatır, yeni ulaştığı her yeri hatırlar.
## Kullanım: tools/gd.sh 80 -s tools/solve.gd -- 1-1 55 [tohum]
var cells := {}
var keys: Array = []
var best := -1e9

func key(w: World) -> int:
	var g := w.chime_seq.get("melodi", 0) as int
	var boss := 0
	for e in w.active: if e.k == Ent.BOSS: boss = (4 - e.hp) + (5 if w.boss_on else 0) + (10 if e.st == BossSim.GONE else 0)
	var sw := 0
	for e in w.active: if e.k == Ent.GATE and e.st == 1 and e.t > 0.0: sw = 1 + int(e.t)
	return hash([int(w.p.x / 70.0), int(w.p.y / 70.0), g, boss, sw, w.p.speed() > 380.0, w.has_dash])

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var id: String = a[0]
	var limit := float(a[1])
	seed(int(a[2]) if a.size() > 2 else 7)
	var dash := id != "1-1"
	var glide := id == "1-3" or id == "1-B"
	var l := Levels.make(id)
	var w := World.new(l, dash, glide); w.quiet = true
	# İsteğe bağlı: belirli bir noktadan tek çanı ara (… x y çan)
	var want := -1
	if a.size() > 5:
		w._place(float(a[3]), float(a[4])); w.has_glide = true; want = int(a[5])
	var root := {"s": w.snap(), "n": 0, "x": w.p.x, "par": null, "m": []}
	cells[key(w)] = root; keys.append(root)
	var found := {}
	var goal_x := 0.0
	for e in l.ents: if e.k == Ent.GOAL: goal_x = e.x
	var t0 := Time.get_ticks_msec()
	var steps := 0
	var win: Variant = null
	var top := root
	if want >= 0: win = {"time": 0.0}
	while Time.get_ticks_msec() - t0 < limit * 1000.0:
		var c: Dictionary = top
		var r := randf()
		if win or r > 0.55:
			c = keys[randi() % keys.size()]
			for i in 5:
				var q: Dictionary = keys[randi() % keys.size()]
				if q.n < c.n: c = q
		elif r > 0.12:
			c = keys[maxi(0, keys.size() - 1 - int(absf(randfn(0.0, 40.0))))]
		c.n += 1
		w.restore(c.s)
		var par := c
		var ms: Array = []
		var toward := Hero.R if randf() < (0.62 if win else 0.8) else Hero.L
		for k in 14:
			var inp: int = toward if randf() < 0.85 else [Hero.L, Hero.R, 0][randi() % 3]
			var q := randf()
			if q < 0.42: inp |= Hero.JUMP
			elif q < 0.6: inp |= Hero.DOWN
			if randf() < 0.12: inp |= Hero.DASH
			if randf() < 0.1: inp |= Hero.ACT
			var n := randi_range(5, 48)
			for i in n: w.step(inp)
			steps += n
			ms.append([inp, n])
			for bi in 3:
				if w.bells >> bi & 1 and not found.has(bi): found[bi] = snappedf(w.time, 0.1)
			if w.phase == World.WIN:
				if win == null or w.time < win.time: win = {"par": par, "m": ms.duplicate(), "time": w.time}
				break
			if w.phase != World.PLAY or w.p.hp < 2: break
			var ky := key(w)
			if not cells.has(ky):
				var nc := {"s": w.snap(), "n": 0, "x": w.p.x, "par": par, "m": ms.duplicate()}
				cells[ky] = nc; keys.append(nc); par = nc; ms = []
				if w.p.x > top.x and w.p.y > -1900.0: top = nc
		if (win and found.size() == 3) or found.has(want): break
	var res := {"level": id, "want": want, "win": win != null, "win_time": snappedf(win.time, 0.1) if win else -1.0, "bells": found, "max_x": int(top.x), "y": int(top.s.p.y), "goal_x": goal_x, "cells": cells.size(), "steps": steps, "sec": (Time.get_ticks_msec() - t0) / 1000}
	print(JSON.stringify(res))
	if win and want < 0:
		var path: Array = []
		var n: Variant = {"par": win.par, "m": win.m}
		while n:
			var mm: Array = n.m.duplicate(); mm.reverse(); path.append_array(mm); n = n.par
		path.reverse()
		DirAccess.make_dir_recursive_absolute("res://tests/replays")
		var f := FileAccess.open("res://tests/replays/%s.json" % id, FileAccess.WRITE)
		f.store_string(JSON.stringify([dash, glide, path])); f.close()
	quit()
