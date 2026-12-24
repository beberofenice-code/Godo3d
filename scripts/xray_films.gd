class_name XrayFilms
extends Puzzle
## Mission 04, the four films on the lightbox of the X-ray booth. Film 1 is clipped on, 2 and 3 have slipped, and 4 is in
## the pocket of a lead apron. Each film has a part of one chest and some strokes of a patient number. Lined up, they show
## it. The number opens the lead door to the magnet. A wrong one sounds the buzzer, and film 4 slips again.

const FILMS := 4
const ITEM := "film_4"
## A film is 320 x 400 units. Nearer to its place than this, it clips on.
const SNAP := 9
const FARTHEST := 55
const NEAREST := 28
## The size of one unit on the lightbox, in m.
const UNIT := 0.625 / 400.0
## The strokes of each digit: top, upper left, upper right, middle, lower left, lower right, bottom.
const STROKES: Array[int] = [0b1110111, 0b0100100, 0b1011101, 0b1101101, 0b0101110, 0b1101011, 0b1111011, 0b0100101, 0b1111111, 0b1101111]

## The door that the number opens.
@export var door: SwingDoor

## The last three digits of the patient number.
var right_number := 402
## How far each film is from its place.
var places: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO]
var has_film_4 := false
var entered: Array[int] = [0, 0, 0]
var chosen := 1

## For each film the strokes it has, as [digit, stroke].
var _strokes: Array[Array] = [[], [], [], []]
var seen := false
var _loaded := false

@onready var _shown: Array[Node] = $Shown.get_children()
@onready var _slide: AudioStreamPlayer3D = $Slide
@onready var _clip: AudioStreamPlayer3D = $Clip
@onready var _buzzer: AudioStreamPlayer3D = $Buzzer
@onready var _release: AudioStreamPlayer3D = door.get_node("Release")


func _ready() -> void:
	_show_films()
	_show_door()


func mission() -> int:
	return 4


func title() -> String:
	return "SHADOWS IN THE MARROW"


func work_path() -> String:
	return "res://scenes/ui/film_work.tscn"


func step_text() -> String:
	return "SOLVED" if solved else "%d OF %d" % [clipped(), FILMS]


func get_prompt(player: Player) -> String:
	if player.frozen:
		return ""
	return "Clip film 4 to the lightbox" if player.items.has(ITEM) else "Look at the films"


func interact(player: Player) -> void:
	seen = true
	var brought := player.items.has(ITEM)
	if brought:
		player.items.erase(ITEM)
		has_film_4 = true
		chosen = 3
		_show_films()
	_pin()
	super(player)
	if brought:
		_clip.play()
		_say("Film 4 is back. It hangs crooked.")
	elif not has_film_4:
		_say("Film 4 is gone. A tag on its clip says: in my apron.")


func is_there(film: int) -> bool:
	return film < FILMS - 1 or has_film_4


func is_clipped(film: int) -> bool:
	return is_there(film) and places[film] == Vector2i.ZERO


func clipped() -> int:
	return range(FILMS).filter(is_clipped).size()


func strokes_of(film: int) -> Array:
	return _strokes[film]


func choose(film: int) -> void:
	if is_there(film) and film != chosen:
		chosen = film
		said = ""
		_changed()


## By so many units. A film that is clipped on stays.
func move_film(by: Vector2i) -> void:
	if is_busy() or solved or by == Vector2i.ZERO or not is_there(chosen) or is_clipped(chosen):
		return
	var to := (places[chosen] + by).clampi(-FARTHEST, FARTHEST)
	# Only let_go() clips it on.
	places[chosen] = to if to != Vector2i.ZERO else Vector2i(1, 0)
	_changed()


## Clips the film on if it is near its place.
func let_go() -> void:
	if not is_there(chosen) or is_clipped(chosen):
		return
	if Vector2(places[chosen]).length() > SNAP:
		_slide.play()
		return
	places[chosen] = Vector2i.ZERO
	_clip.play()
	Settings.buzz(20)
	_say("Film %d fits." % (chosen + 1))
	for film in FILMS:
		if is_there(film) and not is_clipped(film):
			chosen = film
			break
	_pin()
	_changed()


## Turns one digit of the number panel.
func turn_digit(place: int, by: int) -> void:
	if is_busy() or solved:
		return
	entered[place] = posmod(entered[place] + by, 10)
	_changed()


## From the keyboard, the digits move up from the right.
func type_digit(digit: int) -> void:
	if is_busy() or solved:
		return
	entered.assign([entered[1], entered[2], digit])
	_changed()


func number_entered() -> int:
	return entered[0] * 100 + entered[1] * 10 + entered[2]


func call_number() -> void:
	if is_busy() or solved:
		return
	if number_entered() != right_number:
		_buzzer.play()
		var why := "No such patient. The buzzer sounds."
		if has_film_4:
			why = "No such patient. The buzzer sounds, and film 4 slips."
			places[3] = _slipped(randi_range(0, 3))
			chosen = 3
		_set_off(why)
		return
	solved = true
	Settings.buzz(80)
	_pin()
	_opens()
	_say("A heavy lock lets go. The lead door is open.")
	_changed()


func _opens() -> void:
	_release.play()
	_show_door()


func save_state() -> Dictionary:
	var at := []
	for place in places:
		at.append([place.x, place.y])
	return {"places": at, "has_film_4": has_film_4, "entered": entered, "solved": solved, "seen": seen}


func load_state(state: Dictionary) -> void:
	var at: Variant = state.get("places")
	if at is Array and at.size() == FILMS:
		for i in FILMS:
			if at[i] is Array and at[i].size() == 2:
				places[i] = Vector2i(int(at[i][0]), int(at[i][1])).clampi(-FARTHEST, FARTHEST)
		_loaded = true
	var digits: Variant = state.get("entered")
	if digits is Array and digits.size() == 3:
		for i in 3:
			entered[i] = clampi(int(digits[i]), 0, 9)
	has_film_4 = state.get("has_film_4") == true
	solved = state.get("solved") == true
	seen = state.get("seen") == true
	_show_films()
	_show_door()


func _pin() -> void:
	if clipped() == FILMS or solved:
		_case_file.pin(mission(), "patient #88-%03d" % right_number)
	elif has_film_4:
		_case_file.pin(mission(), "#88-___  line up the films")
	elif seen:
		_case_file.pin(mission(), "#88-___  film 4: in an apron")
	if solved:
		_case_file.finish(mission())


func _make_answers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/M04" % night)
	right_number = rng.randi_range(101, 999)
	var all := []
	for i in 3:
		for stroke in 7:
			if STROKES[str(right_number)[i].to_int()] & (1 << stroke):
				all.append([i, stroke])
	# Dealt out like cards, so every film has some and none can be missing.
	for i in range(all.size() - 1, 0, -1):
		var other := rng.randi_range(0, i)
		var card: Array = all[i]
		all[i] = all[other]
		all[other] = card
	_strokes = [[], [], [], []]
	for i in all.size():
		_strokes[i % FILMS].append(all[i])
	if not _loaded:
		places[0] = Vector2i.ZERO
		var corner := rng.randi_range(0, 3)
		for film in range(1, FILMS):
			places[film] = _slipped(corner + film, rng)
	_pin()
	_show_films()


## Away from its place to one of the four corners, so that no two films lie alike.
func _slipped(corner: int, rng: RandomNumberGenerator = null) -> Vector2i:
	if rng == null:
		rng = RandomNumberGenerator.new()
	var way := Vector2i(1 if corner & 1 else -1, 1 if corner & 2 else -1)
	return way * Vector2i(rng.randi_range(NEAREST, FARTHEST), rng.randi_range(NEAREST, FARTHEST))


func _changed() -> void:
	_show_films()
	super()


func _show_films() -> void:
	for i in _shown.size():
		var film: Node3D = _shown[i]
		film.visible = is_there(i)
		film.position.x = places[i].x * UNIT
		film.position.y = -places[i].y * UNIT


func _show_door() -> void:
	if solved:
		door.locked = false
