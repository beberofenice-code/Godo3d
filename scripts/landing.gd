class_name Landing
extends Node3D
## The second floor landing. With the third floor key in hand it is dark: the lantern is out
## and Pedro is gone. Only his radio is left on the desk.

@export var dark := false:
	set(value):
		dark = value
		if is_node_ready():
			_show_dark()

@onready var _pedro: Pedro = $Pedro
@onready var _lantern: Lantern = $GuardDesk/Lantern
@onready var _smoke: CPUParticles3D = $GuardDesk/Lantern/Smoke
@onready var _radio: DeskRadio = $GuardDesk/DeskRadio


func _ready() -> void:
	_show_dark()


func _show_dark() -> void:
	_lantern.lit = not dark
	_smoke.emitting = dark
	_pedro.visible = not dark
	# Also takes his body out of the way.
	_pedro.process_mode = Node.PROCESS_MODE_DISABLED if dark else Node.PROCESS_MODE_INHERIT
	_radio.set_present(dark)
