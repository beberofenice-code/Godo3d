class_name Craben
extends Node3D
## Craben Hospital, the second map, on Friday 14 October 1988. Harry walks in through Emergency. So far the first floor and
## missions 1 and 2 of docs/story/craben_missions.md: find a light, and kill the first of the sleepless. It has nothing to
## do with the save of Waipu Hospital. tools/craben makes the building.

const NAME := "CRABEN HOSPITAL"
const START := "the doors of Emergency"
const WELCOME := "The doors fall shut behind you. Nobody is at the desk."
const WELCOME_AFTER := 1.6
const WHY := "The voice on the phone: \"He is asking for you. Come to Craben.\""
const WHY_AFTER := 6.5
const MISSION_DONE := "The Emergency key. It opens the doors out of here."
const MAP := preload("res://assets/craben/map_1f.png")
## What the map shows, X and Z in m.
const AREA := Rect2(-34, -42, 68, 44)

const LIGHT := "flashlight"
const KEY := "key_emergency"
## The doors out of Emergency. The key is on the belt of the doctor on duty.
const WAYS_OUT: Array[String] = ["z 20 -8", "z 20 -15", "z 20 -23"]
const LOCKED := "Locked. The doctor on duty has the key."
## The doors to the Emergency hall.
const HALL := "x 22_5 -10"
const TOO_DARK := "It is pitch dark in there. Find a light first."

## Kind, where it lies, which way it is turned, in degrees, and where he can reach for it: a bed is
## solid up to 0.8 m, so this lies over its edges.
const PLACES := [
	["pipe", Vector3(25.0, 0.622, -18.45), 86.0, Vector3(1.86, 0.24, 1.08)],
]
const COFFEE := Color("2b1406")
## On the desk in the waiting room.
const DESK := 0.925
const PAGE := """THURSDAY, SEPTEMBER 8, 1988

16:50  R. Amato        cut hand      17:05
17:20  L. Brandt        cough           17:30
17:50  ALIEBEL         drowning     wait
18:10  J. Okafor        ankle            18:25
19:00  Mrs. Hale        headache     19:10
20:15  T. Lindqvist   splinter        20:20"""
const PAGE_SAYS := "Thursday, September 8. Everybody has a time behind the name. Behind Aliebel it says: wait."
const HARRY_SAYS := "Harry: \"I pulled that boy out of the sea. He was still breathing.\""
const HARRY_AFTER := 5.0
## The pipe scrapes on the bed. So long after it the doctor turns round, in s.
const HEARS_PIPE := 2.4

var has_read := false

@onready var _player: Player = $Player
@onready var doctor: Sleepless = $Sleepless
@onready var hall: DoubleDoor = _door(HALL)


## Before the player and the HUD wake up.
func _enter_tree() -> void:
	var boxes: Dictionary[String, AABB] = {}
	var names := {}
	var all := $FirstFloor/Rooms.get_children()
	# A small room that is cut out of a large one comes first.
	all.sort_custom(func(a: Node, b: Node) -> bool: return a.get_meta("box").get_area() < b.get_meta("box").get_area())
	for room in all:
		var box: Rect2 = room.get_meta("box")
		var title: String = (room.get_meta("title") as String).to_upper()
		boxes["%s %s" % [room.get_meta("number"), title]] = AABB(Vector3(box.position.x, -1, box.position.y), Vector3(box.size.x, 4.6, box.size.y))
		if room.get_meta("named"):
			names[(room.get_meta("label") as String).replace(" ", "\n")] = box.get_center()
	$LooseThings.places = PLACES
	$LooseThings.drops = COFFEE
	GameSession.building = {"name": NAME, "rooms": boxes, "start": START, "area": AREA, "floors": {1: MAP}, "names": {1: names}}


func _exit_tree() -> void:
	GameSession.building = {}
	GameSession.selected_character = null


func _ready() -> void:
	_player.has_light = false
	_player.flashlight.visible = false
	_player.body.set_lamp(false)
	_player.wounds = Wounds.new()
	_player.add_child(_player.wounds)
	hall.opens_by_hand = false
	hall.locked_message = TOO_DARK
	for title in WAYS_OUT:
		var door := _door(title)
		door.required_item = KEY
		door.item_prompt = "Unlock the doors"
		door.locked_message = LOCKED
	_lay_out()
	doctor.died.connect(_drop_key)
	$LooseThings.child_exiting_tree.connect(_on_taken)
	await get_tree().create_timer(WELCOME_AFTER, false).timeout
	_player.hud.show_message(WELCOME)
	await get_tree().create_timer(WHY_AFTER - WELCOME_AFTER, false).timeout
	if _player.hud.is_silent():
		_player.hud.show_message(WHY)


func _door(title: String) -> DoubleDoor:
	return $FirstFloor/Doors.get_node(title)


## The desk of the waiting room: the flashlight, the book, and a bandage.
func _lay_out() -> void:
	var lamp := _thing(Pickup.new(), "flashlight", Vector3(27.78, DESK, -9.22), 62.0, Vector3(0.36, 0.2, 0.3)) as Pickup
	lamp.item = LIGHT
	lamp.prompt = "Take the flashlight"
	lamp.taken_message = "A flashlight. It still works."
	lamp.taken.connect(give_light)
	var roll := _thing(Pickup.new(), "bandage", Vector3(28.22, DESK, -9.3), 0.0, Vector3(0.24, 0.22, 0.26)) as Pickup
	roll.item = Wounds.BANDAGE
	roll.prompt = "Take the bandage"
	roll.taken_message = "A bandage. It heals one wound."
	var book := CaseNote.new()
	var page := Label3D.new()
	page.name = "Text"
	page.font = preload("res://assets/menu/fonts/barlow_condensed_600.woff2")
	page.font_size = 40
	page.outline_size = 0
	page.pixel_size = 0.00036
	page.modulate = Color("23180f")
	page.shaded = true
	page.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	page.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page.line_spacing = 6.0
	page.layers = 4
	page.visibility_range_end = 5.0
	page.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.142, 0.034, 0.0))
	book.add_child(page)
	_thing(book, "register", Vector3(26.95, DESK, -9.2), 0.0, Vector3(0.6, 0.12, 0.4))
	book.prompt = "Read the book"
	book.text = PAGE
	book.says = PAGE_SAYS
	book.read.connect(_on_read)


## Something he can use, with a model of tools/craben/build_props.gd and a box for his hand.
func _thing(body: StaticBody3D, model: String, at: Vector3, turn: float, reach: Vector3) -> StaticBody3D:
	body.name = model.capitalize().replace(" ", "")
	body.collision_layer = LooseThings.REACH_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = reach
	shape.shape = box
	shape.position.y = reach.y / 2.0
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	mesh.mesh = load("res://assets/craben/%s.res" % model)
	mesh.material_override = preload("res://assets/craben/loose.tres")
	mesh.layers = LooseThings.LAYER
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.visibility_range_end = LooseThings.SEEN_TO
	body.add_child(mesh)
	body.position = at
	body.rotation.y = deg_to_rad(turn)
	add_child(body)
	return body


func give_light() -> void:
	_player.has_light = true
	_player.switch_light(true)
	hall.opens_by_hand = true
	hall.locked_message = ""


func _on_read() -> void:
	if has_read:
		return
	has_read = true
	await get_tree().create_timer(HARRY_AFTER, false).timeout
	_player.hud.show_subtitle(HARRY_SAYS)


## He has the pipe, and the doctor has heard it.
func _on_taken(thing: Node) -> void:
	if not is_inside_tree() or not thing is LooseThings.Lying or _player.fight.count("pipe") == 0:
		return
	$LooseThings.child_exiting_tree.disconnect(_on_taken)
	await get_tree().create_timer(HEARS_PIPE, false).timeout
	if not doctor.dead and doctor.drinks:
		doctor.hear(_player.global_position, 60.0)


func _drop_key() -> void:
	var key := _thing(Pickup.new(), "key", doctor.beside(), randf_range(0.0, 360.0), Vector3(0.5, 0.3, 0.5)) as Pickup
	key.item = KEY
	key.prompt = "Take the doctor's key"
	key.taken_message = MISSION_DONE
	Sounds.at(key, "take_key", Vector3.ZERO, 2.0)
