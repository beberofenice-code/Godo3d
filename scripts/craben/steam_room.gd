class_name SteamRoom
extends CrabenPart
## Mission 8 of Craben, "Steam": three valves in the boiler room, and three pipes. Only one pipe is red all the way, to the
## plate STAIRS A. Its steam makes the hair let go of the stairs and of the kitchen. The other two valves blow steam into the
## room, at him or at whoever comes for him.

const ORDERS := ["begin", "cook_waits", "climb", "be_clear", "let_go"]
const VALVES: Array[Vector3] = [Vector3(-13.6, DOWN + 1.15, -35.20), Vector3(-10.2, DOWN + 1.15, -35.20), Vector3(-6.8, DOWN + 1.15, -35.20)]
const PLATES := [["LAUNDRY", Vector3(-7.4, DOWN + 1.81, -30.426)], ["STAIRS A", Vector3(-13.0, DOWN + 1.81, -30.426)], ["WARD HEATING", Vector3(-5.2, DOWN + 1.81, -30.426)]]
const DRAIN := Vector3(-10.2, DOWN, -32.6)
## The first cook stands in here with his cup.
const COOK := Vector3(-12.2, DOWN, -34.2)
const COOK_LOOKS := -2.4
const FROM := [Vector3(-2.6, DOWN, -36.4), Vector3(-14.6, DOWN, -28.0), Vector3(-1.0, DOWN, -28.0), Vector3(6.0, DOWN, -28.0)]
const SPILLS := 4
const COMES: Array[float] = [5.0, 13.0]
const SPILLS_AFTER: Array[float] = [1.5, 3.0, 9.0, 10.5]

## The jet of a wrong valve, in s, and where it burns, in m before the boiler.
const WARNS := 1.2
const BLOWS := 4.0
const LOADS := 7.0
const JET_WIDE := 0.95
const JET := Vector2(-35.3, -31.4)
const JET_HURTS := 5.0
const JET_EVERY := 0.6

const HISSES := "It hisses. Step aside!"
const LOADING := "The needle has to climb first."
const BANGS := "The pipe bangs, and something in the drain has heard it."
const NOT_NOW := "Not while they are here!"
const QUIET := "It is quiet. Now the valve of the right pipe: follow them to the plates beside the doors."
const LETS_GO := "Far away something screams, and it smells of burnt hair. The kitchen and the stairs are free."
const HARRY_SAYS := "Harry: \"That was hair. All of it. From one head.\""

enum Stage { SEARCH, FIGHT, CLEAR, DONE }

var stage := Stage.SEARCH
var right := Crank.new()

var _since := 0.0
var _cook: Kettle
var _loads := [0.0, 0.0, 0.0]
var _blows := [0.0, 0.0, 0.0]
var _warns := [0.0, 0.0, 0.0]
var _burns := 0.0
var _harry_burns := 0.0
var _jets: Array[Puffs] = []
var _sent := 0
var _climbed := 0


func lay_out() -> void:
	show_thing("steam_pipes", Vector3(0, DOWN, 0))
	for plate: Array in PLATES:
		words(self, plate[0], plate[1], Basis(Vector3.UP, PI), 0.17)
	for i: int in [0, 2]:
		use("wheel", VALVES[i], 0.0, Vector3(0.6, 0.6, 0.3), "Valve%d" % (i + 1), _ask, _on_wrong.bind(i), true)
	right.seconds = 3.0
	right.prompt = "Hold to open the valve"
	right.works = "Keep turning"
	right.fastest = 4.0
	right.every = Vector2.ZERO
	right.sound = preload("res://assets/sounds/tap_turns.wav")
	right.refuses = _why_not
	right.turned.connect(_on_right)
	_level.thing(right, "wheel", VALVES[1], 0.0, Vector3(0.6, 0.6, 0.3), "Valve2", true)
	for at in VALVES:
		var steam := Puffs.make(Color(0.88, 0.90, 0.92, 0.5), 34, 1.0, 0.75).blow(Vector3.BACK, 7.0, 6.5)
		steam.position = at + Vector3(0, -0.1, 0.1)
		add_child(steam)
		_jets.append(steam)
	_level.bullets(Vector3(-14.75, DOWN + 0.82, -31.2), 20.0, 6, "SteamBullets")
	_level.bandage(Vector3(-15.05, DOWN + 0.82, -31.05), 40.0, "SteamBandage")
	_cook = guest(KETTLE, "Cook1")
	guest(KETTLE, "Cook2")
	guest(KETTLE, "Cook3")
	for i in SPILLS:
		guest(SPILL, "Drain%d" % (i + 1))


func is_fighting() -> bool:
	return stage == Stage.FIGHT


func in_room(at: Vector3) -> bool:
	return Rect2(-16, -40, 12, 10).has_point(Vector2(at.x, at.z)) and at.y < -2.0


func _ask() -> String:
	return "Open the valve"


func _why_not() -> String:
	match stage:
		Stage.SEARCH:
			SharedWorld.order(self, "begin")
			return BANGS
		Stage.FIGHT:
			return NOT_NOW
	return ""


func _on_wrong(which: int) -> void:
	if _loads[which] > 0.0:
		say_to_him(LOADING)
		return
	_loads[which] = WARNS + BLOWS + LOADS
	_warns[which] = WARNS
	Sounds.at(self, "tap_turns", VALVES[which])
	player.hud.show_message(HISSES)
	begin()


## They come: one of them stands in here already.
func begin() -> void:
	if stage != Stage.SEARCH:
		return
	stage = Stage.FIGHT
	_since = 0.0
	_sent = 0
	_climbed = 0
	if _cook.away:
		send(_cook, FROM)
	_level.tell_of(_cook, 400.0)


func cook_waits() -> void:
	if _cook.away and not _cook.dead:
		_cook.turn_up(COOK, COOK_LOOKS)


func _physics_process(delta: float) -> void:
	_steam(delta)
	if stage == Stage.SEARCH:
		# He comes in here only once the generator runs.
		if _cook.away and _level.part("GeneratorRoom").stage == GeneratorRoom.Stage.ON and _level.nearest(COOK).global_position.distance_to(COOK) > 9.0:
			SharedWorld.agree(self, "cook_waits")
		if not _cook.away and not _cook.drinks:
			SharedWorld.agree(self, "begin")
		return
	if stage != Stage.FIGHT:
		return
	_since += delta
	while _sent < COMES.size() and (_since > COMES[_sent] or alive().is_empty() and _climbed == SPILLS):
		send(guests[1 + _sent], FROM)
		_sent += 1
	while _climbed < SPILLS and _since > SPILLS_AFTER[_climbed]:
		SharedWorld.agree(self, "climb", [_climbed, Craben.id_of(_level.next_one())])
		_climbed += 1
	call_all(delta)


func climb(which: int, who: int) -> void:
	var spill: Spill = guests[3 + which]
	if not spill.away or spill.dead:
		return
	SharedHunters.hand(spill, who)
	var way := Vector2.from_angle(0.6 + which * 1.7) * 0.9
	spill.climb_out(DRAIN + Vector3(way.x * 0.12, 0.05, way.y * 0.12), DRAIN + Vector3(way.x, 0, way.y))


func _on_guest_died() -> void:
	if stage == Stage.FIGHT and all_dead():
		SharedWorld.agree(self, "be_clear")


func be_clear() -> void:
	if stage != Stage.FIGHT:
		return
	stage = Stage.CLEAR
	player.hud.show_message(QUIET)
	_level.checkpoint("the boiler room")


# ---------------------------------------------------------------- steam

func _steam(delta: float) -> void:
	_burns -= delta
	_harry_burns -= delta
	for i in _jets.size():
		_loads[i] = maxf(0.0, _loads[i] - delta)
		if _warns[i] > 0.0:
			_warns[i] -= delta
			if _warns[i] <= 0.0:
				_blows[i] = BLOWS
				Sounds.at(self, "steam", VALVES[i], 0.0, 40.0)
		_blows[i] = maxf(0.0, _blows[i] - delta)
		_jets[i].emitting = _blows[i] > 0.0
		if _blows[i] > 0.0:
			_scald(VALVES[i].x)
	if _burns <= 0.0:
		_burns = JET_EVERY


func is_in_jet(at: Vector3, x: float) -> bool:
	return absf(at.x - x) < JET_WIDE and at.z > JET.x and at.z < JET.y and at.y < -2.0


func _scald(x: float) -> void:
	if _harry_burns <= 0.0 and is_in_jet(player.global_position, x):
		_harry_burns = 1.6
		player.bite(Vector3(x, player.global_position.y, JET.x - 0.5))
	if _burns > 0.0:
		return
	for one: Hunter in get_tree().get_nodes_in_group("hunters"):
		if not one.puppet and one.can_be_hurt() and is_in_jet(one.global_position, x):
			one.hurt(JET_HURTS, Vector3(x, one.global_position.y, JET.x))


func _on_right() -> void:
	SharedWorld.order(self, "let_go")


func let_go() -> void:
	if stage != Stage.CLEAR:
		return
	right.done = true
	stage = Stage.DONE
	Sounds.at(self, "steam", VALVES[1], -4.0)
	Settings.buzz(400)
	_level.burn_hair(true)
	player.hud.show_message(LETS_GO)
	_level.checkpoint("the boiler room")
	await pause(6.0)
	player.hud.show_subtitle(HARRY_SAYS)


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"stage": stage}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	right.done = stage == Stage.DONE
	if stage == Stage.DONE:
		_level.burn_hair(false)
