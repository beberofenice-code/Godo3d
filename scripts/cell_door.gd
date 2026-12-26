class_name CellDoor
extends AnimatableBody3D
## The riveted door of the padded cell. Opens from the corridor, swings out, and shuts by itself. Inside there is no
## handle: he has to reach out through the tray slot and draw the bolt, holding on for 3 s, with his back to the room.

signal shut
## Halfway through drawing the bolt.
signal back_turned

const ORDERS := ["open_by_mate"]

const OPEN := deg_to_rad(105.0)
const SWING := 1.1
const SLAM := 0.7
## How long it stands open when he does not go through. When he does, it shuts at once.
const WAIT := 4.0
const HOLD := 3.0
const BEND := 0.35
## Its hinge is the origin, and it is 1.1 m wide. Nearer than this he is in its way.
const SWEEP := 1.55
## How far he steps back when it opens toward him.
const CLEAR := 1.6
## Where the slot is, from the hinge, and how near he has to aim.
const SLOT := Vector3(0.55, 0.57, 0.0)
const AIM := 0.42
## Where he kneels, from the hinge.
const KNEEL := Vector3(0.55, 0.0, 0.62)

var is_open := false

var _since := 0.0
var _busy := false
var _opened_inside := false
## Whoever opened it last.
var _player: Node3D
var _tween: Tween

@onready var _bolt: Node3D = $Bolt
@onready var _bolt_x := _bolt.position.x
@onready var _slam: AudioStreamPlayer3D = $Slam
@onready var _draw_bolt: AudioStreamPlayer3D = $DrawBolt


func get_prompt(player: Player) -> String:
	if is_open or _busy:
		return ""
	if not is_inside(player):
		return "Open the steel door"
	return "Hold: reach out through the tray slot" if _aims_at_slot(player) else "Steel door"


func interact(player: Player) -> void:
	if is_open or _busy:
		return
	if not is_inside(player):
		_player = player
		_draw_bolt.play()
		var at := player.global_position - global_position
		at.y = 0.0
		if at.length() < SWEEP:
			# It opens toward him.
			_busy = true
			await player.step_back(Vector3(global_position.x + clampf(at.x, 0.45, 0.9), player.global_position.y, global_position.z - CLEAR), 0.5)
			_busy = false
		_open_for_all()
	elif _aims_at_slot(player):
		_player = player
		_reach(player)
	else:
		player.hud.show_message("No handle on this side. Only the tray slot, down low.")


## South of the door.
func is_inside(who: Node3D) -> bool:
	return who.global_position.z > global_position.z


func open() -> void:
	is_open = true
	_since = 0.0
	_opened_inside = is_inside(_player)
	_bolt.position.x = _bolt_x - 0.12
	_swing(OPEN, SWING)


func _open_for_all() -> void:
	open()
	if Network.in_match():
		SharedWorld.tell(self, "open_by_mate", [Network.it.my_id()])


## In co-op a teammate opens it.
func open_by_mate(id: int) -> void:
	if is_open or _busy or SharedWorld.who(id) == null:
		return
	_player = SharedWorld.who(id)
	_draw_bolt.play()
	open()


func _is_near(who: Node3D, z: float) -> bool:
	var from := who.global_position - global_position
	# Behind the open leaf it swings away from him, and only shutting it lets him out.
	return Vector2(from.x, from.z).length() < SWEEP and from.z < z and atan2(-from.z, from.x) <= rotation.y


## In a squad it hits nobody.
func _in_the_way(z: float) -> bool:
	return _is_near(_player, z) or Network.in_match() and _is_near(SharedWorld.it.player, z) \
			or Team.others().any(func(mate: Teammate) -> bool: return _is_near(mate, z))


func _physics_process(delta: float) -> void:
	if not is_open or _busy or (_tween and _tween.is_running()):
		return
	_since += delta
	if not is_instance_valid(_player):
		# A teammate who has left the match.
		_player = SharedWorld.it.player
	# In the doorway or in the leaf's way.
	if _in_the_way(0.45) or (is_inside(_player) == _opened_inside and _since < WAIT):
		return
	_close()


func _close() -> void:
	_busy = true
	_swing(0.0, SLAM)
	while _tween.is_running():
		await get_tree().physics_frame
		if not is_instance_valid(_player) or _in_the_way(0.4):
			# He stepped back into its way.
			_busy = false
			open()
			return
	is_open = false
	_busy = false
	_bolt.position.x = _bolt_x
	_slam.play()
	shut.emit()


func _reach(player: Player) -> void:
	_busy = true
	await player.bend(global_position + KNEEL, 0.0, 0.3, 0.95, BEND)
	var held := 0.0
	var turned := false
	while held < HOLD and Input.is_action_pressed("interact"):
		player.hud.show_prompt("Keep holding" + " .".repeat(1 + int(held)))
		await get_tree().physics_frame
		held += get_physics_process_delta_time()
		_bolt.position.x = _bolt_x - 0.12 * held / HOLD
		if held > HOLD / 2.0 and not turned:
			turned = true
			back_turned.emit()
	var drawn := held >= HOLD
	if drawn:
		_draw_bolt.play()
		_open_for_all()
	else:
		_bolt.position.x = _bolt_x
	await player.straighten(BEND)
	_busy = false


func _aims_at_slot(player: Player) -> bool:
	if not player.ray.is_colliding():
		return false
	var at := to_local(player.ray.get_collision_point())
	return Vector2(at.x - SLOT.x, at.y - SLOT.y).length() < AIM


func _swing(to: float, seconds: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	_tween.set_ease(Tween.EASE_IN if to == 0.0 else Tween.EASE_IN_OUT)
	_tween.tween_property(self, "rotation:y", to, seconds)
