class_name Slab extends RefCounted
## Arazinin yapı taşı: üst ve alt yüzeyi x'in fonksiyonu olan katı parça.
## Eğimler pürüzsüz örneklenir; köşe takılması ve yüksek hızda delip geçme olmaz.
const STEP := 8.0

var x0: float
var x1: float
var top: PackedFloat32Array
var bot: PackedFloat32Array
var ow := false          ## tek yönlü platform (alttan geçilir)
var mat := 0             ## 0 toprak, 1 kaya, 2 ahşap, 3 ada
var ent: Ent = null      ## hareketli yüzeyse sahibi
var dvx := 0.0
var dvy := 0.0

func top_at(x: float) -> float:
	var f := (x - x0) / STEP
	var n := top.size() - 1
	if f <= 0.0: return top[0]
	if f >= n: return top[n]
	var k := int(f)
	return lerpf(top[k], top[k + 1], f - k)

func bot_at(x: float) -> float:
	var f := (x - x0) / STEP
	var n := bot.size() - 1
	if f <= 0.0: return bot[0]
	if f >= n: return bot[n]
	var k := int(f)
	return lerpf(bot[k], bot[k + 1], f - k)

func slope_at(x: float) -> float:
	var a := maxf(x - 6.0, x0)
	var b := minf(x + 6.0, x1)
	if b - a < 1.0: 
		if x < x0: b = x0 + 8.0; a = x0
		else: a = x1 - 8.0; b = x1
	return (top_at(b) - top_at(a)) / (b - a)

static func box(ax0: float, ax1: float, t: float, b: float, one_way := false) -> Slab:
	var s := Slab.new()
	s.x0 = ax0; s.x1 = ax1
	s.top = PackedFloat32Array([t, t]); s.bot = PackedFloat32Array([b, b])
	s.ow = one_way
	return s
