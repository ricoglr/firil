class_name Pen extends RefCounted
## Zemin çizen kalem: soldan sağa ilerler, her işlem yüzeye bir parça ekler.
var b: Builder
var x: float
var y: float
var thick := -1.0      ## -1: tabana kadar dolu
var mat := 0
var island := false
var _pts := PackedFloat32Array()
var _sx := 0.0
var _px := 0.0         ## son işlemin başlangıcı
var _pi := 0

func _init(bb: Builder, ax: float, ay: float) -> void:
	b = bb; x = ax; y = ay; _open()

func _open() -> void:
	_sx = x; _pts = PackedFloat32Array([y])

func _op(dx: float, f: Callable) -> Pen:
	var n := maxi(roundi(dx / 8.0), 1)
	_px = x; _pi = _pts.size() - 1
	var y0 := y
	for i in range(1, n + 1): _pts.append(y0 + f.call(float(i) / n))
	x += n * 8.0; y = _pts[-1]
	return self

func flat(dx: float) -> Pen: return _op(dx, func(_u: float) -> float: return 0.0)
func line(dx: float, dy: float) -> Pen: return _op(dx, func(u: float) -> float: return dy * u)
func ease(dx: float, dy: float) -> Pen: return _op(dx, func(u: float) -> float: return dy * (0.5 - 0.5 * cos(PI * u)))
func ramp(dx: float, dy: float) -> Pen: return _op(dx, func(u: float) -> float: return dy * u * u)
func hump(dx: float, h: float) -> Pen: return _op(dx, func(u: float) -> float: return h * (0.5 - 0.5 * cos(TAU * u)))
func waves(dx: float, h: float, n: int) -> Pen: return _op(dx, func(u: float) -> float: return h * (0.5 - 0.5 * cos(TAU * n * u)))

func end() -> Pen:
	if _pts.size() < 2: return self
	var s := Slab.new()
	s.x0 = _sx; s.x1 = x; s.top = _pts; s.mat = mat
	var bt := PackedFloat32Array()
	var n := _pts.size() - 1
	for i in n + 1:
		var u := float(i) / n
		var wx := _sx + i * 8.0
		var w := sin(wx * 0.021) * 9.0 + sin(wx * 0.057 + 1.3) * 5.0
		if thick < 0.0: bt.append(b.base)
		elif island: bt.append(_pts[i] + 26.0 + (thick - 26.0) * pow(sin(PI * clampf(u, 0.0, 1.0)), 0.7) + w * sin(PI * u))
		else: bt.append(_pts[i] * 0.0 + b._flat_bot(_pts, thick) + w * minf(1.0, minf(i, n - i) / 4.0))
	s.bot = bt
	b.L.slabs.append(s)
	return self

func step(dy: float) -> Pen: end(); y += dy; _open(); return self
func gap(dx: float, dy := 0.0) -> Pen: end(); x += roundi(dx / 8.0) * 8.0; y += dy; _open(); return self
func to(ax: float, ay: float) -> Pen: end(); x = ax; y = ay; _open(); return self
func set_thick(t: float, m := 0, isl := false) -> Pen: end(); thick = t; mat = m; island = isl; _open(); return self

## Son işlemin üstüne ışık polenleri dizer
func coins(n: int, h := 26.0) -> Pen:
	for i in n:
		var k := _pi + (i + 0.5) / n * (_pts.size() - 1 - _pi)
		var a := int(k)
		b.L.pollen.append(Vector2(_px + (k - _pi) * 8.0, lerpf(_pts[a], _pts[mini(a + 1, _pts.size() - 1)], k - a) - h))
	return self
