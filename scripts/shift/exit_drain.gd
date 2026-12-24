class_name ExitDrain
extends ShiftExit
## Exit B: the pump beside the catwalk drains the flooded boiler room, and the tunnel behind the bulkhead comes free. It
## runs for a minute, as long as circuit B1 is on. The noise carries through the floors, and the veins under the central
## boiler creep toward it.

const ORDERS := ["start_pump", "drained", "set_clock"]
const LAYER := 32768
const TAKES := 60.0
const NOISE_EVERY := 4.0
## How far the veins get, in m along their way: over most of the platform, but not to the tunnel.
const CREEPS_TO := 13.4
const WHEEL := Vector3(-27.93, -2.95, -11.95)
const REACH := 6.0

var pumping := false
var pumped := 0.0
var dry := false

var _pump: ShiftHandle
var _wheel: Node3D
var _hum: AudioStreamPlayer3D
var _lamp: MeshInstance3D
var _until_noise := 0.0
var _water: Node3D
var _crawl: VeinCrawl


func set_up(_layer: int) -> void:
	title = "B · TUNNEL DRAIN"
	var boilers := room("BoilerRoom")
	_water = boilers.get_node("Shell/Water")
	_crawl = boilers.get_node("Crawl")
	lock = ShiftLock.make(boilers, "ShiftLock", Vector3(-27.93, -2.62, -12.98), PI / 2.0, "B1", boilers.get_node("Grid"), LAYER)

	_pump = ShiftHandle.make(boilers, "ShiftPump", Vector3(-22.35, -3.6, -11.78), 0.0, Vector3(0.95, 0.8, 0.62))
	ShiftProp.box(_pump, Vector3(0.9, 0.1, 0.6), Vector3(0, -0.35, 0), ShiftProp.DARK, LAYER)
	ShiftProp.box(_pump, Vector3(0.5, 0.42, 0.42), Vector3(-0.14, -0.08, 0), ShiftProp.AMBER, LAYER)
	ShiftProp.disc(_pump, 0.22, 0.24, Vector3(0.28, -0.08, 0), ShiftProp.STEEL, LAYER)
	ShiftProp.box(_pump, Vector3(0.12, 0.12, 0.8), Vector3(0.28, 0.12, 0.42), ShiftProp.DARK, LAYER)
	ShiftProp.box(_pump, Vector3(0.12, 0.95, 0.12), Vector3(0.28, -0.3, 0.8), ShiftProp.DARK, LAYER)
	ShiftProp.text(_pump, "SUMP PUMP · B1", Vector3(-0.14, 0.02, -0.215), 60, ShiftProp.DARK, LAYER).rotation.y = PI
	_lamp = ShiftProp.bulb(_pump, Vector3(-0.14, 0.16, 0), LAYER)
	_hum = ShiftProp.sound(_pump, "engine_loop", -2.0, 45.0)
	_pump.hold = 2.0
	_pump.reads = func(_by: Player) -> String: return "" if dry or pumping else "Start the pump"
	_pump.refuses = func(_by: Player) -> String: return lock.refusal()
	_pump.does = func(_by: Player) -> void: SharedWorld.order(self, "start_pump")

	var tunnel := ShiftHandle.make(boilers, "ShiftTunnel", WHEEL, PI / 2.0, Vector3(1.4, 1.4, 0.2))
	ShiftProp.disc(tunnel, 0.72, 0.1, Vector3.ZERO, ShiftProp.DARK, LAYER)
	ShiftProp.disc(tunnel, 0.62, 0.14, Vector3.ZERO, ShiftProp.STEEL, LAYER)
	_wheel = Node3D.new()
	_wheel.position.z = 0.13
	tunnel.add_child(_wheel)
	for i in 3:
		ShiftProp.box(_wheel, Vector3(0.6, 0.05, 0.04), Vector3.ZERO, ShiftProp.RED, LAYER).rotation.z = i * PI / 3.0
	ShiftProp.text(tunnel, "TUNNEL 16", Vector3(0, 0.82, 0.02), 110, ShiftProp.AMBER, LAYER)
	tunnel.hold = 3.0
	tunnel.reads = func(_by: Player) -> String: return "Turn the wheel"
	tunnel.refuses = func(_by: Player) -> String: return "The water presses against it. The pit has to be drained." if not dry else "" if all_here(WHEEL, REACH) else "Wait for the others."
	tunnel.does = func(_by: Player) -> void: leave()


## On all phones.
func start_pump() -> void:
	if pumping or dry:
		return
	pumping = true
	_until_noise = 0.0
	SharedWorld.say("The pump runs. Something under the boiler has woken up.")


## A phone that stutters falls behind. The host says how far it is.
func set_clock(seconds: float) -> void:
	pumped = seconds


func drained() -> void:
	dry = true
	pumping = false
	pumped = TAKES
	_stop()
	_water.hide()
	SharedWorld.say("The pit is dry. The veins draw back. The wheel turns now.")


func reset() -> void:
	if dry:
		return
	pumping = false
	pumped = 0.0
	_stop()


func step() -> PackedStringArray:
	if dry:
		return ["Everybody to the tunnel, and turn the wheel", "The round bulkhead is on the west wall of the boiler room, beside the lock box."]
	if pumping:
		return ["The pump runs: %d s. Stay off the veins!" % ceili(TAKES - pumped), "They creep over the catwalks and onto the platform. The corner by the round bulkhead stays free. Without circuit B1 the pump stands still."]
	return ["Start the sump pump in the boiler room", "It stands by the rail of the platform. Be together first: after a while the veins cut off the way to it."]


func _physics_process(delta: float) -> void:
	if not pumping:
		return
	var runs := lock.is_free()
	if runs != _hum.playing:
		_hum.playing = runs
		ShiftProp.light_up(_lamp, ShiftProp.GREEN if runs else ShiftProp.RED)
		_crawl.creep_to(_reach())
	if not runs:
		return
	pumped += delta
	_crawl.creep_to(_reach())
	if not counts():
		return
	_until_noise -= delta
	if _until_noise <= 0.0:
		_until_noise = NOISE_EVERY
		NoiseDirector.make(_pump.global_position, NoiseDirector.PUMP)
		SharedWorld.tell(self, "set_clock", [pumped])
	if pumped >= TAKES:
		pumping = false
		SharedWorld.order(self, "drained")


## They take their time at first.
func _reach() -> float:
	return CREEPS_TO * pow(clampf(pumped / (TAKES - 4.0), 0.0, 1.0), 1.25)


func _stop() -> void:
	_hum.stop()
	ShiftProp.light_up(_lamp, ShiftProp.GREEN if dry else ShiftProp.RED)
	_crawl.creep_to(0.0)
