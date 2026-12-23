class_name FuseBox
extends StaticBody3D
## The box of the yard generator beside the ambulance doors. One fuse is missing: the spare is in the cafeteria freezer.
## With it in, the generator out in the yard starts and feeds the second floor ward: tubes, call lamps and heart monitors.

## By hand. Not when a save is loaded.
signal clunked
signal switched_on
signal note_read

const FUSE := "generator_fuse"

var on := false

@onready var _fuse: Node3D = $Fuse
@onready var _red: Node3D = $Red
@onready var _green: Node3D = $Green
@onready var _glow: OmniLight3D = $Glow
@onready var _clunk: AudioStreamPlayer3D = $Clunk
@onready var _start: AudioStreamPlayer3D = $Start
@onready var _engine: AudioStreamPlayer3D = $Engine


func _ready() -> void:
	var loop: AudioStreamWAV = _engine.stream
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)


func get_prompt(player: Player) -> String:
	if on:
		return ""
	return "Put the fuse in" if player.items.has(FUSE) else "Look at the fuse box"


func needed_item(_player: Player) -> String:
	return "" if on else FUSE


func interact(player: Player) -> void:
	if on:
		return
	if not player.items.has(FUSE):
		note_read.emit()
		player.hud.show_message("One fuse is missing. A note in the door: SPARE FUSE, WALK-IN FREEZER, CAFETERIA.")
		return
	player.items.erase(FUSE)
	switch_on()
	Settings.buzz(120)
	player.hud.show_message("Out in the yard an engine catches. WARD 2 turns green.")


## At once: no sound of the start, for a loaded save.
func switch_on(at_once := false) -> void:
	if on:
		return
	on = true
	_fuse.visible = true
	_red.visible = false
	_green.visible = true
	_glow.light_color = Color(0.39, 0.96, 0.6)
	_engine.play()
	if not at_once:
		_clunk.play()
		_start.play()
		clunked.emit()
	switched_on.emit()


func save_state() -> Dictionary:
	return {"on": on}


func load_state(state: Dictionary) -> void:
	if state.get("on") == true:
		switch_on(true)
