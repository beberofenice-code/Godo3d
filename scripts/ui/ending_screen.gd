class_name EndingScreen
extends CanvasLayer
## The last picture, sheet 01d: the toe tag of case 14. Its line for the name was blank. Now it writes itself, and it is the
## name of whoever was played. Cut to black, and back to the main menu.

const RISES := 0.8
const WAITS := 1.6
const PER_LETTER := 0.38
const READ_FOR := 2.6
const BLACK_FOR := 2.2
const LEAVES_AFTER := 9.0

@export_file("*.tscn") var main_menu_scene := ""

var name_shown := ""
var over := false
var _can_leave := false
## It was a co-op match.
var _together := false

@onready var _tag: Control = %Tag
@onready var _name: Label = %Name
@onready var _black: ColorRect = %Black
@onready var _end: Control = %End
@onready var _scratch: AudioStreamPlayer = $Scratch
@onready var _cut: AudioStreamPlayer = $Cut


func _ready() -> void:
	hide()


## The wind stops with the picture.
func play(player: Player, wind: AudioStreamPlayer) -> void:
	_together = Network.in_match()
	if _together and not Network.it.is_host():
		# The host goes a little later, or the others would not hear of the end.
		Network.it.leave.call_deferred()
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.hud.show_working(true)
	(get_tree().get_first_node_in_group("case_file") as CaseFile).finish(10)
	_name.text = ""
	_black.hide()
	_end.hide()
	show()
	var rest := _tag.position.y
	_tag.position.y = rest + 700.0
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_tag, "position:y", rest, RISES)
	tween.tween_interval(WAITS)
	await tween.finished
	if _together:
		Network.it.leave()
	for letter in _players_name():
		name_shown += letter
		_name.text = name_shown
		_scratch.pitch_scale = randf_range(0.9, 1.1)
		_scratch.play()
		Settings.buzz(20)
		await get_tree().create_timer(PER_LETTER).timeout
	await get_tree().create_timer(READ_FOR).timeout
	_black.show()
	_cut.play()
	wind.stop()
	Settings.buzz(400)
	over = true
	# A try-out skipped half the game.
	var result := OK if SaveGame.is_try_out() or _together else Progress.finish(GameSession.character_id())
	if result != OK:
		push_error("Keeping the ending failed: " + error_string(result))
	await get_tree().create_timer(BLACK_FOR).timeout
	_end.show()
	Music.end()
	_can_leave = true
	await get_tree().create_timer(LEAVES_AFTER).timeout
	_leave()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	# Nothing behind it answers any more, not even the pause menu.
	get_viewport().set_input_as_handled()
	if _can_leave and event.is_pressed() and not event.is_echo():
		_leave()


func _leave() -> void:
	if not _can_leave:
		return
	_can_leave = false
	get_tree().change_scene_to_file(main_menu_scene)


func _players_name() -> String:
	var who := GameSession.selected_character
	if who == null:
		who = load(SaveGame.character_path(GameSession.character_id()))
	return who.display_name.to_upper()
