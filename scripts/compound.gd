class_name Compound
extends Puzzle
## Mission 03, the scale on the pharmacy counter. The ledger gives a weight in stock code, and the terminal has the word
## behind the code: its ten letters stand for 1 to 9 and 0. Weights go on the left pan and powder on the right. The drawer
## of the counter opens for the right weight only, and holds the key to Diagnostics. A wrong one rings its bell.

const WORDS: Array[String] = ["NIGHTMARES", "BLACKSMITH", "BANKRUPTCY", "DUPLICATES"]
const WEIGHTS: Array[int] = [500, 200, 100, 100, 50, 20, 20, 10]
## One pinch of powder, in mg.
const PINCH := 10
const MOST_POWDER := 1000
const DRAWER_OUT := 0.27

@export var weight_note: CaseNote
@export var word_note: CaseNote
@export var key: Pickup

var word := WORDS[0]
## In mg.
var right_weight := 310
## Which weights are on the pan, one bit for each.
var on_pan := 0
var powder := 0

var knows_weight := false
var knows_word := false

@onready var _beam: Node3D = $Beam
@onready var _pans: Array[Node3D] = [$Beam/PanLeft, $Beam/PanRight]
@onready var _stack: Node3D = $Beam/PanLeft/Stack
@onready var _mound: Node3D = $Beam/PanRight/Mound
@onready var _drawer: Node3D = $Drawer
@onready var _shut := _drawer.position
@onready var _clink: AudioStreamPlayer3D = $Clink
@onready var _pour: AudioStreamPlayer3D = $Pour
@onready var _bell: AudioStreamPlayer3D = $Bell
@onready var _slide: AudioStreamPlayer3D = $Drawer/Slide


func _ready() -> void:
	weight_note.read.connect(func() -> void: _learn(true, false))
	word_note.read.connect(func() -> void: _learn(false, true))
	_show_pickup(key, solved)
	_show_scale()


func mission() -> int:
	return 3


func title() -> String:
	return "THE PHARMACIST'S COMPOUND"


func work_path() -> String:
	return "res://scenes/ui/scale_work.tscn"


func step_text() -> String:
	return "SOLVED" if solved else "%d OF 2" % (2 if is_level() else 1)


func get_prompt(player: Player) -> String:
	return "" if player.frozen else "Use the scale"


## The weights on the left pan, in mg.
func weights() -> int:
	var sum := 0
	for i in WEIGHTS.size():
		if on_pan & (1 << i):
			sum += WEIGHTS[i]
	return sum


func is_level() -> bool:
	return on_pan != 0 and powder == weights()


## From -1, all the way down on the left, to 1. The smallest difference still shows.
func tilt() -> float:
	var off := powder - weights()
	return signf(off) * lerpf(0.16, 1.0, minf(absf(off) / 250.0, 1.0))


func move_weight(which: int) -> void:
	if is_busy() or solved:
		return
	on_pan ^= 1 << which
	_clink.play()
	said = ""
	_changed()


## In pinches. Negative takes powder off again.
func pour(pinches: int) -> void:
	var to := clampi(powder + pinches * PINCH, 0, MOST_POWDER)
	if is_busy() or solved or to == powder:
		return
	powder = to
	_pour.play()
	said = ""
	_changed()


func use_drawer() -> void:
	if is_busy() or solved:
		return
	if not is_level():
		_say("The pans are not level yet.")
		return
	if powder != right_weight:
		powder = 0
		_bell.play()
		_set_off("Wrong weight. The drawer throws the powder out, and its bell rings.")
		return
	solved = true
	_learn(true, true)
	Settings.buzz(80)
	_opens()
	_say("The drawer slides open. There is a key in it.")
	_changed()


func _opens() -> void:
	_slide.play()
	_drawer.position = _shut
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE) \
			.tween_property(_drawer, "position", _shut + Vector3(0, 0, DRAWER_OUT), 0.7)
	_show_pickup(key, true)


## The weight as it stands in the ledger.
func code() -> String:
	var letters := PackedStringArray()
	for digit in str(right_weight):
		letters.append(word[(int(digit) + 9) % 10])
	return " ".join(letters)


func save_state() -> Dictionary:
	return {"on_pan": on_pan, "powder": powder, "solved": solved, "knows_weight": knows_weight, "knows_word": knows_word}


func load_state(state: Dictionary) -> void:
	if state.get("on_pan") is float:
		on_pan = int(state.on_pan) & ((1 << WEIGHTS.size()) - 1)
	if state.get("powder") is float:
		powder = clampi(int(state.powder) / PINCH * PINCH, 0, MOST_POWDER)
	solved = state.get("solved") == true
	knows_weight = state.get("knows_weight") == true
	knows_word = state.get("knows_word") == true
	if solved:
		_drawer.position = _shut + Vector3(0, 0, DRAWER_OUT)
	_show_pickup(key, solved)
	_show_scale()


func _learn(the_weight: bool, the_word: bool) -> void:
	knows_weight = knows_weight or the_weight
	knows_word = knows_word or the_word
	_pin()


func _pin() -> void:
	if solved:
		_case_file.pin(mission(), "Rx weight, %d mg" % right_weight)
		_case_file.finish(mission())
	elif knows_weight and knows_word:
		_case_file.pin(mission(), "%s mg, word %s" % [code(), word])
	elif knows_weight:
		_case_file.pin(mission(), "%s mg, in what code?" % code())
	elif knows_word:
		_case_file.pin(mission(), "stock code %s" % word)


func _make_answers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/M03" % night)
	word = WORDS[rng.randi_range(0, WORDS.size() - 1)]
	right_weight = rng.randi_range(12, 89) * PINCH
	weight_note.text = "Rx  NIGHT STAFF\nKey to Diagnostics:\ncounter drawer.\nIt opens for\n%s mg" % code()
	weight_note.says = "Rx, night staff. The key to Diagnostics is in the counter drawer. It opens for %s mg of powder, in stock code." % code()
	word_note.text = "STOCK CODE\n%s\n1 2 3 4 5 6 7 8 9 0" % " ".join(word.split(""))
	word_note.says = "The stock code is %s. %s is 1, %s is 2, and so on. The last letter, %s, is 0." % [word, word[0], word[1], word[9]]
	_pin()


func _changed() -> void:
	_show_scale()
	super()


func _show_scale() -> void:
	_beam.rotation.z = -tilt() * 0.24
	for pan in _pans:
		pan.rotation.z = -_beam.rotation.z
	_stack.visible = on_pan != 0
	_stack.scale.y = 0.4 + weights() / 500.0
	_mound.visible = powder > 0
	_mound.scale = Vector3.ONE * (0.4 + 0.6 * sqrt(float(powder) / MOST_POWDER))
