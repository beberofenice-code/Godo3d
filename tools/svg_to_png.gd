extends SceneTree
## Turns SVG files into PNG files the way the game itself reads them: in.svg out.png width, again and again.


func _initialize() -> void:
	var asked := OS.get_cmdline_user_args()
	for i in range(0, asked.size(), 3):
		var text := FileAccess.get_file_as_string(asked[i])
		var wide := int(asked[i + 2])
		var image := Image.new()
		image.load_svg_from_string(text)
		# Four times as large first, for clean edges.
		image.load_svg_from_string(text, 4.0 * wide / image.get_width())
		var high := roundi(float(wide) * image.get_height() / image.get_width())
		image.resize(wide, high, Image.INTERPOLATE_LANCZOS)
		if image.detect_alpha() == Image.ALPHA_NONE:
			image.convert(Image.FORMAT_RGB8)
		print(asked[i + 1], " ", image.get_size(), " ", error_string(image.save_png(asked[i + 1])))
	quit()
