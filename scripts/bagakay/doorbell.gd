class_name Doorbell
extends Node3D
## Ding, dong. It rings somewhere in Bagakay, all the time, and nobody knows where: always from another door, always out of
## his sight, and never where he goes to look. What it is stays open. The infected hear it too, and go there: that can help
## him, or bring them to him.

signal rang(at: Vector3)

## In co-op the host says where it rings.
const ORDERS := ["ring"]

const NEAR := preload("res://assets/bagakay/sounds/doorbell.wav")
const FAR := preload("res://assets/bagakay/sounds/doorbell_far.wav")
const BUS := &"SFX"
## Doors of all kinds, along every street.
const DOORS: Array[Vector3] = [Vector3(50, 1.4, 4.6), Vector3(46, 1.4, -4.8), Vector3(26.6, 1.4, -10), Vector3(26.6, 1.4, 20), Vector3(19, 1.4, 22), Vector3(12, 1.4, 5), Vector3(-6, 1.4, 5),
	Vector3(-19, 1.4, 12), Vector3(-19, 1.4, 24), Vector3(-27, 1.4, 22), Vector3(-27, 1.4, 9), Vector3(-46, 1.4, 5), Vector3(-50, 1.4, -5), Vector3(-27, 1.4, -5), Vector3(-44, 1.4, 29), Vector3(-30, 1.4, 37),
	Vector3(-10, 1.4, 37), Vector3(6, 1.4, 37), Vector3(28, 1.4, 37), Vector3(48, 1.4, 37), Vector3(36, 1.4, 29), Vector3(20, 1.4, -30), Vector3(-19, 1.4, -34), Vector3(52, 1.4, 20)]
## So far off it rings, in m, and so often, in s.
const FROM := 14.0
const TO := 40.0
const PAUSE := Vector2(34.0, 72.0)
## They hear it so far, in m.
const CALLS := 26.0

@export var player: Player

## The story has it now.
var is_silent := false
var rings := 0

var _until := 9.0
var _last := Vector3.INF
var _voice := AudioStreamPlayer3D.new()


func _ready() -> void:
	_voice.bus = BUS
	_voice.unit_size = 9.0
	_voice.max_distance = 90.0
	add_child(_voice)


func _physics_process(delta: float) -> void:
	if is_silent or player.frozen and not Network.in_match():
		return
	_until -= delta
	if _until <= 0.0:
		_until = randf_range(PAUSE.x, PAUSE.y)
		SharedWorld.agree(self, "ring", [_somewhere()])


## Now, and here.
func ring(at: Vector3, near := false, sound: AudioStream = null) -> void:
	rings += 1
	_last = at
	_voice.global_position = at
	_voice.stream = sound if sound else NEAR if near else FAR
	_voice.volume_db = 2.0 if near else 0.0
	_voice.play()
	for one: Hunter in get_tree().get_nodes_in_group("hunters"):
		if one is Infected:
			one.hear(at * Vector3(1, 0, 1), CALLS)
	rang.emit(at)


## Behind him rather than before him, and never the same door twice.
func _somewhere() -> Vector3:
	var ahead := -player.head.global_basis.z
	var best := DOORS[0]
	var most := -INF
	for at in DOORS:
		var to := at - player.global_position
		var far := to.length()
		var worth := randf() * 2.0 - (far - TO) * 0.2 * float(far > TO) - (FROM - far) * float(far < FROM) - 0.8 * maxf(0.0, ahead.dot(to.normalized()))
		if at == _last:
			worth -= 5.0
		if worth > most:
			most = worth
			best = at
	return best


func save_state() -> Dictionary:
	return {"rings": rings}


func load_state(state: Dictionary) -> void:
	rings = int(state.rings)
