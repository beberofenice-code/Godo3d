class_name Houses
extends TownPart
## Missions 11 and 12, two houses on the south street. In one of them hides the friend who was with Nicole that night. In the other
## one is the mirror, and what she had kept from Waipu Hospital. Then it rings at that very door.

const KEY := "key_nicole"
const BAND := "wristband"
const KNOCK_AT := Vector3(12.55, 1.1, 27.91)
const MIRROR := Vector3(-7.1, 1.55, 16.3)
const HUM := preload("res://assets/characters/bagakay/sounds/nicole_hum.wav")
## It rings so long after he has taken it, in s.
const RINGS_AFTER := 3.2
const HER_DOOR := Vector3(-2.95, 1.3, 28.4)

var is_open := false
var has_told := false
var has_looked := false
var has_rung := false
var friend: Survivor

var _hum := AudioStreamPlayer3D.new()
var _until_hum := 2.0


func lay_out() -> void:
	guest("SouthOne", Vector3(4.0, 0, 33.6), -1.0, [Vector3(4, 0, 33), Vector3(14, 0, 32), Vector3(-4, 0, 32)])
	guest("SouthTwo", Vector3(18.6, 0, 31.8), 1.8, [Vector3(18, 0, 32), Vector3(8, 0, 31.4)])
	_level.lock(_level.door("Hers"), KEY, "Unlock Nicole's house", "Locked. Nicole's house.")
	var door := _level.door("NextDoor")
	door.opens_by_hand = false
	door.locked_message = "Somebody holds it shut from inside."
	spot(KNOCK_AT, Vector3(1.2, 2.2, 0.7), "Knock", func() -> String: return "" if is_open else "Knock", _knock)
	friend = _level.person("friend", "Friend", Vector3(13.6, 0.02, 24.6), PI)
	friend.ask = _ask_friend
	friend.does = _tell
	spot(MIRROR, Vector3(0.9, 1.1, 0.3), "Mirror", func() -> String: return "" if has_looked else "Look into the mirror", _look)
	var band := _level.thing(Pickup.new(), "wristband", Vector3(-7.02, 0.90, 16.52), 0.0, Vector3(0.6, 0.18, 0.4), "Wristband") as Pickup
	band.item = BAND
	band.prompt = "Take the wristband"
	band.taken_message = "A wristband, cut open: WAIPU HOSPITAL. NICOLE. OCTOBER 14, 1988. She had kept it."
	band.taken.connect(_on_band)
	_level.show_thing("bagakay/photo", Vector3(2.35, 0.705, 24.2), -100.0)
	_level.cell(Vector3(-4.8, 0.805, 20.5), 30.0, 15, "HerBullets")
	_hum.stream = HUM
	_hum.bus = &"SFX"
	_hum.unit_size = 5.0
	_hum.max_distance = 26.0
	_hum.volume_db = -3.0
	_hum.position = Vector3(-7.0, 1.4, 18.0)
	add_child(_hum)


func _ask_friend() -> String:
	var wants := _level.part("Vaccine") as Vaccine
	if not is_open or wants.is_drawing():
		return ""
	return wants.ask_friend() if wants.ask_friend() else "Talk to Nicole's friend"


func _knock() -> void:
	Sounds.at(self, "knock", KNOCK_AT)
	if not (_level.part("Arm") as CarpenterArm).is_done:
		_level.talk(["A voice behind the door: \"Go away! Go away! I do not open!\"" if not (_level.part("School") as School).has_told
				else "A voice behind the door: \"I open to nobody! Help those on Main Street first!\""])
		return
	if alive().any(func(one: Infected) -> bool: return not one.drinks and one.global_position.distance_to(KNOCK_AT) < 10.0):
		_level.talk(["A voice behind the door: \"Not while they are there!\""])
		return
	is_open = true
	_level.talk(["Harry: \"The teacher sent me.\"", "A voice behind the door: \"She is alive? Come in. Quick.\""])
	await pause(3.6)
	_open()
	_level.door("NextDoor").open()
	friend.stand_up(player)


func _open() -> void:
	var door := _level.door("NextDoor")
	door.opens_by_hand = true
	door.locked_message = ""


func _tell() -> void:
	var wants := _level.part("Vaccine") as Vaccine
	if wants.ask_friend():
		wants.talk_to_friend()
		return
	if has_told:
		_level.talk(["Nicole's friend: \"Her house is the next one. Look into the mirror, as she did.\"" if not has_rung else ("Nicole's friend: \"The health center! The nurse is alone there!\"" if not (_level.part("Health") as HealthCenter).is_read else "Nicole's friend: \"I hear you go by. I am glad every time.\"")])
		return
	has_told = true
	_level.talk(["Nicole's friend: \"It was me who called you. We sat on her sofa and laughed. Then she held her stomach.\"",
		"Nicole's friend: \"She went to the bathroom. I waited an hour. An hour! Then I knocked.\"",
		"Nicole's friend: \"What came out had her hair. It was too tall for the door.\"",
		"Nicole's friend: \"Here is her key. She kept something from that hospital. I want to know what they did to her.\""])
	_level.give(KEY, "The key of Nicole's house. It is the next one, with the open gate.")
	_level.checkpoint("the house next door")


func _look() -> void:
	has_looked = true
	_hum.stop()
	Sounds.on(player, "growth", -2.0)
	if is_me():
		player.jolt(Vector3(0.02, 0.01, 0.02))
	_level.talk(["The glass is black in the middle, as if it had grown there. Under it is only his own face.",
		"Harry: \"It is black, like what I saw in Craben. It was in her all those years.\""])


func _on_band() -> void:
	_hum.stop()
	_level.doorbell.is_silent = true
	await pause(RINGS_AFTER)
	if not is_inside_tree() or has_rung:
		return
	_level.doorbell.ring(HER_DOOR, true)
	await pause(3.0)
	_level.doorbell.ring(HER_DOOR, true)
	has_rung = true
	_level.talk(["Harry: \"That is this door.\""])
	_level.checkpoint("Nicole's house")


## Nothing hunts him in there. But somebody hums in the bathroom, until he opens it.
func _physics_process(delta: float) -> void:
	if has_looked or has_rung or not _level.door("Hers").was_opened or _level.door("HerBath").was_opened:
		if _hum.playing and _level.door("HerBath").was_opened:
			_hum.stop()
		return
	_until_hum -= delta
	if _until_hum <= 0.0 and not _hum.playing:
		_until_hum = 9.0
		_hum.play()


func is_done() -> bool:
	return has_rung


func next_step() -> GoalKeeper.Step:
	if has_rung:
		return null
	if not has_told:
		return GoalKeeper.Step.new("friend", 11, "Find Nicole's friend", "The blue house on the south street. Knock, and say who sent you.", "Go through the alley across from the park, between the houses, to the south street. The blue house is the one on the left.")
	if not _level.door("Hers").was_opened:
		return GoalKeeper.Step.new("house", 12, "Go into Nicole's house", "It is right beside the friend's, with the open gate.")
	if not player.items.has(BAND):
		return GoalKeeper.Step.new("mirror", 12, "Look at the bathroom", "The door on the left at the back. What she kept lies on the basin.")
	return GoalKeeper.Step.new("wait", 12, "Listen", "Something is outside.")


func save_state() -> Dictionary:
	return {"open": is_open, "told": has_told, "looked": has_looked, "rung": has_rung}


func load_state(state: Dictionary) -> void:
	is_open = state.open
	has_told = state.told
	has_looked = state.looked
	has_rung = state.rung


func after_resume() -> void:
	if is_open:
		_open()
		if friend.state == Survivor.State.HIDES:
			friend.stand_up(player)
