class_name HeartMonitor
extends Puzzle
## Mission 06, the monitor over bed B in room 204. Nobody lies there, but it shows a beating heart and an alarm that keeps
## the key case in the nurses' station shut. The order on the bed says how to read the pulse off the trace, and the IV
## chart in the station has the drip for each pulse. Both set right, the alarm ends.

signal beat

## A pulse is 300 divided by the squares between two beats: 2 to 6 of them.
const PULSES: Array[int] = [50, 60, 75, 100, 150]
const DRIP_STEP := 5
const MOST_DRIP := 60
const LEAST_DRIP := 10
## The width of the trace, and how fast it is written, in squares.
const WIDE := 13.0
const SPEED := 5.0

var order: CaseNote
var chart: CaseNote
var key_case: KeyCase

## Drops a minute for each of PULSES.
var drops: Array[int] = [10, 15, 20, 25, 30]
var squares := 4
## Where the first beat stands on the trace.
var first := 1
## What he has set. 0: nothing yet.
var pulse := 0
var drip := 0

## The fuse is in the box in Emergency and the generator in the yard runs, see fuse_box.gd.
var powered := false
## He has looked at it while it was dark, or read where the spare fuse is.
var seen_dark := false
var knows_fuse := false
var fuse_in := false
var knows_order := false
var knows_chart := false
var sweep := 0.0

@onready var _screen: MeshInstance3D = $Screen
@onready var _trace: ShaderMaterial = _screen.material_override
@onready var _glow: Node3D = $Glow
@onready var _beep: AudioStreamPlayer3D = $Beep
@onready var _alarm: AudioStreamPlayer3D = $Alarm
@onready var _flat: AudioStreamPlayer3D = $Flat


## PatientRoom calls it for the room of the mission. In another room the monitor stays dark.
func set_up(ward: Ward, bed_order: CaseNote) -> void:
	order = bed_order
	chart = ward.iv_chart
	key_case = ward.key_case
	order.text = "BED B, NIGHT ORDER\nPulse: 300 ÷ squares\nfrom beat to beat\nDrip: IV chart,\nnurses' station"
	order.says = "Pulse: 300 divided by the squares from beat to beat. Drip: see the IV chart in the nurses' station."
	order.read.connect(func() -> void:
		knows_order = true
		_pin())
	chart.read.connect(func() -> void:
		knows_chart = true
		_pin())

func power(on: bool) -> void:
	powered = on and key_case != null
	_screen.visible = powered
	_glow.visible = powered
	_pin()


func take_fuse() -> void:
	fuse_in = true
	_pin()


func read_fuse_note() -> void:
	knows_fuse = true
	_pin()


func _process(delta: float) -> void:
	if not powered:
		return
	var before := sweep
	sweep = fmod(sweep + SPEED * delta, WIDE)
	_trace.set_shader_parameter("sweep", sweep)
	if solved or is_busy():
		return
	var at := float(first)
	while at < WIDE:
		if before < at and sweep >= at:
			_beep.play()
			beat.emit()
		at += squares


func mission() -> int:
	return 6


func title() -> String:
	return "ROOM 204'S VITAL SIGNS"


func work_path() -> String:
	return "res://scenes/ui/heart_work.tscn"


func step_text() -> String:
	return "SOLVED" if solved else "%d OF 2" % (2 if knows_order and knows_chart else 1)


func get_prompt(player: Player) -> String:
	return "" if player.frozen else "Look at the heart monitor"


func interact(player: Player) -> void:
	if key_case == null:
		player.hud.show_message("Dark. There is no power on this floor for it.")
		return
	if not powered:
		seen_dark = true
		_pin()
		player.hud.show_message("Still dark. The generator in the yard has to be cranked." if fuse_in
				else "Dark. The ward has no power. A plate on the wall: FUSE BOX, AMBULANCE DOORS.")
		return
	if solved:
		player.hud.show_message("A flat line. The bed is as empty as before.")
		return
	super(player)
	_pin()


func right_pulse() -> int:
	return 300 / squares


func right_drip() -> int:
	return drops[PULSES.find(right_pulse())]


## One step up or down. From nothing it starts at the lowest, and it stops at both ends.
func turn_pulse(by: int) -> void:
	if solved or is_busy():
		return
	var to := PULSES[clampi(PULSES.find(pulse) + by, 0, PULSES.size() - 1)]
	if to != pulse:
		pulse = to
		said = ""
		_changed()


func turn_drip(by: int) -> void:
	if solved or is_busy():
		return
	var to := clampi(drip + by * DRIP_STEP, LEAST_DRIP, MOST_DRIP)
	if to != drip:
		drip = to
		said = ""
		_changed()


func end_alarm() -> void:
	if solved or is_busy():
		return
	if pulse == 0 or drip == 0:
		_say("Set the pulse and the drip first.")
		return
	if pulse != right_pulse() or drip != right_drip():
		pulse = 0
		drip = 0
		_alarm.play()
		_set_off("Wrong. The alarm screams, and both settings are gone.")
		return
	solved = true
	knows_order = true
	knows_chart = true
	_pin()
	Settings.buzz(80)
	_opens()
	_say("The line goes flat. Far off, in the nurses' station, a lock clicks.")
	_changed()


func _opens() -> void:
	_flat.play()
	_show_trace()
	key_case.open()


func save_state() -> Dictionary:
	return {"pulse": pulse, "drip": drip, "solved": solved, "order": knows_order, "chart": knows_chart, "dark": seen_dark, "fuse": knows_fuse}


func load_state(state: Dictionary) -> void:
	var saved_pulse := int(state.get("pulse", 0))
	pulse = saved_pulse if saved_pulse in PULSES else 0
	var saved_drip := int(state.get("drip", 0))
	drip = saved_drip if saved_drip % DRIP_STEP == 0 and saved_drip >= LEAST_DRIP and saved_drip <= MOST_DRIP else 0
	solved = state.get("solved") == true
	knows_order = state.get("order") == true
	seen_dark = state.get("dark") == true
	knows_fuse = state.get("fuse") == true
	knows_chart = state.get("chart") == true


func _pin() -> void:
	if solved:
		_case_file.pin(mission(), "%d a minute, %d drops" % [right_pulse(), right_drip()])
		_case_file.finish(mission())
	elif not powered and fuse_in:
		_case_file.pin(mission(), "crank the generator, yard west")
	elif not powered and knows_fuse:
		_case_file.pin(mission(), "ward fuse: cafeteria freezer")
	elif not powered and seen_dark:
		_case_file.pin(mission(), "dark: fuse box in Emergency")
	elif knows_order and knows_chart:
		_case_file.pin(mission(), "300 ÷ squares, then IV chart")
	elif knows_order:
		_case_file.pin(mission(), "300 ÷ squares, chart in station")
	elif knows_chart:
		_case_file.pin(mission(), "IV chart: drops for each pulse")
	elif _player:
		_case_file.pin(mission(), "bed B: alarm, but nobody in it")
	changed.emit()


func _make_answers() -> void:
	if key_case == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/M06" % night)
	squares = 300 / PULSES[rng.randi_range(0, PULSES.size() - 1)]
	# Two beats fit on the trace, wherever the first one stands.
	first = rng.randi_range(1, squares)
	var left := range(LEAST_DRIP / DRIP_STEP, MOST_DRIP / DRIP_STEP + 1)
	var rows := ""
	for i in PULSES.size():
		drops[i] = left.pop_at(rng.randi_range(0, left.size() - 1)) * DRIP_STEP
		rows += "\n%5d  %5d" % [PULSES[i], drops[i]]
	chart.text = "IV CHART\nPULSE  DROPS" + rows
	chart.says = "Drops a minute. " + ", ".join(range(PULSES.size()).map(func(i: int) -> String: return "Pulse %d: %d" % [PULSES[i], drops[i]])) + "."
	# From a save made before the case was there.
	if not is_instance_valid(key_case.key) or key_case.key.is_queued_for_deletion():
		solved = true
	if solved:
		key_case.open(true)
	_show_trace()
	_pin()


func _show_trace() -> void:
	_trace.set_shader_parameter("gap", float(squares))
	_trace.set_shader_parameter("first", float(first))
	_trace.set_shader_parameter("flat_line", 1.0 if solved else 0.0)
