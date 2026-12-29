extends "res://tests/craben_late.gd"
## The hiding places of Craben, scripts/craben/hiding.gd:
##   godot --headless --path . --fixed-fps 60 -s tests/craben_hide.gd [-- part]
##   (parts: stand, reach, use, hunted, listens, alarm, bosses, told)

const HIDE_PARTS: Array[String] = ["stand", "reach", "use", "hunted", "listens", "alarm", "bosses", "told"]
const ROOMY := 0.3

var hiding: CrabenHiding


func _all() -> Array:
	return HIDE_PARTS


func _begin(at := Vector3(0, 0, -12), mission := 15) -> void:
	await _load(mission, at)
	hiding = level.part("Hiding")
	# On a busy computer the map of the ways takes real time to come.
	for i in 600:
		if not NavigationServer3D.map_get_path(player.get_world_3d().navigation_map, Vector3(0, 4, -12), Vector3(10, 4, -12), true).is_empty():
			break
		OS.delay_msec(5)
		await physics_frame


func _of(kind: String, high: float) -> HidingPlace:
	for i in HidingPlaces.ALL.size():
		if HidingPlaces.ALL[i][0] == kind and is_equal_approx(HidingPlaces.ALL[i][1].y, high):
			return hiding.places[i]
	return null


## Nothing stands in anything, he has room before it, and there is a way there, for them too.
func _test_stand() -> void:
	await _begin()
	check(hiding.places.size() == HidingPlaces.ALL.size() and hiding.places.size() > 30, "%d places" % hiding.places.size())
	var space := player.get_world_3d().direct_space_state
	var map := player.get_world_3d().navigation_map
	for i in hiding.places.size():
		var place: HidingPlace = hiding.places[i]
		var at: Array = HidingPlaces.ALL[i]
		var title := "%s at %s" % [at[0], at[1]]
		if at[0] == "locker":
			var body := CrabenHiding.solid(at)
			var ask := PhysicsShapeQueryParameters3D.new()
			ask.shape = (body.get_child(0) as CollisionShape3D).shape
			ask.transform = Transform3D(Basis(), body.position + Vector3.UP * 0.04)
			ask.collision_mask = 0xffffffff
			ask.exclude = [place.get_rid()]
			var hits := space.intersect_shape(ask)
			if not hits.is_empty():
				check(false, "%s stands in %s" % [title, hits.map(func(one: Dictionary) -> String: return str((one.collider as Node).get_path()))])
			body.free()
		if not player.has_room(place.outside.global_position):
			check(false, "%s: no room before it" % title)
		var there := place.outside.global_position
		if NavigationServer3D.map_get_closest_point(map, there).distance_to(there) > ROOMY:
			check(false, "%s: nobody walks there" % title)
		var path := NavigationServer3D.map_get_path(map, Vector3(0, at[1].y, -12), there, true)
		if path.is_empty() or path[-1].distance_to(there) > ROOMY:
			check(false, "%s: no way there" % title)
	check(true, "looked at all of them")
	for high: float in [-4.0, 0.0, 4.0, 8.0]:
		check(HidingPlaces.ALL.filter(func(one: Array) -> bool: return one[1].y == high).size() >= 7, "enough of them on the floor at %.0f m" % high)


## His hand finds each of them, and nothing else is in the way.
func _test_reach() -> void:
	await _begin()
	for i in hiding.places.size():
		var place: HidingPlace = hiding.places[i]
		var out := place.outside.global_position
		var at: Array = HidingPlaces.ALL[i]
		player.wake_at(out, 0.0, false)
		await _wait(3)
		_look_at(at[1] + Vector3.UP * (1.1 if at[0] == "locker" else 0.6))
		await _wait(3)
		if player.ray.get_collider() != place:
			check(false, "%s at %s: his hand finds %s" % [at[0], at[1], player.ray.get_collider()])
	check(true, "tried all of them")


## In, look, and out again, where he was, with the lamp as before.
func _test_use() -> void:
	await _begin()
	for one: HidingPlace in [_of("locker", 0.0), _of("bed", 4.0), _of("bunk", 4.0), _of("bed", 8.0), _of("locker", -4.0)]:
		player.wake_at(one.outside.global_position, 0.0, false)
		player.switch_light(true)
		await _wait(6)
		_look_at(one.global_position + Vector3.UP * 0.2)
		await _wait(3)
		await _tap("interact")
		await _wait_for(func() -> bool: return player.hidden_in == one, 3.0)
		check(player.hidden_in == one and player.is_away() and not player.flashlight.visible, "in, in the dark: " + one.prompt)
		var eye := player.head.global_position.y - one.outside.global_position.y
		check(eye > 1.3 if one.stands else eye < 0.45, "his eyes are %.2f m high" % eye)
		await _wait(20)
		await _tap("interact")
		await _wait_for(func() -> bool: return not player.frozen, 3.0)
		check(not player.frozen and player.flashlight.visible and player.global_position.distance_to(one.outside.global_position) < 0.4, "and out, with the lamp on")
		await _wait(5)
		check(player.is_on_floor() and player.has_room(player.global_position), "on his feet")


func _bring(at: Vector3, facing := 0.0) -> Sleepless:
	var one := hiding.guest(CrabenPart.SLEEPLESS, "Seeker%d" % hiding.guests.size()) as Sleepless
	one.come(at, facing)
	return one


func _go_in(place: HidingPlace) -> void:
	player.hide_in(place)
	await _wait_for(func() -> bool: return player.hidden_in == place, 3.0)


## Not in front of their eyes.
func _test_hunted() -> void:
	await _begin()
	var place := _of("locker", 0.0)
	var out := place.outside.global_position
	player.wake_at(out, 0.0, false)
	await _wait(5)
	var away := (out - place.global_position) * Vector3(1, 0, 1)
	var one := _bring(out + away.normalized() * 4.0, atan2(away.x, away.z))
	await _wait_for(func() -> bool: return one.threat() >= 1.0, 4.0)
	place.interact(player)
	await _wait(5)
	check(one.threat() >= 1.0 and not player.frozen and "chased" in _says(), "seen: " + _says())
	one.go_away()
	await _wait(3)
	place.interact(player)
	await _wait_for(func() -> bool: return player.hidden_in == place, 3.0)
	check(player.hidden_in == place, "with nobody after him he may")


## One comes up to it, listens, does not find him and goes. The way out is free again, even from one that has nowhere to go.
func _test_listens() -> void:
	for kind: String in ["locker", "bed"]:
		await _begin(Vector3(0, 4, -12))
		var place := _of(kind, 4.0)
		var out := place.outside.global_position
		var ways: Vector3 = hiding._elsewhere(out) as Vector3
		check(ways.distance_to(out) > 4.0, "there is somewhere else to go")
		# In the same room, a few steps before it.
		var away := ((out - place.global_position) * Vector3(1, 0, 1)).normalized()
		var from := NavigationServer3D.map_get_closest_point(player.get_world_3d().navigation_map, out + away * 2.4 + Vector3(0.9, 0, 0))
		await _go_in(place)
		var one := _bring(from)
		await _wait(2)
		one.listen_at(place)
		var struck := [false]
		var came := await _wait_for(func() -> bool:
			struck[0] = struck[0] or one.state == Hunter.State.SWING or one.state == Hunter.State.HUNT
			return one.global_position.distance_to(out) < 1.6, 30.0)
		check(came, "%s: he comes up to it" % kind)
		var gone := await _wait_for(func() -> bool:
			struck[0] = struck[0] or one.state == Hunter.State.SWING or one.state == Hunter.State.HUNT
			return one.global_position.distance_to(out) > CrabenHiding.BLOCKS, 30.0)
		check(gone and not struck[0] and player.hidden_in == place, "and goes, without having found him")
		check(player.wounds.count == 0, "he is not hurt")
		await _wait_for(place.way_out_is_clear, 5.0)
		await player._come_out()
		check(not player.frozen, "he comes out")


## The guards' alarm calls all of them to him, but not while he hides. Afterwards it does again.
func _test_alarm() -> void:
	await _begin(Vector3(0, 0, -4))
	var guards: GuardRoom = level.get_node("GuardRoom")
	var place: HidingPlace = null
	for one in hiding.places:
		if one.stands and one.global_position.distance_to(Vector3(-4.86, 1, -9.58)) < 1.5:
			place = one
	check(place != null and hiding.why_not() == "", "there is one in the lobby")
	var out := place.outside.global_position
	await _go_in(place)
	var many: Array[Sleepless] = []
	for i in 3:
		many.append(_bring(Vector3(-2.0 + 3.0 * i, 0, -8)))
	for i in 60 * 24:
		if i % 150 == 0:
			for one in many:
				one.hear(player.global_position, 120.0)
		await physics_frame
	check(many.all(func(one: Sleepless) -> bool: return one.threat() < 1.0) and player.wounds.count == 0, "called for 24 s, they do not find him")
	check(await _wait_for(place.way_out_is_clear, 12.0), "and do not stand before it for good")
	await player._come_out()
	await _wait(5)
	for one in many:
		one.hear(player.global_position, 120.0)
	check(await _wait_for(func() -> bool: return many.any(func(one: Sleepless) -> bool: return one.threat() >= 1.0), 25.0), "outside they find him again")
	check(guards.stage == GuardRoom.Stage.CLEAR, "the guards' room is as it was")


## Not from Brian, not from Doc, and not beside the generator.
func _test_bosses() -> void:
	await _begin()
	check(hiding.why_not() == "", "in peace he may")
	(level.get_node("DutyRoom") as DutyRoom).stage = DutyRoom.Stage.CHASE
	check(hiding.why_not() == CrabenHiding.NOT_NOW, "not from Brian")
	(level.get_node("DutyRoom") as DutyRoom).stage = DutyRoom.Stage.DONE
	(level.get_node("GeneratorRoom") as GeneratorRoom).stage = GeneratorRoom.Stage.HOLD
	check(hiding.why_not() == CrabenHiding.NOT_NOW, "not while the generator starts")
	(level.get_node("GeneratorRoom") as GeneratorRoom).stage = GeneratorRoom.Stage.ON
	(level.part("DocChase") as DocChase).stage = DocChase.Stage.CHASE
	var place := _of("locker", 0.0)
	player.wake_at(place.outside.global_position, 0.0, false)
	await _wait(2)
	place.interact(player)
	await _wait(3)
	check(not player.frozen and _says() == CrabenHiding.NOT_NOW, "not from Doc: " + _says())
	(level.part("DocChase") as DocChase).stage = DocChase.Stage.DONE
	player.clutched = 1.0
	check(hiding.why_not() == CrabenHiding.HELD, "not while something holds him")


## Told once, and that is kept.
func _test_told() -> void:
	await _begin()
	var place := _of("locker", 0.0)
	await _wait_for(player.hud.is_silent, 12.0)
	player.wake_at(place.outside.global_position, 0.0, false)
	check(await _wait_for(func() -> bool: return hiding.was_told, 6.0) and _says() == CrabenHiding.HOW, _says())
	var state: Dictionary = hiding.save_state()
	hiding.was_told = false
	hiding.load_state(state)
	check(hiding.was_told, "kept")
