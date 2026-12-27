class_name RescueAmbulance
extends StaticBody3D
## Pedro's ambulance outside the front doors, with its back to them. This body is the way in at the back. It takes the
## patients one by one, and then drives off through the south gate with everybody.

## Seconds from one side of the red light to the other.
const FLASHES := 0.42
const SEATS := 4
## The first ones get the bench.
const ON_BENCH := 2
const DRIVES_DARK := 0.35

signal wanted(player: Player)

@export var patients: Patients
@export var pedro: Pedro

var here := false
var driving := false

var _time := 0.0

@onready var _left: Node3D = $Beacons/Left
@onready var _right: Node3D = $Beacons/Right
@onready var _dome: OmniLight3D = $Dome
@onready var _engine: AudioStreamPlayer3D = $Engine
@onready var _horn: AudioStreamPlayer3D = $Horn
@onready var _siren: AudioStreamPlayer3D = $Siren


func _ready() -> void:
	var loop: AudioStreamWAV = _engine.stream.duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_engine.stream = loop
	_show_here(false)


## Heard through the boards, before anybody sees it.
func pull_up() -> void:
	_engine.play()
	_horn.play()


func stand_ready() -> void:
	_show_here(true)
	if not _engine.playing:
		_engine.play()


func get_prompt(_player: Player) -> String:
	return "" if driving or not here else "Get in" if patients.all_aboard() else "Not without the others"


func interact(player: Player) -> void:
	if driving or not here:
		return
	var left := patients.safe() - patients.aboard()
	if left > 0:
		player.hud.show_message("Not yet. %s still in there." % ("One patient is" if left == 1 else "%d patients are" % left))
	else:
		wanted.emit(player)


## On the bumper.
func step() -> Transform3D:
	return $Step.global_transform


func has_bench(number: int) -> bool:
	return number < ON_BENCH


func seat(number: int) -> Transform3D:
	return ($Seats.get_child(clampi(number, 0, SEATS - 1)) as Node3D).global_transform


## Where he sits, by his place in the squad. He looks out at the back.
func rides_at(number: int) -> Vector3:
	return ($Riders.get_child(clampi(number, 0, 2)) as Node3D).global_position


## Through the gate, faster and faster.
func drive(to: float, seconds: float) -> void:
	driving = true
	# Dark in the back, so that he sees what he leaves.
	_dome.light_energy = DRIVES_DARK
	_horn.play()
	_siren.play()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	tween.tween_property(self, "position:z", to, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_engine, "pitch_scale", 1.5, seconds)


## Later, on the road, without the siren. Or nothing at all.
func sound_like_a_ride(on: bool) -> void:
	_siren.stop()
	_horn.stop()
	if not on:
		_engine.stop()
	elif not _engine.playing:
		_engine.play()


func _physics_process(delta: float) -> void:
	_time = fmod(_time + delta, 2.0 * FLASHES)
	_left.visible = _time < FLASHES
	_right.visible = not _left.visible


func _show_here(on: bool) -> void:
	here = on
	visible = on
	set_physics_process(on)
	for shape: CollisionShape3D in find_children("*", "CollisionShape3D", true, false):
		shape.set_deferred("disabled", not on)
