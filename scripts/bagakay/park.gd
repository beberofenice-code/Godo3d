class_name ParkChase
extends TownPart
## Mission 1: in the park, on the steps of the monument, stands an open case with the Stormglass in it. As soon as he has
## it, it rings, and three of them come. On the bandstand lies a flashlight, still lit: he has none when he comes.
## Mission 22: it rings at the hardware store, and she stands in the street. He needs the key of the church, which lies in that
## case, and she is behind him all the way. He can lose her: she is slower than he runs, and he can hide. When he has it she
## lets go of him, see scripts/bagakay/taken.gd. Mission 25: she is back, and he runs for the church.

const ORDERS := ["all_broken", "begin_chase", "come_back"]
const KEY := "key_church"
const LIGHT := "flashlight"
const LIGHT_AT := Vector3(-11.0, 0.21, -13.0)
const CASE_AT := Vector3(0.0, 0.56, -19.22)
const LAMP_TURN := 112.0
const KEY_AT := CASE_AT + Vector3(-0.28, 0.115, 0.10)
const RINGS_AT := Vector3(-17.0, 1.4, -21.5)
## Those who come for him when he has it.
const COME_FROM: Array[Vector3] = [Vector3(-16.6, 0, -21.5), Vector3(16.6, 0, -21.5), Vector3(-8, 0, -29.6)]
const SHE_AT := Vector3(-49.5, 0.0, 0.5)
## And the second time, on the way to the church.
const BACK_AT: Array[Vector3] = [Vector3(52, 0, 0), Vector3(23, 0, 14), Vector3(5, 0, 0)]
const BACK_AFTER := 6.0
## The street before the hardware store.
const OUTSIDE := 5.4
## Whoever runs away from them may go on after so long, in s.
const TRIES_FOR := 80.0
const ROUND: PackedVector3Array = [Vector3(0, 0, 0), Vector3(-5, 0, -9), Vector3(-6, 0, -26), Vector3(6, 0, -26), Vector3(16, 0, -21), Vector3(5, 0, -9)]
## Out in the open she finds him again after so long, in s.
const FINDS := 16.0

## AWAY: she has the storekeeper. LAST: she is back.
enum Stage { BEFORE, CHASE, DONE, AWAY, LAST }

var stage := Stage.BEFORE
## He has the Stormglass, and all who came for it are broken.
var is_tried := false
var _tries_for := 0.0

var _until_finds := FINDS
var _until_back := BACK_AFTER
var _key: Pickup
var _gun: Pickup
var _lamp: Pickup


func lay_out() -> void:
	guest("AtThePond", Vector3(-9.0, 0, -29.6), 0.3, [Vector3(-9, 0, -28), Vector3(-4, 0, -24)])
	guest("AtTheSwings", Vector3(11.5, 0, -16.0), 2.0, [Vector3(11, 0, -17), Vector3(6, 0, -21)])
	guest("ByTheHedge", Vector3(-15.5, 0, -36.0), 1.0, [Vector3(-14.8, 0, -34), Vector3(-9, 0, -29.6)], false)
	_level.lock(_level.door("Church"), KEY, "Unlock the church", "Locked, and quiet inside.")
	_lay_case()
	_lay_lamp()
	_key = _level.thing(Pickup.new(), "church_key", KEY_AT, 20.0, Vector3(1.0, 0.8, 0.7), "ChurchKey") as Pickup
	var key := _key
	key.item = KEY
	key.prompt = "Take the key of the church"
	key.taken_message = "The key of the church. An old one, on a red string."
	key.taken.connect(_on_key)
	_show_key(false)



## Open, with a light in it that is seen from the street.
func _lay_case() -> void:
	var case := _level.show_thing("storm_case", CASE_AT)
	case.material_override = Stormglass.paint()
	case.visibility_range_end = 60.0
	_gun = _level.thing(Pickup.new(), "stormglass", CASE_AT + Vector3(0.10, 0.145, 0.03), 90.0, Vector3(0.7, 0.8, 1.2), "Stormglass") as Pickup
	var lies: MeshInstance3D = _gun.get_node("Mesh")
	lies.material_override = Stormglass.paint()
	lies.visibility_range_end = 60.0
	lies.rotation.z = 1.25
	var shine := OmniLight3D.new()
	shine.light_color = Color(0.40, 0.85, 1.0)
	shine.light_energy = 1.6
	shine.omni_range = 3.4
	shine.shadow_enabled = false
	shine.position = Vector3(0, 0.55, 0.25)
	_gun.add_child(shine)
	_gun.item = Stormglass.STORM
	_gun.prompt = "Take the Stormglass"
	_gun.taken_message = Bagakay.STORM_SAYS
	_gun.taken.connect(_on_armed)


## Somebody dropped it there, and it still shines: against the roof and the boards, where it is seen from the path.
func _lay_lamp() -> void:
	_lamp = _level.thing(Pickup.new(), "flashlight", LIGHT_AT, LAMP_TURN, Vector3(0.6, 0.35, 0.6), "Flashlight") as Pickup
	(_lamp.get_node("Mesh") as MeshInstance3D).visibility_range_end = 40.0
	var beam := SpotLight3D.new()
	beam.light_color = Color(1.0, 0.86, 0.62)
	beam.light_energy = 9.0
	beam.spot_range = 7.0
	beam.spot_angle = 48.0
	beam.shadow_enabled = false
	beam.position = Vector3(0, 0.16, 0)
	beam.rotation.x = 0.35
	_lamp.add_child(beam)
	_lamp.item = LIGHT
	_lamp.prompt = "Take the flashlight"
	_lamp.taken_message = "A flashlight. It still works."
	_lamp.taken.connect(_on_light)


func _on_light() -> void:
	_level.give_light()
	if is_tried:
		_level.checkpoint("the park")


func _show_key(on: bool) -> void:
	if is_instance_valid(_key):
		_key.visible = on
		_key.collision_layer = LooseThings.REACH_LAYER if on else 0


## Whoever brought it here is gone. And it rings.
func _on_armed() -> void:
	_level.take_gun()
	Sounds.on(player, "storm_wake")
	await pause(3.6)
	_level.doorbell.ring(RINGS_AT, true)
	for i in COME_FROM.size():
		var one := guests[i]
		if one.dead:
			continue
		if one.drinks or one.away or _level.how_near(one.global_position) > 9.0:
			send(one, [COME_FROM[i]])
		else:
			_level.tell_of(one, 60.0)
	_level.talk(["Harry: \"They heard that. Come on, then.\""])


## Mission 1, for scripts/bagakay/streets.gd.
func first_step() -> GoalKeeper.Step:
	if stage != Stage.BEFORE:
		return null
	if _level.gun == null:
		return GoalKeeper.Step.new("storm", 1, "Get the weapon in the park", "Down Main Street, and in under the stone arch. It lies at the monument and shines blue.",
				"An iron pipe lies beside the blue tricycle, ten steps from the gate. It helps until you are there.")
	if not is_tried:
		return GoalKeeper.Step.new("storm_try", 1, "Break those who come for you", "Hold FIRE to shoot, and slide the same thumb to aim. Tap SCOPE to look closer: then FIRE, held, is the big shot, which leaps from one to the next.").at_once()
	if not player.has_light:
		return GoalKeeper.Step.new("light", 1, "Get the flashlight on the bandstand", "The small round roof in the park, near the arch. A light still shines on its floor.")
	return null


func is_fighting() -> bool:
	return stage in [Stage.CHASE, Stage.LAST] or _level.gun != null and not is_tried


func _physics_process(delta: float) -> void:
	if _level.gun and not is_tried:
		call_all(delta)
		_tries_for += delta
		if all_dead() or _tries_for > TRIES_FOR:
			SharedWorld.agree(self, "all_broken")
	if stage == Stage.BEFORE and (_level.part("Nest") as Nest).has_rung and not is_held_up() and _level.any_in(func(at: Vector3) -> bool: return at.z < OUTSIDE):
		SharedWorld.agree(self, "begin_chase", [Bagakay.id_of(_level.nearest(SHE_AT))])
	elif stage == Stage.AWAY and (_level.part("Taken") as Taken).stage == Taken.Stage.DONE and not is_held_up():
		_until_back -= delta
		if _until_back <= 0.0:
			_look_for_place()
	elif stage in [Stage.CHASE, Stage.LAST]:
		_until_finds -= delta
		if _until_finds <= 0.0:
			_until_finds = FINDS
			if player.hidden_in == null:
				_level.tell_of(_level.nicole, 70.0)


func all_broken() -> void:
	is_tried = true
	_level.checkpoint("the park")


func begin_chase(who: int) -> void:
	if stage != Stage.BEFORE:
		return
	stage = Stage.CHASE
	_show_key(true)
	player.wounds.count = mini(player.wounds.count, 1)
	var her := _level.nicole
	her.patrol = ROUND
	her.walks = ROUND
	SharedHunters.hand(her, who)
	var way := SHE_AT - _level.whom(who).global_position
	her.turn_up(SHE_AT, atan2(way.x, way.z))
	her.rise()
	_level.talk(["The carpenter, behind the door: \"Run! To the church! Its key is in the gun case, in the park!\""])
	await _comes_after(Stage.CHASE)


func _comes_after(its: Stage) -> void:
	var her := _level.nicole
	await pause(3.6)
	if stage == its and is_instance_valid(her):
		her.still = false
		her.turn_up(her.global_position, her.rotation.y)
		her.scream()
		_level.tell_of(her, 200.0)
		_level.doorbell.is_silent = false


func _on_key() -> void:
	if stage != Stage.CHASE:
		return
	stage = Stage.AWAY
	_until_back = BACK_AFTER
	(_level.part("Taken") as Taken).begin()


func _look_for_place() -> void:
	if not SharedWorld.leads():
		return
	var at := BACK_AT[0]
	for one in BACK_AT:
		var far := _level.how_near(one)
		if far > 14.0 and far < 30.0:
			at = one
			break
	SharedWorld.order(self, "come_back", [at, Bagakay.id_of(_level.nearest(at))])


func come_back(at: Vector3, who: int) -> void:
	stage = Stage.LAST
	_until_finds = FINDS
	player.wounds.count = mini(player.wounds.count, 1)
	var her := _level.nicole
	her.patrol = ROUND
	her.walks = ROUND
	SharedHunters.hand(her, who)
	var way := at - _level.whom(who).global_position
	her.turn_up(at, atan2(way.x, way.z))
	her.rise()
	_level.talk(["Harry: \"There she is again. To the church!\""])
	await _comes_after(Stage.LAST)


## He is in the church, and the doors are shut.
func finish() -> void:
	stage = Stage.DONE


## Only while she is after him the doors of the church mean anything.
func is_last() -> bool:
	return stage == Stage.LAST


func next_step() -> GoalKeeper.Step:
	if stage == Stage.DONE or not (_level.part("Nest") as Nest).has_rung:
		return null
	if stage == Stage.BEFORE:
		return GoalKeeper.Step.new("street", 22, "Lead it away from the carpenter", "Out of the hardware store, onto Main Street. Be ready to run.")
	if stage == Stage.CHASE:
		return GoalKeeper.Step.new("church_key", 22, "Get the key in the weapon case", "At the monument in the park, north of Main Street. She is slower than you when you run. Get out of her sight and hide under a car if you need breath.").at_once()
	if stage == Stage.LAST:
		return GoalKeeper.Step.new("church", 25, "Run into the church and shut the doors", "On the west street, west of the park. She is slower than you when you run.").at_once()
	return null


func save_state() -> Dictionary:
	return {"stage": Stage.BEFORE if stage == Stage.CHASE else Stage.AWAY if stage == Stage.LAST else stage, "tried": is_tried}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	# Saves from before the Stormglass.
	is_tried = state.get("tried", true)
	if _level.gun and is_instance_valid(_gun):
		_gun.queue_free()


## Saves from before the light lay here.
func after_resume() -> void:
	if player.has_light and is_instance_valid(_lamp):
		_lamp.queue_free()
