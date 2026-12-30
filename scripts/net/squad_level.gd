class_name SquadLevel
extends Node3D
## What the maps with missions have in common, Craben Hospital and the town of Bagakay: how they save, and how a squad plays
## them together.
##
## In co-op every phone runs the missions by itself. What a player does goes to all of them as an order, and what happens by
## itself is said by the host: see SharedWorld.order() and agree(). Harry has Erol and Kent with him then. Where a game
## alone would be saved the squad has reached a place: with everybody down all start again from there.

const ORDERS := ["reach", "wake_all", "was_read", "send_to", "take_away", "keep_own"]
## Dead he lies so long, in s, until the level starts again from the save.
const DEAD_FOR := 2.6
const BLACK_AFTER := 1.7
## In a match he falls so long, in s, and then waits for help.
const FALLS_FOR := 0.7
## So high are the eyes of a friend, in m.
const EYES := 1.55
const DOWN := "You are down. Somebody has to help you up."

## Off in tests that look at something else.
var is_deadly := true

var _wants_save := ""
## What everybody has of his own at the last place, to have it again after a new start.
static var _own := {}
var _turn := -1

@onready var _player: Player = $Player
@onready var saving: LevelSave = $Saving


# ---------------------------------------------------------------- what each map says itself

func floor_name() -> String:
	return ""


func is_quiet() -> bool:
	return true


func _is_deadly_now() -> bool:
	return is_deadly


## What each of them carries himself: weapons, shots, whether his lamp is on.
func own_things() -> Dictionary:
	return {}


## Into the states of the level, before they are loaded.
func _give_own(_states: Dictionary, _things: Dictionary) -> void:
	pass


## The gun of the host in these states: for somebody who was not here before.
func _gun_of(_states: Dictionary) -> Array:
	return []


# ---------------------------------------------------------------- the beginning

## Before the player and the HUD wake up.
func _come_in() -> void:
	GameSession.selected_character = load(SaveGame.character_path(Network.it.me().character_id if Network.in_match() else "harry"))
	if Network.in_match() and Network.it.world_age == 0:
		# What the host still has from another day, or nothing.
		LevelSave.of_squad = Network.it.squad.duplicate(true)
		_own = _own_of(GameSession.character_id())


## From the last place on.
func _go_on(after_resume: Callable) -> void:
	if Network.in_match():
		_give_own(LevelSave.of_squad.states, _own)
	var goes_on := Network.in_match() and Network.it.world_age == 0
	saving.resume()
	after_resume.call()
	_begin_together()
	if goes_on:
		var place: String = LevelSave.of_squad.lantern
		var at: Array = LevelSave.of_squad.position
		Rescue.it.lantern = {"name": place, "at": Vector3(at[0], at[1], at[2]), "facing": LevelSave.of_squad.facing, "crouched": LevelSave.of_squad.crouched}
		_player.hud.show_message("The squad goes on from %s." % place)


## In a match: from here on the phones tell each other what happens.
func _begin_together() -> void:
	if not Network.in_match():
		return
	if LevelSave.of_squad:
		_player.move_and_collide(_player.global_basis * Team.PLACES[Network.it.me().slot])
	($Hunters as SharedHunters).begin()
	($Shared as SharedWorld).begin()


# ---------------------------------------------------------------- how far they are

## From here on. It waits until nobody is after him.
func checkpoint(place: String) -> void:
	_wants_save = place


## Alone into the save, in a match for the squad.
func write_down(place: String) -> void:
	_wants_save = ""
	if not Network.in_match():
		saving.save_at(place, floor_name())
		_player.wounds.deadly = _is_deadly_now()
	elif SharedWorld.leads():
		var by := standing()[0]
		SharedWorld.order(self, "reach", [place, saving.collect(place, floor_name(), by, by.crouched if by is Player else by.is_crouched())])


## The squad has got so far.
func reach(place: String, state: Dictionary) -> void:
	_wants_save = ""
	LevelSave.of_squad = SharedWorld._plain(state)
	_own = own_things()
	_player.wounds.deadly = _is_deadly_now()
	if SharedWorld.leads():
		# Whoever is not here today keeps what he had.
		var kept: Dictionary = Network.it.squad.get("own", {})
		Network.it.squad = LevelSave.of_squad.duplicate()
		Network.it.squad.own = kept
	SharedWorld.order(self, "keep_own", [GameSession.character_id(), _own])
	var at: Array = state.position
	Rescue.it.reach_lantern(place, Vector3(at[0], at[1], at[2]), state.facing, state.crouched)


## The host's phone writes down how far the squad is, with what everybody has of his own, to go on another day.
func keep_own(who: String, own: Dictionary) -> void:
	if not SharedWorld.leads() or not Network.in_match() or Network.it.squad.is_empty() or who not in Network.cast():
		return
	Network.it.squad.own[who] = own
	_player.hud.show_saved(SaveGame.write_squad(saving.map_id, Network.it.squad) == OK)


## What this survivor had of his own when the squad was last here. Who was not here then has a gun like the host's, if the
## squad had found them. There is only one axe: if whoever had it stays away today, the host has it.
func _own_of(who: String) -> Dictionary:
	var squad := Network.it.squad
	if squad.is_empty():
		return {}
	var all: Dictionary = squad.get("own", {})
	var mine: Dictionary = all[who].duplicate(true) if all.get(who) is Dictionary else {}
	mine.get_or_add("belt", [])
	mine.get_or_add("gun", _gun_of(squad.states))
	mine.get_or_add("lit", true)
	if Network.it.is_host():
		var here := GameSession.players.values().map(func(one: Dictionary) -> String: return one.character_id)
		for other: String in all:
			if other in here:
				continue
			var is_axe := func(one: Dictionary) -> bool: return one.kind == "axe"
			var his: Array = all[other].get("belt", [])
			mine.belt.append_array(his.filter(is_axe))
			all[other].belt = his.filter(func(one: Dictionary) -> bool: return not is_axe.call(one))
	return mine


# ---------------------------------------------------------------- the squad

## Nobody stands any more: all start again where the squad has been last.
func wake_all() -> void:
	Network.it.start_again()
	($Shared as SharedWorld).stop()
	($Hunters as SharedHunters).stop()
	_player.frozen = true
	await get_tree().create_timer(BLACK_AFTER, false, true).timeout
	_player.hud.show_black(true)
	await get_tree().create_timer(DEAD_FOR - BLACK_AFTER, false, true).timeout
	if LevelSave.of_squad:
		SaveGame.resuming = true
		LevelSave._was_caught = true
	get_tree().reload_current_scene()


## Who is on his feet: the player of this phone and his friends, whoever is nearest to this place first. Never empty.
func standing(at := Vector3.INF) -> Array[Node3D]:
	var all: Array[Node3D] = []
	if not _player.is_down():
		all.append(_player)
	for mate in Team.others():
		if not mate.is_down() and not mate.is_out():
			all.append(mate)
	if all.is_empty():
		all.append(_player)
	if at != Vector3.INF:
		all.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	return all


## Whom something at this place goes for.
func nearest(at: Vector3) -> Node3D:
	return standing(at)[0]


## Everybody who is still in the game is where this says so. Whoever is out comes along by himself.
func all_in(inside: Callable) -> bool:
	if not _player.is_down() or Rescue.it.state != Rescue.State.OUT:
		if not inside.call(_player.global_position):
			return false
	return Team.others().all(func(mate: Teammate) -> bool: return mate.is_out() or inside.call(mate.global_position))


## Somebody is.
func any_in(inside: Callable) -> bool:
	return standing().any(func(one: Node3D) -> bool: return inside.call(one.global_position))


static func id_of(one: Node3D) -> int:
	return (one as Teammate).peer if one is Teammate else Network.it.my_id() if Network.in_match() else 1


## He comes, or it does, on every phone, and is after this one. The host says so, or a player alone.
func bring(one: Hunter, at: Vector3, facing: float, after: Node3D, knows := true) -> void:
	SharedWorld.agree(self, "send_to", [str(get_path_to(one)), at, facing, id_of(after), knows])


func send_to(who: String, at: Vector3, facing: float, after: int, knows: bool) -> void:
	var one: Hunter = get_node(who)
	if one.is_gone_for_good() and one.has_method("stand_again"):
		one.call("stand_again")
	SharedHunters.hand(one, after)
	one.come(at, facing)
	if knows and not one.puppet:
		one.hear(_player.global_position, 120.0)


## He goes, on every phone.
func take_away(who: String) -> void:
	get_node(who).go_away()


func send_away(one: Hunter) -> void:
	SharedWorld.agree(self, "take_away", [str(get_path_to(one))])


## Somebody who is to be hunted next, by turns.
func next_one() -> Node3D:
	_turn += 1
	var all := standing()
	return all[_turn % all.size()]


## A sound from whoever is nearest to him. Only the phone that has him says so.
func tell_of(one: Hunter, carries: float) -> void:
	if not one.puppet:
		one.hear(nearest(one.global_position).global_position, carries)


## He goes on after whoever is nearest. That may be a friend: then he goes over to that phone.
func chase(one: Hunter) -> void:
	if one.puppet:
		return
	var him := nearest(one.global_position)
	if him is Player:
		one.chase()
	else:
		SharedHunters.it.pass_to(one, id_of(him))


## The player with this number: he, or a friend. Whoever has left is replaced by somebody who stands.
func whom(id: int) -> Node3D:
	if not Network.in_match() or id == Network.it.my_id():
		return _player
	var mate: Node3D = Team.it.mates.get(id)
	return mate if mate else standing()[0]


## How far away the nearest of them is, in m.
func how_near(at: Vector3) -> float:
	return nearest(at).global_position.distance_to(at)


static func is_low(one: Node3D) -> bool:
	return one.crouched if one is Player else (one as Teammate).is_crouched()


static func eye_of(one: Node3D) -> Vector3:
	return one.head.global_position if one is Player else one.global_position + Vector3.UP * (0.8 if is_low(one) else EYES)


## One of them could see somebody who stands there.
func sees(at: Vector3) -> bool:
	return standing().any(func(one: Node3D) -> bool:
		return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye_of(one), at + Vector3.UP, 1)).is_empty())


## And he looks there, roughly.
func is_looked_at(at: Vector3, wide: float) -> bool:
	return standing().any(func(one: Node3D) -> bool:
		var ahead: Vector3 = -(one.head as Node3D).global_basis.z if one is Player else -one.global_basis.z
		return ahead.angle_to(at - one.global_position) < wide \
				and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye_of(one), at + Vector3.UP, 1)).is_empty())


## Somebody has read this aloud.
func was_read(title: String) -> void:
	var note: CaseNote = get_node(title)
	_player.hud.show_message(note.says if note.says else "\"%s\"" % note.text.replace("\n", " "))
	note.read.emit()


## The body of this player here on the ground, and not in the middle of something.
func _stands_free() -> bool:
	if Network.in_match():
		return not standing()[0] is Player or not _player.is_down() and _player.is_on_floor() and not _player.is_floored()
	return not _player.frozen and _player.is_on_floor()


## For a scene that concerns all of them: whoever lies on the floor or is out is on his feet again.
func all_get_up() -> void:
	if Network.in_match() and Rescue.it.state != Rescue.State.UP:
		Rescue.it.come_back(global_transform)


## Back to the last save, or to the start if there is none.
func _on_died() -> void:
	if Network.in_match():
		await get_tree().create_timer(FALLS_FOR, false, true).timeout
		Rescue.it.fall(DOWN)
		return
	await get_tree().create_timer(BLACK_AFTER, false).timeout
	_player.hud.show_black(true)
	await get_tree().create_timer(DEAD_FOR - BLACK_AFTER, false).timeout
	if not saving.go_back():
		get_tree().reload_current_scene()
