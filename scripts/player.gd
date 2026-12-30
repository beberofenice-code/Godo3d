class_name Player
extends CharacterBody3D
## Lukas, seen through his own eyes. Sizes match his sheet: 1.78 m tall, eye at 1.66 m. Speeds are those of sheet
## characters/04.

@export var walk_speed := 3.4
@export var run_speed := 5.4
@export var crouch_speed := 1.8
@export var mouse_sensitivity := 0.0025

## Where the player looks from. The outside views are for checking the character.
enum View { EYES, BEHIND, FRONT }

## A jump: how high, in m, and what it costs of his breath. He falls a little faster than a stone, or it feels like the moon.
const JUMPS := 0.52
const CLUTCHED := 0.12
const JUMP_BREATH := 0.09
const PULLED := 1.35
## From something he has jumped on he only gets this much higher, so nothing in the hospital can be climbed.
const JUMPS_FROM_THERE := 0.14
const FLOOR_AGAIN := 0.12
## Walked this far up there, in m, it is no table. And what slopes is a stair.
const NO_TABLE := 4.0
const SLOPES := 0.985
## How far his landing is heard, in m, and for how long. Lower falls than this, in m/s, are quiet.
const LANDS_LOUD := 9.0
const LANDS_FOR := 0.25
const LANDS_AT := 2.2
const SETTLES := 0.5

## How fast he starts, stops and turns, in m/s per second.
const GRIP := 32.0

const STAND_HEIGHT := 1.78
const CROUCH_HEIGHT := 1.1
const EYE_BELOW_TOP := 0.12
## Flat on the floor, in a crawl gap: how high the eyes are, and how long getting down or up takes.
const CRAWL_EYE := 0.34
const CRAWL_DOWN := 0.35
## Thrown on his back: how far, in m, how long that takes, how long he lies there, and how long until he stands, in s.
const THROWN := 1.3
const THROWN_FOR := 0.34
const LIES_FOR := 0.75
const UP_AGAIN := 0.7
## Head bob at full walking speed: how far the eyes sway sideways and dip, in m, and steps per meter.
const BOB := Vector2(0.014, 0.028)
const STEPS_PER_METER := 1.18
## Where in the stride a boot comes down.
const STEP_AT := 0.5

## Seconds he can run for, and seconds from out of breath to fresh again.
const RUN_FOR := 8.0
const REST_FOR := 10.0
## Out of breath he cannot run until this much is back, and can be heard this far off, in m, even if he stands still.
const BREATH_BACK := 0.4
const BREATH_NOISE := 7.0

var items: Array[String] = []
var crouched := false
## Set while he is caught: no moving, looking or using things.
var frozen := false
## 1 is fresh, 0 is out of breath.
var stamina := 1.0
## How far a step on the floor under him can be heard, in m, where that floor is noisy.
var loud_floor := 0.0
## The floor under him rings.
var on_steel := false
## Where he hides now, or null. He is frozen too, but can look about.
var hidden_in: HidingPlace
## The puzzle or the console he works at, or null. He is frozen too, but can be seen, heard and caught.
var puzzle: WorkScreen
## He helps a teammate up, see scripts/net/rescue.gd. He is frozen too, but can be seen, heard and caught.
var is_helping := false
var winded := false
## In Craben he has to find one first.
var has_light := true
## Only in Craben, see scripts/craben/wounds.gd. In Waipu whoever catches him has him.
var wounds: Wounds
## The revolver of the guard, once he has it. Only in Craben.
var gun: Revolver
## Something holds on to him for so many seconds more: half as fast.
var snagged := 0.0
## Something holds him by the leg for so long, in s, see scripts/craben/dragger.gd: he hardly moves, and cannot jump.
var clutched := 0.0
## The heavy thing in his arms, in a quarantine shift.
var hauling: Haul
var view := View.EYES
## Set by the touch stick; keyboard input is added to it.
var touch_move := Vector2.ZERO

var _lamp_was_on := false
var _floored := false
var _fall: Tween
var _turning: Tween
var _jolt: Tween
var _stride := 0.0
var _sway := 0.0
## How high he stands on something he jumped on, in m.
var _perch := 0.0
var _left_floor_at := 0.0
var _left_slope := false
var _walked := 0.0
var _was_on_floor := true
var _landed := 0.0
var _falls := 0.0
var _dip := 0.0
## The floor comes a few ticks after him, when the level begins or he wakes up. That is no fall.
var _settles := SETTLES

@onready var head: Node3D = $Head
@onready var body: SurvivorBody = $Body
@onready var flashlight: SpotLight3D = $Head/Camera/Flashlight
@onready var ray: RayCast3D = $Head/Camera/InteractRay
@onready var measure_ray: RayCast3D = $Head/Camera/MeasureRay
@onready var hud: Hud = $Hud
@onready var lamp: Lamp = $Lamp
@onready var heart: Heart = $Heart
@onready var fight: Fight = $Fight
@onready var hands: Hands = $Head/Camera/Hands
@onready var _land_sound: AudioStreamPlayer = $Land
@onready var _breath: AudioStreamPlayer = $Breath
@onready var _eyes: Camera3D = $Head/Camera
@onready var _outside_arm: SpringArm3D = $Head/OutsideArm
@onready var _outside: Camera3D = $Head/OutsideArm/Camera
@onready var _collision: CollisionShape3D = $Collision
@onready var _capsule: CapsuleShape3D = _collision.shape


func _ready() -> void:
	if GameSession.selected_character and GameSession.selected_character.body_scene.resource_path != body.scene_file_path:
		_put_on(GameSession.selected_character.body_scene)
	_outside_arm.add_excluded_object(get_rid())
	_show_view()
	add_to_group("settings")
	add_to_group("sparing")
	apply_settings()
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative * mouse_sensitivity)
	elif event is InputEventMouseButton and event.pressed and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func look(amount: Vector2) -> void:
	if frozen and not hidden_in and not (is_down() and view == View.EYES):
		return
	amount *= Settings.value("sensitivity")
	if gun:
		amount *= gun.turns()
	if Settings.value("invert_y"):
		amount.y = -amount.y
	rotate_y(-amount.x)
	head.rotation.x = clampf(head.rotation.x - amount.y, -1.45, 1.45)
	if hidden_in:
		var ahead := hidden_in.inside.global_rotation.y
		rotation.y = ahead + clampf(angle_difference(ahead, rotation.y), -HidingPlace.LOOK.x, HidingPlace.LOOK.x)
		head.rotation.x = clampf(head.rotation.x, -HidingPlace.LOOK.y, HidingPlace.LOOK.y)


func _physics_process(delta: float) -> void:
	_landed = maxf(0.0, _landed - delta)
	if frozen:
		_use_breath(false, delta)
		fight.drop_aim()
		if hidden_in:
			hud.show_target(hidden_in.way_out, "", false)
			if Input.is_action_just_pressed("interact"):
				_come_out()
		return
	var was_low := crouched
	if Settings.value("crouch") == "hold":
		if Input.is_action_pressed("crouch") != crouched:
			_set_crouched(not crouched, true)
	elif Input.is_action_just_pressed("crouch"):
		_set_crouched(not crouched)
	if crouched != was_low:
		Sounds.on(self, "cloth", -4.0)
	if Input.is_action_just_pressed("flashlight"):
		if has_light:
			switch_light(not flashlight.visible)
		else:
			hud.show_message("You have no light yet.")
	if Input.is_action_just_pressed("change_view"):
		view = ((view + 1) % View.size()) as View
		_show_view()

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back") + touch_move
	input = input.limit_length(1.0)
	var speed := walk_speed
	var running := Input.is_action_pressed("run") and not crouched and not winded and hauling == null
	if crouched:
		speed = crouch_speed
	elif running:
		speed = run_speed
	if hauling:
		speed *= Haul.SLOWER
	if gun and gun.is_scoped():
		speed *= Revolver.WALKS
	if snagged > 0.0:
		snagged -= delta
		speed *= 0.5
	if clutched > 0.0:
		clutched -= delta
		speed *= CLUTCHED
	var direction := global_basis * Vector3(input.x, 0.0, input.y)
	velocity.x = move_toward(velocity.x, direction.x * speed, GRIP * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, GRIP * delta)
	if Input.is_action_just_pressed("jump"):
		_jump()
	if not is_on_floor():
		velocity += get_gravity() * PULLED * delta
	_falls = -velocity.y
	move_and_slide()
	_feel_floor()
	# Pushing a wall costs nothing.
	_use_breath(running and Vector2(get_real_velocity().x, get_real_velocity().z).length() > walk_speed + 0.1, delta)
	body.move(global_basis.inverse() * get_real_velocity(), crouched, delta)
	_bob_head(delta)

	var target := interaction_target()
	if Rescue.it and Rescue.it.somebody_down():
		target = Rescue.it
	elif target == null and hauling:
		target = hauling
	var item: String = target.needed_item(self) if target and target.has_method("needed_item") else ""
	hud.show_target(target.get_prompt(self) if target else "", item, items.has(item))
	if target and Input.is_action_just_pressed("interact"):
		hands.play("reach")
		target.interact(self)
	if not frozen:
		if gun:
			gun.act(delta)
		fight.act(delta)


## Crouched he only stands up. With his arms full, held, or out of breath he stays on the floor.
func _jump() -> void:
	if crouched:
		if Settings.value("crouch") != "hold":
			_set_crouched(false)
		return
	if not is_on_floor() or hauling or snagged > 0.0 or clutched > 0.0 or winded:
		return
	var high := JUMPS if _perch < FLOOR_AGAIN else JUMPS_FROM_THERE
	velocity.y = sqrt(2.0 * -get_gravity().y * PULLED * high)
	Sounds.on(self, "cloth")
	_leave_floor()
	stamina = maxf(0.02, stamina - JUMP_BREATH)


## In the air, and down again.
func _feel_floor() -> void:
	if _settles > 0.0:
		_settles -= get_physics_process_delta_time()
		return
	if not is_on_floor():
		if _was_on_floor:
			_leave_floor()
		return
	if _was_on_floor:
		if _perch > 0.0:
			_walked += Vector2(get_real_velocity().x, get_real_velocity().z).length() * get_physics_process_delta_time()
			if _walked > NO_TABLE:
				_perch = 0.0
		return
	_was_on_floor = true
	_walked = 0.0
	_perch += global_position.y - _left_floor_at
	if _perch < FLOOR_AGAIN or _left_slope or _is_on_slope():
		_perch = 0.0
	if _falls > LANDS_AT:
		_landed = LANDS_FOR
		_dip = clampf(_falls * 0.03, 0.05, 0.13)
		_land_sound.pitch_scale = randf_range(0.92, 1.06)
		_land_sound.play()
		if _falls > 5.0:
			Settings.buzz(40)


func _leave_floor() -> void:
	_was_on_floor = false
	_left_floor_at = global_position.y
	_left_slope = _is_on_slope()


func _is_on_slope() -> bool:
	var at := global_position
	var under := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at + Vector3.DOWN * 0.5, collision_mask, [get_rid()]))
	return not under.is_empty() and under.normal.y < SLOPES


func is_in_air() -> bool:
	return not _was_on_floor


func stride() -> float:
	return _stride


func sway() -> float:
	return _sway


func _use_breath(running: bool, delta: float) -> void:
	if running:
		stamina = maxf(0.0, stamina - delta / (RUN_FOR * Difficulty.of("breath")))
		if stamina == 0.0:
			winded = true
			_breath.play()
			Settings.buzz(60)
		return
	stamina = minf(1.0, stamina + delta / REST_FOR)
	if winded and stamina >= BREATH_BACK:
		winded = false


## Fresh again at once, when he wakes up.
func rest() -> void:
	stamina = 1.0
	winded = false
	snagged = 0.0
	clutched = 0.0
	_breath.stop()
	heart.calm()


## Something has him by the back: half as fast for so long, and his view jerks.
func snag(seconds: float) -> void:
	snagged = seconds
	Settings.buzz(250)
	jolt(Vector3(0.09, 0.0, 0.07))


## A fright: he feels it in his hands, his view and his heart. fear: from 0 to 1.
func startle(fear: float) -> void:
	Settings.buzz(180)
	jolt(Vector3(0.05, 0.0, 0.06 if randf() < 0.5 else -0.06))
	heart.fear = maxf(heart.fear, fear)


## His view jerks and comes back.
func jolt(turn: Vector3) -> void:
	if _jolt:
		_jolt.kill()
	_jolt = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_jolt.tween_property(_eyes, "rotation", turn * (1.0 - 0.7 * Settings.value("less_bob")), 0.06)
	_jolt.tween_property(_eyes, "rotation", Vector3.ZERO, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _bob_head(delta: float) -> void:
	var speed := Vector2(get_real_velocity().x, get_real_velocity().z).length() if is_on_floor() else 0.0
	var on := _stride + speed * STEPS_PER_METER * delta
	# One boot is heard for both dips of his head, or it would patter: it comes down at the lowest point of the first.
	if on >= STEP_AT and _stride < STEP_AT or on >= 2.0 + STEP_AT:
		Sounds.on(self, Sounds.boot(), Sounds.step_db(crouched, speed > walk_speed + 0.5))
		if on_steel:
			Sounds.on(self, "steel_step", Sounds.step_db(crouched, speed > walk_speed + 0.5) - 3.0)
	_stride = fmod(on, 2.0)
	_sway = lerpf(_sway, clampf(speed / walk_speed, 0.0, 1.5), 1.0 - exp(-8.0 * delta))
	var size: float = _sway * (1.0 - Settings.value("less_bob"))
	_dip = lerpf(_dip, 0.0, 1.0 - exp(-9.0 * delta))
	_eyes.position = Vector3(sin(_stride * PI) * BOB.x, -absf(sin(_stride * PI)) * BOB.y, 0.0) * size + Vector3.DOWN * _dip


func wake_at(at: Vector3, facing: float, low: bool) -> void:
	global_position = at
	rotation = Vector3(0.0, facing, 0.0)
	head.rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	_perch = 0.0
	_was_on_floor = true
	_settles = SETTLES
	if low != crouched:
		_set_crouched(low, true)


## Through a gap he does not fit through on foot. Nothing else is possible meanwhile. Then he stands as he stood before.
func crawl(from: Vector3, to: Vector3, seconds: float) -> void:
	frozen = true
	velocity = Vector3.ZERO
	hud.show_prompt("")
	var stood := not crouched
	if stood:
		_set_crouched(true, true)
	var eye := head.position.y
	var way := to - from
	var turn := rotation.y + angle_difference(rotation.y, atan2(-way.x, -way.z))
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "global_position", from, CRAWL_DOWN)
	tween.parallel().tween_property(self, "rotation:y", turn, CRAWL_DOWN)
	tween.parallel().tween_property(head, "rotation:x", 0.0, CRAWL_DOWN)
	tween.parallel().tween_property(head, "position:y", CRAWL_EYE, CRAWL_DOWN)
	tween.tween_property(self, "global_position", to, seconds - 2.0 * CRAWL_DOWN)
	tween.tween_property(head, "position:y", eye, CRAWL_DOWN)
	await tween.finished
	if stood:
		_set_crouched(false, true)
	frozen = false


## Into a hiding place, with the lamp off.
func hide_in(place: HidingPlace) -> void:
	if crouched == place.stands:
		_set_crouched(not place.stands, true)
	frozen = true
	velocity = Vector3.ZERO
	_lamp_was_on = flashlight.visible
	flashlight.visible = false
	body.set_lamp(false)
	hud.show_prompt("")
	await place.open_up()
	await bend(place.inside.global_position, place.inside.global_rotation.y, 0.0, place.eye, HidingPlace.SECONDS)
	place.shut_behind()
	hidden_in = place


## Another body than Lukas's. Only its shadow is seen, and himself from outside.
func _put_on(scene: PackedScene) -> void:
	var at := body.get_index()
	remove_child(body)
	body.queue_free()
	body = scene.instantiate()
	body.name = "Body"
	add_child(body)
	move_child(body, at)


func see_layers(layers: int) -> void:
	_eyes.cull_mask = layers
	_outside.cull_mask = layers


func _come_out() -> void:
	if not hidden_in.way_out_is_clear():
		hud.show_message("Somebody is right there. Wait.")
		return
	var place := hidden_in
	hidden_in = null
	hud.show_prompt("")
	await place.open_up()
	await bend(place.outside.global_position, rotation.y, 0.0, eye_height(), HidingPlace.SECONDS)
	place.shut_behind()
	flashlight.visible = _lamp_was_on and lamp.charge > 0.0
	body.set_lamp(flashlight.visible)
	frozen = false


## Stands still at a puzzle and turns to it.
func work_at(frame: WorkScreen, to: Vector3) -> void:
	puzzle = frame
	frozen = true
	velocity = Vector3.ZERO
	hud.show_working(true)
	var way := to - head.global_position
	_turning = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	_turning.tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, atan2(-way.x, -way.z)), 0.3)
	_turning.tween_property(head, "rotation:x", atan2(way.y, Vector2(way.x, way.z).length()), 0.3)


func stop_working() -> void:
	_turning.kill()
	puzzle = null
	frozen = false
	hud.show_working(false)


## Only in co-op: caught, and waiting for a teammate.
func is_down() -> bool:
	return Rescue.it != null and Rescue.it.state != Rescue.State.UP


## Somebody else has him, or he is hidden: nobody can see or catch him now.
func is_away() -> bool:
	return frozen and puzzle == null and not is_helping


func switch_light(on: bool) -> void:
	flashlight.visible = on
	Sounds.on(self, "lamp_click")
	body.set_lamp(on)


## Somebody throws him on his back: a wound, a push away from there, and up again.
func throw_down(from: Vector3) -> void:
	if puzzle:
		puzzle.step_back()
	if frozen:
		return
	_floored = true
	frozen = true
	fight.drop_aim()
	if wounds:
		wounds.take()
	Settings.buzz(320)
	Sounds.on(self, "knocked_down")
	velocity = Vector3.ZERO
	var way := (global_position - from) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.05 else global_basis.z
	# As far as there is room, a hand's breadth from the wall.
	var push := KinematicCollision3D.new()
	var free := THROWN if not test_move(global_transform.translated(Vector3.UP * 0.05), way * THROWN, push) else maxf(0.0, push.get_travel().length() - 0.1)
	var calm: float = 1.0 - 0.75 * Settings.value("less_bob")
	var side := 0.42 if randf() < 0.5 else -0.42
	var fall := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_fall = fall
	fall.tween_property(self, "global_position", global_position + way * free, THROWN_FOR).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fall.parallel().tween_property(head, "position:y", CRAWL_EYE, THROWN_FOR).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.parallel().tween_property(head, "rotation:x", 0.42 * calm, THROWN_FOR)
	fall.parallel().tween_property(_eyes, "rotation:z", side * calm, THROWN_FOR)
	fall.tween_property(head, "position:y", CRAWL_EYE + 0.05, 0.08)
	fall.tween_property(head, "position:y", CRAWL_EYE, 0.10)
	if wounds and wounds.is_dead():
		return
	fall.tween_interval(LIES_FOR)
	fall.tween_property(head, "position:y", eye_height(), UP_AGAIN).set_trans(Tween.TRANS_SINE)
	fall.parallel().tween_property(_eyes, "rotation:z", 0.0, UP_AGAIN).set_trans(Tween.TRANS_SINE)
	fall.parallel().tween_property(head, "rotation:x", 0.0, UP_AGAIN).set_trans(Tween.TRANS_SINE)
	await fall.finished
	_floored = false
	frozen = false


## Somebody has to help him up now, see scripts/net/rescue.gd.
func end_fall() -> void:
	if _fall:
		_fall.kill()
	_floored = false
	head.rotation.x = 0.0
	_eyes.rotation.z = 0.0


## Something small has him by the leg: a wound, and he stays on his feet, unless it was the last one.
func bite(from: Vector3) -> void:
	if puzzle:
		puzzle.step_back()
	if frozen:
		return
	if wounds:
		if wounds.count + 1 >= wounds.most() and wounds.deadly:
			throw_down(from)
			return
		wounds.take()
	Settings.buzz(160)
	var side := signf(global_basis.x.dot(from - global_position))
	jolt(Vector3(-0.09, 0.05 * side, 0.10 * side))


## On the floor, and not up again yet.
func is_floored() -> bool:
	return _floored


## A step out of the way of a door that opens toward him.
func step_back(to: Vector3, seconds: float) -> void:
	frozen = true
	velocity = Vector3.ZERO
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "global_position", to, seconds)
	await tween.finished
	frozen = false


## Nothing solid is where he would stand, but for doors, which make way.
func has_room(at: Vector3) -> bool:
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = _capsule
	ask.transform.origin = at + Vector3.UP * (_capsule.height / 2.0 + 0.05)
	ask.collision_mask = collision_mask
	ask.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(ask).all(func(hit: Dictionary) -> bool: return hit.collider is AnimatableBody3D)


## Holds him in place, bent toward something: where he stands, which way he turns, how far he looks down, how high his
## eyes are. Ends with straighten().
func bend(at: Vector3, facing: float, look_down: float, eye: float, seconds: float) -> void:
	frozen = true
	velocity = Vector3.ZERO
	var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "global_position", at, seconds)
	tween.tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, facing), seconds)
	tween.tween_property(head, "rotation:x", -look_down, seconds)
	tween.tween_property(head, "position:y", eye, seconds)
	await tween.finished


func straighten(seconds: float) -> void:
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(head, "position:y", _capsule.height - EYE_BELOW_TOP, seconds)
	await tween.finished
	hud.show_prompt("")
	frozen = false


func apply_settings() -> void:
	flashlight.shadow_enabled = Settings.shadows()


## How far away he can be heard, in m. Follows his real speed, so pushing a wall is silent.
func noise() -> float:
	var speed := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if frozen:
		return 0.0
	var least := BREATH_NOISE if winded else 0.0
	if _landed > 0.0:
		least = maxf(LANDS_LOUD, loud_floor)
	if speed < 0.3 or is_in_air():
		return least
	least = maxf(least, loud_floor * (0.4 if crouched else 1.0))
	if crouched:
		return maxf(1.5, least)
	return maxf(12.0, least) if speed > (walk_speed + run_speed) / 2.0 else maxf(5.0, least)


## The node in reach that can be used, or null. Looks up from the collider that was hit.
func interaction_target() -> Node:
	var node := ray.get_collider() as Node
	while node:
		if node.has_method("interact"):
			return node
		node = node.get_parent()
	return null


## Metres from the eye to whatever is straight ahead, or -1 past the ray's end.
func distance_ahead() -> float:
	if not measure_ray.is_colliding():
		return -1.0
	return measure_ray.global_position.distance_to(measure_ray.get_collision_point())


func eye_height() -> float:
	return _capsule.height - EYE_BELOW_TOP


## In co-op he looks over the shoulder of a teammate. Nothing of himself is there meanwhile.
func watch_from_behind(on: bool) -> void:
	view = View.BEHIND if on else View.EYES
	_show_view()
	body.visible = not on
	if on:
		flashlight.visible = false
	_collision.disabled = on


func _show_view() -> void:
	var outside := view != View.EYES
	_outside_arm.rotation.y = PI if view == View.FRONT else 0.0
	(_outside if outside else _eyes).make_current()
	body.set_seen(outside)
	hud.show_crosshair(not outside)


func _set_crouched(value: bool, quiet := false) -> void:
	if not value and test_move(global_transform, Vector3.UP * (STAND_HEIGHT - CROUCH_HEIGHT)):
		if not quiet:
			hud.show_message("No room to stand up here.")
		return
	crouched = value
	var height := CROUCH_HEIGHT if crouched else STAND_HEIGHT
	_capsule.height = height
	_collision.position.y = height / 2.0
	head.position.y = height - EYE_BELOW_TOP
