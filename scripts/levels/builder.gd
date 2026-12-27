class_name Builder extends RefCounted
var L := LevelData.new()
var base := 900.0

func _init(id: String, title: String, sub: String, theme: String, par: float) -> void:
	L.id = id; L.title = title; L.sub = sub; L.theme = theme; L.par = par

func pen(x: float, y: float) -> Pen: return Pen.new(self, x, y)
func _flat_bot(p: PackedFloat32Array, t: float) -> float:
	var m := -1e9
	for v in p: m = maxf(m, v)
	return m + t

func ent(k: int, x: float, y: float, d := {}) -> Ent:
	var e := Ent.new(); e.k = k; e.x = x; e.y = y; e.d = d
	d["ox"] = x; d["oy"] = y
	L.ents.append(e); return e

func box(x0: float, x1: float, t: float, bt: float, m := 1) -> void:
	var s := Slab.new(); s.x0 = x0; s.x1 = x0 + maxf(16.0, roundf((x1 - x0) / 8.0) * 8.0); s.mat = m
	var n := int((s.x1 - s.x0) / 8.0)
	for i in n + 1:
		s.top.append(t); s.bot.append(bt)
	L.slabs.append(s)

func ledge(x: float, y: float, w: float) -> void:
	var s := Slab.new(); s.x0 = x - w * 0.5; s.x1 = s.x0 + roundf(w / 8.0) * 8.0; s.mat = 2; s.ow = true
	for i in int((s.x1 - s.x0) / 8.0) + 1:
		s.top.append(y); s.bot.append(y + 16.0)
	L.slabs.append(s)

func island(x: float, y: float, w: float, h := 110.0) -> Pen:
	var p := pen(x, y); p.thick = h; p.island = true; p.mat = 3
	p.flat(w); p.end(); return p

func back(x0: float, x1: float, t: float, b: float, m := 1) -> void: L.backs.append({"x0": x0, "x1": x1, "top": t, "bot": b, "mat": m})
func walker(x: float, gy: float, r := 110.0) -> void: ent(Ent.WALKER, x, gy, {"x0": x - r, "x1": x + r, "gy": gy})
func snail(x: float, gy: float, r := 80.0) -> void: ent(Ent.SNAIL, x, gy, {"x0": x - r, "x1": x + r, "gy": gy})
func flyer(x: float, y: float, ax := 60.0, ay := 0.0, per := 3.6) -> void: ent(Ent.FLYER, x, y, {"ax": ax, "ay": ay, "per": per})
func spitter(x: float, y: float) -> void: ent(Ent.SPITTER, x, y)
func spring(x: float, y: float, dy := -900.0, dx := 0.0) -> void: ent(Ent.SPRING, x, y, {"dx": dx, "dy": dy})
func check(x: float, y: float) -> void: ent(Ent.CHECK, x, y)
func goal(x: float, y: float) -> void: ent(Ent.GOAL, x, y)
func bell(x: float, y: float, n: int) -> void: ent(Ent.BELL, x, y, {"n": n})
func heart(x: float, y: float) -> void: ent(Ent.HEART, x, y)
func shrine(x: float, y: float, ab: String) -> void: ent(Ent.SHRINE, x, y, {"ab": ab})
func hint(x: float, y: float, id: String) -> void: ent(Ent.HINT, x, y, {"h": id})
func thorn(x: float, y: float, w: float) -> void: ent(Ent.THORN, x, y, {"w": w})
func brk(x: float, y: float, w := 40.0, h := 110.0) -> void: ent(Ent.BREAK, x, y, {"w": w, "h": h})
func gate(x: float, y: float, gid: String, w := 28.0, h := 150.0) -> Ent: return ent(Ent.GATE, x, y, {"gid": gid, "w": w, "h": h})
func switch_(x: float, y: float, gid: String, dur: float) -> void: ent(Ent.SWITCH, x, y, {"gid": gid, "dur": dur})
func chime(x: float, y: float, gid: String, n: int, of: int) -> void: ent(Ent.CHIME, x, y, {"gid": gid, "n": n, "of": of})
func door(x: float, y: float, pair: String) -> void: ent(Ent.DOOR, x, y, {"pair": pair})
func plat(x: float, y: float, ax: float, ay: float, per := 5.0, ph := 0.0, w := 104.0) -> void: ent(Ent.PLAT, x, y, {"ax": ax, "ay": ay, "per": per, "ph": ph, "w": w})
func leaf(x: float, y: float, w := 88.0) -> void: ent(Ent.LEAF, x, y, {"w": w})
func water(x0: float, x1: float, y: float, y1: float, flow := 0.0) -> void: L.waters.append({"x0": x0, "x1": x1, "y": y, "y1": y1, "flow": flow})
func draft(x0: float, x1: float, y0: float, y1: float, p := 330.0) -> void: L.drafts.append({"x0": x0, "x1": x1, "y0": y0, "y1": y1, "pow": p})
func fall(x: float, y0: float, y1: float, w: float) -> void: L.falls.append({"x": x, "y0": y0, "y1": y1, "w": w})
func stream(ox: float, oy: float, pts: Array, mn := 420.0, coins := 0) -> void:
	var a := PackedVector2Array()
	for q: Vector2 in pts: a.append(q + Vector2(ox, oy))
	var s := LevelData.make_stream(a, mn)
	L.streams.append(s)
	for i in coins: L.pollen.append(LevelData.stream_at(s, s.len * (i + 1.0) / (coins + 1.0)))

func row(x: float, y: float, n: int, dx := 34.0) -> void:
	for i in n: L.pollen.append(Vector2(x + i * dx, y))
func arc(x: float, y: float, w: float, h: float, n: int) -> void:
	for i in n:
		var u := (i + 0.5) / n
		L.pollen.append(Vector2(x + w * u, y - 4.0 * h * u * (1.0 - u)))
func ring(x: float, y: float, r: float, n: int) -> void:
	for i in n: L.pollen.append(Vector2(x, y) + Vector2.from_angle(TAU * i / n) * r)

## Gizli bonus odası: kapıyla girilir, gökyüzünde kapalı bir oyuk
func bonus_room(ox: float, oy: float, pair: String) -> void:
	box(ox - 60, ox, oy - 520, oy + 200); box(ox + 900, ox + 960, oy - 520, oy + 200)
	box(ox - 60, ox + 960, oy - 580, oy - 520)
	var g := pen(ox, oy); g.thick = 200; g.mat = 1
	g.flat(200).ease(220, 70).coins(5).ease(220, -70).coins(5).flat(260).end()
	back(ox - 10, ox + 910, oy - 530, oy + 90)
	door(ox + 70, oy, pair)
	spring(ox + 800, oy, -930)
	ledge(ox + 640, oy - 230, 120); ledge(ox + 420, oy - 310, 120); ledge(ox + 200, oy - 230, 120)
	ring(ox + 420, oy - 170, 70, 10); row(ox + 590, oy - 260, 4); row(ox + 370, oy - 340, 4); row(ox + 150, oy - 260, 4)
	heart(ox + 420, oy - 400)
	L.rooms.append(Rect2(ox - 40, oy - 560, 980, 740))

func done() -> LevelData:
	var r := Rect2(L.slabs[0].x0, L.start.y, 1, 1)
	for s in L.slabs:
		var skip := false
		for q in L.rooms: if q.grow(80).intersects(Rect2(s.x0, s.top[0], s.x1 - s.x0, 10)): skip = true
		if skip: continue
		r = r.expand(Vector2(s.x0, s.top[0])); r = r.expand(Vector2(s.x1, s.top[-1]))
	L.bounds = r.grow_individual(0, 700, 0, 260)
	L.finalize()
	return L
