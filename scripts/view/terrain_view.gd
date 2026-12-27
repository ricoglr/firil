class_name TerrainView extends Node2D
## Bölüm geometrisini bir kez ağlara (mesh) çevirir; oyun sırasında yeniden çizim maliyeti yoktur.
var sway: Array[ShaderMaterial] = []
var low := false
var _back := Node2D.new()
var _mid := Node2D.new()
var _front := Node2D.new()
var streams: Array[ShaderMaterial] = []
var stream_nodes: Array[MeshInstance2D] = []

func build(l: LevelData, quality_low: bool) -> void:
	low = quality_low
	for n in [_back, _mid, _front]: add_child(n)
	_mid.z_index = 1; _front.z_index = 12
	for b in l.backs: _backwall(b, l.theme)
	for f in l.falls: _fall(f)
	for s in l.slabs: _slab(s, l)
	_decor(l)
	for w in l.waters: _water(w, l.theme)
	for s in l.streams: _stream(s, l.theme)

func _mesh(v: PackedVector2Array, uv: PackedVector2Array, c: PackedColorArray, ix: PackedInt32Array, tex: Texture2D, par: Node, rep := true) -> MeshInstance2D:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var i := MeshInstance2D.new(); i.mesh = m; i.texture = tex
	if rep: i.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	par.add_child(i); return i

func _backwall(b: Dictionary, th: String) -> void:
	var n := maxi(int((b.x1 - b.x0) / 24.0), 1)
	var v := PackedVector2Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	for i in n + 1:
		var x := lerpf(b.x0, b.x1, float(i) / n)
		var e := minf(1.0, minf(i, n - i) / 4.0)
		for k in 3:
			var y := lerpf(b.top, b.bot, k / 2.0)
			v.append(Vector2(x, y)); uv.append(Vector2(x, y) / 460.0)
			var q := 0.40 if k == 1 else 0.24
			c.append(Color(q, q, q * 1.12).lerp(Color(0.2, 0.2, 0.25), 1.0 - e))
		if i < n:
			for k in 2:
				var o := i * 3 + k
				ix.append_array([o, o + 3, o + 1, o + 1, o + 3, o + 4])
	_mesh(v, uv, c, ix, Art.tex(th + ("_soil" if b.mat == 2 else "_rock")), _back)

func _slab(s: Slab, l: LevelData) -> void:
	if s.ow: _ledge(s, l.theme); return
	var n := s.top.size() - 1
	var chunk := 128
	var rock := s.mat == 1 or s.mat == 2
	var i0 := 0
	while i0 < n:
		var i1 := mini(i0 + chunk, n)
		var v := PackedVector2Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
		var depth := [0.0, 34.0, 110.0, 280.0, 620.0, 99999.0]
		var shade := [1.12, 1.0, 0.8, 0.5, 0.3, 0.24]
		var st := 2 if i1 - i0 > 8 else 1
		var cols := 0
		var i := i0
		while true:
			var x := s.x0 + i * 8.0
			var t := s.top[i]; var b := s.bot[i]
			for k in 6:
				var y := minf(t + depth[k], b)
				v.append(Vector2(x, y)); uv.append(Vector2(x, y) / 420.0)
				var q := _shade(y - t, depth, shade)
				if s.x1 - s.x0 < 200.0 and not rock: q = maxf(q, 0.74)      # sınır yamaçları karanlık kalmasın
				q *= lerpf(0.72, 1.0, clampf((b - y) / 40.0, 0.0, 1.0)) if b - t < 900.0 else 1.0
				c.append(Color(q, q * 0.99, q * lerpf(1.0, 1.22, clampf((y - t) / 500.0, 0.0, 1.0))))
			cols += 1
			if i >= i1: break
			i = mini(i + st, i1)
		for a in cols - 1:
			for k in 5:
				var o := a * 6 + k
				ix.append_array([o, o + 6, o + 1, o + 1, o + 6, o + 7])
		_mesh(v, uv, c, ix, Art.tex(l.theme + ("_rock" if rock else "_soil")), _mid)
		i0 = i1
	# Kenar mürekkebi: alt yüzey ve komşusu olmayan yanlar
	var edge := Art.tex(l.theme + "_edge")
	if s.bot[n / 2] - s.top[n / 2] < 900.0:
		var p := PackedVector2Array()
		for i in range(n, -1, -1): p.append(Vector2(s.x0 + i * 8.0, s.bot[i]))
		_strip(p, edge, -2.0, 15.0, 128.0, _mid)
	for side in 2:
		var x := s.x0 if side == 0 else s.x1
		var t := s.top[0] if side == 0 else s.top[n]
		var b := minf(s.bot[0] if side == 0 else s.bot[n], t + 1900.0)
		var q := x - 4.0 if side == 0 else x + 4.0
		var cover: Array = []
		for o: Slab in l.near(q):
			if o != s and not o.ow and q > o.x0 and q < o.x1: cover.append(Vector2(o.top_at(q) - 2.0, o.bot_at(q)))
		cover.sort_custom(func(a: Vector2, bb: Vector2) -> bool: return a.x < bb.x)
		var y := t
		cover.append(Vector2(b, b))
		for cv: Vector2 in cover:
			var e := minf(cv.x, b)
			if e - y > 6.0:
				var pp := PackedVector2Array(); var m := maxi(int((e - y) / 24.0), 1)
				for k in m + 1: pp.append(Vector2(x, lerpf(y, e, float(k) / m)))
				if side == 0: pp.reverse()
				_strip(pp, edge, -1.0, 13.0, 128.0, _mid, true)
			y = maxf(y, cv.y)
			if y >= b: break
	# Çim yüzeyi (tavanla kaplı değilse)
	if s.mat != 1 or _open_above(s, l):
		var p := PackedVector2Array()
		for i in n + 1: p.append(Vector2(s.x0 + i * 8.0, s.top[i]))
		p[0].x -= 4.0; p[n].x += 4.0
		_strip(p, Art.tex(l.theme + "_turf"), -20.0, 44.0, 256.0, _mid)
	else:
		var p := PackedVector2Array()
		for i in n + 1: p.append(Vector2(s.x0 + i * 8.0, s.top[i]))
		_strip(p, edge, -1.0, 9.0, 128.0, _mid, true)

func _open_above(s: Slab, _l: LevelData) -> bool:
	return s.mat != 1 and s.x1 > s.x0
func _shade(d: float, ds: Array, sh: Array) -> float:
	for k in range(1, 6):
		if d <= ds[k]: return lerpf(sh[k - 1], sh[k], (d - ds[k - 1]) / (ds[k] - ds[k - 1]))
	return sh[5]

func _strip(p: PackedVector2Array, tex: Texture2D, off0: float, off1: float, period: float, par: Node, normal := false) -> void:
	var v := PackedVector2Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	var u := 0.0
	for i in p.size():
		if i > 0: u += p[i].distance_to(p[i - 1]) / period
		var d := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		var nrm := Vector2(-d.y, d.x)
		if not normal and d.x > 0.0: nrm = nrm.lerp(Vector2.DOWN, 0.45).normalized()
		v.append(p[i] + nrm * off0); v.append(p[i] + nrm * off1)
		uv.append(Vector2(u, 0.0)); uv.append(Vector2(u, 1.0)); c.append(Color.WHITE); c.append(Color.WHITE)
		if i > 0:
			var o := i * 2
			ix.append_array([o - 2, o, o - 1, o - 1, o, o + 1])
	# 900 birimlik parçalara böl: görünmeyenler çizilmesin
	var per := 110 * 6
	var k := 0
	while k < ix.size():
		var part := ix.slice(k, mini(k + per, ix.size()))
		var lo := part[0]; var hi := part[0]
		for q in part: lo = mini(lo, q); hi = maxi(hi, q)
		var r := PackedInt32Array()
		for q in part: r.append(q - lo)
		_mesh(v.slice(lo, hi + 1), uv.slice(lo, hi + 1), c.slice(lo, hi + 1), r, tex, par)
		k += per

func _ledge(s: Slab, _th: String) -> void:
	var sp := Sprite2D.new(); sp.texture = Art.tex("plat"); sp.centered = false
	var w := s.x1 - s.x0
	sp.scale = Vector2(w / 336.0 * 1.06, 1.0 / 3.0 * 0.8); sp.position = Vector2(s.x0 - w * 0.03, s.top[0] - 6.0)
	_mid.add_child(sp)

func _fall(f: Dictionary) -> void:
	var r := ColorRect.new(); r.position = Vector2(f.x - f.w * 0.5, f.y0); r.size = Vector2(f.w, f.y1 - f.y0)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/fall.gdshader"); m.set_shader_parameter("size", r.size); r.material = m
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.z_index = 6; add_child(r)

func _water(w: Dictionary, th: String) -> void:
	var r := ColorRect.new(); r.position = Vector2(w.x0, w.y - 6.0); r.size = Vector2(w.x1 - w.x0, w.y1 - w.y + 8.0)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/water.gdshader"); m.set_shader_parameter("size", r.size); m.set_shader_parameter("flow", w.flow)
	if th == "gece": m.set_shader_parameter("top_col", Color(0.35, 0.5, 0.95, 0.7)); m.set_shader_parameter("deep_col", Color(0.06, 0.05, 0.3, 0.85))
	r.material = m; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.z_index = 11; add_child(r)

func _stream(s: Dictionary, th: String) -> void:
	var v := PackedVector2Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	var pts: PackedVector2Array = s.pts
	var col: Color = Color("bff6ff") if th != "gunbatimi" else Color("ffe9b0")
	for i in pts.size():
		var d := LevelData.stream_dir(s, s.cum[i]); var n := Vector2(-d.y, d.x)
		var u: float = s.cum[i] / 90.0
		var e := clampf(minf(s.cum[i], s.len - s.cum[i]) / 70.0, 0.15, 1.0)
		v.append(pts[i] + n * 30.0 * e); v.append(pts[i] - n * 30.0 * e)
		uv.append(Vector2(u, 0)); uv.append(Vector2(u, 1)); c.append(Color(col, e)); c.append(Color(col, e))
		if i > 0:
			var o := i * 2; ix.append_array([o - 2, o, o - 1, o - 1, o, o + 1])
	var m := _mesh(v, uv, c, ix, Art.tex("glow"), self, false)
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/stream.gdshader"); m.material = sm; m.z_index = 9
	streams.append(sm); stream_nodes.append(m)

func _decor(l: LevelData) -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash(l.id)
	var bag := {}
	var th := l.theme
	for s in l.slabs:
		if s.ow or s.mat == 1 or s.mat == 2: continue
		var covered := func(x: float, y: float) -> bool:
			for o: Slab in l.near(x):
				if o != s and x > o.x0 and x < o.x1 and o.bot_at(x) < y + 4.0 and o.bot_at(x) > y - 260.0: return true
			for w in l.waters: if x > w.x0 and x < w.x1 and y > w.y: return true
			return false
		var x := s.x0 + 14.0
		var last_tree := -999.0
		while x < s.x1 - 14.0:
			var y := s.top_at(x); var sl := s.slope_at(x)
			var dark: bool = covered.call(x, y)
			var k := r.randf()
			if not dark and x - last_tree > 190.0 and k < 0.20 and absf(sl) < 0.5 and s.x1 - s.x0 > 260.0 and x > s.x0 + 60.0 and x < s.x1 - 60.0:
				_put(bag, "%s_tree%d" % [th, r.randi() % 3], x, y + 9.0, r.randf_range(0.8, 1.28), 0, r); last_tree = x
			elif k < 0.32: _put(bag, "%s_bush%d" % [th, r.randi() % 2], x, y + 8.0, r.randf_range(0.6, 1.0), 0, r)
			elif k < 0.40: _put(bag, "%s_rock%d" % [th, r.randi() % 2], x, y + 7.0, r.randf_range(0.45, 0.85), 0, r)
			elif k < 0.62 and not dark: _put(bag, "%s_flower%d" % [th, r.randi() % 3], x, y + 4.0, r.randf_range(0.55, 0.85), 1, r)
			if r.randf() < (0.5 if low else 0.85): _put(bag, "%s_grass%d" % [th, r.randi() % 3], x + r.randf_range(-8, 8), y + 5.0 + absf(sl) * 4.0, r.randf_range(0.5, 0.85), 1 if r.randf() < 0.62 else 2, r)
			x += r.randf_range(18.0, 40.0)
	for key: Array in bag:
		var list: Array = bag[key]
		var tex := Art.tex(key[0])
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_2D; mm.use_custom_data = true
		var tree := (key[0] as String).contains("tree")
		var sc := 0.5 if tree or (key[0] as String).contains("bush") or (key[0] as String).contains("rock") else 1.0 / 3.0
		var sz := tex.get_size() * sc
		mm.mesh = _card(sz); mm.instance_count = list.size()
		for i in list.size():
			var q: Array = list[i]
			mm.set_instance_transform_2d(i, Transform2D(0.0, Vector2(q[2] * q[3], q[2]), 0.0, Vector2(q[0], q[1])))
			mm.set_instance_custom_data(i, Color(q[0], q[1], 0, 0))
		var mi := MultiMeshInstance2D.new(); mi.multimesh = mm; mi.texture = tex
		if not (key[0] as String).contains("rock"):
			var m := ShaderMaterial.new(); m.shader = load("res://shaders/sway.gdshader"); m.set_shader_parameter("amp", 5.0 if tree else 3.2); mi.material = m
			if key[1] > 0: sway.append(m)
		[_back, _mid, _front][key[1]].add_child(mi)
		if key[1] == 1: _mid.move_child(mi, 0)

func _put(bag: Dictionary, n: String, x: float, y: float, sc: float, layer: int, r: RandomNumberGenerator) -> void:
	var key := [n, layer, floori(x / 1200.0)]
	if not bag.has(key): bag[key] = []
	bag[key].append([x, y, sc, 1.0 if r.randf() < 0.5 else -1.0])

func _card(sz: Vector2) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector2Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array()
	for k in 5:
		var t := k / 4.0
		v.append(Vector2(-sz.x * 0.5, -sz.y * (1.0 - t))); v.append(Vector2(sz.x * 0.5, -sz.y * (1.0 - t)))
		uv.append(Vector2(0, t)); uv.append(Vector2(1, t))
		if k: 
			var o := k * 2; ix.append_array([o - 2, o - 1, o, o, o - 1, o + 1])
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

func update(p: Hero, x: float, y: float) -> void:
	for m in sway:
		m.set_shader_parameter("hero", Vector2(x, y)); m.set_shader_parameter("gust", clampf((p.gs if p.ground else p.vx) / 12.0, -60.0, 60.0))
	for i in streams.size():
		var near := absf(stream_nodes[i].mesh.get_aabb().position.x - x) < 900.0
		var pw := 1.0 if p.stream == i else (0.25 + 0.75 * clampf(p.speed() / 430.0, 0.0, 1.0) if near else 0.3)
		streams[i].set_shader_parameter("power", pw)
