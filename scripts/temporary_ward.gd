class_name TemporaryWard
extends Node3D
## Stands in for the ward, sheet 08b, until it is built: a short black screen, then you are back
## at its doors with the third floor key and the landing is dark. Replace it with the real doors.

const BLACKOUT := 2.0

@export var landing: Landing

var _busy := false


func get_prompt(player: Player) -> String:
	return "" if _busy else "East ward" if player.items.has("key_3f") else "Go into the ward (temporary, 08b is not built)"


func interact(player: Player) -> void:
	if _busy:
		return
	if player.items.has("key_3f"):
		player.hud.show_message("To the ward, 08b. Not built yet.")
		return
	_busy = true
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.hud.show_black(true)
	await get_tree().create_timer(BLACKOUT, true, true).timeout
	player.items.append("key_3f")
	landing.dark = true
	player.global_position = Vector3(9.2, 4.02, -9.0)
	player.rotation.y = PI / 2.0
	player.head.rotation = Vector3.ZERO
	player.frozen = false
	player.hud.show_black(false)
	player.hud.show_message("You have the third floor key. The lantern is out.")
	_busy = false
