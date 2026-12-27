class_name OctoberClip
extends Node3D
## "October 1988", between the ride out of the gate and the log of the ambulance: who Dr. Jose, the night nurse and the
## thing in the pipes were, as one of the rescued patients tells it. Then the ambulance on the road in the morning, and the
## last picture of all.
##
## It plays with the models of the game, so it weighs little. Nothing in it moves by itself: _show() puts everything
## where it belongs at one second of the clip, so it can be skipped, tried and photographed at any time. It stands far
## above the hospital and has its own lamps and its own camera. There are no voices, so the subtitles always show.

## The flashback is over or skipped, and the ambulance is on its way.
signal morning_came
signal hand_shown

## In m above the hospital.
const HIGH_UP := 300.0
## Where case 14 lies on the gurney, seen from its head end, and on the operating table.
const ON_GURNEY := Transform3D(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(0, 0.985, 1.89))
const ON_TABLE := Transform3D(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0.95, 1.055, 0))

## When each shot begins, in s, what plays in it, and the way of the camera: from, to, what it looks at, and how wide.
const SHOTS: Array[Dictionary] = [
	{"at": 0.0, "play": "_on_the_ward", "air": "day", "eye": [Vector3(1.05, 1.42, -4.5), Vector3(0.95, 1.36, -3.7)], "look": [Vector3(0.75, 1.02, 0), Vector3(0.78, 1.02, 0)], "fov": [38.0, 36.0]},
	{"at": 5.6, "play": "_on_the_ward", "air": "day", "eye": [Vector3(0.02, 1.36, -1.95), Vector3(0.10, 1.38, -1.80)], "look": [Vector3(1.02, 1.20, 0.05), Vector3(1.02, 1.24, 0.05)], "fov": [38.0, 36.0]},
	{"at": 10.2, "play": "_title", "air": "black", "eye": [Vector3.ZERO, Vector3.ZERO], "look": [Vector3.FORWARD, Vector3.FORWARD], "fov": [40.0, 40.0]},
	{"at": 13.4, "play": "_rush", "air": "hallway", "eye": [Vector3(-0.42, 1.35, 4.6), Vector3(-0.30, 1.28, 4.0)], "look": [Vector3(0.10, 1.05, 0.5), Vector3(0.08, 1.05, 0.5)], "fov": [44.0, 44.0], "shake": 1.0},
	{"at": 18.2, "play": "_rush", "air": "hallway", "eye": [Vector3(-0.95, 1.64, 2.45), Vector3(-0.82, 1.58, 2.22)], "look": [Vector3(0.05, 1.23, 0.55), Vector3(0.05, 1.20, 0.60)], "fov": [36.0, 33.0], "shake": 1.0},
	{"at": 22.2, "play": "_operation", "air": "theatre", "eye": [Vector3(2.75, 1.78, 1.75), Vector3(2.35, 1.72, 1.55)], "look": [Vector3(-0.15, 1.16, -0.2), Vector3(-0.15, 1.18, -0.2)], "fov": [42.0, 40.0]},
	{"at": 27.2, "play": "_operation", "air": "theatre", "eye": [Vector3(0.62, 1.12, 1.50), Vector3(0.70, 1.20, 1.55)], "look": [Vector3(-0.05, 1.42, -0.3), Vector3(-0.05, 1.42, -0.3)], "fov": [46.0, 46.0], "shake": 0.4},
	{"at": 31.2, "play": "_operation", "air": "theatre", "eye": [Vector3(1.12, 0.86, 1.80), Vector3(0.80, 0.80, 1.62)], "look": [Vector3(0.05, 0.46, 0.25), Vector3(0.02, 0.10, 0.40)], "fov": [42.0, 38.0]},
	{"at": 35.2, "play": "_operation", "air": "theatre", "eye": [Vector3(-2.7, 2.5, 2.4), Vector3(-2.3, 2.3, 2.1)], "look": [Vector3(0.05, 0.95, -0.35), Vector3(0.0, 1.0, -0.4)], "fov": [42.0, 40.0]},
	{"at": 39.2, "play": "_operation", "air": "theatre", "eye": [Vector3(-1.62, 1.52, 0.34), Vector3(-1.60, 1.10, -0.26)], "look": [Vector3(-0.28, 1.36, -0.50), Vector3(-0.28, 0.90, -0.58)], "fov": [44.0, 42.0], "shake": 0.5},
	{"at": 43.4, "play": "_other_jose", "air": "dark", "eye": [Vector3(0.28, 1.22, 1.15), Vector3(0.18, 1.25, 0.72)], "look": [Vector3(-0.05, 1.56, -0.9), Vector3(-0.05, 1.62, -0.9)], "fov": [42.0, 38.0]},
	{"at": 47.0, "play": "_alone", "air": "night", "eye": [Vector3(0.45, 1.42, -5.0), Vector3(0.75, 1.42, -4.3)], "look": [Vector3(1.05, 1.18, -1.9), Vector3(1.02, 1.28, -1.9)], "fov": [42.0, 38.0]},
	{"at": 54.4, "play": "_other_nurse", "air": "moon", "eye": [Vector3(1.05, 1.42, -4.5), Vector3(0.95, 1.36, -3.6)], "look": [Vector3(0.75, 1.02, 0), Vector3(0.80, 1.10, 0)], "fov": [38.0, 34.0]},
	{"at": 58.7, "play": "_other_nurse", "air": "moon", "eye": [Vector3(0.12, 1.44, -1.75), Vector3(0.20, 1.46, -1.45)], "look": [Vector3(0.52, 1.50, -0.12), Vector3(0.52, 1.52, -0.12)], "fov": [30.0, 24.0], "shake": 0.5},
	{"at": 60.2, "play": "_below", "air": "cellar", "eye": [Vector3(0.45, 0.95, 1.8), Vector3(0.10, 1.15, -1.4)], "look": [Vector3(0.0, 1.45, -6.0), Vector3(0.0, 1.75, -5.6)], "fov": [50.0, 46.0]},
	{"at": 67.0, "play": "_nothing", "air": "black", "eye": [Vector3.ZERO, Vector3.ZERO], "look": [Vector3.FORWARD, Vector3.FORWARD], "fov": [40.0, 40.0]},
	{"at": 68.4, "play": "_on_the_road", "air": "dawn"},
]
## The morning. It goes on while the log is read, up to the last picture.
const MORNING := 68.4
const LAST_PICTURE := 1000.0
const HAND_LASTS := 7.4
const HAND: Dictionary = {"at": LAST_PICTURE, "play": "_the_hand", "air": "inside"}
## The ambulance stands still here and the road runs under it, or everybody in it would lag behind. In m and m/s.
const CAR_AT := Vector3(1.75, -0.05, 0.0)
const DRIVES := 11.5

## From, to, and what is said.
const LINES: Array[Array] = [
	[0.9, 5.2, "%s: %s He was kind."],
	[5.7, 9.4, "He and the night nurse ran this ward together."],
	[10.0, 13.0, "That was before October."],
	[13.8, 17.9, "One night, somebody left a patient at the doors. No name."],
	[18.2, 22.0, "They wrote down: case 14.\nSomething inside was still moving."],
	[22.5, 27.0, "Dr. Jose operated all the same. He wanted to save a life."],
	[28.4, 31.0, "What came out was alive."],
	[31.6, 34.9, "It went down the drain."],
	[35.4, 39.1, "Everybody ran. He stayed with his patient."],
	[43.9, 46.8, "So it took him first."],
	[47.6, 51.4, "The night nurse would not leave her ward."],
	[54.8, 59.8, "It took her too.\nShe still makes the beds, every night."],
	[60.6, 65.2, "And the thing from case 14 kept growing,\nin the pipes under the floor."],
	[70.0, 74.0, "We got out."],
]
const STAMPS: Array[Array] = [
	[0.5, 5.2, "WARD 2F  /  SEPTEMBER 1988"], [13.6, 18.0, "FRI 14 OCT 1988  /  NIGHT"], [22.4, 26.6, "OPERATING THEATRE, 3F"], [47.3, 51.2, "WARD 2F  /  THE NEXT NIGHT"], [60.5, 64.8, "UNDER THE HOSPITAL"], [69.2, 74.0, "DECEMBER 1988  /  MORNING"],
]
## What is heard once, and how loud, in dB.
const CUES: Array[Array] = [
	[0.2, "cloth", -10.0], [7.6, "cloth", -16.0], [10.2, "cut_to_black", -6.0],
	[13.4, "door_slam", -4.0], [16.0, "clatter", -14.0], [19.4, "growth", -10.0], [20.8, "veins_slither", -8.0],
	[23.2, "tray", -16.0], [24.6, "blade_clink", -14.0],
	[27.6, "rip", -8.0], [27.8, "growth", -3.0], [28.0, "fright", -6.0], [28.6, "glass_break", -10.0], [30.2, "veins_slither", -2.0], [32.4, "crawl", -4.0], [34.3, "drip", 0.0], [34.8, "drip", -5.0],
	[35.3, "clatter", -4.0], [35.9, "door_slam", -8.0], [39.0, "growth", -4.0], [40.0, "crawl", -2.0], [41.0, "veins_slither", 0.0], [42.3, "tube_hum", -6.0], [43.1, "tubes_die", 0.0],
	[44.9, "lamp_click", 2.0], [45.9, "res://assets/characters/jose/sounds/neck_snap.wav", 0.0],
	[48.8, "tubes_die", -6.0], [50.2, "tubes_die", -3.0], [51.6, "tubes_die", 0.0], [52.4, "crawl", -6.0], [53.8, "switch", -4.0],
	[55.0, "cloth", -8.0], [57.0, "cloth", -10.0], [58.7, "res://assets/characters/nurse/sounds/gasp.wav", 0.0],
	[1003.3, "veins_slither", -14.0], [1005.7, "heartbeat", 2.0],
	[61.2, "drip", -2.0], [62.4, "drip", -4.0], [63.2, "res://assets/characters/stalker/sounds/slither.wav", -2.0], [64.4, "res://assets/characters/stalker/sounds/hiss.wav", 0.0], [66.1, "res://assets/characters/stalker/sounds/strike.wav", 0.0], [67.0, "cut_to_black", 0.0],
]
## What goes on under it: name, from, to, dB.
const BEDS: Array[Array] = [
	["Hum", 0.0, 10.1, -14.0], ["Wheels", 13.4, 22.2, -7.0], ["Tubes", 13.4, 43.2, -22.0], ["Wind", 43.4, 67.0, -16.0], ["Hum", 54.4, 58.6, -12.0], ["Drone", 13.4, 67.0, -24.0],
]
## The low notes under it swell: second and dB.
const DRONE: Array[Vector2] = [
	Vector2(13.4, -24), Vector2(22.2, -17), Vector2(27.2, -13), Vector2(28.0, -8), Vector2(35.0, -14), Vector2(39.2, -13), Vector2(43.1, -5), Vector2(43.4, -16), Vector2(47.0, -18), Vector2(53.8, -8), Vector2(54.4, -20), Vector2(60.2, -14), Vector2(66.9, -4),
]
## The heart of case 14. After the last one there is only a long tone.
const BEATS_FROM := 22.6
const HEART_STOPS := 28.6
const TONE_ENDS := 43.1

## Behind everything, the light from everywhere, its strength, and the fog.
const AIRS := {
	"black": [Color.BLACK, Color.BLACK, 0.0, Color.BLACK, 0.0],
	"day": [Color(0.9, 0.86, 0.76), Color(1.0, 0.93, 0.82), 0.46, Color(1.0, 0.88, 0.66), 0.010],
	"hallway": [Color(0.02, 0.03, 0.03), Color(0.66, 0.82, 0.80), 0.30, Color(0.05, 0.07, 0.075), 0.045],
	"theatre": [Color(0.02, 0.03, 0.03), Color(0.62, 0.82, 0.80), 0.26, Color(0.05, 0.08, 0.08), 0.02],
	"dark": [Color.BLACK, Color(0.45, 0.58, 0.70), 0.10, Color.BLACK, 0.05],
	"night": [Color.BLACK, Color(0.50, 0.62, 0.78), 0.16, Color(0.01, 0.015, 0.025), 0.05],
	"moon": [Color.BLACK, Color(0.48, 0.62, 0.86), 0.20, Color(0.015, 0.02, 0.035), 0.03],
	"cellar": [Color.BLACK, Color(0.45, 0.56, 0.62), 0.24, Color(0.05, 0.068, 0.072), 0.055],
	"dawn": [Color(1.0, 0.74, 0.46), Color(0.78, 0.74, 0.86), 0.55, Color(1.0, 0.68, 0.42), 0.0022],
	"inside": [Color(1.0, 0.74, 0.46), Color(0.92, 0.78, 0.70), 0.42, Color(1.0, 0.68, 0.42), 0.0022],
}
## Who is there with three of the four in the ambulance.
const TELLERS := {"cruz": ["CRUZ", "Dr. Jose operated on my arm."], "santos": ["SANTOS", "Dr. Jose set my broken arm."]}
## Said in the ambulance, with Dr. Jose in the doors behind them.
const FIRST_WORDS := "He was not always like that."

const SKIN := preload("res://assets/characters/patient/body.tres")
## The skip button goes away after this many seconds, and comes back at any touch.
const SKIP_SHOWS := 3.5
const SKIP_WIDE := 150.0
const WARMS_UP := 2
const LONGEST_STEP := 0.2
const WIND_WAITS_DB := -14.0

## Seconds of the clip.
var time := 0.0
var running := false
var skipped := false
var teller := "cruz"
var ambulance: RescueAmbulance
var patients: Patients
## The spoken line right now, for the tests.
var said := ""

var _shot: Dictionary = {}
var _heard := -1.0
## Its own ones, that end. The rooms let some of these files go round and round (scripts/vein_crawl.gd, scripts/circuit_lights.gd).
var _sounds: Dictionary[String, AudioStreamWAV] = {}
var _skip_for := 0.0
var _players := {}
var _skeletons := {}
var _beats := 0
var _is_morning := false
var _seat := 0
## Where the ride ended.
var _car_was := Transform3D()

@onready var _air: Environment = $Camera.environment
@onready var _camera: Camera3D = $Camera
@onready var _places: Node3D = $Places
@onready var _cast: Node3D = $Places/Cast
@onready var _teller: Node3D = null
@onready var _line: Label = %Line
@onready var _stamp: Label = %Stamp
@onready var _frame: ColorRect = %Frame
@onready var _black: ColorRect = %Black
@onready var _card: Control = %Card
@onready var _skip: Button = %Skip


func _ready() -> void:
	$Screen.hide()
	_places.position.y = HIGH_UP
	for one: Node3D in _cast.get_children():
		_learn(one)
	for thing in _things():
		thing.visible = false
	for bed: AudioStreamPlayer in $Beds.get_children():
		var loop: AudioStreamWAV = bed.stream.duplicate()
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = int(loop.get_length() * loop.mix_rate)
		bed.stream = loop


## Behind a black screen: a phone gets every surface ready when it first sees it, and that must not happen in the middle.
func get_ready(who: String) -> void:
	teller = who if TELLERS.has(who) else TELLERS.keys()[0]
	_teller = (load("res://assets/characters/october/%s.glb" % teller) as PackedScene).instantiate()
	_teller.name = "Teller"
	_cast.add_child(_teller)
	_learn(_teller)
	_teller.visible = false
	for cue: Array in CUES:
		_get_sound(cue[1])
	_get_sound("heart_beep")
	if ambulance:
		_car_was = ambulance.global_transform
		ambulance.sound_like_a_ride(false)
	_camera.make_current()
	$Screen.show()
	_black.show()
	_skip.hide()
	# A slow phone needs a few seconds for this, and nobody should think that it hangs.
	$Beds/Wind.volume_db = WIND_WAITS_DB
	$Beds/Wind.play()
	for shot: Dictionary in SHOTS + [HAND]:
		if shot.air == "black":
			continue
		_show(shot.at + 0.75 * (_end_of(shot) - shot.at))
		_line.text = ""
		_stamp.text = ""
		_black.show()
		for i in WARMS_UP:
			await get_tree().process_frame
	_shot = {}
	_drive_it(false)
	# So that everybody who sits in it is gone as well.
	await get_tree().physics_frame
	await get_tree().physics_frame


func play() -> void:
	time = 0.0
	_heard = -1.0
	_beats = 0
	_is_morning = false
	running = true
	_skip_for = SKIP_SHOWS
	_show(0.0)


## Straight to the morning.
func skip() -> void:
	if not running or time >= MORNING:
		return
	skipped = true
	for sound: AudioStreamPlayer in $Once.get_children():
		sound.stop()
	time = MORNING
	_heard = MORNING


## Nothing of it goes on behind the black.
func stop() -> void:
	running = false
	if ambulance:
		ambulance.sound_like_a_ride(false)
	for thing in _things():
		thing.visible = false
	for sound: AudioStreamPlayer in $Once.get_children() + $Beds.get_children():
		sound.stop()
	$Screen.hide()


## The last thing anybody sees. It ends by itself.
func show_hand() -> void:
	if patients:
		_seat = patients.double(teller)
	time = LAST_PICTURE
	_heard = LAST_PICTURE
	_skip.hide()


func _process(delta: float) -> void:
	if not running:
		return
	var before := time
	# A phone that comes back from a call must not jump ahead.
	time += minf(delta, LONGEST_STEP)
	_skip_for -= delta
	_skip.visible = _skip_for > 0.0 and time < MORNING
	_show(time)
	_hear(before)
	if not _is_morning and time >= MORNING:
		_is_morning = true
		morning_came.emit()
	if time >= LAST_PICTURE + HAND_LASTS:
		running = false
		hand_shown.emit()


## True: it was meant for the clip.
func touched(event: InputEvent) -> bool:
	if not running or time >= MORNING:
		return false
	if event.is_action_pressed("ui_cancel"):
		skip()
		return true
	var tapped: bool = event is InputEventMouseButton and event.pressed or event is InputEventScreenTouch and event.pressed
	if tapped or event is InputEventKey and event.pressed and not event.echo:
		if tapped and _skip.visible and _skip.get_global_rect().has_point(event.position):
			skip()
		_skip_for = SKIP_SHOWS
		return true
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		skip()


# ---------------------------------------------------------------- one second of it
func _show(t: float) -> void:
	var shot := HAND
	if t < LAST_PICTURE:
		for one in SHOTS:
			if t >= one.at:
				shot = one
	if shot != _shot:
		_shot = shot
		for thing in _things():
			thing.visible = false
		var air: Array = AIRS[shot.air]
		_air.background_color = air[0]
		_air.ambient_light_color = air[1]
		_air.ambient_light_energy = air[2]
		_air.fog_light_color = air[3]
		_air.fog_density = air[4]
		_black.hide()
		_card.hide()
		_drive_it(shot.play in ["_on_the_road", "_the_hand"])
	if shot.has("eye"):
		var u := smoothstep(-0.25, 1.15, (t - shot.at) / (_end_of(shot) - shot.at))
		var shake: float = shot.get("shake", 0.0)
		var hand := Vector3(sin(t * 9.1) + 0.6 * sin(t * 14.7), sin(t * 11.3) + 0.7 * sin(t * 17.9), 0.0) * 0.011 * shake
		_look((shot.eye[0] as Vector3).lerp(shot.eye[1], u) + hand, (shot.look[0] as Vector3).lerp(shot.look[1], u) + hand * 0.6, lerpf(shot.fov[0], shot.fov[1], u))
	call(shot.play, t - shot.at, t)
	_write(t)


func _end_of(shot: Dictionary) -> float:
	for one in SHOTS:
		if one.at > shot.at:
			return one.at
	return shot.at + HAND_LASTS


func _look(from: Vector3, to: Vector3, wide: float) -> void:
	if from.is_equal_approx(to):
		return
	_camera.look_at_from_position(_places.position + from, _places.position + to)
	_camera.fov = wide


func _write(t: float) -> void:
	said = ""
	for line in LINES:
		if t >= line[0] and t < line[1]:
			said = line[2] % TELLERS[teller] if line[2].contains("%s") else line[2]
	if _line.text != said:
		_line.text = said
		_line.add_theme_font_size_override("font_size", Settings.subtitle_size(30))
	var stamp := ""
	for line in STAMPS:
		if t >= line[0] and t < line[1]:
			# It is typed.
			stamp = (line[2] as String).left(int((t - line[0]) * 26.0))
	_stamp.text = stamp
	var screen := _frame.size
	# As wide as in a movie, whatever the phone.
	var bar := clampf(0.5 - 0.5 * screen.x / 2.39 / maxf(screen.y, 1.0), 0.02, 0.14)
	var film: ShaderMaterial = _frame.material
	film.set_shader_parameter("bar", bar)
	film.set_shader_parameter("text_shade", 1.0 if said else 0.0)
	var notch := SafeArea.insets(_frame, 48.0)
	_stamp.position = Vector2(notch.x, bar * screen.y + 22.0)
	_skip.offset_left = -notch.y - SKIP_WIDE
	_skip.offset_right = -notch.y


func _hear(before: float) -> void:
	for cue in CUES:
		if cue[0] > maxf(before, _heard) and cue[0] <= time:
			_sound(cue[1], cue[2])
	for bed in BEDS:
		var player: AudioStreamPlayer = $Beds.get_node(NodePath(bed[0]))
		if time >= bed[1] and time < bed[2]:
			if not player.playing:
				player.volume_db = bed[3]
				player.play()
		elif player.playing and not BEDS.any(func(other: Array) -> bool: return other[0] == bed[0] and time >= other[1] and time < other[2]):
			player.stop()
	for i in DRONE.size() - 1:
		if time >= DRONE[i].x and time < DRONE[i + 1].x:
			var loud := remap(time, DRONE[i].x, DRONE[i + 1].x, DRONE[i].y, DRONE[i + 1].y)
			# Only when it changed. Each new value costs the sound thread something.
			if absf($Beds/Drone.volume_db - loud) > 0.3:
				$Beds/Drone.volume_db = loud
	# The monitor, faster and faster, and then the long tone.
	var tone: AudioStreamPlayer = $Beds/Tone
	if time >= BEATS_FROM and time < HEART_STOPS:
		var due := _beat_count(time)
		if due > _beats:
			_sound("heart_beep", -14.0)
		_beats = due
	if time >= HEART_STOPS and time < TONE_ENDS:
		if not tone.playing:
			tone.play()
		tone.volume_db = lerpf(-14.0, -26.0, smoothstep(HEART_STOPS, HEART_STOPS + 6.0, time))
	elif tone.playing:
		tone.stop()


func _beat_count(t: float) -> int:
	var on := t - BEATS_FROM
	return int(on * 1.1 + 0.11 * on * on)


func _get_sound(sound: String) -> AudioStreamWAV:
	if not _sounds.has(sound):
		var file: AudioStreamWAV = load(sound if sound.begins_with("res://") else "res://assets/sounds/%s.wav" % sound)
		if file.loop_mode != AudioStreamWAV.LOOP_DISABLED:
			file = file.duplicate()
			file.loop_mode = AudioStreamWAV.LOOP_DISABLED
		_sounds[sound] = file
	return _sounds[sound]


func _sound(sound: String, loud: float) -> void:
	for player: AudioStreamPlayer in $Once.get_children():
		if not player.playing:
			player.stream = _get_sound(sound)
			player.volume_db = loud
			player.play()
			return


# ---------------------------------------------------------------- the shots
## A warm afternoon at bed 7. He bandages the arm, she holds the tray, and they look at each other.
func _on_the_ward(_since: float, t: float) -> void:
	_set_up(["Ward", "Stool", "Tray"], $Places/Day)
	_put($Places/Sets/Stool, Vector3(1.30, 0, -0.30))
	_stand(_teller, Vector3(0.36, 0, -0.30), PI / 2.0, "Treated", t)
	_stand($Places/Cast/Doctor, Vector3(1.28, 0, -0.30), -PI / 2.0, "Bandage", t)
	_stand($Places/Cast/Nurse, Vector3(0.84, 0, 0.42), PI, "Bed", t)
	_teller_parts(true)
	var left := _bone($Places/Cast/Nurse, "LeftHand")
	var right := _bone($Places/Cast/Nurse, "RightHand")
	_put($Places/Sets/Tray, (left.origin + right.origin) / 2.0 + Vector3(0, 0.05, -0.12))


func _title(since: float, _t: float) -> void:
	_black.show()
	_card.show()
	_card.modulate.a = smoothstep(0.35, 0.9, since) * smoothstep(3.2, 2.8, since)


## Down the hallway at a run.
func _rush(_since: float, t: float) -> void:
	var on := 3.4 + 3.6 * (t - 13.4)
	_set_up(["Hallway", "HallwayTubes", "Gurney"], $Places/Hallway)
	var at := Vector3(0, 0, on)
	_put($Places/Sets/Gurney, at)
	_stand($Places/Cast/Doctor, at + Vector3(0, 0, -0.49), 0.0, "Push", t)
	_stand($Places/Cast/Nurse, at + Vector3(0.70, 0, 0.62), 0.0, "Push", t + 0.17)
	_lie($Places/Cast/Case14, ON_GURNEY.translated(at), t)
	var sheet: MeshInstance3D = $Places/Sheet
	sheet.visible = true
	sheet.position = at
	_shade(sheet, "clock", t)
	_shade(sheet, "restless", smoothstep(18.4, 19.4, t))
	_camera.position.z += on
	# The tubes under the ceiling pass by, 3 m apart. Only the nearest ones light anything.
	for i in 3:
		var lamp: OmniLight3D = $Places/Hallway.get_child(i)
		var z := 0.5 + 3.0 * (roundf((on + 1.2 - 0.5) / 3.0) + i - 1.0)
		lamp.position = Vector3(0, 2.45, z)
		lamp.light_energy = 1.7 * smoothstep(4.6, 2.2, absf(z - on - 1.2)) * (0.35 + 0.65 * float(sin(t * 31.0 + z) > -0.7) if i == 2 else 1.0)


## Four shots, one after the other: he operates, it comes out, it runs into the drain, and it comes back for him.
func _operation(_since: float, t: float) -> void:
	_set_up(["Theatre", "TheatreLights"], $Places/Theatre)
	var on := t - 22.2
	# He does not wait for the shot of the floor: 9.2 to 12.4 is his struggle for the patient.
	var his := on if on < 9.0 else 9.0 if on < 13.0 else remap(on, 13.0, 17.0, 9.2, 12.4) if on < 17.0 else remap(on, 17.0, 21.2, 12.4, 16.0)
	_stand($Places/Cast/Operating, Vector3(-0.05 if on < 13.0 else -0.30, 0, -0.54), 0.0, "Table", his)
	if on < 9.0:
		_stand($Places/Cast/Nurse, Vector3(-0.48, 0, 0.78), PI, "Table", on)
	_lie($Places/Cast/Case14, ON_TABLE, t)
	var cloth: MeshInstance3D = $Places/Cloth
	cloth.visible = true
	_shade(cloth, "stained", smoothstep(5.0, 6.4, on))
	_shade(cloth, "clock", t)
	_shade(cloth, "restless", smoothstep(2.6, 4.6, on) * smoothstep(5.5, 5.1, on))
	# Up into the light, a moment to look round, and then over the edge and down.
	var out: MeshInstance3D = $Places/Escape
	out.visible = on > 5.0 and on < 13.0
	_shade(out, "head", 0.42 * smoothstep(5.2, 6.2, on) + 0.24 * smoothstep(7.6, 9.4, on) + 0.60 * smoothstep(9.4, 11.6, on))
	_shade(out, "tail", -0.2 + 0.55 * smoothstep(7.8, 9.6, on) + 0.85 * smoothstep(9.8, 12.4, on))
	# What comes back up is the growth that is still there.
	var growth: MeshInstance3D = $Places/Growth
	growth.visible = on > 12.9
	_shade(growth, "grown", 0.02 + 0.20 * smoothstep(13.0, 16.6, on) + 0.50 * smoothstep(16.6, 21.0, on))
	_shade(growth, "awake", 0.3 * smoothstep(14.0, 18.0, on))
	var veins := _part($Places/Cast/Operating, "Veins")
	veins.visible = on > 16.8
	_shade(veins, "grown", 1.05 * smoothstep(17.1, 20.6, on))
	_shade(veins, "beat", 0.25 + 0.25 * sin(t * 9.0))
	# The lamp holds on until it has him.
	var weak := smoothstep(16.4, 18.4, on)
	var flicker := 1.0 - weak * (0.35 + 0.35 * sin(t * 15.0) * sin(t * 6.3 + 1.0))
	flicker *= smoothstep(21.15, 20.75, on)
	var lamp: SpotLight3D = $Places/Theatre/Lamp
	lamp.light_energy = 9.0 * flicker
	$Places/Theatre/Fill.light_energy = 0.55 * flicker + 0.05
	$Places/Theatre/Glow.light_energy = 0.4 * smoothstep(14.0, 18.0, on) * (0.7 + 0.3 * sin(t * 5.0))
	$Places/Sets/TheatreLights.visible = flicker > 0.18
	var screen: MeshInstance3D = $Places/Heart
	screen.visible = flicker > 0.18
	_shade(screen, "sweep", fposmod(on * 4.0, 13.0))
	_shade(screen, "gap", lerpf(4.0, 1.7, smoothstep(0.0, 6.0, on)))
	_shade(screen, "flat_line", float(t >= HEART_STOPS))
	if on > 20.9:
		_black.show()


## In the dark a lamp goes on, and it is his.
func _other_jose(since: float, t: float) -> void:
	_set_up(["Theatre"], $Places/Dark)
	var jose: Node3D = $Places/Cast/Jose
	_stand(jose, Vector3(-0.05, 0, -0.95), 0.0, "Idle", t)
	_turn_bone(jose, "NeckTilt", Quaternion(Vector3.BACK, 0.42 * smoothstep(2.44, 2.60, since)))
	var growth: MeshInstance3D = $Places/Growth
	growth.visible = true
	_shade(growth, "grown", 0.44)
	_shade(growth, "awake", 0.5)
	var head := _bone(jose, "Head")
	var lamp: Node3D = $Places/Dark/Lamp
	var lit := float(since > 1.5) * (0.5 + 0.5 * float(since > 1.62))
	lamp.transform = Transform3D(head.basis * Basis(Vector3.UP, PI), head * Vector3(0.0, 0.168, 0.135)).orthonormalized()
	lamp.visible = lit > 0.0
	$Places/Dark/Lamp/Light.light_energy = 7.0 * lit
	$Places/Dark/Red.light_energy = 0.12 + 0.08 * sin(t * 5.0)


## She keeps the lantern up while the lights go out behind her.
func _alone(since: float, t: float) -> void:
	_set_up(["Ward", "Stool"], $Places/Night)
	_put($Places/Sets/Stool, Vector3(1.30, 0, -0.30))
	var nurse: Node3D = $Places/Cast/Nurse
	_stand(nurse, Vector3(1.05, 0, -1.9), PI, "Alone", since * 1.35)
	var hold := _bone(nurse, "RightHand") * Vector3(0.0, -0.095, 0.01) + Vector3(0.0, -0.01, 0.0)
	var out := smoothstep(6.78, 6.86, since)
	var lantern: Node3D = $Places/Sets/Lantern
	lantern.visible = true
	lantern.transform = Transform3D(Basis(Vector3.RIGHT, 0.10 * sin(t * 2.6)) * Basis(Vector3.BACK, 0.07 * sin(t * 1.9)), hold)
	var flame: Node3D = $Places/Night/Flame
	flame.position = hold + Vector3(0, -0.21, 0)
	var flicker := (0.92 + 0.08 * sin(t * 13.0) * sin(t * 7.7)) * (1.0 - 0.55 * smoothstep(5.2, 6.6, since) * (0.6 + 0.4 * sin(t * 21.0)))
	$Places/Night/Flame/Light.light_energy = 2.4 * flicker * (1.0 - out)
	flame.scale = Vector3.ONE * maxf(0.01, flicker * (1.0 - out))
	# From the far end to the one over her.
	for i in 3:
		var goes := 1.8 + 1.4 * i
		var on := 1.0 if since < goes else float(sin(since * 80.0) > 0.0) * 0.6 if since < goes + 0.22 else 0.0
		var tube: MeshInstance3D = $Places/Night.get_node("Tube%d" % i)
		tube.get_node("Light").light_energy = 1.25 * on
		(tube.material_override as StandardMaterial3D).albedo_color = Color(0.93, 1.0, 0.96).lerp(Color(0.10, 0.12, 0.12), 1.0 - on)
	# It comes over the floor to her.
	var growth: MeshInstance3D = $Places/WardGrowth
	growth.visible = true
	_shade(growth, "grown", 0.95 * smoothstep(3.6, 6.8, since))
	_shade(growth, "awake", 0.6)
	if out > 0.99:
		_black.visible = since > 7.05


## The same bed, the same picture. She smooths the sheet, and then she hears that somebody watches.
func _other_nurse(_since: float, t: float) -> void:
	_set_up(["Ward", "Stool"], $Places/Moon)
	var since := t - 54.4
	var stool: Node3D = $Places/Sets/Stool
	stool.transform = Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(1.42, 0.17, -1.15))
	var nurse: Node3D = $Places/Cast/NightNurse
	_stand(nurse, Vector3(0.86, 0, -0.10), -PI / 2.0, "Tend", minf(since, 4.05))
	var turned := smoothstep(4.15, 4.55, since)
	# It trembles, and it does not stop turning.
	var on := maxf(since - 4.55, 0.0)
	_turn_bone(nurse, "HeadTurn", Quaternion(Vector3.UP, (-1.35 - 0.05 * on) * turned + 0.012 * sin(t * 47.0) * minf(on * 3.0, 1.0)) * Quaternion(Vector3.RIGHT, (-0.62 - 0.07 * on) * turned))


## Two floors below, where the drains end.
func _below(since: float, t: float) -> void:
	_set_up(["Cellar"], $Places/Cellar)
	var stalker: Node3D = $Places/Cast/Stalker
	if since < 5.4:
		# Under the ceiling, head first. It comes nearer.
		var at := Vector3(0.05, 2.44, lerpf(-8.2, -5.4, smoothstep(2.0, 5.4, since)))
		_stand(stalker, at, 0.0, "Crawl" if since > 2.2 else "Cling", since * 0.8)
		stalker.transform = Transform3D(Basis(Vector3.BACK, PI), at)
	else:
		var u := (since - 5.4) / 1.4
		_stand(stalker, Vector3(0.05, 0.05, lerpf(-5.2, -2.45, u * u)), 0.0, "Strike", minf((since - 5.4) * 0.72, 0.53))
	# What drips from the pipe, and the pool under it.
	var pool: MeshInstance3D = $Places/Cellar/Pool
	pool.scale = Vector3.ONE * (0.9 + 0.35 * smoothstep(0.0, 6.0, since))
	for i in 2:
		var drop: MeshInstance3D = $Places/Cellar.get_node("Drop%d" % i)
		var falls := fposmod(since * 0.85 + 0.5 * i, 1.0)
		drop.position = Vector3(0.05, 1.95 - 1.95 * falls * falls, -4.2)
	$Places/Cellar/Light.light_energy = 6.0 * (0.8 + 0.2 * float(sin(t * 23.0) * sin(t * 7.0) > -0.5)) * (0.25 if since > 5.32 and since < 5.5 else 1.0)


func _nothing(_since: float, _t: float) -> void:
	_black.show()


## The sun is up. They come by, and drive on into it.
func _on_the_road(since: float, _t: float) -> void:
	_set_up(["Road"], $Places/Dawn)
	var ahead := _roll(40.0 - DRIVES * since)
	var eye := Vector3(-4.6, 1.18, ahead)
	# It turns with them, and then it stays with the sun.
	var after := CAR_AT + Vector3(0, 1.5, 0)
	var last := Vector3(0.3, 2.6, ahead - 60.0)
	var u := smoothstep(3.1, 5.2, since)
	var way := (after - eye).normalized().slerp((last - eye).normalized(), u)
	_look(eye, eye + way * 20.0, lerpf(40.0, 46.0, u))
	$Places/Dawn/Sky.position = eye
	$Places/Dawn/Sun.light_energy = 1.7


## They sleep. Under the bandage it is not over.
func _the_hand(since: float, t: float) -> void:
	_set_up(["Road"], $Places/Dawn)
	_roll(60.0 - DRIVES * since)
	var seat := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), CAR_AT + Vector3(-0.84, 0.47, 1.0))
	if ambulance:
		seat = _places.global_transform.affine_inverse() * ambulance.seat(_seat)
	_teller.visible = true
	_teller.transform = seat * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	_act(_teller, "Asleep", t)
	_teller_parts(false)
	var veins := _part(_teller, "Veins")
	_shade(veins, "grown", 1.05 * smoothstep(3.1, 5.6, since))
	_shade(veins, "beat", smoothstep(5.7, 5.8, since) * smoothstep(6.3, 5.9, since))
	# From the whole of him down to his left hand.
	var hand := _bone(_teller, "LeftMiddleProximal").origin
	var u := smoothstep(0.6, 3.4, since)
	var jolt := Vector3(0, 0.004 * sin(since * 15.0) + 0.003 * sin(since * 23.0), 0)
	_look((seat * Vector3(0.65, 0.98, -1.45)).lerp(hand + Vector3(0.44, 0.30, -0.24), u) + jolt, (seat * Vector3(-0.05, 0.86, 0.0)).lerp(hand + Vector3(0, 0.01, 0.0), u), lerpf(46.0, 27.0, u))
	$Places/Dawn/Sky.position = CAR_AT
	# Palms pass by between them and the sun.
	$Places/Dawn/Sun.light_energy = 1.1 + 0.35 * sin(since * 4.3) * sin(since * 1.7 + 1.0)


## The place on the road where the ambulance is. Returns where the middle of the road lies now.
func _roll(at: float) -> float:
	$Places/Sets/Road.position = Vector3(0, 0, -at)
	return -at


## On the road up here, or still where the ride ended, far away from the flashback. Everybody in it goes along.
func _drive_it(here: bool) -> void:
	if ambulance == null:
		return
	ambulance.global_transform = _places.global_transform * Transform3D(Basis(), CAR_AT) if here else _car_was
	ambulance.sound_like_a_ride(here and running)


# ---------------------------------------------------------------- how it is done
func _things() -> Array[Node3D]:
	var all: Array[Node3D] = []
	for group: Node in [$Places/Sets, $Places/Cast]:
		all.append_array(group.get_children())
	for one: Node in _places.get_children():
		if one != $Places/Sets and one != $Places/Cast:
			all.append(one)
	return all


func _set_up(pieces: Array, lamps: Node3D) -> void:
	for piece: String in pieces:
		($Places/Sets.get_node(piece) as Node3D).visible = true
	lamps.visible = true
	for lamp: Light3D in lamps.find_children("*", "Light3D", true, false):
		if lamp.is_in_group("throws_shadows") and lamp.shadow_enabled != Settings.shadows():
			lamp.shadow_enabled = Settings.shadows()


func _put(thing: Node3D, at: Vector3) -> void:
	thing.visible = true
	thing.transform = Transform3D(Basis(), at)


## The bodies move only when they are told to.
func _learn(one: Node3D) -> void:
	var player: AnimationPlayer = one.find_children("*", "AnimationPlayer", true, false)[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_players[one] = player
	_skeletons[one] = one.find_children("*", "Skeleton3D", true, false)[0]
	for mesh: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 1
		if one.has_meta("skins"):
			for i in one.get_meta("skins").size():
				mesh.set_surface_override_material(i, one.get_meta("skins")[i])
		elif mesh.name == "Veins":
			mesh.visible = false
			mesh.material_override = $Places/Escape.get_meta("vein")
		else:
			mesh.set_surface_override_material(0, SKIN)


func _stand(one: Node3D, at: Vector3, turn: float, take: String, when: float) -> void:
	one.visible = true
	one.transform = Transform3D(Basis(Vector3.UP, turn), at)
	_act(one, take, when)


func _lie(one: Node3D, at: Transform3D, when: float) -> void:
	one.visible = true
	one.transform = at
	_act(one, "Lie", when)


func _act(one: Node3D, take: String, when: float) -> void:
	var player: AnimationPlayer = _players[one]
	var long := player.get_animation(take).length
	if player.assigned_animation != take:
		player.play(take)
	# The short ones go round and round.
	player.seek(fposmod(when, long) if long < 7.0 else clampf(when, 0.0, long), true)


func _bone(one: Node3D, bone: String) -> Transform3D:
	var skeleton: Skeleton3D = _skeletons[one]
	return _places.global_transform.affine_inverse() * skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone))


func _turn_bone(one: Node3D, bone: String, by: Quaternion) -> void:
	var skeleton: Skeleton3D = _skeletons[one]
	skeleton.set_bone_pose_rotation(skeleton.find_bone(bone), by)


func _part(one: Node3D, part: String) -> MeshInstance3D:
	return one.find_children(part, "MeshInstance3D", true, false)[0]


func _teller_parts(on_the_ward: bool) -> void:
	_part(_teller, "Bandage").visible = on_the_ward or teller == "cruz"
	_part(_teller, "Stains").visible = not on_the_ward
	_part(_teller, "Today").visible = not on_the_ward
	_part(_teller, "Veins").visible = not on_the_ward
	_part(_teller, "Lids").visible = not on_the_ward


func _shade(thing: MeshInstance3D, what: String, value: float) -> void:
	(thing.material_override as ShaderMaterial).set_shader_parameter(what, value)
