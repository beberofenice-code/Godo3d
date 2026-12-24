class_name Pickup
extends StaticBody3D
## Something the player can carry.

signal taken

@export var item := ""
@export var prompt := "Take"
@export var taken_message := ""


func get_prompt(_player: Player) -> String:
	return prompt


func interact(player: Player) -> void:
	player.items.append(item)
	player.hud.show_message(taken_message)
	Settings.buzz(30)
	vanish()


## Off its place. In co-op it may be a teammate who takes it.
func vanish() -> void:
	taken.emit()
	queue_free()
