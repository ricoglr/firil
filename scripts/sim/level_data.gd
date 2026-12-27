class_name LevelData extends RefCounted
## Bir bölümün değişmeyen verisi (geometri, rotalar, nesneler).
const BUCKET := 256.0
var id := ""
var title := ""
var sub := ""
var theme := "sabah"
var par := 90.0
var start := Vector2.ZERO
var bounds := Rect2()
var kill_y := 1200.0
var slabs: Array[Slab] = []
var backs: Array = []          ## mağara/oyuk arka duvarları {x0,x1,top,bot,mat}
var waters: Array = []         ## {x0,x1,y,y1,flow}
var drafts: Array = []         ## yükselen rüzgâr {x0,x1,y0,y1,pow}
var streams: Array = []        ## Rüzgâr Yolları {pts,cum,len,min}
var falls: Array = []          ## dekoratif şelaleler {x,y0,y1,w}
var pollen := PackedVector2Array()
var ents: Array[Ent] = []
var rooms: Array[Rect2] = []   ## kameranın içinde kaldığı gizli odalar
var boss := {}
var bucket := {}
var pbucket := {}
var _none: Array = []

func finalize() -> void:
	for i in slabs.size():
		var s := slabs[i]
		for b in range(floori((s.x0 - 40.0) / BUCKET), floori((s.x1 + 40.0) / BUCKET) + 1):
			if not bucket.has(b): bucket[b] = []
			bucket[b].append(s)
	for i in pollen.size():
		var b := floori(pollen[i].x / BUCKET)
		if not pbucket.has(b): pbucket[b] = PackedInt32Array()
		pbucket[b].append(i)
	for i in ents.size(): ents[i].id = i

func near(x: float) -> Array:
	return bucket.get(floori(x / BUCKET), _none)

## x'teki en üst yüzey (verilen y'nin altında kalan ilk zemin)
func floor_at(x: float, y: float) -> float:
	var best := 1e9
	for s: Slab in near(x):
		if x < s.x0 or x > s.x1: continue
		var t := s.top_at(x)
		if t >= y - 2.0 and t < best: best = t
	return best

static func make_stream(pts: PackedVector2Array, min_speed: float) -> Dictionary:
	var c := Curve2D.new()
	for i in pts.size():
		var a := pts[maxi(i - 1, 0)]
		var b := pts[mini(i + 1, pts.size() - 1)]
		var m := (b - a) / 6.0
		c.add_point(pts[i], -m, m)
	c.bake_interval = 10.0
	var bp := c.get_baked_points()
	var cum := PackedFloat32Array([0.0])
	for i in range(1, bp.size()): cum.append(cum[i - 1] + bp[i].distance_to(bp[i - 1]))
	return {"pts": bp, "cum": cum, "len": cum[-1], "min": min_speed}

static func _seg(s: Dictionary, d: float) -> int:
	var cum: PackedFloat32Array = s.cum
	return clampi(cum.bsearch(d) - 1, 0, cum.size() - 2)

static func stream_at(s: Dictionary, d: float) -> Vector2:
	var i := _seg(s, d)
	var u: float = (d - s.cum[i]) / maxf(s.cum[i + 1] - s.cum[i], 0.001)
	var a: Vector2 = s.pts[i]
	return a.lerp(s.pts[i + 1], clampf(u, 0.0, 1.0))

static func stream_dir(s: Dictionary, d: float) -> Vector2:
	var i := _seg(s, d)
	var j := mini(i + 2, s.pts.size() - 1)
	var v: Vector2 = s.pts[j] - s.pts[maxi(i - 1, 0)]
	return v.normalized()
