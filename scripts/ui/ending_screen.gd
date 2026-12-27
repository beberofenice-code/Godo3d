class_name EndingScreen
extends CanvasLayer
## What comes after the ride out of the gate: the clip "October 1988" (scripts/october_clip.gd), and then, over the road in
## the morning, the log of the ambulance, in Pedro's hand. The names of the patients who are out write themselves, and then
## the name of whoever was played. One last picture, cut to black, and back to the main menu.

const FADES := 0.7
## Seconds on the road before the log, and those it needs to come and go.
const ROAD_FOR := 5.8
const RISES := 0.8
const GOES := 0.5
const WAITS := 0.6
const PER_LETTER := 0.09
const PER_LINE := 0.45
const READ_FOR := 2.6
const BLACK_FOR := 2.2
const LEAVES_AFTER := 9.0
## The host of a match goes a little later, or the others would not hear of the end.
const HOST_GOES_AFTER := 2.4

@export_file("*.tscn") var main_menu_scene := ""
@export_file("*.tscn") var clip_scene := ""

@export var patients: Patients

var name_shown := ""
## The patients on the page.
var rows := PackedStringArray()
var over := false
## It was a co-op match, even if the others are gone by now.
var together := false
var clip: OctoberClip
var _can_leave := false

@onready var _page: Control = %Page
@onready var _dim: ColorRect = $Root/Dim
@onready var _names: Label = %Names
@onready var _name: Label = %Name
@onready var _black: ColorRect = %Black
@onready var _end: Control = %End
@onready var _scratch: AudioStreamPlayer = $Scratch
@onready var _cut: AudioStreamPlayer = $Cut


func _ready() -> void:
	hide()


## While they still bring the patients out, so that nobody waits for the clip later.
func prepare() -> void:
	ResourceLoader.load_threaded_request(clip_scene)


## Who tells the story: somebody who is on the ambulance.
func teller() -> String:
	for id: String in OctoberClip.TELLERS:
		if patients.is_safe(id):
			return id
	return OctoberClip.TELLERS.keys()[0]


## The wind stops with the picture. The clip needs the ambulance for the morning, and the moon has to be gone by then.
func play(player: Player, wind: AudioStreamPlayer, car: RescueAmbulance = null, moon: Node3D = null) -> void:
	together = together or Network.in_match()
	_leave_match()
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.hud.show_working(true)
	(get_tree().get_first_node_in_group("case_file") as CaseFile).finish(10)
	# Kept before the clip: he is out, whoever puts the phone away now. A try-out skipped half the game.
	var result := OK if SaveGame.is_try_out() or together else Progress.finish(GameSession.character_id())
	if result != OK:
		push_error("Keeping the ending failed: " + error_string(result))
	_name.text = ""
	_names.text = ""
	_end.hide()
	_page.hide()
	_dim.modulate.a = 0.0
	_black.modulate.a = 0.0
	_black.show()
	show()
	await create_tween().tween_property(_black, "modulate:a", 1.0, FADES).finished
	wind.stop()
	player.hud.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if moon:
		moon.hide()
	var prepared := ResourceLoader.load_threaded_get_status(clip_scene) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	var scene: PackedScene = ResourceLoader.load_threaded_get(clip_scene) if prepared else load(clip_scene)
	clip = scene.instantiate()
	clip.ambulance = car
	clip.patients = patients
	get_parent().add_child(clip)
	await clip.get_ready(teller())
	_black.hide()
	clip.play()
	await clip.morning_came
	Music.end()
	await get_tree().create_timer(ROAD_FOR).timeout
	await _show_log()
	Music.fade_out()
	clip.show_hand()
	await clip.hand_shown
	_black.show()
	_cut.play()
	Settings.buzz(400)
	over = true
	clip.stop()
	await get_tree().create_timer(BLACK_FOR).timeout
	_end.show()
	Music.end()
	_can_leave = true
	await get_tree().create_timer(LEAVES_AFTER).timeout
	_leave()


## The page comes up, writes itself, stays for a while and goes.
func _show_log() -> void:
	var rest := _page.position.y
	_page.position.y = rest + 700.0
	_page.show()
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_page, "position:y", rest, RISES)
	tween.parallel().tween_property(_dim, "modulate:a", 1.0, RISES)
	tween.tween_interval(WAITS)
	await tween.finished
	for title in patients.names():
		rows.append(title)
		await _write(_names, title)
		_names.text += "\n"
	name_shown = _players_name()
	await _write(_name, name_shown)
	await get_tree().create_timer(READ_FOR).timeout
	tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(_page, "position:y", rest + 700.0, GOES)
	tween.parallel().tween_property(_dim, "modulate:a", 0.0, GOES)
	await tween.finished
	_page.hide()
	_page.position.y = rest


## Everybody sees the rest on their own.
func _leave_match() -> void:
	if not Network.in_match():
		return
	if not Network.it.is_host():
		Network.it.leave.call_deferred()
		return
	await get_tree().create_timer(HOST_GOES_AFTER).timeout
	if Network.in_match():
		Network.it.leave()


## One letter after the other.
func _write(on: Label, text: String) -> void:
	for letter in text:
		on.text += letter
		_scratch.pitch_scale = randf_range(0.9, 1.1)
		_scratch.play()
		Settings.buzz(20)
		await get_tree().create_timer(PER_LETTER).timeout
	await get_tree().create_timer(PER_LINE).timeout


func _input(event: InputEvent) -> void:
	if not visible:
		return
	# Nothing behind it answers any more, not even the pause menu.
	get_viewport().set_input_as_handled()
	if clip:
		clip.touched(event)
	if _can_leave and event.is_pressed() and not event.is_echo():
		_leave()


func _leave() -> void:
	if not _can_leave:
		return
	_can_leave = false
	PauseMenu.forget()
	get_tree().change_scene_to_file(main_menu_scene)


func _players_name() -> String:
	var who := GameSession.selected_character
	if who == null:
		who = load(SaveGame.character_path(GameSession.character_id()))
	return who.display_name.to_upper()
