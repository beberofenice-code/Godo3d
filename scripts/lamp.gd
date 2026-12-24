class_name Lamp
extends Node
## The battery of Lukas's lamp. It only runs down while the lamp is on. Almost empty, the light gets weak and flickers,
## but it never goes out: nobody should get stuck in the dark.

## Seconds of light in one battery.
const LASTS := 600.0
## Below this much charge the light fades, down to FAINT of its strength.
const WEAK := 0.1
const FAINT := 0.3
## A dip in the light: how much is left, for how long, and the pause between two. Slow enough for sensitive eyes.
const DIP := 0.45
const DIP_FOR := Vector2(0.05, 0.14)
const DIP_EVERY := Vector2(0.6, 3.5)
## Fuller than this, a spare would be wasted.
const STILL_GOOD := 0.8

## What a smothered lamp still gives.
const SMOTHERED := 0.12

const SPARE := "battery"

## 1 is full, 0 is empty.
var charge := 1.0
## Something near makes the light weak: 0 not at all, 1 most.
var smothered := 0.0

var _warned := false
var _out_for := 0.0
var _dip := 0.0
var _until_dip := 1.0

@onready var _player: Player = owner
@onready var _light: SpotLight3D = _player.get_node("Head/Camera/Flashlight")
@onready var _full_energy := _light.light_energy
@onready var _click: AudioStreamPlayer = $Click


func _physics_process(delta: float) -> void:
	if _player.frozen:
		return
	if Input.is_action_just_pressed("change_battery"):
		change()
	if _light.visible:
		charge = maxf(0.0, charge - delta / LASTS)
	if is_weak() and not _warned:
		_warned = true
		_player.hud.show_message("The lamp is getting weak." + (" Put in a spare battery." if _player.items.has(SPARE) else ""))


func _process(delta: float) -> void:
	var strength := 1.0
	if is_weak():
		strength = lerpf(FAINT, 1.0, charge / WEAK)
		_dip -= delta
		_until_dip -= delta
		if _until_dip <= 0.0:
			_dip = randf_range(DIP_FOR.x, DIP_FOR.y)
			_until_dip = randf_range(DIP_EVERY.x, DIP_EVERY.y)
		if _dip > 0.0:
			strength *= DIP
	if _out_for > 0.0:
		_out_for -= delta
		strength = 0.0
	_light.light_energy = _full_energy * strength * lerpf(1.0, SMOTHERED, smothered)


func is_weak() -> bool:
	return charge < WEAK


## For a blink, however full it is.
func go_out(seconds: float) -> void:
	_out_for = seconds


## Puts in a spare, if he has one and it is worth it.
func change() -> void:
	if not _player.items.has(SPARE):
		_player.hud.show_message("No spare battery.")
	elif charge > STILL_GOOD:
		_player.hud.show_message("The lamp is still good. Keep the spare for later.")
	else:
		_player.items.erase(SPARE)
		charge = 1.0
		_warned = false
		_click.play()
		var left := _player.items.count(SPARE)
		_player.hud.show_message("A new battery in the lamp. " + ("That was the last one." if left == 0 else "%d left." % left))


func save_state() -> Dictionary:
	return {"charge": charge}


func load_state(state: Dictionary) -> void:
	var saved: Variant = state.get("charge")
	charge = clampf(saved, 0.0, 1.0) if saved is float else 1.0
	_warned = is_weak()
