class_name CrawlGap
extends StaticBody3D
## A gap too low to walk or crouch through. Using it crawls to the other side.

@export var prompt := "Crawl through"
@export var seconds := 2.0
## Where he lies down and gets up, one on each side.
@export var one_side: Node3D
@export var other_side: Node3D

@onready var _sound: AudioStreamPlayer3D = $Sound


func get_prompt(player: Player) -> String:
	return "" if player.frozen else prompt


func interact(player: Player) -> void:
	if player.frozen:
		return
	var from := one_side.global_position
	var to := other_side.global_position
	if player.global_position.distance_to(to) < player.global_position.distance_to(from):
		var swapped := from
		from = to
		to = swapped
	_sound.play()
	player.crawl(from, to, seconds)
