class_name Team
extends Node3D
## Co-op in the hospital: tells the others where the player is, and shows them where they are. Alone it does nothing.

## Of each phone, times a second.
const TELLS := 20.0
## While he talks, his place goes out with each block of his voice, because online every message counts. If none comes for so
## long, in s, it goes alone.
const WAITS := 0.08
## Where each slot starts, from the usual place: to the right and back. In m.
const PLACES: Array[Vector3] = [Vector3.ZERO, Vector3(1.1, 0, 0.5), Vector3(-1.1, 0, 0.5)]
const TEAMMATE := preload("res://scenes/characters/teammate.tscn")

@export var player: Player
@export_file("*.tscn") var lobby_scene := ""

static var it: Team

## peer id -> Teammate
var mates: Dictionary[int, Teammate] = {}
## They sit in the ambulance. Whoever is there first closes the match, and the others see the end all the same.
var is_over := false

var _since := 0.0


func _enter_tree() -> void:
	it = self


func _exit_tree() -> void:
	if it == self:
		it = null


func _ready() -> void:
	if not Network.in_match():
		set_physics_process(false)
		return
	# Others still see and hear him while he reads his menu.
	player.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	player.global_position += player.global_basis * PLACES[Network.it.me().slot]
	Network.it.teammate_moved.connect(_on_moved)
	Network.it.team_changed.connect(_match_up)
	Network.it.line_changed.connect(_on_line)
	Network.it.closed.connect(_on_closed)
	Network.it.voice.told.connect(player.hud.show_message)
	Network.it.voice.spoke.connect(_on_voice)
	_match_up()


func _physics_process(delta: float) -> void:
	_since += delta
	var every := WAITS if Network.it.voice.speaks(Network.it.my_id()) else 1.0 / TELLS
	if _since >= every:
		_since = fmod(_since, every)
		_tell()


func _on_voice() -> void:
	if _since > 0.5 / TELLS:
		_since = 0.0
		_tell()


func _tell() -> void:
	var flags := 0
	if player.crouched:
		flags |= Teammate.Flag.CROUCHED
	if player.flashlight.visible:
		flags |= Teammate.Flag.LAMP
	if player.is_down():
		flags |= Teammate.Flag.DOWN | ceili(maxf(0.0, Rescue.it.left)) << Teammate.CLOCK
	if Rescue.it and Rescue.it.state == Rescue.State.OUT:
		flags |= Teammate.Flag.OUT
	if player.hidden_in:
		flags |= Teammate.Flag.HIDDEN
	Network.it.send_move(player.global_position, Vector2(player.rotation.y, player.head.rotation.x), flags)
	SharedHunters.it.tell()


## The teammates in the hospital. None in a solo game.
static func others() -> Array[Teammate]:
	var all: Array[Teammate] = []
	if it and Network.in_match():
		for mate: Teammate in it.mates.values():
			if mate.is_here:
				all.append(mate)
	return all


## Somebody plays him, the player himself or a friend.
static func plays(character_id: String) -> bool:
	return Network.in_match() and GameSession.players.values().any(func(one: Dictionary) -> bool: return one.character_id == character_id)


## A teammate for everybody else in the match, and none for whoever has left.
func _match_up() -> void:
	for id: int in GameSession.players:
		if id != Network.it.my_id() and not mates.has(id):
			var mate: Teammate = TEAMMATE.instantiate()
			add_child(mate)
			mate.setup(id, load(SaveGame.character_path(GameSession.players[id].character_id)))
			mates[id] = mate
	for id: int in mates.keys():
		if not GameSession.players.has(id):
			player.hud.show_message("%s has left the match." % mates[id].character.display_name)
			mates[id].queue_free()
			mates.erase(id)


func _on_moved(id: int, place: Vector3, turn: Vector2, flags: int, at_ms: int) -> void:
	if mates.has(id):
		mates[id].hear(place, turn, flags, at_ms)


## Online: somebody's line is cut, or there again. Until then he stands still for the others.
func _on_line(id: int, is_up: bool) -> void:
	if id == Network.it.my_id():
		player.hud.show_message("You are connected again." if is_up else "Your connection is gone. Trying again...")
	elif mates.has(id):
		player.hud.show_message(("%s is connected again." if is_up else "%s has lost the connection. Waiting...") % mates[id].character.display_name)


## The host is gone, and the match with him.
func _on_closed(why: String) -> void:
	if is_over:
		return
	Network.notice = why
	set_physics_process(false)
	get_tree().paused = false
	player.hud.show_black(true)
	get_tree().change_scene_to_file(lobby_scene)
