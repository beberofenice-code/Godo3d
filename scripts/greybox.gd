extends Node3D
## Joins the rooms. All rooms share the origin of sheet 00, so each sits at 0,0,0.

@export var dark_ambient := 0.12
@export var work_ambient := 1.3

const ORDERS := ["ring_pager", "wake_all"]
## How far the sound of a door carries, in m.
const DOOR_NOISE := 16.0
const BLACKOUT := 2.5
## Alone he sees first who has him, see scripts/catch_scene.gd.
const BLACKOUT_AFTER_SCENE := 1.7
## Where the clang in the MRI draws Dr. Jose: the doors in the hallway, then both ends of the booth.
const CLANG_LEADS: Array[Vector3] = [Vector3(22, 0, -9.3), Vector3(21.6, 0, -12.4), Vector3(16.2, 0, -12.8)]

## Where the alarm of the heart monitor calls the night nurse to.
const BESIDE_BED_B := Vector3(29.65, 4, -5.5)

var work_light := false

var _caught := false

@onready var _environment: Environment = $WorldEnvironment.environment
@onready var _player: Player = $Player
@onready var _jose: Jose = $Jose
@onready var _nurse: NightNurse = $Nurse
@onready var _stalker: Stalker = $Stalker
@onready var _menace: MenaceDirector = $Stalker/Director
@onready var _saving: LevelSave = $Saving
@onready var _exterior: Exterior = $Exterior
## Once the doors of the waiting room stand open, his round takes him in there too.
const WAITING_ROOM := Vector3(-11.4, 0, -10.2)
## The same for the cafeteria, from either end. He takes the shorter way round.
const CAFETERIA := Vector3(-12.0, 0, -20.0)

## The engine in the yard brings him to the ambulance doors. He walks round Emergency until the player has been back
## inside for a while, or gives up when nobody comes. This way round, the way out in the west is clear while he is in the
## far corner.
var _emergency_round := PackedVector3Array([Vector3(39, 0, -8.6), Vector3(28.5, 0, -11), Vector3(34.5, 0, -16.2), Vector3(42.5, 0, -16)])
const WAITS_FOR_HIM := 150.0
const WAITS_INSIDE := 25.0

@onready var _waiting_doors: DoubleDoor = $Lobby/Doors/ToWaitingRoom
@onready var _fuse_box: FuseBox = $Emergency/FuseBox
@onready var _rear: RearCorridor = $RearCorridor
@onready var _cafeteria: Cafeteria = $Cafeteria
@onready var _desk: SecurityDesk = $Lobby/Reception/SecurityDesk
@onready var _puzzles: Array[Puzzle] = [$Emergency/TriageBooth/Cabinet, $WaitingRoom/Television/Set, $Pharmacy/Counter/Compound, $Radiology/Lightboxes/Puzzle, $BoilerRoom/Valves, $Room204/Bedside/MonitorB, $ChildrensRoom/Tray/Cassette, $Chapel/Window/Rose, $Morgue/Report, $Radiology/Console/Tuner]
@onready var _card_gates: Array[Gate] = [$Lobby/GrandStair/FlightWest/CardGate, $Lobby/GrandStair/FlightEast/CardGate]
@onready var _start := _player.global_transform


func _ready() -> void:
	_environment.ambient_light_energy = dark_ambient
	_jose.caught_player.connect(_on_player_caught.bind("He dragged you back.", "Dr. Jose has cut you down.", CatchScene.Kind.LAMP, _jose))
	($Morgue as Morgue).visitor.caught_player.connect(_on_player_caught.bind("Cold hands carried you back.", "Cold hands have pulled you down.", CatchScene.Kind.COLD_HANDS))
	($BoilerRoom as BoilerRoom).crawl.caught_player.connect(_on_player_caught.bind("The veins let go of you there.", "The veins have pulled you down.", CatchScene.Kind.VEINS))
	_stalker.caught_player.connect(_on_player_caught.bind("Something wet dragged you there.", "Something wet has struck you down.", CatchScene.Kind.HOLE, _stalker))
	_nurse.caught_player.connect(_on_player_caught.bind("The nurse carried you back.", "The nurse has let you fall.", CatchScene.Kind.HANDS, _nurse))
	_waiting_doors.opened.connect(_widen_round)
	_cafeteria.fire_doors.opened.connect(_widen_round)
	for puzzle in _puzzles:
		# He hears nothing of the second floor. That is for the night nurse.
		if puzzle is CassettePlayer:
			# It brings the visitor to the door, see scripts/childrens_room.gd.
			continue
		if puzzle is RoseWindow:
			# The chapel goes dark, see scripts/chapel.gd, and the stalker hears it.
			puzzle.set_up(($PaddedCell as PaddedCell).marks)
			puzzle.alarmed.connect(func() -> void: _menace.alarm(puzzle.place()))
			continue
		if puzzle is AutopsyReport:
			# It brings the visitor of the morgue, see scripts/morgue.gd.
			continue
		if puzzle is HeartMonitor:
			puzzle.alarmed.connect(_nurse.call_to.bind(BESIDE_BED_B))
			continue
		# The whistle in the basement goes through the ceiling.
		puzzle.alarmed.connect(func() -> void: _jose.hear(puzzle.place() * Vector3(1, 0, 1), Puzzle.ALARM_CARRIES))
	for door: DoubleDoor in [$Emergency/Quarantine/Doors, $Hallway/Doors/FireDoors, $Lobby/Doors/ToHallway, _waiting_doors, $Pharmacy/CorridorDoor, $Pharmacy/StaffDoor, _rear.service_door, _rear.fire_doors, _cafeteria.fire_doors, _cafeteria.to_waiting_room, _cafeteria.chained_doors]:
		door.opened.connect(_jose.hear.bind(door.global_position, DOOR_NOISE))
	_desk.rang.connect(_on_pager)
	var landing: Landing = $Landing
	landing.third_floor_gate.opened.connect(func() -> void:
		# On the return only, sheet 01b: with the lantern burning again, the nurse stays in the ward.
		if landing.dark and not landing.west_open:
			_nurse.come_to_gate(landing.third_floor_gate))
	var diagnostics: DoubleDoor = $Hallway/Doors/DiagnosticsDoors
	diagnostics.opened.connect(_jose.hear.bind(diagnostics.global_position, DOOR_NOISE))
	var radiology: Radiology = $Radiology
	radiology.clanged.connect(_jose.lure.bind(CLANG_LEADS))
	radiology.clanged.connect(($LaundryRoom as LaundryRoom).shake_loose)
	for gate in _card_gates:
		gate.opened.connect(_jose.hear.bind(gate.global_position, DOOR_NOISE))
	var basement: OneWayDoor = $LaundryRoom/HallwayDoor
	basement.opened.connect(_jose.hear.bind(basement.global_position, DOOR_NOISE))
	($BoilerRoom as BoilerRoom).generator.started.connect(_wake_readers)
	($Landing/Pedro as Pedro).player = _player
	_nurse.gate_upstairs = landing.third_floor_gate
	var boilers: BoilerRoom = $BoilerRoom
	var lobby_lights: CircuitLights = $Lobby/CeilingLights
	var tuner := radiology.tuner
	var front_doors: FrontDoors = $Lobby/Doors/MainDoors
	front_doors.patients = $Patients
	boilers.grid.changed.connect(func() -> void:
		if lobby_lights.on != boilers.grid.is_on("1F"):
			lobby_lights.switch(not lobby_lights.on)
		tuner.powered = lobby_lights.on)
	boilers.elevator.at_lobby.connect(func() -> void:
		_saving.save_here()
		lobby_lights.catch_one_by_one())
	tuner.tone_started.connect(func() -> void:
		_jose.sleep(true)
		_nurse.sleep(true)
		front_doors.soothe(true))
	tuner.tone_ended.connect(func() -> void:
		_jose.sleep(false)
		_nurse.sleep(false)
		front_doors.soothe(false))
	boilers.crawl.escaped.connect(front_doors.grow)
	var room_204: PatientRoom = $Room204
	var yard: Yard = $Yard
	yard.generator.cranked.connect(func() -> void: _jose.guard(_emergency_round, WAITS_FOR_HIM))
	yard.came_in.connect(func() -> void: _jose.guard_no_longer_than(WAITS_INSIDE))
	yard.doors.slid.connect(_jose.hear.bind(yard.doors.global_position, DOOR_NOISE))
	_fuse_box.switched_on.connect(func() -> void:
		yard.generator.put_fuse_in()
		room_204.monitor.take_fuse())
	yard.generator.started.connect(func() -> void:
		_fuse_box.switch_on(true)
		_fuse_box.feed()
		($Ward as Ward).power(true)
		room_204.power(true)
		yard.power())
	_fuse_box.clunked.connect(_jose.hear.bind(_fuse_box.global_position, DOOR_NOISE))
	_fuse_box.note_read.connect(room_204.monitor.read_fuse_note)
	if Network.in_match():
		# The same for everybody.
		boilers.valves.night = Network.it.night
	# After _start is set, which stays the ambulance doors.
	if ShiftDirector.is_on():
		($Shift as ShiftDirector).prepare()
	else:
		_saving.resume()
	($Morgue as Morgue).settle()
	if boilers.crawl.state == VeinCrawl.State.SEALED:
		front_doors.grow()
	# One number for all puzzles of a night. The boiler room makes it and saves it.
	for puzzle in _puzzles:
		puzzle.night = ($BoilerRoom as BoilerRoom).valves.night
	# In a save from before the patients.
	if not ShiftDirector.is_on():
		($Patients as Patients).catch_up({"santos": room_204.monitor.solved and landing.third_floor_gate.is_open, "vidal": ($Chapel/Window/Rose as RoseWindow).solved,
				"cruz": ($Chapel/Window/Rose as RoseWindow).solved})
	# In a save from before the fuse box, mission 6 may be solved already.
	if room_204.monitor.solved or _fuse_box.was_enough:
		yard.generator.run()
	# Woken beside the generator, he still has to get past Dr. Jose.
	if yard.generator.running and not room_204.monitor.solved and Yard.how_far_out(_player.global_position) > 0.0:
		_jose.guard(_emergency_round, WAITS_FOR_HIM)
	_cafeteria.settle()
	_widen_round()
	if Network.in_match() or ShiftDirector.is_on():
		landing.pedro_is_out = Team.plays("pedro") or ShiftDirector.is_on()
	# First, because the other one catches up on what the others have told while this phone was loading.
	($Hunters as SharedHunters).begin()
	($Shared as SharedWorld).begin()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("work_light"):
		toggle_work_light()


func _widen_round() -> void:
	if _waiting_doors.was_opened:
		_jose.add_to_round(WAITING_ROOM)
	if _cafeteria.fire_doors.was_opened:
		_jose.add_to_round(CAFETERIA)


## The bell in the cafeteria: he goes and looks there first, and stays out of the lobby for half a minute.
func _on_pager() -> void:
	SharedWorld.order(self, "ring_pager")


## On all phones of a co-op match.
func ring_pager() -> void:
	_cafeteria.ring()
	if _jose.could_hear(_cafeteria.speaker.global_position, SecurityDesk.BELL_CARRIES):
		var there: Array[Vector3] = [CAFETERIA]
		_jose.lure(there)


## Wired straight to the generator, not to a circuit of the board.
func _wake_readers() -> void:
	for gate in _card_gates:
		gate.powered = true


## In a quarantine shift: the bay gate brings him to the ambulance doors.
func call_jose_to_emergency() -> void:
	_jose.guard(_emergency_round, WAITS_FOR_HIM)


## Flat, even light and no fog, for checking sizes.
func toggle_work_light() -> void:
	work_light = not work_light
	_environment.ambient_light_energy = work_ambient if work_light else dark_ambient
	_environment.fog_enabled = not work_light


## He sees who has him, then a black screen, then back to the last lantern, as it was saved there.
## Before the first save: to the ambulance doors, and doors and items stay as they were.
## In a match he goes down where he is. down: what he reads then.
func _on_player_caught(how: String, down: String, kind := CatchScene.Kind.COLD_HANDS, by: Hunter = null) -> void:
	if _player.puzzle:
		_player.puzzle.step_back()
	if Network.in_match():
		Rescue.it.fall(down)
		return
	if _caught or _exterior.ended:
		return
	_caught = true
	var scene := CatchScene.new()
	add_child(scene)
	await scene.play(kind, _player, by)
	if scene.freed:
		scene.queue_free()
		_caught = false
		return
	_player.hud.show_black(true)
	scene.queue_free()
	await get_tree().create_timer(BLACKOUT_AFTER_SCENE, true, true).timeout
	_caught = false
	if _exterior.walking:
		_exterior.start_over()
		_player.frozen = false
		_player.hud.show_black(false)
		_player.hud.show_message("You wake up outside the doors. They are still waiting in there. Watch where he walks, then go in.")
		return
	if _saving.go_back():
		return
	_player.global_transform = _start
	_player.velocity = Vector3.ZERO
	_player.head.rotation = Vector3.ZERO
	_player.head.position.y = _player.eye_height()
	_player.rest()
	_player.fight.may_break_free = true
	_calm_down()
	_player.frozen = false
	_player.hud.show_black(false)
	_player.hud.show_message("You wake up at the ambulance doors. " + how)


## Whatever hunts goes back to where it came from.
func _calm_down() -> void:
	_jose.reset()
	_nurse.reset()
	_stalker.reset()
	_menace.restart()
	($Lobby/WayOut as WayOut).reset()
	($Radiology as Radiology).tuner.stop()
	if ($BoilerRoom as BoilerRoom).crawl.state != VeinCrawl.State.SEALED:
		($BoilerRoom as BoilerRoom).settle_down()
	($Shift as ShiftDirector).calm_down()


## Co-op, on all phones: nobody was left standing.
func wake_all() -> void:
	_player.frozen = true
	_player.hud.show_black(true)
	if _exterior.walking:
		await get_tree().create_timer(BLACKOUT, true, true).timeout
		Rescue.it.come_back(_start)
		_exterior.start_over()
		_player.move_and_collide(_player.global_basis * Team.PLACES[Network.it.me().slot])
		_player.hud.show_black(false)
		_player.hud.show_message("You all wake up outside the doors. The patients are still waiting in there.")
		return
	_calm_down()
	await get_tree().create_timer(BLACKOUT, true, true).timeout
	Rescue.it.come_back(_start)
	_player.hud.show_black(false)
	_player.hud.show_message("You all wake up at %s. What you have done stays done." % Rescue.it.lantern.get("name", "the ambulance doors"))

