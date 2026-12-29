extends MenuScreen
## Sheet docs/sketches/ui/00.

## Of the licenses in the credits, in one frame.
const PARAGRAPHS := 4

@export_file("*.tscn") var map_select_scene := ""
@export_file("*.tscn") var loading_scene := ""
@export_file("*.tscn") var lobby_scene := ""
## Made by tools/build_third_floor_start.gd.
@export_file("*.json") var third_floor_start := ""
@export var craben: MapData
@export var bagakay: MapData
@export var harry: CharacterData

@onready var _play: Button = %Play
@onready var _continue: Button = %Continue
@onready var _new_game: Button = %NewGame
@onready var _ask: Control = %AskNewGame
@onready var _settings_button: Button = %Settings
@onready var _settings: SettingsScreen = $SettingsScreen
@onready var _credits: Button = %Credits
@onready var _credits_panel: Control = %CreditsPanel
@onready var _close: Button = %CloseCredits
@onready var _licenses: Label = %Licenses


func _ready() -> void:
	super()
	SaveGame.end_try_out()
	var test_build: int = ProjectSettings.get_setting("application/config/test_build", 0)
	%ThirdFloorTest.visible = test_build > 0
	%ThirdFloorTest.pressed.connect(_on_third_floor_test)
	%Craben.pressed.connect(_play_harry.bind(craben))
	%Bagakay.pressed.connect(_play_harry.bind(bagakay))
	%Bagakay.visible = bagakay.can_enter()
	%Version.text = "v%s%s · GODOT %d.%d" % [
		ProjectSettings.get_setting("application/config/version"), " · TEST %d" % test_build if test_build > 0 else "",
		Engine.get_version_info().major, Engine.get_version_info().minor]
	_play.pressed.connect(func() -> void: go_to(map_select_scene))
	_continue.pressed.connect(_on_continue)
	_new_game.pressed.connect(_show_ask.bind(true))
	%CoOp.pressed.connect(func() -> void: go_to(lobby_scene))
	%KeepSave.pressed.connect(_show_ask.bind(false))
	%EraseSave.pressed.connect(_on_erase)
	_show_save()
	_settings_button.pressed.connect(_on_settings)
	_settings.closed.connect(_on_settings_closed)
	_credits.pressed.connect(_show_credits.bind(true))
	_close.pressed.connect(_show_credits.bind(false))
	focus(_continue if _continue.visible else _play)


func go_back() -> void:
	if stop_asking():
		return
	if _settings.visible:
		_settings.go_back()
	elif _ask.visible:
		_show_ask(false)
	elif _credits_panel.visible:
		_show_credits(false)


## With a save CONTINUE takes the place of PLAY.
func _show_save() -> void:
	var save := SaveGame.read()
	_play.visible = save.is_empty()
	_continue.visible = not save.is_empty()
	_new_game.visible = not save.is_empty()
	%SaveNote.visible = not save.is_empty()
	if save:
		var place := "%s, %s" % [save.lantern, save.floor]
		%SaveNote.text = place.left(1).to_upper() + place.substr(1)
		%AskNewText.text = "This erases your save at %s." % save.lantern


func _on_continue() -> void:
	var save := SaveGame.read()
	if save.is_empty():
		_show_save()
		return
	_resume(save)


## Only in a test build: straight to the lantern on the third floor, after mission 6. His own save is left alone.
func _on_third_floor_test() -> void:
	var start: JSON = load(third_floor_start)
	var result := SaveGame.try_out(start.data.duplicate(true))
	if result != OK:
		push_error("The third floor test cannot start: " + error_string(result))
		SaveGame.end_try_out()
		return
	_resume(SaveGame.read())


## Straight to one of the maps of Harry. They have saves of their own, and with a save of Waipu there is no PLAY that leads to the maps.
func _play_harry(map: MapData) -> void:
	GameSession.selected_map = map
	GameSession.selected_character = harry
	start_level(loading_scene)


func _resume(save: Dictionary) -> void:
	GameSession.selected_map = load(SaveGame.map_path(save.map))
	GameSession.selected_character = load(SaveGame.character_path(save.character))
	SaveGame.resuming = true
	go_to(loading_scene)


func _show_ask(shown: bool) -> void:
	_ask.visible = shown
	get_tree().quit_on_go_back = not shown
	focus(%KeepSave if shown else _new_game)


func _on_erase() -> void:
	SaveGame.erase()
	go_to(map_select_scene)


func _on_settings() -> void:
	get_tree().quit_on_go_back = false
	_settings.open()


func _on_settings_closed() -> void:
	get_tree().quit_on_go_back = true
	focus(_settings_button)


func _show_credits(shown: bool) -> void:
	if _licenses.text == "":
		_list_licenses()
	_credits_panel.visible = shown
	# Back closes the panel first, the game after that.
	get_tree().quit_on_go_back = not shown
	focus(_close if shown else _credits)


## The license of the engine, and what it says about the parts it is made of. All of it has to come with the game. It is so
## long that it only comes when he looks, and a few paragraphs in each frame.
func _list_licenses() -> void:
	_licenses.text = Engine.get_license_text()
	var parts := PackedStringArray()
	for part: Dictionary in Engine.get_copyright_info():
		var owners := {}
		var licenses := {}
		for files: Dictionary in part.parts:
			for whose: String in files.copyright:
				owners[whose] = true
			licenses[files.license] = true
		parts.append("%s: © %s. %s" % [part.name, ", ".join(owners.keys()), ", ".join(licenses.keys())])
	var chapters := {"PARTS OF THE ENGINE": parts}
	var texts := Engine.get_license_info()
	for license: String in texts:
		chapters[license.to_upper()] = texts[license].split("\n\n")
	for title: String in chapters:
		_add_text(&"Hot", title)
		var paragraphs: PackedStringArray = chapters[title]
		for i in range(0, paragraphs.size(), PARAGRAPHS):
			_add_text(&"Note", "\n\n".join(paragraphs.slice(i, i + PARAGRAPHS)))
			await get_tree().process_frame
			# He may be in another menu by now.
			if not is_inside_tree():
				return


func _add_text(style: StringName, text: String) -> void:
	var label := Label.new()
	label.theme_type_variation = style
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# As wide as it will be, so that its lines are only broken once.
	label.size.x = _licenses.size.x
	label.text = text
	_licenses.get_parent().add_child(label)
