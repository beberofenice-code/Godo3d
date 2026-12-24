class_name RollingTray
extends Node3D
## The tray between the crib and the bed. He pulls it out and pushes it in front of the crib. It is loud.

signal rolled

## How he stands clear of it, on the floor south of the beds.
const CLEAR_Z := -9.2
const OUT := 0.5
const ASIDE := 0.9

## Where it ends up.
@export var aside: Node3D

var is_aside := false

var _busy := false

@onready var _rattle: AudioStreamPlayer3D = $Rattle


func get_prompt(_player: Player) -> String:
	return "" if is_aside or _busy else "Roll the tray aside"


func interact(player: Player) -> void:
	if is_aside or _busy:
		return
	_busy = true
	if player.global_position.z < CLEAR_Z:
		await player.step_back(Vector3(player.global_position.x, player.global_position.y, CLEAR_Z), 0.4)
	player.frozen = true
	_rattle.play()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position:z", aside.position.z, OUT)
	tween.tween_property(self, "position:x", aside.position.x, ASIDE)
	tween.parallel().tween_property(self, "rotation:y", aside.rotation.y, ASIDE)
	await tween.finished
	player.frozen = false
	_busy = false
	is_aside = true
	rolled.emit()


## In co-op somebody else has rolled it.
func roll_away() -> void:
	is_aside = true
	_rattle.play()
	create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE) \
			.tween_property(self, "transform", aside.transform, ASIDE)


## At once and in silence, for a loaded save.
func put_aside() -> void:
	is_aside = true
	transform = aside.transform
