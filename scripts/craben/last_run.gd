class_name LastRun
extends CrabenPart
## Mission 20 of Craben, "Doc, and the way out". Doc breaks into the sealed room. Harry gets out through the hole, rings
## Bella's bell in the sorting room, and Doc runs straight ahead, through the wall, into the pool of the old cistern. There the
## serum makes him weak. When he is dead the house comes down. Harry takes the man on the stretcher along, and drives.

const ORDERS := ["start", "come_in", "he_runs", "is_stuck", "falls_down", "drive"]
const BRICKS_IN := Vector3(-20, DOWN, -5)
const BRICKS_OUT := Vector3(6, DOWN, -16)
const RUN_SPEED := 4.4
const FINDS_AGAIN := 0.8

const BELL_AT := Vector3(6.35, DOWN + 1.1, -16)
const SORTING := Rect2(6, -18, 6, 4)
const RUNS_FROM := Vector3(10.9, DOWN, -16)
const EAST_WALL := Vector3(11.86, DOWN, -16)
const RUNS := [Vector3(6.2, DOWN, -16), Vector3(2.0, DOWN, -16.2), Vector3(0, DOWN - 0.75, -19.4)]
const POOL := Vector3(0, DOWN, -20)
const SERUM_FOR := 10.0
const SPILLS := 6

const SECONDS := 95.0
const STRETCHER := Vector3(27.6, 0, -13.1)
const AT_DOORS := Vector3(28.7, 0, -14.9)
const DOORS := Vector3(29.75, 1.2, -15)
## Nobody is left behind: so near to them everybody has to be, in m.
const WAITS_FOR := 8.0

const COMES_SAYS := "The wall! Doc has found you. Get out through the hole he made."
const RUN_SAYS := "He is as fast as you walk. Run to the sorting room, and take the bell in your hand."
const RING_SAYS := "He hears it! Get out of his way, to the side!"
const SUNK_SAYS := "He is stuck in the old cistern. Three syringes. Go near him when he has swung."
const SERUM_SAYS: Array[String] = ["The serum! Ten seconds. Everything you have!", "The faces close their eyes. Ten seconds!", "The last one. Ten seconds. End it!"]
const WAKES_SAYS := "He wakes up. Back!"
const DEAD_SAYS := "All the faces breathe out, at once. Then something cracks in the ceiling."
const FALLS_SAYS := "The house comes down. To the ambulance!"
const MAN_SAYS := "He breathes. No name on the card. You cannot leave him here."
const TAKES_SAYS := "Harry: \"Come on. One of you gets out of here.\""
const TOO_LATE := "The ceiling comes down on you."

enum Stage { WAITS, CHASE, CHARGE, POOL, FALLS, RIDE, DONE }

var stage := Stage.WAITS
var left := SECONDS
var has_man := false

var _doc: Doc
var _in: Bricks
var _out: Bricks
var _lost_for := 0.0
var _given := 0
var _stretcher: Node3D
var _next_crack := 0.0
var _told_run := false


func lay_out() -> void:
	_doc = (_level.part("DocChase") as DocChase).doc
	_doc.reached.connect(_on_reached)
	_doc.woke.connect(func() -> void: player.hud.show_message(WAKES_SAYS))
	_doc.died.connect(_on_doc_died)
	_in = _wall(BRICKS_IN)
	_out = _wall(BRICKS_OUT)
	spot(BELL_AT, Vector3(0.5, 1.9, 2.1), "RingHere", func() -> String: return "Ring Bella's bell" if stage == Stage.CHASE else "", _ring)
	spot(POOL + Vector3(0, 1.3, 0.6), Vector3(2.4, 2.6, 2.4), "Serum", _ask_serum, _give_serum)
	for i in SPILLS:
		guest(SPILL, "PoolSpill%d" % (i + 1))
	_level.bullets(Vector3(10.9, DOWN + 0.03, -14.7), 20.0, 6, "SortingBullets")
	_level.shells(Vector3(7.2, DOWN + 0.03, -14.6), 70.0, 6, "SortingShells")
	_level.bandage(Vector3(11.3, DOWN + 0.03, -17.3), 20.0, "SortingBandage")
	_level.bandage(Vector3(4.9, DOWN + 0.03, -14.8), 50.0, "CisternBandage1")
	_level.bandage(Vector3(4.6, DOWN + 0.03, -25.0), 80.0, "CisternBandage2")
	_level.bullets(Vector3(-4.8, DOWN + 0.03, -15.0), 40.0, 6, "CisternBullets")
	_make_stretcher()
	spot(DOORS, Vector3(0.6, 2.2, 2.6), "Ambulance", _ask_doors, _on_doors).alone = true


func _wall(at: Vector3) -> Bricks:
	var one := Bricks.new()
	one.position = at
	one.rotation.y = PI / 2.0
	add_child(one)
	return one


func _make_stretcher() -> void:
	_stretcher = Node3D.new()
	_stretcher.name = "Stretcher"
	_stretcher.position = STRETCHER
	add_child(_stretcher)
	for title: String in ["stretcher", "stretcher_cover"]:
		var one := show_thing(title, Vector3.ZERO)
		shine(one, 0.4)
		one.reparent(_stretcher, false)
		one.position.y = 0.88 if title == "stretcher_cover" else 0.0
	var man: Node3D = preload("res://assets/characters/craben/nameless.glb").instantiate()
	man.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)
	var lies := Node3D.new()
	lies.rotation.y = PI / 2.0
	lies.position = Vector3(0.86, 0.97, 0)
	lies.add_child(man)
	_stretcher.add_child(lies)
	for mesh: MeshInstance3D in man.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 4
		mesh.set_surface_override_material(0, WardPatient.SKIN)
	var one := spot(Vector3.ZERO, Vector3(2.0, 1.2, 0.9), "Nameless", func() -> String: return "Take him with you" if stage == Stage.FALLS and not has_man else "", _take_man)
	one.reparent(_stretcher, false)
	one.position = Vector3(0, 0.8, 0)
	_show_stretcher(false)


func _show_stretcher(on: bool) -> void:
	_stretcher.visible = on


func is_fighting() -> bool:
	return stage in [Stage.CHASE, Stage.CHARGE, Stage.POOL, Stage.FALLS, Stage.RIDE]


# ---------------------------------------------------------------- out of the sealed room

func get_ready() -> void:
	(_level.part("DocChase") as DocChase).lend(true)
	_doc.go_away()


func begin() -> void:
	SharedWorld.agree(self, "start")


func start() -> void:
	if stage != Stage.WAITS:
		return
	stage = Stage.CHASE
	save_now("the sealed room")
	SharedWorld.agree(self, "come_in", [Craben.id_of(_level.nearest(BRICKS_IN))])


func come_in(who: int) -> void:
	SharedHunters.hand(_doc, who)
	_doc.hunt_speed = RUN_SPEED
	_doc.patience = INF
	_told_run = false
	if not _in.is_down:
		_in.break_down(true)
		_doc.break_through(BRICKS_IN, PI / 2.0, false)
	player.hud.show_message(COMES_SAYS)


func _physics_process(delta: float) -> void:
	match stage:
		Stage.CHASE:
			_chase(delta)
		Stage.FALLS:
			_fall_in(delta)


func _chase(delta: float) -> void:
	if _doc.is_coming_through() or _doc.away:
		return
	if not _told_run and player.global_position.x > -19.0:
		_told_run = true
		player.hud.show_message(RUN_SAYS)
	_lost_for = 0.0 if _doc.state in [Hunter.State.HUNT, Hunter.State.SWING, Hunter.State.HURT] else _lost_for + delta
	if _lost_for > FINDS_AGAIN:
		_lost_for = 0.0
		_level.chase(_doc)


# ---------------------------------------------------------------- straight ahead

func _in_sorting(at: Vector3) -> bool:
	return absf(at.y - DOWN) < 1.5 and SORTING.grow(0.4).has_point(Vector2(at.x, at.z))


func _ring() -> void:
	if stage != Stage.CHASE:
		return
	stage = Stage.CHARGE
	Sounds.at(self, "bella_bell", BELL_AT, 2.0, 60.0)
	if is_me():
		Settings.buzz(120)
	player.hud.show_message(RING_SAYS)
	save_now("the sorting room")
	_set_him_running()


## Every phone lets him run by itself, but from the same place.
func _set_him_running() -> void:
	SharedWorld.agree(self, "he_runs", [_in_sorting(_doc.global_position) and not _doc.away])


func he_runs(is_here: bool) -> void:
	_doc.is_sunk = false
	if is_here:
		# He is in here already: a step back for the run.
		_doc.charge(PackedVector3Array(RUNS))
		_doc._run_after = 1.9
		var way := _doc.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		way.tween_property(_doc, "global_position", RUNS_FROM, 1.0).set_trans(Tween.TRANS_SINE)
		way.parallel().tween_property(_doc, "rotation:y", PI / 2.0, 0.6)
		_doc._comes = way
		return
	await pause(1.0)
	if stage != Stage.CHARGE:
		return
	_doc.go_away()
	_doc.break_through(EAST_WALL, PI / 2.0)
	await pause(1.7)
	if stage != Stage.CHARGE:
		return
	_doc._through = false
	_doc.charge(PackedVector3Array(RUNS))


func _on_reached(to_come: int) -> void:
	if to_come == 2:
		_out.break_down(true)
		player.jolt(Vector3(0.10, 0.03, 0.08))
		Settings.buzz(700)
	elif to_come == 0:
		_doc.sink_in()
		Sounds.at(_doc, "splash", Vector3.ZERO, 4.0, 45.0)
		SharedWorld.agree(self, "is_stuck")


func is_stuck() -> void:
	if stage != Stage.CHARGE:
		return
	stage = Stage.POOL
	_given = 0
	if not _out.is_down:
		_out.break_down(true)
	_doc.be_in_pool(RUNS[-1])
	player.hud.show_message(SUNK_SAYS)
	save_now("the sorting room")


# ---------------------------------------------------------------- in the pool

func _ask_serum() -> String:
	return "Give him the serum" if stage == Stage.POOL and _doc.calms <= 0.0 and player.items.has("serum") else ""


func _give_serum() -> void:
	player.items.erase("serum")
	_doc.calm(SERUM_FOR)
	if is_me():
		Sounds.on(player, "take", 0.0)
		Settings.buzz(150)
	player.hud.show_message(SERUM_SAYS[mini(_given, 2)])
	for k in 2:
		var one: Spill = guests[(_given * 2 + k) % guests.size()]
		if one.away and not one.dead:
			var side := 1.0 if k else -1.0
			SharedHunters.hand(one, by)
			one.climb_out(POOL + Vector3(1.6 * side, 0.15, 1.2), POOL + Vector3(3.6 * side, 0, 2.6))
	_given += 1


func _on_doc_died() -> void:
	if stage != Stage.POOL:
		return
	for one in guests:
		if not one.away and not one.dead and not one.puppet:
			one.hurt(5.0, POOL)
	player.hud.show_message(DEAD_SAYS)
	await pause(3.6)
	SharedWorld.agree(self, "falls_down")


func falls_down() -> void:
	if stage != Stage.POOL:
		return
	left = SECONDS
	stage = Stage.FALLS
	_free_way()
	_show_stretcher(true)
	player.wounds.heal_all()
	save_now("the old cistern")
	player.hud.show_message(FALLS_SAYS)


# ---------------------------------------------------------------- the house comes down

## He shut the south stairs behind him when Brian came. The bolt does not hold when the walls move.
func _free_way() -> void:
	var stairs := _level.door(DutyRoom.STAIRS)
	stairs.required_item = ""
	stairs.opens_by_hand = true
	stairs.open()


func _fall_in(delta: float) -> void:
	if player.is_away() and not Network.in_match():
		return
	left -= delta
	_next_crack -= delta
	if _next_crack <= 0.0:
		_crack()
	if left <= 0.0:
		left = 20.0
		if player.is_down():
			return
		player.hud.show_message(TOO_LATE)
		player.throw_down(player.global_position + player.global_basis.z)
		while player.wounds.deadly and not player.wounds.is_dead():
			player.wounds.take()


func _crack() -> void:
	var late := 1.0 - left / SECONDS
	_next_crack = lerpf(6.5, 3.2, late)
	Sounds.on(player, "house_falls", -9.0 + 7.0 * late)
	var much := 0.02 + 0.04 * late
	player.jolt(Vector3(much, much * 0.5, much))
	Settings.buzz(350)
	var ahead := -player.global_basis.z
	for i in 2:
		var at := player.global_position + ahead * randf_range(1.5, 5.0) + ahead.cross(Vector3.UP) * randf_range(-1.6, 1.6)
		Puffs.burst(self, at + Vector3.UP * 2.8, Bricks.DUST, 14, 1.0, 1.8, 1.2)
	if Power.is_on:
		Power.glimmer(randf_range(0.25, 0.6))
		await pause(0.16)
		Power.glimmer(1.0)


func _take_man() -> void:
	has_man = true
	Sounds.at(_stretcher, "cloth", Vector3.UP)
	Sounds.at(_stretcher, "gurney", Vector3.UP * 0.4)
	player.hud.show_subtitle(TAKES_SAYS)
	_stretcher.create_tween().tween_property(_stretcher, "position", AT_DOORS, 1.6).set_trans(Tween.TRANS_SINE)


func _ask_doors() -> String:
	return "" if stage != Stage.FALLS else "Drive the ambulance out" if has_man else "Look at the stretcher"


func _on_doors() -> void:
	if not has_man:
		player.hud.show_message(MAN_SAYS)
	elif not _level.all_in(func(at: Vector3) -> bool: return at.distance_to(DOORS) < WAITS_FOR):
		player.hud.show_message(NOT_ALL)
	else:
		SharedWorld.order(self, "drive")


func drive() -> void:
	if stage != Stage.FALLS:
		return
	stage = Stage.RIDE
	player.frozen = true
	player.velocity = Vector3.ZERO
	var closing := CrabenClosing.new()
	_level.add_child(closing)
	closing.play(player)
	stage = Stage.DONE


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"stage": stage}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	if stage >= Stage.CHARGE:
		_in.break_down(false)
	if stage >= Stage.POOL:
		_out.break_down(false)
		WallHole.make(self, EAST_WALL, -PI / 2.0)
	if stage == Stage.DONE or stage == Stage.RIDE:
		stage = Stage.FALLS


func after_resume() -> void:
	if stage == Stage.WAITS:
		# He laid the band into the blanket, and then the phone was off.
		if (_level.part("SealedRoom") as SealedRoom).stage == SealedRoom.Stage.DONE:
			get_ready()
			await pause(3.0)
			begin()
		return
	get_ready()
	_doc.life = Doc.LIFE
	_doc.patience = INF
	_doc.hunt_speed = RUN_SPEED
	match stage:
		Stage.CHASE:
			await pause(2.5)
			SharedWorld.agree(self, "come_in", [Craben.id_of(_level.nearest(BRICKS_IN))])
		Stage.CHARGE:
			await pause(1.2)
			player.hud.show_message(RING_SAYS)
			_set_him_running()
		Stage.POOL:
			_doc.turn_up(RUNS[-1], PI)
			_doc.sink_in()
			_given = 0
			player.hud.show_message(SUNK_SAYS)
		Stage.FALLS:
			_doc.turn_up(RUNS[-1], PI)
			_doc.is_sunk = true
			_doc.is_dead = true
			_doc._lie_dead()
			_free_way()
			_show_stretcher(true)
			left = SECONDS
			player.hud.show_message(FALLS_SAYS)
