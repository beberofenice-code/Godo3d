class_name HidingPlace
extends StaticBody3D
## Somewhere to crawl into and wait. Inside he cannot be seen or heard, and can only look about. Using it again crawls out.

## How far he can look aside and up or down, in there.
const LOOK := Vector2(1.0, 0.4)
const SECONDS := 0.7
## Somebody this near to the way out keeps him in.
const TOO_NEAR := 1.2

@export var prompt := "Hide"
## Where his feet are, inside and after crawling out. The inside one faces the way he looks.
@export var inside: Node3D
@export var outside: Node3D
@export var eye := 0.52


func get_prompt(player: Player) -> String:
	return "" if player.frozen else prompt


func interact(player: Player) -> void:
	if player.frozen:
		return
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.threat() >= 1.0:
			player.hud.show_message("Not while you are being chased. You would only be dragged out.")
			return
	for mate in Team.others():
		if mate.is_hidden() and mate.global_position.distance_to(inside.global_position) < 0.8:
			player.hud.show_message("%s is in there already." % mate.character.display_name)
			return
	player.hide_in(self)


func way_out_is_clear() -> bool:
	for threat: Node3D in get_tree().get_nodes_in_group("threats"):
		if threat.global_position.distance_to(outside.global_position) < TOO_NEAR:
			return false
	return true
