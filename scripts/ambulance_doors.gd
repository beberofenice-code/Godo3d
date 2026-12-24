class_name AmbulanceDoors
extends Node3D
## The west leaf of the ambulance doors, sheet 03. There is no power for them, so he pushes it into the wall by hand. The
## bent east leaf stays where it is. It stays open.

## By hand. Not when a save is loaded.
signal slid

const SLIDES := -1.36
const TAKES := 1.4

var is_open := false

@onready var _seal: Node3D = $"../SealOutside"
@onready var _sound: AudioStreamPlayer3D = $"../Slide"


func get_prompt(_player: Player) -> String:
	return "" if is_open else "Push the glass door open"


func interact(player: Player) -> void:
	if is_open:
		return
	Settings.buzz(60)
	player.hud.show_message("It scrapes into the wall. Cold air comes in.")
	_push()


func _push() -> void:
	_sound.play()
	open()
	slid.emit()


func open(at_once := false) -> void:
	if is_open:
		return
	is_open = true
	_seal.visible = false
	_seal.set("use_collision", false)
	set("use_collision", false)
	if at_once:
		position.x += SLIDES
		return
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE) \
			.tween_property(self, "position:x", position.x + SLIDES, TAKES)


func save_state() -> Dictionary:
	return {"open": is_open}


func load_state(state: Dictionary) -> void:
	if state.get("open") == true:
		open(true)


## In co-op somebody else has pushed it.
func take_state(state: Dictionary) -> void:
	if state.open and not is_open:
		_push()
