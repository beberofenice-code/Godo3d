class_name SquadLobby
extends MenuScreen
## Sheet docs/sketches/ui/05. Opens a room as soon as it is there: the host shows his code, friends come in with it. The
## room is on this Wi-Fi. Only if he taps ONLINE it is on the internet.

const OPENING := "Opening a room on the internet..."
const STEPS := "1  Both phones on the same Wi-Fi, or on your hotspot.\n2  Your friend opens CO-OP and taps JOIN.\n3  They type this code, or tap your room in the list."
const STEPS_ONLINE := "1  Send this code to your friend. Your room stays open.\n2  Your friend opens CO-OP, taps JOIN and types it.\n3  Both phones are on the internet, wherever they are."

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
	_net.knocked.connect(join_panel.say)
	_net.line_changed.connect(_on_line)
	_net.voice.told.connect(say)
	_net.finder.changed.connect(func() -> void: join_panel.show_rooms(_net.finder.rooms))
	%Back.pressed.connect(go_back)
	%Host.pressed.connect(_open_room)
	%OnWifi.pressed.connect(_choose_line.bind(false))
	%Online.pressed.connect(_choose_line.bind(true))
	%Join.pressed.connect(_look_for_rooms)
	%EnterCode.pressed.connect(_look_for_rooms)
	%Solo.pressed.connect(_play_alone)
	%Copy.pressed.connect(_copy_code)
	%CopyInvite.pressed.connect(_copy_code)
	%ChangeMap.pressed.connect(func() -> void: %MapPanel.open(_open_maps(), _map()))
	%MapPanel.chosen.connect(_change_map)
	%Story.pressed.connect(_choose_shift.bind(false))
	%Shift.pressed.connect(_choose_shift.bind(true))
	%Start.pressed.connect(_on_start)
	%CloseInvite.pressed.connect(func() -> void: %InvitePanel.hide())
	join_panel.chosen.connect(_on_code)
	join_panel.cancelled.connect(_on_join_cancelled)
	%DressUp.pressed.connect(_dress_up)
	%CloseLook.pressed.connect(func() -> void: %LookOver.hide())
	%Look.changed.connect(func() -> void: _net.pick(%Look.character_id))
	for bay: SquadBay in _bays:
		bay.invited.connect(_invite)
	for button: Button in %Picks.get_children():
		button.pressed.connect(func() -> void: _on_pick(_cast()[_picks.find(button)].character_id))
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
	elif %MapPanel.visible:
		%MapPanel.hide()
	elif %LookOver.visible:
		%LookOver.hide()
	elif join_panel.visible:
		_on_join_cancelled()
	elif not _leaving:
		_net.leave()
		super()


func _open_room() -> void:
	join_panel.hide()
	if not _net.is_host() or _net.phase != Network.Phase.LOBBY or _is_online() != _net.wants_online:
		var why := _net.host(GameSession.selected_map if GameSession.selected_map else maps[0], _net.wants_online)
		say(OPENING if _net.wants_online and not why else why if why or not _net.goes_on_from else _how_far())
	_show_team()


func _choose_line(online: bool) -> void:
	if _net.phase == Network.Phase.LOBBY and not _net.is_host():
		say("You are in the room of a friend. Tap HOST for your own.")
		_show_team()
		return
	_net.wants_online = online
	_open_room()


func _is_online() -> bool:
	return _net.line() != null


## Online: a line is cut, or there again.
func _on_line(id: int, is_up: bool) -> void:
	if id == _net.my_id():
		say("" if is_up else "The connection is gone. Trying again...")
	elif not is_up and not _leaving:
		say("%s is away for a moment." % GameSession.players[id].name)
	else:
		say("")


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
	if %Say.text == OPENING or not _net.is_host():
		say("Your room is open. Send the code to your friend." if _net.is_host() else "")
	_show_team()


## Never got in, or the room is gone.
func _on_closed(why: String) -> void:
	if join_panel.visible:
		join_panel.show_busy(false)
		join_panel.say(why)
		# The list went silent while it knocked.
		_net.look_for_rooms()
	else:
		if why == Network.NO_SERVER:
			# It would only fail again. He can tap ONLINE once more, or play on the Wi-Fi.
			_show_team()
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


## Whoever belongs to no story wears what he likes. The others see it at once.
func _dress_up() -> void:
	%Look.show_look(_net.me().character_id)
	%LookOver.show()


func _on_start() -> void:
	if _net.is_host():
		_net.start_match()
	else:
		_net.set_ready(not _net.me().get("ready", false))


## All that a squad can go to.
func _open_maps() -> Array[MapData]:
	return maps.filter(func(map: MapData) -> bool: return map.can_enter() and not map.is_solo)


func _change_map(map: MapData) -> void:
	if map == _map():
		return
	_net.change_map(map)
	say(_how_far() if _net.goes_on_from else "")
	_show_team()


## Who can be played on this map.
func _cast() -> Array[CharacterData]:
	return characters.filter(func(one: CharacterData) -> bool: return one.character_id in Network.cast())


## Sheet SYS 07: with a shift, every match has other locks, other hiding places and another way out.
func _choose_shift(on: bool) -> void:
	if _map().keeps_squad:
		_choose_to_go_on(on)
	elif _net.is_host():
		_net.choose_shift(on)
		say("Each shift has other locks, hiding places and exits." if on else "")
	elif _net.phase == Network.Phase.LOBBY:
		say("The host chooses the story or a shift.")
	_show_team()


## Craben has no shifts. There the same two buttons are NEW GAME and CONTINUE.
func _choose_to_go_on(on: bool) -> void:
	if _net.is_host():
		_net.choose_to_go_on(on)
		say(_how_far() if on else "A new game. Your squad's old progress stays until you reach the first safe place." if Network.saved_place() else "")
	elif _net.phase == Network.Phase.LOBBY:
		say("The host chooses a new game or CONTINUE.")


func _how_far() -> String:
	return "Your squad goes on from %s." % _net.goes_on_from


func _map() -> MapData:
	return GameSession.selected_map if GameSession.selected_map else maps[0]


func _copy_code() -> void:
	DisplayServer.clipboard_set(RoomCode.shown(_net.code))
	%CopyInvite.text = "COPIED"
	say("Code copied. Send it to your friends.")


func _invite() -> void:
	%BigCode.text = RoomCode.shown(_net.code)
	%Steps.text = STEPS_ONLINE if _is_online() else STEPS
	%CopyInvite.text = "COPY"
	%InvitePanel.show()


func _show_team() -> void:
	if _leaving:
		return
	var team := GameSession.players
	var here := _net.phase == Network.Phase.LOBBY
	var hosting := here and _net.is_host()
	var opening := _net.phase == Network.Phase.JOINING and not join_panel.visible
	var online := _is_online() if here else _net.wants_online
	%OnWifi.button_pressed = not online
	%Online.button_pressed = online
	%Host.button_pressed = hosting or not here and not join_panel.visible
	%Join.button_pressed = here and not hosting
	%Mode.text = ("ONLINE " if online else "LAN ") + ("HOST" if hosting else "GUEST") if here else "OPENING" if opening else "OFFLINE"
	%Code.text = RoomCode.shown(_net.code) if here else "-- ----"
	%Copy.disabled = not here
	%EnterCode.text = RoomCode.shown(_net.code) if here and not hosting else "[ ENTER 6-CHARACTER CODE ]"
	_show_map(hosting)
	_show_ping()
	var taken := {}
	for id: int in team:
		taken[team[id].character_id] = id
	var cast := _cast()
	var free := cast.filter(func(one: CharacterData) -> bool: return not taken.has(one.character_id))
	for slot in _bays.size():
		var bay: SquadBay = _bays[slot]
		var ids := team.keys().filter(func(id: int) -> bool: return team[id].slot == slot)
		if ids:
			var who := _character(team[ids[0]].character_id)
			bay.show_player(ids[0], who)
			stage.show_survivor(slot, who, false, team[ids[0]].look)
		else:
			var who: CharacterData = free.pop_front()
			bay.show_open(who, hosting)
			stage.show_survivor(slot, who, true)
	for i in _picks.size():
		_picks[i].visible = i < cast.size()
		if i >= cast.size():
			continue
		var owner_id: int = taken.get(cast[i].character_id, 0)
		_picks[i].button_pressed = here and owner_id == _net.my_id()
		_picks[i].disabled = not here or owner_id != 0 and owner_id != _net.my_id()
		_picks[i].text = cast[i].display_name.to_upper() + ("\nTAKEN" if here and _picks[i].disabled else "")
	%DressUp.visible = here and Looks.can_dress(_net.me().get("character_id", ""))
	if not %DressUp.visible:
		%LookOver.hide()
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
	var map := _map()
	var more := _open_maps().size() > 1
	if not hosting:
		%MapPanel.hide()
	%Banner.texture = map.banner
	%MapName.text = "MAP: " + map.display_name.to_upper()
	%MapFacts.text = "%d FLOORS · %s" % [map.levels.split("·").size(), map.sectors]
	var goes_on := not _net.goes_on_from.is_empty()
	%Story.text = "NEW GAME" if map.keeps_squad else "STORY"
	if map.keeps_squad:
		%Story.add_theme_font_size_override("font_size", 20)
	else:
		%Story.remove_theme_font_size_override("font_size")
	%Shift.text = "CONTINUE" if map.keeps_squad else "QUARANTINE SHIFT"
	%Story.button_pressed = not (_net.wants_shift or goes_on)
	%Shift.button_pressed = _net.wants_shift or goes_on
	# There is only room for one of them.
	%ChangeMap.visible = more
	%Banner.visible = not more
	%MapFacts.visible = not more
	%ChangeMap.disabled = not hosting
	%Shift.disabled = not goes_on and Network.saved_place().is_empty() if map.keeps_squad and hosting else not map.has_shifts() and not goes_on


## A guest sees his own way to the host, the host the slowest of his guests.
func _show_ping() -> void:
	var ms := _net.slowest()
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
