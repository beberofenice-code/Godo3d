class_name Patient
extends StaticBody3D
## One of the four of the midnight run. Somebody has left them all over the hospital, tied up. Hold INTERACT to free one.
## Once nobody looks, he goes down to the lobby by himself and waits there. In the ending he walks behind whoever fetches
## him, on the very same way, and climbs into the ambulance. scripts/patients.gd knows them all.

enum State {BOUND, FREE, WAITING, FOLLOWING, BOARDING, ABOARD}

const FREES_IN := 2.5
## He may let go and go on later, but not walk off.
const REACH := 2.6
const BUZZ_EVERY := 0.25
## Behind him, in m, and how fast on bare feet, in m/s. He hurries when he falls behind.
const KEEPS := 1.4
const WALKS := 3.3
const HURRIES := 4.2
const FAR_BEHIND := 4.0
## What the walk in patient.glb is made for.
const STRIDE := 3.0
const TRAIL := 0.3
const TURNS := 8.0
const CLIMBS_IN := 0.8
const BLEND := 0.35
const LOW := 1.0
const TALL := 1.75
const KNOCKS_EVERY := 6.0
const HEARS_KNOCKS := 9.0
const DRAWER_OPENS := deg_to_rad(-115.0)
const MATERIAL := preload("res://assets/characters/patient/body.tres")

## For the save, and what stands on their wristband.
@export var id := ""
@export var title := ""
@export var model: PackedScene
## The animation while he is tied up, and which lamps shine on him there.
@export var tied := "Cower"
@export_flags_3d_render var layers := 1
@export var prompt := "Hold to untie"
@export_multiline var asks := ""
@export_multiline var thanks := ""
@export_multiline var waits := ""
## Where he waits in the lobby.
@export var lobby_at := Vector3.ZERO
@export var lobby_turn := -PI / 2.0
## In the wall of the morgue: he lies behind this door, and knocks. It swings open, and he stands before it.
@export var drawer: Node3D

var state := State.BOUND
## 0 to 1.
var loosened := 0.0
var by: Player
## The network id of who leads him. 0: nobody.
var leader := 0

var _patients: Patients
var _place: Transform3D
var _trail: PackedVector3Array = []
var _buzz := 0.0
var _asked := false
var _knocks_in := 2.0
var _has_knocked := false
var _body: Node3D
var _animations: AnimationPlayer
var _meshes: Array[MeshInstance3D] = []
var _car: RescueAmbulance
var _seat := 0
var _climbs := 0.0
var _climbs_from := Transform3D()

@onready var _shape: CapsuleShape3D = $Collision.shape


func _ready() -> void:
	_patients = get_parent()
	_place = global_transform
	_body = model.instantiate()
	_body.rotation.y = PI
	add_child(_body)
	for mesh: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		mesh.set_surface_override_material(0, MATERIAL)
		_meshes.append(mesh)
	_animations = _body.find_children("*", "AnimationPlayer", true, false)[0]
	for take in _animations.get_animation_list():
		_animations.get_animation(take).loop_mode = Animation.LOOP_LINEAR
	_animations.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	_show_bound()


func short_name() -> String:
	return title.get_slice(" ", 1)


func is_safe() -> bool:
	return state != State.BOUND


func get_prompt(player: Player) -> String:
	match state:
		State.BOUND:
			return "Keep holding  /  %d %%" % int(100.0 * loosened) if by else prompt
		State.WAITING:
			return "Take %s with you" % short_name() if _patients.evacuating and _patients.led_by(player) == null else "Talk to %s" % short_name()
		State.FOLLOWING:
			return "Take %s with you" % short_name() if _is_left_alone() and _patients.led_by(player) == null else ""
		State.FREE:
			return "Talk to %s" % short_name()
	return ""


func interact(player: Player) -> void:
	match state:
		State.BOUND:
			by = player
			if not _asked:
				_asked = true
				_say(player, asks)
			Sounds.on(self, "cloth")
		State.FREE:
			_say(player, thanks)
		State.WAITING, State.FOLLOWING:
			if state == State.FOLLOWING and not _is_left_alone():
				return
			var other := _patients.led_by(player)
			if not _patients.evacuating:
				_say(player, waits)
			elif other:
				player.hud.show_message("One at a time. Bring %s to the ambulance first." % other.short_name())
			else:
				SharedWorld.order(_patients, "follow", [id, Network.it.my_id() if Network.in_match() else 1])


func _physics_process(delta: float) -> void:
	if by:
		_untie(delta)
	match state:
		State.BOUND:
			if drawer:
				_knock(delta)
		State.FOLLOWING:
			_walk_behind(delta)
		State.BOARDING:
			_climb_in(delta)
		State.ABOARD:
			global_transform = _car.seat(_seat)


## On every phone, as all of the following. He gets up.
func set_free(player: Player) -> void:
	if state != State.BOUND:
		return
	state = State.FREE
	by = null
	loosened = 1.0
	_open_drawer(false)
	global_position.y = floorf(_place.origin.y / 4.0 + 0.5) * 4.0
	if tied == "Sit":
		# Off the edge of the bed.
		global_position -= global_basis.z * 0.55
	_stand(true)
	_animations.play("Idle", BLEND)
	Sounds.on(self, "cloth")
	if player:
		_say(player, thanks)


## Down in the lobby, against the wall.
func wait_in_lobby() -> void:
	state = State.WAITING
	by = null
	leader = 0
	loosened = 1.0
	_open_drawer(true)
	_trail.clear()
	global_transform = Transform3D(Basis(Vector3.UP, lobby_turn), lobby_at)
	_light_with(1)
	_stand(false)
	_animations.play("Cower")
	# Not all of them breathe as one.
	_animations.seek(fmod(absf(lobby_at.z), 3.0), true)


func walk_behind(whom: int) -> void:
	state = State.FOLLOWING
	leader = whom
	_trail.clear()
	_stand(true)
	# Lobby, and the open.
	_light_with(1 | 2048)
	_animations.play("Idle", BLEND)


func climb_into(car: RescueAmbulance, seat: int) -> void:
	state = State.BOARDING
	leader = 0
	_car = car
	_seat = seat
	_climbs = 0.0
	$Collision.set_deferred("disabled", true)
	Sounds.on(self, "cloth")


func sits_on() -> int:
	return _seat if state == State.ABOARD else -1


## The clip after the ride shows one of them from near, and he has to sit on the bench for that.
func change_to(seat: int) -> void:
	_seat = seat
	global_transform = _car.seat(_seat)
	_animations.play("Sit" if _car.has_bench(_seat) else "Cower")


## As at the beginning, for a level without them in its save.
func _show_bound() -> void:
	_light_with(layers)
	_stand(false)
	_animations.play(tied)
	if drawer:
		_body.visible = false
		drawer.visible = false
		$Collision.global_position = drawer.global_position


func _untie(delta: float) -> void:
	if not Input.is_action_pressed("interact") or by.frozen or by.global_position.distance_to(global_position) > REACH:
		by = null
		return
	loosened = minf(1.0, loosened + delta / FREES_IN)
	_buzz -= delta
	if _buzz <= 0.0:
		_buzz = BUZZ_EVERY
		Settings.buzz(20)
	if loosened == 1.0:
		SharedWorld.order(_patients, "freed", [id, Network.it.my_id() if Network.in_match() else 1])


## Exactly where the other one has walked. So he needs no way of his own round the desk and through the turnstile.
func _walk_behind(delta: float) -> void:
	var ahead := SharedWorld.who(leader) if Network.in_match() else _patients.player
	if ahead == null:
		_animations.play("Idle", BLEND)
		return
	var his := Vector3(ahead.global_position.x, 0.02, ahead.global_position.z)
	if _trail.is_empty() or _trail[-1].distance_to(his) > TRAIL:
		_trail.append(his)
	var way := global_position.distance_to(_trail[0])
	for i in _trail.size() - 1:
		way += _trail[i].distance_to(_trail[i + 1])
	var speed := 0.0 if way < KEEPS else HURRIES if way > FAR_BEHIND else WALKS
	var left := speed * delta
	while left > 0.0 and _trail:
		var to := _trail[0] - global_position
		if to.length() > left:
			global_position += to.normalized() * left
			rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-TURNS * delta))
			break
		left -= to.length()
		global_position = _trail[0]
		_trail.remove_at(0)
	_animations.play("Walk" if speed else "Idle", BLEND)
	_animations.speed_scale = speed / STRIDE if speed else 1.0


## The last steps to the bumper, up over it, and onto his seat.
func _climb_in(delta: float) -> void:
	var step := _car.step()
	if _climbs == 0.0:
		var to := step.origin * Vector3(1, 0, 1) + Vector3.UP * 0.02 - global_position
		if to.length() > WALKS * delta:
			global_position += to.normalized() * WALKS * delta
			rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-TURNS * delta))
			_animations.play("Walk", BLEND)
			_animations.speed_scale = WALKS / STRIDE
			return
		_climbs_from = global_transform
	_climbs = minf(1.0, _climbs + delta / CLIMBS_IN)
	var seat := _car.seat(_seat)
	global_position = _climbs_from.origin.lerp(seat.origin, smoothstep(0.0, 1.0, _climbs)) + Vector3.UP * 0.35 * sin(PI * _climbs)
	rotation.y = lerp_angle(_climbs_from.basis.get_euler().y, seat.basis.get_euler().y, _climbs)
	if _climbs == 1.0:
		state = State.ABOARD
		_animations.speed_scale = 1.0
		_animations.play("Sit" if _car.has_bench(_seat) else "Cower", BLEND)


## Whoever led him is down, or gone.
func _is_left_alone() -> bool:
	if not Network.in_match() or leader == Network.it.my_id():
		return false
	var mate := SharedWorld.who(leader) as Teammate
	return mate == null or mate.is_down()


func _say(player: Player, line: String) -> void:
	player.hud.show_subtitle("%s: %s" % [short_name(), line])


func _stand(on: bool) -> void:
	_shape.height = TALL if on else LOW
	$Collision.position = Vector3.ZERO
	$Collision.position.y = _shape.height / 2.0


func _knock(delta: float) -> void:
	var player := _patients.player
	if by or player.frozen or player.global_position.distance_to(_place.origin) > HEARS_KNOCKS or absf(player.global_position.y - _place.origin.y) > 2.0:
		return
	_knocks_in -= delta
	if _knocks_in > 0.0:
		return
	_knocks_in = KNOCKS_EVERY
	Sounds.at(drawer, "drawer_knock")
	if not _has_knocked and player.hud.is_silent():
		_has_knocked = true
		player.hud.show_message("Three knocks, from inside the wall of drawers.")


func _open_drawer(at_once: bool) -> void:
	if drawer == null:
		return
	_body.visible = true
	drawer.visible = true
	var door: Node3D = drawer.get_node("Door")
	if at_once:
		door.rotation.y = DRAWER_OPENS
		return
	Sounds.at(drawer, "door_open")
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(door, "rotation:y", DRAWER_OPENS, 0.7)


func _light_with(with: int) -> void:
	for mesh in _meshes:
		mesh.layers = with
