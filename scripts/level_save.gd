class_name LevelSave
extends Node
## Saves the level when the player comes near a lit lantern: where he is, what he carries, which doors are open
## and which things are taken. A dark lantern saves nothing.
##
## A node with more to remember has save_state(), which returns a Dictionary, and load_state(state).

## How near, in m, on the lantern's own floor.
const REACH := 2.0
const SAME_FLOOR := 1.6

@export var map_id := ""
@export var player: Player

## Whoever caught him sent him back, rather than CONTINUE.
static var _was_caught := false
## Co-op in Craben: what the host has written down at the last place the squad reached, see scripts/craben/craben.gd.
static var of_squad := {}

## The save belongs to this game: made in it, or continued from.
var _is_ours := false
var _lanterns: Array[Lantern] = []
var _near: Lantern
## Doors and gates, and things that can be taken, by their path in the level.
var _doors := {}
var _things := {}
var _stateful := {}


func _ready() -> void:
	find_all()


## Again, for a level that lays out things of its own.
func find_all() -> void:
	_lanterns.clear()
	_doors.clear()
	_things.clear()
	_stateful.clear()
	_find(owner)


## Without a lantern: Craben saves by itself, see scripts/craben/craben.gd.
func save_at(place: String, on_floor: String) -> void:
	_write(place, on_floor)


func _physics_process(_delta: float) -> void:
	if player.frozen:
		return
	var near := _lantern_in_reach()
	if Network.in_match():
		# A match is not saved, and must not touch the save of his own story.
		if near:
			Rescue.it.see_lantern(near, near != _near)
	elif near and near != _near:
		_save(near)
	_near = near


## Now, and not only when he comes near.
func save_here() -> void:
	var near := _lantern_in_reach()
	if near and Network.in_match():
		Rescue.it.see_lantern(near, true)
	elif near:
		_save(near)
		_near = near


## Puts the level back as it was saved. The level calls it once everything is ready.
func resume() -> void:
	if not SaveGame.resuming:
		return
	SaveGame.resuming = false
	var caught := _was_caught
	_was_caught = false
	var data := of_squad if Network.in_match() else SaveGame.read()
	if data.is_empty():
		return
	_is_ours = true
	for path: String in data.taken:
		if _things.has(path):
			_things[path].queue_free()
	for path: String in data.get("unlocked", []):
		if _doors.has(path):
			_doors[path].unlock()
	put_back(data.open, data.states)
	player.items.assign(data.items)
	player.wake_at(Vector3(data.position[0], data.position[1], data.position[2]), data.facing, data.crouched)
	# He wakes beside it. That is no new visit.
	_near = _lantern_in_reach()
	if caught:
		player.hud.show_message("You wake up at %s. Everything you did after it is lost." % data.lantern)


## These doors stand open, and every node here is as it says.
func put_back(open: Array, states: Dictionary) -> void:
	for path: String in open:
		if _doors.has(path):
			_doors[path].open(true)
	for path: String in states:
		if _stateful.has(path):
			_stateful[path].load_state(states[path])


## After Dr. Jose has caught him: starts the level again from the save. False if there is none.
func go_back() -> bool:
	if not _is_ours or not SaveGame.exists():
		return false
	SaveGame.resuming = true
	_was_caught = true
	return get_tree().reload_current_scene() == OK


func _find(node: Node) -> void:
	if node.has_method("save_state"):
		_stateful[str(owner.get_path_to(node))] = node
	if node is Lantern and node.save_name:
		_lanterns.append(node)
	elif node is DoubleDoor or node is Gate:
		_doors[str(owner.get_path_to(node))] = node
	elif node is Pickup:
		_things[str(owner.get_path_to(node))] = node
	for child in node.get_children():
		_find(child)


func _lantern_in_reach() -> Lantern:
	for lantern in _lanterns:
		var to := lantern.global_position - player.global_position
		if lantern.lit and absf(to.y) < SAME_FLOOR and Vector2(to.x, to.z).length() < REACH:
			return lantern
	return null


func _save(lantern: Lantern) -> void:
	_write(lantern.save_name, lantern.save_floor)


## The whole level as it is now, with whoever stands there. In a match that may be a teammate.
func collect(place: String, on_floor: String, by: Node3D, crouched: bool) -> Dictionary:
	var at := by.global_position
	var states := {}
	for path: String in _stateful:
		# Asking one that is gone would end the whole game.
		if is_instance_valid(_stateful[path]):
			states[path] = _stateful[path].save_state()
	return {
		"map": map_id,
		"character": GameSession.character_id(),
		"lantern": place,
		"floor": on_floor,
		"position": [at.x, at.y, at.z],
		"facing": by.rotation.y,
		"crouched": crouched,
		"items": player.items,
		"open": _doors.keys().filter(func(path: String) -> bool: return _doors[path].is_open),
		# Shut again, but no lock holds them any more.
		"unlocked": _doors.keys().filter(func(path: String) -> bool: return _doors[path].was_opened and not _doors[path].is_open),
		"taken": _things.keys().filter(func(path: String) -> bool: return not is_instance_valid(_things[path]) or _things[path].is_queued_for_deletion()),
		"states": states,
	}


func _write(place: String, on_floor: String) -> void:
	var result := SaveGame.write(collect(place, on_floor, player, player.crouched))
	if result == OK:
		_is_ours = true
		player.fight.may_break_free = true
	else:
		push_error("Saving failed: " + error_string(result))
	player.hud.show_saved(result == OK)
