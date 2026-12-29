class_name CrabenPart
extends Node3D
## What missions 8 to 20 of Craben have in common: whom they bring in, and how those find Harry.
##
## In co-op whatever he uses here is used on every phone: use() and spot() ask the host first whether it can be used just now,
## and then `by` says whose hand it was. What concerns only him, such as a screen, is `alone`.

const UP := 4.0
const TOP := 8.0
const DOWN := -4.0
## Orders of all missions. Each one adds its own in ORDERS.
const OF_ALL := ["used", "is_used", "wake"]
const NOT_ALL := "Somebody is missing. All of you have to be here."
const CALLS_EVERY := 2.5
const SLEEPLESS := preload("res://scenes/characters/sleepless.tscn")
const DRAGGER := preload("res://scenes/characters/dragger.tscn")
const SPILL := preload("res://scenes/characters/spill.tscn")
const KETTLE := preload("res://scenes/characters/kettle.tscn")

@export var player: Player

var guests: Array[Hunter] = []
## Who has used what is_used() is about.
var by := 1

var _uses: Dictionary[String, Use] = {}

var _until_call := 0.0

@onready var _level: Craben = get_parent()


func lay_out() -> void:
	pass


## Nothing is saved meanwhile.
func is_fighting() -> bool:
	return false


## May he hide now? Not from a boss, and not while he has to hold out. Where many small ones are after him he may.
func lets_hide() -> bool:
	return not is_fighting()


## Somebody who is not here yet. His name is for the save.
func guest(scene: PackedScene, title: String) -> Hunter:
	var one: Hunter = scene.instantiate()
	one.name = title
	one.player = player
	add_child(one)
	one.go_away()
	if one.has_signal("died"):
		one.connect("died", _on_guest_died)
	guests.append(one)
	return one


func _on_guest_died() -> void:
	pass


func alive() -> Array[Hunter]:
	return guests.filter(func(one: Hunter) -> bool: return not one.away and not one.dead)


func all_dead() -> bool:
	return guests.all(func(one: Hunter) -> bool: return one.dead)


func sees(at: Vector3) -> bool:
	return _level.sees(at)


## From one of these places, where he does not see them come.
func send(one: Hunter, from: Array) -> void:
	if not SharedWorld.leads():
		return
	var him := _level.next_one()
	var all := _level.standing()
	var best: Vector3 = from[0]
	var most := -INF
	for at: Vector3 in from:
		var worth := at.distance_to(him.global_position) * 0.2 - (100.0 if sees(at) else 0.0)
		if all.any(func(who: Node3D) -> bool: return at.distance_to(who.global_position) < 3.5):
			worth -= 200.0
		if alive().any(func(other: Hunter) -> bool: return other != one and other.global_position.distance_to(at) < 1.3):
			worth -= 50.0
		if worth > most:
			most = worth
			best = at
	var way := him.global_position - best
	_level.bring(one, best, atan2(-way.x, -way.z), him)


## Out from under something, after this one.
func wake(which: int, who: int) -> void:
	var one: Dragger = guests[which]
	if one.is_lurking():
		SharedHunters.hand(one, who)
		one.come_out()


func call_out(which: int) -> void:
	SharedWorld.agree(self, "wake", [which, Craben.id_of(_level.nearest(guests[which].global_position))])


## From now on they come and go through these doors. Until then they stay locked for them as for Harry.
func let_through(titles: Array[String], on_top := false) -> void:
	for title in titles:
		(_level.door_top(title) if on_top else _level.door_up(title)).unlock()


## They do not lose him. Those who still drink are left out.
func call_all(delta: float) -> void:
	_until_call -= delta
	if _until_call > 0.0:
		return
	_until_call = CALLS_EVERY
	for one in alive():
		if one is Dragger and one.is_lurking() or one is Sleepless and one.drinks:
			continue
		_level.tell_of(one, 120.0)


func pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, true).timeout


## Something for the eyes, from tools/craben/build_late_props.gd.
func show_thing(model: String, at: Vector3, turn := 0.0) -> MeshInstance3D:
	var one := MeshInstance3D.new()
	one.mesh = load("res://assets/craben/%s.res" % model)
	one.material_override = preload("res://assets/craben/loose.tres")
	one.layers = LooseThings.LAYER
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	one.position = at
	one.rotation.y = deg_to_rad(turn)
	add_child(one)
	return one


## Words on something, as on a page.
func words(on: Node3D, text: String, at: Vector3, turned: Basis, size: float, color := Color("23180f")) -> Label3D:
	var one := Label3D.new()
	one.font = preload("res://assets/menu/fonts/barlow_condensed_600.woff2")
	one.font_size = 40
	one.outline_size = 0
	one.pixel_size = size / 40.0
	one.modulate = color
	one.shaded = true
	one.text = text
	one.layers = 4
	one.visibility_range_end = 9.0
	one.transform = Transform3D(turned, at)
	on.add_child(one)
	return one


## Something he can use, and what that does. ask returns the prompt.
class Use extends StaticBody3D:
	var part: CrabenPart
	var title := ""
	## The others need not know.
	var alone := false
	var ask := Callable()
	var does := Callable()
	## Where nothing is asked just now, something behind it may be used, see spot().
	var gives_way := false

	func _physics_process(_delta: float) -> void:
		if gives_way and Engine.get_physics_frames() % 6 == get_instance_id() % 6:
			collision_layer = LooseThings.REACH_LAYER if ask.call() else 0

	func get_prompt(_who: Player) -> String:
		return ask.call()

	func interact(who: Player) -> void:
		if not ask.call():
			return
		if alone:
			part.by = Craben.id_of(who)
			does.call()
		else:
			SharedWorld.order(part, "used", [title, Craben.id_of(who)])


## Somebody wants to use it. The host says whether that is possible just now, so that it happens everywhere or nowhere.
func used(title: String, who: int) -> void:
	if SharedWorld.leads() and _uses[title].ask.call():
		SharedWorld.order(self, "is_used", [title, who])


func is_used(title: String, who: int) -> void:
	by = who
	_uses[title].does.call()


## It was the player of this phone.
func is_me() -> bool:
	return by == Craben.id_of(player)


## For him only.
func say_to_him(text: String) -> void:
	if is_me():
		player.hud.show_message(text)


func use(model: String, at: Vector3, turn: float, reach: Vector3, title: String, ask: Callable, does: Callable, on_wall := false) -> Use:
	var one := Use.new()
	one.ask = ask
	one.does = does
	_add_use(one, title)
	one.set_physics_process(false)
	return _level.thing(one, model, at, turn, reach, title, on_wall) as Use


## Like use(), for something that stands there anyway: a box round this middle, so large.
func spot(at: Vector3, size: Vector3, title: String, ask: Callable, does: Callable) -> Use:
	var one := Use.new()
	one.ask = ask
	one.does = does
	one.name = title
	_add_use(one, title)
	one.gives_way = true
	one.collision_layer = LooseThings.REACH_LAYER
	one.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	one.add_child(shape)
	one.position = at
	add_child(one)
	return one


func _add_use(one: Use, title: String) -> void:
	one.part = self
	one.title = title
	_uses[title] = one


## The lamps of the building do not light what a script puts there. Without this large things hang there black.
func shine(one: Node, much := 0.6) -> void:
	for mesh: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false) + ([one] if one is MeshInstance3D else []):
		var paint: ShaderMaterial = mesh.material_override.duplicate()
		paint.set_shader_parameter("shines", much)
		mesh.material_override = paint


## Written down now, and not only when nobody is after him: between two parts of a fight.
func save_now(place: String) -> void:
	_level.write_down(place)
