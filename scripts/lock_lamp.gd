class_name LockLamp
extends Node3D
## The lamp of a lock: red is locked, green is free.

@export var red: Material
@export var green: Material

const RED := Color("ff5a48")
const GREEN := Color("6fe39a")

var is_free := false


func show_free(free: bool) -> void:
	is_free = free
	($Bulb as CSGBox3D).material = green if free else red
	($Light as OmniLight3D).light_color = GREEN if free else RED
