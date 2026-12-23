class_name BoilerValves
extends Node3D
## The three valves of a boiler and their gauge. Each turn of a valve adds its own amount of pressure, and each valve
## has 0 to 3 turns. 200 PSI holds. Above 220 the whistle blows and all three fall shut.
## The amounts differ in every new game, but one way to reach 200 always exists, and only one.

signal steady
signal blew

const GOAL := 200
const TOO_MUCH := 220
const MOST_TURNS := 3
const DIAL_FULL := 260.0
## The needle at 0 and at DIAL_FULL.
const DIAL := Vector2(130.0, -130.0)
const NEEDLE_SPEED := 90.0
const COOLS := 2.5
const NAMES: Array[String] = ["A", "B", "C"]

## The night's number, which the amounts are made from. It is saved.
var night := 0:
	set(value):
		night = value
		_make_amounts()
var base := 0
var amounts: Array[int] = [0, 0, 0]
var turns: Array[int] = [0, 0, 0]
## The burners are lit. Without them there is nothing to hold back.
var burning := false
var holds := false

var _shown := 0.0
var _cooling := 0.0

@onready var _needle: Node3D = $Gauge/Needle
@onready var _chains: Array[Node] = $Chains.get_children()
@onready var _whistle: AudioStreamPlayer3D = $Whistle
@onready var _steam: CPUParticles3D = $Steam


func _ready() -> void:
	for i in _chains.size():
		(_chains[i] as ValveChain).pulled.connect(_on_pulled.bind(i))
	_show_needle()


func _physics_process(delta: float) -> void:
	_cooling -= delta
	if _cooling <= 0.0 and _steam.emitting:
		_steam.emitting = false
	var target := float(pressure())
	if _shown != target:
		_shown = move_toward(_shown, target, NEEDLE_SPEED * delta)
		_show_needle()


func pressure() -> int:
	if not burning:
		return 0
	var sum := base
	for i in amounts.size():
		sum += amounts[i] * turns[i]
	return sum


func light_up() -> void:
	burning = true


func save_state() -> Dictionary:
	return {"night": night, "turns": turns, "holds": holds}


## The burners are BoilerRoom's to light again.
func load_state(state: Dictionary) -> void:
	if state.get("night") is float:
		night = int(state.night)
	var saved: Variant = state.get("turns")
	if saved is Array and saved.size() == turns.size():
		for i in turns.size():
			turns[i] = clampi(int(saved[i]), 0, MOST_TURNS)
			(_chains[i] as ValveChain).show_turns(turns[i], true)
	holds = state.get("holds") == true


func _on_pulled(player: Player, i: int) -> void:
	var chain: ValveChain = _chains[i]
	if not burning:
		player.hud.show_message("The pipe is cold. Nothing to let through.")
		return
	if holds:
		player.hud.show_message("200 PSI. Leave it alone.")
		return
	if _cooling > 0.0:
		player.hud.show_message("Not while it blows.")
		return
	turns[i] = (turns[i] + 1) % (MOST_TURNS + 1)
	chain.show_turns(turns[i])
	var now := pressure()
	if now > TOO_MUCH:
		_blow(player, now)
	elif now == GOAL:
		holds = true
		player.hud.show_message("200 PSI. It holds.")
		Settings.buzz(80)
		steady.emit()
	else:
		player.hud.show_message("Valve %s, %d of %d turns. %d PSI." % [NAMES[i], turns[i], MOST_TURNS, now])


func _blow(player: Player, at: int) -> void:
	_cooling = COOLS
	_whistle.play()
	_steam.emitting = true
	Settings.buzz(350)
	player.hud.show_message("%d PSI. The whistle blows, and all three valves fall shut." % at)
	for i in turns.size():
		turns[i] = 0
		(_chains[i] as ValveChain).show_turns(0)
	blew.emit()


func _make_amounts() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/M05" % night)
	while true:
		var sum := 0
		for i in amounts.size():
			amounts[i] = rng.randi_range(2, 12) * 5
		for i in amounts.size():
			sum += amounts[i] * rng.randi_range(1, MOST_TURNS)
		base = GOAL - sum
		if base >= 20 and base <= 90 and _is_fair():
			return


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


func _show_needle() -> void:
	_needle.rotation.z = deg_to_rad(lerpf(DIAL.x, DIAL.y, clampf(_shown / DIAL_FULL, 0.0, 1.0)))
