class_name Giant
extends Overgrown
## The last one at the tower in the park, see scripts/bagakay/tower.gd: a body as high as the house next door, with a head far
## too small, one half of it the black, and arms of the black out of its back. It climbs out of the pond, walks round the
## tower and reaches up to him. Where an arm will come down a ring lies on the floor before: whoever leaves it is not hit.
## As long as it is bent forward it hardly feels a thing. Then it rears up and opens its ribs. It also calls the small ones.

signal has_called

enum Does { RISES, COMES, WALKS, REACHES, OPENS }

const LIFE := 110.0
## Out of the pond, and from there straight to its round, seen from the tower.
const POND := Vector3(11.2, 0, -33.7)
const DEEP := 7.4
const RISES_FOR := 4.2
const ROUND := 5.3
const COMES_AT := 2.5
## Along its round, in m each second. Each third of its life that is gone makes it faster.
const WALKS_AT := 1.7
const FASTER := 0.35
const WALKS_LEAST := 1.3
const WALKS_MOST := 5.0
const OPEN_FOR := 4.5
const OPEN_HURTS := 1.5
const SHUT_TAKES := 0.35
## So many times it reaches, and then it opens.
const REACHES := 2

const WARNS := 1.25
const LANDS_IN := 0.13
const LIES_THERE := 0.40
const DRAWS_BACK := 0.55
const NEXT_ONE := 0.55
const HITS := 1.25
## Farther than this no arm comes. It throws then, and that takes longer.
const ARM := 8.5
const THROW_TAKES := 1.7
const TAR := preload("res://assets/characters/bagakay/tar.tres")
const MARK := preload("res://assets/bagakay/mark.gdshader")
const HIGH := 6.0
const WIDE := 1.3
const STEP := 2.0
const GLASS_SLOW := 0.35


## One arm that comes for him: the ring where it lands, and what lands there.
class Blow:
	var at := Vector3.ZERO
	var age := -1.0
	var thrown := false
	var has_hit := false
	var side := 1.0
	var ring := MeshInstance3D.new()
	var paint := ShaderMaterial.new()
	var upper := MeshInstance3D.new()
	var lower := MeshInstance3D.new()
	var hand := MeshInstance3D.new()

	func takes() -> float:
		return THROW_TAKES if thrown else WARNS

	func hide() -> void:
		age = -1.0
		for one: MeshInstance3D in [ring, upper, lower, hand]:
			one.visible = false


## In co-op it goes for one after the other, and the host's phone always has it. The others are told where its arms come
## down, and each phone looks whether its own player stands there.
var level: SquadLevel
var _aimed: Node3D

## In the middle of the tower, on the ground.
var tower := Vector3.ZERO
var does := Does.RISES
var is_open := false
var blows: Array[Blow] = []
var times_open := 0

var _spent := 0.0
var _around := 0.0
var _reached := 0
var _to_come := 0
var _until_blow := 0.0
var _since_floored := INF
var _walked := 0.0


func _init() -> void:
	super()
	life = LIFE
	length = 6.0
	lies = 2.6


func _ready() -> void:
	super()
	for i in 4:
		var one := Blow.new()
		one.side = 1.0 if i % 2 else -1.0
		_make(one)
		blows.append(one)


func _make(one: Blow) -> void:
	var flat := PlaneMesh.new()
	flat.size = Vector2(2.0, 2.0) * HITS * 1.1
	one.paint.shader = MARK
	one.ring.mesh = flat
	one.ring.material_override = one.paint
	one.upper.mesh = _tube(0.20, 0.17, 3)
	one.lower.mesh = _tube(0.17, 0.11, 3)
	one.hand.mesh = _paw()
	for part: MeshInstance3D in [one.ring, one.upper, one.lower, one.hand]:
		part.top_level = true
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part != one.ring:
			part.material_override = TAR
		add_child(part)
	one.hide()


## From 0 to 1 along y, with knots in it.
func _tube(from: float, to: float, knots: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 8
	var rows := knots * 2 + 1
	for j in rows:
		for k in SIDES:
			var a := [j, k, j, k + 1, j + 1, k + 1, j, k, j + 1, k + 1, j + 1, k]
			for q in 6:
				var up: int = a[q * 2]
				var part := float(up) / rows
				var wide := lerpf(from, to, part) * (1.0 + (0.22 if up % 2 else -0.06))
				var turn: float = (a[q * 2 + 1] % SIDES) * TAU / SIDES + up * 0.3
				var out := Vector3(cos(turn), 0, sin(turn))
				tool.set_color(Color("0b090d") if up % 2 else Color("1b1622"))
				tool.set_normal(out)
				tool.add_vertex(out * wide + Vector3.UP * part)
	return tool.commit()


## What comes down: a fist of the black, and claws of bone round it. It points down.
func _paw() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball := SphereMesh.new()
	ball.radius = 0.34
	ball.height = 0.56
	ball.radial_segments = 9
	ball.rings = 5
	var its := ball.get_mesh_arrays()
	for i: int in its[Mesh.ARRAY_INDEX]:
		tool.set_color(Color("1b1622"))
		tool.set_normal(its[Mesh.ARRAY_NORMAL][i])
		tool.add_vertex(its[Mesh.ARRAY_VERTEX][i] + Vector3.UP * 0.30)
	for i in 6:
		var way := Basis(Vector3.UP, i * TAU / 6.0)
		var tip := way * Vector3(0.62, 0.02, 0)
		var ring := [way * Vector3(0.24, 0.40, 0.09), way * Vector3(0.24, 0.40, -0.09), way * Vector3(0.24, 0.20, 0)]
		for k in 3:
			var a: Vector3 = ring[k]
			var b: Vector3 = ring[(k + 1) % 3]
			var n := (b - a).cross(tip - a).normalized()
			for p: Vector3 in [a, b, tip]:
				tool.set_color(Color("6d6350"))
				tool.set_normal(n)
				tool.add_vertex(p)
	return tool.commit()


func first_hit() -> String:
	return "It hardly feels it while it bends forward. Wait until it rears up and opens its ribs."


# ---------------------------------------------------------------- its part

func climb_out(at: Vector3) -> void:
	SharedHunters.hand(self, 1)
	_aimed = null
	tower = at
	times_open = 0
	_reached = 0
	_to_come = 0
	is_open = false
	for one in blows:
		one.hide()
	begin_again(POND - Vector3.UP * DEEP, PI + atan2(POND.x - at.x, POND.z - at.z))
	drinks = false
	_gulp.stop()
	state = State.HUNT
	_go_on(Does.RISES)
	_animations.play("Leans", 0.0)
	Sounds.at(self, "giant_roars", Vector3.UP * 8.0, 8.0, 140.0)


func go_away() -> void:
	for one in blows:
		one.hide()
	super()


func is_swaying() -> bool:
	return false


func _other_floor(_at: Vector3) -> bool:
	return false


## Nobody sends it away, and no noise changes what it does.
func hear(_at: Vector3, _carries: float) -> void:
	pass


func shock(seconds: float) -> void:
	super(seconds)
	for one in blows:
		one.hide()
	_to_come = 0


func _anger() -> float:
	return 1.0 + FASTER * _cracked


func _go_on(next: Does) -> void:
	does = next
	_spent = 0.0


func _physics_process(delta: float) -> void:
	if dead or away:
		super(delta)
		return
	if puppet:
		_be_shown(delta)
		return
	_since_floored = 0.0 if player.is_floored() else _since_floored + delta
	_flare = move_toward(_flare, 0.0, 1.6 * delta)
	velocity = Vector3.ZERO
	state = State.HUNT
	if _cracks_for > 0.0:
		_wear_crack(delta)
	if shocked > 0.0:
		shocked -= delta
		_animations.speed_scale = 0.0
		if shocked <= 0.0 and not dead:
			is_open = false
			_go_on(Does.WALKS)
		_place_parts(delta)
		return
	_spent += delta
	match does:
		Does.RISES:
			_rise()
		Does.COMES:
			_come(delta)
		Does.WALKS:
			_walk(delta)
		Does.REACHES:
			_reach(delta)
		Does.OPENS:
			_open_up()
	for one in blows:
		if one.age >= 0.0:
			_strike_with(one, delta)
	if is_open:
		_flare = maxf(_flare, 1.0)
	_place_parts(delta)


func _rise() -> void:
	_animations.speed_scale = 1.0
	var part := smoothstep(0.0, 1.0, _spent / RISES_FOR)
	global_position.y = -DEEP * (1.0 - part)
	if _spent < RISES_FOR:
		return
	global_position.y = 0.0
	_go_on(Does.COMES)
	_set_step("Walk", COMES_AT)


func _set_step(title: String, speed: float) -> void:
	if _animations.current_animation != title:
		_animations.play(title, 0.35)
	# Its walk is made for one of our size.
	_animations.speed_scale = speed / 3.7


func _tread(far: float) -> void:
	_walked += far
	if _walked < STEP:
		return
	_walked = 0.0
	_steps.play()
	var near := global_position.distance_to(player.global_position)
	if near < 16.0:
		player.jolt(Vector3(0.012, 0.0, 0.006) * (1.0 - near / 20.0))
		Settings.buzz(25)


## To its round, by the shortest way.
func _come(delta: float) -> void:
	var to := tower - global_position
	to.y = 0.0
	if to.length() <= ROUND:
		_around = atan2(-to.x, -to.z)
		_go_on(Does.WALKS)
		return
	global_position += to.normalized() * COMES_AT * delta
	_tread(COMES_AT * delta)
	_turn_slowly(atan2(-to.x, -to.z), delta)


func _turn_slowly(to: float, delta: float) -> void:
	rotation.y = rotate_toward(rotation.y, to, 1.6 * delta)


## Whom it goes for: him, or a friend.
func _him() -> Node3D:
	if level == null or not Network.in_match():
		return player
	if not is_instance_valid(_aimed) or _aimed not in level.standing():
		_aimed = level.next_one()
	return _aimed


func _is_out_of_reach() -> bool:
	return _him() == player and (player.is_away() or _since_floored < 1.0)


## Round the tower, until it stands where he is nearest.
func _walk(delta: float) -> void:
	var to := _him().global_position - tower
	var wants := atan2(to.x, to.z)
	if Vector2(to.x, to.z).length() < 0.4:
		wants = _around
	var off := angle_difference(_around, wants)
	var most := WALKS_AT * _anger() * delta / ROUND
	var goes := clampf(off, -most, most)
	_around += goes
	global_position = tower + Vector3(sin(_around), 0, cos(_around)) * ROUND
	var speed := absf(goes) * ROUND / delta
	if speed > 0.5:
		_set_step("Walk", speed)
		_tread(speed * delta)
	else:
		_animations.speed_scale = 1.0
		if _animations.current_animation != "Idle":
			_animations.play("Idle", 0.4)
	_turn_slowly(_facing(), delta)
	if _is_out_of_reach():
		if Network.in_match():
			_aimed = level.next_one()
		return
	if (_spent > WALKS_LEAST and absf(off) < 0.3) or _spent > WALKS_MOST:
		if _reached >= REACHES:
			_begin_open()
		else:
			_reached += 1
			_to_come = 1 + mini(_cracked, 2)
			_until_blow = 0.35
			_animations.speed_scale = 1.0
			_animations.play("Leans", 0.35)
			Sounds.at(self, "giant_reaches", Vector3.UP * 4.5, 4.0, 60.0)
			_go_on(Does.REACHES)


## At the tower, or at him, once he is down on the ground on its side.
func _facing() -> float:
	var him := _him().global_position
	var to := (him if _flat_distance(him) > 1.5 else tower) - global_position
	return atan2(-to.x, -to.z)


func _reach(delta: float) -> void:
	_turn_slowly(_facing(), delta * 0.6)
	_until_blow -= delta
	if _to_come > 0 and _until_blow <= 0.0 and not _is_out_of_reach():
		_to_come -= 1
		_until_blow = NEXT_ONE
		var at := _floor_under(_him().global_position)
		SharedHunters.act(self, "show_blow", [at, _flat_distance(at) > ARM])
		show_blow(at, _flat_distance(at) > ARM)
		_aimed = null
	elif _to_come == 0 and blows.all(func(one: Blow) -> bool: return one.age < 0.0) or _spent > 7.0:
		_go_on(Does.WALKS)


func show_blow(at: Vector3, thrown: bool) -> void:
	for one in blows:
		if one.age >= 0.0:
			continue
		one.age = 0.0
		one.has_hit = false
		one.at = at
		one.thrown = thrown
		one.ring.global_position = one.at + Vector3.UP * 0.03
		one.ring.visible = true
		one.paint.set_shader_parameter("part", 0.0)
		return


func _floor_under(at: Vector3) -> Vector3:
	var from := at + Vector3.UP * 0.6
	var met := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 8.0, 1))
	return met.position if met else Vector3(at.x, 0, at.z)


## The ring closes, the arm hangs over it, comes down, and is drawn back.
func _strike_with(one: Blow, delta: float) -> void:
	one.age += delta
	var takes := one.takes()
	one.paint.set_shader_parameter("part", clampf(one.age / takes, 0.0, 1.0))
	one.ring.visible = one.age < takes + 0.1
	var root := global_position + global_basis * Vector3(1.25 * one.side, 5.4, 0.35)
	var over := one.at + Vector3.UP * 1.9
	var tip: Vector3
	if one.thrown:
		var part := clampf((one.age - 0.35) / (takes - 0.35), 0.0, 1.0)
		tip = root.lerp(one.at, part) + Vector3.UP * 3.5 * sin(part * PI)
	elif one.age < takes - LANDS_IN:
		var part := smoothstep(0.0, 0.7, one.age / takes)
		tip = root.lerp(over, part) + Vector3(sin(one.age * 9.0), cos(one.age * 7.0), 0) * 0.07
	elif one.age < takes:
		tip = over.lerp(one.at, (one.age - takes + LANDS_IN) / LANDS_IN)
	else:
		tip = one.at.lerp(root, smoothstep(0.0, 1.0, (one.age - takes - LIES_THERE) / DRAWS_BACK))
	_show_arm(one, root, tip)
	if one.age >= takes and not one.has_hit:
		one.has_hit = true
		_land_there(one)
	if one.age > takes + (0.15 if one.thrown else LIES_THERE + DRAWS_BACK):
		one.hide()


func _land_there(one: Blow) -> void:
	Sounds.at(self, "steel_hit" if one.at.y > 0.5 else "giant_slams", to_local(one.at), 3.0, 60.0)
	if _storm:
		_storm.ring(one.at + Vector3.UP * 0.2, 0.9)
	var to := player.global_position - one.at
	var near := to.length()
	if near < 12.0:
		player.jolt(Vector3(0.05, 0.0, 0.03) * (1.0 - near / 14.0))
		Settings.buzz(80)
	if Vector2(to.x, to.z).length() < HITS and absf(to.y) < 1.2 and not player.is_away() and not player.is_floored():
		player.throw_down(one.at)


func _show_arm(one: Blow, root: Vector3, tip: Vector3) -> void:
	one.hand.visible = true
	one.hand.global_transform = Transform3D(Basis(Vector3.UP, one.age), tip)
	one.upper.visible = not one.thrown
	one.lower.visible = not one.thrown
	if one.thrown:
		return
	var out := global_basis.x * one.side
	var elbow := (root + tip) / 2.0 + Vector3.UP * 0.9 + out * 1.0
	_lay(one.upper, root, elbow)
	_lay(one.lower, elbow, tip + Vector3.UP * 0.35)


func _lay(part: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var up := to - from
	var long := maxf(up.length(), 0.05)
	up /= long
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	part.global_transform = Transform3D(Basis(side, up * long, side.cross(up)), from)


func _begin_open() -> void:
	_reached = 0
	_animations.speed_scale = 1.0
	_animations.play("Opens", 0.2)
	_go_on(Does.OPENS)
	_roar_open()


func _roar_open() -> void:
	times_open += 1
	is_open = true
	Sounds.at(self, "giant_roars", Vector3.UP * 4.5, 6.0, 120.0)
	Settings.buzz(120)
	has_called.emit()


# ---------------------------------------------------------------- co-op

func shows() -> Array[String]:
	return ["show_crack", "show_blow"]


func show_crack(gone: int) -> void:
	super(gone)
	for one in blows:
		one.hide()


func lets_go(_far: float) -> bool:
	return false


func _notice() -> void:
	pass


func _pose() -> int:
	return maxi(1, POSES.find(String(_animations.current_animation)))


func _begin_shown(title: String) -> void:
	_animations.play(title, 0.35)
	is_open = title == "Opens"
	if is_open:
		_roar_open()
	elif title == "Leans" and global_position.y > -1.0:
		Sounds.at(self, "giant_reaches", Vector3.UP * 4.5, 4.0, 60.0)


func _be_shown(delta: float) -> void:
	_flare = move_toward(_flare, 1.0 if is_open else 0.0, 1.6 * delta)
	if _cracks_for > 0.0:
		_wear_crack(delta)
	_animations.speed_scale = _shown_speed
	if POSES[_shown] == "Walk":
		_tread(_told_speed * delta)
	for one in blows:
		if one.age >= 0.0:
			_strike_with(one, delta)
	_place_parts(delta)


func _open_up() -> void:
	if _spent >= OPEN_FOR:
		is_open = false
		_go_on(Does.WALKS)


# ---------------------------------------------------------------- what he does to it

## Any part of it can be hit, from its knees to its head.
func met_at(from: Vector3, ahead: Vector3) -> Vector3:
	var chest := middle()
	var low := global_position + Vector3.UP * 0.9
	var high := Vector3(chest.x, global_position.y + HIGH, chest.z)
	return Geometry3D.get_closest_points_between_segments(from, from + ahead * 70.0, low, high)[1]


func half_wide() -> float:
	return WIDE


func hurt(much: float, from: Vector3) -> bool:
	if puppet:
		return super(much, from)
	if does == Does.RISES:
		return false
	if not is_open:
		much *= SHUT_TAKES
	else:
		much *= OPEN_HURTS
		if much < BIG_FROM:
			# On the other large ones the small bolts count half. It is open.
			much /= SMALL
	var did := super(much, from)
	velocity = Vector3.ZERO
	return did


func hits_home(_from: Vector3, _ahead: Vector3) -> bool:
	return false


func _lie_at_once() -> void:
	for one in blows:
		one.hide()
	super()


func _lie(delta: float) -> void:
	for one in blows:
		if one.age >= 0.0:
			one.hide()
	# So much glass takes longer to break.
	var before := _since_struck
	super(delta * (GLASS_SLOW if is_glass else 1.0))
	if is_glass and before < BREAKS_AT and _since_struck >= BREAKS_AT:
		for i in 2:
			_storm.crack(global_position + Vector3.UP * (1.7 + 1.7 * i), rotation.y + i)
		Settings.buzz(400)


func struck(storm: StormEffects, big: bool) -> void:
	var was_glass := is_glass
	super(storm, big)
	if is_glass and not was_glass:
		Sounds.at(self, "giant_roars", Vector3.UP * 4.0, 6.0, 140.0)


func save_state() -> Dictionary:
	return {"dead": false, "at": [0.0, 0.0, 0.0], "facing": 0.0}


## It is there only while he fights it.
func load_state(_state: Dictionary) -> void:
	pass
