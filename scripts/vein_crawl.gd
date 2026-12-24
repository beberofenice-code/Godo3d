class_name VeinCrawl
extends Node3D
## Mission 10, sheet 16: the central boiler answers, and the veins crawl out of the furnace over all catwalks. Soon they
## cut the straight way to the bulkhead door, and then only the north loop is left. Behind him the door slams.
## This node lies where the veins are nearest to him, for Heart and for the sound.

signal caught_player
signal escaped

enum State { ASLEEP, CRAWLING, SEALED }

const FLOOR := -4.0
## The veins creep over the spur in front of the furnace first, and then they are quick. In s, and in m along the way.
const WAITS := 1.0
const SPUR := 2.1
const CUTS_OFF := 4.5
const SPEED := 2.3
## The farthest point, where they meet on the north loop. UV.x 1 in assets/models/growth_crawl.res.
const FARTHEST := 20.0
## Their tips are thin: they hold him only this far behind the front.
const TIPS := 0.6
## So long he can stand in them.
const HOLDS_AFTER := 0.4
const HALF_WIDTH := 0.9
## East of this he is through the door.
const OUT := -9.3
## From, to, and how far along the way it starts.
const WAYS: Array[Array] = [
	[Vector2(-19, -6.1), Vector2(-19, -8.2), 0.0],
	[Vector2(-19, -8.2), Vector2(-9.9, -8.2), 2.1],
	[Vector2(-19, -8.2), Vector2(-26.8, -8.2), 2.1],
	[Vector2(-24.5, -8.2), Vector2(-24.5, -11.4), 7.6],
	[Vector2(-12.4, -8.2), Vector2(-12.4, -14.3), 8.7],
	[Vector2(-12.4, -14.3), Vector2(-16.9, -14.3), 14.8],
	[Vector2(-21.5, -14.3), Vector2(-16.9, -14.3), 14.9],
]
## The platform with the board and the generator. The veins spread over it from the neck.
const PLATFORM := Rect2(-28, -16, 6.5, 4.7)
const NECK := Vector2(-24.5, -11.4)
const NECK_AT := 10.8

## BoilerRoom gives it this.
var player: Player

@export var growth: ShaderMaterial
@export var mesh: MeshInstance3D

var state := State.ASLEEP
## How far they have come, in m along the way.
var front := 0.0

## In a quarantine shift the pump decides how far they get, and nothing is sealed.
var _creeping := false
var _time := 0.0
var _held := 0.0
var _buzz := 0.0

@onready var _roar: AudioStreamPlayer3D = $Roar
@onready var _slither: AudioStreamPlayer3D = $Slither


func _ready() -> void:
	add_to_group("threats")
	var sound: AudioStreamWAV = _slither.stream
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_end = int(sound.get_length() * sound.mix_rate)
	_show()


func start() -> void:
	state = State.CRAWLING
	_time = 0.0
	_held = 0.0
	front = 0.0
	_roar.play()
	_slither.play()
	Settings.buzz(400)
	_show()


## Back under the boiler.
func sleep() -> void:
	state = State.ASLEEP
	front = 0.0
	_slither.stop()
	_show()


## So far along their way, in m. 0: back under the boiler.
func creep_to(far: float) -> void:
	_creeping = far > 0.0
	if not _creeping:
		sleep()
		return
	if state != State.CRAWLING:
		state = State.CRAWLING
		_held = 0.0
		_roar.play()
		_slither.play()
	front = far


## They fill the room behind the door.
func seal() -> void:
	state = State.SEALED
	front = FARTHEST
	_slither.stop()
	_show()


## Not for a teammate who is far away, or out already.
func threat() -> float:
	return 1.0 if state == State.CRAWLING and is_in_there(player.global_position) else 0.0


## In the boiler room or in the corridor up to the door that slams.
static func is_in_there(at: Vector3) -> bool:
	return at.y < -2.0 and at.x <= OUT


func front_at(time: float) -> float:
	if time < CUTS_OFF:
		return SPUR * clampf(inverse_lerp(WAITS, CUTS_OFF, time), 0.0, 1.0)
	return minf(FARTHEST, SPUR + (time - CUTS_OFF) * SPEED)


## How far along their way a place lies, in m.
static func way_to(at: Vector3) -> float:
	var flat := Vector2(at.x, at.z)
	var least := INF
	if PLATFORM.has_point(flat):
		least = NECK_AT + flat.distance_to(NECK)
	for way in WAYS:
		var near := Geometry2D.get_closest_point_to_segment(flat, way[0], way[1])
		if near.distance_to(flat) < HALF_WIDTH:
			least = minf(least, way[2] + near.distance_to(way[0]))
	return least


func _physics_process(delta: float) -> void:
	if state != State.CRAWLING:
		return
	if not _creeping:
		_time += delta
		front = front_at(_time)
	_show()
	_follow()
	_buzz -= delta
	if _buzz <= 0.0:
		_buzz = 0.5
		Settings.buzz(40)
	var at := player.global_position
	# In a squad the door waits for the last one who can still run.
	if not _creeping and not _runs(player) and not Team.others().any(_runs) and (at.x > OUT or Team.others().any(func(mate: Teammate) -> bool: return not mate.is_down())):
		seal()
		escaped.emit()
		return
	_held = _held + delta if way_to(at) < front - TIPS and _runs(player) else 0.0
	if _held > HOLDS_AFTER:
		_held = 0.0
		if not Team.others() and not _creeping:
			_slither.stop()
			state = State.ASLEEP
		caught_player.emit()


func _runs(who: Node3D) -> bool:
	return is_in_there(who.global_position) and not (who.is_down() if Network.in_match() else false)


## To the place nearest to him that they have reached.
func _follow() -> void:
	var flat := Vector2(player.global_position.x, player.global_position.z)
	var best := Vector2(-19, -6.1)
	for way in WAYS:
		var length := (way[1] as Vector2).distance_to(way[0])
		var grown := clampf((front - way[2]) / length, 0.0, 1.0)
		if grown > 0.0:
			var near := Geometry2D.get_closest_point_to_segment(flat, way[0], (way[0] as Vector2).lerp(way[1], grown))
			if near.distance_to(flat) < best.distance_to(flat):
				best = near
	global_position = Vector3(best.x, FLOOR, best.y)


func _show() -> void:
	mesh.visible = state != State.ASLEEP
	growth.set_shader_parameter("grown", 1.05 * front / FARTHEST)
	growth.set_shader_parameter("awake", 0.9)
