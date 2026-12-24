class_name SawCharger
extends StaticBody3D
## The shelf and the socket beside the breaker board, sheet 16. The empty bone saw lies there for SECONDS and is full
## again. He need not wait for it. The bulb blinks red, then it is green.

const SECONDS := 20.0

@export var generator: Generator
@export var dark: Material
@export var red: Material
@export var green: Material

## The saw lies here.
var plugged := false
## 0 to 1.
var charge := 0.0

@onready var _saw: BoneSaw = $Saw
@onready var _cable: Node3D = $Cable
@onready var _bulb: MeshInstance3D = $Bulb
@onready var _plug: AudioStreamPlayer3D = $PlugSound
@onready var _hum: AudioStreamPlayer3D = $Hum
@onready var _full: AudioStreamPlayer3D = $Full


func _ready() -> void:
	var sound: AudioStreamWAV = _hum.stream
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_end = int(sound.get_length() * sound.mix_rate)
	_show()


func _physics_process(delta: float) -> void:
	if plugged and generator.running and charge < 1.0:
		charge = minf(1.0, charge + delta / SECONDS)
		_hum.pitch_scale = lerpf(0.85, 1.2, charge)
		if charge == 1.0:
			_full.play()
			Settings.buzz(40)
	_show()


func get_prompt(player: Player) -> String:
	if plugged:
		return "Take the saw" if charge == 1.0 else "Charging, %d%%" % int(charge * 100.0)
	return "Plug the saw in" if player.items.has(BoneSaw.EMPTY) else "Look at the socket"


func interact(player: Player) -> void:
	if plugged:
		if charge == 1.0:
			_take(player)
		else:
			player.hud.show_message("Not yet. The bulb still blinks red.")
	elif not player.items.has(BoneSaw.EMPTY):
		player.hud.show_message("It is full." if player.items.has(BoneSaw.FULL) else "A charger for surgical tools. Nothing is in it.")
	elif not generator.running:
		player.hud.show_message("Dead. Nothing feeds the socket.")
	else:
		player.items.erase(BoneSaw.EMPTY)
		put_in(0.0)
		_plug.play()
		Settings.buzz(30)
		player.hud.show_message("The bulb blinks red. The saw is charging.")


func put_in(so_far: float) -> void:
	plugged = true
	charge = so_far
	_show()


func _take(player: Player) -> void:
	player.items.append(BoneSaw.FULL)
	unplug()
	Settings.buzz(30)
	player.hud.show_message("The saw is full.")


func unplug() -> void:
	plugged = false
	charge = 0.0
	_plug.play()
	_show()


func _show() -> void:
	_saw.visible = plugged
	_cable.visible = plugged
	var charging := plugged and generator.running and charge < 1.0
	if charging != _hum.playing:
		_hum.playing = charging
	var lit := plugged and generator.running and (not charging or fmod(charge * SECONDS, 1.0) < 0.5)
	_bulb.material_override = dark if not lit else red if charging else green
