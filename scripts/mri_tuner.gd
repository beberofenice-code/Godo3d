class_name MriTuner
extends Puzzle
## Mission 10, the console of the MRI, sheet 06. The magnet can hum at any frequency. Sent at the one at which case 14 lay
## still, the tone goes through the whole building: for a while the growth and everything that walks here sleep. Two dials
## bring his wave onto the dashed one. The note in drawer 10 names the frequency, but the eye can find it too, because the
## way back to that note is shut by now. A wrong tone howls, and Dr. Jose hears that.

signal tone_started
signal tone_ended

const ORDERS := ["start_tone"]
const GO := "The tone goes through the walls. Every step in the building stops. Go, while it holds."

## Tenths of a Hz, and hundredths.
const LOWEST := 100
const HIGHEST := 320
const MOST := 100
## How long it holds them, in s, and when it starts to fail.
const HOLDS := 60.0
const FAILS := 10.0
## In percent. Below it the tone is wrong.
const ENOUGH := 96

## Circuit 1F feeds the console. The level says when.
var powered := false:
	set(value):
		powered = value
		if is_node_ready():
			if not powered:
				stop()
			_changed()
var right_frequency := 190
var right_strength := 82
var frequency := 150
var strength := 10
var sounding := 0.0
## The ending has begun: the tone does not run out any more.
var holding := false

@onready var _tone: AudioStreamPlayer3D = $Tone
@onready var _tone_db := _tone.volume_db
@onready var _howl: AudioStreamPlayer3D = $Howl
@onready var _screen: MeshInstance3D = $Screen/Picture
@onready var _glow: OmniLight3D = $Screen/Glow


func _ready() -> void:
	var loop: AudioStreamWAV = _tone.stream
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_show_screen()


## Frequency and strength of a night. The rule for the frequency is the one on the sheet.
static func answer(of_night: int) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/M10" % of_night)
	var hum := rng.randi_range(120, 300)
	return Vector2i(hum, rng.randi_range(30, 85))


func mission() -> int:
	return 10


func title() -> String:
	return "THE TONE IT SLEEPS TO"


func work_path() -> String:
	return "res://scenes/ui/mri_work.tscn"


func step_text() -> String:
	return "IT SLEEPS" if sounding > 0.0 else "MATCH %d %%" % match_percent()


func get_prompt(player: Player) -> String:
	return "" if player.frozen else "Use the MRI console"


func interact(player: Player) -> void:
	if not powered:
		player.hud.show_message("Dead. The plate says: CIRCUIT 1F.")
		return
	super(player)


## A whole Hz off costs 14 percent, as on the sheet.
func match_percent() -> int:
	return maxi(0, roundi(100.0 - 1.4 * absi(frequency - right_frequency) - absi(strength - right_strength)))


func turn_frequency(by: int) -> void:
	if _is_still():
		frequency = clampi(frequency + by, LOWEST, HIGHEST)
		said = ""
		_changed()


func turn_strength(by: int) -> void:
	if _is_still():
		strength = clampi(strength + by, 0, MOST)
		said = ""
		_changed()


func send() -> void:
	if not _is_still():
		return
	if match_percent() < ENOUGH:
		_howl.play()
		_set_off("Wrong tone. The magnet howls, and the whole floor hears it.")
		return
	SharedWorld.order(self, "start_tone")


## On all phones of a co-op match.
func start_tone() -> void:
	solved = true
	sounding = HOLDS
	_tone.pitch_scale = 1.0
	_tone.play()
	Settings.buzz(300)
	_pin()
	if SharedWorld.applying:
		SharedWorld.say(GO)
	else:
		_say(GO)
	_changed()
	tone_started.emit()


func stop() -> void:
	if sounding <= 0.0:
		return
	sounding = 0.0
	_tone.stop()
	_changed()
	tone_ended.emit()


func hold() -> void:
	holding = true
	_tone.pitch_scale = 1.0


func release() -> void:
	holding = false


## The saw is louder.
func drown(on: bool) -> void:
	_tone.volume_db = _tone_db - (20.0 if on else 0.0)


func save_state() -> Dictionary:
	return {"frequency": frequency, "strength": strength, "solved": solved}


## The tone is not kept. The dials are, so he only has to send it again.
func load_state(state: Dictionary) -> void:
	solved = state.get("solved") == true
	if state.get("frequency") is float:
		frequency = clampi(int(state.frequency), LOWEST, HIGHEST)
	if state.get("strength") is float:
		strength = clampi(int(state.strength), 0, MOST)
	_pin()
	_changed()


func _physics_process(delta: float) -> void:
	super(delta)
	if sounding <= 0.0 or holding:
		return
	var before := sounding
	sounding -= delta
	if sounding < FAILS:
		# It sinks and wavers.
		_tone.pitch_scale = lerpf(0.72, 1.0, clampf(sounding / FAILS, 0.0, 1.0)) + 0.02 * sin(sounding * 9.0)
		if before >= FAILS:
			_warn("The tone starts to fail.")
	if sounding <= 0.0:
		sounding = 0.001
		stop()
		_warn("The tone is gone. They wake.")


func _is_still() -> bool:
	return powered and not is_busy() and sounding <= 0.0


func _warn(text: String) -> void:
	if _player:
		_say(text)


func _changed() -> void:
	_show_screen()
	super()


func _show_screen() -> void:
	var picture: ShaderMaterial = _screen.material_override
	picture.set_shader_parameter("on", 1.0 if powered else 0.0)
	picture.set_shader_parameter("mine", Vector2(frequency / 10.0, strength / 100.0))
	picture.set_shader_parameter("target", Vector2(right_frequency / 10.0, right_strength / 100.0))
	_glow.visible = powered


func _pin() -> void:
	if solved:
		_case_file.pin(mission(), "%.1f Hz at the MRI: sleep, %d s" % [right_frequency / 10.0, int(HOLDS)])


func _make_answers() -> void:
	var found := answer(night)
	right_frequency = found.x
	right_strength = found.y
	if is_node_ready():
		_pin()
		_changed()
