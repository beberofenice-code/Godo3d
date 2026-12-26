class_name StairGate
extends Gate
## The gate to the third floor, sheet 01b. Its hinges squeal, and the night nurse comes to look, see scripts/greybox.gd.
## From the stairs behind it he can shut it again: holding USE for 1 s locks it. The key opens it again, from both sides.

signal locked

const HOLD := 1.0
const SWING_BACK := 0.6
## He stands at least this far behind it, clear of the leaf.
const BEHIND := 0.35
## How far he may move while he holds.
const REACH := 2.0
## Somebody this near to the doorway keeps it from shutting.
const IN_THE_WAY := 1.1

## The two flights up and the half landing between them, in world space. What counts is over the first step.
@export var stairs := AABB()
## Fills the doorway while the gate is open, so that he need not aim at the leaf. Only his hand finds it.
@export var doorway: CollisionShape3D

var _by: Player
var _held := 0.0

@onready var _squeal: AudioStreamPlayer3D = $Squeal
@onready var _lock_sound: AudioStreamPlayer3D = $LockSound


func _ready() -> void:
	super()
	_show_doorway()


func get_prompt(player: Player) -> String:
	if not is_open:
		return super(player)
	if _by:
		return "Keep holding"
	return "Hold to lock the gate" if _is_clear_of(player) else ""


func interact(player: Player) -> void:
	if not is_open:
		super(player)
	elif _by == null and _is_clear_of(player):
		if _is_blocked():
			player.hud.show_message("Too late. It is in the way.")
			return
		_by = player
		_held = 0.0
		if _tween:
			_tween.kill()


func open(at_once := false) -> void:
	super(at_once)
	_show_doorway()
	if not at_once:
		_squeal.play()


## This one locks.
func _is_free() -> bool:
	return false


## On the stairs, with the gate locked behind him.
func keeps_from(player: Player) -> bool:
	return not is_open and is_on_stairs(player)


func is_on_stairs(player: Player) -> bool:
	return stairs.has_point(player.global_position)


func _physics_process(delta: float) -> void:
	if _by == null:
		return
	var away := Vector2(_by.global_position.x - doorway.global_position.x, _by.global_position.z - global_position.z).length()
	if not Input.is_action_pressed("interact") or _by.frozen or away > REACH or not _is_clear_of(_by) or _is_blocked():
		_by = null
		_new_tween().tween_property(self, "rotation:y", _shut + deg_to_rad(open_degrees), SWING_BACK)
		return
	_held += delta
	rotation.y = _shut + deg_to_rad(open_degrees) * (1.0 - smoothstep(0.0, HOLD, _held))
	if _held >= HOLD:
		_lock()


func take_open(now: bool) -> void:
	if now:
		open()
		return
	_by = null
	_new_tween().tween_property(self, "rotation:y", _shut, 0.3)
	is_open = false
	_show_doorway()
	_lock_sound.play()
	locked.emit()


func _lock() -> void:
	rotation.y = _shut
	is_open = false
	_show_doorway()
	_lock_sound.play()
	_by.hud.show_message("Locked.")
	_by = null
	locked.emit()


func _is_clear_of(player: Player) -> bool:
	return is_on_stairs(player) and player.global_position.z < global_position.z - BEHIND


func _is_blocked() -> bool:
	return get_tree().get_nodes_in_group("threats").any(func(threat: Node3D) -> bool:
		return threat.global_position.distance_to(doorway.global_position * Vector3(1, 0, 1) + Vector3.UP * global_position.y) < IN_THE_WAY)


func _show_doorway() -> void:
	doorway.set_deferred("disabled", not is_open)
