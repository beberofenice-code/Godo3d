class_name NightDriver
extends Overgrown
## Mission 24: he sat at the wheel when it began, and has grown into his jeepney. He cannot come, but his arms reach far. As
## long as he bends over his black he hardly feels a thing. Then he blows the horn: he rears up, and all of it is open. The
## horn also calls those who are near.

signal horn_blown

const BENDS_FOR := 4.2
const OPEN_FOR := 3.6
const SHUT_TAKES := 0.25
const OPEN_HURTS := 2.0
const SLAMS_FROM := 3.7
const SLAM_EVERY := 1.7
const SLAM_WIDE := 1.5
## He cannot look behind himself, in rad.
const TURNS_TO := 1.7
const WAKES := 1.6

var is_open := false

var _until := 0.0
var _until_slam := 0.0
var _slams := false
var _seat := Transform3D()


func _init() -> void:
	super()
	life = 24.0


func first_hit() -> String:
	return "He hardly feels it while he bends over. Wait until he blows the horn."


## at: in the hood. Its -z is the front.
func rise_from(at: Transform3D) -> void:
	_seat = at
	is_open = false
	_until = WAKES
	begin_again(at.origin, at.basis.get_euler().y)
	Sounds.at(self, "big_roars", Vector3.UP * 1.9, 3.0, 60.0)


func is_swaying() -> bool:
	return false


func hurt(much: float, from: Vector3) -> bool:
	if puppet:
		return super(much, from)
	if not is_open and much < life:
		much *= SHUT_TAKES
	elif much < BIG_FROM:
		# What halves the small ones on the other large one counts here too, but he is open.
		much *= OPEN_HURTS
	var did := super(much, from)
	velocity = Vector3.ZERO
	return did


func _physics_process(delta: float) -> void:
	if dead or away or _seat == Transform3D():
		super(delta)
		return
	_flare = move_toward(_flare, 0.0, 1.6 * delta)
	if _cracks_for > 0.0:
		_wear_crack(delta)
	global_position = _seat.origin
	velocity = Vector3.ZERO
	if puppet:
		_animations.speed_scale = _shown_speed
		if is_open:
			_flare = maxf(_flare, 0.7)
		_place_parts(delta)
		return
	_go_to_nearest(delta)
	if shocked > 0.0:
		shocked -= delta
		_animations.speed_scale = 0.0
		_place_parts(delta)
		return
	_animations.speed_scale = 1.0
	_turn(delta)
	_until -= delta
	_until_slam -= delta
	if is_open:
		_flare = maxf(_flare, 0.7)
	if _slams:
		_slam()
	elif _until <= 0.0:
		_change()
	elif not is_open and _until_slam <= 0.0 and _is_near():
		_slams = true
		_threw = false
		_animations.play(strike, 0.1)
		_grab.play()
	elif not is_open and _animations.current_animation != "Dazed":
		_animations.play("Dazed", 0.3)
	_place_parts(delta)


func _turn(delta: float) -> void:
	var to := player.global_position - global_position
	var front := _seat.basis.get_euler().y
	var off := clampf(wrapf(atan2(-to.x, -to.z) - front, -PI, PI), -TURNS_TO, TURNS_TO)
	rotation.y = lerp_angle(rotation.y, front + off, 1.0 - exp(-3.0 * delta))


func _is_near() -> bool:
	return not player.is_away() and not player.is_floored() and _flat_distance(player.global_position) < SLAMS_FROM and _angle_to(player.global_position) < SLAM_WIDE


func _slam() -> void:
	var at := _animations.current_animation_position if _animations.current_animation == strike else INF
	if at >= blow_start and at <= blow_end and not _threw and _is_near():
		_threw = true
		player.throw_down(global_position)
	elif at == INF:
		_slams = false
		_until_slam = SLAM_EVERY


func _change() -> void:
	is_open = not is_open
	_until = OPEN_FOR if is_open else BENDS_FOR
	if is_open:
		_animations.play("Warns", 0.15)
		_blow_horn()


func _blow_horn() -> void:
	Sounds.at(self, "jeep_horn", Vector3.UP, 6.0, 70.0)
	Settings.buzz(60)
	horn_blown.emit()


# ---------------------------------------------------------------- co-op

## He looks at whoever is nearest: then the phone of that one has him.
var _until_turn := 0.0


func _go_to_nearest(delta: float) -> void:
	_until_turn -= delta
	if _until_turn > 0.0 or _slams or shocked > 0.0 or not Network.in_match():
		return
	_until_turn = 0.8
	var least := INF if player.is_down() else global_position.distance_to(player.global_position) - 0.8
	var to: Teammate
	for mate in Team.others():
		var far := global_position.distance_to(mate.global_position)
		if far < least and not mate.is_down() and not mate.is_out():
			least = far
			to = mate
	if to:
		SharedHunters.it.pass_to(self, to.peer)


## Nobody takes him away by being seen.
func _notice() -> void:
	pass


func lets_go(_far: float) -> bool:
	return false


func is_resting() -> bool:
	return false


func _pose() -> int:
	return maxi(1, POSES.find(String(_animations.current_animation)))


## He is open as long as he rears up.
func _begin_shown(title: String) -> void:
	_animations.play(title, 0.15)
	if title == strike:
		_grab.play()
	var was := is_open
	is_open = title == "Warns"
	if is_open and not was:
		_blow_horn()


func hand_over() -> Dictionary:
	return super().merged({"until": _until, "open": is_open})


func take_over(from: Dictionary) -> void:
	super(from)
	_slams = false
	_until = from.get("until", BENDS_FOR)
	is_open = from.get("open", false)
	_animations.speed_scale = 1.0
	_animations.play("Warns" if is_open else "Dazed", 0.2)
