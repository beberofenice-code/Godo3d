class_name Settings
extends Node
## Everything on the settings screen, sheet docs/sketches/ui/03. Runs as the autoload SettingsManager, which
## applies the values and keeps them in user://settings.cfg.
##
## Read one with Settings.value("haptics"). A node in the group "settings" gets apply_settings() after each change.

const DEFAULTS := {
	"graphics": {"brightness": 1.0, "fps": 60, "scale": 0.85, "shadows": true, "grain": true},
	"controls": {"sensitivity": 1.0, "stick": "float", "crouch": "toggle", "invert_y": false, "haptics": true},
	"audio": {"master": 0.9, "sfx": 0.9, "ambience": 0.7, "headphones": true, "subtitles": true, "subtitle_size": "m"},
	"accessibility": {"less_bob": 0.0, "outlines": false},
}
## What a saved file may hold. Anything else falls back to the default.
const RANGES := {
	"brightness": [0.5, 1.5], "scale": [0.5, 1.0], "sensitivity": [0.2, 1.8],
	"master": [0.0, 1.0], "sfx": [0.0, 1.0], "ambience": [0.0, 1.0], "less_bob": [0.0, 1.0],
}
const CHOICES := {
	"fps": [30, 60], "stick": ["fixed", "float"], "crouch": ["toggle", "hold"], "subtitle_size": ["s", "m", "l"],
}
const PRESETS := {
	"low": {"scale": 0.6, "shadows": false, "grain": false},
	"medium": {"scale": 0.85, "shadows": true, "grain": true},
	"high": {"scale": 1.0, "shadows": true, "grain": true},
}
const BUSES := {"master": &"Master", "sfx": &"SFX", "ambience": &"Ambience"}
const SUBTITLE_SCALE := {"s": 0.82, "m": 1.0, "l": 1.3}
## Left and right in the 3D sounds: with headphones, and on a phone's speaker.
const PANNING := 1.6
const PANNING_SPEAKER := 0.6

static var path := "user://settings.cfg"

static var _values := _all_defaults()
static var _manager: Settings

var _testing := false

@onready var _brightness: ColorRect = $Brightness/Curve
@onready var _grain: ColorRect = $Grain/Noise


func _ready() -> void:
	_manager = self
	# Tests replace the scene tree with their own script. They start from the defaults, and keep off the player's files.
	_testing = get_tree().get_script() != null
	if _testing:
		SaveGame.path = "user://save_test_%d.json" % OS.get_process_id()
		Progress.path = "user://progress_test_%d.cfg" % OS.get_process_id()
	else:
		load_file()
	get_tree().node_added.connect(_on_node_added)
	_apply()


func _exit_tree() -> void:
	if _testing:
		SaveGame.end_try_out()
		SaveGame.erase()
		Progress.erase()


static func value(key: String) -> Variant:
	return preset() if key == "preset" else _values[key]


static func change(key: String, to: Variant) -> void:
	if key == "preset":
		_values.merge(PRESETS[to], true)
	else:
		_values[key] = to
	_apply_all()


## The preset that the three values add up to, or "custom".
static func preset() -> String:
	for title: String in PRESETS:
		var wanted: Dictionary = PRESETS[title]
		if is_equal_approx(wanted.scale, _values.scale) and wanted.shadows == _values.shadows and wanted.grain == _values.grain:
			return title
	return "custom"


static func reset(section: String) -> void:
	_values.merge(DEFAULTS[section], true)
	_apply_all()


## A copy to go back to with restore().
static func copy() -> Dictionary:
	return _values.duplicate()


static func restore(values: Dictionary) -> void:
	_values = values.duplicate()
	_apply_all()


static func save_file() -> Error:
	var file := ConfigFile.new()
	for section: String in DEFAULTS:
		for key: String in DEFAULTS[section]:
			file.set_value(section, key, _values[key])
	return file.save(path)


static func load_file() -> void:
	_values = _all_defaults()
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	for section: String in DEFAULTS:
		for key: String in DEFAULTS[section]:
			var saved: Variant = file.get_value(section, key, _values[key])
			if typeof(saved) != typeof(_values[key]):
				continue
			if RANGES.has(key):
				saved = clampf(saved, RANGES[key][0], RANGES[key][1])
			elif CHOICES.has(key) and saved not in CHOICES[key]:
				continue
			_values[key] = saved
	_apply_all()


static func subtitle_size(medium: int) -> int:
	return roundi(medium * SUBTITLE_SCALE[_values.subtitle_size])


## Android also needs the VIBRATE permission in the export preset.
static func buzz(milliseconds: int) -> void:
	if _values.haptics:
		Input.vibrate_handheld(milliseconds)


static func _all_defaults() -> Dictionary:
	var all := {}
	for section: String in DEFAULTS:
		all.merge(DEFAULTS[section])
	return all


static func _apply_all() -> void:
	if is_instance_valid(_manager):
		_manager._apply()


func _apply() -> void:
	Engine.max_fps = _values.fps
	get_tree().root.scaling_3d_scale = _values.scale
	for key: String in BUSES:
		var bus := AudioServer.get_bus_index(BUSES[key])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(_values[key], 0.0001)))
		AudioServer.set_bus_mute(bus, _values[key] < 0.005)
	for sound: AudioStreamPlayer3D in get_tree().root.find_children("*", "AudioStreamPlayer3D", true, false):
		_pan(sound)
	# At 1.00 the picture is left alone, which also saves the phone a full screen copy.
	_brightness.visible = not is_equal_approx(_values.brightness, 1.0)
	(_brightness.material as ShaderMaterial).set_shader_parameter("brightness", _values.brightness)
	_grain.visible = _values.grain
	get_tree().call_group("settings", "apply_settings")


func _on_node_added(node: Node) -> void:
	if node is AudioStreamPlayer3D:
		_pan(node)


func _pan(sound: AudioStreamPlayer3D) -> void:
	sound.panning_strength = PANNING if _values.headphones else PANNING_SPEAKER
