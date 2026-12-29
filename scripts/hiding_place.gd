class_name HidingPlace
extends StaticBody3D
## Somewhere to crawl or step into and wait. Inside he cannot be seen or heard, and can only look about. Using it again crawls out.

## How far he can look aside and up or down, in there.
const LOOK := Vector2(1.0, 0.4)
const SECONDS := 0.7
## Somebody this near to the way out keeps him in.
const TOO_NEAR := 1.2

@export var prompt := "Hide"
@export var way_out := "Crawl out"
## Where his feet are, inside and after crawling out. The inside one faces the way he looks.
@export var inside: Node3D
@export var outside: Node3D
@export var eye := 0.52
## Room to stand. Otherwise he lies or crouches.
@export var stands := false
## The leaves of a locker. They swing open for him and shut behind him.
@export var left_leaf: Node3D
@export var right_leaf: Node3D

## Returns why he may not hide now, or "". Craben has reasons of its own, see scripts/craben/hiding.gd.
var why_not := Callable()

const LEAF_OPENS := deg_to_rad(105.0)
const LEAF_SECONDS := 0.28


func get_prompt(player: Player) -> String:
	return "" if player.frozen else prompt


func interact(player: Player) -> void:
	if player.frozen:
		return
	var why: String = why_not.call() if why_not.is_valid() else ""
	if why:
		player.hud.show_message(why)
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


func open_up() -> void:
	await _swing(LEAF_OPENS)


func shut_behind() -> void:
	await _swing(0.0)


func _swing(to: float) -> void:
	if left_leaf == null:
		return
	($Latch as AudioStreamPlayer3D).play()
	var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	tween.tween_property(left_leaf, "rotation:y", -to, LEAF_SECONDS)
	tween.tween_property(right_leaf, "rotation:y", to, LEAF_SECONDS)
	await tween.finished


func way_out_is_clear() -> bool:
	for threat: Node3D in get_tree().get_nodes_in_group("threats"):
		if threat.global_position.distance_to(outside.global_position) < TOO_NEAR:
			return false
	return true
