class_name Revolver
extends Node
## The revolver of the guard, sheet 08_fighting: six bullets, and he loads it by himself when it is empty. It has a button of
## its own, so that the pipe stays at hand. One bullet is as good as two blows, but the whole floor hears it.
## From mission 17 on he also has the shotgun of the director. It hangs on the same button: as soon as one of them stands
## before him and near, it is in his hands instead.

const KIND := "revolver"
const SHOTGUN := "shotgun"
const HOLDS := 6
const HURTS := 5.0
const FAR := 40.0
const LOUD := 45.0
const REST := 0.55
## A tap that comes too early fires as soon as he can, if it is not older than this, in s.
const REMEMBERS := 0.4
const LOADS := 2.0
## Out of his hand again after so many s.
const STAYS_OUT := 5.0
## He looks this near to one of them: then the bullet goes there, up to so far, in m.
const HELPS := deg_to_rad(6.0)
const HELPS_TO := 20.0
const FLASH := 0.07

const BARRELS := 2
## All of it at once, but only so near, in m, and into all who stand so near together before him.
const BLAST := 10.0
const NEAR := 5.0
const NEAR_WIDE := deg_to_rad(16.0)
const BLAST_LOUD := 60.0
const BLAST_REST := 0.9
const BLAST_LOADS := 1.7
const MUZZLE := Vector3(0.10, -0.10, -0.75)
const SHINE := preload("res://assets/characters/sleepless/halo.gdshader")

var loaded := HOLDS
var spare := 0
var has_shotgun := false
var shells := 0
var spare_shells := 0
## The shotgun is in his hands now, or would be.
var is_near := false

var _rest := 0.0
var _asked := 0.0
var _loads := 0.0
var _loads_shells := false
var _out := STAYS_OUT
var _flashes := 0.0
var _light := OmniLight3D.new()
var _shine := MeshInstance3D.new()

@onready var _player: Player = get_parent()


func _ready() -> void:
	name = "Revolver"
	_light.light_color = Color(1.0, 0.78, 0.45)
	_light.light_energy = 3.5
	_light.omni_range = 9.0
	_light.shadow_enabled = false
	var quad := QuadMesh.new()
	quad.size = Vector2(0.42, 0.42)
	_shine.mesh = quad
	var paint := ShaderMaterial.new()
	paint.shader = SHINE
	paint.set_shader_parameter("bright", 3.0)
	_shine.material_override = paint
	_shine.layers = SurvivorBody.OWN_LAYER
	var eyes := _player.get_node("Head/Camera")
	for part: Node3D in [_light, _shine]:
		part.visible = false
		part.position = MUZZLE
		eyes.add_child(part)
	_player.gun = self
	_player.hud.touch.add_gun()
	_player.fight.show_hand()


## Is it in his hand, and not on his belt?
func is_out() -> bool:
	return _out > 0.0 or _player.fight.in_hand().is_empty()


## How many it holds.
func rounds() -> int:
	return HOLDS


## Of the big shot, for those that have one.
func charged_part() -> float:
	return 0.0


func is_loading() -> bool:
	return _loads > 0.0


## From 0 to 1 while he loads, and 1 when he can fire.
func loaded_part() -> float:
	return 1.0 - clampf(_loads / (BLAST_LOADS if _loads_shells else LOADS), 0.0, 1.0)


func can_act() -> bool:
	return _player.hauling == null and not _player.wounds.is_wrapping()


func put_away() -> void:
	_out = 0.0


## The player calls it while he is free to move.
func act(delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	if _out > 0.0 and not is_loading():
		_out -= delta
		if _out <= 0.0:
			_player.fight.show_hand()
	if is_loading():
		_loads -= delta
		if _loads <= 0.0 and _loads_shells:
			var in_it := mini(BARRELS - shells, spare_shells)
			shells += in_it
			spare_shells -= in_it
		elif _loads <= 0.0:
			var more := mini(HOLDS - loaded, spare)
			loaded += more
			spare -= more
	_choose()
	_asked -= delta
	if not can_act():
		_asked = 0.0
		return
	if Input.is_action_just_pressed("shoot"):
		_player.fight.drop_aim()
		_out = STAYS_OUT
		_player.fight.show_hand()
		# A quick second tap is not lost.
		_asked = REMEMBERS
	if _asked <= 0.0 or is_loading() or _rest > 0.0:
		return
	_asked = 0.0
	if is_near:
		_blast()
		return
	if loaded == 0:
		_player.hud.show_message("No bullets.")
		Sounds.on(_player, "gun_click")
		_rest = REST
		return
	_shoot()


## Which of the two: the shotgun for whoever is near, or if there is nothing else.
func _choose() -> void:
	var near := has_shotgun and shells > 0 and not is_loading() and (loaded == 0 and spare == 0 or _first_near() != null)
	if near != is_near and _rest <= 0.0:
		is_near = near
		if is_out():
			_player.fight.show_hand()


func kind() -> String:
	return SHOTGUN if is_near else KIND


func give_shotgun(with: int, more: int) -> void:
	has_shotgun = true
	shells = with
	spare_shells = more


## New ones from the floor.
func add_shells(count: int) -> void:
	spare_shells += count
	if has_shotgun and shells == 0:
		_load_shells()


func _load_shells() -> void:
	_loads = BLAST_LOADS
	_loads_shells = true
	Sounds.on(_player, "gun_load", 0.0)
	_player.hands.play("load")


func _first_near() -> Hunter:
	var hit := _all_near()
	return hit[0] if hit else null


func _all_near() -> Array[Hunter]:
	var eye := _player.head.global_position
	var ahead := -_player.head.global_basis.z
	var all: Array[Hunter] = []
	for one: Hunter in _player.get_tree().get_nodes_in_group("hunters"):
		if not one.can_be_hurt():
			continue
		var to := one.middle() - eye
		if to.length() < NEAR and ahead.angle_to(to) < maxf(NEAR_WIDE, atan(0.45 / maxf(to.length(), 0.3))) and _ray(eye, one.middle()).is_empty():
			all.append(one)
	return all


func _blast() -> void:
	shells -= 1
	_rest = BLAST_REST
	_flash_up()
	Sounds.on(_player, "shotgun")
	SharedWorld.tell(LooseThings.it, "shot_there", ["shotgun", _light.global_position])
	Settings.buzz(260)
	_player.hands.play("shoot")
	_player.jolt(Vector3(0.12, 0.0, 0.0))
	var eye := _player.head.global_position
	var ahead := -_player.head.global_basis.z
	var hit := _all_near()
	for one in hit:
		var at := one.middle()
		if one.hurt(BLAST * (Fight.HOME if one.hits_home(eye, ahead) else 1.0), _player.global_position):
			LooseThings.it.burst(at + (eye - at).normalized() * 0.2, false)
			LooseThings.it.sound("hit", at)
			_player.fight.has_hit(one)
	LooseThings.it.heard(_player.global_position, BLAST_LOUD, hit[0] if hit else null)
	if shells == 0 and spare_shells > 0:
		_load_shells()


func _flash_up() -> void:
	_flashes = FLASH
	_light.visible = true
	_shine.visible = true
	_shine.rotation.z = randf() * TAU


func _shoot() -> void:
	loaded -= 1
	_rest = REST
	_flash_up()
	Sounds.on(_player, "gunshot")
	SharedWorld.tell(LooseThings.it, "shot_there", ["gunshot", _light.global_position])
	Settings.buzz(120)
	_player.hands.play("shoot")
	_player.jolt(Vector3(0.05, 0.0, 0.0))
	var eye := _player.head.global_position
	var ahead := -_player.head.global_basis.z
	var one := _aimed_at(eye, ahead)
	if one:
		var at := one.middle()
		if one.hurt(HURTS * (Fight.HOME if one.hits_home(eye, ahead) else 1.0), _player.global_position):
			LooseThings.it.burst(at + (eye - at).normalized() * 0.2, false)
			LooseThings.it.sound("hit", at)
			_player.fight.has_hit(one)
	else:
		var wall := _ray(eye, eye + ahead * FAR)
		if wall:
			LooseThings.it.sound("clink", wall.position, -4.0)
	LooseThings.it.heard(_player.global_position, LOUD, one)
	if loaded == 0 and spare > 0:
		_loads = LOADS
		_loads_shells = false
		Sounds.on(_player, "gun_load")
		_player.hands.play("load")


## The one he looks at, roughly, with nothing in between.
func _aimed_at(eye: Vector3, ahead: Vector3) -> Hunter:
	var best: Hunter = null
	var least := INF
	for one: Hunter in _player.get_tree().get_nodes_in_group("hunters"):
		if not one.can_be_hurt():
			continue
		var to := one.middle() - eye
		# Near ones are wide.
		var wide := maxf(HELPS if to.length() < HELPS_TO else 0.0, atan(0.32 / maxf(to.length(), 0.3)))
		var off := ahead.angle_to(to)
		if off < wide and to.length() < FAR and off * to.length() < least and _ray(eye, one.middle()).is_empty():
			least = off * to.length()
			best = one
	return best


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return _player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


func _process(delta: float) -> void:
	if _flashes > 0.0:
		_flashes -= delta
		if _flashes <= 0.0:
			_light.visible = false
			_shine.visible = false
