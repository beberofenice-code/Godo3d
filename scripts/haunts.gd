class_name Haunts
extends Node3D
## Small things while the monsters are away, on the first and the second floor. They do no harm.
##   Signs: a shadow passes behind the glass of a door. Bare wet steps come up behind him, and only the prints are there. A
##   door that was shut stands open.
##   Frights: a face at the glass of a door when he is close. A hand that reaches out from under a bed.
## Never two frights in a row, and nothing at all while something hunts him, at a puzzle, or in his first minute.
## Everything here is one or two flat pictures or a hand of 342 triangles, so that weak phones do not notice it.
## In co-op everybody has their own, and doors stay as they are.

enum Kind { SHADOW, PRINTS, DOOR, FACE, HAND }

const FRIGHTS: Array[Kind] = [Kind.FACE, Kind.HAND]
const SIGNS: Array[Kind] = [Kind.SHADOW, Kind.PRINTS, Kind.DOOR]

## In s. Longer at the beginning of the story, and on EASY.
const EVERY := Vector2(40.0, 70.0)
const LOOKS_EVERY := 0.2
## It waits this long for the right moment, then for that of something else.
const WAITS := 25.0

const FIRST_FLOOR := Vector2(-0.5, 2.5)
const SECOND_FLOOR := Vector2(3.5, 6.9)

## Doors with glass: the middle of each pane seen from the door, their size in m, how thick, and round or not.
const WINDOWS := {
	"Hallway/Doors/FireDoors": [[Vector3(-0.55, 1.55, 0), Vector3(0.55, 1.55, 0)], Vector2(0.56, 0.78), 0.034, false],
	"Hallway/Doors/DiagnosticsDoors": [[Vector3(-0.55, 1.6, 0), Vector3(0.55, 1.6, 0)], Vector2(0.36, 0.36), 0.036, true],
	"Emergency/Quarantine/Doors": [[Vector3(-0.495, 1.66, 0), Vector3(0.495, 1.66, 0)], Vector2(0.3, 0.5), 0.038, false],
	"Lobby/Doors/ToHallway": [[Vector3(-0.55, 1.72, 0), Vector3(0.55, 1.72, 0)], Vector2(0.24, 0.5), 0.038, false],
	"Lobby/Doors/ToWaitingRoom": [[Vector3(-0.55, 1.45, 0), Vector3(0.55, 1.45, 0)], Vector2(0.8, 1.02), 0.036, false],
	"WaitingRoom/CafeteriaDoors": [[Vector3(-0.55, 1.6, 0), Vector3(0.55, 1.6, 0)], Vector2(0.35, 0.5), 0.036, false],
	"Pharmacy/CorridorDoor": [[Vector3(0, 1.62, 0)], Vector2(0.5, 0.6), 0.036, false],
	"Pharmacy/StaffDoor": [[Vector3(0, 1.62, 0)], Vector2(0.5, 0.6), 0.036, false],
	"Cafeteria/FireDoors": [[Vector3(-0.55, 1.6, 0), Vector3(0.55, 1.6, 0)], Vector2(0.35, 0.5), 0.036, false],
	"Cafeteria/ToWaitingRoom": [[Vector3(-0.55, 1.6, 0), Vector3(0.55, 1.6, 0)], Vector2(0.35, 0.5), 0.036, false],
	"Landing/Doors/ToWestWing": [[Vector3(-0.55, 1.6, 0), Vector3(0.55, 1.6, 0)], Vector2(0.36, 0.36), 0.036, true],
	"Room204/Door": [[Vector3(0.6, 1.6, 0)], Vector2(0.28, 0.46), 0.027, false],
	"IsolationSuite/Airlock/Outer": [[Vector3(0.6, 1.5, 0)], Vector2(0.44, 0.44), 0.05, true],
}
## Beds somebody can lie under. Not those he hides under himself.
const BEDS: Array[String] = [
	"Emergency/Props/Gurney2", "Emergency/Props/Gurney3", "Emergency/Props/Gurney5",
	"Ward/Beds/Bed1", "Ward/Beds/Bed2", "Ward/Beds/Bed4", "Ward/Beds/Bed5", "Ward/Beds/Bed6", "Ward/Beds/Bed8", "Ward/Beds/Bed10",
	"Room204/Beds/BedA", "Room204/Beds/BedB",
]
## Doors that nothing depends on. Dr. Jose opens them on his round too.
const DOORS: Array[String] = [
	"Hallway/Doors/FireDoors", "Lobby/Doors/ToHallway", "Lobby/Doors/ToWaitingRoom", "RearCorridor/ServiceDoor", "Cafeteria/FireDoors",
	"Cafeteria/ToWaitingRoom",
]
const SWINGS := "Room204/Door"

## How near he must be to a pane, how far to one side of it, both in m, and how straight he looks at it.
const FACE_FROM := Vector2(0.8, 2.4)
const FACE_BESIDE := 0.8
const FACE_ANGLE := deg_to_rad(20.0)
const FACE_LASTS := 0.75
const FACE_SIZE := Vector2(0.6, 0.6)
const LAMP_OUT := 0.35
const FEAR := 0.85

const SHADOW_FROM := Vector2(2.4, 9.0)
const SHADOW_ANGLE := deg_to_rad(30.0)
const SHADOW_LASTS := 2.1
## The whole picture, in m, and how high its middle is. A little larger than life: the light is behind it.
const SHADOW_SIZE := Vector2(1.5, 3.0)
const SHADOW_MIDDLE := 1.45
const SHADOW_STEPS: Array[float] = [0.25, 0.85, 1.45]

const HAND_FROM := Vector2(1.9, 3.3)
const HAND_ANGLE := deg_to_rad(38.0)
const HAND_LASTS := 1.7
## How far it comes out from under the bed, in m, and for how long it is out.
const HAND_OUT := 0.2
const HAND_IN := -0.75
const HAND_SIZE := 1.2
const HAND_HITS := 0.17
const HAND_BACK := 0.95

const STRIDE := 0.44
const STANCE := 0.11
## The last print is this far from him, in m. The way there is at least so long.
const PRINTS_STOP := 1.7
const PRINTS_LEAST := 4.0
const PRINTS_LAST := 45.0
const PRINTS_FADE := 12.0
const PRINT_ALPHA := 0.9
## Steps he hears, in s before they stop.
const PRINT_STEPS: Array[float] = [0.0, 0.55, 1.05, 1.5]

const DOOR_FROM := Vector2(6.0, 24.0)
const SWING_FROM := Vector2(2.6, 8.0)
const IN_VIEW := deg_to_rad(62.0)

## The tests start without it, and set this if they want it.
static var for_tests := false

@export var player: Player
@export var jose: Hunter
@export var nurse: Hunter
@export var goals: Goals

## What came last, for the tests.
var last := -1

var _left := 0.0
var _until_look := 0.0
var _waited := 0.0
var _wants := Kind.SHADOW
var _picked := false
var _was_fright := true
var _face := 0.0
var _shadow := 0.0
var _side := Vector3.ZERO
var _pane_offsets: Array[float] = []
var _hand_since := -1.0
var _hand_place := Transform3D.IDENTITY
var _hand_hit := false
var _printed := INF
var _print_alpha := 0.0
var _print_middle := Vector3.ZERO
var _steps_at: Array = []
var _pictures := {}

@onready var _level: Node3D = get_parent()
@onready var _ghosts: Array[MeshInstance3D] = [$Ghost, $Ghost2]
@onready var _prints: MultiMeshInstance3D = $Prints
@onready var _hand: MeshInstance3D = $Hand
@onready var _sting: AudioStreamPlayer = $Sting
@onready var _step: AudioStreamPlayer3D = $Step
@onready var _creak: AudioStreamPlayer3D = $Creak
@onready var _slap: AudioStreamPlayer3D = $Slap


func _ready() -> void:
	for who: String in ["jose", "nurse", "jose_shadow", "nurse_shadow"]:
		_pictures[who] = load("res://assets/textures/ghost_%s.png" % who)
	set_physics_process(for_tests or not Settings.is_testing())
	_rest()


## To be drawn once behind the black cover, see scripts/warm_up.gd.
func pieces() -> Array[GeometryInstance3D]:
	return [_ghosts[0], _hand, _prints]


func _physics_process(delta: float) -> void:
	_show_face(delta)
	_show_shadow(delta)
	_show_hand(delta)
	_show_prints(delta)
	_until_look -= delta
	if _until_look > 0.0:
		return
	_until_look = LOOKS_EVERY
	if not _is_quiet():
		return
	_left -= LOOKS_EVERY
	if _left > 0.0:
		return
	if not _picked or _waited > WAITS:
		_pick()
	_waited += LOOKS_EVERY
	if attempt(_wants):
		_was_fright = _wants in FRIGHTS
		_rest()


func _rest() -> void:
	_left = randf_range(EVERY.x, EVERY.y) * Difficulty.of("away") * lerpf(1.3, 0.7, jose.visits.growth() if jose and jose.is_node_ready() else 0.0)
	_picked = false


func _pick() -> void:
	var before := _wants
	var all := SIGNS + ([] as Array[Kind] if _was_fright else FRIGHTS)
	while _picked and _wants == before or not _picked:
		_wants = all.pick_random()
		_picked = true
	_waited = 0.0


## Who has the floor he is on, or null where nothing of this happens.
func _whose() -> Hunter:
	var at := player.global_position
	if at.y > FIRST_FLOOR.x and at.y < FIRST_FLOOR.y and Yard.how_far_out(at) == 0.0:
		return jose
	return nurse if at.y > SECOND_FLOOR.x and at.y < SECOND_FLOOR.y else null


func _is_quiet() -> bool:
	var whose := _whose()
	return whose != null and whose.away and not player.frozen and not FirstSteps.is_on and not player.heart.hunted and player.heart.fear < 0.3 \
			and _face <= 0.0 and _shadow <= 0.0 and _hand_since < 0.0 and (goals.step == null or not goals.step.urgent)


## Now, if this is a good moment for it.
func attempt(kind: Kind) -> bool:
	var did := false
	match kind:
		Kind.FACE:
			did = _find_face()
		Kind.SHADOW:
			did = _find_shadow()
		Kind.HAND:
			did = _find_bed()
		Kind.PRINTS:
			did = _find_way_behind()
		Kind.DOOR:
			did = _find_door()
	if did:
		last = kind
	return did


func _frighten() -> void:
	_sting.play()
	player.startle(FEAR)


# ---------------------------------------------------------------- at the glass

func _is_shut(door: Node3D) -> bool:
	return not door.get("is_open")


func _eye() -> Vector3:
	return player.head.global_position


func _off(at: Vector3) -> float:
	return (-player.head.global_basis.z).angle_to(at - _eye())


func _clear(to: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_eye(), to, 1)).is_empty()


## The nearest door with glass that he looks at from so far. Returns its place in WINDOWS, the pane and his side of it.
func _window(from: Vector2, beside: float, angle: float) -> Array:
	var best := []
	var least := INF
	for path: String in WINDOWS:
		var door: Node3D = _level.get_node(path)
		if absf(door.global_position.y - player.global_position.y) > 1.5 or door.global_position.distance_to(player.global_position) > from.y + 2.0 or not _is_shut(door):
			continue
		var ahead := door.global_basis.z.normalized()
		var side := ahead * (1.0 if (player.global_position - door.global_position).dot(ahead) > 0.0 else -1.0)
		var panes: Array = WINDOWS[path][0]
		for i in panes.size():
			var at := door.global_transform * (panes[i] as Vector3)
			var to := _eye() - at
			var far := to.dot(side)
			var aside := absf(to.dot(side.cross(Vector3.UP)))
			if far < from.x or far > from.y or aside > beside or _off(at) > angle or far + aside > least or not _clear(at + side * 0.12):
				continue
			least = far + aside
			best = [path, i, side]
	return best


func _put_ghost(ghost: MeshInstance3D, path: String, pane: int, side: Vector3, picture: String, size: Vector2) -> void:
	var door: Node3D = _level.get_node(path)
	var window: Array = WINDOWS[path]
	(ghost.mesh as QuadMesh).size = window[1]
	ghost.global_transform = Transform3D(Basis(Vector3.UP.cross(side), Vector3.UP, side), door.global_transform * (window[0][pane] as Vector3) + side * ((window[2] as float) + 0.012))
	var look: ShaderMaterial = ghost.material_override
	look.set_shader_parameter("picture", _pictures[picture])
	look.set_shader_parameter("size", size)
	look.set_shader_parameter("porthole", (window[1] as Vector2).x / 2.0 if window[3] else 0.0)
	look.set_shader_parameter("shift", Vector2.ZERO)
	look.set_shader_parameter("strength", 0.0)


func _find_face() -> bool:
	var found := _window(FACE_FROM, FACE_BESIDE, FACE_ANGLE)
	if found.is_empty():
		return false
	_put_ghost(_ghosts[0], found[0], found[1], found[2], "nurse" if _whose() == nurse else "jose", FACE_SIZE)
	_ghosts[0].visible = true
	_face = FACE_LASTS
	_frighten()
	return true


func _show_face(delta: float) -> void:
	if _face <= 0.0:
		return
	_face -= delta
	var look: ShaderMaterial = _ghosts[0].material_override
	var since := FACE_LASTS - _face
	look.set_shader_parameter("strength", smoothstep(0.0, 0.07, since) * 0.96)
	# It comes nearer to the glass.
	look.set_shader_parameter("size", FACE_SIZE * lerpf(0.86, 1.3, smoothstep(0.0, FACE_LASTS, since)))
	look.set_shader_parameter("bright", 1.0 if player.flashlight.visible else 0.4)
	if _face <= 0.0:
		player.lamp.go_out(LAMP_OUT)
		_ghosts[0].visible = false


func _find_shadow() -> bool:
	var found := _window(SHADOW_FROM, INF, SHADOW_ANGLE)
	if found.is_empty():
		return false
	var path: String = found[0]
	_side = found[2]
	var along := Vector3.UP.cross(_side)
	var door: Node3D = _level.get_node(path)
	var panes: Array = WINDOWS[path][0]
	_pane_offsets.clear()
	for i in panes.size():
		_put_ghost(_ghosts[i], path, i, _side, "nurse_shadow" if _whose() == nurse else "jose_shadow", SHADOW_SIZE)
		_ghosts[i].visible = true
		_pane_offsets.append((door.global_basis * (panes[i] as Vector3)).dot(along))
		(_ghosts[i].material_override as ShaderMaterial).set_shader_parameter("bright", 1.0)
	_shadow = SHADOW_LASTS
	_step.global_position = door.global_position - _side * 0.8 + Vector3.UP * 0.2
	_steps_at = SHADOW_STEPS.duplicate()
	return true


func _show_shadow(delta: float) -> void:
	if _shadow <= 0.0:
		return
	_shadow -= delta
	var since := SHADOW_LASTS - _shadow
	var middle := lerpf(-1.9, 1.9, since / SHADOW_LASTS)
	var door_floor := _whose_floor()
	for i in _pane_offsets.size():
		var look: ShaderMaterial = _ghosts[i].material_override
		look.set_shader_parameter("strength", 0.9)
		look.set_shader_parameter("shift", Vector2(middle - _pane_offsets[i], door_floor + SHADOW_MIDDLE - _ghosts[i].global_position.y))
	_sound_steps(since)
	if _shadow <= 0.0:
		for ghost in _ghosts:
			ghost.visible = false


## The floor of the storey he is on, in m.
func _whose_floor() -> float:
	return 4.0 if player.global_position.y > FIRST_FLOOR.y else 0.0


func _sound_steps(since: float) -> void:
	if _steps_at and since >= _steps_at[0]:
		_steps_at.pop_front()
		_step.pitch_scale = randf_range(0.85, 1.0)
		_step.play()


# ---------------------------------------------------------------- from under a bed

func _find_bed() -> bool:
	for path in BEDS:
		var shape: CollisionShape3D = _level.get_node(path + "/Collision")
		if shape.global_position.distance_to(player.global_position) > HAND_FROM.y + 1.5:
			continue
		var half := (shape.shape as BoxShape3D).size / 2.0
		var bed := shape.global_transform
		var here := bed.affine_inverse() * player.global_position
		# From the side or the end that he stands before.
		var beside := absf(here.x) - half.x > absf(here.z) - half.z
		var out := (bed.basis.x * signf(here.x) if beside else bed.basis.z * signf(here.z)).normalized()
		var edge := bed * (Vector3(signf(here.x) * half.x, 0, clampf(here.z, -half.z + 0.35, half.z - 0.35)) if beside
				else Vector3(clampf(here.x, -half.x + 0.3, half.x - 0.3), 0, signf(here.z) * half.z))
		edge.y = _whose_floor()
		var to := (player.global_position - edge) * Vector3(1, 0, 1)
		if to.length() < HAND_FROM.x or to.length() > HAND_FROM.y or out.angle_to(to) > HAND_ANGLE:
			continue
		var there := edge + out * 0.3 + Vector3.UP * 0.12
		var camera := get_viewport().get_camera_3d()
		if camera == null or not camera.is_position_in_frustum(there) or not camera.is_position_in_frustum(edge) or not _clear(there):
			continue
		var way := out.slerp(to.normalized(), 0.35)
		_hand_place = Transform3D(Basis(Vector3.UP.cross(-way), Vector3.UP, -way).scaled(Vector3.ONE * HAND_SIZE), edge)
		_hand_since = 0.0
		_hand_hit = false
		_slap.global_position = there
		return true
	return false


func _show_hand(delta: float) -> void:
	if _hand_since < 0.0:
		return
	_hand_since += delta
	var out := smoothstep(0.0, HAND_HITS, _hand_since) - smoothstep(HAND_BACK, HAND_LASTS, _hand_since)
	# It comes down flat, and claws at the floor.
	var up := 0.5 * (1.0 - smoothstep(HAND_HITS * 0.6, HAND_HITS, _hand_since)) + 0.05 * absf(sin(_hand_since * 17.0)) * out
	var at := _hand_place.origin - _hand_place.basis.z * lerpf(HAND_IN, HAND_OUT, out)
	_hand.global_transform = Transform3D(_hand_place.basis * Basis(Vector3.RIGHT, up), at)
	_hand.visible = _hand_since < HAND_LASTS
	if not _hand_hit and _hand_since >= HAND_HITS * 0.6:
		_hand_hit = true
		_slap.play()
		_frighten()
	if _hand_since >= HAND_LASTS:
		_hand_since = -1.0


# ---------------------------------------------------------------- behind him

func _find_way_behind() -> bool:
	var whose := _whose()
	var visits := whose.visits
	var ahead := -player.global_basis.z
	var here := player.global_position
	var points := visits._points().filter(func(at: Vector3) -> bool:
		var to := at - here
		return absf(to.y) < 1.0 and to.length() > PRINTS_LEAST and to.length() < 14.0 and ahead.angle_to(to) > deg_to_rad(100.0) and not visits.is_seen(at))
	if points.is_empty():
		return false
	var way := NavigationServer3D.map_get_path(get_world_3d().navigation_map, points.pick_random(), here, true, whose._agent.navigation_layers)
	if way.size() < 2 or way[-1].distance_to(here) > 0.8:
		return false
	var curve := Curve3D.new()
	for at in way:
		curve.add_point(at)
	var end := curve.get_baked_length() - PRINTS_STOP
	var count := mini(_prints.multimesh.instance_count, int(end / STRIDE))
	if end < PRINTS_LEAST - PRINTS_STOP or count < 5:
		return false
	var places: Array[Transform3D] = []
	for i in count:
		var along := end - (count - 1 - i) * STRIDE
		var at := curve.sample_baked(along)
		var on := curve.sample_baked(minf(along + 0.15, curve.get_baked_length())) - curve.sample_baked(maxf(0.0, along - 0.05))
		on.y = 0.0
		if on.length() < 0.01:
			return false
		on = on.normalized()
		var foot := 1.0 if i % 2 else -1.0
		at += on.cross(Vector3.UP) * STANCE * foot
		var spot := at + Vector3.UP * 0.2
		if ahead.angle_to(spot - here) < IN_VIEW and _clear(spot):
			return false
		var floor_there := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.4, 1))
		if floor_there.is_empty() or (floor_there.normal as Vector3).y < 0.95:
			return false
		var facing := on.rotated(Vector3.UP, -0.12 * foot)
		var basis_there := Basis(facing.cross(Vector3.UP), Vector3.UP, -facing)
		# The picture is a left foot. Seen from below it is a right one.
		if foot > 0.0:
			basis_there.x = -basis_there.x
			basis_there.y = -basis_there.y
		places.append(Transform3D(basis_there, (floor_there.position as Vector3) + Vector3.UP * 0.008))
	var prints := _prints.multimesh
	prints.visible_instance_count = count
	for i in count:
		prints.set_instance_transform(i, places[i])
	_print_middle = places[count - 1].origin
	_printed = 0.0
	_print_alpha = 0.0
	_prints.visible = true
	_step.global_position = _print_middle + Vector3.UP * 0.1
	_steps_at = PRINT_STEPS.duplicate()
	return true


func _show_prints(delta: float) -> void:
	if not _prints.visible:
		return
	_printed += delta
	if _shadow <= 0.0:
		_sound_steps(_printed)
	var to := 1.0 if _printed < PRINTS_LAST else 1.0 - (_printed - PRINTS_LAST) / PRINTS_FADE
	if to != _print_alpha:
		_print_alpha = to
		var look: StandardMaterial3D = (_prints.multimesh.mesh as PlaneMesh).material
		look.albedo_color.a = PRINT_ALPHA * maxf(0.0, to)
	if to <= 0.0:
		_prints.visible = false


# ---------------------------------------------------------------- doors

func _find_door() -> bool:
	var swings: SwingDoor = _level.get_node(SWINGS)
	var far := swings.global_position.distance_to(player.global_position)
	if far > SWING_FROM.x and far < SWING_FROM.y and _off(swings.global_transform * Vector3(0.6, 1.4, 0)) < IN_VIEW * 0.6 and _clear(swings.global_transform * Vector3(0.6, 1.4, 0) + (player.global_position - swings.global_position).normalized() * 0.3):
		return not Network.in_match() and swings.open_by_itself(player)
	if Network.in_match() or _whose() != jose:
		return false
	var all := DOORS.duplicate()
	all.shuffle()
	for path: String in all:
		var door: DoubleDoor = _level.get_node(path)
		far = door.global_position.distance_to(player.global_position)
		if door.is_open or door.slammed or not door.opens_by_hand or door.bolted and not door.was_opened or door.is_locked() or far < DOOR_FROM.x or far > DOOR_FROM.y or jose.visits.is_seen(door.global_position):
			continue
		door.open()
		_creak.global_position = door.global_position + Vector3.UP * 1.2
		_creak.play()
		return true
	return false
