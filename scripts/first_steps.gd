class_name FirstSteps
extends Node
## The first minute of a new game: how to look, walk, use the lamp and crouch, and that he can hide. Each tip goes as soon as
## he has done it. Until then neither Dr. Jose nor the nurse comes, see scripts/visit_director.gd.
##
## Not on HARD, in co-op, in a quarantine shift, or from a save.

## A tip is gone after this long at the latest, in s. The next comes after a breath.
const LONGEST := 18.0
const BREATH := 0.7
## The last one is only to be read.
const READS := 7.0

## In radians and m, until he has done it.
const LOOKS := 0.9
const WALKS := 2.5

## The first five are those of Waipu. The others are for Craben, see scripts/craben/craben_steps.gd.
enum Tip { LOOK, WALK, LIGHT, CROUCH, HIDE, TAKE, HIT, BACK }

const TOUCH: Array[String] = [
	"Slide your right thumb across the screen to look around.",
	"Push the stick with your left thumb to walk.",
	"Tap LIGHT to turn your lamp off, and tap it again for on. They see the light from far away.",
	"Tap CROUCH to get low. Slow and low, you are hardly heard or seen.",
	"You are not alone in here. When you hear somebody come, hide: under a bed, or in a locker.",
	"Look at a thing and tap INTERACT to take it or read it.",
	"Tap ATTACK to hit. Look down at the light in his chest: that hurts him twice as much.",
	"When he lifts his arm, step back. Then hit him again.",
]
const KEYS: Array[String] = [
	"Move the mouse to look around.",
	"Walk with W, A, S and D.",
	"Press F to turn your lamp off, and again for on. They see the light from far away.",
	"Press C to get low. Slow and low, you are hardly heard or seen.",
	"You are not alone in here. When you hear somebody come, hide: under a bed, or in a locker.",
	"Look at a thing and press E to take it or read it.",
	"Click to hit. Look down at the light in his chest: that hurts him twice as much.",
	"When he lifts his arm, step back. Then hit him again.",
]
const POINTS_AT: Array[String] = [TouchControls.LOOK, TouchControls.STICK, TouchControls.LIGHT, "crouch", "", TouchControls.USE, TouchControls.ATTACK, ""]

## The tests start without it, and set this if they want it.
static var for_tests := false
## No monster comes meanwhile.
static var is_on := false

## The tips of this level, one after another.
var order: Array[Tip] = [Tip.LOOK, Tip.WALK, Tip.LIGHT, Tip.CROUCH, Tip.HIDE]
var tip := Tip.LOOK

var _since := 0.0
var _pause := BREATH
var _did := 0.0
var _switched := 0
var _facing := 0.0
var _at := Vector3.ZERO
var _was_lit := true

@onready var _player: Player = $"../Player"


func _ready() -> void:
	is_on = not SaveGame.resuming and not Network.in_match() and not ShiftDirector.is_on() and Difficulty.now() != "hard" \
			and (for_tests or not Settings.is_testing())
	set_physics_process(is_on)


func _exit_tree() -> void:
	is_on = false


func _physics_process(delta: float) -> void:
	if _player.frozen and _player.hidden_in == null:
		# At a puzzle, or caught. The tip waits.
		_show(false)
		return
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0 and not _is_time():
			_pause = BREATH
		elif _pause <= 0.0:
			_begin()
		return
	_show(true)
	_since += delta
	if _has_done() or _since > LONGEST:
		_next()


func _begin() -> void:
	_since = 0.0
	_did = 0.0
	_switched = 0
	_facing = _player.rotation.y
	_at = _player.global_position
	_was_lit = _player.flashlight.visible


func _next() -> void:
	_show(false)
	_pause = BREATH
	if tip == order[-1]:
		is_on = false
		set_physics_process(false)
		return
	tip = order[order.find(tip) + 1]


## May the next one come? Else it waits.
func _is_time() -> bool:
	return true


func _show(on: bool) -> void:
	var says := (TOUCH if DisplayServer.is_touchscreen_available() else KEYS)[tip] if on else ""
	if _player.hud.goal.tip != says:
		_player.hud.goal.show_tip(says)
		_player.hud.touch.pointed_at = POINTS_AT[tip] if on else ""


func _has_done() -> bool:
	match tip:
		Tip.LOOK:
			_did += absf(angle_difference(_facing, _player.rotation.y))
			_facing = _player.rotation.y
			return _did > LOOKS
		Tip.WALK:
			return _player.global_position.distance_to(_at) > WALKS
		Tip.LIGHT:
			if _player.flashlight.visible != _was_lit:
				_was_lit = not _was_lit
				_switched += 1
			return _switched >= 2
		Tip.CROUCH:
			return _player.crouched
	return _since > READS or _player.hidden_in != null
