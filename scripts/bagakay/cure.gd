class_name Cure
extends TownPart
## Missions 19 to 21. He mixes the vaccine at the nurse's table, and holds the health center as long as it has to boil: it
## goes on only while he is near and none of them is beside her, and twice the flame goes out. Then he brings the first dose to
## the carpenter, and the black lines go. There are six: who needs the others, scripts/bagakay/sick.gd tells.

enum Stage { BEFORE, MIX, HOLD, GIVE, DONE }

const ORDERS := ["begin_boiling", "go_out", "is_ready"]
const DOSES := "vaccine"
const SHE_STANDS := Vector3(36.0, 0.02, 23.4)
const TABLE := Vector3(37.0, 1.0, 24.0)
const FLAME := Vector3(37.0, 1.02, 24.9)
## So long it boils, in s, and where the flame goes out, 0 to 1.
const BOILS := 65.0
const GOES_OUT: Array[float] = [0.35, 0.70]
## Nobody may be nearer to her, and he may not be farther away, in m.
const BESIDE_HER := 3.6
const LEAVES := 13.0
const AT_ONCE := 3
const IN_ALL := 10
const EVERY := 5.0
const FROM: Array[Vector3] = [Vector3(23, 0, 33), Vector3(44, 0, 33), Vector3(23, 0, 16), Vector3(33, 0, 36), Vector3(22, 0, 27)]
## It takes so long until the lines are gone, in s.
const GOES := 4.0
const DOOR := Vector3(-36.0, 1.3, 5.6)

var stage := Stage.BEFORE
## 0 to 1.
var boiled := 0.0
var is_lit := true
var outs := 0

var _sent := 0
var _until_next := 0.0
var _until_she_calls := 0.0
var _goes := -1.0
var _flame := OmniLight3D.new()
var _bubbles := AudioStreamPlayer3D.new()

@onready var _screen: MixScreen = $"../MixScreen"


func lay_out() -> void:
	for i in AT_ONCE + 1:
		guest("Cure%d" % (i + 1), Vector3(-40 + i, 0, 39.5), 0.0, [Vector3(33, 0, 32)], false)
	_screen.solved.connect(func() -> void: SharedWorld.order(self, "begin_boiling"))
	spot(FLAME, Vector3(0.9, 0.7, 0.9), "Flame", func() -> String: return "Light the flame" if stage == Stage.HOLD and not is_lit else "", _light_it)
	_flame.light_color = Color(0.35, 0.55, 1.0)
	_flame.light_energy = 0.0
	_flame.omni_range = 2.6
	_flame.shadow_enabled = false
	_flame.position = FLAME + Vector3(-0.25, 0.15, 0)
	add_child(_flame)


func _nurse() -> Survivor:
	return _level.someone("Nurse")


func is_fighting() -> bool:
	return stage == Stage.HOLD


func begin() -> void:
	stage = Stage.MIX
	_nurse().stay_at(SHE_STANDS, player)
	_level.checkpoint("the health center")


# ---------------------------------------------------------------- 19, at the table
func at_the_table() -> void:
	match stage:
		Stage.MIX:
			if _level.by == Bagakay.id_of(player):
				_screen.open(player, TABLE)
		Stage.HOLD:
			_level.talk(["The nurse: \"I watch the glass. You watch the door!\""])
		Stage.GIVE:
			_level.talk(["The nurse: \"To the carpenter! I counted: his lines were at the elbow this morning.\""])
		Stage.DONE:
			_level.talk(["The nurse: \"Keep the other five cold, and close to you.\""])


func begin_boiling() -> void:
	if stage != Stage.MIX:
		return
	# Somebody else was at it, too.
	_screen.step_back()
	stage = Stage.HOLD
	boiled = 0.0
	outs = 0
	is_lit = true
	_sent = 0
	_until_next = 4.0
	_level.talk(["The nurse: \"Now it must boil for a minute. It smells. They will come.\"",
		"The nurse: \"Stay with me. And if the flame goes out, light it!\""])


# ---------------------------------------------------------------- 20, it boils
func _physics_process(delta: float) -> void:
	_flame.light_energy = move_toward(_flame.light_energy, (0.9 + 0.2 * sin(Time.get_ticks_msec() * 0.02)) if stage == Stage.HOLD and is_lit else 0.0, delta * 6.0)
	if _goes >= 0.0:
		_heal(delta)
	if is_held_up():
		return
	if stage == Stage.HOLD:
		even_out(delta)
		_hold(delta)


func is_beside_her() -> bool:
	return alive().any(func(one: Infected) -> bool: return one.global_position.distance_to(_nurse().global_position) < BESIDE_HER)


func even() -> Array:
	return [boiled]


func be_even(how: Array) -> void:
	boiled = how[0]


func _hold(delta: float) -> void:
	call_all(delta)
	_until_next -= delta
	if _until_next <= 0.0 and _sent < IN_ALL and alive().size() < AT_ONCE and boiled < 0.95 and SharedWorld.leads():
		_until_next = EVERY
		_send_one()
	var is_near := is_beside_her()
	var is_alone := _level.how_near(_nurse().global_position) > LEAVES
	_nurse().set_afraid(is_near)
	_until_she_calls -= delta
	if _until_she_calls <= 0.0 and (is_near or is_alone or not is_lit):
		_until_she_calls = 9.0
		_level.talk(["The nurse: \"%s\"" % ("Get it away from me!" if is_near else "Do not leave me alone here!" if is_alone else "The flame is out! Light it!")])
	if is_near or is_alone or not is_lit:
		return
	boiled = minf(1.0, boiled + delta / BOILS)
	if not SharedWorld.leads():
		return
	if outs < GOES_OUT.size() and boiled > GOES_OUT[outs]:
		SharedWorld.order(self, "go_out")
	if boiled >= 1.0 and alive().is_empty():
		SharedWorld.order(self, "is_ready")


func go_out() -> void:
	outs += 1
	is_lit = false
	_until_she_calls = 0.0
	Sounds.at(self, "power_down", FLAME, -8.0)


func _send_one() -> void:
	for one in guests:
		if one.dead and one.is_physics_processing():
			continue
		if one.dead or one.away:
			_sent += 1
			send(one, FROM)
			return


func _light_it() -> void:
	is_lit = true
	Sounds.at(self, "match", FLAME, 0.0)
	Settings.buzz(25)


func is_ready() -> void:
	stage = Stage.GIVE
	_nurse().set_afraid(false)
	_level.give(DOSES)
	_level.talk(["The nurse: \"Clear as water. Six doses. There is no more in all of Bagakay.\"",
		"The nurse: \"The first is for the carpenter. If it does not help him, it helps nobody.\""])
	_level.checkpoint("the health center")


# ---------------------------------------------------------------- 21, the carpenter
func is_due() -> bool:
	return stage == Stage.GIVE and _goes < 0.0


func _arm() -> CarpenterArm:
	return _level.part("Arm")


func give() -> void:
	_goes = 0.0
	_arm().show_again()
	Sounds.on(player, "cloth")
	_level.talk(["The carpenter: \"It is over my shoulder. I can feel it knock. Do it.\""])


func _heal(delta: float) -> void:
	var before := _goes
	_goes += delta
	_arm().set_lines(lerpf(CarpenterArm.FULL, -0.1, smoothstep(1.2, GOES, _goes)))
	if before < 1.2 and _goes >= 1.2:
		Sounds.at(self, "veins_slither", _level.someone("Carpenter").global_position + Vector3.UP, 0.0, 20.0)
	if _goes < GOES + 0.6:
		return
	_goes = -1.0
	stage = Stage.DONE
	_level.someone("Carpenter").stand_up(player)
	_level.talk(["The lines go down his arm, and out of his fingers. They do not come back.",
		"The carpenter: \"It does not hurt. Three days, and it does not hurt!\"",
		"Harry: \"Five more. Keep the door shut until you hear the church bell.\""])
	_level.checkpoint("the hardware store")
	_ring_later(13.0)


## It rings here now, and she stands in the street: scripts/bagakay/park.gd.
func _ring_later(seconds: float) -> void:
	await pause(seconds)
	if not is_inside_tree() or _nest().has_rung:
		return
	_level.doorbell.ring(DOOR, true)
	await pause(2.4)
	if not is_inside_tree():
		return
	_nest().has_rung = true
	_level.talk(["The carpenter: \"Do not open. Please.\"", "Harry: \"It knows that I am here. I lead it away from you.\""])
	_level.checkpoint("the hardware store")


func _nest() -> Nest:
	return _level.part("Nest")


func next_step() -> GoalKeeper.Step:
	match stage:
		Stage.MIX:
			return GoalKeeper.Step.new("mix", 19, "Mix the vaccine with the nurse", "Talk to her at her table.",
					"Big into middle, middle into small, small into big, middle into small, big into middle, middle into small. Then 4 parts are in the middle.")
		Stage.HOLD:
			if not is_lit:
				return GoalKeeper.Step.new("flame", 20, "Light the flame again", "On the nurse's table, behind the glasses.").at_once()
			return GoalKeeper.Step.new("boil", 20, "Protect the nurse while it boils (%d%%)" % (int(boiled * 10.0) * 10), "Stay near her, and let none of them come beside her. They come through the front door.").at_once()
		Stage.GIVE:
			return GoalKeeper.Step.new("dose", 21, "Give the first dose to the carpenter", "In the stock room of the hardware store, at the west end of Main Street.")
		Stage.DONE:
			if not _nest().has_rung:
				return GoalKeeper.Step.new("arm_wait", 21, "Look at the carpenter", "The lines are gone.")
	return null


func save_state() -> Dictionary:
	return {"stage": stage if stage != Stage.HOLD else Stage.MIX}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage


func after_resume() -> void:
	var nest := _nest()
	if (_level.part("Park") as ParkChase).stage != ParkChase.Stage.BEFORE:
		stage = Stage.DONE
		# He was in the church before there was a vaccine.
		if (_level.part("Church") as Church).stage < Church.Stage.DOSE and not player.items.has(DOSES):
			player.items.append(DOSES)
	# A save from before it could be mixed.
	elif stage == Stage.BEFORE and (_level.part("Vaccine") as Vaccine).stage == Vaccine.Stage.DONE:
		stage = Stage.MIX
		nest.has_rung = false
	if stage == Stage.MIX:
		_nurse().stay_at(SHE_STANDS, player)
	if stage == Stage.DONE:
		_arm().set_lines(-0.1)
		if not nest.has_rung:
			_ring_later(6.0)
