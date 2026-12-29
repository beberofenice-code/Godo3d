class_name Exterior
extends Node3D
## Outside the front doors, sheet 00, for the ending. Pedro stands there with the ambulance of the midnight run. The patients
## wait in the lobby, and he fetches them one by one. Once the first one is in, Dr. Jose breaks through the side door. He
## walks round in the lobby, slowed by the tone, and the turnstiles stop him. With everybody in, Pedro drives off, and Dr.
## Jose stands in the front doors and looks after them. Then scripts/ui/ending_screen.gd goes on. Hidden until the doors open.

## Beyond this he is in the open.
const CLEAR_OF_DOORS := 2.6
## So far he gets on foot. The gate stands open for the ambulance, but not for him.
const GATE := 44.4
const ORDERS := ["break_in", "drive"]
## Windows that light up with every patient who is in.
const PER_PATIENT := 3
## North of this he is among them, past the turnstiles.
const INSIDE := -2.2
const BREAKS_IN_AFTER := 1.2
## Where Dr. Jose stands then, and his round: about the desk, and past the turnstiles.
const COMES_IN := Vector3(6.0, 0.02, -9.0)
const ROUND: Array[Vector3] = [
	Vector3(5.6, 0, -5.4), Vector3(3.4, 0, -2.8), Vector3(0, 0, -2.75), Vector3(-3.6, 0, -2.9), Vector3(-4.4, 0, -5.4), Vector3(-3.6, 0, -7.8), Vector3(0, 0, -7.8), Vector3(4.2, 0, -7.8),
]
const DOOR_STAYS_OPEN := 1.4
const LOOKS_AFTER := Vector3(0, 0.02, 0.9)
const BEGINS_AGAIN := Vector3(0, 0.02, 3.6)
## All of a squad have to be this near to the ambulance, in m.
const NEAR_CAR := 9.0
const DRIVES_TO := 58.0
const DRIVES_FOR := 9.5
const HE_COMES_AFTER := 1.6
## One of the patients begins to tell what happened to him.
const SPEAKS_AFTER := 5.6
const FEAR := 0.8
const DARK := Color(0.045, 0.06, 0.075)
const LIT := Color(1.0, 0.72, 0.36)
## Indoors the fog is thick.
const FOG := 0.012
const FOG_COLOR := Color(0.11, 0.14, 0.18)
const AMBIENT := 0.75
## Lighter than on the sheet, or it is black on a phone.
const SKY := Color(0.1, 0.125, 0.16)

@export var environment: WorldEnvironment
@export var ending: EndingScreen
## Nobody sees them any more once the side doors are shut.
@export var rooms: Array[Node3D] = []
## Where the windows are, in the order of the MultiMesh.
@export var window_places: PackedVector3Array = []
@export var jose: Jose
@export var patients: Patients
## Dr. Jose comes through this one, out of the hallway behind it.
@export var side_door: DoubleDoor
@export var hallway: Node3D
## What he sees up the stairs of the lobby.
@export var seen_from_lobby: Array[Node3D] = []

## The front doors are open, and nobody has driven off yet.
var walking := false
var ended := false
## Dr. Jose is in the lobby.
var hunted := false
var windows_lit := 0

## The first words of whoever tells the story of October 1988.
var _voice: AudioStreamPlayer
var _player: Player
var _inside_for := 0.0
var _told := false
var _is_open_air := false
var _seat: Node3D
var _fog_before := 0.0
var _fog_color_before := Color()
var _ambient_before := 0.0

@onready var ambulance: RescueAmbulance = $RescueAmbulance
@onready var pedro: Pedro = $Pedro
@onready var _windows: MultiMesh = ($Windows as MultiMeshInstance3D).multimesh
@onready var _wind: AudioStreamPlayer = $Wind
@onready var _window_on: AudioStreamPlayer3D = $WindowOn
@onready var _order := _pick_windows()


func _ready() -> void:
	visible = false
	_wall(true)
	_show_pedro(false)
	for i in _windows.instance_count:
		_windows.set_instance_color(i, DARK)
	ambulance.patients = patients
	ambulance.wanted.connect(_on_wanted)
	patients.boarded.connect(_on_boarded)
	set_process(false)
	set_physics_process(false)


func begin(player: Player) -> void:
	_player = player
	walking = true
	visible = true
	patients.evacuating = true
	ending.prepare()
	Music.hush()
	$OpenGate.visible = true
	_wall(false)
	ambulance.stand_ready()
	pedro.player = player
	# In a squad somebody may be him. Then the night driver sits behind the wheel.
	_show_pedro(not Team.plays("pedro"))
	pedro.learn(["Bring them out. One at a time, they can hardly walk.", "I will keep the engine running. Go!"])
	_show_rooms(false)
	var sky := environment.environment
	_fog_before = sky.fog_density
	_fog_color_before = sky.fog_light_color
	_ambient_before = sky.ambient_light_energy
	# Seen through the open doors, while it is still dark inside.
	sky.background_color = SKY
	var loop: AudioStreamWAV = _wind.stream
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_wind.play()
	set_process(true)
	set_physics_process(true)
	await get_tree().create_timer(3.0, false, true).timeout
	_say("There you are! Bring the patients out, one at a time!")


func _process(_delta: float) -> void:
	var z := _player.global_position.z
	var out := smoothstep(-0.5, CLEAR_OF_DOORS, z)
	var sky := environment.environment
	sky.fog_density = lerpf(_fog_before, FOG, sqrt(out))
	sky.fog_light_color = _fog_color_before.lerp(FOG_COLOR, out)
	sky.ambient_light_energy = lerpf(_ambient_before, AMBIENT, out)
	_wind.volume_db = lerpf(-24.0, -6.0, out)
	# Nobody out here sees what is up the stairs.
	if (out == 1.0) != _is_open_air:
		_show_rooms(out == 1.0)
	if walking and z > GATE:
		_player.global_position.z = GATE
		_player.hud.show_message("Not on foot, and not without them.")


func _physics_process(delta: float) -> void:
	if ended:
		_ride()
		return
	var led := patients.led_by(_player)
	if led and led.global_position.distance_to(ambulance.step().origin * Vector3(1, 0, 1)) < Patients.NEAR_CAR:
		SharedWorld.order(patients, "board", [led.id, patients.get_path_to(ambulance)])
	if hunted or patients.aboard() == 0 or patients.all_aboard() or Network.in_match() and not Network.it.is_host():
		return
	var somebody := not _player.is_away() and _player.global_position.z < INSIDE \
			or Team.others().any(func(mate: Teammate) -> bool: return not mate.is_down() and mate.global_position.z < INSIDE)
	_inside_for = _inside_for + delta if somebody else 0.0
	if _inside_for > BREAKS_IN_AFTER:
		SharedWorld.order(self, "break_in")


## On every phone of a squad.
func break_in() -> void:
	if hunted or ended:
		return
	hunted = true
	_inside_for = 0.0
	hallway.visible = true
	side_door.open()
	Sounds.at(side_door, "door_slam", DoubleDoor.MIDDLE, 4.0, 40.0)
	Settings.buzz(300)
	jose.break_in(to_global(COMES_IN), PI / 2.0, PackedVector3Array(ROUND))
	Music.speak_up()
	_player.startle(FEAR)
	_player.hud.show_message("Dr. Jose breaks through the side door! The tone slows him, and he cannot pass the turnstiles.")
	await get_tree().create_timer(DOOR_STAYS_OPEN, false, true).timeout
	side_door.slam_shut("Shut tight, from the other side.")
	await get_tree().create_timer(0.6, false, true).timeout
	hallway.visible = false


## He has had him. Not all of it again: he is outside, the ones in the ambulance stay there, and the lobby is empty.
func start_over() -> void:
	hunted = false
	_inside_for = 0.0
	jose.leave_lobby()
	patients.send_back()
	Music.hush()
	_player.wake_at(to_global(BEGINS_AGAIN), 0.0, false)
	_player.head.position.y = _player.eye_height()
	_player.rest()


func _on_boarded(aboard: int) -> void:
	for i in PER_PATIENT:
		_light_window()
	if patients.all_aboard():
		if hunted:
			# He sees them go.
			jose.guard(PackedVector3Array([Vector3(0, 0, -2.75)]), INF)
		pedro.learn(["That is everybody. Get in!"])
		_say("That is everybody! Get in, get in!")
		return
	var left := patients.safe() - aboard
	pedro.learn(["%d more. I can hear him in there. Hurry!" % left])
	_say("%s in. %d more!" % ["One is" if aboard == 1 else "Two are" if aboard == 2 else "Three are", left])


func _on_wanted(_by: Player) -> void:
	if not walking:
		return
	if _all_near():
		SharedWorld.order(self, "drive")
	elif not _told:
		_told = true
		_player.hud.show_message("Wait for the others.")
		await get_tree().create_timer(2.0, false, true).timeout
		_told = false


## Everybody of the squad who is on his feet.
func _all_near() -> bool:
	return Team.others().all(func(mate: Teammate) -> bool: return mate.is_down() or mate.global_position.distance_to(ambulance.global_position) < NEAR_CAR)


## On every phone: they sit in the back and look out at the hospital, smaller and smaller.
func drive() -> void:
	if ended:
		return
	ended = true
	walking = false
	hunted = false
	ending.together = Network.in_match()
	if ending.together:
		Team.it.is_over = true
	_seat = ambulance.rider(Network.it.me().slot if Network.in_match() else 0)
	for mate in Team.others():
		mate.seat = ambulance.rider(GameSession.players[mate.peer].slot)
	if _player.puzzle:
		_player.puzzle.step_back()
	_player.frozen = true
	_player.velocity = Vector3.ZERO
	_player.flashlight.visible = false
	_player.head.rotation = Vector3.ZERO
	_player.head.position.y = Player.STAND_HEIGHT - Player.EYE_BELOW_TOP
	_player.body.visible = false
	_player.hud.show_working(true)
	_player.hud.goal.clear()
	jose.leave_lobby()
	_show_pedro(false)
	Music.hush()
	ambulance.drive(DRIVES_TO, DRIVES_FOR)
	while _light_window():
		pass
	await get_tree().create_timer(HE_COMES_AFTER, false, true).timeout
	jose.look_after(to_global(LOOKS_AFTER))
	await get_tree().create_timer(SPEAKS_AFTER - HE_COMES_AFTER, false, true).timeout
	_player.hud.show_subtitle("%s: %s" % [OctoberClip.TELLERS[ending.teller()][0], OctoberClip.FIRST_WORDS])
	_voice = AudioStreamPlayer.new()
	_voice.stream = load(OctoberClip.FIRST_VOICE % ending.teller())
	_voice.volume_db = OctoberClip.VOICE_LOUD
	_voice.bus = &"SFX"
	add_child(_voice)
	_voice.play()
	await get_tree().create_timer(DRIVES_FOR - SPEAKS_AFTER, false, true).timeout
	ending.play(_player, _wind, ambulance, $Moonlight)


func _ride() -> void:
	_player.global_position = _seat.global_position
	_player.rotation.y = 0.0


func _say(line: String) -> void:
	_player.hud.show_subtitle("%s: %s" % ["PEDRO" if pedro.visible else "DRIVER", line])


func _show_pedro(on: bool) -> void:
	pedro.visible = on
	pedro.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func _show_rooms(open_air: bool) -> void:
	_is_open_air = open_air
	for room in rooms:
		if room != hallway or not hunted:
			room.visible = not open_air and room in seen_from_lobby


## Every window of this kind, for good: x from, x to, and the height of its middle.
func tint_windows(from: float, to: float, high: float, color: Color) -> void:
	for i in window_places.size():
		var at := window_places[i]
		if at.x > from and at.x < to and absf(at.y - high) < 1.0:
			_windows.set_instance_color(i, color)


## The next one, and it stays lit. False once there is none left.
func _light_window() -> bool:
	if windows_lit == _order.size():
		return false
	var which := _order[windows_lit]
	_windows.set_instance_color(which, LIT)
	windows_lit += 1
	_window_on.global_position = to_global(window_places[which])
	_window_on.play()
	return true


## Any above the first floor, the same ones every time.
func _pick_windows() -> Array[int]:
	var order: Array[int] = []
	for i in window_places.size():
		if window_places[i].y > 5.0:
			order.append(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	for i in range(order.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var other := order[k]
		order[k] = order[i]
		order[i] = other
	return order


## Keeps the solid parts out of the way of the rooms until he is here.
func _wall(off: bool) -> void:
	for shape: CollisionShape3D in $Solid.get_children():
		shape.set_deferred("disabled", off)
