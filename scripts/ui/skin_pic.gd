class_name SkinPic extends Control
var skin := "kor"
var h := HeroView.new()
var p := Hero.new()
func _ready() -> void: p.ground = true; h.scale = Vector2.ONE * 2.1; h.position = Vector2(84, 134); add_child(h); h.reskin(skin)
func _process(d: float) -> void: h.update(p, d)
