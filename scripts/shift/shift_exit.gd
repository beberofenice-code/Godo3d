class_name ShiftExit
extends Node3D
## One of the three ways out of a quarantine shift. ShiftDirector makes the one that was rolled.

## The way it is called on the goal line and in the report.
var title := ""
var lock: ShiftLock
var level: Node3D
var player: Player
var roll: ShiftRoll


func set_up(_layer: int) -> void:
	pass


## [what to do now, a hint]. Asked once the lock box is full and its circuit is on.
func step() -> PackedStringArray:
	return ["", ""]


## Nobody was left standing: whatever was running stops.
func reset() -> void:
	pass


func room(path: String) -> Node3D:
	return level.get_node(path)


## The host counts, so that all phones agree when something is over.
static func counts() -> bool:
	return not Network.in_match() or Network.it.is_host()


## Everybody who is on his feet stands here.
func all_here(at: Vector3, reach: float) -> bool:
	return Team.others().all(func(mate: Teammate) -> bool: return mate.is_down() or mate.global_position.distance_to(at) < reach)


func leave() -> void:
	SharedWorld.order(ShiftDirector.it, "finish")
