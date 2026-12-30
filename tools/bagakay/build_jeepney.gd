extends "res://tools/bagakay/build_town.gd"
## Builds the driver's jeepney, scenes/bagakay/jeepney.scn, with its front toward -Z.
##     godot --headless --path . -s tools/bagakay/build_jeepney.gd

const JEEPNEY := "res://scenes/bagakay/jeepney.scn"


func _initialize() -> void:
	scene.name = "Jeepney"
	dice.seed = 1992
	_open_jeepney(Color(0.72, 0.32, 0.24))
	await put_up()
	for one in ["Solid", "Hides"]:
		scene.get_node(one).free()
	var made := PackedScene.new()
	made.pack(scene)
	print(JEEPNEY, " ", error_string(ResourceSaver.save(made, JEEPNEY, ResourceSaver.FLAG_COMPRESS)))
	quit()


## Like the others in the streets, but one sees in: a floor, two long benches, open at the back.
func _open_jeepney(tint: Color) -> void:
	var steel := Color(0.72, 0.72, 0.68)
	var put := func(p: Vector3, size: Vector3, stuff: String, color: Color, more := {}) -> void: box(p, size, stuff, color, {"leave": ""}.merged(more, true))
	put.call(Vector3(0, 0.56, 0.7), Vector3(1.8, 0.10, 3.6), "paint", tint.darkened(0.45))
	put.call(Vector3(0, 2.23, 0.6), Vector3(1.9, 0.10, 4.1), "paint", tint.lightened(0.15))
	put.call(Vector3(0, 0.85, -1.65), Vector3(1.35, 0.62, 1.2), "paint", tint.lightened(0.05))
	put.call(Vector3(0, 0.88, -2.28), Vector3(1.0, 0.5, 0.06), "paint", steel)
	# Between the driver and the others: only a low board.
	put.call(Vector3(0, 0.80, -1.08), Vector3(1.7, 0.70, 0.06), "paint", tint)
	put.call(Vector3(0, 0.98, -0.18), Vector3(1.66, 0.08, 0.05), "paint", steel)
	put.call(Vector3(0, 0.80, -0.44), Vector3(1.5, 0.10, 0.42), "cloth", Color(0.42, 0.24, 0.2))
	for x: float in [-0.86, 0.86]:
		put.call(Vector3(x, 0.90, 0.7), Vector3(0.06, 0.62, 3.6), "paint", tint)
		put.call(Vector3(x, 1.26, 0.8), Vector3(0.07, 0.12, 3.5), "paint", Color(0.78, 0.62, 0.22))
		put.call(Vector3(x, 0.62, -1.7), Vector3(0.36, 0.14, 1.3), "paint", tint.darkened(0.3))
		for z: float in [-1.1, 0.2, 1.4, 2.4]:
			put.call(Vector3(x, 1.75, z), Vector3(0.07, 0.95, 0.07), "paint", steel)
		put.call(Vector3(x * 0.72, 0.98, -2.27), Vector3(0.22, 0.22, 0.08), "glass", Color(2.2, 2.2, 2.0))
		put.call(Vector3(x * 0.70, 0.95, 1.05), Vector3(0.44, 0.10, 2.8), "cloth", Color(0.42, 0.24, 0.2))
		put.call(Vector3(x * 0.60, 0.75, 1.05), Vector3(0.04, 0.36, 2.8), "paint", tint.darkened(0.3))
		# To hold on to, from the front to the back.
		bar([Vector3(x * 0.45, 2.08, -0.1), Vector3(x * 0.45, 2.08, 2.4)], 0.018, "paint", steel, 6)
	put.call(Vector3(0, 1.72, -1.08), Vector3(1.66, 0.06, 0.05), "paint", steel)
	put.call(Vector3(0, 0.45, -2.4), Vector3(1.7, 0.16, 0.12), "paint", Color(0.7, 0.7, 0.66))
	put.call(Vector3(0, 0.42, 2.62), Vector3(1.3, 0.06, 0.34), "paint", steel)
	put.call(Vector3(0, 2.43, 1.0), Vector3(1.2, 0.3, 1.2), "wood", Color(0.7, 0.55, 0.4), {"turn": Basis(Vector3.UP, 0.3)})
	mark("jeep", Vector3(0, 2.23, -1.46), Vector3.FORWARD, 1.5)
	_wheels(Vector3.ZERO, Basis(), [Vector3(-0.8, 0.36, -1.7), Vector3(0.8, 0.36, -1.7), Vector3(-0.8, 0.36, 1.6), Vector3(0.8, 0.36, 1.6)], 0.36)
