class_name DutyRoom
extends Node3D
## Mission 5 of Craben, "The kind doctor": Dr. Clara lets him in, bandages him, and gives him the key of the basement stairs.
## In the mirror behind her stands somebody else. Then the lights go out, and Brian beats on the other door. Harry runs down
## the east corridor to the south stairs and shuts the doors behind him.

const ORDERS := ["talk", "go_dark", "shut_out", "leave"]

const DOOR := "x 13 -30"
const OTHER_DOOR := "z 16 -37"
const STAIRS := "x 18 -6"
const KEY := "key_stairs_c"
const BULLETS := 6

const CLARA := Vector3(11.45, 0, -34.95)
const MIRROR := Vector3(10.13, 1.46, -34.36)
const LAMP := Vector3(11.0, 1.2, -36.6)
const LAMP_ENERGY := 1.5
## Behind the other door, and where he storms to when it gives way.
const BRIAN := Vector3(17.35, 0, -37.0)
const IN_THE_ROOM := Vector3(13.2, 0, -35.6)
const ROOM := Rect2(10, -40, 6, 10)
const STAIRWELL := Rect2(16, -6, 4, 6)

const HEAVY := "Something heavy stands behind it. The other door, by the north corridor."
const SHUT_STAIRS := "The south stairs are locked. The sign says: BASEMENT."
const BOLTED := "He is still out there. You leave it shut."

## What she does, who looks where, and what is said. After TEND he is well again. MIRROR: she turns to it.
enum Does { IDLE, TALK, TEND, MIRROR, GIVE }
const TALK: Array[Array] = [
	[Does.TEND, "The doctor: \"Come in. Hold still, and let me look at you.\""],
	[Does.TALK, "Dr. Clara: \"There. My name is Clara. I am the doctor on duty tonight.\""],
	[Does.IDLE, "Harry: \"What happened to them?\""],
	[Does.TALK, "Dr. Clara: \"The coffee machine on the third floor. They all drank from it. They have not slept since.\""],
	[Does.IDLE, "Harry: \"And you?\""],
	[Does.TALK, "Dr. Clara: \"I sat in the waiting room. Nobody offered me a cup.\""],
	[Does.IDLE, "Harry: \"I brought a boy here. Aliebel. Did he live?\""],
	[Does.MIRROR, "Dr. Clara: \"He is asleep. He waited so long.\""],
	[Does.TALK, "Dr. Clara: \"The stairs up are full of hair, and the elevators need power. There is a generator in the basement.\""],
	[Does.GIVE, "Dr. Clara: \"This is the key of the south stairs. And take these, they were the guard's.\""],
]
const TENDS := 3.6
const TAKEN := "The key of the basement stairs, and six bullets."
const WHISPERS: Array[String] = ["Dr. Clara: \"That is Brian. He heard your gun.\"", "Dr. Clara: \"Behind him he sees nothing. A shut door holds him for a while.\"",
		"Dr. Clara: \"The south stairs. Run, Harry.\""]
const SHUT_IT := "Shut the doors behind you!"
const NOT_ALL := "Somebody is still out there. All of you have to be in here."
const HARRY_SAYS := "Harry: \"I never told her my name.\""

## In s: from the key to the dark, from the dark to the first blow, between her words, and how long the door holds.
const DARK_AFTER := 3.2
const BEATS_AFTER := 1.4
const WORDS_EVERY := 3.0
const HOLDS := 10.5
## Lost, he is after him again so soon.
const CALLS_EVERY := 5.0
## He beats on the last door so long, and comes at all within the second.
const BEATS_LAST := 5.5
const GIVES_UP := 22.0

enum Stage { SHUT, READY, KEY, CHASE, DONE }

@export var player: Player

var stage := Stage.SHUT
var clara: DrClara
var mirror: CrabenMirror

var _line := -1
var _tends := 0.0
var _since := 0.0
var _burst := false
var _told := false
var _lost := 0.0
var _beaten := 0.0
var _lamp := OmniLight3D.new()
var _doorway := Doorway.new()

## In a hurry he need not look at one of the open leaves: this fills the doorway of the stairs.
class Doorway extends StaticBody3D:
	var duty: DutyRoom
	var stairs: DoubleDoor

	func get_prompt(who: Player) -> String:
		return stairs.get_prompt(who) if duty.stage == Stage.CHASE and stairs.is_open else ""

	func interact(who: Player) -> void:
		stairs.interact(who)


@onready var brian: Brian = $Brian
@onready var _level: Craben = get_parent()


func _ready() -> void:
	brian.go_away()


func lay_out() -> void:
	for title: String in [DOOR, OTHER_DOOR]:
		_level.door(title).opens_by_hand = false
		_level.door(title).locked_message = GuardRoom.DUTY_SHUT
	var stairs := _level.door(STAIRS)
	stairs.opens_by_hand = true
	_level.lock(stairs, KEY, "Unlock the stairs", SHUT_STAIRS)
	stairs.closed.connect(_on_stairs_shut)
	_doorway.duty = self
	_doorway.stairs = stairs
	_doorway.name = "Doorway"
	_doorway.collision_layer = 0
	_doorway.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 2.0, 0.1)
	shape.shape = box
	_doorway.add_child(shape)
	_doorway.position = stairs.position + Vector3.UP
	add_child(_doorway)
	mirror = CrabenMirror.new()
	mirror.name = "Mirror"
	mirror.player = player
	mirror.position = MIRROR
	mirror.rotation.y = PI / 2.0
	add_child(mirror)
	_lamp.name = "DeskLamp"
	_lamp.position = LAMP
	_lamp.light_color = Color(1.0, 0.78, 0.5)
	_lamp.light_energy = LAMP_ENERGY
	_lamp.omni_range = 6.5
	_lamp.visible = false
	add_child(_lamp)
	player.see_layers(0xFFFFF & ~CrabenMirror.LAYER)
	# Fiona and he himself, when the mirror shows them, throw no shadow before him.
	player.flashlight.shadow_caster_mask &= ~CrabenMirror.LAYER


## Mission 4 is done: she lets him in.
func make_ready() -> void:
	stage = Stage.READY
	var door := _level.door(DOOR)
	door.opens_by_hand = true
	door.locked_message = ""
	_level.door(OTHER_DOOR).locked_message = HEAVY
	_stand_clara()


func _stand_clara() -> void:
	clara = DrClara.new()
	clara.player = player
	clara.position = CLARA
	clara.rotation.y = PI
	clara.prompt = "Talk to the doctor"
	clara.used.connect(func() -> void: SharedWorld.order(self, "talk", [_line + 1]))
	add_child(clara)
	mirror.is_on = true
	_lamp.visible = true


func talks() -> bool:
	return stage == Stage.READY and _line >= 0


## next: two at once hear the same line.
func talk(next: int) -> void:
	if stage != Stage.READY or next != _line + 1:
		return
	_line = next
	if _line >= TALK.size():
		_give()
		return
	var does: Does = TALK[_line][0]
	player.hud.show_message(TALK[_line][1])
	clara.looks_at = MIRROR if does == Does.MIRROR else Vector3.ZERO
	clara.play(["Idle", "Talk", "Tend", "Idle", "Give"][does])
	clara.prompt = "Take the key" if _line == TALK.size() - 1 else "Go on"
	if does == Does.TEND:
		clara.prompt = ""
		_tends = TENDS
		Sounds.on(player, "bandage")


func _give() -> void:
	player.items.append(KEY)
	if player.gun:
		player.gun.spare += BULLETS
	Sounds.on(player, "take_key")
	player.hud.show_message(TAKEN)
	clara.play("Idle")
	clara.prompt = ""
	stage = Stage.KEY
	_since = 0.0
	_level.checkpoint("the duty room")


func _physics_process(delta: float) -> void:
	_since += delta
	match stage:
		Stage.READY:
			if _tends > 0.0:
				_tends -= delta
				if _tends <= 0.0:
					player.wounds.heal_all()
					clara.play("Idle")
					clara.prompt = "Go on"
		Stage.KEY:
			if _since > DARK_AFTER:
				_since = -INF
				SharedWorld.agree(self, "go_dark")
		Stage.CHASE:
			_chase(delta)
		Stage.DONE:
			_leave_him(delta)


# ---------------------------------------------------------------- in the dark

func go_dark() -> void:
	if stage != Stage.KEY:
		return
	stage = Stage.CHASE
	_since = 0.0
	_burst = false
	_told = false
	_lamp.visible = false
	Sounds.on(player, "power_down")
	Power.go_out(_level)
	_level.go_dark()
	await _pause(BEATS_AFTER)
	if stage != Stage.CHASE:
		return
	mirror.is_on = false
	SharedHunters.hand(brian, 1)
	brian.come(BRIAN, PI / 2.0)
	brian.beat_on(_level.door(OTHER_DOOR), HOLDS)
	for line in WHISPERS:
		if stage != Stage.CHASE or clara == null:
			return
		player.hud.show_message(line)
		await _pause(WORDS_EVERY)


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, true).timeout


func _chase(delta: float) -> void:
	var at_stairs := in_stairwell(player.global_position) and _level.door(STAIRS).is_open
	_doorway.collision_layer = LooseThings.REACH_LAYER if at_stairs else 0
	if at_stairs and not _told:
		_told = true
		player.hud.show_message(SHUT_IT)
	if clara and (_burst or _since > BEATS_AFTER + WORDS_EVERY * WHISPERS.size() and not _sees(clara)):
		_vanish()
	if not _burst:
		if _since > BEATS_AFTER + 0.5 and not brian.is_beating():
			_burst = true
			brian.storm(IN_THE_ROOM)
		return
	if brian.state in [Hunter.State.HUNT, Hunter.State.SWING, Hunter.State.HURT]:
		_lost = 0.0
	else:
		_lost += delta
		if _lost > CALLS_EVERY:
			_lost = 0.0
			brian.chase()


## When he looks for her again she is not there.
func _vanish() -> void:
	clara.queue_free()
	clara = null


func _sees(who: Node3D) -> bool:
	var eye := player.head.global_position
	return ROOM.has_point(Vector2(eye.x, eye.z)) and (-player.head.global_basis.z).angle_to(who.global_position + Vector3.UP - eye) < 0.9


static func in_stairwell(at: Vector3) -> bool:
	return STAIRWELL.has_point(Vector2(at.x, at.z))


func _on_stairs_shut() -> void:
	if stage != Stage.CHASE or not brian.away and in_stairwell(brian.global_position) or not _level.any_in(in_stairwell):
		return
	if _level.all_in(in_stairwell):
		SharedWorld.agree(self, "shut_out")
	else:
		player.hud.show_message(NOT_ALL)


func shut_out() -> void:
	if stage != Stage.CHASE:
		return
	stage = Stage.DONE
	_since = 0.0
	_beaten = 0.0
	_doorway.collision_layer = 0
	if clara:
		_vanish()
	_shut_for_good()
	brian.shut_out = _level.door(STAIRS)
	if not _burst:
		_burst = true
		brian.burst(_level.door(OTHER_DOOR))
	brian.chase()


func _shut_for_good() -> void:
	var stairs := _level.door(STAIRS)
	stairs.opens_by_hand = false
	stairs.locked_message = BOLTED


## He beats on it for a while, and then it is quiet.
func _leave_him(delta: float) -> void:
	if brian.away:
		return
	if brian.is_beating() and brian.global_position.distance_to(_level.door(STAIRS).global_position) < 3.0:
		_beaten += delta
	if _beaten > BEATS_LAST or _since > GIVES_UP:
		_since = 0.0
		_beaten = 0.0
		SharedWorld.agree(self, "leave")


func leave() -> void:
	if brian.away:
		return
	brian.go_away()
	_level.checkpoint("the south stairs")
	await _pause(2.2)
	player.hud.show_subtitle(HARRY_SAYS)


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"stage": stage}


## GuardRoom calls make_ready() if that is where he was, or was before.
func load_state(state: Dictionary) -> void:
	var was := int(state.stage) as Stage
	if was == Stage.SHUT:
		return
	if stage == Stage.SHUT:
		make_ready()
	stage = was
	if stage == Stage.KEY:
		_since = 0.0
		clara.prompt = ""
	elif stage >= Stage.CHASE:
		stage = Stage.DONE
		_vanish()
		mirror.is_on = false
		_lamp.visible = false
		Power.set_on(false, _level)
		_level.go_dark()
		_shut_for_good()
