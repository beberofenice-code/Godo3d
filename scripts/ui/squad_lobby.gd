class_name SquadLobby
extends MenuScreen
## Sheet docs/sketches/ui/05. Opens a room as soon as it is there: the host shows his code, friends come in with it.

@export var characters: Array[CharacterData] = []
@export var maps: Array[MapData] = []
@export_file("*.tscn") var loading_scene := ""
@export_file("*.tscn") var map_select_scene := ""

var _picks: Array[Button] = []

@onready var stage: SquadStage = %SquadStage
@onready var join_panel: JoinPanel = %JoinPanel
@onready var _net: Network = Network.it
@onready var _bays: Array[Node] = %Bays.get_children()


func _ready() -> void:
	super()
	_net.team_changed.connect(_show_team)
	_net.joined.connect(_on_joined)
	_net.closed.connect(_on_closed)
	_net.called.connect(go_to.bind(loading_scene))
	_net.finder.changed.connect(func() -> void: join_panel.show_rooms(_net.finder.rooms))
	%Back.pressed.connect(go_back)
	%Host.pressed.connect(_open_room)
	%Join.pressed.connect(_look_for_rooms)
	%EnterCode.pressed.connect(_look_for_rooms)
	%Solo.pressed.connect(_play_alone)
	%Copy.pressed.connect(_copy_code)
	%ChangeMap.pressed.connect(_change_map)
	%Story.pressed.connect(_choose_shift.bind(false))
	%Shift.pressed.connect(_choose_shift.bind(true))
	%Start.pressed.connect(_on_start)
	%CloseInvite.pressed.connect(func() -> void: %InvitePanel.hide())
	join_panel.chosen.connect(_on_code)
	join_panel.cancelled.connect(_on_join_cancelled)
	for bay: SquadBay in _bays:
		bay.invited.connect(_invite)
	for character in characters:
		var button: Button = %Picks.get_child(_picks.size())
		button.text = character.display_name.to_upper()
		button.pressed.connect(_on_pick.bind(character.character_id))
		_picks.append(button)
	%Bays.resized.connect(_fit_stage)
	_fit_stage.call_deferred()
	var note := Network.notice
	Network.notice = ""
	if _net.phase != Network.Phase.LOBBY:
		_open_room()
	else:
		_show_team()
	if note:
		say(note)
	focus(%Start)


func say(text: String) -> void:
	%Say.text = text


## Back closes what is on top, then leaves the room.
func go_back() -> void:
	if %InvitePanel.visible:
		%InvitePanel.hide()
	elif join_panel.visible:
		_on_join_cancelled()
	elif not _leaving:
		_net.leave()
		super()


func _open_room() -> void:
	join_panel.hide()
	if not _net.is_host() or _net.phase != Network.Phase.LOBBY:
		say(_net.host(GameSession.selected_map if GameSession.selected_map else maps[0]))
	_show_team()


func _look_for_rooms() -> void:
	_net.leave()
	_show_team()
	join_panel.show_busy(false)
	join_panel.open(_net.look_for_rooms())


func _on_code(code: String) -> void:
	join_panel.show_busy(true)
	_net.join(code)


func _on_joined() -> void:
	join_panel.hide()
	say("")
	_show_team()


## Never got in, or the room is gone.
func _on_closed(why: String) -> void:
	if join_panel.visible:
		join_panel.show_busy(false)
		join_panel.say(why)
		# The list went silent while it knocked.
		_net.look_for_rooms()
	else:
		_open_room()
		say(why)


func _on_join_cancelled() -> void:
	_net.leave()
	_open_room()


func _play_alone() -> void:
	_net.leave()
	# With a save the main menu knows what to do: CONTINUE or NEW GAME.
	go_to(back_scene if SaveGame.exists() else map_select_scene)


func _on_pick(character_id: String) -> void:
	_net.pick(character_id)
	# Shows whoever the host says it is, not the button that was tapped.
	_show_team()


func _on_start() -> void:
	if _net.is_host():
		_net.start_match()
	else:
		_net.set_ready(not _net.me().get("ready", false))


func _change_map() -> void:
	var open := maps.filter(func(map: MapData) -> bool: return map.can_enter())
	GameSession.selected_map = open[(open.find(GameSession.selected_map) + 1) % open.size()]
	_show_team()


## Sheet SYS 07: with a shift, every match has other locks, other hiding places and another way out.
func _choose_shift(on: bool) -> void:
	if _net.is_host():
		_net.choose_shift(on)
		say("Each shift has other locks, hiding places and exits." if on else "")
	elif _net.phase == Network.Phase.LOBBY:
		say("The host chooses the story or a shift.")
	_show_team()


func _copy_code() -> void:
	DisplayServer.clipboard_set(RoomCode.shown(_net.code))
	say("Code copied. Send it to your friends.")


func _invite() -> void:
	%BigCode.text = RoomCode.shown(_net.code)
	%InvitePanel.show()


func _show_team() -> void:
	if _leaving:
		return
	var team := GameSession.players
	var here := _net.phase == Network.Phase.LOBBY
	var hosting := here and _net.is_host()
	%Host.button_pressed = hosting or not here and not join_panel.visible
	%Join.button_pressed = here and not hosting
	%Mode.text = "LAN HOST" if hosting else "LAN GUEST" if here else "OFFLINE"
	%Code.text = RoomCode.shown(_net.code) if here else "-- ----"
	%Copy.disabled = not here
	%EnterCode.text = RoomCode.shown(_net.code) if here and not hosting else "[ ENTER 6-CHARACTER CODE ]"
	_show_map(hosting)
	_show_ping(hosting)
	var taken := {}
	for id: int in team:
		taken[team[id].character_id] = id
	var free := characters.filter(func(one: CharacterData) -> bool: return not taken.has(one.character_id))
	for slot in _bays.size():
		var bay: SquadBay = _bays[slot]
		var ids := team.keys().filter(func(id: int) -> bool: return team[id].slot == slot)
		if ids:
			var one: Dictionary = team[ids[0]]
			var who := _character(one.character_id)
			bay.show_player(one, who, ids[0] == 1, ids[0] == _net.my_id())
			stage.show_survivor(slot, who, false)
		else:
			var who: CharacterData = free.pop_front()
			bay.show_open(who, hosting)
			stage.show_survivor(slot, who, true)
	for i in _picks.size():
		var owner_id: int = taken.get(characters[i].character_id, 0)
		_picks[i].button_pressed = here and owner_id == _net.my_id()
		_picks[i].disabled = not here or owner_id != 0 and owner_id != _net.my_id()
		_picks[i].text = characters[i].display_name.to_upper() + (" (TAKEN)" if here and _picks[i].disabled else "")
	_show_start(here, hosting)


func _show_start(here: bool, hosting: bool) -> void:
	var team := GameSession.players.values()
	var ready := team.filter(func(one: Dictionary) -> bool: return one.ready).size()
	%Start.disabled = not here or hosting and ready < team.size()
	if hosting or not here:
		%StartText.text = "START CO-OP MATCH"
		%Count.text = "(%d/%d READY)" % [ready, team.size()] if here else "NO ROOM IS OPEN"
	elif _net.me().get("ready", false):
		%StartText.text = "YOU ARE READY"
		%Count.text = "THE HOST STARTS THE MATCH"
	else:
		%StartText.text = "GET READY"
		%Count.text = "(%d/%d READY)" % [ready, team.size()]
	%StartText.modulate.a = 0.4 if %Start.disabled else 1.0


func _show_map(hosting: bool) -> void:
	var map := GameSession.selected_map if GameSession.selected_map else maps[0]
	var more := maps.filter(func(one: MapData) -> bool: return one.can_enter()).size() > 1
	%Banner.texture = map.banner
	%MapName.text = "MAP: " + map.display_name.to_upper()
	%MapFacts.text = "%d FLOORS · %s" % [map.levels.split("·").size(), map.sectors]
	%Story.button_pressed = not _net.wants_shift
	%Shift.button_pressed = _net.wants_shift
	%ChangeMap.disabled = not hosting or not more
	%ChangeNote.text = "HOST ONLY" if more else "ONLY ONE SO FAR"


## A guest sees his own way to the host, the host the slowest of his guests.
func _show_ping(hosting: bool) -> void:
	var ms := 0
	for id: int in GameSession.players:
		if hosting or id == _net.my_id():
			ms = maxi(ms, GameSession.players[id].ping)
	%Ping.text = "%d ms" % ms if ms else "--"
	%PingBars.ms = ms


func _character(character_id: String) -> CharacterData:
	return characters.filter(func(one: CharacterData) -> bool: return one.character_id == character_id)[0]


## The survivors stand in the middle of their bays, whatever the shape of the screen.
func _fit_stage() -> void:
	var picture: Control = %Picture
	var info: Control = _bays[0].get_node("%Info")
	picture.size = Vector2(%Bays.size.x, info.position.y)
	var middles := PackedFloat32Array()
	for bay: Control in _bays:
		middles.append(bay.position.x + bay.size.x / 2.0 - picture.size.x / 2.0)
	stage.fit(middles, picture.size.y)
