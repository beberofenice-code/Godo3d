class_name Tower
extends TownPart
## The watchtower in the park, all of steel. It is none of the thirty missions: whoever has the Stormglass and the light may climb it and
## sound its siren, as long as nobody is after him and Nicole has not come for him yet. Then all that is left of the town
## comes, for ten minutes, and each minute there are more. In the end comes the giant, see scripts/bagakay/giant.gd. What is
## left of it goes into the gun: the big shot costs less from then on.
##
## Twice nobody comes for a moment, after three and after six minutes, and once more before the giant. There it saves.

const ORDERS := ["begin", "last_ones", "take_breath", "go_on", "call_giant", "give_up", "open_locker", "open_box", "win"]

enum Stage { IDLE, WAVES, LAST_ONES, BREATH, GIANT }

## As in tools/bagakay/build_town.gd.
const AT := Vector3(10.5, 0, -13)
const HIGH := 4.5
const MINUTES := 10
const BREATHS: Array[int] = [3, 6, 10]
const BREATH_FOR := 11.0
## So many come in each of them, 156 in all.
const COME: Array[int] = [6, 8, 10, 12, 14, 16, 18, 21, 24, 27]
## So many at once, minute by minute. A phone cannot draw more.
const AT_ONCE: Array[int] = [3, 3, 3, 4, 4, 4, 5, 5, 5, 5]
const BODIES := 6
## Those who could not come yet wait, but no more than these.
const WAITING := 4
const FASTER := 0.035
const HUNTS := 2.35
const FROM: Array[Vector3] = [Vector3(0, 0, -1), Vector3(23, 0, -9), Vector3(21.5, 0, -20), Vector3(23.5, 0, -32), Vector3(14.5, 0, -38.5), Vector3(-14.5, 0, -38.5), Vector3(-20, 0, -21.5), Vector3(-9, 0, -2)]
const GIVES := 30
const LOCKER_NEEDS := 20.0
const HEALS_NEEDS := 75.0
## Whoever goes farther away has given up, in m.
const LEAVES := 24.0
const LEFT := 32.0
const HELPED_BY := 2
const HINTS_FOR := 15.0
const READY := Color("5fe3ff")
const WAITS := Color("e2452f")
## Missions with somebody at his side, or with a clock of their own.
const NOT_DURING: Array[String] = ["trail", "knots", "scissors", "strands", "lead", "carry", "bring", "boil", "storm_try"]

var stage := Stage.IDLE
## In s, of the ten minutes.
var clock := 0.0
## From this minute it goes on, after a save.
var kept := 0
var broken := 0
var won := false
var giant: Giant

var _due := 0.0
var _waiting := 0
var _breath := 0.0
var _locker := 0.0
var _heals := 0.0
var _has_seen := false
var _has_warned := false
var _paint_locker := StandardMaterial3D.new()
var _paint_heals := StandardMaterial3D.new()
var _bells := false
var _counted: Array[Infected] = []


func lay_out() -> void:
	for i in BODIES:
		var one := guest("Climbs%d" % (i + 1), Vector3(-20 + i, 0, 42), 0.0, [AT + Vector3(-1.95, 0, 1.95)], false)
		one.climbs = true
		one.died.connect(_on_broken)
	giant = (load("res://scenes/characters/giant.tscn") as PackedScene).instantiate()
	giant.name = "Giant"
	giant.player = player
	giant.level = _level
	giant.position = Giant.POND - Vector3.UP * Giant.DEEP
	add_child(giant)
	giant.go_away()
	giant.has_called.connect(_on_called)
	giant.died.connect(_on_won)
	spot(AT + Vector3(-2.45, HIGH + 1.2, 2.5), Vector3(0.7, 0.9, 0.7), "Siren", _ask_siren, _sound)
	use("refill_box", AT + Vector3(-2.93, HIGH + 1.2, 1.05), 90.0, Vector3(0.8, 1.0, 0.4), "TowerLocker", _ask_locker, _take_cell, true)
	_box(AT + Vector3(-2.915, HIGH + 1.435, 1.05) + Vector3(0.223, 0, 0), Vector3(0.012, 0.035, 0.40), _paint_locker)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.80, 0.82, 0.78)
	white.roughness = 0.6
	_box(AT + Vector3(-2.85, HIGH + 1.25, 0.0), Vector3(0.16, 0.44, 0.44), white)
	_paint_heals.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint_locker.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_box(AT + Vector3(-2.765, HIGH + 1.25, 0.0), Vector3(0.012, 0.26, 0.08), _paint_heals)
	_box(AT + Vector3(-2.765, HIGH + 1.25, 0.0), Vector3(0.012, 0.08, 0.26), _paint_heals)
	spot(AT + Vector3(-2.75, HIGH + 1.25, 0.0), Vector3(0.3, 0.6, 0.6), "FirstAid", _ask_heals, _take_bandage)
	var button := StandardMaterial3D.new()
	button.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	button.albedo_color = Color(1.0, 0.76, 0.25)
	_box(AT + Vector3(-2.5, HIGH + 1.22, 2.55), Vector3(0.16, 0.05, 0.16), button)
	_words("SIREN", AT + Vector3(-2.29, HIGH + 0.98, 2.55), PI / 2.0)
	var lamp := OmniLight3D.new()
	lamp.position = AT + Vector3(0, HIGH + 2.25, 0.4)
	lamp.light_color = Color(1.0, 0.80, 0.52)
	lamp.light_energy = 1.3
	lamp.omni_range = 6.5
	lamp.shadow_enabled = false
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 30.0
	lamp.distance_fade_length = 6.0
	add_child(lamp)
	var glows := StandardMaterial3D.new()
	glows.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glows.albedo_color = Color(1.0, 0.86, 0.60)
	_box(AT + Vector3(0, HIGH + 2.42, 0.4), Vector3(0.16, 0.12, 0.16), glows)
	_paint()


func _box(at: Vector3, size: Vector3, paint: Material) -> void:
	var one := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = paint
	one.mesh = box
	one.position = at
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	one.visibility_range_end = 40.0
	add_child(one)


func _words(text: String, at: Vector3, turn: float) -> void:
	var one := Label3D.new()
	one.font = preload("res://assets/menu/fonts/barlow_condensed_700.woff2")
	one.text = text
	one.font_size = 64
	one.pixel_size = 0.0018
	one.outline_size = 0
	one.modulate = Color("f3efe2")
	one.double_sided = false
	one.visibility_range_end = 14.0
	one.position = at
	one.rotation.y = turn
	add_child(one)


func is_on() -> bool:
	return stage != Stage.IDLE


func is_fighting() -> bool:
	return stage in [Stage.WAVES, Stage.LAST_ONES, Stage.GIANT]


func minute() -> int:
	return mini(int(clock / 60.0), MINUTES - 1)


## So many come in this minute.
static func quota(of_minute: int) -> int:
	return COME[of_minute]


# ---------------------------------------------------------------- the siren

func _ask_siren() -> String:
	return "" if is_on() else "Sound the siren"


## Why he cannot do it now, or "".
func _why_not() -> String:
	if _level.gun == null:
		return "It calls everything in the town. Not without a weapon."
	if not player.has_light or _step() == "storm_try":
		return "Not yet. First the flashlight on the bandstand."
	if (_level.part("Park") as ParkChase).stage != ParkChase.Stage.BEFORE or not _level.nicole.away or _step() in NOT_DURING:
		return "Not now. There is no time for that."
	if not _level.is_quiet():
		return "Not while somebody is after you."
	return ""


func _step() -> String:
	var keeper := get_tree().get_first_node_in_group("goals") as GoalKeeper
	return keeper.step.id if keeper and keeper.step else ""


func _sound() -> void:
	var why := _why_not()
	if why:
		say_to_him(why)
	else:
		SharedWorld.agree(self, "begin", [kept])


func begin(from: int) -> void:
	kept = from
	_level.write_down("the tower")
	Sounds.at(self, "tower_siren", AT + Vector3(-2.7, HIGH + 4.7, 2.7), 6.0, 200.0)
	Settings.buzz(200)
	_bells = _level.doorbell.is_silent
	_level.doorbell.is_silent = true
	_has_warned = false
	_locker = 0.0
	_heals = 0.0
	_paint()
	broken = 0 if kept == 0 else broken
	clock = kept * 60.0
	_waiting = 0
	_due = 0.0
	if kept >= MINUTES:
		SharedWorld.agree(self, "call_giant")
		return
	stage = Stage.WAVES
	_until_call = 0.0
	_level.talk(["Harry: \"Come on, then. All of you.\"", "They come up the stairs. Hold the tower for %d minutes." % (MINUTES - kept)])


# ---------------------------------------------------------------- ten minutes

func _physics_process(delta: float) -> void:
	_wear_down(delta)
	var above := player.global_position - AT
	player.on_steel = above.y > 0.1 and absf(above.x) < 3.1 and absf(above.z) < 3.1
	if stage == Stage.IDLE:
		_look_out()
		return
	if player.is_away() and not player.is_floored() and not Network.in_match():
		return
	even_out(delta)
	var pace := HUNTS * (1.0 + FASTER * minute())
	for one in guests:
		one.hunt_speed = pace
	_watch_him()
	match stage:
		Stage.WAVES:
			clock += delta
			_count_in(delta)
			_send_waiting()
			call_all(delta)
			var done := int(clock / 60.0)
			if done in BREATHS and done > kept:
				SharedWorld.agree(self, "last_ones", [clock])
		Stage.LAST_ONES:
			_send_waiting()
			call_all(delta)
			if _waiting == 0 and alive().is_empty():
				SharedWorld.agree(self, "take_breath")
		Stage.BREATH:
			_breath -= delta
			if _breath <= 0.0:
				SharedWorld.agree(self, "call_giant" if kept >= MINUTES else "go_on")
		Stage.GIANT:
			_send_waiting()
			call_all(delta)


## The ten minutes are the host's, and the rest too.
func even() -> Array:
	return [clock, _breath, broken, _waiting, stage]


func be_even(how: Array) -> void:
	if how[4] != stage:
		return
	clock = how[0]
	_breath = how[1]
	broken = how[2]
	_waiting = how[3]


func last_ones(at: float) -> void:
	clock = at
	stage = Stage.LAST_ONES


func go_on() -> void:
	stage = Stage.WAVES
	_level.talk(["Harry: \"Here they come again. More of them.\""])


func _count_in(delta: float) -> void:
	_due -= delta
	if _due > 0.0:
		return
	_due += 60.0 / quota(minute())
	_waiting = mini(_waiting + 1, WAITING)


func _most() -> int:
	return HELPED_BY if stage == Stage.GIANT else AT_ONCE[minute()]


func _send_waiting() -> void:
	if _waiting == 0 or not SharedWorld.leads() or alive().size() >= _most():
		return
	for one in guests:
		if not (one.away or one.dead and not one.is_physics_processing()):
			continue
		send(one, FROM)
		_counted.erase(one)
		_waiting -= 1
		return


func _on_broken() -> void:
	if not is_on() or not SharedWorld.leads():
		return
	for one in guests:
		if one.dead and one not in _counted:
			_counted.append(one)
			broken += 1


func take_breath() -> void:
	stage = Stage.BREATH
	_breath = BREATH_FOR
	kept = int(clock / 60.0 + 0.01)
	clock = kept * 60.0
	_heals = 0.0
	_locker = 0.0
	_paint()
	if kept >= MINUTES:
		_level.talk(["Harry: \"Is that all of them?\"", "Harry: \"No. The water in the pond is moving.\""])
	else:
		_level.talk(["Harry: \"They stop. Quick, the locker.\""])
	_level.checkpoint("the tower")


func call_giant() -> void:
	stage = Stage.GIANT
	_waiting = 0
	giant.climb_out(AT)
	_level.talk(["Harry: \"What is THAT?\"", "Rings on the floor show where its arms come down. Step out of them."])


func _on_called() -> void:
	if giant._cracked > 0:
		_waiting = HELPED_BY


func _on_won() -> void:
	if stage == Stage.GIANT:
		SharedWorld.agree(self, "win")


func win() -> void:
	for one in alive():
		one.go_away()
	_end()
	kept = 0
	var is_new := not won
	won = true
	_give_core()
	_level.checkpoint("the tower")
	if is_new:
		Sounds.on(player, "storm_wake")
		_level.talk(["Harry: \"Something came flying up here. It is still warm, and it fits into the gun.\"",
				"The core of the giant. The big shot now takes %d shots, not %d, and comes sooner." % [Stormglass.CORE_TAKES, Stormglass.BIG_TAKES]])
	else:
		_level.talk(["Harry: \"And stay down.\""])


func _give_core() -> void:
	if won and _level.gun:
		_level.gun.has_core = true


## Whoever runs away lets them have the tower. With friends it is lost once nobody is there any more.
func _watch_him() -> void:
	if Network.in_match() and SharedWorld.leads() and not _level.any_in(func(at: Vector3) -> bool: return ((at - AT) * Vector3(1, 0, 1)).length() < LEFT):
		SharedWorld.order(self, "give_up")
		return
	if player.is_down():
		return
	var far := (player.global_position - AT) * Vector3(1, 0, 1)
	if far.length() < LEAVES:
		_has_warned = false
	elif far.length() > LEFT and not Network.in_match():
		give_up()
	elif not _has_warned:
		_has_warned = true
		player.hud.show_message("Go back to the tower, or all of it was for nothing.")


func give_up() -> void:
	for one in alive():
		one.go_away()
	giant.go_away()
	_end()
	_level.talk(["You have left the tower. The siren is silent."])


func _end() -> void:
	stage = Stage.IDLE
	_level.doorbell.is_silent = _bells
	_paint()


## He sees it for the first time, with the gun in his hands.
func _look_out() -> void:
	if _has_seen or _level.gun == null or not player.has_light or Engine.get_physics_frames() % 20:
		return
	if player.global_position.distance_to(AT) < 9.0 and player.hud.is_silent() and not _why_not():
		_has_seen = true
		_level.talk(["Harry: \"A watchtower, with a siren. Whoever sounds it calls all of them at once.\""])


# ---------------------------------------------------------------- what is up there for him

func _wear_down(delta: float) -> void:
	if stage in [Stage.IDLE, Stage.BREATH]:
		return
	for one: String in ["_locker", "_heals"]:
		var left: float = get(one)
		if left > 0.0:
			set(one, left - delta)
			if left - delta <= 0.0:
				_paint()


func _ask_locker() -> String:
	return "Take a cell" if _level.gun else ""


func _take_cell() -> void:
	if not is_on():
		say_to_him("Locked. It opens when the siren sounds.")
	elif _locker > 0.0:
		say_to_him("Ready in %d seconds." % ceili(_locker))
	else:
		SharedWorld.agree(self, "open_locker")


## Everybody gets some.
func open_locker() -> void:
	_locker = LOCKER_NEEDS
	_level.gun.add(GIVES)
	Sounds.at(self, "locker", AT + Vector3(-2.9, HIGH + 1.2, 1.05))
	player.hud.show_message("%d shots for the Stormglass." % GIVES)
	_paint()


func _ask_heals() -> String:
	return "Take a bandage" if is_on() else ""


func _take_bandage() -> void:
	if _heals > 0.0:
		say_to_him("Ready in %d seconds." % ceili(_heals))
	elif player.items.has(Wounds.BANDAGE):
		say_to_him("You still have a bandage.")
	else:
		SharedWorld.agree(self, "open_box")


func open_box() -> void:
	_heals = HEALS_NEEDS
	_level.give(Wounds.BANDAGE, "A bandage. It heals one wound.")
	_paint()


func _paint() -> void:
	_paint_locker.albedo_color = READY if is_on() and _locker <= 0.0 else WAITS
	_paint_heals.albedo_color = Color("3fd67a") if is_on() and _heals <= 0.0 else Color("27412f")


# ---------------------------------------------------------------- the goal line, and the save

## The hint is there from the start, but it does not cover the view for ten minutes.
func _hinted(one: GoalKeeper.Step, still_new: bool) -> GoalKeeper.Step:
	if still_new:
		return one.at_once()
	one.hint = ""
	return one


func next_step() -> GoalKeeper.Step:
	match stage:
		Stage.WAVES:
			var left := ceili(MINUTES * 60.0 - clock)
			return _hinted(GoalKeeper.Step.new("tower", GoalLine.TOWER, "Hold the tower: %d:%02d left (%d broken)" % [left / 60, left % 60, broken], "They come up the stairs. The yellow locker gives shots, the white box a bandage."), clock - kept * 60.0 < HINTS_FOR)
		Stage.LAST_ONES:
			return GoalKeeper.Step.new("tower", GoalLine.TOWER, "Break those who are left (%d)" % (alive().size() + _waiting), "Then nobody comes for a moment.").at_once()
		Stage.BREATH:
			return GoalKeeper.Step.new("tower", GoalLine.TOWER, "Get ready: %d" % maxi(0, ceili(_breath)), "Take a cell and a bandage, and load the gun.").at_once()
		Stage.GIANT:
			return _hinted(GoalKeeper.Step.new("tower", GoalLine.TOWER, "Break the giant (%d%%)" % ceili(giant.part_left() * 100.0), "Step out of the rings. When it rears up and opens its ribs, use the big shot."), giant.times_open < 2)
	if kept > 0 and player.global_position.distance_to(AT) < 14.0:
		return GoalKeeper.Step.new("tower", GoalLine.TOWER, "Sound the siren again (%d minutes held)" % kept, "The red box in the corner of the tower.")
	return null


func save_state() -> Dictionary:
	return {"kept": kept, "won": won, "seen": _has_seen, "broken": broken}


func load_state(state: Dictionary) -> void:
	kept = int(state.kept)
	won = state.won
	broken = int(state.broken)
	_has_seen = state.seen


func after_resume() -> void:
	_give_core()
	for one in guests:
		if one.dead:
			one.stand_again()
		one.go_away()
