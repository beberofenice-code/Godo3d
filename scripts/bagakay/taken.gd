class_name Taken
extends TownPart
## Missions 23 and 24. When he has the key of the church, a man screams, and Nicole lets go of him: she has taken the
## storekeeper out of his cold room. It rings at two doors at a time, one after the other. At one of them somebody knocks
## back: that is the one she has just carried him past. The third time it is the jeepney on Main Street, and the driver who has
## grown into it.

enum Stage { BEFORE, LISTEN, FIGHT, FREE, DONE }

const ORDERS := ["ring_there", "was_here", "was_not_here", "wake_him", "go_quiet"]
const JEEPNEY := preload("res://scenes/bagakay/jeepney.scn")
const DRIVER := preload("res://scenes/characters/night_driver.tscn")
const JEEP := Transform3D(Basis(Vector3.UP, 1.2), Vector3(31.5, 0, -1.6))
## Where he has grown out of it, and where the storekeeper sits, in the jeepney.
const HOOD := Vector3(0, 0.12, -1.62)
const INSIDE := Vector3(0.0, 0.62, 1.7)
const BACK := Vector3(0, 0, 3.6)
## Each time: where somebody knocks back, and where nobody does.
const DOORS := [[Vector3(20.0, 1.4, -30.0), Vector3(-19.0, 1.4, -34.0)], [Vector3(46.0, 1.4, -4.8), Vector3(26.6, 1.4, 20.0)]]
const FINDS := 5.0
const RINGS_EVERY := 4.6
const KNOCKS_AFTER := 1.5
## Near enough to wake the driver, in m.
const WAKES_HIM := 13.0
const AT_ONCE := 3
const FROM: Array[Vector3] = [Vector3(50, 0, 0), Vector3(23, 0, -14), Vector3(23, 0, 12), Vector3(8, 0, 0)]
const PULLS := 4
const PULL_EVERY := 0.7
const COLD_ROOM := Vector3(31.4, 0.02, 16.0)
const SHE_GOES: Array[Vector3] = [Vector3(5, 0, 0), Vector3(23, 0, 0)]
const FOUND := ["Black hands on the door, and a storekeeper's pencil. She has carried him on.", "His apron lies on the step. She was here a moment ago."]

var stage := Stage.BEFORE
## So many doors he has found.
var found := 0
var pulls := 0
var big: NightDriver
var jeepney: Node3D

var _until_ring := 3.0
var _rings_right := true
var _until_pull := 0.0
## Where he has already found nobody.
var _was_wrong := false
var _voice := AudioStreamPlayer3D.new()
var _solid: StaticBody3D


func lay_out() -> void:
	for i in AT_ONCE:
		guest("Horn%d" % (i + 1), Vector3(-34 + i, 0, 39.5), 0.0, [Vector3(28, 0, 1)], false)
	jeepney = JEEPNEY.instantiate()
	add_child(jeepney)
	jeepney.transform = JEEP
	for one: MeshInstance3D in jeepney.find_children("*", "MeshInstance3D", true, false):
		one.visibility_range_end = 70.0
	_solid = _level.get_node("Town/Jeepney")
	big = DRIVER.instantiate()
	big.name = "NightDriver"
	big.player = player
	big.position = Vector3(-38, 0, 39.5)
	add_child(big)
	big.go_away()
	big.horn_blown.connect(_on_horn)
	big.died.connect(_on_big_died)
	spot(JEEP * (BACK + Vector3(0, 1.3, -0.9)), Vector3(1.6, 1.6, 1.6), "PullOut", _ask_pull, _pull)
	_voice.bus = &"SFX"
	_voice.unit_size = 13.0
	_voice.max_distance = 120.0
	_voice.stream = Doorbell.NEAR
	add_child(_voice)


func _keeper() -> Survivor:
	return _level.someone("Keeper")


func is_fighting() -> bool:
	return stage == Stage.FIGHT


## From scripts/bagakay/park.gd: he has the key, and she lets go of him.
func begin() -> void:
	stage = Stage.LISTEN
	found = 0
	_until_ring = 9.0
	_keeper().be_gone()
	_level.doorbell.is_silent = true
	Sounds.on(player, "man_screams", -2.0)
	if not _level.nicole.away:
		_level.nicole.leave(SHE_GOES)
	_level.talk(["Far away, on Main Street, a man screams. She turns her head, and goes.",
		"Harry: \"The storekeeper! She has him.\"",
		"Harry: \"It rings at two doors. But only at one of them somebody knocks back. That is him.\""])
	_level.checkpoint("the park")


# ---------------------------------------------------------------- 23, by the doorbell
func right() -> Vector3:
	return DOORS[found][0] if found < DOORS.size() else JEEP * Vector3(0, 1.4, 1.0)


func _physics_process(delta: float) -> void:
	_until_pull = maxf(0.0, _until_pull - delta)
	if is_held_up():
		return
	match stage:
		Stage.LISTEN:
			_listen(delta)
		Stage.FIGHT:
			call_all(delta)
			if big.dead and alive().is_empty():
				SharedWorld.agree(self, "go_quiet")


func _far(at: Vector3) -> float:
	return Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length()


## Is one of them there?
func _somebody_near(at: Vector3, far: float) -> bool:
	return _level.any_in(func(his: Vector3) -> bool: return Vector2(at.x - his.x, at.z - his.z).length() < far)


func _listen(delta: float) -> void:
	if not SharedWorld.leads():
		return
	_until_ring -= delta
	if _until_ring <= 0.0:
		_until_ring = RINGS_EVERY
		var knocks := _rings_right or found == DOORS.size() or _was_wrong
		SharedWorld.order(self, "ring_there", [right() if knocks else DOORS[found][1], knocks])
		_rings_right = not _rings_right
	if found == DOORS.size():
		if _somebody_near(JEEP.origin, WAKES_HIM):
			SharedWorld.order(self, "wake_him", [Bagakay.id_of(_level.nearest(JEEP.origin))])
		return
	if _somebody_near(right(), FINDS):
		SharedWorld.order(self, "was_here")
	elif not _was_wrong and _somebody_near(DOORS[found][1], FINDS):
		SharedWorld.order(self, "was_not_here")


func was_here() -> void:
	_level.talk([FOUND[found]])
	found += 1
	_was_wrong = false
	_until_ring = 4.0
	_rings_right = true
	Settings.buzz(40)
	_level.checkpoint("Main Street" if found == DOORS.size() else "the east street")


func was_not_here() -> void:
	_was_wrong = true
	_level.talk(["Nobody. Here it only rang."])
	for one in guests:
		if one.away:
			send(one, FROM)
			break


func ring_there(at: Vector3, knocks: bool) -> void:
	_voice.global_position = at
	_voice.play()
	if not knocks:
		_tell_where(at, "Ding, dong")
		return
	await pause(KNOCKS_AFTER)
	if not is_inside_tree() or stage != Stage.LISTEN:
		return
	Sounds.at(self, "knock", to_local(at), 6.0, 120.0)
	_tell_where(at, "Ding, dong, and somebody KNOCKS")


## For those who play without sound: what it was, and from where.
func _tell_where(at: Vector3, what: String) -> void:
	if not player.hud.is_silent():
		return
	var to := at - player.global_position
	var off := wrapf(atan2(-to.x, -to.z) - player.rotation.y, -PI, PI)
	var where := "before you" if absf(off) < 0.6 else "behind you" if absf(off) > 2.5 else "on your left" if off > 0.0 else "on your right"
	player.hud.show_subtitle("(%s: %s, %s)" % [what, where, "near" if _far(at) < 18.0 else "far off" if _far(at) > 40.0 else "not far"])


# ---------------------------------------------------------------- 24, the jeepney
func wake_him(who: int) -> void:
	stage = Stage.FIGHT
	SharedHunters.hand(big, who)
	big.rise_from(JEEP * Transform3D(Basis(), HOOD))
	_put_keeper_in()
	_level.talk(["The storekeeper: \"In here! In the back! Look out, that is not the hood, THAT IS HIM!\""])


func _put_keeper_in() -> void:
	_keeper().cower_at(JEEP * INSIDE, JEEP.basis.get_euler().y + PI)
	_keeper().collision_layer = 0


func _on_horn() -> void:
	if alive().size() < AT_ONCE:
		for one in guests:
			if one.away or one.dead and not one.is_physics_processing():
				send(one, FROM)
				return


func _on_big_died() -> void:
	_level.talk(["The horn stops."])


func go_quiet() -> void:
	stage = Stage.FREE
	pulls = 0
	_level.talk(["The storekeeper: \"Is he gone? I cannot move. It is all around my legs. Pull!\""])


func _ask_pull() -> String:
	if stage != Stage.FREE or pulls >= PULLS:
		return ""
	return "Pull him out" if _until_pull <= 0.0 else RESTS


func _pull() -> void:
	_until_pull = PULL_EVERY
	pulls += 1
	Sounds.at(self, "veins_slither", to_local(JEEP * INSIDE), 2.0, 25.0)
	Settings.buzz(40)
	if is_me():
		player.jolt(Vector3(0.006, 0.004, 0.006))
	if pulls < PULLS:
		return
	_keeper().stay_at(JEEP * BACK, player)
	stage = Stage.DONE
	_level.checkpoint("Main Street")
	await _level.talk(["The storekeeper: \"That was the night driver. He never got out. He only blew his horn.\"",
		"The storekeeper: \"She will come back for me. Run to the church, and ring it. We all come!\""])
	if is_inside_tree() and stage == Stage.DONE and _keeper().state == Survivor.State.STANDS:
		_send_home()


func _send_home() -> void:
	_keeper().go_along(NavigationServer3D.map_get_path(get_world_3d().navigation_map, _keeper().global_position, COLD_ROOM, true), player)


## It drives away: scripts/bagakay/ride.gd.
func give_jeepney() -> Node3D:
	if is_instance_valid(_solid):
		_solid.queue_free()
	for place: HidingPlace in (_level.part("Hiding") as BagakayHiding).places:
		if place.position.distance_to(JEEP.origin) < 1.5:
			place.collision_layer = 0
	return jeepney


func next_step() -> GoalKeeper.Step:
	match stage:
		Stage.LISTEN:
			var hint := "It rings at two doors. Go to the one where somebody knocks back." if found < DOORS.size() else "Now only one is left, and he knocks. It is on Main Street."
			var answer := ["The first door is on the east street, at its north end, on the left.", "The second door is on Main Street, on the side of the school, near the gate of the town.", "He is in the jeepney in front of the store."]
			return GoalKeeper.Step.new("knocking%d" % found, 23, "Follow the knocking (%d of 3)" % found, hint, answer[found])
		Stage.FIGHT:
			if big.dead:
				return GoalKeeper.Step.new("night_driver", 24, "Break those the horn has called", "Then it is quiet.").at_once()
			return GoalKeeper.Step.new("night_driver", 24, "Break the driver in the jeepney (%d%%)" % ceili(big.part_left() * 100.0), "Keep out of reach of his arms. When he blows the horn he rears up: then shoot, with the big shot if you can.").at_once()
		Stage.FREE:
			return GoalKeeper.Step.new("pull_out", 24, "Pull the storekeeper out (%d of %d)" % [pulls, PULLS], "At the back of the jeepney.").at_once()
	return null


## The fight is not saved: he stands on Main Street once more, and hears the knocking.
func save_state() -> Dictionary:
	return {"stage": stage if stage in [Stage.BEFORE, Stage.DONE] else Stage.LISTEN, "found": found}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	found = int(state.found)


func after_resume() -> void:
	# A save from before she took him.
	if (_level.part("Park") as ParkChase).stage == ParkChase.Stage.DONE:
		stage = Stage.DONE
	if stage == Stage.LISTEN:
		_keeper().be_gone()
		_level.doorbell.is_silent = true
