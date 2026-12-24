class_name CassettePlayer
extends Puzzle
## Mission 07, the cassette player in the children's room. Its tape runs at the wrong speed. The dots of the strobe stand
## still when the speed is right, and only then the four notes of the lullaby can be told apart. The chalk dots on the
## mural give each animal a note. Pressed in the order of the song, they open the pane in the mural.
## Afterwards it is only a cassette player.

## One note of the song begins: 0 to 3.
signal note(index: int)

const ANIMALS: Array[String] = ["RABBIT", "BEAR", "OWL", "DEER", "FOX"]
const NOTES := 4
## The dial, in steps of 2 % of the speed.
const MOST := 20
const STEP := 0.02
## How far off the tape is at least.
const LEAST_OFF := 5
## The five notes of the mural, in semitones.
const TONES: Array[int] = [0, 2, 4, 7, 9]
const NOTE_TIME := 0.8
const PAUSE := 1.6

@export var marks: MuralMarks
@export var niche: MuralNiche

## Chalk dots of each animal, 1 to 5.
var dots: Array[int] = [1, 2, 3, 4, 5]
## The animals of the song, as places in ANIMALS.
var song: Array[int] = [0, 1, 2, 3]
var right_speed := LEAST_OFF
var speed := 0
var pressed: Array[int] = []

var knows_marks := false
var knows_drawing := false
## The place of the note that sounds, or -1.
var sounding := -1

var _at := 0.0

@onready var _tape: AudioStreamPlayer3D = $Tape
@onready var _box: AudioStreamPlayer3D = $Note
@onready var _scream: AudioStreamPlayer3D = $Scream
@onready var _click: AudioStreamPlayer3D = $Click
@onready var _reels: Array[Node3D] = [$ReelLeft, $ReelRight]


func _ready() -> void:
	marks.read.connect(func() -> void:
		knows_marks = true
		_pin())
	niche.read.connect(func() -> void:
		knows_drawing = true
		_pin())


func mission() -> int:
	return 7


func title() -> String:
	return "LULLABY BEHIND SEALED GLASS"


func work_path() -> String:
	return "res://scenes/ui/tape_work.tscn"


func step_text() -> String:
	return "SOLVED" if solved else "%d OF 2" % (2 if in_tune() else 1)


func get_prompt(player: Player) -> String:
	if player.frozen:
		return ""
	if not solved:
		return "Look at the cassette player"
	return "Stop the tape" if _tape.playing else "Play the tape"


func interact(player: Player) -> void:
	_click.play()
	if solved:
		if _tape.playing:
			_tape.stop()
		else:
			_tape.play()
		return
	_at = 0.0
	pressed.clear()
	super(player)
	_pin()


func _process(delta: float) -> void:
	var runs := is_working()
	if runs:
		_run(delta)
	else:
		sounding = -1
	if runs or _tape.playing:
		for reel in _reels:
			reel.rotate_object_local(Vector3.UP, -2.2 * delta * (pace() if runs else 1.0))


## The tape turns while he works on it.
func is_working() -> bool:
	return not solved and not is_busy() and _player != null and _player.puzzle != null


func _run(delta: float) -> void:
	_at = fmod(_at + delta * pace(), NOTES * NOTE_TIME + PAUSE)
	var now := int(_at / NOTE_TIME)
	if now >= NOTES:
		now = -1
	if now == sounding:
		return
	sounding = now
	if now >= 0:
		_box.pitch_scale = pow(2.0, TONES[dots[song[now]] - 1] / 12.0) * pace()
		_box.play()
		note.emit(now)


## How fast the tape runs. 1: as it should.
func pace() -> float:
	return 1.0 + off() * STEP


func off() -> int:
	return speed - right_speed


func in_tune() -> bool:
	return speed == right_speed


func turn(by: int) -> void:
	if solved or is_busy():
		return
	var to := clampi(speed + by, -MOST, MOST)
	if to == speed:
		return
	speed = to
	said = "The song is clear now." if in_tune() else ""
	pressed.clear()
	_changed()


func press(animal: int) -> void:
	if solved or is_busy():
		return
	if not in_tune():
		_say("The tape %s. Set its speed first." % ("drags" if off() < 0 else "races"))
		return
	said = ""
	pressed.append(animal)
	if pressed.size() < NOTES:
		_changed()
		return
	if pressed != song:
		pressed.clear()
		_scream.play()
		_set_off("Wrong. The tape screams. Out in the corridor, someone stops.")
		return
	solved = true
	knows_marks = true
	sounding = -1
	_pin()
	Settings.buzz(80)
	_opens()
	_say("The lullaby plays to its end. In the painted forest, glass slides down.")
	_changed()


func _opens() -> void:
	_tape.play()
	niche.open()


func save_state() -> Dictionary:
	return {"speed": speed, "solved": solved, "marks": knows_marks, "drawing": knows_drawing}


func load_state(state: Dictionary) -> void:
	speed = clampi(int(state.get("speed", 0)), -MOST, MOST)
	solved = state.get("solved") == true
	knows_marks = state.get("marks") == true
	knows_drawing = state.get("drawing") == true


func _pin() -> void:
	if solved:
		_case_file.pin(mission(), " ".join(song.map(func(animal: int) -> String: return ANIMALS[animal])))
		_case_file.finish(mission())
	elif knows_marks:
		_case_file.pin(mission(), "chalk dots: a note per animal")
	elif _player:
		_case_file.pin(mission(), "the tape runs at a wrong speed")
	# Mission 08 may have written more since.
	if knows_drawing and not _case_file.lines.has(8):
		_case_file.pin(8, "chalk: count the rings")
	changed.emit()


func _make_answers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/M07" % night)
	right_speed = rng.randi_range(LEAST_OFF, MOST - 2) * (1 if rng.randi_range(0, 1) else -1)
	var left: Array = range(1, ANIMALS.size() + 1)
	for i in ANIMALS.size():
		dots[i] = left.pop_at(rng.randi_range(0, left.size() - 1))
	left = range(ANIMALS.size())
	for i in NOTES:
		song[i] = left.pop_at(rng.randi_range(0, left.size() - 1))
	marks.show_dots(dots)
	if solved:
		niche.open(true)
	_pin()
