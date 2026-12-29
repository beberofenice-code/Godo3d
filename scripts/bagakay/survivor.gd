class_name Survivor
extends StaticBody3D
## Somebody who is still alive in Bagakay. They sit behind a shut door until he has spoken to them, and when the bell of the
## church rings they come running and sit down in a pew.

signal arrived

enum State { HIDES, STANDS, RUNS, SAFE, GONE }

const RUNS := 3.9
const PACE := 3.0
const TURNS := 8.0
const BLEND := 0.3
const SKIN := preload("res://assets/characters/bagakay/body.tres")
const PEOPLE := "res://assets/characters/bagakay/%s.glb"

var state := State.HIDES
var ask := Callable()
var does := Callable()
var seat := Transform3D()

var _way: PackedVector3Array = []
var _moves: AnimationPlayer
var _shape := CollisionShape3D.new()
var _faces: Node3D


static func make(model: String, title: String, at: Vector3, facing: float) -> Survivor:
	var one := Survivor.new()
	one.name = title
	one.position = at
	one.rotation.y = facing
	one.collision_layer = LooseThings.REACH_LAYER
	one.collision_mask = 0
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.1
	one._shape.shape = capsule
	one._shape.position.y = 0.55
	one.add_child(one._shape)
	var body: Node3D = load(PEOPLE % model).instantiate()
	body.rotation.y = PI
	one.add_child(body)
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 4
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.visibility_range_end = 50.0
		mesh.set_surface_override_material(0, SKIN)
	one._moves = body.find_children("*", "AnimationPlayer", true, false)[0]
	for take in one._moves.get_animation_list():
		one._moves.get_animation(take).loop_mode = Animation.LOOP_LINEAR
	return one


func _ready() -> void:
	_moves.play("Cower")
	_moves.seek(fmod(absf(position.x), 2.0), true)


func get_prompt(_who: Player) -> String:
	return ask.call() if ask.is_valid() else ""


func interact(_who: Player) -> void:
	if get_prompt(_who):
		does.call()


func _tall(high: float) -> void:
	(_shape.shape as CapsuleShape3D).height = high
	_shape.position.y = high / 2.0


## Up, and turned to him.
func stand_up(to: Node3D = null) -> void:
	if state == State.SAFE:
		# Out of the bench.
		global_position = seat.origin - seat.basis.z * 0.42
	state = State.STANDS
	_faces = to
	_tall(1.7)
	_moves.play("Idle", BLEND)


## The carpenter holds his arm out.
func show_arm() -> void:
	if state == State.STANDS and _moves.current_animation != "Shows":
		_moves.play("Shows", BLEND)


func run_along(way: PackedVector3Array) -> void:
	state = State.RUNS
	visible = true
	_way = way
	_tall(1.7)
	_moves.play("Walk", BLEND)
	_moves.speed_scale = RUNS / PACE


func sit_down(at_once := false) -> void:
	state = State.SAFE
	visible = true
	global_transform = seat
	_tall(1.3)
	_moves.speed_scale = 1.0
	_moves.play("Sit", 0.0 if at_once else BLEND)


## On the way, where nobody sees it.
func be_gone() -> void:
	state = State.GONE
	visible = false
	collision_layer = 0


func _physics_process(delta: float) -> void:
	if state == State.STANDS and _faces:
		_turn(_faces.global_position - global_position, delta)
	if state != State.RUNS:
		return
	var left := RUNS * delta
	while left > 0.0 and not _way.is_empty():
		var to := _way[0] - global_position
		if to.length() > left:
			global_position += to.normalized() * left
			_turn(to, delta)
			return
		left -= to.length()
		global_position = _way[0]
		_way.remove_at(0)
	if _way.is_empty():
		collision_layer = LooseThings.REACH_LAYER
		sit_down()
		arrived.emit()


func _turn(to: Vector3, delta: float) -> void:
	if Vector2(to.x, to.z).length() > 0.02:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-TURNS * delta))
