class_name Art
## Doku erişimi. assets/art/<ad>.png varsa SVG yerine o kullanılır (elle çizimle değiştirme noktası).
static var _c := {}
static func tex(n: String) -> Texture2D:
	if not _c.has(n):
		var png := "res://assets/art/%s.png" % n
		_c[n] = load(png if ResourceLoader.exists(png) else "res://assets/art/%s.svg" % n)
	return _c[n]
static func forget(prefix: String) -> void:
	for k: String in _c.keys(): if k.begins_with(prefix): _c.erase(k)

const SKY := {
	"sabah": [Color("3fa9c9"), Color("a5dcd4"), Color("fdeebd"), Vector2(0.72, 0.30), Color("fff3c0")],
	"selale": [Color("1f86b8"), Color("86d3dd"), Color("e6faf0"), Vector2(0.30, 0.20), Color("ffffff")],
	"gunbatimi": [Color("4b2f74"), Color("d9606a"), Color("ffcf8a"), Vector2(0.62, 0.52), Color("ffe6a0")],
	"gece": [Color("090d33"), Color("2b2f7c"), Color("8a73cc"), Vector2(0.76, 0.24), Color("dfe6ff")],
}
const TINT := {"sabah": Color("c9e65a"), "selale": Color("a8ecb0"), "gunbatimi": Color("ffce66"), "gece": Color("86efcf")}
