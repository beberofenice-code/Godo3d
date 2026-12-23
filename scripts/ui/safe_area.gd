class_name SafeArea
extends MarginContainer
## Keeps the menu clear of the notch: at least `inset` left and right, more if the phone says so.

@export var inset := 70


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var found := insets(self, inset)
	add_theme_constant_override("margin_left", ceili(found.x))
	add_theme_constant_override("margin_right", ceili(found.y))


## Left and right.
static func insets(item: CanvasItem, least := 70.0) -> Vector2:
	var notch := Vector2.ZERO
	if OS.has_feature("mobile"):
		var window := Rect2(DisplayServer.screen_get_position(), DisplayServer.screen_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		notch = Vector2(safe.position.x - window.position.x, window.end.x - safe.end.x)
		notch *= item.get_viewport_rect().size.x / window.size.x
	return notch.max(Vector2(least, least))
