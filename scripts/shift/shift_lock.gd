class_name ShiftLock
extends StaticBody3D
## The lock box beside a way out. It wants both fuses, the keycard and the code, and then its circuit. Its front is +Z.

signal fed(item: String)

const ORDERS := ["feed"]

var circuit := ""
var grid: PowerGrid
var inside: Array[String] = []

var _bulbs: Dictionary[String, MeshInstance3D] = {}
var _power: MeshInstance3D
var _click: AudioStreamPlayer3D
var _opens: AudioStreamPlayer3D


static func make(parent: Node3D, node_name: String, at: Vector3, yaw: float, of_circuit: String, a_grid: PowerGrid, layer: int) -> ShiftLock:
	var one := ShiftLock.new()
	one.name = node_name
	one.position = at
	one.rotation.y = yaw
	one.circuit = of_circuit
	one.grid = a_grid
	ShiftProp.solid(one, Vector3(0.52, 0.62, 0.16))
	ShiftProp.box(one, Vector3(0.52, 0.62, 0.1), Vector3.ZERO, ShiftProp.STEEL, layer)
	ShiftProp.box(one, Vector3(0.46, 0.4, 0.02), Vector3(0, -0.07, 0.05), ShiftProp.DARK, layer)
	ShiftProp.box(one, Vector3(0.46, 0.09, 0.02), Vector3(0, 0.23, 0.05), ShiftProp.RED, layer)
	ShiftProp.text(one, "QUARANTINE LOCK", Vector3(0, 0.23, 0.062), 62, Color.WHITE, layer)
	var line := 0.09
	for item in ShiftRoll.ITEMS:
		ShiftProp.text(one, Items.INFO[item].name.to_upper(), Vector3(-0.04, line, 0.062), 44, ShiftProp.CREAM, layer)
		one._bulbs[item] = ShiftProp.bulb(one, Vector3(0.19, line, 0.065), layer)
		line -= 0.075
	ShiftProp.text(one, "CIRCUIT " + of_circuit, Vector3(-0.04, line, 0.062), 44, ShiftProp.AMBER, layer)
	one._power = ShiftProp.bulb(one, Vector3(0.19, line, 0.065), layer)
	one._click = ShiftProp.sound(one, "switch")
	one._opens = ShiftProp.sound(one, "lead_lock")
	parent.add_child(one)
	a_grid.changed.connect(one._show)
	one._show()
	return one


func is_full() -> bool:
	return inside.size() == ShiftRoll.ITEMS.size()


func is_free() -> bool:
	return is_full() and grid.is_on(circuit)


## What the way out says as long as it is locked, or "".
func refusal() -> String:
	if not is_full():
		return "Dead. The lock box wants %d more." % (ShiftRoll.ITEMS.size() - inside.size())
	return "" if grid.is_on(circuit) else "No power. It hangs on circuit %s." % circuit


func get_prompt(player: Player) -> String:
	if is_full():
		return "" if is_free() else "Quarantine lock"
	var next := _next(player)
	return "Put in: " + Items.INFO[next].name if next else "Quarantine lock"


func needed_item(player: Player) -> String:
	return "" if is_full() else _next(player)


func interact(player: Player) -> void:
	var next := _next(player)
	if next:
		SharedWorld.order(self, "feed", [next, Network.it.my_id()])
	else:
		player.hud.show_message(refusal())


## On all phones.
func feed(item: String, by: int) -> void:
	if inside.has(item):
		return
	inside.append(item)
	if by == Network.it.my_id():
		ShiftDirector.it.player.items.erase(item)
	(_opens if is_full() else _click).play()
	Settings.buzz(40)
	_show()
	fed.emit(item)


func _next(player: Player) -> String:
	for item in ShiftRoll.ITEMS:
		if player.items.has(item) and not inside.has(item):
			return item
	return ""


func _show() -> void:
	for item in _bulbs:
		ShiftProp.light_up(_bulbs[item], ShiftProp.GREEN if inside.has(item) else ShiftProp.RED)
	ShiftProp.light_up(_power, ShiftProp.GREEN if grid.is_on(circuit) else ShiftProp.RED)
