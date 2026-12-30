class_name Vaccine
extends TownPart
## Missions 16 to 18: what the nurse needs. Two bottles out of the ice box of the store, which must not thaw on the way. A
## black splinter of the large one in the yard of the school. And blood of Nicole's friend, taken in the dark, because she
## walks by the window. After that it rings at the door of the health center, see scripts/bagakay/nest.gd.

enum Stage { BEFORE, ICE, CARRY, BLACK, FIGHT, SPLINTER, BLOOD, BRING, DONE }

const ORDERS := ["take_bottles", "get_warmer", "begin_fight", "stop_drawing", "she_stops", "fill"]
const BIG := preload("res://scenes/characters/overgrown.tscn")
const BOTTLES := "cold_bottles"
const NEEDLE := "needle"
const SPLINTER := "black_splinter"
const BLOOD := "friends_blood"

const ICE_BOX := Vector3(30.2, 0.55, 5.1)
## Degrees below zero, how many go at once, and how long that takes, in s.
const COLDEST := 10
const STEP := 2
const THAWS_EVERY := 9.0
## Those who come while he carries them, after so many s.
const CARRY_SENDS: Array[float] = [1.0, 3.0, 20.0]

## Where the large one stands, how near he may come, and where he has to be for it.
const BIG_AT := Vector3(48.4, 0.0, -21.6)
const WAKES := 12.5
const YARD := Rect2(28, -28.4, 31, 22.0)
const HELPERS := 2
## From the nurse, before it.
const CELL := 30
const HELP_AT: Array[float] = [0.66, 0.33]
const YARD_FROM: Array[Vector3] = [Vector3(30, 0, -26.9), Vector3(56, 0, -26.9), Vector3(31, 0, -8.5), Vector3(56.5, 0, -9)]

## So long the blood takes, in s, and that in the dark only.
const TUBES := 4
const TUBE := 3.6
const HAND := 2.0
## She walks along the street, and stays before the window.
const SHE_FROM := Vector3(1.5, 0.0, 29.0)
const SHE_STOPS := Vector3(9.1, 0.0, 28.95)
const SHE_GOES := Vector3(-14.0, 0.0, 31.5)
const SHE_WALKS := 1.35
const WINDOW := Vector3(9.8, 1.5, 28.0)
const HUM := preload("res://assets/characters/bagakay/sounds/nicole_hum.wav")


var stage := Stage.BEFORE
var tin_is_out := false
var degrees := COLDEST
var big: Overgrown
## Of the blood, 0 to TUBES.
var taken := 0.0

var _thaws := 0.0
var _carried := 0.0
var _sent := 0
var _helped := 0
var _splinter: Pickup
var _is_drawing := false
var _is_seen := 0.0
var _said_light := false
var _her := Node3D.new()
var _her_moves: AnimationPlayer
var _hum := AudioStreamPlayer3D.new()
var _she_leaves := false

@onready var _screen: IceScreen = $"../IceScreen"


func lay_out() -> void:
	for i in 3:
		guest("Vaccine%d" % (i + 1), Vector3(-34 + i, 0, 39.5), 0.0, [Vector3(24, 0, 12)], false)
	big = BIG.instantiate()
	big.name = "Big"
	big.player = player
	big.walks = PackedVector3Array([BIG_AT])
	big.position = BIG_AT
	big.rotation.y = 2.4
	add_child(big)
	big.go_away()
	big.died.connect(_on_big_died)
	big.dazed.connect(_on_dazed)
	guests.append(big)
	spot(ICE_BOX, Vector3(1.7, 1.4, 1.1), "IceBox", _ask_box, _open_box).alone = true
	var letters := Label3D.new()
	letters.text = "ICE"
	letters.font = preload("res://assets/menu/fonts/barlow_condensed_700.woff2")
	letters.font_size = 110
	letters.outline_size = 0
	letters.pixel_size = 0.0034
	letters.modulate = Color("7c241c")
	letters.shaded = true
	letters.layers = LooseThings.LAYER
	letters.visibility_range_end = 26.0
	letters.position = ICE_BOX + Vector3(0, 0.05, -0.405)
	letters.rotation.y = PI
	add_child(letters)
	_screen.solved.connect(func() -> void: SharedWorld.order(self, "take_bottles"))
	_splinter = _level.thing(Pickup.new(), "black_splinter", BIG_AT, 30.0, Vector3(0.8, 0.45, 0.8), "Splinter") as Pickup
	_splinter.item = SPLINTER
	_splinter.prompt = "Take the black splinter"
	_splinter.taken_message = "A black splinter. It is cold, and it pulls at the hand."
	_splinter.taken.connect(_on_splinter)
	_show_splinter(false)
	_make_her()


func _show_splinter(on: bool) -> void:
	_splinter.visible = on
	_splinter.collision_layer = LooseThings.REACH_LAYER if on else 0


## Only what he sees of her through the window.
func _make_her() -> void:
	var body: Node3D = load("res://assets/characters/bagakay/nicole.glb").instantiate()
	body.scale = Vector3.ONE * 1.4
	body.rotation.y = PI
	_her.add_child(body)
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 4
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.set_surface_override_material(0, Survivor.SKIN)
		if mesh.mesh.get_surface_count() > 1:
			mesh.set_surface_override_material(1, preload("res://assets/characters/bagakay/tar.tres"))
	_her_moves = body.find_children("*", "AnimationPlayer", true, false)[0]
	for take: String in ["Walk", "Idle"]:
		_her_moves.get_animation(take).loop_mode = Animation.LOOP_LINEAR
	_her.visible = false
	add_child(_her)
	_hum.stream = HUM
	_hum.bus = &"SFX"
	_hum.unit_size = 5.0
	_hum.max_distance = 30.0
	_hum.volume_db = -2.0
	_hum.position.y = 2.0
	_her.add_child(_hum)


func _nest() -> Nest:
	return _level.part("Nest")


func _friend() -> Survivor:
	return _level.someone("Friend")


func is_fighting() -> bool:
	return stage == Stage.FIGHT or _is_drawing


## The nurse has told him what she needs.
func begin() -> void:
	stage = Stage.ICE
	_level.checkpoint("the health center")


func _physics_process(delta: float) -> void:
	if _her.visible:
		_walk_her(delta)
	if is_held_up():
		return
	match stage:
		Stage.CARRY:
			_carry(delta)
		Stage.BLACK:
			if _level.any_in(func(at: Vector3) -> bool: return YARD.has_point(Vector2(at.x, at.z)) and at.distance_to(BIG_AT) < WAKES):
				SharedWorld.agree(self, "begin_fight", [Bagakay.id_of(_level.nearest(BIG_AT))])
		Stage.FIGHT:
			_fight(delta)
		Stage.BLOOD:
			if _is_drawing:
				_draw(delta)


# ---------------------------------------------------------------- 16, the bottles
func _ask_box() -> String:
	return "" if stage != Stage.ICE else "Take two more bottles" if tin_is_out else "Open the ice box"


func _open_box() -> void:
	if tin_is_out:
		SharedWorld.order(self, "take_bottles")
		return
	if _level.get_tree().get_nodes_in_group("hunters").any(func(one: Hunter) -> bool: return not one.away and not (one is Infected and (one.dead or one.drinks)) and one.global_position.distance_to(player.global_position) < 7.0):
		_level.talk(["Not while they are here."])
		return
	Sounds.at(self, "freezer_shut", ICE_BOX, -4.0)
	_screen.open(player, ICE_BOX)


func take_bottles() -> void:
	if stage != Stage.ICE:
		return
	_screen.step_back()
	tin_is_out = true
	stage = Stage.CARRY
	degrees = COLDEST
	_thaws = THAWS_EVERY
	_carried = 0.0
	_sent = 0
	_level.give(BOTTLES)
	Sounds.at(self, "freezer_shut", ICE_BOX, 0.0)
	_level.talk(["Harry: \"Ice cold. My hands warm them. I have to be quick.\""])


func _carry(delta: float) -> void:
	call_all(delta)
	if not SharedWorld.leads():
		return
	_carried += delta
	if _sent < CARRY_SENDS.size() and _carried > CARRY_SENDS[_sent]:
		_send_one(Bagakay.CORNERS)
		_sent += 1
	_thaws -= delta
	if _thaws > 0.0:
		return
	_thaws = THAWS_EVERY * Difficulty.of("breath")
	SharedWorld.order(self, "get_warmer")


func get_warmer() -> void:
	degrees -= STEP
	Sounds.on(player, "lamp_click", -6.0)
	if degrees > 0:
		if degrees == STEP:
			_level.talk(["Harry: \"They begin to drip. Now run.\""])
		return
	stage = Stage.ICE
	player.items.erase(BOTTLES)
	_level.talk(["They have thawed. That is of no use now.", "There are more in the ice box. The tin is open."])


## Somebody who is not here, from one of these places.
func _send_one(from: Array[Vector3]) -> void:
	for one in guests:
		if one == big or one.dead and one.is_physics_processing():
			continue
		if one.dead or one.away:
			send(one, _level.corners(from, 9.0))
			return


# ---------------------------------------------------------------- the nurse, at her table
## True if she had something to say about it.
func at_the_table() -> void:
	match stage:
		Stage.ICE:
			_level.talk(["The nurse: \"Two bottles, frozen. In the ice box before the store, in my tin. Its lid says NURSE.\""])
		Stage.CARRY:
			player.items.erase(BOTTLES)
			_level.give(NEEDLE)
			stage = Stage.BLACK
			_level.talk(["The nurse: \"%s\"" % ("Hard as stone! You must have run all the way." if degrees >= 6 else "Still frozen. Just."),
				"The nurse: \"Now the black. The small ones have too little of it. But there is a large one, in the yard of the school.\"",
				"The nurse: \"When your gun turns it to glass, a splinter of it will stay black. Bring me that.\"",
				"The nurse: \"And take my needle, for Nicole's friend. Four small tubes. I have boiled it.\"",
				"The nurse: \"This lay in my drawer. It fits your gun. You will need all of it.\""])
			_level.gun.add(CELL)
			_level.checkpoint("the health center")
		Stage.BLACK, Stage.FIGHT, Stage.SPLINTER:
			_level.talk(["The nurse: \"The large one, in the yard of the school. I hear it from here, at night.\""])
		Stage.BLOOD:
			_level.talk(["The nurse: \"You have the splinter! Now the blood. The blue house, on this street.\""])
		Stage.BRING:
			_finish()
		Stage.DONE:
			(_level.part("Cure") as Cure).at_the_table()


func _finish() -> void:
	stage = Stage.DONE
	for item: String in [SPLINTER, BLOOD, NEEDLE]:
		player.items.erase(item)
	Sounds.on(player, "take")
	_level.talk(["The nurse: \"Cold. Black. And blood. I have waited so long to see these three on one table.\"",
		"The nurse: \"Look. The blood goes round the splinter, and it does not turn. It knows it already.\"",
		"The nurse: \"Then there is hope for this town. Come here. I pour, and you count.\""])
	(_level.part("Cure") as Cure).begin()


# ---------------------------------------------------------------- 17, the large one
func begin_fight(who: int) -> void:
	stage = Stage.FIGHT
	_helped = 0
	for one in guests:
		if one != big and not one.away and not one.dead:
			one.go_away()
	var way := _level.whom(who).global_position - BIG_AT
	SharedHunters.hand(big, who)
	big.begin_again(BIG_AT, atan2(-way.x, -way.z))
	if big.drinks:
		big._wake_up()
	big._storm = StormEffects.it
	_level.tell_of(big, 120.0)
	Sounds.at(self, "big_roars", BIG_AT + Vector3.UP * 2.0, 6.0, 70.0)
	_level.talk(["Harry: \"That one is as broad as a door.\"", "When it roars and lowers its shoulder, step aside. Let it run into something."])


func _fight(delta: float) -> void:
	call_all(delta)
	if not SharedWorld.leads():
		return
	if _helped < HELP_AT.size() and big.part_left() < HELP_AT[_helped]:
		_helped += 1
		for i in HELPERS:
			if alive().size() <= HELPERS:
				_send_one(YARD_FROM)


func _on_dazed() -> void:
	if stage == Stage.FIGHT:
		player.hud.show_message("It sways! Now everything hurts it twice.")


func _on_big_died() -> void:
	if stage != Stage.FIGHT:
		return
	stage = Stage.SPLINTER
	var at := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, big.global_position)
	_splinter.global_position = Vector3(at.x, 0.04, at.z)
	_show_splinter(true)
	_level.talk(["All of it is glass. Only one splinter stays black."])


func _on_splinter() -> void:
	stage = Stage.BLOOD
	_level.checkpoint("the school yard")


# ---------------------------------------------------------------- 18, the blood
func is_drawing() -> bool:
	return _is_drawing


## What Nicole's friend is asked now, or "" if there is nothing of this.
func ask_friend() -> String:
	if stage != Stage.BLOOD:
		return ""
	return "" if _is_drawing else "Go on with the blood" if taken > 0.0 else "Ask for blood"


func talk_to_friend() -> void:
	_is_drawing = true
	_draws = whose()
	_is_seen = 0.0
	_said_light = false
	_friend().stand_up(player)
	if taken == 0.0:
		_level.talk(["Harry: \"The nurse can make a vaccine. She needs blood of somebody who sat beside her and stayed well.\"",
			"Nicole's friend: \"She held my hand so hard that it bled. Here. I waited to change, every night. I never did.\"",
			"Nicole's friend: \"Take what you need. But put out your light. She walks by this window. Every night.\""])
	else:
		_level.talk(["Nicole's friend: \"Go on. And no light.\""])
	var door := _level.door("NextDoor")
	if door.is_open:
		door.shut(0.6)
	if not _her.visible:
		_her.global_position = SHE_FROM
		_her.visible = true
		_she_leaves = false
		_her_moves.play("Walk")
		_hum.play()


## Who sits beside them.
var _draws: Node3D


func stop_drawing() -> void:
	_is_drawing = false
	_she_leaves = true
	if _draws == player:
		player.hud.show_message("Stay beside them.")


func she_stops() -> void:
	_said_light = true
	Sounds.at(self, "knock", WINDOW, 2.0, 20.0)
	if player.global_position.distance_to(WINDOW) < 8.0:
		player.jolt(Vector3(0.012, 0.006, 0.01))
	_level.talk(["Nicole's friend: \"Your light! Out with it! She has stopped!\""])


## Any lamp in that room.
func _is_bright() -> bool:
	return _level.standing().any(func(one: Node3D) -> bool: return _level.has_lamp_on(one) and one.global_position.distance_to(_friend().global_position) < 7.0)


func even() -> Array:
	return [taken]


func be_even(how: Array) -> void:
	if _is_drawing:
		taken = clampf(how[0], int(taken), int(taken) + 0.99)


func _draw(delta: float) -> void:
	even_out(delta)
	if not is_instance_valid(_draws) or _draws not in _level.standing() or _draws.global_position.distance_to(_friend().global_position) > HAND + 0.6:
		SharedWorld.agree(self, "stop_drawing")
		return
	if _is_bright():
		_is_seen += delta
		if _is_seen > 1.6 and not _said_light and _her.global_position.distance_to(SHE_STOPS) < 3.0:
			SharedWorld.agree(self, "she_stops")
		elif _is_seen > 7.0:
			_is_seen = 0.0
			_said_light = false
		return
	_is_seen = 0.0
	_said_light = false
	var before := int(taken)
	taken = minf(before + (1.0 if SharedWorld.leads() else 0.99), taken + delta / TUBE)
	if int(taken) != before:
		SharedWorld.order(self, "fill", [int(taken)])


func fill(tubes: int) -> void:
	taken = tubes
	Sounds.on(player, "blade_clink", -10.0)
	Settings.buzz(20)
	if int(taken) < TUBES:
		player.hud.show_message("Tube %d of %d. Hold still." % [int(taken), TUBES])
		return
	_is_drawing = false
	_she_leaves = true
	stage = Stage.BRING
	_level.give(BLOOD)
	_level.talk(["Nicole's friend: \"Is she gone? She hummed that at school, when she was afraid.\"",
		"Nicole's friend: \"This vaccine. Does it bring her back?\"", "Harry: \"I do not know.\"",
		"Nicole's friend: \"Then say that it was from me.\""])
	_level.checkpoint("the house next door")


## Along the street, before the window as long as he is at it, and away.
func _walk_her(delta: float) -> void:
	var to := SHE_GOES if _she_leaves else SHE_STOPS
	var way := to - _her.global_position
	if way.length() < 0.1:
		if _she_leaves:
			_her.visible = false
			_hum.stop()
			return
		if _her_moves.current_animation != "Idle":
			_her_moves.play("Idle", 0.5)
		# With his light on she looks in.
		var at := WINDOW if _is_bright() else WINDOW + Vector3(6, 0, 3)
		_turn_her(at - _her.global_position, delta)
	else:
		if _her_moves.current_animation != "Walk":
			_her_moves.play("Walk", 0.4)
		_turn_her(way, delta)
		_her.global_position = _her.global_position.move_toward(to, SHE_WALKS * delta)
	if not _hum.playing:
		_hum.play()


func _turn_her(way: Vector3, delta: float) -> void:
	_her.rotation.y = rotate_toward(_her.rotation.y, atan2(-way.x, -way.z), 2.4 * delta)


# ---------------------------------------------------------------- the goal, and the save
func next_step() -> GoalKeeper.Step:
	match stage:
		Stage.ICE:
			return GoalKeeper.Step.new("ice", 16, "Get two frozen bottles from the store", "They lie in the ice box in front of the store, on Main Street.",
					"The ice box stands outside, to the right of its door. Draw the blocks away until the tin can slide out on the right. The last ones in its way go down and up.")
		Stage.CARRY:
			return GoalKeeper.Step.new("carry", 16, "Bring the bottles to the nurse (%d below zero)" % degrees, "At zero they thaw. Up the East Street to the south street, and into the room behind the front one.").at_once()
		Stage.BLACK:
			return GoalKeeper.Step.new("yard", 17, "Get a black splinter from the large one", "It walks in the yard of the school. Load your Stormglass before you go in.")
		Stage.FIGHT:
			return GoalKeeper.Step.new("big", 17, "Turn the large one to glass", "The big shot hurts it most: SCOPE, and hold FIRE. When it roars, step aside and let it run into a wall. While it sways, everything hurts it twice.").at_once()
		Stage.SPLINTER:
			return GoalKeeper.Step.new("splinter", 17, "Take the black splinter", "It lies where the large one broke.")
		Stage.BLOOD:
			if _is_drawing:
				return GoalKeeper.Step.new("draw", 18, "Take the blood in the dark (%d of %d)" % [int(taken), TUBES], "Flashlight off, and stay beside Nicole's friend.").at_once()
			return GoalKeeper.Step.new("blood", 18, "Ask Nicole's friend for blood", "The blue house on the south street, beside Nicole's.")
		Stage.BRING:
			return GoalKeeper.Step.new("bring", 18, "Bring all of it to the nurse", "To her table in the health center.")
		Stage.DONE:
			pass
	return null


func save_state() -> Dictionary:
	var its := stage
	if its == Stage.CARRY:
		its = Stage.ICE
	elif its == Stage.FIGHT or its == Stage.SPLINTER:
		its = Stage.BLACK
	return {"stage": its, "tin": tin_is_out, "taken": floorf(taken)}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	tin_is_out = state.tin
	taken = state.taken


func after_resume() -> void:
	var nest := _nest()
	if (_level.part("Park") as ParkChase).stage != ParkChase.Stage.BEFORE:
		stage = Stage.DONE
		return
	# A save from before she needed anything.
	if stage == Stage.BEFORE and nest.has_told:
		stage = Stage.ICE
		nest.has_rung = false
	if stage == Stage.ICE:
		player.items.erase(BOTTLES)
	if stage == Stage.BLACK:
		player.items.erase(SPLINTER)
	if stage <= Stage.BLACK and not big.away:
		big.go_away()
