class_name TimeLock
extends Puzzle
## Mission 01, the cabinet in the triage booth with the bolt cutters. Its lock is a clock. The ambulance log says which of
## the four patients counts: the tag on that gurney has the hour, and the ward clock, which has lost its hour hand, stopped
## at the minute. A wrong time rings the bell of the clock.

const COLORS: Array[String] = ["GREEN", "YELLOW", "RED", "BLACK"]
const STEP := 5

@export var log_note: CaseNote
@export var ward_clock: CaseNote
## In the order of COLORS.
@export var tags: Array[CaseNote] = []
@export var cutters: Pickup

## 1 to 12, for each color.
var hours: Array[int] = [5, 9, 1, 3]
var right_color := 3
var right_minute := 40
## What the lock is set to. 12:00 is where its hands spring back to.
var hour := 12
var minute := 0

var knows_log := false
var knows_minute := false
var knows_tags: Array[bool] = [false, false, false, false]

@onready var _hour_hand: Node3D = $Clock/HourHand
@onready var _minute_hand: Node3D = $Clock/MinuteHand
@onready var _ward_hand: Node3D = ward_clock.get_node("MinuteHand")
@onready var _door: Node3D = $Door
@onready var _door_shape: CollisionShape3D = $DoorCollision
@onready var _bell: AudioStreamPlayer3D = $Bell
@onready var _latch: AudioStreamPlayer3D = $Latch


func _ready() -> void:
	log_note.read.connect(func() -> void:
		knows_log = true
		_pin())
	ward_clock.read.connect(func() -> void:
		knows_minute = true
		_pin())
	for i in tags.size():
		tags[i].read.connect(func() -> void:
			knows_tags[i] = true
			_pin())
	_show_hands()
	_show_cabinet()


func mission() -> int:
	return 1


func title() -> String:
	return "THE MIDNIGHT AMBULANCE"


func work_path() -> String:
	return "res://scenes/ui/clock_work.tscn"


func step_text() -> String:
	return "SOLVED" if solved else "%d OF 2" % (2 if knows_all() else 1)


func get_prompt(player: Player) -> String:
	return "" if player.frozen else "Use the time lock"


func knows_all() -> bool:
	return knows_log and knows_minute and knows_tags[right_color]


func time_text() -> String:
	return "%d:%02d" % [hour, minute]


func set_hour(to: int) -> void:
	to = posmod(to - 1, 12) + 1
	if to != hour and not is_busy() and not solved:
		hour = to
		said = ""
		_changed()


func set_minute(to: int) -> void:
	to = posmod(to, 60) / STEP * STEP
	if to != minute and not is_busy() and not solved:
		minute = to
		said = ""
		_changed()


func try_time() -> void:
	if is_busy() or solved:
		return
	if hour != hours[right_color] or minute != right_minute:
		hour = 12
		minute = 0
		_bell.play()
		_set_off("Wrong time. The bell rings, and the hands spring back.")
		return
	solved = true
	knows_log = true
	knows_minute = true
	knows_tags[right_color] = true
	_pin()
	Settings.buzz(80)
	_opens()
	_say("The lock clicks. The cabinet with the bolt cutters is open.")
	_changed()


func _opens() -> void:
	_latch.play()
	_door_shape.set_deferred("disabled", true)
	_free_cutters()
	_door.rotation.y = 0.0
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE) \
			.tween_property(_door, "rotation:y", deg_to_rad(-105.0), 0.9)


func save_state() -> Dictionary:
	return {"hour": hour, "minute": minute, "solved": solved, "log": knows_log, "clock": knows_minute, "tags": knows_tags}


func load_state(state: Dictionary) -> void:
	if state.get("hour") is float:
		hour = clampi(int(state.hour), 1, 12)
	if state.get("minute") is float:
		minute = clampi(int(state.minute), 0, 55) / STEP * STEP
	solved = state.get("solved") == true
	knows_log = state.get("log") == true
	knows_minute = state.get("clock") == true
	var read: Variant = state.get("tags")
	if read is Array and read.size() == COLORS.size():
		for i in COLORS.size():
			knows_tags[i] = read[i] == true
	_show_hands()
	_show_cabinet()


func _pin() -> void:
	var color := COLORS[right_color]
	var line := ""
	if solved or knows_all():
		line = "ward clock stopped, %d:%02d" % [hours[right_color], right_minute]
	elif knows_log and knows_tags[right_color]:
		line = "%s: %d:__  + ward clock" % [color, hours[right_color]]
	elif knows_log and knows_minute:
		line = "hour of %s tag, __:%02d" % [color, right_minute]
	elif knows_log:
		line = "%s tag hour + ward clock" % color
	elif knows_minute:
		line = "ward clock stopped, __:%02d" % right_minute
	if line:
		_case_file.pin(mission(), line)
	if solved:
		_case_file.finish(mission())
	changed.emit()


func _make_answers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/M01" % night)
	right_color = rng.randi_range(0, COLORS.size() - 1)
	# Never on the hour: a hand at 12 looks like one that nobody has touched.
	right_minute = STEP * rng.randi_range(1, 11)
	var left := range(1, 13)
	for i in COLORS.size():
		hours[i] = left.pop_at(rng.randi_range(0, left.size() - 1))
		tags[i].text = "%s\nTAKEN IN\nHOUR %d" % [COLORS[i], hours[i]]
		tags[i].says = "%s tag. Taken in at %d o'clock." % [COLORS[i].capitalize(), hours[i]]
	log_note.text = "AMBULANCE LOG\nMidnight run, 4 patients.\nCabinet opens at:\nhour of the %s tag,\nminute of the ward clock" % COLORS[right_color]
	log_note.says = "Midnight run, four patients. The cabinet opens at the hour on the %s tag and the minute where the ward clock stopped." % COLORS[right_color]
	# From a save made before the cabinet had a lock.
	if not is_instance_valid(cutters) or cutters.is_queued_for_deletion():
		solved = true
		_show_cabinet()
	ward_clock.says = "The ward clock has stopped. Its hour hand is gone. The minute hand points to %d." % right_minute
	_ward_hand.rotation.z = -TAU * right_minute / 60.0
	_pin()


func _changed() -> void:
	_show_hands()
	super()


func _show_hands() -> void:
	_hour_hand.rotation.z = -TAU * (hour % 12 + minute / 60.0) / 12.0
	_minute_hand.rotation.z = -TAU * minute / 60.0


## They can be seen behind the glass, but not taken.
func _show_cabinet() -> void:
	_door_shape.set_deferred("disabled", solved)
	if solved:
		_door.rotation.y = deg_to_rad(-105.0)
	_free_cutters()


func _free_cutters() -> void:
	if is_instance_valid(cutters):
		(cutters.get_node("Collision") as CollisionShape3D).set_deferred("disabled", not solved)
