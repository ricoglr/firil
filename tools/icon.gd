extends SceneTree
func _init() -> void:
	var im := Image.new(); im.load_svg_from_string(FileAccess.get_file_as_string("res://assets/icon.svg")); im.convert(Image.FORMAT_RGB8); im.save_png("res://assets/icon.png"); quit()
