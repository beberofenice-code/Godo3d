class_name FuseBox
extends StaticBody3D
## The box of the yard generator beside the ambulance doors. One fuse is missing: the spare is in the cafeteria freezer.
## With it in, the generator out in the yard can be cranked, see yard_generator.gd. It feeds the second floor ward: tubes,
## call lamps and heart monitors.

## By hand. Not when a save is loaded.
signal clunked
signal switched_on
signal note_read

const FUSE := "generator_fuse"
const CRANK := "The fuse is in, but WARD 2 stays red. The lid says: CRANK BY HAND, YARD, WEST END."

## The fuse is in.
var on := false
## The generator runs.
var feeding := false
## In a save from before the generator had to be cranked, the fuse alone was enough.
var was_enough := false

@onready var _fuse: Node3D = $Fuse
@onready var _red: Node3D = $Red
@onready var _green: Node3D = $Green
@onready var _glow: OmniLight3D = $Glow
@onready var _clunk: AudioStreamPlayer3D = $Clunk


func get_prompt(player: Player) -> String:
	if feeding:
		return ""
	return "Put the fuse in" if player.items.has(FUSE) else "Look at the fuse box"


func needed_item(_player: Player) -> String:
	return "" if on else FUSE


func interact(player: Player) -> void:
	if feeding:
		return
	if on:
		player.hud.show_message(CRANK)
		return
	if not player.items.has(FUSE):
		note_read.emit()
		player.hud.show_message("One fuse is missing. A note in the door: SPARE FUSE, WALK-IN FREEZER, CAFETERIA.")
		return
	player.items.erase(FUSE)
	switch_on()
	Settings.buzz(120)
	player.hud.show_message(CRANK)


## At once: without a sound, for a loaded save.
func switch_on(at_once := false) -> void:
	if on:
		return
	on = true
	_fuse.visible = true
	if not at_once:
		_clunk.play()
		clunked.emit()
	switched_on.emit()


func feed() -> void:
	feeding = true
	_red.visible = false
	_green.visible = true
	_glow.light_color = Color(0.39, 0.96, 0.6)


func save_state() -> Dictionary:
	return {"on": on, "by_hand": true}


func load_state(state: Dictionary) -> void:
	if state.get("on") == true:
		switch_on(true)
		was_enough = not state.has("by_hand")


## In co-op somebody else has put the fuse in.
func take_state(state: Dictionary) -> void:
	if state.on:
		switch_on()
