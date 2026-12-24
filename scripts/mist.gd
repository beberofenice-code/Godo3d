extends Node3D
## The haze of the "1988 VHS grain & haze" setting: a few mist cards across the corridors.


func _ready() -> void:
	add_to_group("settings")
	add_to_group("sparing")
	apply_settings()


func apply_settings() -> void:
	visible = Settings.value("grain") and not Settings.sparing
