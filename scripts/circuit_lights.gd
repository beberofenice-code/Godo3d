class_name CircuitLights
extends Node3D
## Ceiling tubes that hang on one circuit of the breaker board. Each child is a fixture with a Glass and perhaps a Light.
## The last one never stops flickering.

const CATCHES := 0.7

@export var lit_glass: Material
@export var dark_glass: Material

var on := false

var _time := 0.0
var _starts: Array[float] = []

@onready var _fixtures: Array[Node] = get_children().filter(func(node: Node) -> bool: return node.has_node("Glass"))
@onready var _hum: AudioStreamPlayer3D = $Hum


func _ready() -> void:
	var sound: AudioStreamWAV = _hum.stream
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_end = int(sound.get_length() * sound.mix_rate)
	_starts.resize(_fixtures.size())
	switch(false)


func switch(to: bool) -> void:
	on = to
	_starts.fill(-10.0)
	_time = 0.0
	set_process(on)
	if on != _hum.playing:
		_hum.playing = on
	for i in _fixtures.size():
		_show(i, on)


## One after the other they catch, for somebody who sees it.
func catch_one_by_one() -> void:
	if not on:
		return
	_time = 0.0
	for i in _fixtures.size():
		_starts[i] = 0.8 + 0.5 * i


func _process(delta: float) -> void:
	_time += delta
	for i in _fixtures.size():
		var since := _time - _starts[i]
		var burns := since > 0.0 and (since > CATCHES or sin(since * 47.0) + sin(since * 31.0) > 0.2)
		if i == _fixtures.size() - 1 and burns:
			burns = sin(_time * 23.0) + sin(_time * 7.1) + sin(_time * 1.3) > -1.5
		_show(i, burns)


func _show(i: int, burns: bool) -> void:
	var glass: GeometryInstance3D = _fixtures[i].get_node("Glass")
	var material := lit_glass if burns else dark_glass
	if glass.material_override == material:
		return
	glass.material_override = material
	var light: OmniLight3D = _fixtures[i].get_node_or_null("Light")
	if light:
		light.visible = burns
