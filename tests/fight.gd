extends SceneTree
## Checks fighting, jumping, doors that shut again and his hands. One part per run, so they can run side by side:
##   godot --headless --path . --fixed-fps 60 -s tests/fight.gd -- stab
##   (parts: see PARTS)

const PARTS := ["stab", "swing", "misses", "enough", "cornered", "guard", "thrown", "bottle", "belt", "places", "jump", "perch", "tired", "touch", "shut", "keeps_out", "late", "gates", "gates_kept", "glass", "trapped", "swing_door", "hands", "saved", "nurse", "stalker", "break_free", "too_slow", "break_once"]
const HALL := Vector3(12, 0.02, -9)

var level: Node
var player: Player
var fight: Fight
var jose: Jose
var things: LooseThings
var failures := 0
var _caught := 0


func _initialize() -> void:
	SaveGame.path = "user://fight_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	await _load()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(PARTS):
		await call("_test_" + part)
	SaveGame.erase()
	check(true, "ran to the end")
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	things = level.get_node("Things")
	jose.caught_player.connect(func() -> void: _caught += 1)
	await _wait(10)
	fight = player.fight
	# The walk map is made on another thread.
	for i in 300:
		if jose.visits._points().size() > 5:
			break
		OS.delay_msec(10)
		await physics_frame


# ---------------------------------------------------------------- near

func _test_stab() -> void:
	_face_jose(1.9)
	fight.take("knife", 5)
	check(fight.in_hand().kind == "knife" and fight.can_act(), "the knife is in his hand")
	await _tap()
	check(jose.wounds == 0.0, "the blade is still on its way")
	await _wait(10)
	check(absf(jose.wounds - 2.0) < 0.05 and jose.state == Hunter.State.HURT, "it lands, and it staggers")
	check(fight.belt[0].left == 4, "the knife wears")
	check("staggers" in _message(), "he reads that he may hit again: " + _message())
	var off := _far(jose)
	await _wait(30)
	check(_far(jose) > off + 0.1, "it is knocked back, %.2f m" % (_far(jose) - off))
	check(_caught == 0 and jose.state == Hunter.State.HURT, "it cannot catch him while it staggers")
	await _until(func() -> bool: return jose.state != Hunter.State.HURT, 4.0)
	check(jose.state == Hunter.State.HUNT, "after that it is after him")
	fight.belt[0].left = 1
	_face_jose(1.9)
	await _tap()
	await _wait(14)
	check(fight.belt.is_empty() and "snaps" in _message(), "the blade snaps in the end")
	check(not fight.can_act(), "and he has nothing more to hit with")


func _test_swing() -> void:
	_face_jose(2.2)
	fight.take("pipe", 8)
	fight.take("knife", 5)
	check(fight.in_hand().kind == "pipe", "the pipe goes before the knife")
	var breath := player.stamina
	await _tap()
	check(player.stamina < breath - 0.05, "a swing costs breath")
	await _wait(18)
	check(absf(jose.wounds - 2.5) < 0.05, "it hits harder and farther: %.1f" % jose.wounds)
	await _tap()
	await _wait(18)
	check(jose.wounds < 2.6, "but not twice in a second")


func _test_misses() -> void:
	fight.take("knife", 5)
	_face_jose(3.2)
	await _tap()
	await _wait(14)
	check(jose.wounds == 0.0 and fight.belt[0].left == 5, "too far off")
	_face_jose(1.9)
	player.rotation.y += PI
	await _wait(30)
	await _tap()
	await _wait(14)
	check(jose.wounds == 0.0, "nobody is hit behind his back")
	# Dr. Jose behind the wall.
	jose.set_physics_process(false)
	jose.wounds = 0.0
	player.global_position = Vector3(11, 0.02, -7.6)
	jose.global_position = Vector3(11, 0.02, -6.1)
	player.rotation.y = PI
	await _wait(36)
	await _tap()
	await _wait(14)
	check(jose.wounds == 0.0, "and nobody through a wall")
	jose.go_away()
	check(not jose.can_be_hurt(), "what is away cannot be hit")


## Enough of them, and it is gone for longer than after a visit.
func _test_enough() -> void:
	(level.get_node("Hallway/Doors/FireDoors") as DoubleDoor).open(true)
	_face_jose(1.8, Vector3(16.6, 0.02, -9), 1.0)
	jose.hurt(2.0, player.global_position)
	check(jose.state == Hunter.State.HURT, "the first only staggers it")
	jose.hurt(3.5, player.global_position)
	check(jose.state == Hunter.State.FLEE and jose.wounds == 0.0, "the last sends it off")
	check("enough" in _message(), "he reads it: " + _message())
	check(jose.is_in_group("threats"), "his heart still knows it")
	var off := _far(jose)
	await _wait(100)
	check(_far(jose) > off + 1.0 or jose.away, "it runs away from him, %.1f m" % (_far(jose) - off))
	await _until(func() -> bool: return jose.away, 12.0)
	check(jose.away and _caught == 0, "and is gone")
	check(jose.visits._left > 100.0, "for %.0f s" % jose.visits._left)


## The end of a corridor: nowhere to run.
func _test_cornered() -> void:
	player.global_position = Vector3(21.5, 0.02, -9)
	player.rotation.y = -PI / 2
	jose.visits.part = VisitDirector.Part.SURVEY
	jose.visits._left = 30.0
	jose.turn_up(Vector3(23.2, 0.02, -9), PI / 2)
	await _wait(2)
	jose.hurt(9.0, player.global_position)
	await _until(func() -> bool: return jose.away, 14.0)
	check(jose.away and _caught == 0, "even from a corner it gets away and does not hurt him")


## Where the story needs it, it is dazed for a while, and stays.
func _test_guard() -> void:
	_face_jose(1.8)
	jose.guard(PackedVector3Array([Vector3(16, 0.02, -9), Vector3(20, 0.02, -9)]), 60.0)
	check(not jose.may_go(), "on guard it may not go")
	jose.hurt(9.0, player.global_position)
	check(jose.state == Hunter.State.HURT and jose._staggers == Hunter.DAZED, "a hard blow stops it anyway")
	await _wait(int(Hunter.DAZED * 60) - 20)
	check(jose.state == Hunter.State.HURT and _caught == 0, "for %.0f s" % Hunter.DAZED)
	await _wait(30)
	check(not jose.away and jose.state == Hunter.State.HUNT, "and then it is after him again")


# ---------------------------------------------------------------- far

func _test_thrown() -> void:
	_face_jose(6.0, HALL, 1.0)
	fight.take("knife", 5)
	Input.action_press("attack")
	await _wait(6)
	check(not fight.aiming, "a short press is no throw")
	await _wait(20)
	check(fight.aiming, "held, he raises his arm")
	Input.action_release("attack")
	await _wait(2)
	check(fight.belt.is_empty() and things._flying.size() == 1, "he lets go and it flies")
	await _until(func() -> bool: return jose.wounds > 0.0, 2.0)
	check(is_equal_approx(jose.wounds, 3.0) or jose.wounds > 2.9, "it hits hard: %.2f" % jose.wounds)
	await _until(func() -> bool: return things._flying.is_empty(), 5.0)
	var lies: Array = things.lying.values().filter(func(one: Node3D) -> bool: return one.global_position.distance_to(jose.global_position) < 5.0 and one.kind == "knife")
	check(lies.size() == 1 and lies[0].left == 4, "it lies there, one hit less")
	check(lies and absf(lies[0].global_position.y) < 0.05, "on the floor")
	# And back in his hand.
	jose.go_away()
	lies[0].interact(player)
	await _wait(1)
	check(fight.count("knife") == 1 and fight.belt[0].left == 4, "he can take it again")
	Input.action_press("throw")
	await _wait(2)
	Input.action_release("throw")
	check(fight.belt.is_empty(), "the key throws at once")


## A bottle breaks where it lands, and what hears it goes there.
func _test_bottle() -> void:
	jose.visits.stay()
	jose.turn_up(Vector3(17.5, 0.02, -9), -PI / 2)
	jose._enter(Hunter.State.PATROL)
	jose._ignoring = 0.0
	jose.set_physics_process(false)
	player.global_position = Vector3(9.5, 0.02, -8.4)
	player.rotation.y = -PI / 2 + 0.4
	player.flashlight.visible = false
	fight.take("bottle", 1)
	fight.take("dish", 0)
	check(fight.in_hand().kind == "dish" and fight.to_throw().kind == "bottle", "the bottle flies first")
	await _tap()
	await _wait(3)
	check(fight.count("bottle") == 0 and fight.count("dish") == 1, "a tap throws what is good for nothing else")
	await _until(func() -> bool: return things._flying.is_empty(), 5.0)
	check(things.lying.size() == LooseThings.PLACES.size(), "nothing of it is left")
	check(jose.state == Hunter.State.LISTEN, "it has heard it break")
	check(jose._last_known.distance_to(player.global_position) > 2.0, "and looks there, not at him")


func _test_belt() -> void:
	for i in Fight.BELT:
		check(fight.has_room(), "there is room for %d" % (i + 1))
		fight.take("bottle", 1)
	check(not fight.has_room(), "four is all he carries")
	var one: Node = things.lying.values()[0]
	check("cannot carry more" in one.get_prompt(player), "he reads that: " + one.get_prompt(player))
	var before := things.lying.size()
	one.interact(player)
	await _wait(1)
	check(things.lying.size() == before and fight.belt.size() == 4, "and it stays where it is")
	fight.belt.pop_back()
	check("Take" in one.get_prompt(player), "with room again: " + one.get_prompt(player))
	one.interact(player)
	await _wait(1)
	check(things.lying.size() == before - 1 and fight.belt.size() == 4, "he takes it")


## He can see and take everything that lies about.
func _test_places() -> void:
	check(LooseThings.PLACES.size() >= 20, "%d things lie about" % LooseThings.PLACES.size())
	player.set_physics_process(false)
	var space := player.get_world_3d().direct_space_state
	for one: Node3D in things.lying.values():
		var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(one.global_position + Vector3.UP * 0.12, one.global_position + Vector3.DOWN * 0.1, 1))
		var seen := false
		for i in 24:
			for far: float in [0.6, 0.9, 1.2]:
				var stand := one.global_position + Vector3(far, 0, 0).rotated(Vector3.UP, TAU * i / 24.0)
				stand.y = roundf(one.global_position.y / 4.0 - 0.2) * 4.0
				var eye := stand + Vector3.UP * 1.66
				var ray := PhysicsRayQueryParameters3D.create(eye, eye + (one.global_position + Vector3.UP * 0.1 - eye).limit_length(1.0) * 2.0, 9)
				var hit := space.intersect_ray(ray)
				seen = seen or hit and hit.collider == one
		check(under and seen, "the %s in %s" % [one.kind, Hud.room_at(one.global_position + Vector3.UP * 0.1)])


# ---------------------------------------------------------------- jumping

func _test_jump() -> void:
	_stand(HALL)
	await _wait(5)
	var top := await _jump()
	check(absf(top - 0.52) < 0.04, "he jumps %.2f m high" % top)
	check(player.is_on_floor() and not player.is_in_air(), "and lands")
	# Heard when he comes down, and not before.
	Input.action_press("jump")
	await _wait(8)
	Input.action_release("jump")
	check(player.stamina < 0.95, "it costs breath")
	check(player.noise() < 1.0, "no steps in the air")
	var loudest := 0.0
	for i in 60:
		await physics_frame
		loudest = maxf(loudest, player.noise())
	check(is_equal_approx(loudest, Player.LANDS_LOUD), "his landing is heard %.0f m off" % loudest)
	player._set_crouched(true, true)
	top = await _jump()
	check(top < 0.05 and not player.crouched, "crouched, he only stands up")
	player.frozen = true
	top = await _jump()
	check(top < 0.02, "caught, he does not jump")
	player.frozen = false
	var button := TouchControls.BUTTONS.has(TouchControls.JUMP)
	check(button and InputMap.has_action("jump") and InputMap.has_action("attack"), "there is a button for it")


## A jump, and from the table only a hop: nothing gets climbed.
func _test_perch() -> void:
	var steps := Node3D.new()
	level.add_child(steps)
	for i in 4:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.2, 0.4 * (i + 1), 1.4)
		shape.shape = box
		body.add_child(shape)
		steps.add_child(body)
		body.global_position = Vector3(12.0 + 1.2 * i, 0.2 * (i + 1), -8.0)
	_stand(Vector3(10.8, 0.02, -8.0))
	player.rotation.y = -PI / 2
	await _wait(5)
	Input.action_press("move_forward")
	var top := 0.0
	for i in 260:
		if i % 20 == 5:
			Input.action_press("jump")
		elif i % 20 == 9:
			Input.action_release("jump")
		player.stamina = 1.0
		await physics_frame
		top = maxf(top, player.global_position.y if player.is_on_floor() else 0.0)
	Input.action_release("move_forward")
	check(top > 0.35 and top < 0.45, "he gets onto the first box, not onto the second: %.2f m" % top)
	steps.queue_free()


## The buttons, with real fingers.
func _test_touch() -> void:
	jose.visits._left = 500.0
	_stand(HALL, -PI / 2)
	var touch: TouchControls = player.hud.touch
	touch.switch_on(true)
	await _wait(40)
	check(not touch.has(TouchControls.ATTACK) and touch.has(TouchControls.JUMP), "without anything in his hand there is no ATTACK")
	fight.take("knife", 5)
	fight.take("bottle", 1)
	await _wait(2)
	check(touch.has(TouchControls.ATTACK), "with a knife there is")
	_touch(0, Vector2(230, 500), true)
	await _wait(40)
	check(not Input.is_action_pressed("attack") and not fight.aiming, "a thumb on the stick is no attack")
	var at: Vector2 = touch.button_position(TouchControls.ATTACK)
	_touch(1, at, true)
	await _wait(4)
	_touch(1, at, false)
	await _wait(4)
	check(fight._lands > 0.0 and fight.belt.size() == 2, "a tap stabs, while the other thumb walks")
	await _wait(60)
	_touch(1, at, true)
	await _wait(30)
	check(fight.aiming, "held, he aims")
	var facing := player.rotation.y
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = root.get_final_transform() * (at + Vector2(-40, 0))
	drag.relative = root.get_final_transform().basis_xform(Vector2(-40, 0))
	Input.parse_input_event(drag)
	await _wait(3)
	check(player.rotation.y > facing + 0.05, "and turns with the same thumb")
	_touch(1, at, false)
	await _wait(4)
	check(fight.count("bottle") == 0 and fight.count("knife") == 1, "and lets go: the bottle flies")
	_touch(0, Vector2(230, 500), false)
	await _wait(60)
	var from := player.global_position.y
	at = touch.button_position(TouchControls.JUMP)
	_touch(2, at, true)
	await _wait(14)
	check(player.global_position.y > from + 0.3, "JUMP jumps")
	_touch(2, at, false)


func _touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = root.get_final_transform() * at
	event.pressed = down
	Input.parse_input_event(event)


func _test_tired() -> void:
	_stand(HALL)
	player.stamina = 0.0
	player.winded = true
	await _wait(2)
	var top := await _jump()
	check(top < 0.02, "out of breath he stays down")


# ---------------------------------------------------------------- doors

func _test_shut() -> void:
	jose.visits._left = 500.0
	var all := level.find_children("*", "", true, false).filter(func(one: Node) -> bool: return one is DoubleDoor)
	check(all.size() > 15, "%d pairs of doors" % all.size())
	var doors: DoubleDoor = level.get_node("Hallway/Doors/FireDoors")
	_stand(doors.to_global(Vector3(0, 0.02, 2.2)))
	check("Open" in doors.get_prompt(player) or "Push" in doors.get_prompt(player), "shut: " + doors.get_prompt(player))
	doors.interact(player)
	await _wait(100)
	check(doors.is_open and "Shut" in doors.get_prompt(player), "open: " + doors.get_prompt(player))
	var closed := [0]
	doors.closed.connect(func() -> void: closed[0] += 1)
	player.global_position = doors.to_global(Vector3(0.2, 0.02, 0.1))
	doors.interact(player)
	await _wait(120)
	check(not doors.is_open and closed[0] == 1, "he shuts them behind him")
	check(absf(doors.to_local(player.global_position).z) > 0.5, "and stands clear of them")
	check((doors.get_node("Occluder") as Node3D).visible, "nothing behind them is drawn")
	var ray := PhysicsRayQueryParameters3D.create(doors.to_global(Vector3(0.5, 1.2, 2)), doors.to_global(Vector3(0.5, 1.2, -2)), 1)
	check(not player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(), "nobody sees through them")
	doors.interact(player)
	await _wait(100)
	check(doors.is_open, "and they open again")
	for one: DoubleDoor in all:
		if one.opens_by_hand and one.required_item:
			var had: bool = one.required_item in player.items
			one.open(true)
			await one.shut(0.1)
			check(not one.is_locked() and "Open" in one.get_prompt(player) or not had and one.needed_item(player) == "", "%s stays unlocked" % one.name)


## It has to push them open, and that takes time.
func _test_keeps_out() -> void:
	var doors: DoubleDoor = level.get_node("Hallway/Doors/FireDoors")
	doors.open(true)
	await doors.shut(0.1)
	var far := doors.to_global(Vector3(0, 0.02, 2.6))
	var near := doors.to_global(Vector3(0, 0.02, -4.0))
	jose.visits.stay()
	jose.turn_up(far, PI / 2)
	_stand(near)
	jose._last_known = near
	jose._unseen = 0.0
	jose._enter(Hunter.State.HUNT)
	await _until(func() -> bool: return doors.is_open, 8.0)
	check(doors.is_open, "Dr. Jose pushes them open")
	check(_caught == 0, "he has a moment to get away")


func _test_late() -> void:
	var doors: DoubleDoor = level.get_node("Hallway/Doors/FireDoors")
	doors.open(true)
	jose.visits.stay()
	jose.turn_up(doors.to_global(Vector3(0, 0.02, 1.0)), 0.0)
	jose.set_physics_process(false)
	_stand(doors.to_global(Vector3(0, 0.02, -1.5)))
	doors.interact(player)
	await _wait(60)
	check(doors.is_open and "Too late" in _message(), "not in the face of what stands there: " + _message())


func _test_swing_door() -> void:
	var door: SwingDoor = level.find_children("*", "SwingDoor", true, false).filter(func(one: SwingDoor) -> bool: return not one.locked and one.is_visible_in_tree())[0]
	_stand(door._closed_in_world() * Vector3(0.6, 0.02, signf(door.degrees) * 1.0))
	door.interact(player)
	await _wait(100)
	check(door.is_open and door.get_prompt(player) == "Shut the door", "%s: he can shut it again" % door.name)
	door.interact(player)
	await _wait(60)
	check(not door.is_open, "sooner than it would by itself")


# ---------------------------------------------------------------- hands

func _test_hands() -> void:
	_stand(HALL)
	jose.visits._left = 500.0
	await _wait(40)
	var hands := player.hands
	check(hands.visible and hands.is_up(), "he sees his hands")
	check(hands.pieces().all(func(one: MeshInstance3D) -> bool: return one.layers == SurvivorBody.OWN_LAYER), "only he does")
	check(hands._held.mesh == null, "they are empty")
	fight.take("knife", 5)
	await _wait(3)
	check(hands._held.mesh == Arms.mesh_of("knife"), "the knife is in the right one")
	player.frozen = true
	await _wait(30)
	check(not hands.visible, "gone while he is caught or at a puzzle")
	player.frozen = false
	await _wait(30)
	check(hands.visible, "and back")
	player.view = Player.View.BEHIND
	await _wait(3)
	check(not hands.visible, "from outside his body has its own")
	player.view = Player.View.EYES
	await _wait(30)
	var most := 0
	for one in hands.pieces():
		if one.mesh:
			most += one.mesh.get_faces().size() / 3
	check(most < 7500, "%d triangles" % most)
	# At every pace they stay in view, below the middle.
	for pace: String in ["walk", "run", "low", "armed", "haul", "aim"]:
		check(Hands.POSES[pace][0].z < -0.2, pace + ": before his eyes")


## Behind the open door of room 204, between it, the wall and the bed: it shuts by hand, and by itself, and lets him out.
func _test_trapped() -> void:
	jose.visits._left = 500.0
	var door: SwingDoor = level.get_node("Room204/Door")
	for by_hand: bool in [true, false]:
		_stand(Vector3(27.3, 4.02, -4.6))
		await _wait(5)
		door.interact(player)
		await _wait(130)
		check(door.is_open, "the door stands open")
		_stand(Vector3(26.85, 4.02, -6.15))
		await _wait(5)
		check(door.get_prompt(player) == "Shut the door", "behind it he can shut it")
		_face(door.to_global(Vector3(0.7, 1.1, 0)))
		await _wait(4)
		check(player.interaction_target() == door, "and reaches it")
		if by_hand:
			door.interact(player)
			await _wait(60)
		else:
			await _until(func() -> bool: return not door.is_open, 7.0)
		check(not door.is_open, "it shuts" if by_hand else "it shuts by itself")
		_face(Vector3(27.0, 5.5, -4.6))
		Input.action_press("move_forward")
		await _wait(60)
		Input.action_release("move_forward")
		check(player.global_position.z > -5.2, "and he walks out, to %s" % player.global_position)
	# He runs in there while it is about to shut: it no longer swings back and holds him.
	_stand(Vector3(27.3, 4.02, -4.6))
	door.interact(player)
	await _wait(130)
	door.interact(player)
	await _wait(12)
	player.global_position = Vector3(26.85, 4.02, -6.3)
	await _until(func() -> bool: return not door.is_open, 8.0)
	check(not door.is_open, "nor does it open again on him")


## Card gates, the cage, the stair gate and the steel door: he can shut each from both sides, and open it again.
func _test_gates() -> void:
	jose.visits._left = 500.0
	for path: String in GATES:
		var gate: Gate = level.get_node(path)
		gate.open(true)
		await _wait(3)
		for side: float in [1.0, -1.0]:
			var from := _place_to_shut(gate, side)
			check(from != Vector3.INF, "%s, side %+d: there is a place to shut it from" % [path, side])
			if from == Vector3.INF:
				continue
			await _look_at_leaf(gate, from)
			check(player.interaction_target() == gate and "Shut" in gate.get_prompt(player), "he can reach it: " + gate.get_prompt(player))
			var stood := player.global_position
			gate.interact(player)
			check(gate.get_prompt(player) == "", "not twice at once")
			await _wait(70)
			check(not gate.is_open and absf(angle_difference(gate.rotation.y, gate._shut)) < 0.01, "it is shut")
			check(player.global_position.distance_to(stood) < 0.05, "and has not pushed him, %s from %s" % [player.global_position, stood])
			check("pen" in gate.get_prompt(player) or "wheel" in gate.get_prompt(player), "and opens again: " + gate.get_prompt(player))
			check(gate.needed_item(player) == "" and player.items.is_empty(), "without a key")
			gate.interact(player)
			await _wait(200)
			check(gate.is_open and absf(angle_difference(gate.rotation.y, gate._shut + deg_to_rad(gate.open_degrees))) < 0.01, "open")
	# In the way.
	var cage: Gate = level.get_node(GATES[2])
	_stand(cage.to_global(Vector3.ZERO) + Vector3(0, 0.02, 0))
	player.global_position = _in_the_way_of(cage)
	cage.interact(player)
	await _wait(5)
	check(cage.is_open and "in the way" in _message(), "never on him: " + _message())
	check(level.get_node("Landing/ThirdFloorGate").has_method("keeps_from") and not (level.get_node("Landing/ThirdFloorGate") as Gate)._is_free(), "the third floor gate still locks")
	# The run in mission 10.
	var boilers: BoilerRoom = level.get_node("BoilerRoom")
	boilers.door.shut_by_hand()
	await _wait(70)
	boilers.start_run()
	check(boilers.door.is_open and boilers.door.get_prompt(player) == "", "it stands open when he has to run")
	boilers.door.slam()
	await _wait(40)
	check(boilers.door.held and not boilers.door.opens_for_all(), "and holds once it has slammed")


const GATES: Array[String] = ["Lobby/GrandStair/FlightWest/CardGate", "Lobby/GrandStair/FlightEast/CardGate", "Pharmacy/Cage/Gate", "LaundryRoom/Stair/Gate", "BoilerRoom/BulkheadDoor"]


func _in_the_way_of(gate: Gate) -> Vector3:
	var leaf := (gate.get_node("Collision") as Node3D).position * Vector3(1, 0, 1)
	return gate.get_parent_node_3d().to_global(gate.position + Basis(Vector3.UP, gate._shut + deg_to_rad(gate.open_degrees) * 0.5) * leaf) + Vector3.UP * 0.02


## Somewhere on the floor, out of its way, from where his hand reaches the open leaf.
func _place_to_shut(gate: Gate, side: float) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var closed := gate.get_parent_node_3d().global_transform * Transform3D(Basis(Vector3.UP, gate._shut), gate.position)
	var body := CapsuleShape3D.new()
	body.radius = 0.3
	body.height = 1.6
	var u := ((gate.get_node("Collision") as Node3D).position * Vector3(1, 0, 1)).normalized()
	_aim_at = closed * (u * 0.6 + Vector3.UP * 1.1)
	for out: float in [1.0, 1.4, 1.8, 2.2, 2.6, 0.65]:
		for along: float in [0.6, 0.3, 1.0, 1.4, 1.8, 2.2]:
			var at := closed * (u * along + u.rotated(Vector3.UP, PI / 2) * out * side + Vector3.UP)
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 2.5, 1))
			if down.is_empty():
				continue
			var floor_at: Vector3 = down.position + Vector3.UP * 0.02
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = body
			query.transform.origin = floor_at + Vector3.UP * 0.95
			query.collision_mask = 1
			var head := floor_at + Vector3.UP * 1.6
			if space.intersect_shape(query, 1):
				continue
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(head, head + (_aim_at - head).normalized() * 1.9, 9))
			var clear := true
			for step: Vector3 in [Vector3(0.12, 0, 0), Vector3(-0.12, 0, 0), Vector3(0, 0, 0.12), Vector3(0, 0, -0.12)]:
				player.global_position = floor_at + step
				clear = clear and not gate.stands_in_it(player)
			if hit and gate in [hit.collider, hit.collider.get_parent()] and clear:
				return floor_at
	return Vector3.INF


var _aim_at := Vector3.ZERO


func _look_at_leaf(_gate: Node3D, from: Vector3) -> void:
	_stand(from)
	await _wait(10)
	_face(_aim_at)
	await _wait(4)


func _face(at: Vector3) -> void:
	var to := at - player.head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	player.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())


## Saved shut but unlocked, and what hunts him opens it.
func _test_gates_kept() -> void:
	jose.visits._left = 500.0
	var cage: Gate = level.get_node("Pharmacy/Cage/Gate")
	var glass: AmbulanceDoors = level.get_node("Emergency/AmbulanceDoors/GlassWest")
	var gate: Gate = level.get_node(GATES[0])
	check(gate.get_prompt(player) != "Open the gate" and gate.needed_item(player) == "", "never opened, the reader is dead")
	cage.open(true)
	glass.open(true)
	cage.shut_by_hand()
	glass.shut_by_hand()
	await _wait(100)
	check(not (level.get_node("Pharmacy") as Pharmacy)._padlock.visible, "the padlock stays off")
	var lantern: Lantern = level.find_children("*", "Lantern", true, false).filter(func(one: Lantern) -> bool: return one.lit).front()
	player.global_position = lantern.global_position + Vector3(0.9, 0, 0.9)
	(level.get_node("Saving") as LevelSave).save_here()
	level.queue_free()
	await _wait(2)
	SaveGame.resuming = true
	await _load()
	cage = level.get_node("Pharmacy/Cage/Gate")
	glass = level.get_node("Emergency/AmbulanceDoors/GlassWest")
	check(not cage.is_open and cage.was_opened and cage.get_prompt(player) == "Open the gate", "after CONTINUE the cage is shut, but not locked")
	check(not glass.is_open and glass.was_opened and not glass._seal.visible, "and so is the glass door")
	check(not (level.get_node(GATES[1]) as Gate).was_opened, "what was never opened is still locked")
	check(cage.opens_for_all(), "whatever hunts him can push it open")


## The ambulance door slides shut again, from the inside and from the yard.
func _test_glass() -> void:
	jose.visits._left = 500.0
	var glass: AmbulanceDoors = level.get_node("Emergency/AmbulanceDoors/GlassWest")
	var yard: Yard = level.get_node("Yard")
	var middle := Vector3(38.29, 1.4, -6.01)
	for from: Vector3 in [Vector3(38.3, 0.02, -7.2), Vector3(38.3, 0.02, -4.8)]:
		if not glass.is_open:
			_stand(from)
			await _wait(10)
			_face(middle)
			await _wait(4)
			check(player.interaction_target() == glass and "Push" in glass.get_prompt(player), "from z %.1f: %s" % [from.z, glass.get_prompt(player)])
			glass.interact(player)
			await _wait(100)
		check(glass.is_open and player.interaction_target() == glass, "open, and in reach")
		glass.interact(player)
		await _wait(100)
		check(not glass.is_open and absf(glass.global_position.x - 38.29) < 0.01, "shut")
		check(yard.visible, "he sees the yard through it")
		var ray := PhysicsRayQueryParameters3D.create(Vector3(38.3, 1.2, -7.5), Vector3(38.3, 1.2, -4.5), 1)
		check(not player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(), "nothing gets through")
		check(player.interaction_target() == glass, "and it can be opened again: " + glass.get_prompt(player))
	glass.interact(player)
	await _wait(100)
	_stand(Vector3(38.3, 0.02, -6.0))
	await _wait(3)
	glass.interact(player)
	await _wait(5)
	check(glass.is_open and "in the way" in _message(), "never on him: " + _message())
	# He walks through.
	_stand(Vector3(38.3, 0.02, -7.4), PI)
	Input.action_press("move_forward")
	await _wait(110)
	Input.action_release("move_forward")
	check(player.global_position.z > -5.0, "nothing holds him back in the open doorway")


# ---------------------------------------------------------------- kept

func _test_saved() -> void:
	jose.visits._left = 500.0
	fight.take("pipe", 3)
	fight.take("bottle", 1)
	var id: String = things.lying.keys()[2]
	things.hand_out(things.lying.keys()[0], -5)
	things.land("x1", "knife", 2, Vector3(12, 0, -9), 0.5)
	var doors: DoubleDoor = level.get_node("Lobby").find_children("*", "", true, false).filter(func(one: Node) -> bool: return one is DoubleDoor and one.opens_by_hand and one.required_item != "").front() if level.has_node("Lobby") else null
	var state := things.save_state()
	fight.carry([])
	things.load_state({"belt": [], "things": []})
	check(things.lying.is_empty() and fight.belt.is_empty(), "nothing at all")
	things.load_state(JSON.parse_string(JSON.stringify(state)))
	await _wait(1)
	check(fight.count("pipe") == 1 and fight.count("bottle") == 1 and fight.in_hand().left == 3, "the belt is back")
	check(things.lying.size() == LooseThings.PLACES.size(), "and what lies about: %d" % things.lying.size())
	check(things.lying.has(id) and things.lying.has("x1") and things.lying.x1.left == 2 and not things.lying.has("p0"), "each where it was")
	things.load_state({"belt": [{"kind": "sword", "left": 1}], "things": [["q", "sword", 1, 0, 0, 0, 0]]})
	check(fight.belt.is_empty() and things.lying.is_empty(), "what it does not know it leaves out")
	# With the lantern.
	fight.take("knife", 4)
	var pair: DoubleDoor = level.get_node("Hallway/Doors/FireDoors")
	pair.open(true)
	await pair.shut(0.1)
	var lantern: Lantern = level.find_children("*", "Lantern", true, false).filter(func(one: Lantern) -> bool: return one.lit).front()
	player.global_position = lantern.global_position + Vector3(0.9, 0, 0.9)
	var saver: LevelSave = level.get_node("Saving")
	saver.save_here()
	check(SaveGame.read().unlocked.has(str(level.get_path_to(pair))), "a door that was opened and shut stays unlocked")
	level.queue_free()
	await _wait(2)
	SaveGame.resuming = true
	await _load()
	check(fight.count("knife") == 1 and fight.belt[0].left == 4, "CONTINUE brings the knife back")
	pair = level.get_node("Hallway/Doors/FireDoors")
	check(not pair.is_open and pair.was_opened, "and the doors are shut, but not locked")


# ---------------------------------------------------------------- the others

func _test_nurse() -> void:
	jose.visits._left = 500.0
	var nurse: NightNurse = level.get_node("Nurse")
	_stand(Vector3(20, 4.02, -12), PI / 2)
	nurse.visits.part = VisitDirector.Part.SURVEY
	nurse.visits._left = 30.0
	nurse.turn_up(Vector3(18.2, 4.02, -12), -PI / 2)
	await _wait(3)
	fight.take("pipe", 8)
	await _tap()
	await _wait(18)
	check(nurse.wounds > 2.0 and nurse.state == Hunter.State.HURT, "a pipe staggers the nurse too")
	nurse.hurt(9.0, player.global_position)
	check(nurse.state == Hunter.State.FLEE, "and drives it off")
	await _until(func() -> bool: return nurse.away, 14.0)
	check(nurse.away, "back to where it came from")


func _test_stalker() -> void:
	jose.visits._left = 500.0
	var stalker: Stalker = level.get_node("Stalker")
	stalker.get_node("Director").set_physics_process(false)
	_stand(Vector3(-20, 8.02, -13.5), PI / 2)
	await _wait(5)
	stalker.put(Vector3(-22.0, 8.02, -13.5), 2)
	await _wait(3)
	check(stalker.can_be_hurt(), "out of its hole it can be hit")
	fight.take("knife", 5)
	await _tap()
	await _wait(12)
	check(stalker.wounds > 1.5 and stalker.state == Hunter.State.HURT, "low as it is, a stab reaches it: %.1f" % stalker.wounds)
	stalker.hurt(9.0, player.global_position)
	check(stalker._flees or stalker.leaving, "it has enough and makes for a hole")
	await _until(func() -> bool: return not stalker.is_out(), 25.0)
	check(not stalker.is_out(), "it is gone into the wall")


# ---------------------------------------------------------------- caught with something in his hand

## So many taps a second with a real finger, until the scene is over. Returns how long the struggle took, in s.
func _struggle(taps: float) -> float:
	await _until(func() -> bool: return _scene() != null and _scene().struggling, 2.0)
	check(_scene() != null and _scene().struggling, "everything stands still, and he can fight")
	var ticks := 0
	while is_instance_valid(_scene()) and _scene().struggling and ticks < 600:
		if ticks % roundi(60.0 / taps) == 0:
			for down: bool in [true, false]:
				var touch := InputEventScreenTouch.new()
				touch.index = 2
				touch.position = root.get_final_transform() * Vector2(500, 300)
				touch.pressed = down
				Input.parse_input_event(touch)
		await physics_frame
		ticks += 1
	return ticks / 60.0


func _scene() -> CatchScene:
	for child in level.get_children():
		if child is CatchScene and not child.is_queued_for_deletion():
			return child
	return null


func _test_break_free() -> void:
	var nurse: Hunter = level.get_node("Nurse")
	var stalker: Stalker = level.get_node("Stalker")
	stalker.get_node("Director").set_physics_process(false)
	for one: Array in [[jose, HALL, "pipe", "Dr. Jose"], [nurse, Vector3(22, 4.02, -10.8), "knife", "the nurse"], [stalker, Vector3(-18, 8.02, -13), "pipe", "the stalker"]]:
		var by: Hunter = one[0]
		_stand(one[1], PI / 2)
		fight.may_break_free = true
		fight.carry([{"kind": one[2], "left": 3}, {"kind": "dish", "left": 0}])
		if by == stalker:
			stalker.put(player.global_position + Vector3(1.0, 0, 0), 0)
		else:
			by.visits.part = VisitDirector.Part.SURVEY
			by.visits._left = 30.0
			by.turn_up(player.global_position + Vector3(1.0, 0, 0.4), 0.0)
		by.caught_player.emit()
		var took := await _struggle(5.0)
		check(took > 1.0 and took < 3.0, "five taps a second: free of %s after %.1f s" % [one[3], took])
		await _wait(3)
		check(not player.frozen and player.hud.visible and _scene() == null and not (player.hud.get_node("Black") as Control).visible, "he can move and see, and nothing is black")
		check(fight.kinds() == ["dish"], "the %s is gone, the dish is not" % one[2])
		check("only once" in _message(), _message())
		check(not by.holds and (by.state in [Hunter.State.FLEE, Hunter.State.HURT] or by == stalker and (stalker._flees or stalker.leaving)), "it is badly hurt")
		check(absf(player.head.position.y - player.eye_height()) < 0.01 and player.global_position.distance_to(one[1]) < 0.3, "he stands where he stood: %.2f m off, eyes %.3f m off" % [player.global_position.distance_to(one[1]), player.head.position.y - player.eye_height()])
		await _wait(30)
		check(absf(angle_difference(player.rotation.y, PI / 2)) < 0.05, "and looks where he was going")
		await _wait(120)
		check(not player.frozen, "it does not take him again at once")
		player.global_position = Vector3(0, 0.02, -5)
		by.reset()
		await _wait(5)


func _test_too_slow() -> void:
	for level_name: String in ["easy", "normal", "hard"]:
		Settings.change("difficulty", level_name)
		var slow: float = {"easy": 1.0, "normal": 1.5, "hard": 2.0}[level_name]
		var enough: float = {"easy": 2.5, "normal": 3.0, "hard": 4.0}[level_name]
		for taps: float in [slow, enough]:
			_face_jose(1.2)
			fight.may_break_free = true
			fight.carry([{"kind": "knife", "left": 5}])
			jose.caught_player.emit()
			var took := await _struggle(taps)
			await _wait(3)
			if taps == enough:
				check(not player.frozen and fight.belt.is_empty(), "%s: %.1f taps a second are enough, after %.1f s" % [level_name, taps, took])
				jose.reset()
			else:
				check(player.frozen and fight.kinds() == ["knife"], "%s: %.1f are not, after %.1f s" % [level_name, taps, took])
				await _until(func() -> bool: return not player.frozen, 6.0)
				check("wake up" in _message(), _message())
			await _wait(5)
	Settings.change("difficulty", "normal")


## Only with a blade or a pipe, once, and again after the next lantern.
func _test_break_once() -> void:
	fight.take("dish", 0)
	check(fight.to_break_free().is_empty(), "a dish does not help")
	fight.take("knife", 5)
	fight.take("knife", 2)
	check(fight.to_break_free().get("left") == 2, "it takes the worn knife")
	fight.break_free(fight.to_break_free())
	check(fight.count("knife") == 1 and fight.to_break_free().is_empty(), "not a second time")
	_face_jose(1.2)
	jose.caught_player.emit()
	var ticks := 0
	while player.frozen and ticks < 60:
		await physics_frame
		ticks += 1
		check(ticks > 1 or not _scene().struggling, "the scene goes on by itself")
	check(_scene() == null or not _scene().struggling, "no struggle")
	await _until(func() -> bool: return not player.frozen, 6.0)
	check(fight.may_break_free, "after waking up he may again")
	fight.may_break_free = false
	player.global_position = Vector3(5.8, 4.02, -5.6)
	await _wait(30)
	check(SaveGame.exists() and fight.may_break_free, "and at a lantern")


# ---------------------------------------------------------------- helpers

func _stand(at: Vector3, facing := 0.0) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.rotation.y = facing
	player.head.rotation.x = 0.0


## Dr. Jose before him in the hallway, so far off. way: 1 to the east, -1 to the west.
func _face_jose(far: float, at := HALL, way := -1.0) -> void:
	_stand(at, -PI / 2 * way)
	jose.wounds = 0.0
	jose.visits.part = VisitDirector.Part.SURVEY
	jose.visits._left = 30.0
	jose.turn_up(at + Vector3(far * way, 0, 0), PI / 2 * way)
	fight._rest = 0.0


func _tap() -> void:
	Input.action_press("attack")
	await _wait(3)
	Input.action_release("attack")
	await _wait(1)


## How high he gets, over the place where he stands.
func _jump() -> float:
	var from := player.global_position.y
	var top := 0.0
	Input.action_press("jump")
	for i in 60:
		if i == 3:
			Input.action_release("jump")
		await physics_frame
		top = maxf(top, player.global_position.y - from)
	return top


func _far(who: Node3D) -> float:
	return Vector2(who.global_position.x - player.global_position.x, who.global_position.z - player.global_position.z).length()


func _message() -> String:
	return (player.hud.get_node("Message") as Label).text


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _until(done: Callable, seconds: float) -> void:
	for i in int(seconds * 60):
		if done.call():
			return
		await physics_frame


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failures += int(not ok)
