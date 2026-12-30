class_name LooseThings
extends Node3D
## The knives, pipes, bottles and dishes of the hospital: those that lie about, and those that fly. What is thrown and does
## not break lies where it fell, and can be taken again. All of it is saved with the level.
##
## In co-op everybody carries his own, but what lies there is there for all: who takes it first has it. The phone of the one
## who throws says where it ends.

const ORDERS := ["fly", "land", "shatter", "hand_out", "shot_there", "storm_there"]

const FALLS := 11.0
## Off a wall or the floor, a part of the speed is left. Slower than this, in m/s, it lies still.
const BOUNCES := 0.34
const LIES_BELOW := 1.6
const LONGEST := 4.0
const LOST_BELOW := -9.0
## How near it must pass one of them, in m.
const HITS_WITHIN := 0.42
## Turns per second.
const SPINS := 2.6
const LAYER := 4
## The interact ray meets this, and nobody bumps into it.
const REACH_LAYER := 8
const REACH := Vector3(0.34, 0.2, 0.34)
const SEEN_TO := 16.0
const LOOK := preload("res://assets/loose.gdshader")

const SOUNDS := {
	"glass": preload("res://assets/sounds/glass_break.wav"),
	"clink": preload("res://assets/sounds/blade_clink.wav"),
	"dish": preload("res://assets/sounds/dish_clang.wav"),
	"pipe": preload("res://assets/sounds/pipe_drop.wav"),
	"hit": preload("res://assets/sounds/hit.wav"),
}
## What it sounds like when it falls.
const LANDS := {"knife": "clink", "dish": "dish", "pipe": "pipe", "bottle": "glass", "fire": "glass"}

## Kind, where it lies, and which way it is turned, in degrees. Found with the ray of tools/place_arms.gd.
const PLACES := [
	["dish", Vector3(33.4, 0.63, -14.5), 0.0],
	["bottle", Vector3(26.8, 1.1, -17.2), 0.0],
	["pipe", Vector3(25.2, 0.0, -11.4), 70.0],
	["bottle", Vector3(14.9, 0.85, -9.2), 0.0],
	["bottle", Vector3(1.2, 1.1, -6.35), 0.0],
	["bottle", Vector3(-17.6, 0.52, -10.0), 0.0],
	["bottle", Vector3(-12.2, 0.5, -3.6), 0.0],
	["bottle", Vector3(-29.2, 0.96, -8.6), 0.0],
	["dish", Vector3(-31.3, 0.78, -11.35), 0.0],
	["knife", Vector3(-19.7, 0.9, -27.45), 25.0],
	["knife", Vector3(-11.75, 0.9, -24.45), 100.0],
	["bottle", Vector3(-19.8, 0.74, -21.4), 0.0],
	["pipe", Vector3(2.4, 0.0, -16.9), 60.0],
	["pipe", Vector3(-22.6, -4.0, -8.4), 80.0],
	["pipe", Vector3(11.4, -4.0, -6.2), 30.0],
	["knife", Vector3(37.9, -3.12, -3.5), 60.0],
	["dish", Vector3(37.3, -3.1, -1.3), 0.0],
	["bottle", Vector3(28.4, 4.78, -15.4), 0.0],
	["dish", Vector3(16.0, 4.72, -14.9), 0.0],
	["knife", Vector3(27.17, 4.835, -6.42), 95.0],
	["pipe", Vector3(-8.6, 4.85, -7.8), 90.0],
	["bottle", Vector3(2.7, 4.44, -3.8), 0.0],
	["dish", Vector3(-13.2, 4.55, -11.4), 0.0],
	["pipe", Vector3(6.6, 8.0, -9.0), 20.0],
	["knife", Vector3(22.65, 9.065, -8.3), 75.0],
	["dish", Vector3(22.1, 9.03, -8.0), 0.0],
	["bottle", Vector3(-27.6, 8.45, -8.0), 0.0],
	["pipe", Vector3(-18.6, 8.0, -9.0), 100.0],
]

static var it: LooseThings

## Set by a level with other places, before this node wakes up.
var places := PLACES
## What splashes when one of them is hit.
var drops := Color("2a0606")

@export var player: Player

## Lying about: id -> Lying
var lying: Dictionary[String, Lying] = {}

var _flying: Array[Flying] = []
var _count := 0
var _material := ShaderMaterial.new()
var _players: Array[AudioStreamPlayer3D] = []
var _next := 0
var _drops: CPUParticles3D
var _shards: CPUParticles3D


class Lying extends StaticBody3D:
	var id := ""
	var kind := ""
	var left := 0

	func get_prompt(who: Player) -> String:
		return Arms.KINDS[kind].take if who.fight.has_room() else "You cannot carry more to fight with"

	func interact(who: Player) -> void:
		if who.fight.has_room():
			Settings.buzz(30)
			SharedWorld.order(get_parent(), "hand_out", [id, Network.it.my_id()])


class Flying extends MeshInstance3D:
	var id := ""
	var kind := ""
	var left := 0
	var speed := Vector3.ZERO
	var since := 0.0
	var turns := Vector3.RIGHT
	## Thrown on this phone: it says where it ends.
	var mine := true
	var touched := false


func _enter_tree() -> void:
	it = self


func _exit_tree() -> void:
	if it == self:
		it = null


func _ready() -> void:
	_material.shader = LOOK
	for i in 4:
		var one := AudioStreamPlayer3D.new()
		one.bus = &"SFX"
		one.unit_size = 6.0
		one.max_distance = 40.0
		add_child(one)
		_players.append(one)
	_drops = _sprinkle(drops, Vector3(0.028, 0.028, 0.028), 10, 1.9)
	_shards = _sprinkle(Color("7a5a30"), Vector3(0.03, 0.006, 0.02), 14, 3.2)
	for i in places.size():
		var place: Array = places[i]
		_lay("p%d" % i, place[0], Arms.KINDS[place[0]].left, place[1], deg_to_rad(place[2]), place[3] if place.size() > 3 else REACH)


## What WarmUp shows once.
func pieces() -> Array[GeometryInstance3D]:
	var all: Array[GeometryInstance3D] = [_drops, _shards]
	for one: Lying in lying.values().slice(0, 1):
		all.append(one.get_child(1))
	return all


# ---------------------------------------------------------------- lying about

func _lay(id: String, kind: String, left: int, at: Vector3, turn: float, reach := REACH) -> void:
	var one := Lying.new()
	one.id = id
	one.kind = kind
	one.left = left
	one.collision_layer = REACH_LAYER
	one.collision_mask = 0
	one.position = at
	one.rotation.y = turn
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = reach
	shape.shape = box
	shape.position.y = reach.y / 2.0
	one.add_child(shape)
	var mesh := MeshInstance3D.new()
	mesh.mesh = Arms.mesh_of(kind)
	mesh.transform = _flat(kind)
	_dress(mesh)
	one.add_child(mesh)
	add_child(one)
	lying[id] = one


## On its side, on the floor.
func _flat(kind: String) -> Transform3D:
	var bounds := Arms.mesh_of(kind).get_aabb()
	# Its long side is up in its own file. The dish lies on its bottom, a bottle stands.
	var basis := Basis.IDENTITY
	match kind:
		"bottle", "fire":
			basis = Basis(Vector3.RIGHT, PI)
		"dish":
			basis = Basis(Vector3.BACK, PI / 2.0)
		"knife":
			basis = Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, PI / 2.0)
		_:
			basis = Basis(Vector3.RIGHT, PI / 2.0)
	var turned := Transform3D(basis) * bounds
	return Transform3D(basis, Vector3(-turned.get_center().x, -turned.position.y, -turned.get_center().z))


func _dress(mesh: MeshInstance3D) -> void:
	mesh.material_override = _material
	mesh.layers = LAYER
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.visibility_range_end = SEEN_TO


## Who took it first has it.
func hand_out(id: String, who: int) -> void:
	if not lying.has(id):
		return
	var one := lying[id]
	lying.erase(id)
	if who == Network.it.my_id():
		player.fight.take(one.kind, one.left)
	one.queue_free()


# ---------------------------------------------------------------- in the air

func throw(kind: String, left: int, from: Vector3, speed: Vector3) -> void:
	_count += 1
	SharedWorld.order(self, "fly", ["%d_%d" % [Network.it.my_id(), _count], kind, left, from, speed, Network.it.my_id()])


func fly(id: String, kind: String, left: int, from: Vector3, speed: Vector3, who: int) -> void:
	var one := Flying.new()
	one.id = id
	one.kind = kind
	one.left = left
	one.speed = speed
	one.mine = who == Network.it.my_id()
	one.mesh = Arms.mesh_of(kind)
	one.turns = speed.cross(Vector3.UP).normalized() * -1.0
	_dress(one)
	add_child(one)
	one.global_position = from
	one.global_basis = Basis(Vector3.UP, atan2(-speed.x, -speed.z))
	_flying.append(one)


func _physics_process(delta: float) -> void:
	for one: Flying in _flying.duplicate():
		_move(one, delta)


func _move(one: Flying, delta: float) -> void:
	one.since += delta
	one.speed.y -= FALLS * delta
	var from := one.global_position
	var to := from + one.speed * delta
	one.global_basis = Basis(one.turns, -TAU * SPINS * delta) * one.global_basis
	if one.mine and not one.touched:
		for hunter: Hunter in get_tree().get_nodes_in_group("hunters"):
			if hunter.can_be_hurt() and hunter.passes_by(from, to) < HITS_WITHIN:
				_hit(one, hunter)
				return
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	if hit.is_empty():
		one.global_position = to
		if to.y < LOST_BELOW or one.since > LONGEST:
			_end(one, to)
		return
	one.global_position = hit.position + hit.normal * 0.03
	if one.kind == "bottle" or one.kind == "fire":
		if one.mine:
			heard(one.global_position, Arms.KINDS[one.kind].loud)
		_break(one)
		return
	if not one.touched and one.mine:
		heard(one.global_position, Arms.KINDS[one.kind].loud)
	if one.speed.length() > LIES_BELOW:
		sound(LANDS[one.kind], one.global_position, 0.0 if not one.touched else -8.0)
	one.touched = true
	one.speed = one.speed.bounce(hit.normal) * BOUNCES
	if one.speed.length() < LIES_BELOW and hit.normal.y > 0.7:
		_end(one, hit.position)


func _hit(one: Flying, hunter: Hunter) -> void:
	var at := one.global_position
	var info: Dictionary = Arms.KINDS[one.kind]
	var way := one.speed.normalized()
	hunter.hurt(info.thrown_hurts * (Fight.HOME if hunter.hits_home(at - way, way) else 1.0), at - one.speed)
	burst(at, false)
	sound("hit", at)
	Settings.buzz(60)
	heard(at, info.loud, hunter)
	player.fight.has_hit(hunter)
	one.touched = true
	if info.left:
		one.left -= 1
		if one.left <= 0:
			_break(one)
			return
	# It falls down before it.
	one.speed = -one.speed * 0.12


## It lies here now. On the phones of the others it is gone until they are told.
func _end(one: Flying, at: Vector3) -> void:
	_forget(one)
	if one.mine:
		SharedWorld.order(self, "land", [one.id, one.kind, one.left, at, one.global_rotation.y])


func land(id: String, kind: String, left: int, at: Vector3, turn: float) -> void:
	if at.y > LOST_BELOW:
		_lay(id, kind, left, at, turn)


func _break(one: Flying) -> void:
	_forget(one)
	if one.mine:
		SharedWorld.order(self, "shatter", [one.kind, one.global_position])


func shatter(kind: String, at: Vector3) -> void:
	if kind == "bottle" or kind == "fire":
		burst(at, true)
	sound("glass" if kind == "bottle" or kind == "fire" else "clink", at)
	if kind == "fire":
		Flames.light(self, player, at)


func _forget(one: Flying) -> void:
	_flying.erase(one)
	one.queue_free()


## All of them hear it, but not the one it hit.
func heard(at: Vector3, carries: float, but: Hunter = null) -> void:
	for hunter: Hunter in get_tree().get_nodes_in_group("hunters"):
		if hunter != but:
			hunter.hear(at, carries)


# ---------------------------------------------------------------- what is seen and heard of it

func sound(which: String, at: Vector3, louder := 0.0) -> void:
	var one := _players[_next]
	_next = (_next + 1) % _players.size()
	one.stream = SOUNDS[which]
	one.volume_db = louder
	one.pitch_scale = randf_range(0.92, 1.08)
	one.global_position = at
	one.play()


## Dark drops, or splinters of glass.
func burst(at: Vector3, glass: bool) -> void:
	var some := _shards if glass else _drops
	some.global_position = at
	some.restart()


func _sprinkle(color: Color, size: Vector3, count: int, speed: float) -> CPUParticles3D:
	var some := CPUParticles3D.new()
	some.emitting = false
	some.one_shot = true
	some.explosiveness = 1.0
	some.amount = count
	some.lifetime = 0.7
	some.direction = Vector3.UP
	some.spread = 75.0
	some.gravity = Vector3(0, -FALLS, 0)
	some.initial_velocity_min = speed * 0.4
	some.initial_velocity_max = speed
	some.angular_velocity_max = 500.0
	some.scale_amount_min = 0.5
	some.scale_amount_max = 1.3
	var box := BoxMesh.new()
	box.size = size
	some.mesh = box
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	some.material_override = paint
	some.layers = LAYER
	some.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(some)
	return some


# ---------------------------------------------------------------- saved

func save_state() -> Dictionary:
	var all := []
	for id in lying:
		var one := lying[id]
		all.append([id, one.kind, one.left, one.position.x, one.position.y, one.position.z, one.rotation.y])
	return {"belt": player.fight.to_save(), "things": all}


func load_state(state: Dictionary) -> void:
	for id in lying:
		lying[id].queue_free()
	lying.clear()
	for one: Array in state.things:
		if Arms.KINDS.has(one[1]):
			_lay(one[0], one[1], int(one[2]), Vector3(one[3], one[4], one[5]), one[6])
	player.fight.carry(state.belt)


## Orders keep it the same for everybody in co-op.
func shared_state() -> Dictionary:
	return {}


## The same with the lightning gun of Bagakay.
func storm_there(from: Vector3, to: Vector3, big: bool) -> void:
	if StormEffects.it == null:
		return
	StormEffects.it.bolt(from, to, 0.7 if big else 0.30)
	StormEffects.it.spark(to)
	if big:
		StormEffects.it.ring(to, 0.8)
	Sounds.at(self, "storm_big" if big else "storm_bolt", to_local(from), 0.0, 60.0)


## A friend has fired there: it bangs and flashes for a moment.
func shot_there(sound: String, at: Vector3) -> void:
	if not sound in ["gunshot", "shotgun"]:
		return
	Sounds.at(self, sound, to_local(at), 2.0, 60.0)
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.8, 0.5)
	flash.light_energy = 3.0
	flash.omni_range = 7.0
	add_child(flash)
	flash.global_position = at
	create_tween().tween_property(flash, "light_energy", 0.0, 0.12)
	get_tree().create_timer(0.15).timeout.connect(flash.queue_free)
