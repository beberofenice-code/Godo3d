class_name PauseMenu
extends CanvasLayer
## Sheet docs/sketches/ui/04. The pause button, Escape, the phone's back button and leaving the app all stop the game.

const SLOT := preload("res://scenes/ui/item_slot.tscn")
const SLOTS := 4
const BASEMENT_Y := -2.0
const SECOND_FLOOR_Y := 3.0
const THIRD_FLOOR_Y := 7.0

@export_file("*.tscn") var main_menu_scene := ""

## The app was left while Lukas was caught. Pauses once he is back, even if the level starts again for that.
static var _pause_later := false
var _leaving := false

@onready var _player: Player = owner
@onready var _settings: SettingsScreen = $Settings
@onready var _map: MapScreen = $Map
@onready var _ask: Control = %Ask
@onready var _slots: HBoxContainer = %Slots


func _ready() -> void:
	hide()
	Sounds.wire(self)
	# Back pauses. It never closes the game from here.
	get_tree().quit_on_go_back = false
	%Resume.pressed.connect(resume)
	%OpenSettings.pressed.connect(_on_settings)
	%OpenMap.pressed.connect(_on_map)
	%MainMenu.pressed.connect(_show_ask.bind(true))
	%Stay.pressed.connect(_show_ask.bind(false))
	%Leave.pressed.connect(_on_leave)
	if Network.in_match():
		%Eyebrow.text = "BETTER TO BE OUT // CO-OP"
		%Title.text = "MENU"
		%Still.text = "The others play on. You stand still."
	elif GameSession.building:
		%Still.text = "Everything in the %s stands still." % ("town" if GameSession.building.get("is_town", false) else "hospital")
	_map.player = _player
	_map.closed.connect(_on_map_closed)
	_settings.closed.connect(_on_settings_closed)


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			go_back()
		NOTIFICATION_APPLICATION_PAUSED:
			_on_app_left()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			# A call shows on top without leaving the app.
			if OS.has_feature("mobile"):
				_on_app_left()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


## The game is over, and nobody comes back to this level.
static func forget() -> void:
	_pause_later = false


func _process(_delta: float) -> void:
	if _pause_later and not _player.frozen:
		_pause_later = false
		pause()


## One step back: out of the settings, out of the question, back into the game, or into the pause.
func go_back() -> void:
	if _leaving:
		return
	if _player.puzzle:
		_player.puzzle.step_back()
	elif _settings.visible:
		_settings.go_back()
	elif _map.visible:
		_map.go_back()
	elif _ask.visible:
		_show_ask(false)
	elif visible:
		resume()
	else:
		pause()


func pause() -> void:
	# Never on the black screen after Dr. Jose has caught him.
	if visible or _player.frozen:
		return
	_player.hud.touch.let_go()
	_fill()
	if Network.in_match():
		# The others play on, so only he stands still.
		_player.process_mode = PROCESS_MODE_DISABLED
	else:
		get_tree().paused = true
	Input.emulate_mouse_from_touch = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_ask.hide()
	show()
	_focus(%Resume)


func resume() -> void:
	hide()
	Input.emulate_mouse_from_touch = false
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_player.process_mode = PROCESS_MODE_INHERIT
	get_tree().paused = false


func _on_app_left() -> void:
	if _leaving:
		return
	if Network.it.voice.mic == Voice.Mic.ASKING:
		# The phone asks him about the microphone. He goes on where he was.
		_player.hud.touch.let_go()
		return
	if _player.puzzle:
		_player.puzzle.step_back()
	if _player.frozen:
		_pause_later = true
	else:
		pause()


func _fill() -> void:
	var at := _player.global_position
	# "01b LANDING" on the sheets is LANDING here.
	var room := Hud.room_at(at)
	%Room.text = room.substr(room.find(" ") + 1) if " " in room else GameSession.building.get("name", "WAIPU HOSPITAL")
	%Floor.text = "BAGAKAY" if GameSession.building.get("is_town", false) else "THIRD FLOOR" if at.y > THIRD_FLOOR_Y else "SECOND FLOOR" if at.y > SECOND_FLOOR_Y else "BASEMENT" if at.y < BASEMENT_Y else "FIRST FLOOR"
	for slot in _slots.get_children():
		_slots.remove_child(slot)
		slot.queue_free()
	var group := ButtonGroup.new()
	var all := _player.items + _player.fight.kinds()
	var kinds := Items.kinds(all)
	for i in maxi(SLOTS, kinds.size()):
		var slot: ItemSlot = SLOT.instantiate()
		_slots.add_child(slot)
		slot.setup(kinds[i] if i < kinds.size() else "", all.count(kinds[i]) if i < kinds.size() else 0)
		slot.button_group = group
		slot.pressed.connect(_describe.bind(slot))
	var save := SaveGame.read()
	%Where.text = "%s, %s" % [save.lantern.to_upper(), save.floor.to_upper()] if save else "NONE YET"
	%AskText.text = "CONTINUE brings you back to %s." % save.lantern if save else "You will start again at the ambulance doors."
	if Network.in_match():
		%Where.text = "NOT IN CO-OP"
		%AskText.text = "You are the host: the match ends for everybody." if Network.it.is_host() else "The others play on without you."
	if GameSession.building:
		%AskText.text = "CONTINUE brings you back to %s." % save.lantern if save else "You will start again at %s." % GameSession.building.start
	%ItemName.text = "NOTHING"
	%ItemDoes.text = "Your pockets are empty."
	if all:
		var first: ItemSlot = _slots.get_child(0)
		first.button_pressed = true
		_describe(first)


func _describe(slot: ItemSlot) -> void:
	var info := Items.info(slot.item)
	%ItemName.text = info.name.to_upper()
	%ItemDoes.text = info.does


func _on_settings() -> void:
	$Screen.hide()
	_settings.open()


func _on_settings_closed() -> void:
	$Screen.show()
	_focus(%OpenSettings)


func _on_map() -> void:
	$Screen.hide()
	_map.open()


func _on_map_closed() -> void:
	$Screen.show()
	_focus(%OpenMap)


func _show_ask(shown: bool) -> void:
	_ask.visible = shown
	_focus(%Stay if shown else %MainMenu)


func _on_leave() -> void:
	if _leaving:
		return
	_leaving = true
	var black: ColorRect = $Black
	black.show()
	var fade := create_tween()
	fade.tween_property(black, "color:a", 1.0, MenuScreen.FADE)
	await fade.finished
	if Network.in_match():
		Network.it.leave()
	get_tree().paused = false
	get_tree().change_scene_to_file(main_menu_scene)


func _focus(button: Button) -> void:
	if not DisplayServer.is_touchscreen_available():
		button.grab_focus()
