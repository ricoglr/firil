extends SceneTree
## Varlıkları tek görselde önizler
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var sheet := Image.create(1800, 1300, false, Image.FORMAT_RGBA8); sheet.fill(Color(0.75, 0.85, 0.85))
	var x := 8; var y := 8; var rh := 0
	var files := Array(DirAccess.get_files_at("res://assets/art")).filter(func(f: String) -> bool: return f.ends_with(".svg") and RegEx.create_from_string(a[0]).search(f) != null)
	for f in files:
		var im := Image.new(); im.load_svg_from_string(FileAccess.get_file_as_string("res://assets/art/" + f), float(a[1])); im.convert(Image.FORMAT_RGBA8)
		if x + im.get_width() > 1800: x = 8; y += rh + 8; rh = 0
		sheet.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, y)); x += im.get_width() + 8; rh = maxi(rh, im.get_height())
	sheet.save_png("res://build/sheet_%s.png" % a[2]); quit()
