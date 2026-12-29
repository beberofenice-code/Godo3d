class_name BagakayHiding
extends TownPart
## Where he can hide in Bagakay: under jeepneys and cars, and under beds, see scripts/hiding_place.gd. Whoever hunts him must
## have lost sight of him first. It may come and listen, but it finds nobody and does not stay.

const NOT_NOW := "Not now. It knows exactly where you are."
const HOW := "You can hide under there. Get out of sight first, then they do not find you."
const NEAR := 2.8
const EYE := 0.24

## Prompt, the middle on the ground, size, and where he crawls in.
const PLACES := [
	["Hide under the jeepney", Vector3(31.5, 0, -1.6), Vector3(2.3, 1.0, 3.6), Vector3(34.5, 0, -0.3)],
	["Hide under the car", Vector3(12.8, 0, -1.4), Vector3(3.6, 0.9, 1.9), Vector3(12.6, 0, 0.7)],
	["Hide under the jeepney", Vector3(-12.5, 0, 2.0), Vector3(3.6, 1.0, 2.2), Vector3(-12.2, 0, 0.0)],
	["Hide under the car", Vector3(-36.5, 0, 1.6), Vector3(3.6, 0.9, 1.9), Vector3(-36.2, 0, -0.5)],
	["Hide under the car", Vector3(24.4, 0, -22), Vector3(1.9, 0.9, 3.6), Vector3(22.5, 0, -22.4)],
	["Hide under the car", Vector3(-24.6, 0, 20), Vector3(1.9, 0.9, 3.6), Vector3(-22.6, 0, 20.2)],
	["Hide under the car", Vector3(21.6, 0, 14), Vector3(1.9, 0.9, 3.6), Vector3(23.6, 0, 14.2)],
	["Hide under the jeepney", Vector3(10.5, 0, 33.8), Vector3(3.8, 1.0, 2.2), Vector3(10.3, 0, 31.8)],
	["Hide under the bed", Vector3(1.7, 0, 17.9), Vector3(1.5, 0.86, 2.2), Vector3(0.1, 0, 18.4)],
]
const COMES_AFTER := 1.2
const COMES_FROM := 15.0
const BLOCKS := 2.6
const BLOCKS_FOR := 7.0

var places: Array[HidingPlace] = []
var was_told := false

var _in_for := 0.0
var _has_come := false
var _stands := {}


func lay_out() -> void:
	for place: Array in PLACES:
		var one := HidingPlace.new()
		one.prompt = place[0]
		one.eye = EYE
		one.collision_layer = LooseThings.REACH_LAYER
		one.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var out: Vector3 = place[3] - place[1]
		var turn := atan2(-out.x, -out.z)
		# For his hand: a box before the side he crawls in from.
		box.size = Vector3(1.9, place[2].y, 0.6)
		shape.shape = box
		one.add_child(shape)
		add_child(one)
		one.position = place[1] + Vector3.UP * place[2].y / 2.0
		shape.position = out - out.normalized() * 0.85
		shape.rotation.y = turn
		one.inside = _mark(one, place[1] + out.normalized() * maxf(0.0, out.length() - 1.5) + Vector3.UP * 0.02, turn)
		one.outside = _mark(one, place[3] + Vector3.UP * 0.02, turn)
		one.why_not = func() -> String: return NOT_NOW if _level.is_held() else ""
		places.append(one)


func _mark(of: Node3D, at: Vector3, turn: float) -> Node3D:
	var one := Node3D.new()
	of.add_child(one)
	one.global_position = at
	one.rotation.y = turn
	return one


func _physics_process(delta: float) -> void:
	if player.hidden_in == null:
		_in_for = 0.0
		_has_come = false
		_stands.clear()
		if not was_told and not player.frozen and player.hud.is_silent() and _level.is_quiet():
			for one in places:
				if one.outside.global_position.distance_to(player.global_position) < NEAR:
					was_told = true
					player.hud.show_message(HOW)
		return
	_in_for += delta
	if not _has_come and _in_for > COMES_AFTER:
		_has_come = true
		var near := _about().filter(func(one: Hunter) -> bool: return not (one as Sleepless).drinks and one.global_position.distance_to(player.global_position) < COMES_FROM)
		near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
		if near:
			near[0].listen_at(player.hidden_in)
	# Nobody stays in front of it for good.
	var out := player.hidden_in.outside.global_position
	for one: Hunter in _about():
		if one.global_position.distance_to(out) > BLOCKS:
			_stands.erase(one)
			continue
		_stands[one] = _stands.get(one, 0.0) + delta
		if _stands[one] > BLOCKS_FOR:
			_stands[one] = 0.0
			one.lure([_elsewhere(out)] as Array[Vector3])


func _about() -> Array:
	return get_tree().get_nodes_in_group("hunters").filter(func(one: Hunter) -> bool: return not (one.away or one.still))


func _elsewhere(from: Vector3) -> Vector3:
	var all := Bagakay.CORNERS.duplicate()
	all.sort_custom(func(a: Vector3, b: Vector3) -> bool: return absf(a.distance_to(from) - 17.0) < absf(b.distance_to(from) - 17.0))
	return all[randi() % 3]


func save_state() -> Dictionary:
	return {"told": was_told}


func load_state(state: Dictionary) -> void:
	was_told = state.told
