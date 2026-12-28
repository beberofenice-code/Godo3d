class_name Craben
extends Node3D
## Craben Hospital, the second map, on Friday 14 October 1988. Harry walks in through Emergency. So far the first floor, to
## walk through: docs/story/craben_missions.md. It has nothing to do with the save of Waipu Hospital.
## tools/craben makes the building.

const NAME := "CRABEN HOSPITAL"
const START := "the doors of Emergency"
const WELCOME := "The doors fall shut behind you. Nobody is at the desk."
const WELCOME_AFTER := 1.6
const MAP := preload("res://assets/craben/map_1f.png")
## What the map shows, X and Z in m.
const AREA := Rect2(-34, -42, 68, 44)

@onready var _player: Player = $Player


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
	GameSession.building = {"name": NAME, "rooms": boxes, "start": START, "area": AREA, "floors": {1: MAP}, "names": {1: names}}


func _exit_tree() -> void:
	GameSession.building = {}
	GameSession.selected_character = null


func _ready() -> void:
	await get_tree().create_timer(WELCOME_AFTER, false).timeout
	_player.hud.show_message(WELCOME)
