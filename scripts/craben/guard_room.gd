class_name GuardRoom
extends Node3D
## Mission 4 of Craben, "Six bullets": bandages from the pharmacy, the code out of the guards' book, and their revolver. The
## alarm goes off, and four of the sleepless come for him, two and two.

const ORDERS := ["open_up", "two_more", "fall_silent"]

const PHARMACY := "x 14_5 -10"
const SECURITY := "z 8 -2"
const LOCK := Vector3(7.9, 1.32, -3.0)
const BOOK := Vector3(-12.6, 0.785, -4.3)
const GUN := Vector3(12.75, 0.785, -0.62)
const BULLETS := Vector3(13.85, 0.785, -0.62)
const BANDAGES: Array[Vector3] = [Vector3(15.3, 0.925, -6.2), Vector3(15.3, 0.925, -5.5)]
const MORE := 6

const PAGE := """GUARDS, SEPTEMBER 1985

09/05  14:10
Drunk man at the front doors. Sent home.

09/08  21:30
Woman carried out. Would not leave her son.

09/12  03:20
Coffee machine on 3 makes noises.
Nobody there."""
const PAGE_SAYS := "\"09/08, 21:30. Woman carried out. Would not leave her son.\""
const HARRY_SAYS := "Harry: \"Fiona. They carried her out, and her boy was still in there.\""
const GUN_SAYS := "The guard's revolver, six bullets. The alarm goes off!"
const GUN_HOW := "Look at them and tap FIRE. SCOPE brings them closer. Aim at the light in the chest."
const GUN_HOW_MOUSE := "Look at them and press the right mouse button. Aim at the light in the chest."
const SHE_SAYS: Array[String] = ["A woman on the speaker: \"You with the gun. Are you still alive?\"",
		"\"Come to the duty room, by the north corridor. Quickly. Before Brian hears it.\""]
const DUTY_SHUT := "Locked. Behind it somebody holds their breath."

## Where they come from: whatever is farthest from him.
const FROM: Array[Vector3] = [Vector3(-12, 0, -12), Vector3(-7, 0, -12), Vector3(-2, 0, -12), Vector3(3, 0, -12), Vector3(12, 0, -12)]
const FIRST_AFTER := 1.5
## The other two after so long, or as soon as the first two are dead.
const SECOND_AFTER := 26.0
const CALLS_EVERY := 3.0
const CALLS := 120.0
const BELL := Vector3(0, 3.0, -5)

enum Stage { LOCKED, OPEN, ALARM, CLEAR }

@export var player: Player

var stage := Stage.LOCKED
var has_read := false
var gun: Revolver
var pharmacy_seen := false

var _since := 0.0
var _called := 0
var _until_call := 0.0
var _bell := AudioStreamPlayer3D.new()

@onready var woken: Array[Sleepless] = [$Woken1, $Woken2, $Woken3, $Woken4]
@onready var _level: Craben = get_parent()
@onready var _screen: KeypadScreen = $"../KeypadScreen"


class Lock extends StaticBody3D:
	var room: GuardRoom

	func get_prompt(_player: Player) -> String:
		return "Use the lock" if room.stage == Stage.LOCKED else ""

	func interact(who: Player) -> void:
		if room.stage == Stage.LOCKED:
			room._screen.open(who, LOCK)


func _ready() -> void:
	for one in woken:
		one.go_away()
		one.died.connect(_on_died)


func lay_out() -> void:
	_level.lock(_level.door(PHARMACY), CrabenFilms.KEY, "Unlock the pharmacy", "Locked. PHARMACY.")
	_level.door(PHARMACY).opened.connect(func() -> void: _level.checkpoint("the pharmacy"), CONNECT_ONE_SHOT)
	var door := _level.door(SECURITY)
	door.opens_by_hand = false
	door.locked_message = "SECURITY. It opens with the lock on the wall."
	var lock := Lock.new()
	lock.room = self
	_level.thing(lock, "keypad", LOCK, -90.0, Vector3(0.36, 0.5, 0.25), "", true)
	for i in BANDAGES.size():
		var roll := _level.thing(Pickup.new(), "bandage", BANDAGES[i], 80.0 + 50.0 * i, Vector3(0.9, 0.3, 0.45), "PharmacyBandage%d" % (i + 1)) as Pickup
		roll.item = Wounds.BANDAGE
		roll.prompt = "Take the bandage"
		roll.taken_message = "A bandage."
	var book := _level.paper(PAGE)
	_level.thing(book, "register", BOOK, 180.0, Vector3(0.7, 0.2, 0.5), "GuardsBook")
	(book.get_node("Text") as Label3D).font_size = 32
	book.prompt = "Read the guards' book"
	book.says = PAGE_SAYS
	book.read.connect(_on_read)
	var pistol := _level.thing(Pickup.new(), "revolver", GUN, 70.0, Vector3(0.6, 0.3, 0.9)) as Pickup
	var lies: MeshInstance3D = pistol.get_node("Mesh")
	lies.rotation.z = PI / 2.0
	lies.position.y = 0.024
	pistol.item = Revolver.KIND
	pistol.prompt = "Take the revolver"
	pistol.taken_message = GUN_SAYS
	pistol.taken.connect(_on_gun)
	var box := _level.thing(Pickup.new(), "bullets", BULLETS, 20.0, Vector3(0.6, 0.3, 0.9)) as Pickup
	box.prompt = "Take six bullets"
	box.taken_message = "Six more bullets."
	box.taken.connect(_on_bullets)
	_screen.solved.connect(_on_code)
	var ring: AudioStreamWAV = preload("res://assets/sounds/alarm_bell.wav").duplicate()
	ring.loop_mode = AudioStreamWAV.LOOP_FORWARD
	ring.loop_end = int(ring.get_length() * ring.mix_rate)
	_bell.stream = ring
	_bell.bus = &"SFX"
	_bell.unit_size = 7.0
	_bell.max_distance = 60.0
	_bell.volume_db = -5.0
	_bell.position = BELL
	add_child(_bell)


func _on_read() -> void:
	if has_read:
		return
	has_read = true
	await get_tree().create_timer(5.0, false).timeout
	player.hud.show_subtitle(HARRY_SAYS)


func _on_code(with: String) -> void:
	if with == KeypadScreen.CODE:
		SharedWorld.order(self, "open_up")


func open_up() -> void:
	if stage != Stage.LOCKED:
		return
	if _screen.code == KeypadScreen.CODE:
		_screen.step_back()
	stage = Stage.OPEN
	_unlock()
	Sounds.at(_level.door(SECURITY), "bolt", DoubleDoor.MIDDLE)
	player.hud.show_message("The lock clicks. The door is open.")
	_level.checkpoint("the security room")


func _unlock() -> void:
	var door := _level.door(SECURITY)
	door.opens_by_hand = true
	door.unlock()


## Bullets without a gun wait in his pocket.
func _on_bullets() -> void:
	player.items.erase("")
	if gun:
		gun.spare += MORE


func _on_gun() -> void:
	give_gun(Revolver.HOLDS, 0 if _level.has_node("Bullets") else MORE)
	stage = Stage.ALARM
	_since = 0.0
	_called = 0
	_bell.play()
	await get_tree().create_timer(4.0, false).timeout
	if player.hud.is_silent():
		player.hud.show_message(GUN_HOW if DisplayServer.is_touchscreen_available() else GUN_HOW_MOUSE)


func give_gun(loaded: int, spare: int) -> void:
	gun = Revolver.new()
	gun.loaded = loaded
	gun.spare = spare
	player.add_child(gun)


func _physics_process(delta: float) -> void:
	if stage != Stage.ALARM:
		return
	_since += delta
	if SharedWorld.leads() and (_called == 0 and _since > FIRST_AFTER or _called == 2 and (_since > SECOND_AFTER or woken[0].dead and woken[1].dead)):
		_send(_called)
		_called += 2
	_until_call -= delta
	if _until_call <= 0.0:
		_until_call = CALLS_EVERY
		for one in woken:
			if not one.away and not one.dead and not one.puppet:
				one.hear(_level.nearest(one.global_position).global_position, CALLS)


## Two of them, from the two places farthest from him.
func _send(from: int) -> void:
	var places: Array[Vector3] = FROM.duplicate()
	var him := _level.nearest(GUN)
	places.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(him.global_position) > b.distance_to(him.global_position))
	# Not where one of the others is just now.
	places = places.filter(func(at: Vector3) -> bool: return woken.all(func(one: Sleepless) -> bool: return one.away or one.dead or one.global_position.distance_to(at) > 1.2))
	SharedWorld.agree(self, "two_more", [from, places.slice(0, 2), him.global_position, Craben.id_of(him)])


func two_more(from: int, places: Array, him: Vector3, who: int) -> void:
	for i in 2:
		var way: Vector3 = him - places[i]
		SharedHunters.hand(woken[from + i], who)
		woken[from + i].come(places[i], atan2(-way.x, -way.z))
	_until_call = 0.0


func _on_died() -> void:
	if stage == Stage.ALARM and woken.all(func(one: Sleepless) -> bool: return one.dead):
		SharedWorld.agree(self, "fall_silent")


func fall_silent() -> void:
	if stage != Stage.ALARM:
		return
	stage = Stage.CLEAR
	_bell.stop()
	$"../DutyRoom".make_ready()
	_level.checkpoint("the lobby")
	for line in SHE_SAYS:
		await get_tree().create_timer(3.5, false).timeout
		Sounds.on(player, "radio_call", -10.0)
		player.hud.show_subtitle(line)


# ---------------------------------------------------------------- kept with the level

func save_gun() -> Array:
	return [gun.loaded, gun.spare, gun.has_shotgun, gun.shells, gun.spare_shells]


func save_state() -> Dictionary:
	return {"stage": stage, "read": has_read, "gun": save_gun() if gun else []}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	has_read = state.read
	if stage >= Stage.OPEN:
		_unlock()
	if state.gun:
		give_gun(int(state.gun[0]), int(state.gun[1]))
		# From mission 17 on.
		if state.gun.size() > 2 and state.gun[2]:
			gun.give_shotgun(int(state.gun[3]), int(state.gun[4]))
	# From a version without mission 5, too.
	if stage == Stage.CLEAR and $"../DutyRoom".stage == DutyRoom.Stage.SHUT:
		$"../DutyRoom".make_ready()
