class_name LoadingScreen
extends MenuScreen
## Sheet docs/sketches/ui/02. Loads the map in the background while Pedro calls.

enum State { LOADING, READY, FAILED }

## Where back leads after CONTINUE, which skips the two select screens.
@export_file("*.tscn") var main_menu_scene := ""
## Where it goes when the host of a co-op match leaves.
@export_file("*.tscn") var lobby_scene := ""
## Shown when this scene is run on its own.
@export var default_map: MapData
## What he says, and from when to when, in seconds. Change these with the recording.
@export var lines: PackedStringArray = []
@export var line_times: PackedVector2Array = []

var state := State.LOADING
var map: MapData

## A co-op match: everybody enters at the same moment, once all have loaded and tapped.
var _together := false
var _progress := []
var _call_time := 0.0

@onready var _bar: ProgressBar = %Bar
@onready var _percent: Label = %Percent
@onready var _call: AudioStreamPlayer = $PedroCall
@onready var _wave: VoiceWave = %Wave
@onready var _radio_on: CanvasItem = $LobbyRadio/On
@onready var _said: Array[Label] = [%Said1, %Said2, %Said3]


func _ready() -> void:
	_together = Network.it != null and Network.it.phase == Network.Phase.LOADING
	if not GameSession.selected_map:
		GameSession.selected_map = default_map
	map = GameSession.selected_map
	if SaveGame.resuming or _together or not map.pedro_calls:
		back_scene = main_menu_scene
	super()
	if _together:
		Network.it.loaded_changed.connect(_show_waiting)
		Network.it.team_changed.connect(_show_waiting)
		Network.it.entered.connect(_enter)
		Network.it.closed.connect(_on_closed)
	%Title.text = map.display_name.to_upper()
	%Retry.pressed.connect(_load)
	%Back.pressed.connect(go_back)
	for row in _said:
		row.add_theme_font_size_override("font_size", Settings.subtitle_size(row.get_theme_font_size("font_size")))
	_wave.read(_call.stream)
	if map.pedro_calls:
		_call.play()
	else:
		# Nobody is on the radio. What brings him there stands in its place.
		for part: CanvasItem in [$LobbyRadio, %Wave, $SafeArea64/Rows/Call/Caller, $SafeArea64/Rows/Tip]:
			part.hide()
		_said[2].text = map.brief
	_load()


func _load() -> void:
	_bar.value = 0.0
	var asked := ResourceLoader.exists(map.entry_scene_path) \
			and ResourceLoader.load_threaded_request(map.entry_scene_path) == OK
	_show(State.LOADING if asked else State.FAILED)


func _process(delta: float) -> void:
	_call_time += delta
	if map.pedro_calls:
		_show_call()
	if state != State.LOADING:
		return
	var status := ResourceLoader.load_threaded_get_status(map.entry_scene_path, _progress)
	_bar.value = _progress[0]
	_percent.text = "%d%%" % roundi(_bar.value * 100.0)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		_show(State.READY)
	elif status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_show(State.FAILED)


func _show(new_state: State) -> void:
	state = new_state
	%Loading.visible = state == State.LOADING
	%Ready.visible = state == State.READY
	%Failed.visible = state == State.FAILED
	if state == State.FAILED:
		focus(%Retry)


## The line he is on is bright. The two before it stay above, dimmed.
func _show_call() -> void:
	var said := -1
	var talking := false
	for i in lines.size():
		if _call_time >= line_times[i].x:
			said = i
			talking = _call_time < line_times[i].y
	for row in _said.size():
		var line := said - (_said.size() - 1 - row)
		_said[row].text = lines[line] if line >= 0 and Settings.value("subtitles") else ""
	_radio_on.visible = talking
	_wave.move_to(_call_time)


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	var tapped: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if state == State.READY and (tapped or event.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		if _together:
			Network.it.report_loaded()
		else:
			_enter()


func go_back() -> void:
	if _together:
		Network.it.leave()
	super()


## Who is still loading, or has not tapped yet. Until he has himself, he is asked to.
func _show_waiting() -> void:
	if Network.it.my_id() not in Network.it.loaded:
		return
	var missing := PackedStringArray()
	for id: int in GameSession.players:
		if id not in Network.it.loaded:
			missing.append(GameSession.players[id].name.to_upper())
	%Tap.text = "WAITING FOR " + " AND ".join(missing) if missing else "ENTERING"


func _on_closed(why: String) -> void:
	Network.notice = why
	go_to(lobby_scene)


func _enter() -> void:
	create_tween().tween_property(_call, "volume_db", -40.0, FADE)
	if not await fade_out():
		return
	var scene: PackedScene = ResourceLoader.load_threaded_get(map.entry_scene_path)
	Input.emulate_mouse_from_touch = false
	Bagakay.is_due = map.map_id == Bagakay.MAP_ID and not SaveGame.resuming
	CrabenOpening.is_due = map.map_id == Craben.MAP_ID and not SaveGame.resuming
	var level := scene.instantiate()
	# Not by its name: scripts that start before the autoloads, like the tests, would not compile.
	get_node("/root/StartDiary").begin(level)
	get_tree().change_scene_to_node(level)
