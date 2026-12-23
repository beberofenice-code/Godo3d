class_name WestStair
extends Node3D
## Stands in for the west wing until it is built: a short black screen, then the other end of its stair.
## Replace both ends, on 01b and 01c, with the real doors.

const BLACKOUT := 2.0

@export var prompt := ""
## Said while it is barricaded. Empty: it is not.
@export var shut_message := ""

## Set by the level: where it comes out, which way he faces then, and what to say.
var arrival := Vector3.ZERO
var facing := 0.0
var arrival_message := ""
var is_shut := false

var _busy := false

signal used


func _ready() -> void:
	is_shut = not shut_message.is_empty()


func get_prompt(_player: Player) -> String:
	return "" if _busy else "West wing doors" if is_shut else prompt


func interact(player: Player) -> void:
	if _busy:
		return
	if is_shut:
		player.hud.show_message(shut_message)
		return
	_busy = true
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.hud.show_black(true)
	await get_tree().create_timer(BLACKOUT, true, true).timeout
	used.emit()
	player.wake_at(arrival, facing, player.crouched)
	player.frozen = false
	player.hud.show_black(false)
	player.hud.show_message(arrival_message)
	_busy = false
