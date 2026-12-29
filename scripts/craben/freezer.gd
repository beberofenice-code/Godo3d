class_name Freezer
extends Node3D
## The cold store in the food stores of Craben: a room of steel with one heavy door, which only shuts from outside. What
## stands in it for long comes out slow and stiff, see scripts/craben/brian_boss.gd. Its hinge is where this node is.

signal was_shut

const ORDERS := ["shut", "open"]
const INSIDE := Rect2(-26.05, -39.55, 5.3, 2.75)
const OPENS := deg_to_rad(-104.0)
const SECONDS := 0.55
## He stands out of its way, in m.
const SWEEP := 2.0

var is_open := true

var _leaf := AnimatableBody3D.new()
var _handle := Handle.new()
var _tween: Tween
var _frost: Puffs


## In the doorway: he need not look at the open leaf.
class Handle extends StaticBody3D:
	var freezer: Freezer

	func get_prompt(_who: Player) -> String:
		return "Shut the freezer" if freezer.is_open else "Open the freezer"

	func interact(who: Player) -> void:
		freezer.use(who)


func _ready() -> void:
	_leaf.sync_to_physics = false
	_leaf.collision_layer = 1
	var shown := MeshInstance3D.new()
	shown.mesh = load("res://assets/craben/freezer_door.res")
	shown.material_override = preload("res://assets/craben/loose.tres")
	shown.layers = LooseThings.LAYER
	_leaf.add_child(shown)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.72, 2.16, 0.10)
	shape.shape = box
	shape.position = Vector3(0.88, 1.09, 0)
	_leaf.add_child(shape)
	_leaf.rotation.y = OPENS
	add_child(_leaf)
	_handle.freezer = self
	_handle.name = "Handle"
	_handle.collision_layer = LooseThings.REACH_LAYER
	_handle.collision_mask = 0
	var reach := CollisionShape3D.new()
	var opening := BoxShape3D.new()
	opening.size = Vector3(1.7, 2.1, 0.12)
	reach.shape = opening
	reach.position = Vector3(0.88, 1.05, 0.0)
	_handle.add_child(reach)
	add_child(_handle)
	_frost = Puffs.make(Color(0.80, 0.90, 1.0, 0.16), 14, 1.1, 2.6).blow(Vector3(0, -0.15, 1), 25.0, 0.5)
	_frost.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_frost.emission_box_extents = Vector3(0.7, 0.2, 0.2)
	_frost.position = Vector3(0.88, 0.35, -0.5)
	add_child(_frost)
	_frost.emitting = true


static func holds(at: Vector3) -> bool:
	return INSIDE.has_point(Vector2(at.x, at.z)) and at.y < -1.0


## Is one of them in there?
static func has_somebody(player: Player) -> bool:
	return holds(player.global_position) or Team.others().any(func(mate: Teammate) -> bool: return not mate.is_out() and holds(mate.global_position))


func use(who: Player) -> void:
	if is_open and has_somebody(who):
		who.hud.show_message("Not with yourself in it." if holds(who.global_position) else "Not with your friend in it.")
		return
	if is_open:
		if to_local(who.global_position).z < 1.0:
			await who.step_back(to_global(Vector3(0.88, 0.0, 1.35)), 0.35)
		SharedWorld.order(self, "shut")
	else:
		SharedWorld.order(self, "open")


func shut() -> void:
	if not is_open:
		return
	is_open = false
	_swing(0.0, SECONDS, Tween.EASE_IN)
	Sounds.at(self, "freezer_shut", Vector3(0.9, 1.0, 0), 2.0, 45.0)
	Settings.buzz(120)
	await get_tree().create_timer(SECONDS, false, true).timeout
	if not is_open:
		was_shut.emit()


func open() -> void:
	if is_open:
		return
	is_open = true
	_swing(OPENS, 0.45, Tween.EASE_OUT)
	Sounds.at(self, "door_open", Vector3(0.9, 1.0, 0))
	Puffs.burst(self, to_global(Vector3(0.9, 0.8, 0.3)), Color(0.80, 0.90, 1.0, 0.35), 18, 1.3, 1.8, 1.6)


func _swing(to: float, seconds: float, ease_with: Tween.EaseType) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(_leaf, "rotation:y", to, seconds).set_trans(Tween.TRANS_QUAD).set_ease(ease_with)
