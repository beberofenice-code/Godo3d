class_name TownPart
extends Node3D
## What the missions of Bagakay have in common, see scripts/bagakay/bagakay.gd: whom they bring in, how those find him, and
## things and places he can use.
##
## In co-op whatever he uses here is used on every phone, as in Craben: the host is asked first whether it can be used just
## now, and then is_me() says whose hand it was. What concerns only him, such as a screen, is `alone`. Clocks run on every
## phone, and once in a while the host says how they stand, see even() and be_even().

const MAN := preload("res://scenes/characters/townsman.tscn")
const WOMAN := preload("res://scenes/characters/townswoman.tscn")
const CALLS_EVERY := 2.5
## Orders of all missions. Each one adds its own in ORDERS.
const OF_ALL := ["used", "is_used", "be_even"]
## What is asked while it cannot be done again yet.
const RESTS := "..."
const NOT_ALL := "Somebody is missing. All of you have to be here."
const EVENS_EVERY := 0.7

@export var player: Player

var guests: Array[Infected] = []

var _uses: Dictionary[String, Use] = {}
var _until_call := 0.0
var _until_even := 0.0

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
	if not SharedWorld.leads():
		return
	var him := _level.next_one()
	var all := _level.standing()
	var best: Vector3 = from[0]
	var most := -INF
	for at: Vector3 in from:
		var far := INF
		for who in all:
			far = minf(far, at.distance_to(who.global_position))
		var worth := randf() * 4.0 - far * 0.1 - (60.0 if _level.sees(at) and far < 26.0 else 0.0) - (200.0 if far < 6.0 else 0.0)
		if alive().any(func(other: Infected) -> bool: return other != one and other.global_position.distance_to(at) < 1.3):
			worth -= 50.0
		if worth > most:
			most = worth
			best = at
	var way := him.global_position - best
	_level.bring(one, best, atan2(-way.x, -way.z), him)


## They do not lose him.
func call_all(delta: float) -> void:
	_until_call -= delta
	if _until_call > 0.0:
		return
	_until_call = CALLS_EVERY
	for one in alive():
		if not one.drinks:
			_level.tell_of(one, 120.0)


## Something he can use, and what that does. ask returns the prompt, or "".
class Use extends StaticBody3D:
	var part: TownPart
	var title := ""
	## The others need not know.
	var alone := false
	var ask := Callable()
	var does := Callable()

	func _physics_process(_delta: float) -> void:
		# Where nothing is asked just now, something behind it may be used.
		if Engine.get_physics_frames() % 6 == get_instance_id() % 6:
			collision_layer = LooseThings.REACH_LAYER if ask.call() else 0

	func get_prompt(_who: Player) -> String:
		return ask.call()

	func interact(who: Player) -> void:
		if not ask.call():
			return
		if alone:
			part._level.by = Bagakay.id_of(who)
			does.call()
		else:
			SharedWorld.order(part, "used", [title, Bagakay.id_of(who)])


## Somebody wants to use it. The host says whether that is possible just now, so that it happens everywhere or nowhere.
func used(title: String, who: int) -> void:
	if SharedWorld.leads() and _uses[title].ask.call() not in ["", RESTS]:
		SharedWorld.order(self, "is_used", [title, who])


func is_used(title: String, who: int) -> void:
	_level.by = who
	_uses[title].does.call()


## It was the player of this phone.
func is_me() -> bool:
	return _level.by == Bagakay.id_of(player)


## Who it was: he, or a friend.
func whose() -> Node3D:
	return _level.whom(_level.by)


## For him only.
func say_to_him(text: String) -> void:
	if is_me():
		player.hud.show_message(text)


## Alone nothing goes on while he cannot do anything. With friends it does.
func is_held_up() -> bool:
	return player.frozen and not Network.in_match()


## How the clocks of this mission stand, for the others.
func even() -> Array:
	return []


func be_even(_how: Array) -> void:
	pass


func even_out(delta: float) -> void:
	if not Network.in_match() or not SharedWorld.leads():
		return
	_until_even -= delta
	if _until_even <= 0.0:
		_until_even = EVENS_EVERY
		SharedWorld.tell(self, "be_even", [even()])


func _add_use(one: Use, title: String, ask: Callable, does: Callable) -> void:
	one.part = self
	one.title = title
	one.ask = ask
	one.does = does
	_uses[title] = one


## A box round this middle, so large, where he can do something.
func spot(at: Vector3, size: Vector3, title: String, ask: Callable, does: Callable) -> Use:
	var one := Use.new()
	_add_use(one, title, ask, does)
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
	_add_use(one, title, ask, does)
	return _level.thing(one, model, at, turn, reach, title, on_wall) as Use


func pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, true).timeout
