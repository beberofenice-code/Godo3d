class_name SafeArea
extends MarginContainer
## Keeps the menu clear of the notch: at least `inset` left and right, more if the phone says so.

@export var inset := 70


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var notch := Vector2.ZERO
	if OS.has_feature("mobile"):
		var window := Rect2(DisplayServer.screen_get_position(), DisplayServer.screen_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var to_menu := get_viewport_rect().size.x / window.size.x
		notch = Vector2(safe.position.x - window.position.x, window.end.x - safe.end.x) * to_menu
	add_theme_constant_override("margin_left", maxi(inset, ceili(notch.x)))
	add_theme_constant_override("margin_right", maxi(inset, ceili(notch.y)))
