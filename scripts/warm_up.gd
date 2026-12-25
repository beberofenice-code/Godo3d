class_name WarmUp
extends CanvasLayer
## A phone prepares each kind of surface when it is first drawn, and stands still for a moment every time. So before he
## may move, the hospital is drawn once from all over, behind a black cover.

signal finished

## Where the camera stands and what it looks at, in turns.
const VIEWS: Array[Vector3] = [
	Vector3(44, 1.5, -9), Vector3(30, 1.4, -9), Vector3(30, 1.5, -14), Vector3(42, 1.4, -8), Vector3(30, 1.5, -9), Vector3(20, 1.4, -18),
	Vector3(22, 1.5, -9), Vector3(4, 1.4, -9), Vector3(17, 1.5, -20), Vector3(17, 1.4, -13), Vector3(6, 1.5, -8), Vector3(-6, 2, -3),
	Vector3(0, 1.5, -2), Vector3(0, 2, -10), Vector3(-9, 1.5, -8), Vector3(-15, 1.3, -12), Vector3(-26, 1.5, -6), Vector3(-26, 1.4, -14),
	Vector3(-3, 1.5, -20), Vector3(-3, 1.4, -14), Vector3(-12, 1.5, -22), Vector3(-24, 1.2, -25),
	Vector3(0, 5.5, -5), Vector3(-6, 5.3, -8), Vector3(6, 5.5, -3), Vector3(6, 5.2, -9), Vector3(16, 5.5, -9), Vector3(28, 5.2, -9),
	Vector3(31, 5.5, -3), Vector3(28, 5, -6), Vector3(-12, 5.5, -9), Vector3(-24, 5.2, -9), Vector3(-14, 5.5, -11), Vector3(-17, 5, -14),
	Vector3(-26, 5.5, -11), Vector3(-31, 5, -8),
	Vector3(6, 9.5, -8), Vector3(-6, 9.2, -4), Vector3(-12, 9.5, -8), Vector3(-26, 9.2, -8), Vector3(-26, 9.5, -4), Vector3(-26, 9.3, -11.9),
	Vector3(-23, 9.5, -13.4), Vector3(-30.4, 9, -13.5), Vector3(-14.2, 9.5, -6.5), Vector3(-14.2, 9, -3), Vector3(16, 9.5, -8.5), Vector3(22, 9.2, -8.5), Vector3(24, 9.5, -5), Vector3(20, 9.5, -12),
	Vector3(12, -2.5, -8), Vector3(16, -2.8, -6), Vector3(21, -2.5, -3), Vector3(30, -2.8, -3), Vector3(34, -2.5, -4), Vector3(40, -2.8, -9),
	Vector3(-11, -2.5, -8), Vector3(-22, -2.8, -8), Vector3(-20, -2.5, -10), Vector3(-23, -2.6, -16),
]
## The second frame has the lamps and the hidden things of the place right.
const FRAMES_EACH := 2

@export var player: Player
@export var lamps: LampKeeper
@export var rooms: RoomKeeper
@export var haunts: Haunts
## The tests start without it.
@export var on_phones_only := true

@onready var _bar: ProgressBar = $Bar


func _ready() -> void:
	if on_phones_only and not OS.has_feature("mobile"):
		queue_free()
		return
	run()


func run() -> void:
	var tree := get_tree()
	visible = true
	tree.paused = true
	for one: Hunter in tree.get_nodes_in_group("hunters").filter(func(all: Hunter) -> bool: return all.visits != null):
		one.show_body(true)
	var eyes := get_viewport().get_camera_3d()
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = eyes.fov
	camera.far = eyes.far
	camera.environment = eyes.environment
	camera.make_current()
	var lamp: Light3D = player.flashlight.duplicate(0)
	camera.add_child(lamp)
	lamp.visible = true
	# What shows up only for a moment later on.
	var pieces := []
	pieces.append_array(player.hands.pieces())
	if haunts:
		pieces.append_array(haunts.pieces())
	if LooseThings.it:
		pieces.append_array(LooseThings.it.pieces())
	for piece: GeometryInstance3D in pieces:
		var copy: GeometryInstance3D = piece.duplicate(0)
		camera.add_child(copy)
		copy.position = Vector3(0, -0.2, -1.5)
		copy.visible = true
	for i in range(0, VIEWS.size(), 2):
		var at := VIEWS[i]
		var feet := at - Vector3(0, 1.48, 0)
		lamps.apply(feet)
		rooms.apply(feet)
		camera.look_at_from_position(at, VIEWS[i + 1])
		_bar.value = float(i + 2) / VIEWS.size()
		for frame in FRAMES_EACH:
			await tree.process_frame
	eyes.make_current()
	lamps.apply(player.global_position)
	rooms.apply(player.global_position)
	await tree.process_frame
	for one: Hunter in tree.get_nodes_in_group("hunters").filter(func(all: Hunter) -> bool: return all.visits != null):
		one.show_body(not one.away)
	tree.paused = false
	finished.emit()
	queue_free()
