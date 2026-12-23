class_name Airlock
extends Node3D
## Drives both sealed doors: one opens only while the other is shut, and 4 s after either has shut.
## For those seconds he is locked in, in red light.

## The air has been changed: the doors are free again.
signal freed

const WAIT := 4.0
const RED := Color("ff5a48")
const GREEN := Color("6fe39a")

@export var red: Material
@export var green: Material

## Seconds until a door opens again.
var left := 0.0

@onready var outer: AirlockDoor = $Outer
@onready var inner: AirlockDoor = $Inner
@onready var _light: OmniLight3D = $Light
@onready var _air: AudioStreamPlayer3D = $Air
@onready var _bulbs: Dictionary = {outer: $OuterBulbs.get_children(), inner: $InnerBulbs.get_children()}


func _ready() -> void:
	for door: AirlockDoor in _bulbs:
		door.shut.connect(_on_shut)
	_show()


func _physics_process(delta: float) -> void:
	if left > 0.0:
		left -= delta
		if left <= 0.0:
			freed.emit()
	_show()


func may_open(door: AirlockDoor) -> bool:
	return left <= 0.0 and not (inner if door == outer else outer).is_open


func _on_shut() -> void:
	left = WAIT
	_air.play()


func _show() -> void:
	for door: AirlockDoor in _bulbs:
		var bulb := green if may_open(door) else red
		for box: CSGBox3D in _bulbs[door]:
			if box.material != bulb:
				box.material = bulb
	_light.light_color = GREEN if left <= 0.0 else RED
