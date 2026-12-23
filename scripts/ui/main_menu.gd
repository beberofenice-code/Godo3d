extends MenuScreen
## Sheet docs/sketches/ui/00.

@export_file("*.tscn") var map_select_scene := ""

@onready var _play: Button = %Play
@onready var _credits: Button = %Credits
@onready var _credits_panel: Control = %CreditsPanel
@onready var _close: Button = %CloseCredits
@onready var _licenses: Label = %Licenses


func _ready() -> void:
	super()
	%Version.text = "v%s · GODOT %d.%d" % [
		ProjectSettings.get_setting("application/config/version"),
		Engine.get_version_info().major, Engine.get_version_info().minor]
	_licenses.text = Engine.get_license_text()
	_play.pressed.connect(func() -> void: go_to(map_select_scene))
	_credits.pressed.connect(_show_credits.bind(true))
	_close.pressed.connect(_show_credits.bind(false))
	focus(_play)


func go_back() -> void:
	if _credits_panel.visible:
		_show_credits(false)


func _show_credits(shown: bool) -> void:
	_credits_panel.visible = shown
	# Back closes the panel first, the game after that.
	get_tree().quit_on_go_back = not shown
	focus(_close if shown else _credits)
