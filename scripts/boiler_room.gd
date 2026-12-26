class_name BoilerRoom
extends Node3D
## The boiler and generator room, sheet 16, and the corridor that leads to it from the laundry.
## The generator wakes the card readers in the lobby and lights the burners. The valves bring 200 PSI, and then the
## board holds its levers. With B1 and 2F on the elevator runs, and growth shuts the way back.

const ORDERS := ["start_run"]
const GROWS_IN := 12.0
const WITHERS_IN := 4.0
## East of this, down here, the growth would shut him in with no way out. It waits until he has gone.
const GROWS_FROM := 2.0
const EMBERS := 0.22
const LIT := 1.0

@export var player: Player
@export var laundry: LaundryRoom
@export var lobby_doors: ElevatorDoors
@export var landing_doors: ElevatorDoors
## In the corridor to the laundry, from its east end.
@export var corridor_growth: ShaderMaterial
@export var veins: ShaderMaterial
@export var ember: StandardMaterial3D
@export var water: ShaderMaterial

## The way back is shut.
var grown := false
## The saw has cut it off at the west door of the laundry. It does not come back.
var cut := false
## Both levers are free of it, and it knows.
var stirred := false
## A quarantine shift: the two circuits do not wake the boiler, and 1F holds from the start.
var calm := false

var _growth := 0.0
var _due := false
var _heat := EMBERS
var _time := 0.0
var _loading := false

@onready var grid: PowerGrid = $Grid
@onready var generator: Generator = $Generator
@onready var valves: BoilerValves = $Valves
@onready var charger: SawCharger = $Board/Charger
@onready var crawl: VeinCrawl = $Crawl
@onready var door: BulkheadDoor = $BulkheadDoor
@onready var elevator: Elevator = $Elevator
@onready var levers: Array[Node] = $Board/Levers.get_children()
@onready var _fires: Array[Node] = $Fires.get_children()
@onready var _board_light: OmniLight3D = $Board/Light
@onready var _growth_mesh: MeshInstance3D = $CorridorGrowth
@onready var _barrier: CollisionShape3D = $GrowthBarrier/Collision
@onready var _growth_sound: AudioStreamPlayer3D = $GrowthSound
@onready var _corridor_tube: Node3D = $CorridorTube


func _ready() -> void:
	elevator.player = player
	crawl.player = player
	elevator.lobby_doors = lobby_doors
	elevator.landing_doors = landing_doors
	generator.started.connect(_on_started)
	crawl.escaped.connect(_on_escaped)
	laundry.west_door.cut_free.connect(_wither)
	grid.changed.connect(_show_board)
	for lever: BreakerLever in levers:
		lever.pulled.connect(_on_lever.bind(lever))
		if lever.sawing:
			lever.sawing.done.connect(_on_lever_cut.bind(lever))
	valves.night = randi_range(1, 99999)
	_show_board(true)
	_show_growth()


func _process(delta: float) -> void:
	_time += delta
	_heat = move_toward(_heat, LIT if generator.running else EMBERS, delta / 3.0)
	var flicker := _heat * (1.0 + 0.1 * sin(_time * 5.1) + 0.07 * sin(_time * 11.3 + 1.0))
	ember.emission_energy_multiplier = 1.7 * flicker
	water.set_shader_parameter("ember", flicker)
	for fire: OmniLight3D in _fires:
		fire.light_energy = fire.get_meta("energy") * flicker * (2.5 if crawl.state == VeinCrawl.State.CRAWLING else 1.0)


func _physics_process(delta: float) -> void:
	if _due and not grown and not _is_east():
		_shut_the_way_back()
	if grown and _growth < 1.0:
		_growth = minf(1.0, _growth + delta / GROWS_IN)
		_show_growth()
	elif cut and _growth > 0.0:
		_growth = maxf(0.0, _growth - delta / WITHERS_IN)
		_show_growth()
		if _growth == 0.0:
			_barrier.set_deferred("disabled", true)


func save_state() -> Dictionary:
	var cuts := {}
	for lever: BreakerLever in levers:
		if lever.sawing:
			cuts[lever.circuit] = lever.cut_so_far()
	return {
		"running": generator.running, "on": grid.active, "grown": grown or _due, "cut": cut,
		"levers": cuts, "sealed": crawl.state == VeinCrawl.State.SEALED,
		"charge": charger.charge if charger.plugged else -1.0,
	}


func load_state(state: Dictionary) -> void:
	_loading = true
	if state.get("running") == true:
		generator.run()
		_heat = LIT
	var cuts: Variant = state.get("levers")
	if cuts is Dictionary:
		for lever: BreakerLever in levers:
			var part: Variant = (cuts as Dictionary).get(lever.circuit)
			if part is float:
				lever.cut_to(clampf(part, 0.0, 1.0))
	stirred = _all_free()
	if state.get("sealed") == true:
		crawl.seal()
		door.hold_shut()
		elevator.lantern.lit = true
	var charge: Variant = state.get("charge")
	if charge is float and charge >= 0.0:
		charger.put_in(minf(charge, 1.0))
	var on: Variant = state.get("on")
	if on is Array:
		for circuit: Variant in on:
			# 1F holds only after the run.
			if circuit is String and (circuit != "1F" or state.get("sealed") == true):
				grid.turn_on(circuit)
	_show_board(true)
	cut = state.get("cut") == true
	if state.get("grown") == true and not cut:
		grown = true
		_growth = 1.0
		_show_growth()
		_put_barrier()
	_show_growth()
	_loading = false


## The charge is left out: the saw charges on every phone.
func shared_state() -> Dictionary:
	var cuts := {}
	for lever: BreakerLever in levers:
		if lever.sawing:
			cuts[lever.circuit] = lever.cut_so_far()
	return {"running": generator.running, "on": grid.active, "due": _due, "grown": grown, "cut": cut, "levers": cuts, "plugged": charger.plugged}


## In co-op somebody else has done it.
func take_state(state: Dictionary) -> void:
	if state.running and not generator.running:
		generator.start()
	for lever: BreakerLever in levers:
		if state.levers.has(lever.circuit) and state.levers[lever.circuit] > lever.cut_so_far():
			lever.cut_to(state.levers[lever.circuit])
	if _all_free() and not stirred:
		stirred = true
		_show_growth()
		_growth_sound.play()
	if state.plugged and not charger.plugged:
		charger.put_in(0.0)
	elif not state.plugged and charger.plugged:
		charger.unplug()
	if state.on != grid.active:
		grid.active.assign(state.on)
		grid.changed.emit()
	_due = state.due
	if state.cut and not cut:
		laundry.west_door.grown = false
		_wither()
	elif state.grown and not grown:
		_shut_the_way_back()


func _on_started() -> void:
	valves.light_up()
	_show_board()
	if not _loading:
		player.hud.show_message("It runs. The burners catch, and somewhere far above two card readers beep.")


func _on_lever(_by: Player, lever: BreakerLever) -> void:
	if not generator.running:
		player.hud.show_message("Dead. Nothing feeds the board.")
	elif lever.overgrown:
		player.hud.show_message("Veins hold the lever down. " + ("The saw could cut them, if it had power. There is a charger by the board." if player.items.has(BoneSaw.EMPTY) else "A saw could cut them."))
	elif not valves.solved:
		lever.fall_back()
		valves.read_plate()
		player.hud.show_message("It falls back. The plate says: 200 PSI, never 220.")
	elif crawl.state != VeinCrawl.State.ASLEEP:
		player.hud.show_message("It will not move. Run!")
	elif _would_run(lever.circuit) and not Team.others().all(func(mate: Teammate) -> bool: return mate.is_down() or VeinCrawl.is_in_there(mate.global_position)):
		# The door shuts behind the last one, for good.
		lever.fall_back()
		player.hud.show_message("It falls back. This is one run for all of you. Wait for the others down here.")
	elif lever.circuit == "1F" and not _all_free():
		lever.fall_back()
		player.hud.show_message("It falls back. The veins on 3F still pull at the board.")
	elif grid.is_on(lever.circuit):
		grid.turn_off(lever.circuit)
	else:
		grid.turn_on(lever.circuit)
		if _stirs_growth():
			player.hud.show_message("B1 and 2F are on. Something in the corridor starts to move.")
		elif grid.is_on("B1") and grid.is_on("1F") and not calm:
			SharedWorld.order(self, "start_run")
		else:
			player.hud.show_message("%s holds. Two circuits at most." % lever.circuit)


## B1 and 1F together wake the central boiler.
func _would_run(circuit: String) -> bool:
	var other: String = {"1F": "B1", "B1": "1F"}.get(circuit, "")
	return not calm and grid.is_on(other) and not grid.is_on(circuit) and grid.trips_next() != other


## The veins come. On all phones of a co-op match.
func start_run() -> void:
	door.clear_the_way()
	crawl.start()
	_show_growth()
	player.hud.show_message("B1 and 1F are on. The central boiler answers. RUN!")


## The security desk in the lobby switches the same four circuits, sheet UI 06B. Returns what comes of it. The run in
## mission 10 never starts from up there: the first time, 1F has to be thrown down here.
func switch_from_desk(circuit: String) -> String:
	if not generator.running:
		return "Nothing feeds the board. Its generator stands still."
	var lever: BreakerLever = levers[levers.find_custom(func(one: BreakerLever) -> bool: return one.circuit == circuit)]
	if lever.overgrown:
		return "%s snaps back. Something in the boiler room holds its lever down." % circuit
	if not valves.solved:
		return "%s snaps back. The boilers are not at 200 PSI." % circuit
	if elevator.moving:
		return "%s is locked while the elevator car moves." % circuit
	if circuit == "1F" and not calm and crawl.state != VeinCrawl.State.SEALED:
		return "1F snaps back. The first time, it has to be thrown by hand in the boiler room."
	if grid.is_on(circuit):
		grid.turn_off(circuit)
		return "%s is off." % circuit
	var oldest := grid.trips_next()
	grid.turn_on(circuit)
	if _stirs_growth():
		return "%s is on. Far below, something starts to move." % circuit
	return "%s is on. %s tripped." % [circuit, oldest] if oldest else "%s is on." % circuit


## B1 and 2F together wake the growth in the corridor to the laundry.
func _stirs_growth() -> bool:
	if not grid.is_on("B1") or not grid.is_on("2F") or cut:
		return false
	_due = true
	return true


func _on_lever_cut(_player: Player, lever: BreakerLever) -> void:
	if _all_free():
		stirred = true
		_show_growth()
		_growth_sound.play()
		player.hud.show_message("%s is free too. B1 and 1F take the car to the lobby." % lever.circuit)
	else:
		player.hud.show_message("The veins let go. Lever %s is free." % lever.circuit)


func _on_escaped() -> void:
	door.slam()
	elevator.lantern.lit = true
	_show_growth()
	player.hud.show_message("The door slams behind you. The car is up ahead.")


## He was caught before there was any save: the run can be tried again.
func settle_down() -> void:
	crawl.sleep()
	grid.turn_off("1F")
	_show_growth()


func _all_free() -> bool:
	return levers.all(func(lever: BreakerLever) -> bool: return not lever.overgrown)


## He is in the laundry or in the end of the corridor that will be shut, or a teammate is.
func _is_east() -> bool:
	var there := func(who: Node3D) -> bool: return who.global_position.y < -2.0 and who.global_position.x > GROWS_FROM
	return there.call(player) or Team.others().any(there)


func _shut_the_way_back() -> void:
	grown = true
	_put_barrier()
	_growth_sound.play()


func _wither() -> void:
	cut = true
	grown = false
	_due = false
	_growth_sound.play()


func _put_barrier() -> void:
	_barrier.set_deferred("disabled", false)
	laundry.grow_over_west_door()


func _show_growth() -> void:
	_growth_mesh.visible = _growth > 0.0
	# Nothing behind it needs drawing once it is thick.
	(_growth_mesh.get_node("Occluder") as Node3D).visible = _growth >= 1.0
	corridor_growth.set_shader_parameter("grown", 1.1 * _growth)
	veins.set_shader_parameter("awake", 1.0 if crawl.state == VeinCrawl.State.CRAWLING else 0.8 if stirred else 0.45 if grown or cut else 0.12)


func _show_board(at_once := false) -> void:
	for lever: BreakerLever in levers:
		lever.show_on(grid.is_on(lever.circuit), generator.running, at_once)
	_board_light.visible = generator.running
	_corridor_tube.visible = grid.is_on("B1")
	water.set_shader_parameter("board", 1.0 if generator.running else 0.0)
