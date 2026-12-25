class_name Cafeteria
extends Node3D
## The cafeteria, sheet 07, and the short corridor to the waiting room. The walk-in freezer still makes cold, and the
## generator fuse lies in it. The chain on the waiting room doors comes off from this side, which closes the loop round
## the ground floor.

## Those doors, chained on this side.
@export var chained_doors: DoubleDoor

@onready var fire_doors: DoubleDoor = $FireDoors
@onready var to_waiting_room: DoubleDoor = $ToWaitingRoom
@onready var freezer: DoubleDoor = $Freezer/Door
## The pager of the security desk rings here.
@onready var speaker: Node3D = $Speaker
@onready var _bell: AudioStreamPlayer3D = $Speaker/Bell
@onready var _creak: AudioStreamPlayer3D = $Freezer/Door/Creak
## Lets Dr. Jose plan a way through the chained doors.
@onready var _way: NavigationLink3D = $Link/Way


func _ready() -> void:
	freezer.opened.connect(_creak.play)
	chained_doors.opened.connect(func() -> void:
		_way.enabled = true
		(chained_doors.get_node("Rattle") as AudioStreamPlayer3D).play())


## After a save is loaded: doors that open that way say nothing.
func settle() -> void:
	_way.enabled = chained_doors.was_opened


func ring() -> void:
	_bell.play()
