class_name WardPatient
extends StaticBody3D
## One of the three who are still alive in the free ward, mission 16. He hides behind his bed. When it is quiet he walks behind
## Harry to the women's ward, on the very same way, sits down on a bed there and gives him what he has.

signal arrived

enum State { HIDES, FOLLOWS, SAFE }

const WALKS := 3.0
const HURRIES := 4.6
const STRIDE := 3.0
const TRAIL := 0.3
const TURNS := 8.0
const BLEND := 0.35
const SEAT := 0.0
const SKIN := preload("res://assets/characters/patient/body.tres")

## The player of this phone.
var player: Player
## Behind whom he walks: his phone.
var leads_him := 1
## So far behind him, in m: one after the other.
var keeps := 1.4
var state := State.HIDES
var ask := Callable()
var does := Callable()
## Where he sits in the end, and which way he looks.
var seat := Transform3D()
var goes_to_seat := false

var _trail: PackedVector3Array = []
var _moves: AnimationPlayer
var _shape := CollisionShape3D.new()


static func make(model: String, title: String, at: Vector3, facing: float) -> WardPatient:
	var one := WardPatient.new()
	one.name = title
	one.position = at
	one.rotation.y = facing
	one.collision_layer = LooseThings.REACH_LAYER
	one.collision_mask = 0
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.0
	one._shape.shape = capsule
	one._shape.position.y = 0.5
	one.add_child(one._shape)
	var body: Node3D = load("res://assets/characters/craben/%s.glb" % model).instantiate()
	body.rotation.y = PI
	one.add_child(body)
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 4
		mesh.set_surface_override_material(0, SKIN)
	one._moves = body.find_children("*", "AnimationPlayer", true, false)[0]
	for take in one._moves.get_animation_list():
		one._moves.get_animation(take).loop_mode = Animation.LOOP_LINEAR
	return one


func _ready() -> void:
	hide_again()


func get_prompt(_who: Player) -> String:
	return ask.call()


func interact(_who: Player) -> void:
	if ask.call():
		does.call()


func hide_again() -> void:
	state = State.HIDES
	_moves.speed_scale = 1.0
	_moves.play("Cower")
	_moves.seek(fmod(absf(position.x), 2.0), true)


func follow(who := 1) -> void:
	leads_him = who
	state = State.FOLLOWS
	goes_to_seat = false
	_trail.clear()
	(_shape.shape as CapsuleShape3D).height = 1.7
	_shape.position.y = 0.85
	_moves.play("Idle", BLEND)


func sit_down(at_once := false) -> void:
	state = State.SAFE
	global_transform = seat
	(_shape.shape as CapsuleShape3D).height = 1.3
	_shape.position.y = 0.65
	_moves.speed_scale = 1.0
	_moves.play("Sit", 0.0 if at_once else BLEND)


func _physics_process(delta: float) -> void:
	if state != State.FOLLOWS:
		return
	if goes_to_seat:
		_go_and_sit(delta)
		return
	var him := _leader()
	if him is Player and not player.is_on_floor() and not _trail.is_empty():
		_step(delta)
		return
	var his := him.global_position
	if _trail.is_empty() or _trail[-1].distance_to(his) > TRAIL:
		_trail.append(his)
	_step(delta)


## If he has left the match, the others look after him.
func _leader() -> Node3D:
	if not Network.in_match():
		return player
	var him := SharedWorld.who(leads_him)
	if him == null or him is Teammate and him.is_out():
		var all := Team.others().filter(func(mate: Teammate) -> bool: return not mate.is_out())
		return all[0] if all and player.is_down() else player
	return him


func _step(delta: float) -> void:
	var way := global_position.distance_to(_trail[0])
	for i in _trail.size() - 1:
		way += _trail[i].distance_to(_trail[i + 1])
	var speed := 0.0 if way < keeps else HURRIES if way > keeps + 2.6 else WALKS
	var left := speed * delta
	while left > 0.0 and not _trail.is_empty():
		var to := _trail[0] - global_position
		if to.length() > left:
			_go(to, left, delta)
			break
		left -= to.length()
		global_position = _trail[0]
		_trail.remove_at(0)
	_moves.play("Walk" if speed else "Idle", BLEND)
	_moves.speed_scale = speed / STRIDE if speed else 1.0


func _go(to: Vector3, far: float, delta: float) -> void:
	global_position += to.normalized() * far
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-TURNS * delta))


## He knows where his bed will be.
func _go_and_sit(delta: float) -> void:
	var to := (seat.origin - global_position) * Vector3(1, 0, 1)
	if to.length() < 0.4:
		sit_down()
		arrived.emit()
		return
	_go(to, WALKS * delta, delta)
	_moves.play("Walk", BLEND)
	_moves.speed_scale = WALKS / STRIDE
