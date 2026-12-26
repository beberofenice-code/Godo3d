class_name AmbulanceDoors
extends Node3D
## The west leaf of the ambulance doors, sheet 03. There is no power for them, so he pushes it into the wall by hand. The
## bent east leaf stays where it is. He can pull it shut again, from both sides.

## By hand. Not when a save is loaded.
signal slid

const SLIDES := -1.36
const TAKES := 1.4
const ORDERS := ["shut_by_hand"]
## Nearer to the threshold than this he is in the way, and this far to the side.
const IN_THE_WAY := Vector2(1.1, 0.5)
## Nearer than this something that hunts holds it open.
const TOO_NEAR := 2.0
## Only the hand finds what is on it, see Gate.
const HANDLE_LAYER := 8

var is_open := false
## Open now, or shut again since. The cover outside is gone, and he sees the yard through the glass.
var was_opened := false

var _tween: Tween
## Fills the doorway while the leaf is in the wall, so that he can reach for it.
var _doorway: CollisionShape3D

@onready var _closed := global_position
@onready var _seal: Node3D = $"../SealOutside"
@onready var _sound: AudioStreamPlayer3D = $"../Slide"


func _ready() -> void:
	var handle := StaticBody3D.new()
	handle.top_level = true
	handle.collision_layer = HANDLE_LAYER
	handle.collision_mask = 0
	_doorway = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.38, 2.6, 0.06)
	_doorway.shape = box
	_doorway.disabled = true
	handle.add_child(_doorway)
	add_child(handle)
	handle.global_position = _closed


func get_prompt(_player: Player) -> String:
	if _tween and _tween.is_running():
		return ""
	return "Pull the glass door shut" if is_open else "Push the glass door open"


func interact(player: Player) -> void:
	if _tween and _tween.is_running():
		return
	if is_open:
		_shut_by(player)
		return
	Settings.buzz(60)
	if not was_opened:
		player.hud.show_message("It scrapes into the wall. Cold air comes in.")
	_push()


func _shut_by(player: Player) -> void:
	for threat: Node3D in get_tree().get_nodes_in_group("threats"):
		if threat.global_position.distance_to(_closed * Vector3(1, 0, 1)) < TOO_NEAR:
			player.hud.show_message("Too late to shut it.")
			return
	if _stands_in_it(player):
		player.hud.show_message("You are in the way. Step back a little.")
	elif Team.others().any(_stands_in_it):
		player.hud.show_message("Somebody is in the way.")
	else:
		SharedWorld.order(self, "shut_by_hand")


func _stands_in_it(who: Node3D) -> bool:
	var off := (who.global_position - _closed).abs()
	return off.x < IN_THE_WAY.x and off.z < IN_THE_WAY.y


func shut_by_hand() -> void:
	if not is_open:
		return
	is_open = false
	_doorway.set_deferred("disabled", true)
	_sound.play()
	# At once, so that nobody walks into the glass while it comes.
	set("use_collision", true)
	_slide_to(_closed.x)


func _slide_to(x: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, "global_position:x", x, TAKES)


func _push() -> void:
	_sound.play()
	open()
	slid.emit()


func open(at_once := false) -> void:
	if is_open:
		return
	is_open = true
	_uncover()
	set("use_collision", false)
	_doorway.set_deferred("disabled", false)
	if at_once:
		global_position.x = _closed.x + SLIDES
		return
	_slide_to(_closed.x + SLIDES)


func _uncover() -> void:
	was_opened = true
	_seal.visible = false
	_seal.set("use_collision", false)


func save_state() -> Dictionary:
	return {"open": is_open, "was_opened": was_opened}


func load_state(state: Dictionary) -> void:
	if state.get("open") == true:
		open(true)
	elif state.get("was_opened") == true:
		_uncover()


## In co-op somebody else has pushed it, or pulled it shut.
func take_state(state: Dictionary) -> void:
	if state.open and not is_open:
		_push()
	elif not state.open and is_open:
		shut_by_hand()
