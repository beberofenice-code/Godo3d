class_name GeneratorRoom
extends Node3D
## Mission 7 of Craben, "Ninety seconds": the fuse from the medical store, the fuel tap in the pump room, then the crank. The
## generator needs a minute and a half, and the whole floor hears it. Eight of them come through three doors, but the two
## small ones have a bolt on this side. Then the lamps come on, on both floors.

const ORDERS := ["put_fuse", "open_tap", "start_up", "light_up"]
const FLOOR := -4.0
const FUSE := "fuse_craben"
const FUSE_AT := Vector3(-9.80, FLOOR + 0.80, -0.82)
const HOLDER := Vector3(0.62, FLOOR + 0.98, -35.274)
const TAP := Vector3(13.2, FLOOR + 0.98, -34.12)
const CRANK := Vector3(1.38, FLOOR + 0.92, -35.274)
const ENGINE := Vector3(1.0, FLOOR + 1.0, -36.2)
## The doors of the store that are bolted from inside, and the two small ones of the generator room.
const BOLTED: Array[String] = ["x -4 -10", "x -13 -10"]
const WIDE := "x 1 -30"
const SMALL: Array[String] = ["z 6 -36_5", "z -4 -36_5"]
const BOLTED_SAYS := "Bolted from inside."

## Paths: the scenes name this script again, by way of the level.
const DRAGGER := "res://scenes/characters/dragger.tscn"
const SLEEPLESS := "res://scenes/characters/sleepless.tscn"

const NO_FUEL := "It coughs once. There is no fuel. The pipe comes from the pump room."
const NO_FUSE := "The holder beside the crank is empty. It needs a fuse."
const FIRST_THE_FILE := "Harry: \"First the boy's file.\""
const FUSE_TAKEN := "A fuse. It is as thick as your thumb."
const FUSE_SITS := "The fuse sits. Now the crank. The whole floor will hear it: shut the two small doors first."
const FLOWS := "It gurgles in the pipe. The generator has fuel."
const STARTS := "It runs! It needs a minute and a half until the lamps have power. Something has heard it."
const BOLT_HOLDS := "You push the bolt. That holds."
const BANG_SAYS := "Something enormous strikes the wall. Once. Then it walks away."
const LIGHTS_SAY := "The lamps come on, on every floor. They cannot stand it."
const HARRY_SAYS := "Harry: \"Light. Now I can see what they did here.\""

const HOLDS_OUT := 90.0
## When, who, and through which door: 0 the wide one, 1 the pump room, 2 the boiler room.
const COMES := [[4.0, "sleepless", 0], [15.0, "dragger", 1], [24.0, "sleepless", 2], [36.0, "sleepless", 0], [47.0, "dragger", 2], [54.0, "sleepless", 1], [64.0, "dragger", 0], [70.0, "sleepless", 0]]
## Where they come from, for each of the doors.
const FROM := [[Vector3(-11, FLOOR, -28), Vector3(12.4, FLOOR, -28)], [Vector3(14.2, FLOOR, -33.0), Vector3(7.4, FLOOR, -31.6)], [Vector3(-12.6, FLOOR, -33.2), Vector3(-5.4, FLOOR, -31.6)]]
const BANG_AT := 42.0
const BANG_FROM := Vector3(6.0, FLOOR + 1.4, -32.0)
const CALLS_EVERY := 2.5
## A bolted door between them: he beats on it for so long, in s, and then goes round.
const BEATS := 5.0
## The lamps have come on: they run, and are gone after so long, in s, or as soon as nobody sees them.
const GONE_AFTER := 9.0
const AWAY_TO: PackedVector3Array = [Vector3(-14, FLOOR, -28), Vector3(14, FLOOR, -28), Vector3(-18, FLOOR, -8), Vector3(18, FLOOR, -20), Vector3(9, FLOOR, -16)]

enum Stage { COLD, HOLD, ON }

@export var player: Player

var stage := Stage.COLD
var fused := false
var tap := Crank.new()
var crank := Crank.new()
var guests: Array[Hunter] = []
## Of the ninety seconds.
var since := 0.0

var _came := 0
var _until_call := 0.0
var _banged := false
var _beats := {}
var _lit_for := 0.0
var _fuse: MeshInstance3D
var _engine := AudioStreamPlayer3D.new()

@onready var _level: Craben = get_parent()
@onready var _archive: Archive = $"../Archive"


class Holder extends StaticBody3D:
	var room: GeneratorRoom

	func get_prompt(who: Player) -> String:
		return "" if room.fused else "Put the fuse in" if who.items.has(FUSE) else "Look at the fuse holder"

	func needed_item(_who: Player) -> String:
		return "" if room.fused else FUSE

	func interact(who: Player) -> void:
		room.use_holder(who)


func lay_out() -> void:
	for title in BOLTED:
		var door := _level.door_below(title)
		door.bolted = true
		door.bolt_side = -1.0
		door.bolted_message = BOLTED_SAYS
	for title in SMALL:
		var door := _level.door_below(title)
		# Into this room, both of them.
		door._way = 1.0 if door.position.x < ENGINE.x else -1.0
		door.open(true)
		door.holds_them = true
		door.shut_prompt = "Shut and bolt the door"
		door.closed.connect(_on_bolted.bind(door))
	var fuse := _level.thing(Pickup.new(), "fuse", FUSE_AT, 25.0, Vector3(0.5, 0.35, 0.5), "GeneratorFuse") as Pickup
	fuse.item = FUSE
	fuse.prompt = "Take the fuse"
	fuse.taken_message = FUSE_TAKEN
	fuse.taken.connect(func() -> void: _level.checkpoint("the medical store"))
	var holder := Holder.new()
	holder.room = self
	_level.thing(holder, "fuse_holder", HOLDER, 0.0, Vector3(0.5, 0.45, 0.2), "FuseHolder", true)
	_fuse = MeshInstance3D.new()
	_fuse.mesh = load("res://assets/craben/fuse.res")
	_fuse.material_override = preload("res://assets/craben/loose.tres")
	_fuse.layers = LooseThings.LAYER
	_fuse.position = Vector3(0, -0.034, 0.062)
	_fuse.visible = false
	holder.add_child(_fuse)
	tap.seconds = 2.4
	tap.prompt = "Hold to open the fuel tap"
	tap.works = "Keep turning"
	tap.fastest = 4.0
	tap.every = Vector2.ZERO
	tap.sound = preload("res://assets/sounds/tap_turns.wav")
	tap.turned.connect(_on_tap)
	_level.thing(tap, "wheel", TAP, 0.0, Vector3(0.5, 0.5, 0.25), "FuelTap", true)
	crank.seconds = 4.0
	crank.prompt = "Hold to crank the generator"
	crank.works = "Keep cranking"
	crank.too_short = "It coughs and dies. Hold on for longer."
	crank.sound = preload("res://assets/sounds/engine_cough.wav")
	crank.refuses = _why_not
	crank.turned.connect(_on_crank)
	_level.thing(crank, "crank", CRANK, 0.0, Vector3(0.5, 0.7, 0.3), "Crank", true)
	_level.bullets(Vector3(-2.6, FLOOR + 0.80, -1.12), 10.0, 6, "StoreBullets")
	_level.bandage(Vector3(-2.95, FLOOR + 0.80, -1.05), 40.0, "StoreBandage")
	_level.bullets(Vector3(0.75, FLOOR + 1.31, -35.38), 5.0, 6, "EngineBullets")
	_level.bandage(Vector3(1.05, FLOOR + 1.31, -35.38), 80.0, "EngineBandage")
	var loop: AudioStreamWAV = preload("res://assets/sounds/engine_loop.wav").duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_engine.stream = loop
	_engine.bus = &"SFX"
	_engine.unit_size = 5.0
	_engine.max_distance = 45.0
	_engine.position = ENGINE
	add_child(_engine)
	for i in COMES.size():
		var one: Hunter = (load(DRAGGER if COMES[i][1] == "dragger" else SLEEPLESS) as PackedScene).instantiate()
		one.name = "Guest%d" % (i + 1)
		one.player = player
		add_child(one)
		one.go_away()
		guests.append(one)


# ---------------------------------------------------------------- fuse, fuel, crank

func use_holder(who: Player) -> void:
	if fused:
		return
	if not who.items.has(FUSE):
		who.hud.show_message(NO_FUSE)
		return
	SharedWorld.order(self, "put_fuse")


func put_fuse() -> void:
	if fused:
		return
	player.items.erase(FUSE)
	fused = true
	_fuse.visible = true
	Sounds.at(self, "breaker", HOLDER)
	player.hud.show_message(FUSE_SITS if tap.done else NO_FUEL.trim_prefix("It coughs once. "))
	_level.checkpoint("the generator")


func _on_tap() -> void:
	SharedWorld.order(self, "open_tap")


func open_tap() -> void:
	tap.done = true
	player.hud.show_message(FLOWS)
	_level.checkpoint("the pump room")


func _why_not() -> String:
	return FIRST_THE_FILE if _archive.stage != Archive.Stage.CLEAR else NO_FUSE if not fused else NO_FUEL if not tap.done else ""


func _on_crank() -> void:
	SharedWorld.order(self, "start_up")


func start_up() -> void:
	if stage != Stage.COLD:
		return
	crank.done = true
	stage = Stage.HOLD
	since = 0.0
	_came = 0
	_banged = false
	Sounds.at(self, "engine_start", ENGINE, 2.0, 45.0)
	_engine.volume_db = -4.0
	_engine.pitch_scale = 0.55
	_engine.play()
	player.hud.show_message(STARTS)


func _on_bolted(door: DoubleDoor) -> void:
	Sounds.at(door, "bolt", DoubleDoor.MIDDLE)
	player.hud.show_message(BOLT_HOLDS)


# ---------------------------------------------------------------- ninety seconds

func left() -> float:
	return maxf(0.0, HOLDS_OUT - since)


func _physics_process(delta: float) -> void:
	if stage == Stage.ON:
		_see_them_off(delta)
	if stage != Stage.HOLD:
		return
	since += delta
	var part := since / HOLDS_OUT
	_engine.pitch_scale = lerpf(0.55, 1.0, part)
	# The lamps try it, more and more often.
	Power.glimmer(maxf(0.0, part - 0.12) * 0.75 * maxf(0.0, sin(since * 5.1) + sin(since * 11.7) - 0.7 + part * 0.6))
	while _came < COMES.size() and since > COMES[_came][0]:
		_send(_came)
		_came += 1
	if not _banged and since > BANG_AT:
		_banged = true
		_bang()
	_until_call -= delta
	if _until_call <= 0.0:
		_until_call = CALLS_EVERY
		for one in alive():
			_level.tell_of(one, 120.0)
	for one in alive():
		_go_round(one, delta)
	if since >= HOLDS_OUT:
		SharedWorld.agree(self, "light_up")


func alive() -> Array[Hunter]:
	return guests.filter(func(one: Hunter) -> bool: return not one.away and not one.dead)


## Not where he sees them come. A bolted door: they take the wide one.
func _send(which: int) -> void:
	var door: int = COMES[which][2]
	if door > 0 and not _level.door_below(SMALL[door - 1]).is_open:
		door = 0
	_place(guests[which], door)


func _place(one: Hunter, door: int) -> void:
	if not SharedWorld.leads():
		return
	var him := _level.next_one()
	var best: Vector3 = FROM[door][0]
	var most := -INF
	for at: Vector3 in FROM[door]:
		var worth := at.distance_to(him.global_position) - (100.0 if _sees(at) else 0.0)
		# Not into somebody who is still there.
		if alive().any(func(other: Hunter) -> bool: return other != one and other.global_position.distance_to(at) < 1.3):
			worth -= 50.0
		if worth > most:
			most = worth
			best = at
	var way := him.global_position - best
	_level.bring(one, best, atan2(-way.x, -way.z), him)


func _sees(at: Vector3) -> bool:
	return _level.sees(at)


## He stands before a bolted door: he beats on it, and after a while he comes by the corridor.
func _go_round(one: Hunter, delta: float) -> void:
	var at_door: DoubleDoor = null
	for title in SMALL:
		var door := _level.door_below(title)
		if not door.is_open and one.global_position.distance_to(door.global_position) < 1.7 and signf(one.global_position.x - door.global_position.x) == signf(door.global_position.x - ENGINE.x):
			at_door = door
	if at_door == null:
		_beats.erase(one)
		return
	var before: float = _beats.get(one, 0.0)
	_beats[one] = before + delta
	if int(before / 1.3) != int(_beats[one] / 1.3) or before == 0.0:
		Sounds.at(at_door, "door_bang", DoubleDoor.MIDDLE, -4.0, 30.0)
	if _beats[one] > BEATS and not _sees(one.global_position):
		_beats.erase(one)
		_place(one, 0)


## Doc. He comes later, see mission 9.
func _bang() -> void:
	Sounds.at(self, "wall_bang", BANG_FROM, 6.0, 60.0)
	player.jolt(Vector3(0.10, 0.03, 0.07))
	Settings.buzz(500)
	player.hud.show_message(BANG_SAYS)


func light_up() -> void:
	if stage != Stage.HOLD:
		return
	stage = Stage.ON
	_lit_for = 0.0
	_engine.pitch_scale = 1.0
	Sounds.on(player, "monitors_on", 2.0)
	Sounds.on(player, "breaker")
	_power_on()
	player.hud.show_message(LIGHTS_SAY)
	for one in alive():
		if not one.puppet:
			one.shy_away(AWAY_TO)
	_level.checkpoint("the generator room")
	await get_tree().create_timer(7.0, false).timeout
	player.hud.show_subtitle(HARRY_SAYS)


func _power_on() -> void:
	Power.set_on(true, _level)
	_level.light_again()


func _see_them_off(delta: float) -> void:
	_lit_for += delta
	for one in alive():
		if _lit_for > GONE_AFTER or _lit_for > 1.0 and not _level.is_looked_at(one.global_position, 1.1):
			_level.send_away(one)


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"stage": stage, "fused": fused, "tap": tap.done, "shut": SMALL.filter(func(title: String) -> bool: return not _level.door_below(title).is_open)}


func load_state(state: Dictionary) -> void:
	fused = state.fused
	_fuse.visible = fused
	tap.done = state.tap
	# They stand open when the level begins.
	for title: String in state.get("shut", []):
		_level.door_below(title).shut(0.0)
	# Nobody saves in the middle of it.
	if int(state.stage) == Stage.ON:
		stage = Stage.ON
		_lit_for = INF
		crank.done = true
		_engine.volume_db = -4.0
		_engine.play()
		_power_on()
