extends Node
## İlerleme ve ayarlar. Yazım güvenlidir: önce geçici dosya, sonra yer değiştirme; bozulursa yedekten açılır.
const PATH := "user://firil.json"
const BAK := "user://firil.bak.json"
const SKINS := [
	{"id": "kor", "name": "Kor", "cost": 0, "hue": 0.0, "sat": 1.0, "val": 1.0},
	{"id": "filiz", "name": "Filiz", "cost": 250, "hue": -1.45, "sat": 0.9, "val": 1.02},
	{"id": "gol", "name": "Göl", "cost": 400, "hue": 2.75, "sat": 0.95, "val": 1.08},
	{"id": "leylak", "name": "Leylak", "cost": 600, "hue": 1.55, "sat": 0.8, "val": 1.1},
	{"id": "ay", "name": "Ay tozu", "cost": 900, "hue": 0.4, "sat": 0.16, "val": 1.28},
]
const DEFAULTS := {
	"v": 1, "levels": {}, "dash": false, "glide": false, "wallet": 0, "skins": ["kor"], "skin": "kor", "run": {},
	"opts": {"music": 0.75, "sfx": 0.85, "quality": 0, "shake": true, "assist": false, "haptics": true, "lefty": false,
		"tscale": 1.0, "talpha": 0.6, "tpos": {}, "keys": {}, "touch": 0},
}
var locked := false        ## araçlar/testler gerçek kayda yazmasın
var data: Dictionary = DEFAULTS.duplicate(true)

func _ready() -> void: load_all()

func load_all(path := PATH, bak := BAK) -> void:
	data = DEFAULTS.duplicate(true)
	for p in [path, bak]:
		if not FileAccess.file_exists(p): continue
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(p)) == OK and j.data is Dictionary and j.data.get("v", 0) == 1:
			_merge(data, j.data)
			return

func _merge(a: Dictionary, b: Dictionary) -> void:
	for k in b:
		if a.has(k) and a[k] is Dictionary and b[k] is Dictionary: _merge(a[k], b[k])
		elif not a.has(k) or typeof(a[k]) == typeof(b[k]) or (a[k] is int and b[k] is float) or (a[k] is float and b[k] is int): a[k] = b[k]

func flush(path := PATH, bak := BAK) -> bool:
	if locked and path == PATH: return false
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(data)); f.close()
	var d := DirAccess.open("user://")
	if FileAccess.file_exists(path): d.rename(path, bak)
	return d.rename(tmp, path) == OK

func opt(k: String) -> Variant: return data.opts[k]
func set_opt(k: String, v: Variant) -> void: data.opts[k] = v; flush()
func level(id: String) -> Dictionary: return data.levels.get(id, {"done": false, "bells": 0, "time": 0.0, "leaves": 0, "pollen": 0})
func bell_count() -> int:
	var n := 0
	for id in data.levels: 
		for i in 3: if int(data.levels[id].bells) >> i & 1: n += 1
	return n
func unlocked(id: String) -> bool:
	if id == "1-B": return bell_count() >= Levels.BONUS_BELLS
	var i := Levels.ORDER.find(id)
	return i <= 0 or level(Levels.ORDER[i - 1]).done
func skin() -> Dictionary:
	for s in SKINS: if s.id == data.skin: return s
	return SKINS[0]

## Bölüm sonu: yaprak 1 bitirmek, yaprak 2 üç çan (kâşif), yaprak 3 süre (yel)
func complete(w: World) -> Dictionary:
	var id := w.level.id
	var o := level(id).duplicate()
	var bells := int(o.bells) | w.bells
	var leaves := int(o.leaves) | 1
	if bells == 7: leaves |= 2
	if w.time <= w.level.par: leaves |= 4
	var best := w.time if not o.done or w.time < float(o.time) else float(o.time)
	var r := {"new_best": not o.done or w.time < float(o.time), "old_leaves": int(o.leaves), "leaves": leaves, "bells": bells}
	data.levels[id] = {"done": true, "bells": bells, "time": best, "leaves": leaves, "pollen": maxi(int(o.pollen), w.pollen_n)}
	data.wallet = int(data.wallet) + w.pollen_n + int(w.win_speed / 40.0)
	data.dash = data.dash or w.has_dash; data.glide = data.glide or w.has_glide
	data.run = {}
	flush()
	return r
