extends SceneTree
## Cuts the four X-ray films and the cracks of the window out of sheet 06, so the game shows what the sheet shows:
##   godot --headless --path . -s tools/build_films.gd

const SHEET := "res://docs/sketches/06_radiology_mri_suite.svg"
const OUT := "res://assets/textures/%s.png"
## Pixels on the sheet for 1 m of that wall.
const METER := 400.0 / 4.4
const GLASS := "#a9dbe8"


func _initialize() -> void:
	var lines := FileAccess.get_file_as_string(SHEET).split("\n")
	var defs := "<defs><clipPath id=\"fm\"><rect width=\"68\" height=\"116\"/></clipPath></defs>"
	# Films: from the white of the lightbox to the rod of the aprons.
	var first := -1
	var cracks := ""
	for i in lines.size():
		if first < 0 and "fill=\"#eaf8ff\"" in lines[i]:
			first = i
		if "stroke=\"#e9f7ff\"" in lines[i]:
			cracks += lines[i]
	var last := first
	while not "stroke=\"#c5d0d8\"" in lines[last]:
		last += 1
	var films := "\n".join(lines.slice(first, last))
	# The first </g> closes the flicker of the drawing, which is not needed here.
	films = films.erase(films.find("</g>"), 4)
	_save("xray_films", defs + films, _box(films), 2048.0)
	var window := Rect2(943.0 - METER, 316.0 - 0.9 * METER, 3.5 * METER, 1.6 * METER)
	var tint := "<rect x=\"%f\" y=\"%f\" width=\"%f\" height=\"%f\" fill=\"%s\" fill-opacity=\".1\"/>" % [window.position.x, window.position.y, window.size.x, window.size.y, GLASS]
	_save("cracked_glass", tint + cracks, window, 1536.0)
	quit()


func _box(svg: String) -> Rect2:
	var found := RegEx.create_from_string("<rect x=\"([\\d.]+)\" y=\"([\\d.]+)\" width=\"([\\d.]+)\" height=\"([\\d.]+)\"").search(svg)
	return Rect2(float(found.get_string(1)), float(found.get_string(2)), float(found.get_string(3)), float(found.get_string(4)))


func _save(title: String, svg: String, box: Rect2, width: float) -> void:
	var picture := Image.new()
	var whole := "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"%f %f %f %f\" width=\"%f\" height=\"%f\">%s</svg>" % [box.position.x, box.position.y, box.size.x, box.size.y, box.size.x, box.size.y, svg]
	var result := picture.load_svg_from_string(whole, width / box.size.x)
	print(title, " ", picture.get_size(), " ", error_string(result))
	picture.save_png(OUT % title)
