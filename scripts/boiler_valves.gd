class_name BoilerValves
extends Puzzle
## Mission 05, the three valves of a boiler and their gauge. Each turn of a valve adds its own amount of pressure, and each
## valve has 0 to 3 turns. 200 PSI holds. Above 220 the whistle blows and all three fall shut.
## The amounts differ in every new game, but one way to reach 200 always exists, and only one. Pulling the chains in a row
## over and over, from either end, never reaches it.

const GOAL := 200
const TOO_MUCH := 220
const MOST_TURNS := 3
const DIAL_FULL := 260.0
## The needle at 0 and at DIAL_FULL.
const DIAL := Vector2(130.0, -130.0)
const NEEDLE_SPEED := 90.0
const NAMES: Array[String] = ["A", "B", "C"]
const IN_A_ROW: Array[Array] = [[0, 1, 2], [2, 1, 0]]

var base := 0
var amounts: Array[int] = [0, 0, 0]
var turns: Array[int] = [0, 0, 0]
## The one that brings 200 PSI.
var answer: Array[int] = [0, 0, 0]
## He has read what the boiler must not do.
var knows_goal := false
## He has turned it and seen what it adds.
var knows: Array[bool] = [false, false, false]
## The burners are lit. Without them there is nothing to hold back.
var burning := false

var _shown := 0.0

@onready var _gauge: Node3D = $Gauge
@onready var _needle: Node3D = $Gauge/Needle
@onready var _chains: Array[Node] = $Chains.get_children()
@onready var _whistle: AudioStreamPlayer3D = $Whistle
@onready var _steam: CPUParticles3D = $Steam


func _ready() -> void:
	for chain: ValveChain in _chains:
		chain.used.connect(interact)
	_show_needle()


func _physics_process(delta: float) -> void:
	super(delta)
	if _steam.emitting and not is_busy():
		_steam.emitting = false
	var target := float(pressure())
	if _shown != target:
		_shown = move_toward(_shown, target, NEEDLE_SPEED * delta)
		_show_needle()


func mission() -> int:
	return 5


func title() -> String:
	return "PRESSURE IN THE DARK"


func work_path() -> String:
	return "res://scenes/ui/valve_work.tscn"


func step_text() -> String:
	return "SOLVED" if solved else "%d PSI" % pressure()


## The node itself sits at the origin of the building.
func place() -> Vector3:
	return _gauge.global_position


func interact(player: Player) -> void:
	if not burning:
		player.hud.show_message("The pipe is cold. Nothing to let through.")
		return
	if solved:
		player.hud.show_message("200 PSI. Leave it alone.")
		return
	read_plate()
	super(player)


## The plate on the board and the one on the gauge say the same.
func read_plate() -> void:
	knows_goal = true
	_pin()


func pressure() -> int:
	if not burning:
		return 0
	var sum := base
	for i in amounts.size():
		sum += amounts[i] * turns[i]
	return sum


func light_up() -> void:
	burning = true


## One more turn. After the last the valve is shut again.
func turn(i: int) -> void:
	if solved or not burning or is_busy():
		return
	var chain: ValveChain = _chains[i]
	turns[i] = (turns[i] + 1) % (MOST_TURNS + 1)
	knows[i] = true
	chain.pull()
	chain.show_turns(turns[i])
	Settings.buzz(20)
	var now := pressure()
	if now > TOO_MUCH:
		_blow(now)
		return
	if now == GOAL:
		solved = true
		Settings.buzz(80)
		_say("200 PSI. It holds. Now the board will take its levers.")
	elif turns[i] == 0:
		_say("Valve %s falls shut." % NAMES[i])
	else:
		_say("Valve %s, %d of %d turns. %d PSI." % [NAMES[i], turns[i], MOST_TURNS, now])
	_pin()
	_changed()


## The angle of the needle, in radians, counterclockwise from straight up.
func needle_angle() -> float:
	return deg_to_rad(lerpf(DIAL.x, DIAL.y, clampf(_shown / DIAL_FULL, 0.0, 1.0)))


func save_state() -> Dictionary:
	return {"night": night, "turns": turns, "holds": solved, "goal": knows_goal, "knows": knows}


## The burners are BoilerRoom's to light again.
func load_state(state: Dictionary) -> void:
	solved = state.get("holds") == true
	knows_goal = state.get("goal") == true or solved
	var known: Variant = state.get("knows")
	if known is Array and known.size() == knows.size():
		for i in knows.size():
			knows[i] = known[i] == true
	var saved: Variant = state.get("turns")
	if saved is Array and saved.size() == turns.size():
		for i in turns.size():
			turns[i] = clampi(int(saved[i]), 0, MOST_TURNS)
	if state.get("night") is float:
		night = int(state.night)
	# In an older save the same night had other amounts.
	if solved:
		turns.assign(answer)
	elif base + amounts[0] * turns[0] + amounts[1] * turns[1] + amounts[2] * turns[2] > TOO_MUCH or turns == answer:
		turns.assign([0, 0, 0])
	for i in turns.size():
		(_chains[i] as ValveChain).show_turns(turns[i], true)
	_pin()


func _blow(at: int) -> void:
	turns.assign([0, 0, 0])
	for chain: ValveChain in _chains:
		chain.show_turns(0)
	_whistle.play()
	_steam.emitting = true
	_pin()
	_set_off("%d PSI. The whistle blows, and all three valves fall shut." % at)


func _pin() -> void:
	if solved:
		_case_file.pin(mission(), "200 PSI, and it holds")
		_case_file.finish(mission())
	elif knows.has(true):
		var parts: Array[String] = []
		for i in NAMES.size():
			parts.append("%s %s" % [NAMES[i], "+%d" % amounts[i] if knows[i] else "?"])
		_case_file.pin(mission(), "starts at %d  %s" % [base, "  ".join(parts)])
	elif knows_goal:
		_case_file.pin(mission(), "200 PSI, never 220")


func _make_answers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/M05" % night)
	while true:
		var sum := 0
		for i in amounts.size():
			amounts[i] = rng.randi_range(2, 12) * 5
		for i in amounts.size():
			answer[i] = rng.randi_range(1, MOST_TURNS)
			sum += amounts[i] * answer[i]
		base = GOAL - sum
		if base >= 20 and base <= 90 and _is_fair() and not _is_in_a_row():
			break
	_pin()


## Only one way to 200, and a real risk of too much.
func _is_fair() -> bool:
	var ways := 0
	var over := 0
	for a in MOST_TURNS + 1:
		for b in MOST_TURNS + 1:
			for c in MOST_TURNS + 1:
				var sum := base + amounts[0] * a + amounts[1] * b + amounts[2] * c
				ways += int(sum == GOAL)
				over += int(sum > TOO_MUCH)
	return ways == 1 and over >= 5


## Somebody who only pulls one chain after the other would get there without a thought.
func _is_in_a_row() -> bool:
	for order: Array in IN_A_ROW:
		var pulled: Array[int] = [0, 0, 0]
		for i in MOST_TURNS * NAMES.size():
			pulled[order[i % NAMES.size()]] += 1
			if pulled == answer:
				return true
	return false


func _show_needle() -> void:
	_needle.rotation.z = needle_angle()
