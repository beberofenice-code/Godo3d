class_name CrabenHiding
extends CrabenPart
## Where Harry can hide, on all four floors: under beds, and in steel lockers (scripts/hiding_place.gd). HidingPlaces says
## where, tools/craben/hiding.py finds it. Who hunts him must have lost sight of him first. One of them may come up to it,
## breathe and listen. Nobody finds him, and nobody stays in front of it for good.
## Not from the bosses, and not where he has to hold out for a time.

const LOCKER := preload("res://scenes/props/locker.tscn")
const PAINT := preload("res://assets/craben/loose.tres")
## How much the lockers shine by themselves: the lamps are painted into the building only.
const SHINES := 0.16
const UNDER := 0.24
const UNDER_BUNK := 0.20
const TALL := 1.94
## The handle layer: only his hand feels it, nobody walks against it.
const FOR_HANDS := 8
const OVER := 0.03

const NOT_NOW := "Not now. It knows exactly where you are."
const HELD := "Something holds you."
const HOW := "You can hide in there. Get out of sight first, then they do not find you."
const NEAR := 2.6

## So long after he is in, one of them comes, if it is this near, in s and m.
const COMES_AFTER := 1.2
const COMES_FROM := 15.0
## Whoever stands this near to the way out for so long goes elsewhere, in m and s, and so far.
const BLOCKS := 2.4
const BLOCKS_FOR := 7.5
const GOES := Vector2(7.0, 26.0)

var places: Array[HidingPlace] = []
var was_told := false

var _in_for := 0.0
var _has_come := false
var _stands := {}


func lay_out() -> void:
	for place: Array in HidingPlaces.ALL:
		if place[0] == "locker":
			_add_locker(place)
		else:
			_add_bed(place)
	for one in places:
		one.why_not = why_not


## Only what is solid of a locker, for tools/craben/bake_navigation.gd.
static func solid(place: Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(place[2].x, TALL, place[2].y) if absf(place[3].x - place[1].x) < 0.1 else Vector3(place[2].y, TALL, place[2].x)
	shape.shape = box
	body.add_child(shape)
	body.position = place[1] + Vector3.UP * TALL / 2.0
	return body


func _add_locker(place: Array) -> void:
	var locker: Node3D = LOCKER.instantiate()
	add_child(locker)
	var out: Vector3 = place[3] - place[1]
	locker.position = place[1]
	locker.rotation.y = atan2(out.x, out.z)
	for title: String in ["Body", "Left", "Right"]:
		var part: MeshInstance3D = locker.get_node(title)
		var paint: StandardMaterial3D = part.material_override.duplicate()
		paint.emission_enabled = true
		paint.emission = Color(0.42, 0.47, 0.44)
		paint.emission_energy_multiplier = SHINES
		paint.emission_texture = paint.albedo_texture
		paint.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		part.material_override = paint
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	places.append(locker.get_node("Hiding"))


func _add_bed(place: Array) -> void:
	var one := HidingPlace.new()
	one.prompt = "Hide under the bed"
	one.eye = UNDER_BUNK if place[0] == "bunk" else UNDER
	one.collision_layer = FOR_HANDS
	one.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var high := 1.84 if place[0] == "bunk" else 0.86
	box.size = Vector3(place[2].x + 2.0 * OVER, high, place[2].y + 2.0 * OVER)
	shape.shape = box
	one.add_child(shape)
	add_child(one)
	one.position = place[1] + Vector3.UP * high / 2.0
	var out: Vector3 = (place[3] - place[1]) * Vector3(1, 0, 1)
	var turn := atan2(-out.x, -out.z)
	one.inside = _mark(one, place[1] + out.normalized() * maxf(0.0, out.length() - 1.15) + Vector3.UP * 0.02, turn)
	one.outside = _mark(one, place[3] + Vector3.UP * 0.02, turn)
	places.append(one)


func _mark(of: Node3D, at: Vector3, turn: float) -> Node3D:
	var one := Node3D.new()
	of.add_child(one)
	one.global_position = at
	one.rotation.y = turn
	return one


## Why he may not hide now.
func why_not() -> String:
	if player.clutched > 0.0 or player.is_floored():
		return HELD
	return NOT_NOW if _level.is_hunt() else ""


func _physics_process(delta: float) -> void:
	if player.hidden_in == null:
		_in_for = 0.0
		_has_come = false
		_stands.clear()
		if not was_told:
			_tell()
		return
	_in_for += delta
	if not _has_come and _in_for > COMES_AFTER:
		_has_come = true
		_send_one()
	_clear_the_way(delta)


func _tell() -> void:
	if player.frozen or not player.hud.is_silent() or not _level.is_quiet():
		return
	for one in places:
		if one.global_position.distance_to(player.global_position) < NEAR and one.outside.global_position.distance_to(player.global_position) < NEAR:
			was_told = true
			player.hud.show_message(HOW)
			return


## The nearest one that is up and about, and does not know where he is.
func _send_one() -> void:
	var nearest: Hunter = null
	for one: Hunter in _about():
		if one is Sleepless and one.drinks:
			continue
		var far := one.global_position.distance_to(player.global_position)
		if far < COMES_FROM and (nearest == null or far < nearest.global_position.distance_to(player.global_position)):
			nearest = one
	if nearest:
		nearest.listen_at(player.hidden_in)


func _clear_the_way(delta: float) -> void:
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
	return get_tree().get_nodes_in_group("hunters").filter(func(one: Hunter) -> bool:
		return not (one.away or one.asleep or one.still or one.holds) and absf(one.global_position.y - player.global_position.y) < 1.8)


## In front of another hiding place on this floor, not too near and not too far, as they walk.
func _elsewhere(from: Vector3) -> Vector3:
	var map := get_world_3d().navigation_map
	var best := from
	var score := INF
	for one in places:
		var there := one.outside.global_position
		if absf(there.y - from.y) > 1.0 or one == player.hidden_in:
			continue
		var path := NavigationServer3D.map_get_path(map, from, there, true)
		if path.is_empty() or path[-1].distance_to(there) > 0.8:
			continue
		var long := 0.0
		for i in range(1, path.size()):
			long += path[i].distance_to(path[i - 1])
		var off := absf(clampf(long, GOES.x, GOES.y) - long) + randf()
		if off < score:
			score = off
			best = there
	return best


func save_state() -> Dictionary:
	return {"told": was_told}


func load_state(state: Dictionary) -> void:
	was_told = state.told
