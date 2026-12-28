class_name Pickup
extends StaticBody3D
## Something the player can carry.

signal taken

const METAL := ["bolt_cutters", BoneSaw.FULL, BoneSaw.EMPTY, FuseBox.FUSE, "fuse_craben"]

@export var item := ""
@export var prompt := "Take"
@export var taken_message := ""


func get_prompt(_player: Player) -> String:
	return prompt


func interact(player: Player) -> void:
	player.items.append(item)
	Sounds.on(player, _sound())
	player.hud.show_message(taken_message)
	Settings.buzz(30)
	vanish()


func _sound() -> String:
	if item.begins_with("key_"):
		return "take_key"
	if item.begins_with("film"):
		return "paper"
	return "take_metal" if item in METAL else "take"


## Off its place. In co-op it may be a teammate who takes it.
func vanish() -> void:
	taken.emit()
	queue_free()
