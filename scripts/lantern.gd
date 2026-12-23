class_name Lantern
extends Node3D
## Pedro's oil lantern: a small, uneven flame.

@export var lit := true:
	set(value):
		lit = value
		if is_node_ready():
			_show_lit()
@export var energy := 2.2
## What the save is called, such as "Pedro's lantern". Empty: it never saves.
@export var save_name := ""
@export var save_floor := ""

var _time := 0.0

@onready var _light: OmniLight3D = $Light
@onready var _flame: Node3D = $Flame


func _ready() -> void:
	_show_lit()


func _process(delta: float) -> void:
	_time += delta
	_light.light_energy = energy * (1.0 + 0.07 * sin(_time * 7.3) + 0.05 * sin(_time * 12.7 + 1.0) + 0.05 * sin(_time * 2.1))


func _show_lit() -> void:
	_light.visible = lit
	_flame.visible = lit
	set_process(lit)
