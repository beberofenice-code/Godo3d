class_name ExitAmbulance
extends ShiftExit
## Exit A: the ambulance in the yard wants its battery and fuel, both from the upper floors. The lever in Emergency opens
## the gate, loudly, and Dr. Jose comes for the noise.

const ORDERS := ["open_gate"]
const LAYER := 1
const YARD := 2048
## Where a battery may stand on the third floor, and a fuel can on the second.
const BATTERIES: Array[Vector3] = [Vector3(-28.6, 8.0, -13.6), Vector3(-9.0, 8.0, -10.2), Vector3(5.4, 8.0, -8.6)]
const CANS: Array[Vector3] = [Vector3(30.8, 4.0, -12.6), Vector3(-27.0, 4.0, -8.4), Vector3(12.4, 4.0, -10.2)]
const REACH := 9.0

var gate_open := false
var battery: Haul
var fuel: Haul

var _gate_sound: AudioStreamPlayer3D
var _starter: AudioStreamPlayer3D
var _car: Node3D


func set_up(_layer: int) -> void:
	title = "A · AMBULANCE BREACH"
	_car = room("Yard/Ambulance")
	lock = ShiftLock.make(room("Emergency"), "ShiftLock", Vector3(42.75, 1.4, -6.21), PI, "1F", level.get_node("BoilerRoom/Grid"), LAYER)
	battery = Haul.make(self, "CarBattery", "car battery", BATTERIES[roll.dice.randi_range(0, 2)], Vector3(0.36, 0.28, 0.22), ShiftDirector.EVERY_ROOM)
	fuel = Haul.make(self, "FuelCan", "fuel can", CANS[roll.dice.randi_range(0, 2)], Vector3(0.36, 0.46, 0.18), ShiftDirector.EVERY_ROOM)

	ShiftProp.box(_car, Vector3(0.62, 0.05, 0.34), Vector3(0, 0.58, -3.2), ShiftProp.DARK, YARD)
	var hood := ShiftHandle.make(_car, "ShiftHood", Vector3(0, 0.95, -3.12), 0.0, Vector3(1.4, 0.8, 0.2))
	hood.reads = func(_by: Player) -> String: return "" if battery.state == Haul.State.FITTED else "Fit the car battery"
	hood.refuses = func(by: Player) -> String: return "" if by.hauling == battery else "The battery is gone. Somebody took it upstairs."
	hood.hold = 2.0
	hood.does = func(_by: Player) -> void: SharedWorld.order(battery, "fit", [_car.to_global(Vector3(0, 0.605, -3.2)), _car.global_rotation.y])

	ShiftProp.box(_car, Vector3(0.02, 0.22, 0.22), Vector3(1.16, 1.05, 0.2), ShiftProp.AMBER, YARD)
	var filler := ShiftHandle.make(_car, "ShiftFiller", Vector3(1.2, 1.05, 0.2), 0.0, Vector3(0.14, 0.5, 0.5))
	filler.reads = func(_by: Player) -> String: return "" if fuel.state == Haul.State.FITTED else "Fill the tank"
	filler.refuses = func(by: Player) -> String: return "" if by.hauling == fuel else "The tank is dry. It takes a can of fuel."
	filler.hold = 3.0
	filler.does = func(_by: Player) -> void: SharedWorld.order(fuel, "fit", [_car.to_global(Vector3(1.55, 0.0, 0.55)), _car.global_rotation.y])

	ShiftProp.box(room("Emergency"), Vector3(0.2, 0.4, 0.08), Vector3(43.35, 1.4, -6.2), ShiftProp.STEEL, LAYER)
	ShiftProp.box(room("Emergency"), Vector3(0.05, 0.22, 0.06), Vector3(43.35, 1.45, -6.27), ShiftProp.RED, LAYER)
	var sign := ShiftProp.text(room("Emergency"), "BAY GATE", Vector3(43.35, 1.68, -6.17), 80, ShiftProp.AMBER, LAYER)
	sign.rotation.y = PI
	var lever := ShiftHandle.make(room("Emergency"), "ShiftGateLever", Vector3(43.35, 1.4, -6.23), PI, Vector3(0.26, 0.5, 0.16))
	lever.reads = func(_by: Player) -> String: return "" if gate_open else "Open the bay gate"
	lever.refuses = func(_by: Player) -> String: return lock.refusal()
	lever.hold = 1.5
	lever.does = func(_by: Player) -> void: SharedWorld.order(self, "open_gate")
	_gate_sound = ShiftProp.sound(lever, "gate_squeal", 4.0, 60.0)

	var door := ShiftHandle.make(_car, "ShiftDriver", Vector3(-1.16, 1.1, -1.9), 0.0, Vector3(0.14, 1.3, 1.0))
	door.reads = func(_by: Player) -> String: return "Start the engine"
	door.refuses = _engine_says
	door.hold = 3.0
	door.does = func(_by: Player) -> void: leave()
	_starter = ShiftProp.sound(door, "engine_start", 2.0, 60.0)


## On all phones.
func open_gate() -> void:
	if gate_open:
		return
	gate_open = true
	_gate_sound.play()
	level.get_node("Yard/Shut/Leaves").hide()
	level.get_node("Yard/Shut/Chain").hide()
	SharedWorld.say("The bay gate grinds open. The whole floor has heard that.")
	level.call_jose_to_emergency()


func step() -> PackedStringArray:
	if not gate_open:
		return ["Open the bay gate with the lever in Emergency", "It is beside the lock box, right of the fuse box. It is loud, and Dr. Jose will come for it."]
	if battery.state != Haul.State.FITTED or fuel.state != Haul.State.FITTED:
		return loads()
	return ["Everybody to the ambulance, and start it", "The driver's door is on the side away from the building. It leaves once all who can walk are there."]


## The heavy things can be brought at any time.
func loads() -> PackedStringArray:
	var left := int(battery.state != Haul.State.FITTED) + int(fuel.state != Haul.State.FITTED)
	return ["Bring the ambulance its battery and fuel (%d of 2)" % (2 - left), "The car battery is somewhere on the third floor, the fuel can on the second. Carried, they slow you down. The laundry chute takes them to the basement, loudly. The ambulance stands in the yard."]


func _engine_says(_by: Player) -> String:
	if battery.state != Haul.State.FITTED:
		return "Not a sound. There is no battery."
	if fuel.state != Haul.State.FITTED:
		return "It turns over, and dies. No fuel."
	if not gate_open:
		return "The gate is shut. Its lever is in Emergency."
	return "" if all_here(_car.global_position, REACH) else "Wait for the others."
