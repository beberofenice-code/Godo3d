class_name TownPart
extends Node3D
## What the missions of Bagakay have in common, see scripts/bagakay/bagakay.gd: whom they bring in, how those find him, and
## things and places he can use.

const MAN := preload("res://scenes/characters/townsman.tscn")
const WOMAN := preload("res://scenes/characters/townswoman.tscn")
const CALLS_EVERY := 2.5

@export var player: Player

var guests: Array[Infected] = []

var _until_call := 0.0

@onready var _level: Bagakay = get_parent()


func lay_out() -> void:
	pass


func after_resume() -> void:
	pass


## Nothing is saved meanwhile.
func is_fighting() -> bool:
	return false


## What comes next, or null if this part has nothing to say now.
func next_step() -> GoalKeeper.Step:
	return null


## Somebody who stands there from the start, and wakes when he comes. title: for the save.
func guest(title: String, at: Vector3, facing: float, walks: PackedVector3Array = [], is_here := true) -> Infected:
	var one: Infected = (MAN if guests.size() % 2 == 0 else WOMAN).instantiate()
	one.name = title
	one.player = player
	one.walks = walks if walks else PackedVector3Array([at])
	one.position = at
	one.rotation.y = facing
	add_child(one)
	if not is_here:
		one.go_away()
	guests.append(one)
	return one


func alive() -> Array[Infected]:
	return guests.filter(func(one: Infected) -> bool: return not one.away and not one.dead)


func all_dead() -> bool:
	return guests.all(func(one: Infected) -> bool: return one.dead)


## From one of these places, where he does not see them come.
func send(one: Infected, from: Array) -> void:
	var best: Vector3 = from[0]
	var most := -INF
	for at: Vector3 in from:
		var far := at.distance_to(player.global_position)
		var worth := randf() * 4.0 - far * 0.1 - (60.0 if _level.sees(at) and far < 26.0 else 0.0) - (200.0 if far < 6.0 else 0.0)
		if alive().any(func(other: Infected) -> bool: return other != one and other.global_position.distance_to(at) < 1.3):
			worth -= 50.0
		if worth > most:
			most = worth
			best = at
	var way := player.global_position - best
	one.come(best, atan2(-way.x, -way.z))
	one.hear(player.global_position, 120.0)


## They do not lose him.
func call_all(delta: float) -> void:
	_until_call -= delta
	if _until_call > 0.0:
		return
	_until_call = CALLS_EVERY
	for one in alive():
		if not one.drinks:
			one.hear(player.global_position, 120.0)


## Something he can use, and what that does. ask returns the prompt, or "".
class Use extends StaticBody3D:
	var ask := Callable()
	var does := Callable()

	func _physics_process(_delta: float) -> void:
		# Where nothing is asked just now, something behind it may be used.
		if Engine.get_physics_frames() % 6 == get_instance_id() % 6:
			collision_layer = LooseThings.REACH_LAYER if ask.call() else 0

	func get_prompt(_who: Player) -> String:
		return ask.call()

	func interact(_who: Player) -> void:
		if ask.call():
			does.call()


## A box round this middle, so large, where he can do something.
func spot(at: Vector3, size: Vector3, title: String, ask: Callable, does: Callable) -> Use:
	var one := Use.new()
	one.ask = ask
	one.does = does
	one.name = title
	one.collision_layer = 0
	one.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	one.add_child(shape)
	one.position = at
	add_child(one)
	return one


func use(model: String, at: Vector3, turn: float, reach: Vector3, title: String, ask: Callable, does: Callable, on_wall := false) -> Use:
	var one := Use.new()
	one.ask = ask
	one.does = does
	return _level.thing(one, model, at, turn, reach, title, on_wall) as Use


func pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, true).timeout
