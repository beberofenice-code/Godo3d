class_name SterileDoors
extends Node3D
## The swinging doors of the theatre. They give way to whoever walks at them, from both sides, and swing out behind him.
## Nothing to use, and nothing to bump into.

const OPEN := deg_to_rad(82.0)
## How near he pushes them, in m, and how far off the middle.
const PUSHES := 1.05
const HALF_WIDTH := 1.0
const PULL := 34.0
const DAMP := 2.6

@export var player: Player

var angle := 0.0

var _speed := 0.0
var _way := 0.0

@onready var _north: Node3D = $LeafNorth
@onready var _south: Node3D = $LeafSouth
@onready var _swish: AudioStreamPlayer3D = $Swish
@onready var _occluder: OccluderInstance3D = $Occluder


func _physics_process(delta: float) -> void:
	var at := to_local(player.global_position)
	for mate in Team.others():
		if not _pushes(at):
			at = to_local(mate.global_position)
	var pushed := _pushes(at)
	if pushed and _way == 0.0:
		_way = -signf(at.x) if at.x else 1.0
		_swish.play()
	elif not pushed:
		_way = 0.0
	if _way == 0.0 and absf(angle) < 0.002 and absf(_speed) < 0.01:
		if angle != 0.0:
			angle = 0.0
			_show()
		return
	# Pushed they follow him at once. Let go, they swing through a few times.
	var damp := 11.0 if pushed else DAMP
	_speed += ((_way * OPEN - angle) * (70.0 if pushed else PULL) - _speed * damp) * delta
	angle = clampf(angle + _speed * delta, -OPEN * 1.1, OPEN * 1.1)
	_show()


func _pushes(at: Vector3) -> bool:
	return absf(at.x) < PUSHES and absf(at.z) < HALF_WIDTH and absf(at.y) < 1.0


func _show() -> void:
	_north.rotation.y = angle
	_south.rotation.y = -angle
	_occluder.visible = angle == 0.0
