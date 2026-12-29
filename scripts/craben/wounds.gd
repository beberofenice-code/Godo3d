class_name Wounds
extends Node
## What Harry can take, sheet 08_fighting: three wounds, on EASY four and on HARD two. Red edges on the screen show how many
## he has. A bandage heals one: it takes four seconds, and he is slow and cannot fight meanwhile.
##
## The first doctor cannot kill him: he only throws him down, and the last wound never comes. After that the last one is the
## last one, and he starts again where the level saved, see scripts/craben/craben.gd.

signal died

const BANDAGE := "bandage"
const TAKES := 4.0
const EDGES := preload("res://assets/craben/wounds.gdshader")

var count := 0
## The last wound counts.
var deadly := false

var _wraps := 0.0
var _shown := 0.0
var _flash := 0.0
var _told := false
var _edges := ColorRect.new()
var _ring := Ring.new()
var _paint := ShaderMaterial.new()

@onready var _player: Player = get_parent()


## How far the bandage is, round the middle of the screen.
class Ring extends Control:
	var done := 0.0

	func _draw() -> void:
		draw_arc(size / 2.0, 34.0, 0.0, TAU, 48, Color("141a22b8"), 8.0, true)
		draw_arc(size / 2.0, 34.0, -PI / 2.0, -PI / 2.0 + TAU * done, 48, Color("eef3f8"), 5.0, true)


func _ready() -> void:
	_paint.shader = EDGES
	_edges.material = _paint
	_player.hud.add_child(_ring)
	_player.hud.add_child(_edges)
	_player.hud.move_child(_edges, 0)
	for part: Control in [_edges, _ring]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		part.visible = false


func most() -> int:
	return int(Difficulty.of("wounds"))


func is_wrapping() -> bool:
	return _wraps > 0.0


func is_dead() -> bool:
	return count >= most()


## One more.
func take() -> void:
	if is_dead():
		return
	count = mini(count + 1, most() if deadly else most() - 1)
	_flash = 1.0
	_stop()
	if is_dead():
		died.emit()
		return
	if not _told and _player.items.has(BANDAGE):
		_told = true
		_player.hud.show_message("You are hurt. " + ("Tap the bandage down there" if DisplayServer.is_touchscreen_available() else "Press H") + " to heal a wound.")


## Round the wound.
func wrap_up() -> void:
	if is_wrapping() or _player.frozen:
		return
	if not _player.items.has(BANDAGE):
		_player.hud.show_message("No bandage.")
	elif count == 0:
		_player.hud.show_message("You are not hurt. Keep the bandage for later.")
	else:
		_wraps = TAKES
		_player.snagged = TAKES
		Sounds.on(_player, "bandage")


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("bandage"):
		wrap_up()
	if is_wrapping():
		_wraps -= delta
		_ring.done = 1.0 - _wraps / TAKES
		_ring.queue_redraw()
		if _wraps <= 0.0:
			_heal()
	_ring.visible = is_wrapping()


## Co-op: on his feet again, and one more blow does not throw him down for good yet.
func helped_up() -> void:
	_stop()
	count = mini(count, maxi(0, most() - 2))


## Somebody has taken care of all of them.
func heal_all() -> void:
	_stop()
	count = 0


func _heal() -> void:
	_stop()
	_player.items.erase(BANDAGE)
	count -= 1
	var left := _player.items.count(BANDAGE)
	_player.hud.show_message("Better. " + ("That was the last bandage." if left == 0 else "%d left." % left))


func _stop() -> void:
	if _wraps > 0.0:
		_player.snagged = 0.0
		var sound: AudioStreamPlayer = _player.get_node_or_null("Sound_bandage")
		if sound:
			sound.stop()
	_wraps = 0.0


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, 1.1 * delta)
	_shown = move_toward(_shown, float(count) / most(), 0.9 * delta)
	_edges.visible = _shown > 0.0 or _flash > 0.0
	if _edges.visible:
		_paint.set_shader_parameter("hurt", _shown)
		_paint.set_shader_parameter("flash", _flash)
