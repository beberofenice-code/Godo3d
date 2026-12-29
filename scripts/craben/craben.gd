class_name Craben
extends Node3D
## Craben Hospital, the second map, on Monday 14 October 1985. Harry walks in through Emergency. Four floors,
## and the 20 missions of docs/story/craben_missions.md: find a light, and kill the first of the sleepless are here, the others
## in scripts/craben, in this order: films.gd, guard_room.gd, duty_room.gd, archive.gd, generator_room.gd, steam_room.gd,
## brian_fight.gd, doc_chase.gd, lounge.gd, nursery.gd, icu.gd, recovery.gd, laboratory.gd, free_ward.gd, director.gd,
## chapel.gd, sealed_room.gd, last_run.gd. hiding.gd is for all of them.
## tools/craben makes the building.
##
## In co-op every phone runs the missions by itself. What a player does goes to all of them as an order, and what happens by
## itself is said by the host: see SharedWorld.order() and agree(). Harry has Erol and Kent with him then. Where a game
## alone would be saved the squad has reached a place: with everybody down all start again from there.
##
## It saves by itself after each step, into a file of its own, as soon as nobody is after him. There are no lanterns here.

const MAP_ID := "craben_hospital"
const FLOOR := "first floor"
const BASEMENT := "basement"
const SECOND := "second floor"
const THIRD := "third floor"
## Below this height he is in the basement, in m, above that one on the second floor, and above the last on the third.
const BELOW := -2.0
const ABOVE := 2.0
const TOP := 6.0
## A floor is drawn while he is so far below or above it, in m: from the stairs he may see two.
const SEES_UP := 3.2
const SEES_DOWN := 3.0
## Missions 8 to 20.
const PARTS: Array[String] = ["SteamRoom", "BrianFight", "DocChase", "Lounge", "Nursery", "IntensiveCare", "Recovery", "Laboratory", "FreeWard", "Director", "Chapel", "SealedRoom", "LastRun", "Hiding"]

const ORDERS := ["reach", "wake_all", "was_read", "send_to", "take_away", "keep_own"]
const OPENING := "res://scenes/clip/craben_opening.tscn"
const NAME := "CRABEN HOSPITAL"
const START := "the doors of Emergency"
const WELCOME := "The doors fall shut behind you. Nobody is at the desk."
const WELCOME_AFTER := 1.6
const WHY := "The voice on the phone: \"He is asking for you. Come to Craben.\""
const WHY_AFTER := 6.5
const MISSION_DONE := "The Emergency key. It opens the doors out of here."
const MAP := preload("res://assets/craben/map_1f.png")
const MAP_UP := preload("res://assets/craben/map_2f.png")
const MAP_TOP := preload("res://assets/craben/map_3f.png")
const MAP_BELOW := preload("res://assets/craben/map_b1.png")
## What the map shows, X and Z in m.
const AREA := Rect2(-34, -42, 68, 44)

const LIGHT := "flashlight"
const KEY := "key_emergency"
## The doors out of Emergency. The key is on the belt of the doctor on duty.
const WAYS_OUT: Array[String] = ["z 20 -8", "z 20 -15", "z 20 -23"]
const LOCKED := "Locked. The doctor on duty has the key."
## The doors to the Emergency hall.
const HALL := "x 22_5 -10"
const TOO_DARK := "It is pitch dark in there. Find a light first."

## Kind, where it lies, which way it is turned, in degrees, and where he can reach for it: a bed is
## solid up to 0.8 m, so this lies over its edges.
const PLACES := [
	["pipe", Vector3(25.0, 0.622, -18.45), 86.0, Vector3(1.86, 0.24, 1.08)],
	["pipe", Vector3(23.2, 0.0, -36.4), 30.0, Vector3(0.9, 0.24, 0.9)],
	["bottle", Vector3(-9.0, 0.925, -6.2), 0.0, Vector3(0.9, 0.4, 0.4)],
	["bottle", Vector3(15.3, 0.925, -7.2), 0.0, Vector3(0.9, 0.4, 0.4)],
	["pipe", Vector3(-1.6, -4.0, -31.3), 100.0, Vector3(0.9, 0.24, 0.9)],
	["bottle", Vector3(-3.85, -3.2, -1.15), 0.0, Vector3(0.6, 0.4, 0.5)],
	["bottle", Vector3(2.35, -3.238, -5.5), 0.0, Vector3(0.5, 0.4, 0.5)],
]
const COFFEE := Color("2b1406")
## On the desk in the waiting room.
const DESK := 0.925
const PAGE := """SUNDAY, SEPTEMBER 8, 1985

16:50  R. Amato        cut hand      17:05
17:20  L. Brandt        cough           17:30
17:50  ALIEBEL         drowning     wait
18:10  J. Okafor        ankle            18:25
19:00  Mrs. Hale        headache     19:10
20:15  T. Lindqvist   splinter        20:20"""
const PAGE_SAYS := "Sunday, September 8. Everybody has a time behind the name. Behind Aliebel it says: wait."
const HARRY_SAYS := "Harry: \"I pulled that boy out of the sea. He was still breathing.\""
const HARRY_AFTER := 5.0
## The pipe scrapes on the bed. So long after it the doctor turns round, in s.
const HEARS_PIPE := 2.4
## Dead he lies so long, in s, until the level starts again from the save.
const DEAD_FOR := 2.6
const BLACK_AFTER := 1.7
## In a match he falls so long, in s, and then waits for help.
const FALLS_FOR := 0.7
## So high are the eyes of a friend, in m.
const EYES := 1.55
const DOWN := "You are down. Somebody has to help you up."

var has_read := false
var is_hair_gone := false
## Off in tests that look at something else.
var is_deadly := true

var _wants_save := ""
## What everybody has of his own at the last place, to have it again after a new start.
static var _own := {}
var _hair: Array[Hair] = []
var _turn := -1

@onready var _player: Player = $Player
@onready var doctor: Sleepless = $Sleepless
@onready var hall: DoubleDoor = door(HALL)
@onready var saving: LevelSave = $Saving


## Before the player and the HUD wake up.
func _enter_tree() -> void:
	SaveGame.keep_apart(MAP_ID)
	GameSession.selected_character = load(SaveGame.character_path(Network.it.me().character_id if Network.in_match() else "harry"))
	if Network.in_match() and Network.it.world_age == 0:
		# What the host still has from another day, or nothing.
		LevelSave.of_squad = Network.it.squad.duplicate(true)
		_own = _own_of(GameSession.character_id())
	Sleepless.is_known = false
	Power.set_on(true, self)
	var boxes: Dictionary[String, AABB] = {}
	var names := {0: _rooms_of($Basement, "B1 ", boxes), 1: _rooms_of($FirstFloor, "", boxes), 2: _rooms_of($SecondFloor, "2F ", boxes), 3: _rooms_of($ThirdFloor, "3F ", boxes)}
	$LooseThings.places = PLACES
	$LooseThings.drops = COFFEE
	GameSession.building = {"name": NAME, "rooms": boxes, "start": START, "area": AREA, "floors": {0: MAP_BELOW, 1: MAP, 2: MAP_UP, 3: MAP_TOP}, "names": names}


## Into boxes, where each room is, from 1 m below its floor on. Returns the names for the map, and where they stand.
func _rooms_of(floor: Node3D, before: String, boxes: Dictionary[String, AABB]) -> Dictionary:
	var names := {}
	var all := floor.get_node("Rooms").get_children()
	# A small room that is cut out of a large one comes first.
	all.sort_custom(func(a: Node, b: Node) -> bool: return a.get_meta("box").get_area() < b.get_meta("box").get_area())
	for room in all:
		var box: Rect2 = room.get_meta("box")
		var title: String = (room.get_meta("title") as String).to_upper()
		boxes["%s%s %s" % [before.strip_edges(), room.get_meta("number"), title]] = AABB(Vector3(box.position.x, floor.position.y - 1.0, box.position.y), Vector3(box.size.x, 4.6 if floor.position.y == 0.0 else 4.0, box.size.y))
		if room.get_meta("named"):
			names[(room.get_meta("label") as String).replace(" ", "\n")] = box.get_center()
	return names


func _exit_tree() -> void:
	Power.set_on(true, self)
	SaveGame.back_to_main()
	GameSession.building = {}
	GameSession.selected_character = null


func _ready() -> void:
	_player.has_light = false
	_player.flashlight.visible = false
	_player.body.set_lamp(false)
	_player.wounds = Wounds.new()
	_player.add_child(_player.wounds)
	hall.opens_by_hand = false
	hall.locked_message = TOO_DARK
	for title in WAYS_OUT:
		lock(door(title), KEY, "Unlock the doors", LOCKED)
	_lay_out()
	$Films.lay_out()
	$GuardRoom.lay_out()
	$DutyRoom.lay_out()
	$Archive.lay_out()
	$GeneratorRoom.lay_out()
	_hang_hair()
	for title in PARTS:
		part(title).lay_out()
	doctor.died.connect(_drop_key)
	$LooseThings.child_exiting_tree.connect(_on_taken)
	_player.wounds.died.connect(_on_died)
	saving.find_all()
	if SaveGame.resuming:
		if Network.in_match():
			_give_own()
		var goes_on := Network.in_match() and Network.it.world_age == 0
		saving.resume()
		_after_resume()
		_begin_together()
		if goes_on:
			var place: String = LevelSave.of_squad.lantern
			var at: Array = LevelSave.of_squad.position
			Rescue.it.lantern = {"name": place, "at": Vector3(at[0], at[1], at[2]), "facing": LevelSave.of_squad.facing, "crouched": LevelSave.of_squad.crouched}
			_player.hud.show_message("The squad goes on from %s." % place)
		return
	_begin_together()
	var told := CrabenOpening.is_due
	if told:
		await _tell()
	await get_tree().create_timer(WELCOME_AFTER, false).timeout
	_player.hud.show_message(WELCOME)
	await get_tree().create_timer(WHY_AFTER - WELCOME_AFTER, false).timeout
	if _player.hud.is_silent() and not told:
		_player.hud.show_message(WHY)


## In a match: from here on the phones tell each other what happens.
func _begin_together() -> void:
	if not Network.in_match():
		return
	if LevelSave.of_squad:
		_player.move_and_collide(_player.global_basis * Team.PLACES[Network.it.me().slot])
	($Hunters as SharedHunters).begin()
	($Shared as SharedWorld).begin()


## How it all began, before he takes his first step.
func _tell() -> void:
	CrabenOpening.is_due = false
	var eyes := get_viewport().get_camera_3d()
	_player.frozen = true
	_player.hud.hide()
	Music.hush()
	var clip: CrabenClip = (load(OPENING) as PackedScene).instantiate()
	add_child(clip)
	await clip.get_ready()
	clip.play()
	await clip.finished
	eyes.make_current()
	clip.queue_free()
	Music.speak_up()
	_player.hud.show()
	_player.frozen = false


func door(title: String) -> DoubleDoor:
	return $FirstFloor/Doors.get_node(title)


## Of the basement.
func door_below(title: String) -> DoubleDoor:
	return $Basement/Doors.get_node(title)


func door_up(title: String) -> DoubleDoor:
	return $SecondFloor/Doors.get_node(title)


func door_top(title: String) -> DoubleDoor:
	return $ThirdFloor/Doors.get_node(title)


func part(title: String) -> Node:
	return get_node(title)


func lock(one: DoubleDoor, key: String, prompt: String, why: String) -> void:
	one.required_item = key
	one.item_prompt = prompt
	one.locked_message = why
	if key:
		one.opens_by_hand = true


# ---------------------------------------------------------------- saved

## From here on. It waits until nobody is after him.
func checkpoint(place: String) -> void:
	_wants_save = place


func _physics_process(_delta: float) -> void:
	# Only the floor he is on is drawn, and two from the stairs between them.
	for floor: Node3D in [$Basement, $FirstFloor, $SecondFloor, $ThirdFloor]:
		var over := _player.global_position.y - floor.position.y
		floor.visible = over > -SEES_UP and over < SEES_DOWN
	if _wants_save and is_quiet():
		write_down(_wants_save)


## Alone into the save, in a match for the squad.
func write_down(place: String) -> void:
	_wants_save = ""
	if not Network.in_match():
		saving.save_at(place, floor_name())
		_player.wounds.deadly = doctor.dead and is_deadly
	elif SharedWorld.leads():
		var by := standing()[0]
		SharedWorld.order(self, "reach", [place, saving.collect(place, floor_name(), by, by.crouched if by is Player else by.is_crouched())])


# ---------------------------------------------------------------- co-op

## The squad has got so far.
func reach(place: String, state: Dictionary) -> void:
	_wants_save = ""
	LevelSave.of_squad = SharedWorld._plain(state)
	var gun: Revolver = $GuardRoom.gun
	_own = {"belt": _player.fight.to_save(), "gun": $GuardRoom.save_gun() if gun else [], "lit": _player.flashlight.visible}
	_player.wounds.deadly = doctor.dead and is_deadly
	if SharedWorld.leads():
		# Whoever is not here today keeps what he had.
		var kept: Dictionary = Network.it.squad.get("own", {})
		Network.it.squad = LevelSave.of_squad.duplicate()
		Network.it.squad.own = kept
	SharedWorld.order(self, "keep_own", [GameSession.character_id(), _own])
	var at: Array = state.position
	Rescue.it.reach_lantern(place, Vector3(at[0], at[1], at[2]), state.facing, state.crouched)


## The host's phone writes down how far the squad is, with what everybody has of his own, to go on another day.
func keep_own(who: String, own: Dictionary) -> void:
	if not SharedWorld.leads() or not Network.in_match() or Network.it.squad.is_empty() or who not in Network.cast():
		return
	Network.it.squad.own[who] = own
	_player.hud.show_saved(SaveGame.write_squad(MAP_ID, Network.it.squad) == OK)


## What this survivor had of his own when the squad was last here. Who was not here then has a gun like the host's, if the
## squad had found them. There is only one axe: if whoever had it stays away today, the host has it.
static func _own_of(who: String) -> Dictionary:
	var squad := Network.it.squad
	if squad.is_empty():
		return {}
	var all: Dictionary = squad.get("own", {})
	var mine: Dictionary = all[who].duplicate(true) if all.get(who) is Dictionary else {}
	mine.get_or_add("belt", [])
	mine.get_or_add("gun", squad.states.get("GuardRoom", {}).get("gun", []))
	mine.get_or_add("lit", true)
	if Network.it.is_host():
		var here := GameSession.players.values().map(func(one: Dictionary) -> String: return one.character_id)
		for other: String in all:
			if other in here:
				continue
			var is_axe := func(one: Dictionary) -> bool: return one.kind == "axe"
			var his: Array = all[other].get("belt", [])
			mine.belt.append_array(his.filter(is_axe))
			all[other].belt = his.filter(func(one: Dictionary) -> bool: return not is_axe.call(one))
	return mine


## Everybody begins again with his own things, not with those of the host.
func _give_own() -> void:
	var states: Dictionary = LevelSave.of_squad.states
	states.LooseThings.belt = _own.belt
	states.GuardRoom.gun = _own.gun
	states["."].lit = _own.lit


## Nobody stands any more: all start again where the squad has been last.
func wake_all() -> void:
	Network.it.start_again()
	($Shared as SharedWorld).stop()
	($Hunters as SharedHunters).stop()
	_player.frozen = true
	await get_tree().create_timer(BLACK_AFTER, false, true).timeout
	_player.hud.show_black(true)
	await get_tree().create_timer(DEAD_FOR - BLACK_AFTER, false, true).timeout
	if LevelSave.of_squad:
		SaveGame.resuming = true
		LevelSave._was_caught = true
	get_tree().reload_current_scene()


## Who is on his feet: the player of this phone and his friends, whoever is nearest to this place first. Never empty.
func standing(at := Vector3.INF) -> Array[Node3D]:
	var all: Array[Node3D] = []
	if not _player.is_down():
		all.append(_player)
	for mate in Team.others():
		if not mate.is_down() and not mate.is_out():
			all.append(mate)
	if all.is_empty():
		all.append(_player)
	if at != Vector3.INF:
		all.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	return all


## Whom something at this place goes for.
func nearest(at: Vector3) -> Node3D:
	return standing(at)[0]


## Everybody who is still in the game is where this says so. Whoever is out comes along by himself.
func all_in(inside: Callable) -> bool:
	if not _player.is_down() or Rescue.it.state != Rescue.State.OUT:
		if not inside.call(_player.global_position):
			return false
	return Team.others().all(func(mate: Teammate) -> bool: return mate.is_out() or inside.call(mate.global_position))


## Somebody is.
func any_in(inside: Callable) -> bool:
	return standing().any(func(one: Node3D) -> bool: return inside.call(one.global_position))


static func id_of(one: Node3D) -> int:
	return (one as Teammate).peer if one is Teammate else Network.it.my_id() if Network.in_match() else 1


## He comes, or it does, on every phone, and is after this one. The host says so, or a player alone.
func bring(one: Hunter, at: Vector3, facing: float, after: Node3D, knows := true) -> void:
	SharedWorld.agree(self, "send_to", [str(get_path_to(one)), at, facing, id_of(after), knows])


func send_to(who: String, at: Vector3, facing: float, after: int, knows: bool) -> void:
	var one: Hunter = get_node(who)
	SharedHunters.hand(one, after)
	one.come(at, facing)
	if knows and not one.puppet:
		one.hear(_player.global_position, 120.0)


## He goes, on every phone.
func take_away(who: String) -> void:
	get_node(who).go_away()


func send_away(one: Hunter) -> void:
	SharedWorld.agree(self, "take_away", [str(get_path_to(one))])


## Somebody who is to be hunted next, by turns.
func next_one() -> Node3D:
	_turn += 1
	var all := standing()
	return all[_turn % all.size()]


## A sound from whoever is nearest to him. Only the phone that has him says so.
func tell_of(one: Hunter, carries: float) -> void:
	if not one.puppet:
		one.hear(nearest(one.global_position).global_position, carries)


## He goes on after whoever is nearest. That may be a friend: then he goes over to that phone.
func chase(one: Hunter) -> void:
	if one.puppet:
		return
	var him := nearest(one.global_position)
	if him is Player:
		one.chase()
	else:
		SharedHunters.it.pass_to(one, id_of(him))


static func is_low(one: Node3D) -> bool:
	return one.crouched if one is Player else (one as Teammate).is_crouched()


static func eye_of(one: Node3D) -> Vector3:
	return one.head.global_position if one is Player else one.global_position + Vector3.UP * (0.8 if is_low(one) else EYES)


## One of them could see somebody who stands there.
func sees(at: Vector3) -> bool:
	return standing().any(func(one: Node3D) -> bool:
		return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye_of(one), at + Vector3.UP, 1)).is_empty())


## And he looks there, roughly.
func is_looked_at(at: Vector3, wide: float) -> bool:
	return standing().any(func(one: Node3D) -> bool:
		var ahead: Vector3 = -(one.head as Node3D).global_basis.z if one is Player else -one.global_basis.z
		return ahead.angle_to(at - one.global_position) < wide \
				and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye_of(one), at + Vector3.UP, 1)).is_empty())


## Somebody has read this aloud.
func was_read(title: String) -> void:
	var note: CaseNote = get_node(title)
	_player.hud.show_message(note.says if note.says else "\"%s\"" % note.text.replace("\n", " "))
	note.read.emit()


# ---------------------------------------------------------------- when nobody is after him


func is_quiet() -> bool:
	return _stands_free() and $Films.stage != CrabenFilms.Stage.SPILLS \
			and $GuardRoom.stage != GuardRoom.Stage.ALARM and $DutyRoom.stage != DutyRoom.Stage.CHASE \
			and $Archive.stage != Archive.Stage.FIGHT and $GeneratorRoom.stage != GeneratorRoom.Stage.HOLD and not is_busy() and get_tree().get_nodes_in_group("hunters").all(
			func(one: Hunter) -> bool: return one.away or one.state == Hunter.State.PATROL)


func _stands_free() -> bool:
	if Network.in_match():
		return not standing()[0] is Player or not _player.is_down() and _player.is_on_floor() and not _player.is_floored()
	return not _player.frozen and _player.is_on_floor()


## A fight of missions 8 to 20 goes on.
func is_busy() -> bool:
	return PARTS.any(func(title: String) -> bool: return part(title).is_fighting())


## A boss is after him, or he has to hold out: no time to hide. In the other fights the many small ones may lose him.
func is_hunt() -> bool:
	return $DutyRoom.stage == DutyRoom.Stage.CHASE or $GeneratorRoom.stage == GeneratorRoom.Stage.HOLD or PARTS.any(func(title: String) -> bool: return not part(title).lets_hide())


func floor_name() -> String:
	var high := _player.global_position.y
	return BASEMENT if high < BELOW else THIRD if high > TOP else SECOND if high > ABOVE else FLOOR


# ---------------------------------------------------------------- her hair

## Over the doors that it holds.
func _hang_hair() -> void:
	for floor: Node3D in [$Basement, $FirstFloor]:
		for one: DoubleDoor in floor.get_node("Doors").get_children():
			if not one.has_meta("hair"):
				continue
			var wide := 2.2 if one.get_node_or_null("LeafLeft") and one.get_node_or_null("LeafRight") else 1.1
			var curtain := Hair.over(wide, 2.2)
			one.add_child(curtain)
			# 1: toward +X or +Z of the building.
			var side := int(one.get_meta("hair")) * (1 if absf(one.rotation.y) < 0.1 else -1)
			curtain.position.z = 0.09 * side
			curtain.rotation.y = 0.0 if side > 0 else PI
			_hair.append(curtain)


## Steam gets into it. It lets go of the stairs and of the kitchen.
func burn_hair(seen: bool) -> void:
	is_hair_gone = true
	for floor: Node3D in [$Basement, $FirstFloor]:
		for one: DoubleDoor in floor.get_node("Doors").get_children():
			if one.has_meta("hair"):
				one.opens_by_hand = true
				one.locked_message = ""
	var last: Node = $StairsC.get_node_or_null("Hair")
	if last:
		if seen:
			(last as CollisionObject3D).collision_layer = 0
			Hair.burn(last.get_node("Mesh"), 2.4)
		else:
			last.queue_free()
	for one in _hair:
		if seen:
			one.shrink(2.2)
			Sounds.at(one, "hair_burns", Vector3.UP, 0.0, 30.0)
		else:
			one.queue_free()
	_hair.clear()


## The power is out: what has a light of its own goes out as well.
func go_dark() -> void:
	$Films.go_dark()


## The generator runs.
func light_again() -> void:
	$Films.light_again()


func save_state() -> Dictionary:
	return {"light": _player.has_light, "lit": _player.flashlight.visible, "read": has_read}


func load_state(state: Dictionary) -> void:
	if state.light:
		give_light()
		_player.switch_light(state.lit)
	has_read = state.read


## Whoever is dead has left his key, if nobody took it yet.
func _after_resume() -> void:
	_wants_save = ""
	_player.wounds.deadly = doctor.dead and is_deadly
	if doctor.dead and not _player.items.has(KEY):
		_drop_key()
	for title in PARTS:
		if part(title).has_method("after_resume"):
			part(title).after_resume()


## Back to the last save, or to the start if there is none.
func _on_died() -> void:
	if Network.in_match():
		await get_tree().create_timer(FALLS_FOR, false, true).timeout
		Rescue.it.fall(DOWN)
		return
	await get_tree().create_timer(BLACK_AFTER, false).timeout
	_player.hud.show_black(true)
	await get_tree().create_timer(DEAD_FOR - BLACK_AFTER, false).timeout
	if not saving.go_back():
		get_tree().reload_current_scene()


## The desk of the waiting room: the flashlight, the book, and a bandage.
func _lay_out() -> void:
	var lamp := thing(Pickup.new(), "flashlight", Vector3(27.78, DESK, -9.22), 62.0, Vector3(0.36, 0.2, 0.3)) as Pickup
	lamp.item = LIGHT
	lamp.prompt = "Take the flashlight"
	lamp.taken_message = "A flashlight. It still works."
	lamp.taken.connect(give_light)
	var roll := thing(Pickup.new(), "bandage", Vector3(28.22, DESK, -9.3), 0.0, Vector3(0.24, 0.22, 0.26)) as Pickup
	roll.item = Wounds.BANDAGE
	roll.prompt = "Take the bandage"
	roll.taken_message = "A bandage. It heals one wound."
	var book := paper(PAGE)
	thing(book, "register", Vector3(26.95, DESK, -9.2), 0.0, Vector3(0.6, 0.12, 0.4))
	book.prompt = "Read the book"
	book.says = PAGE_SAYS
	book.read.connect(_on_read)


## An open book, as the model register.res. The right page is written.
func paper(text: String) -> CaseNote:
	var book := CaseNote.new()
	var page := Label3D.new()
	page.font = preload("res://assets/menu/fonts/barlow_condensed_600.woff2")
	page.font_size = 40
	page.outline_size = 0
	page.pixel_size = 0.00036
	page.modulate = Color("23180f")
	page.shaded = true
	page.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	page.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page.line_spacing = 6.0
	page.layers = 4
	page.visibility_range_end = 5.0
	page.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.142, 0.034, 0.0))
	book.add_child(page)
	# Its text goes on the page as soon as that has its name.
	page.name = "Text"
	book.text = text
	return book


## Something he can use, with a model of tools/craben/build_props.gd and a box for his hand. title: of its own, if there is
## more than one of them, for the save. on_wall: the box is before it, not on top.
func thing(body: StaticBody3D, model: String, at: Vector3, turn: float, reach: Vector3, title := "", on_wall := false) -> StaticBody3D:
	body.name = title if title else model.capitalize().replace(" ", "")
	body.collision_layer = LooseThings.REACH_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = reach
	shape.shape = box
	shape.position = Vector3(0, 0, reach.z / 2.0) if on_wall else Vector3(0, reach.y / 2.0, 0)
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	mesh.mesh = load("res://assets/craben/%s.res" % model)
	mesh.material_override = preload("res://assets/craben/loose.tres")
	mesh.layers = LooseThings.LAYER
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.name = "Mesh"
	mesh.visibility_range_end = LooseThings.SEEN_TO
	body.add_child(mesh)
	body.position = at
	body.rotation.y = deg_to_rad(turn)
	add_child(body)
	if body is CaseNote:
		# One reads, and all know it.
		body.read.connect(func() -> void: SharedWorld.tell(self, "was_read", [str(get_path_to(body))]))
	if SharedWorld.it:
		SharedWorld.it.add(body)
	return body


## So many bullets in a box. He has the revolver when he gets there.
func bullets(at: Vector3, turn: float, count: int, title: String) -> void:
	var box := thing(Pickup.new(), "bullets", at, turn, Vector3(0.5, 0.3, 0.5), title) as Pickup
	box.prompt = "Take the bullets"
	box.taken_message = "%d bullets." % count
	box.taken.connect(_on_bullets.bind(count))


func _on_bullets(count: int) -> void:
	_player.items.erase("")
	if $GuardRoom.gun:
		$GuardRoom.gun.spare += count


## The same for the shotgun. Without it they wait in his pocket, like the bullets.
func shells(at: Vector3, turn: float, count: int, title: String) -> void:
	var box := thing(Pickup.new(), "shells", at, turn, Vector3(0.5, 0.3, 0.5), title) as Pickup
	box.prompt = "Take the shells"
	box.taken_message = "%d shells for the shotgun." % count
	box.taken.connect(func() -> void:
		_player.items.erase("")
		if $GuardRoom.gun:
			$GuardRoom.gun.add_shells(count))


func bandage(at: Vector3, turn: float, title: String) -> void:
	var roll := thing(Pickup.new(), "bandage", at, turn, Vector3(0.4, 0.3, 0.4), title) as Pickup
	roll.item = Wounds.BANDAGE
	roll.prompt = "Take the bandage"
	roll.taken_message = "A bandage."


func give_light() -> void:
	_player.has_light = true
	_player.switch_light(true)
	hall.opens_by_hand = true
	hall.locked_message = ""
	checkpoint("the waiting room")


func _on_read() -> void:
	if has_read:
		return
	has_read = true
	await get_tree().create_timer(HARRY_AFTER, false).timeout
	_player.hud.show_subtitle(HARRY_SAYS)


## He has the pipe, and the doctor has heard it.
func _on_taken(thing: Node) -> void:
	if not is_inside_tree() or not thing is LooseThings.Lying or _player.fight.count("pipe") == 0:
		return
	$LooseThings.child_exiting_tree.disconnect(_on_taken)
	await get_tree().create_timer(HEARS_PIPE, false).timeout
	if not doctor.dead and doctor.drinks:
		doctor.hear(_player.global_position, 60.0)


func _drop_key() -> void:
	var key := thing(Pickup.new(), "key", doctor.beside(), randf_range(0.0, 360.0), Vector3(0.5, 0.3, 0.5)) as Pickup
	key.item = KEY
	key.prompt = "Take the doctor's key"
	key.taken_message = MISSION_DONE
	key.taken.connect(checkpoint.bind("the Emergency hall"))
	Sounds.at(key, "take_key", Vector3.ZERO, 2.0)
