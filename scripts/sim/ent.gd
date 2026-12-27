class_name Ent extends RefCounted
## Bölümdeki etkileşimli her nesne. `d` sabit özellikler, diğer alanlar değişken durum.
enum { WALKER, FLYER, SNAIL, SPITTER, SPRING, CHECK, GOAL, SHRINE, BELL, HEART, GATE, SWITCH, CHIME, DOOR, BREAK, PLAT, LEAF, HINT, THORN, BOSS }

var k := 0
var id := 0
var d: Dictionary
var x := 0.0
var y := 0.0
var vx := 0.0
var vy := 0.0
var st := 0
var t := 0.0
var dir := 1
var hp := 1
var box: Slab = null

func pack(a: PackedFloat32Array) -> void:
	a.append_array([x, y, vx, vy, st, t, dir, hp])

func unpack(a: PackedFloat32Array, i: int) -> void:
	x = a[i]; y = a[i + 1]; vx = a[i + 2]; vy = a[i + 3]
	st = int(a[i + 4]); t = a[i + 5]; dir = int(a[i + 6]); hp = int(a[i + 7])
