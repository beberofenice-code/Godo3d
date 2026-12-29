class_name Lounge
extends CrabenPart
## Mission 11 of Craben, "Coffee break": five cups in the doctors' lounge. Four are empty. The fifth, with cold tea, belongs to
## the one who did not drink, and the list beside the door says which locker is hers. What is in it burns.

const ORDERS := ["begin", "be_done"]
const DOORS: Array[String] = ["z -20 -32", "x -22_4 -30", "x -13 -30", "z -10 -37_5"]
const TABLE := Vector3(-26.4, UP + 0.765, -35.4)
## Whose, where on the table, seen from its middle, and what is in it.
const CUPS := [["DR. HALE", Vector2(0.45, 0.25)], ["DR. OKAFOR", Vector2(-0.30, 0.45)], ["DR. REYES", Vector2(-0.45, -0.25)], ["DR. LINDQVIST", Vector2(0.10, -0.48)], ["DR. BRANDT", Vector2(0.50, -0.25)]]
const FULL := 2
const LIST := Vector3(-20.12, UP + 1.6, -33.7)
const NAMES := "STAFF LOCKERS\n\n3  Brandt\n4  Hale\n6  Okafor\n7  Reyes\n9  Lindqvist"
const LOCKER := Vector3(-15.38, UP + 0.05, -35.24)
const KEY := "key_nursery"
const EMPTY_SAYS := "%s. Empty. A black ring is burnt into the bottom."
const FULL_SAYS := "DR. REYES. Tea, cold, up to the brim. She did not drink the coffee."
const LIST_SAYS := "The list of the lockers. Every name has a number."
const WHOSE := "Nine lockers, and no names. Whose do you want to open?"
const WHICH := "Dr. Reyes. But which one is hers? There must be a list."
const OPENS := "Locker 7: alcohol, rags, a lighter, and a key. The door shrieks. They have heard it!"
const NOTE_SAYS := "Dr. Reyes writes: \"The new one watched us drink. She smiled.\""
const HOW := "Throw a burning bottle: it burns all of them who stand together. Not too near!"
const SLEEPERS: Array[Vector3] = [Vector3(-28.0, UP, -33.2), Vector3(-25.0, UP, -37.6), Vector3(-28.0, UP, -37.4), Vector3(-24.3, UP, -32.4), Vector3(-22.0, UP, -38.0)]
const LOOK_AT := Vector3(-27.0, UP, -39.6)
const FROM := [Vector3(-18, UP, -22), Vector3(-18, UP, -33), Vector3(-7, UP, -28)]
## So long after one another they wake up, in s.
const WAKES_EVERY := 9.0
const COOK_AFTER := 14.0

enum Stage { SEARCH, FIGHT, DONE }

var stage := Stage.SEARCH
var knows_name := false
var knows_list := false
var opened := false

var _since := 0.0
var _next_wakes := 0.0
var _cook_came := false


func lay_out() -> void:
	for title in DOORS:
		_level.lock(_level.door_up(title), BrianFight.BADGE, "Hold the name tag to the slot", DocChase.SHUT_UP)
	for i in CUPS.size():
		var at := TABLE + Vector3(CUPS[i][1].x, 0, CUPS[i][1].y)
		use("cup_full" if i == FULL else "cup_empty", at, rad_to_deg(CUPS[i][1].angle()) + 90.0, Vector3(0.26, 0.3, 0.26), "Cup%d" % (i + 1), _ask_cup, _look_into.bind(i))
	var list := use("notice", LIST, -90.0, Vector3(0.8, 1.0, 0.3), "LockerList", _ask_list, _read_list, true)
	words(list, NAMES, Vector3(0, 0, 0.0135), Basis.IDENTITY, 0.052)
	var locker := use("notice", LOCKER, 90.0, Vector3(0.5, 1.8, 0.35), "Locker7", _ask_locker, _open_locker, true)
	(locker.get_node("Mesh") as MeshInstance3D).visible = false
	for one in locker.get_children():
		if one is CollisionShape3D:
			one.position.y = 0.95
	words(locker, "7", Vector3(0, 1.45, 0.03), Basis.IDENTITY, 0.16, Color("e8e1cd"))
	_level.bullets(Vector3(-24.6, UP + 0.94, -39.35), 15.0, 6, "LoungeBullets")
	_level.bandage(Vector3(-13.1, UP + 0.52, -37.2), 70.0, "LockerBandage")
	for i in SLEEPERS.size():
		var one: Sleepless = guest(SLEEPLESS, "Drinker%d" % (i + 1))
		var way := LOOK_AT - SLEEPERS[i]
		one.turn_up(SLEEPERS[i], atan2(-way.x, -way.z))
		one.walks = PackedVector3Array([SLEEPERS[i], SLEEPERS[(i + 1) % SLEEPERS.size()]])
	guest(KETTLE, "LoungeCook")


func is_fighting() -> bool:
	return stage == Stage.FIGHT


func lets_hide() -> bool:
	return true


func _ask_cup() -> String:
	return "Look into the cup" if not opened else ""


func _look_into(which: int) -> void:
	if which == FULL:
		knows_name = true
		player.hud.show_message(FULL_SAYS)
	else:
		say_to_him(EMPTY_SAYS % CUPS[which][0])


func _ask_list() -> String:
	return "Read the list"


func _read_list() -> void:
	knows_list = true
	Sounds.on(player, "paper")
	player.hud.show_message(LIST_SAYS)


func _ask_locker() -> String:
	return "" if opened else "Open locker 7" if knows_name and knows_list else "Look at the lockers"


func _open_locker() -> void:
	if not knows_name or not knows_list:
		say_to_him(WHICH if knows_name else WHOSE)
		return
	opened = true
	Sounds.at(self, "gate_squeal", LOCKER + Vector3.UP, 0.0, 45.0)
	player.items.append(KEY)
	Sounds.on(player, "take_key")
	_give_fire()
	player.hud.show_message(OPENS)
	begin()
	await pause(5.0)
	player.hud.show_message(HOW)
	await pause(6.0)
	player.hud.show_subtitle(NOTE_SAYS)


## Four of them, on the bench before the locker.
func _give_fire() -> void:
	for i in 4:
		LooseThings.it._lay("fire%d" % (i + 1), "fire", 1, Vector3(-13.1, UP + 0.51, -34.5 - 0.42 * i), 0.0, Vector3(0.5, 0.5, 0.42))


func begin() -> void:
	if stage == Stage.SEARCH:
		stage = Stage.FIGHT
		_since = 0.0
		_next_wakes = 2.0
		let_through(DOORS)


func _physics_process(delta: float) -> void:
	if stage == Stage.SEARCH and guests.any(func(one: Hunter) -> bool: return one is Sleepless and not one is Kettle and not one.away and not one.drinks):
		SharedWorld.agree(self, "begin")
	if stage != Stage.FIGHT:
		return
	_since += delta
	_next_wakes -= delta
	if _next_wakes <= 0.0:
		_next_wakes = WAKES_EVERY
		for one: Sleepless in guests:
			if one.drinks and not one.away and not one.dead:
				_level.tell_of(one, 400.0)
				break
	if not _cook_came and _since > COOK_AFTER:
		_cook_came = true
		send(guests[-1], FROM)
	call_all(delta)


func _on_guest_died() -> void:
	if stage != Stage.FIGHT or not guests.all(func(one: Hunter) -> bool: return one.dead or one is Kettle and one.away and _since > COOK_AFTER * 4.0):
		return
	SharedWorld.agree(self, "be_done")


func be_done() -> void:
	if stage != Stage.FIGHT:
		return
	stage = Stage.DONE
	_level.checkpoint("the doctors' lounge")


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"stage": stage, "name": knows_name, "list": knows_list, "opened": opened}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	knows_name = state.name
	knows_list = state.list
	opened = state.opened
