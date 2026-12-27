class_name Music
extends Node
## The music, in the menus and in the game. It runs as the autoload MusicManager, so a song goes on from one menu to the
## next. In the game it follows the heart (scripts/heart.gd): calm while nothing is near, uneasy when something is near or
## looks for him, and loud while it hunts him. The songs come from tools/build_music.py.

enum Mood { NONE, MENU, CALM, NEAR, CHASE, ENDING }

## How loud each song is. The songs themselves are all equally loud. Calm has to leave room for footsteps.
const LOUD_DB := {Mood.MENU: -4.0, Mood.CALM: -14.0, Mood.NEAR: -10.0, Mood.CHASE: -4.0, Mood.ENDING: -2.0}
## Seconds to come, and to go.
const COMES := {Mood.MENU: 1.5, Mood.CALM: 6.0, Mood.NEAR: 2.5, Mood.CHASE: 0.4, Mood.ENDING: 0.6}
const GOES := {Mood.MENU: 1.2, Mood.CALM: 4.0, Mood.NEAR: 5.0, Mood.CHASE: 3.5, Mood.ENDING: 1.5}
## These start somewhere in the middle, or he would always hear the same first notes.
const ANYWHERE: Array[Mood] = [Mood.CALM, Mood.NEAR]
## The fear that brings the uneasy song, and the fear that ends it.
const NEAR_FROM := 0.45
const NEAR_UNTIL := 0.2
## Seconds the chase goes on after it has lost him.
const CHASE_LASTS := 2.5
## How much quieter it is while somebody speaks, also a friend in co-op, and while he works on a puzzle. Some of those are
## solved by ear.
const UNDER_VOICE_DB := -9.0
const UNDER_WORK_DB := -16.0
## Decibels per second.
const DUCKS := 24.0
const SILENT_DB := -60.0

static var it: Music

var mood := Mood.NONE

var _levels := {}
var _duck := 0.0
var _since_hunted := INF
var _hushed: Node
var _song: Dictionary[Mood, AudioStreamPlayer] = {}


func _ready() -> void:
	it = self
	_song = {Mood.MENU: $Menu, Mood.CALM: $Calm, Mood.NEAR: $Near, Mood.CHASE: $Chase, Mood.ENDING: $Ending}
	for one in _song:
		_levels[one] = 0.0


## No music for the rest of this level: outside there is only the wind.
static func hush() -> void:
	if it:
		it._hushed = it._player()


## And again, for the last chase.
static func speak_up() -> void:
	if it:
		it._hushed = null


## Quiet, whatever plays now.
static func fade_out() -> void:
	if it:
		hush()
		it._enter(Mood.NONE)


## The song of the ending. It goes on in the main menu until it is over.
static func end() -> void:
	if it:
		it._enter(Mood.ENDING)


func _process(delta: float) -> void:
	var next := _wanted(delta)
	if next != mood:
		_enter(next)
	_duck = move_toward(_duck, _wanted_duck(), DUCKS * delta)
	for one in _song:
		var goal := 1.0 if one == mood else 0.0
		if _levels[one] == 0.0 and goal == 0.0:
			continue
		_levels[one] = move_toward(_levels[one], goal, delta / (COMES[one] if goal else GOES[one]))
		var player := _song[one]
		if _levels[one] == 0.0:
			player.stop()
			continue
		var loud: float = maxf(LOUD_DB[one] + _duck + linear_to_db(_levels[one]), SILENT_DB)
		# Only when it changed. Each new value costs the sound thread something.
		if absf(player.volume_db - loud) > 0.05:
			player.volume_db = loud


func _enter(next: Mood) -> void:
	mood = next
	if next == Mood.NONE or _song[next].playing:
		return
	var player := _song[next]
	player.volume_db = SILENT_DB
	player.play(randf() * player.stream.get_length() if next in ANYWHERE else 0.0)


func _wanted(delta: float) -> Mood:
	var scene := get_tree().current_scene
	if scene is LoadingScreen:
		# Pedro calls.
		return Mood.NONE
	if mood == Mood.ENDING and _song[Mood.ENDING].playing:
		return Mood.ENDING
	if scene is MenuScreen:
		return Mood.MENU
	var player := _player()
	if player == null or player == _hushed:
		return Mood.NONE
	if player.is_away():
		# It has him. He must not wake up to the chase.
		_since_hunted = INF
	else:
		_since_hunted = 0.0 if player.heart.hunted else _since_hunted + delta
	if _since_hunted < CHASE_LASTS:
		return Mood.CHASE
	var uneasy := mood == Mood.NEAR or mood == Mood.CHASE
	return Mood.NEAR if player.heart.fear > (NEAR_UNTIL if uneasy else NEAR_FROM) else Mood.CALM


func _wanted_duck() -> float:
	if mood in [Mood.MENU, Mood.ENDING]:
		return 0.0
	var player := _player()
	if player and player.puzzle:
		return UNDER_WORK_DB
	for voice in get_tree().get_nodes_in_group("voices"):
		if voice.playing:
			return UNDER_VOICE_DB
	return UNDER_VOICE_DB if Network.it.voice.a_friend_speaks() else 0.0


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player
