class_name BarricadedDoors
extends DoubleDoor
## The west wing doors on the second floor. They can only be shoved open from behind, the side they swing away from.


func get_prompt(player: Player) -> String:
	return "" if is_open else "Shove the doors open" if _is_behind(player) else prompt


func interact(player: Player) -> void:
	if is_open:
		return
	if _is_behind(player):
		open()
		($Shove as AudioStreamPlayer3D).play()
		player.hud.show_message(opened_message)
	else:
		player.hud.show_message(locked_message)


## The bookcase stands beside them now, and the boards hang from them.
func shuts_by_hand() -> bool:
	return false


func _is_behind(player: Player) -> bool:
	return to_local(player.global_position).z > 0.0
