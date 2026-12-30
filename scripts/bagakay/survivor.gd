class_name Survivor
extends StaticBody3D
## Somebody who is still alive in Bagakay. They sit behind a shut door until he has spoken to them, and when the bell of the
## church rings they come running and sit down in a pew.

signal arrived
## Somebody speaks to them, see Bagakay.speaks_to().
signal interacted(who: Player)

enum State { HIDES, STANDS, RUNS, SAFE, GONE, HANGS, FOLLOWS }

const RUNS := 3.9
const PACE := 3.0
## Behind somebody: how near, how fast, how fast when far behind, and how often the way is looked for, in s.
const KEEPS := 2.2
const FOLLOWS := 3.4
const CATCHES_UP := 5.6
const LOOKS_EVERY := 0.35
## So far behind there is no way: then there again, where nobody looks, in m.
const LOST := 45.0
const TURNS := 8.0
const BLEND := 0.3
const SKIN := preload("res://assets/characters/bagakay/body.tres")
const PEOPLE := "res://assets/characters/bagakay/%s.glb"

var state := State.HIDES
var ask := Callable()
var does := Callable()
var seat := Transform3D()
## Sits down where it is, as long as this is true: only while following.
var is_afraid := false

var _way: PackedVector3Array = []
var _moves: AnimationPlayer
var _shape := CollisionShape3D.new()
var _faces: Node3D
var _stands_after: Node3D
var _until_look := 0.0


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


func interact(who: Player) -> void:
	if get_prompt(who):
		interacted.emit(who)


func _tall(high: float) -> void:
	(_shape.shape as CapsuleShape3D).height = high
	_shape.position.y = high / 2.0


## Up, and turned to him.
func stand_up(to: Node3D = null) -> void:
	if state == State.SAFE:
		# Out of the bench.
		global_position = seat.origin - seat.basis.z * 0.42
	state = State.STANDS
	_moves.speed_scale = 1.0
	_faces = to
	_tall(1.7)
	_moves.play("Idle", BLEND)


## It cowers where it stands, as long as one of them is beside it.
func set_afraid(on: bool) -> void:
	if state == State.STANDS:
		_play_at("Cower" if on else "Idle", 1.0)


## Pulled together on the ground, or on a floor.
func cower_at(at: Vector3, facing: float) -> void:
	state = State.HIDES
	visible = true
	global_position = at
	rotation.y = facing
	_tall(1.1)
	collision_layer = LooseThings.REACH_LAYER
	_moves.speed_scale = 1.0
	_moves.play("Cower")


## In the jeepney, which drives: it sits still in it.
func ride(place: Transform3D) -> void:
	state = State.SAFE
	visible = true
	collision_layer = 0
	transform = place
	_moves.speed_scale = 1.0
	_moves.play("Sit")


## In the nest.
func hang() -> void:
	state = State.HANGS
	visible = true
	_moves.play("Hangs")


## Always behind this one, see scripts/bagakay/nest.gd.
func follow(whom: Node3D) -> void:
	state = State.FOLLOWS
	visible = true
	_faces = whom
	is_afraid = false
	_way.clear()
	_tall(1.7)
	collision_layer = LooseThings.REACH_LAYER
	_moves.play("Idle", BLEND)


## Along there, and then it stands and looks at this one.
func go_along(way: PackedVector3Array, then: Node3D) -> void:
	run_along(way)
	_stands_after = then


func stay_at(at: Vector3, to: Node3D) -> void:
	visible = true
	collision_layer = LooseThings.REACH_LAYER
	global_position = at
	stand_up(to)


func _follow(delta: float) -> void:
	var far := global_position.distance_to(_faces.global_position)
	if is_afraid:
		_way.clear()
		_play_at("Cower", 1.0)
		return
	if far < KEEPS:
		_way.clear()
		_play_at("Idle", 1.0)
		_turn(_faces.global_position - global_position, delta)
		return
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOKS_EVERY
		_way = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, _faces.global_position, true)
		if far > LOST:
			global_position = _way[-1] if not _way.is_empty() else _faces.global_position
			_way.clear()
	if _way.is_empty():
		return
	var speed := FOLLOWS if far < 5.0 else CATCHES_UP
	_play_at("Walk", speed / PACE)
	_go_on(speed * delta, delta)


func _play_at(take: String, speed: float) -> void:
	if _moves.current_animation != take:
		_moves.play(take, BLEND)
	_moves.speed_scale = speed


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
	collision_layer = LooseThings.REACH_LAYER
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
	if state == State.FOLLOWS:
		_follow(delta)
	if state != State.RUNS:
		return
	_go_on(RUNS * delta, delta)
	if not _way.is_empty():
		return
	collision_layer = LooseThings.REACH_LAYER
	if _stands_after:
		_moves.speed_scale = 1.0
		stand_up(_stands_after)
		_stands_after = null
		return
	sit_down()
	arrived.emit()


func _go_on(left: float, delta: float) -> void:
	while left > 0.0 and not _way.is_empty():
		var to := _way[0] - global_position
		if to.length() > left:
			global_position += to.normalized() * left
			_turn(to, delta)
			return
		left -= to.length()
		global_position = _way[0]
		_way.remove_at(0)


func _turn(to: Vector3, delta: float) -> void:
	if Vector2(to.x, to.z).length() > 0.02:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-TURNS * delta))
