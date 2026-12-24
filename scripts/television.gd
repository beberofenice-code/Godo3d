class_name Television
extends Puzzle
## Mission 02, the television in the waiting room. One of three tapes has the pharmacist's message, and the set gets it on
## one frequency only. Both change with the night's number. Two notes in the room name them. The message says where the
## key to the pharmacy corridor is. A wrong try howls, and Dr. Jose hears that.

const LOWEST := 881
const HIGHEST := 1079
const TAPES := 3
## How far off, in tenths of a MHz, the picture starts to come through, and what still counts as right.
const COMES_IN := 9
const CLOSE_ENOUGH := 1
## Seconds for each line. tools/build_sounds.py puts the lines of the recording that far apart.
const EACH := 5.8
## What is said, and the picture to it.
const MESSAGE := [
	["This is the night pharmacist. I have locked the corridor to the pharmacy.", 0],
	["Dr. Jose is not himself. He comes to every sound, so keep yours down.", 0],
	["The key is in the soda machine, here in the waiting room. Reach into the coin return.", 1],
	["The cage has its own key. The big magnet in X-ray took that one.", 0],
]

@export var screen: ShaderMaterial
@export var tape_note: CaseNote
@export var channel_note: CaseNote
@export var key: Pickup

var right_tape := 1
## In tenths of a MHz, like `tuned`.
var right_channel := 959
var tape := 0
var tuned := 900
## Which line of the message is on, or -1.
var line := -1

var knows_tape := false
var knows_channel := false
var _others: Array[int] = [2, 3]
var _left := 0.0

@onready var _tape_in: AudioStreamPlayer3D = $TapeIn
@onready var _howl: AudioStreamPlayer3D = $Howl
@onready var _voice: AudioStreamPlayer3D = $Voice
@onready var _hiss: AudioStreamPlayer3D = $"../Hiss"
@onready var _hiss_db := _hiss.volume_db
@onready var _boxes: Array[Node] = $Tapes.get_children()


func _ready() -> void:
	tape_note.read.connect(func() -> void: _learn(true, false))
	channel_note.read.connect(func() -> void: _learn(false, true))
	_show_pickup(key, solved)
	_show_picture()


func get_prompt(player: Player) -> String:
	return "" if player.frozen else "Use the television"


func mission() -> int:
	return 2


func title() -> String:
	return "STATIC IN THE WAITING ROOM"


func work_path() -> String:
	return "res://scenes/ui/tv_tuner.tscn"


func step_text() -> String:
	return "SOLVED" if solved else "%d OF 2" % (2 if tape else 1)


func insert(number: int) -> void:
	if is_busy() or number == tape:
		return
	_stop_message()
	tape = number
	_tape_in.play()
	_show_boxes()
	_say("Tape %d is in." % number)
	_changed()


func tune(to: int) -> void:
	to = clampi(to, LOWEST, HIGHEST)
	if to == tuned or is_busy():
		return
	tuned = to
	if line >= 0 and not _is_right():
		_stop_message()
	_changed()


## How well the tape comes in, from 0 to 1.
func clearness() -> float:
	if tape == 0 or is_busy():
		return 0.0
	return clampf(1.0 - float(maxi(absi(tuned - right_channel) - CLOSE_ENOUGH, 0)) / COMES_IN, 0.0, 1.0)


## 0 and 1 belong to the message, 2 and 3 to the other tapes.
func picture() -> int:
	if tape == right_tape or tape == 0:
		return MESSAGE[line][1] if line >= 0 else 0
	return 2 + _others.find(tape)


func play() -> void:
	if is_busy() or line >= 0:
		return
	if tape == 0:
		_say("The recorder is empty.")
		return
	if not _is_right():
		_fail()
		return
	line = -1
	_voice.play()
	_next_line()
	if not solved:
		solved = true
		_learn(true, true)
		_case_file.finish(mission())
		_show_pickup(key, true)
		Settings.buzz(80)
		_changed()


func save_state() -> Dictionary:
	return {"tape": tape, "tuned": tuned, "solved": solved, "knows_tape": knows_tape, "knows_channel": knows_channel}


func load_state(state: Dictionary) -> void:
	if state.get("tape") is float:
		tape = clampi(int(state.tape), 0, TAPES)
	if state.get("tuned") is float:
		tuned = clampi(int(state.tuned), LOWEST, HIGHEST)
	solved = state.get("solved") == true
	knows_tape = state.get("knows_tape") == true
	knows_channel = state.get("knows_channel") == true
	_show_boxes()
	_show_pickup(key, solved)


func _physics_process(delta: float) -> void:
	super(delta)
	if line >= 0:
		_left -= delta
		if _left <= 0.0:
			_next_line()


func _is_right() -> bool:
	return tape == right_tape and absi(tuned - right_channel) <= CLOSE_ENOUGH


func _fail() -> void:
	_howl.play()
	var why := "The set howls and throws the tape out." if tape == right_tape else "Not that tape. The set howls and throws it out."
	tape = 0
	_show_boxes()
	_set_off(why)


func _next_line() -> void:
	line += 1
	if line == MESSAGE.size():
		_stop_message()
		_changed()
		return
	_left = EACH
	_say("TAPE: " + MESSAGE[line][0], true)
	_changed()


func _stop_message() -> void:
	line = -1
	_voice.stop()


func _learn(which_tape: bool, which_channel: bool) -> void:
	knows_tape = knows_tape or which_tape
	knows_channel = knows_channel or which_channel
	_pin()


func _pin() -> void:
	var channel := "%.1f MHz" % (right_channel / 10.0)
	if knows_tape and knows_channel:
		_case_file.pin(mission(), "tape %d, tune to %s" % [right_tape, channel])
	elif knows_tape:
		_case_file.pin(mission(), "tape %d, but what MHz?" % right_tape)
	elif knows_channel:
		_case_file.pin(mission(), "tune to %s, which tape?" % channel)
	if solved:
		_case_file.finish(mission())


## Same night, same answers. FM stations sit on odd tenths.
func _make_answers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/M02" % night)
	right_tape = rng.randi_range(1, TAPES)
	right_channel = LOWEST + 2 * rng.randi_range(5, (HIGHEST - LOWEST) / 2 - 5)
	# Never where the needle waits, or it would be solved by chance.
	if absi(right_channel - 900) <= COMES_IN:
		right_channel += 40
	_others.assign([1, 2, 3].filter(func(number: int) -> bool: return number != right_tape))
	tape_note.text = "NIGHT STAFF\nMy message for you\nis on TAPE %d.\nPharmacy" % right_tape
	channel_note.text = "TV REPAIR\nThe recorder comes in\non %.1f MHz.\nHANDS OFF THE DIAL" % (right_channel / 10.0)
	_pin()
	_show_picture()


func _changed() -> void:
	_show_picture()
	super()


func _show_picture() -> void:
	screen.set_shader_parameter("picture", float(picture()))
	screen.set_shader_parameter("clear", clearness())
	_hiss.volume_db = _hiss_db - 16.0 * clearness()


func _show_boxes() -> void:
	for i in _boxes.size():
		(_boxes[i] as Node3D).visible = tape != i + 1
