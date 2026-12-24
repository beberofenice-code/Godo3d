class_name ExitRadio
extends ShiftExit
## Exit C: the transmitter in the viewing gallery calls for help. The call takes 90 s, and three times on the way the
## signal is lost. Then somebody has to push the aerial plug back in, out in the hall of the third floor, where the
## loudspeaker of the call brings the stalker.

const ORDERS := ["start_call", "lose_signal", "plug_in", "answered", "set_clock"]
const LAYER := 4096
const HALL := 32
const TAKES := 90.0
const NOISE_EVERY := 5.0
const AERIAL := Vector3(2.0, 9.35, -0.06)
## Out in the hall, for the ears of the stalker.
const SPEAKER := Vector3(0.0, 8.0, -5.0)

var calling := false
var called := 0.0
var signal_lost := false
## When the signal goes, in s into the call.
var drops := PackedFloat32Array()

var _lost := 0
var _hiss: AudioStreamPlayer3D
var _voice: AudioStreamPlayer3D
var _bang: AudioStreamPlayer3D
var _lamp: MeshInstance3D
var _plug_lamp: MeshInstance3D
var _until_noise := 0.0


func set_up(_layer: int) -> void:
	title = "C · RADIO EVAC"
	for from: float in [14.0, 38.0, 64.0]:
		drops.append(from + roll.dice.randf_range(0.0, 10.0))
	var suite := room("SurgerySuite")
	lock = ShiftLock.make(suite, "ShiftLock", Vector3(18.21, 10.95, -12.15), PI / 2.0, "3F", level.get_node("BoilerRoom/Grid"), LAYER)

	var radio := ShiftHandle.make(suite, "ShiftRadio", Vector3(25.77, 10.95, -12.04), -PI / 2.0, Vector3(0.5, 0.5, 0.2))
	ShiftProp.box(radio, Vector3(0.5, 0.4, 0.16), Vector3.ZERO, ShiftProp.STEEL, LAYER)
	ShiftProp.box(radio, Vector3(0.2, 0.2, 0.02), Vector3(-0.12, 0.05, 0.08), ShiftProp.DARK, LAYER)
	ShiftProp.box(radio, Vector3(0.16, 0.06, 0.02), Vector3(0.13, 0.1, 0.08), ShiftProp.AMBER, LAYER)
	ShiftProp.disc(radio, 0.035, 0.04, Vector3(0.13, -0.04, 0.09), ShiftProp.DARK, LAYER)
	ShiftProp.text(radio, "EMERGENCY BAND", Vector3(0, -0.14, 0.085), 46, ShiftProp.CREAM, LAYER)
	_lamp = ShiftProp.bulb(radio, Vector3(0.21, -0.04, 0.085), LAYER)
	radio.hold = 1.5
	radio.reads = func(_by: Player) -> String: return "" if calling else "Call for help"
	radio.refuses = func(_by: Player) -> String: return lock.refusal()
	radio.does = func(_by: Player) -> void: SharedWorld.order(self, "start_call")
	_voice = ShiftProp.sound(radio, "tape_voice", -4.0, 20.0)
	_voice.add_to_group("voices")

	var hall := room("ThirdFloor")
	var plug := ShiftHandle.make(hall, "ShiftAerial", AERIAL, PI, Vector3(0.4, 0.5, 0.16))
	ShiftProp.box(plug, Vector3(0.34, 0.42, 0.1), Vector3.ZERO, ShiftProp.STEEL, HALL)
	ShiftProp.box(plug, Vector3(0.05, 1.3, 0.05), Vector3(0, 0.85, 0), ShiftProp.DARK, HALL)
	ShiftProp.text(plug, "AERIAL", Vector3(0, 0.13, 0.055), 80, ShiftProp.DARK, HALL)
	ShiftProp.disc(plug, 0.06, 0.05, Vector3(0, -0.05, 0.06), ShiftProp.DARK, HALL)
	_plug_lamp = ShiftProp.bulb(plug, Vector3(0.12, 0.13, 0.055), HALL)
	ShiftProp.light_up(_plug_lamp, ShiftProp.GREEN)
	plug.hold = 2.5
	plug.reads = func(_by: Player) -> String: return "Push the aerial plug back in" if signal_lost else ""
	plug.does = func(_by: Player) -> void: SharedWorld.order(self, "plug_in")
	_bang = ShiftProp.sound(plug, "breaker_trip", 0.0, 30.0)
	_hiss = ShiftProp.sound(hall, "tv_static", -10.0, 22.0)
	_hiss.position = SPEAKER + Vector3.UP * 2.6


## On all phones, the four of them.
func start_call() -> void:
	if calling:
		return
	calling = true
	_until_noise = 0.0
	ShiftProp.light_up(_lamp, ShiftProp.GREEN)
	SharedWorld.say("\"...Waipu, this is Waipu Hospital...\" The loudspeakers of the third floor carry it.")
	_wake_it()


func lose_signal() -> void:
	signal_lost = true
	_lost += 1
	ShiftProp.light_up(_lamp, ShiftProp.RED)
	ShiftProp.light_up(_plug_lamp, ShiftProp.RED)
	_bang.play()
	Settings.buzz(200)
	SharedWorld.say("The signal is gone. The aerial plug in the hall has jumped out.")
	_wake_it()


func plug_in() -> void:
	if not signal_lost:
		return
	signal_lost = false
	ShiftProp.light_up(_lamp, ShiftProp.GREEN)
	ShiftProp.light_up(_plug_lamp, ShiftProp.GREEN)
	SharedWorld.say("The signal is back.")


## A phone that stutters falls behind. The host says how far it is.
func set_clock(seconds: float) -> void:
	called = seconds


func answered() -> void:
	calling = false
	if counts():
		leave()


func reset() -> void:
	calling = false
	signal_lost = false
	called = 0.0
	_lost = 0
	_hiss.stop()
	_voice.stop()
	ShiftProp.light_up(_lamp, ShiftProp.RED)
	ShiftProp.light_up(_plug_lamp, ShiftProp.GREEN)


func step() -> PackedStringArray:
	if not calling:
		return ["Call for help from the viewing gallery", "The transmitter hangs at the far end of the gallery over the operating room, up the low stair. The call is loud, and it takes 90 seconds."]
	if signal_lost:
		return ["Push the aerial plug back in, in the hall!", "The AERIAL box hangs on the pillar in the middle of the windows of the third floor hall. The call waits meanwhile."]
	return ["Hold out: %d s until they answer" % ceili(TAKES - called), "One of you should stay near the AERIAL box in the hall. The signal gets lost now and then. Circuit 3F has to stay on."]


func _physics_process(delta: float) -> void:
	if not calling:
		return
	var runs := lock.is_free() and not signal_lost
	if runs != _hiss.playing:
		_hiss.playing = runs
		_voice.playing = runs
	if not runs:
		return
	called += delta
	if not counts():
		return
	_until_noise -= delta
	if _until_noise <= 0.0:
		_until_noise = NOISE_EVERY
		NoiseDirector.make(SPEAKER, NoiseDirector.RADIO)
		SharedWorld.tell(self, "set_clock", [called])
	if _lost < drops.size() and called >= drops[_lost]:
		signal_lost = true
		SharedWorld.order(self, "lose_signal")
	elif called >= TAKES:
		calling = false
		SharedWorld.order(self, "answered")


## Told to everybody, so that it reaches the phone that keeps the stalker.
func _wake_it() -> void:
	if counts():
		SharedWorld.order.call_deferred(level.get_node("Stalker/Director"), "alarm", [SPEAKER])
