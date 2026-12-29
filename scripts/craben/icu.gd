class_name IntensiveCare
extends CrabenPart
## Mission 13 of Craben, "The strong ones": two orderlies who have grown together with their beds. Nothing gets through from
## the front. The paddles stop everybody near them for four seconds, long enough to get behind them. They had the key of
## Surgery. Outside, a bar across the doors of the south stairs is lifted from this side.

const ORDERS := ["begin", "leave_key"]
const DOORS: Array[String] = ["x 4 -30", "x 12 -30", "z 16 -35", "z 0 -37_5"]
const ORDERLY := preload("res://scenes/characters/orderly.tscn")
const KEY := "key_surgery"
const CARTS: Array[Vector3] = [Vector3(5.75, UP, -32.75), Vector3(10.25, UP, -32.75)]
const STRONG: Array[Vector3] = [Vector3(4.2, UP, -36.0), Vector3(12.4, UP, -36.2)]
const FROM := [Vector3(-8, UP, -28), Vector3(15, UP, -28), Vector3(18, UP, -38), Vector3(18, UP, -22)]
const COMES: Array[float] = [12.0, 26.0]
const BAR := Vector3(18, UP + 1.05, -6.12)
const STAIRS := "x 18 -6"
const LOCKED := "INTENSIVE CARE. Locked."
const DRUGS := "DRUG STORE. Locked."
const KEY_SAYS := "The key of Surgery. It hung on his belt."
const LOADS_SAYS := "It whines higher and higher. Stay near it!"
const NOBODY := "Nobody stood near enough."
const NOT_LOADED := "It is still loading."
const BAR_SAYS := "You lift the bar. The south stairs are open, down to the basement."

const WHINES := 1.8
const REACH := 3.0
const HOLDS := 4.5
const LOADS := 14.0

enum Stage { SEARCH, FIGHT, KEY_LIES, DONE }

var stage := Stage.SEARCH
var bar_is_up := false

var _since := 0.0
var _sent := 0
var _loads := [0.0, 0.0]
var _bar: MeshInstance3D
var _beam := OmniLight3D.new()


func lay_out() -> void:
	for title in DOORS:
		_level.lock(_level.door_up(title), Nursery.KEY, "Unlock Intensive care", LOCKED)
	_level.lock(_level.door_up("x -2 -30"), Nursery.KEY, "Unlock the drug store", DRUGS)
	for i in CARTS.size():
		use("shock_cart", CARTS[i], -90.0 if i == 0 else 90.0, Vector3(0.7, 1.1, 0.7), "Paddles%d" % (i + 1), _ask_cart.bind(i), _shock.bind(i))
	_beam.light_color = Color(0.7, 0.88, 1.0)
	_beam.omni_range = 7.0
	_beam.visible = false
	add_child(_beam)
	_level.bullets(Vector3(7.2, UP + 1.12, -32.6), 10.0, 6, "IcuBullets1")
	_level.bullets(Vector3(8.1, UP + 1.12, -32.7), 40.0, 6, "IcuBullets2")
	_level.bandage(Vector3(8.9, UP + 1.12, -32.6), 20.0, "IcuBandage1")
	_level.bandage(Vector3(9.4, UP + 1.12, -32.65), 80.0, "IcuBandage2")
	for i in 2:
		var one: Orderly = guest(ORDERLY, "Strong%d" % (i + 1))
		one.turn_up(STRONG[i], 0.0)
		one.walks = PackedVector3Array([STRONG[i], STRONG[1 - i]])
	guest(SLEEPLESS, "Helper1")
	guest(SLEEPLESS, "Helper2")
	var door := _level.door_up(STAIRS)
	var lift := use("door_bar", BAR, 180.0, Vector3(2.2, 0.9, 0.3), "StairsBar", _ask_bar, _lift, true)
	_bar = lift.get_node("Mesh")
	door.opens_by_hand = false


func is_fighting() -> bool:
	return stage == Stage.FIGHT


func lets_hide() -> bool:
	return true


# ---------------------------------------------------------------- the paddles

func _ask_cart(_which: int) -> String:
	return "Use the paddles"


func _shock(which: int) -> void:
	if _loads[which] > 0.0:
		say_to_him(NOT_LOADED)
		return
	var mine := is_me()
	_loads[which] = WHINES + LOADS
	Sounds.at(self, "paddles_load", CARTS[which] + Vector3.UP, 0.0, 40.0)
	say_to_him(LOADS_SAYS)
	await pause(WHINES)
	Sounds.at(self, "paddles_shock", CARTS[which] + Vector3.UP, 3.0, 45.0)
	if player.global_position.distance_to(CARTS[which]) < 9.0:
		player.jolt(Vector3(0.05, 0.0, 0.03))
		Settings.buzz(300)
	_beam.position = CARTS[which] + Vector3.UP
	_beam.visible = true
	_beam.light_energy = 6.0
	var dies := create_tween()
	dies.tween_property(_beam, "light_energy", 0.0, 0.5)
	dies.tween_callback(func() -> void: _beam.visible = false)
	var any := false
	for one: Hunter in get_tree().get_nodes_in_group("hunters"):
		if one is Sleepless and not one.dead and not one.away and one.global_position.distance_to(CARTS[which]) < REACH:
			one.shock(HOLDS)
			any = true
	if not any and mine and stage == Stage.FIGHT:
		player.hud.show_message(NOBODY)


# ---------------------------------------------------------------- them

func _physics_process(delta: float) -> void:
	for i in 2:
		_loads[i] = maxf(0.0, _loads[i] - delta)
	if stage == Stage.SEARCH and (not guests[0].drinks or not guests[1].drinks):
		SharedWorld.agree(self, "begin")
	if stage != Stage.FIGHT:
		return
	_since += delta
	while _sent < COMES.size() and _since > COMES[_sent]:
		send(guests[2 + _sent], FROM)
		_sent += 1
	call_all(delta)


func begin() -> void:
	if stage != Stage.SEARCH:
		return
	stage = Stage.FIGHT
	_since = 0.0
	let_through(DOORS)
	for i in 2:
		_level.tell_of(guests[i], 400.0)


func _on_guest_died() -> void:
	if stage == Stage.FIGHT and guests[0].dead and guests[1].dead:
		SharedWorld.agree(self, "leave_key", [_nearer()])


## Which of the two lies nearer to him.
func _nearer() -> int:
	var far: Array[float] = []
	for i in 2:
		far.append(_level.nearest(guests[i].global_position).global_position.distance_to(guests[i].global_position))
	return 0 if far[0] < far[1] else 1


func leave_key(which: int) -> void:
	if stage != Stage.FIGHT:
		return
	stage = Stage.KEY_LIES
	_drop_key(which)
	_level.checkpoint("Intensive care")


func _drop_key(which: int) -> void:
	var last: Orderly = guests[which]
	var key := _level.thing(Pickup.new(), "key", last.beside(), randf_range(0.0, 360.0), Vector3(0.6, 0.35, 0.6), "SurgeryKey") as Pickup
	key.item = KEY
	key.prompt = "Take the key"
	key.taken_message = KEY_SAYS
	key.taken.connect(_on_key)
	Sounds.at(key, "take_key", Vector3.ZERO, 2.0)


func _on_key() -> void:
	stage = Stage.DONE
	_level.checkpoint("Intensive care")


# ---------------------------------------------------------------- the bar

func _ask_bar() -> String:
	return "" if bar_is_up else "Lift the bar"


func _lift() -> void:
	bar_is_up = true
	Sounds.on(player, "bolt")
	_bar.create_tween().tween_property(_bar, "position:y", 0.9, 0.5).set_trans(Tween.TRANS_QUAD)
	await pause(0.5)
	_free_stairs()
	player.hud.show_message(BAR_SAYS)
	_level.checkpoint("the south stairs")


func _free_stairs() -> void:
	_bar.visible = false
	(_bar.get_parent() as CollisionObject3D).collision_layer = 0
	var door := _level.door_up(STAIRS)
	door.opens_by_hand = true
	door.unlock()


func save_state() -> Dictionary:
	return {"stage": stage, "bar": bar_is_up}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	bar_is_up = state.bar
	if bar_is_up:
		_free_stairs()


func after_resume() -> void:
	if stage == Stage.KEY_LIES:
		_drop_key(0 if Network.in_match() else _nearer())
