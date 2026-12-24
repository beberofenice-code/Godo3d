class_name FireDoors
extends DoubleDoor
## Fire doors that can be shut again, to block the view down the rear corridor. Dr. Jose pushes them open like any other.

signal closed

const SECONDS := 0.8
## How far from the doors he has to stand while they shut, on the side they swing to and on the other.
const CLEAR := 1.7
const CLEAR_BEHIND := 0.6
## Nearer than this somebody holds them open.
const TOO_NEAR := 2.0

@export var shut_prompt := "Shut the fire doors"

var _busy := false


func get_prompt(player: Player) -> String:
	if _busy:
		return ""
	return shut_prompt if is_open else super(player)


func interact(player: Player) -> void:
	if _busy:
		return
	_busy = true
	if is_open:
		await _shut_by(player)
	else:
		await super(player)
	_busy = false


func take_open(now: bool) -> void:
	if now:
		open()
		return
	await shut(SECONDS)
	closed.emit()


func _shut_by(player: Player) -> void:
	for threat: Node3D in get_tree().get_nodes_in_group("threats"):
		if threat.global_position.distance_to(global_position) < TOO_NEAR:
			player.hud.show_message("Too late to shut them.")
			return
	var at := to_local(player.global_position)
	var needs := CLEAR if at.z < 0.0 else CLEAR_BEHIND
	if absf(at.z) < needs and absf(at.x) < CLEAR:
		await player.step_back(to_global(Vector3(clampf(at.x, -0.5, 0.5), at.y, -needs if at.z < 0.0 else needs)), 0.4)
	await shut(SECONDS)
	closed.emit()
