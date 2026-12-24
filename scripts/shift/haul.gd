class_name Haul
extends StaticBody3D
## A heavy thing: the car battery or the fuel can. One player carries it in his arms, a quarter slower and without
## running. It can be put down, and it fits into the laundry chute. It falls for 1.8 s and lands in the basement, loudly.

const ORDERS := ["take_up", "put_down", "send_down", "fit"]
const SLOWER := 0.75
const FALLS := 1.8
const LANDS := Vector3(14.6, -4.0, -5.7)
## In front of his chest, seen by the others. In his own view only its upper edge shows.
const IN_ARMS := Vector3(0, 1.05, -0.38)
const IN_VIEW := Vector3(0, -0.36, -0.62)

enum State { LIES, CARRIED, FALLS, FITTED }

var title := ""
var state := State.LIES
var by := 0

var _high := 0.0
var _shape: CollisionShape3D
var _model: Node3D
var _thud: AudioStreamPlayer3D
var _rattle: AudioStreamPlayer3D


static func make(parent: Node3D, node_name: String, a_title: String, at: Vector3, size: Vector3, layer: int) -> Haul:
	var one := Haul.new()
	one.name = node_name
	one.title = a_title
	one._high = size.y
	one.position = at
	one._shape = ShiftProp.solid(one, size, Vector3(0, size.y / 2.0, 0))
	one._model = Node3D.new()
	one.add_child(one._model)
	if node_name == "FuelCan":
		ShiftProp.box(one._model, size - Vector3(0, 0.08, 0), Vector3(0, size.y / 2.0 - 0.04, 0), ShiftProp.RED, layer)
		ShiftProp.box(one._model, Vector3(size.x * 0.6, 0.03, 0.03), Vector3(0, size.y - 0.015, 0), ShiftProp.DARK, layer)
		for side: float in [-1.0, 1.0]:
			ShiftProp.box(one._model, Vector3(0.03, 0.08, 0.03), Vector3(side * size.x * 0.28, size.y - 0.05, 0), ShiftProp.DARK, layer)
	else:
		ShiftProp.box(one._model, size - Vector3(0, 0.05, 0), Vector3(0, size.y / 2.0 - 0.025, 0), ShiftProp.DARK, layer)
		ShiftProp.box(one._model, Vector3(size.x + 0.01, 0.05, size.z + 0.01), Vector3(0, size.y * 0.55, 0), ShiftProp.AMBER, layer)
		for side: float in [-1.0, 1.0]:
			ShiftProp.box(one._model, Vector3(0.04, 0.05, 0.04), Vector3(side * size.x * 0.33, size.y - 0.025, 0), ShiftProp.RED if side < 0.0 else ShiftProp.STEEL, layer)
	one._thud = ShiftProp.sound(one, "bulkhead_slam", -8.0, 30.0)
	one._rattle = ShiftProp.sound(one, "chute", 0.0, 30.0)
	parent.add_child(one)
	return one


func is_mine() -> bool:
	return state == State.CARRIED and by == Network.it.my_id()


## Seen lying there. In his arms: what INTERACT does if nothing else is in reach.
func get_prompt(player: Player) -> String:
	if state == State.LIES:
		return "Lift the " + title if player.hauling == null else ""
	return "Put the %s down" % title if is_mine() else ""


func interact(player: Player) -> void:
	if state == State.LIES and player.hauling == null:
		SharedWorld.order(self, "take_up", [Network.it.my_id()])
	elif is_mine():
		SharedWorld.order(self, "put_down", [_floor_before(player)])


## On all phones, the four of them.
func take_up(who: int) -> void:
	if state != State.LIES:
		return
	state = State.CARRIED
	by = who
	_shape.disabled = true
	if is_mine():
		ShiftDirector.it.player.hauling = self
		Settings.buzz(60)


func put_down(at: Vector3) -> void:
	if state != State.CARRIED:
		return
	_let_go()
	state = State.LIES
	_shape.disabled = false
	global_transform = Transform3D(Basis.IDENTITY, at)
	_thud.play()


func send_down() -> void:
	if state != State.CARRIED:
		return
	var from := global_position
	_let_go()
	state = State.FALLS
	global_transform = Transform3D(Basis.IDENTITY, from)
	_model.hide()
	_rattle.play()
	await get_tree().create_timer(FALLS, false, true).timeout
	state = State.LIES
	_shape.disabled = false
	global_position = LANDS + Vector3(0.7 if name == "FuelCan" else 0.0, 0.0, 0.0)
	_model.show()
	_thud.play()
	if Network.it.is_host() or not Network.in_match():
		NoiseDirector.make(global_position, NoiseDirector.CHUTE)


## Where it belongs. There it stays.
func fit(at: Vector3, turn: float) -> void:
	_let_go()
	state = State.FITTED
	global_transform = Transform3D(Basis(Vector3.UP, turn), at)
	_thud.play()


func _let_go() -> void:
	if ShiftDirector.it.player.hauling == self:
		ShiftDirector.it.player.hauling = null
	_model.transform = Transform3D.IDENTITY
	by = 0


func _process(_delta: float) -> void:
	if state != State.CARRIED:
		return
	if is_mine():
		var player := ShiftDirector.it.player
		global_transform = player.head.global_transform * Transform3D(Basis.IDENTITY, IN_VIEW + Vector3.DOWN * _high)
	else:
		var mate := SharedWorld.who(by)
		if mate:
			global_transform = mate.global_transform * Transform3D(Basis.IDENTITY, IN_ARMS)


## Whoever goes down, or leaves, lets go of it.
func _physics_process(_delta: float) -> void:
	if state != State.CARRIED:
		return
	if is_mine():
		var player := ShiftDirector.it.player
		if player.is_down():
			SharedWorld.order(self, "put_down", [_floor_before(player)])
	elif (Network.it.is_host() or not Network.in_match()) and not GameSession.players.has(by):
		SharedWorld.order(self, "put_down", [Vector3(global_position.x, floorf((global_position.y + 0.3) / 4.0) * 4.0, global_position.z)])


## In front of him, unless there is a wall.
func _floor_before(player: Player) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var ahead := -player.global_basis.z * 0.75
	var chest := player.global_position + Vector3.UP * 0.8
	var stop := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, chest + ahead * 1.35, 1))
	var from := chest + (ahead if stop.is_empty() else Vector3.ZERO)
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.5, 1))
	return ground.position if ground else player.global_position
