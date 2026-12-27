extends SceneTree
## Bölüm haritalarını PNG olarak çizer: tools/gd.sh 60 -s tools/map.gd -- 1-1 [iz.json]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var l := Levels.make(a[0])
	var r := l.bounds
	var o := PackedStringArray()
	o.append('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%f %f %f %f" width="%d" height="%d"><rect x="%f" y="%f" width="99999" height="99999" fill="#dff"/>' % [r.position.x, r.position.y, r.size.x, r.size.y, r.size.x, r.size.y, r.position.x, r.position.y])
	for k in l.backs: o.append('<rect x="%f" y="%f" width="%f" height="%f" fill="#a9b"/>' % [k.x0, k.top, k.x1 - k.x0, k.bot - k.top])
	for k in l.drafts: o.append('<rect x="%f" y="%f" width="%f" height="%f" fill="#fff"/>' % [k.x0, k.y0, k.x1 - k.x0, k.y1 - k.y0])
	for k in l.waters: o.append('<rect x="%f" y="%f" width="%f" height="%f" fill="#58f"/>' % [k.x0, k.y, k.x1 - k.x0, k.y1 - k.y])
	for s in l.slabs:
		var d := "M"
		for i in s.top.size(): d += "%d %d L" % [s.x0 + i * 8, s.top[i]]
		for i in range(s.bot.size() - 1, -1, -1): d += "%d %d%s" % [s.x0 + i * 8, s.bot[i], " L" if i else "Z"]
		o.append('<path d="%s" fill="%s"/>' % [d, "#964" if s.ow else "#4a5"])
	for s in l.streams:
		var d := "M"
		for q: Vector2 in s.pts: d += "%d %d L" % [q.x, q.y]
		o.append('<path d="%s" fill="none" stroke="#0cf" stroke-width="16"/>' % d.trim_suffix("L"))
	for q in l.pollen: o.append('<circle cx="%d" cy="%d" r="7" fill="#fb0"/>' % [q.x, q.y])
	var col := {Ent.BELL: "#f0f", Ent.GOAL: "#000", Ent.CHECK: "#00f", Ent.SPRING: "#0f0", Ent.THORN: "#f00", Ent.HINT: "#999"}
	for e in l.ents: o.append('<rect x="%d" y="%d" width="26" height="40" fill="%s"/>' % [e.x - 13, e.y - 40, col.get(e.k, "#c33")])
	if a.size() > 1:
		var tr: Array = JSON.parse_string(FileAccess.get_file_as_string(a[1]))
		var w := World.new(l, bool(tr[0]), bool(tr[1])); w.quiet = true
		var d := "M"
		for m in tr[2]:
			for i in int(m[1]):
				w.step(int(m[0]))
				if w.tick % 10 == 0: d += "%d %d L" % [w.p.x, w.p.y - 20]
		o.append('<path d="%s" fill="none" stroke="#d00" stroke-width="7"/>' % d.trim_suffix("L"))
	o.append("</svg>")
	var im := Image.new(); im.load_svg_from_string("".join(o), minf(0.25, 2400.0 / r.size.x))
	DirAccess.make_dir_recursive_absolute("res://build/maps")
	im.save_png("res://build/maps/%s.png" % a[0]); print(im.get_size()); quit()
