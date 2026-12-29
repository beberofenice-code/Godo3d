class_name ParkChase
extends TownPart
## Mission 6: nobody stands at the door. She stands in the street. He needs the key of the church, which hangs at the monument
## in the park, and she is behind him all the way. He can lose her: she is slower than he runs, and he can hide.

const KEY := "key_church"
const KEY_AT := Vector3(0.0, 1.25, -20.05)
const SHE_AT := Vector3(-13.5, 0.0, 33.2)
const ROUND: PackedVector3Array = [Vector3(0, 0, 0), Vector3(-5, 0, -9), Vector3(-6, 0, -26), Vector3(6, 0, -26), Vector3(16, 0, -21), Vector3(5, 0, -9)]
## Out in the open she finds him again after so long, in s.
const FINDS := 16.0

enum Stage { BEFORE, CHASE, DONE }

var stage := Stage.BEFORE

var _until_finds := FINDS


func lay_out() -> void:
	guest("AtThePond", Vector3(-9.0, 0, -29.6), 0.3, [Vector3(-9, 0, -28), Vector3(-4, 0, -24)])
	guest("AtTheSwings", Vector3(11.5, 0, -16.0), 2.0, [Vector3(11, 0, -17), Vector3(6, 0, -21)])
	_level.lock(_level.door("Church"), KEY, "Unlock the church", "Locked. The key hangs at the monument in the park, somebody has written.")
	var key := _level.thing(Pickup.new(), "church_key", KEY_AT, 90.0, Vector3(1.0, 0.8, 0.6), "ChurchKey") as Pickup
	key.item = KEY
	key.prompt = "Take the key of the church"
	key.taken_message = "The key of the church. An old one, on a red string."
	(key.get_node("Mesh") as Node3D).rotation.x = PI / 2.0


func is_fighting() -> bool:
	return stage == Stage.CHASE


func _physics_process(delta: float) -> void:
	var houses := _level.part("Houses") as Houses
	if stage == Stage.BEFORE and houses.has_rung and player.global_position.z > 28.3 and not player.frozen:
		_begin()
	elif stage == Stage.CHASE:
		_until_finds -= delta
		if _until_finds <= 0.0:
			_until_finds = FINDS
			if player.hidden_in == null:
				_level.nicole.hear(player.global_position, 70.0)


func _begin() -> void:
	stage = Stage.CHASE
	player.wounds.count = mini(player.wounds.count, 1)
	var her := _level.nicole
	her.patrol = ROUND
	her.walks = ROUND
	her.turn_up(SHE_AT, atan2(SHE_AT.x - player.global_position.x, SHE_AT.z - player.global_position.z))
	her.rise()
	_level.talk(["Nicole's friend, from the window: \"The church! The key is at the monument in the park! RUN!\""])
	await pause(3.6)
	if stage == Stage.CHASE and is_instance_valid(her):
		her.still = false
		her.turn_up(her.global_position, her.rotation.y)
		her.scream()
		her.hear(player.global_position, 200.0)
		_level.doorbell.is_silent = false


## He is in the church, and the doors are shut.
func finish() -> void:
	stage = Stage.DONE


func next_step() -> GoalKeeper.Step:
	if stage == Stage.DONE or not (_level.part("Houses") as Houses).has_rung:
		return null
	if stage == Stage.BEFORE:
		return GoalKeeper.Step.new("rings", 6, "Go and see who rings", "Nicole's front door.")
	if not player.items.has(KEY) and not _level.door("Church").was_opened:
		return GoalKeeper.Step.new("church_key", 6, "Get the key at the monument", "The park is north of Main Street. She is slower than you when you run. Get out of her sight and hide under a car if you need breath.").at_once()
	return GoalKeeper.Step.new("church", 6, "Run into the church and shut the doors", "West of the park, behind the wall with the opening on Main Street.").at_once()


func save_state() -> Dictionary:
	return {"stage": stage if stage != Stage.CHASE else Stage.BEFORE}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
