class_name DocChase
extends CrabenPart
## Mission 10 of Craben, "Doc knocks": he comes through the wall of the north corridor in the basement, and Harry runs to the
## second floor by the main stairs. Brian's name tag opens the staff doors up there, and shut, they hold. Now and then Doc
## walks through a corridor later on.

const ORDERS := ["begin", "is_shut", "end_it", "walk_by"]
const DOC := preload("res://scenes/characters/doc.tscn")
const HOLE := Vector3(-14.0, DOWN, -29.86)
const STAIRS := "x -13 -14"
const SHUT_UP := "STAFF ONLY. There is a slot for a name tag."
const COMES_SAYS := "The wall! Run to the main stairs, and up!"
const LOCK_HOLDS := "The lock snaps shut. He beats on it once, twice. Then his steps go down again."
const LOST_HIM := "He does not fit through. His steps go away."
const HARRY_SAYS := "Harry: \"Faces. All of him is faces. Those are the ones who had to wait.\""
const WALKS_BY := "The floor trembles. Heavy steps."

const FINDS_AGAIN := 1.2
const PATIENCE := 80.0
const BEATS_ON := 7.0
## He walks by after so long at the earliest, and at the latest, in s.
const EVERY := Vector2(260.0, 420.0)
const NOT_NEARER := 17.0
## From where to where, on the first and second floor.
const WALKS := [[Vector3(-15, 0, -28), Vector3(18, 0, -28)], [Vector3(18, 0, -28), Vector3(-18, 0, -28)], [Vector3(18, 0, -38), Vector3(18, 0, -10)], [Vector3(-18, 0, -3), Vector3(-18, 0, -28)],
		[Vector3(-15, 0, -12), Vector3(15, 0, -12)], [Vector3(18, 0, -9), Vector3(18, 0, -36)], [Vector3(-18, 0, -28), Vector3(-18, 0, -3)]]

enum Stage { READY, CHASE, DONE }

var stage := Stage.READY
var doc: Doc

var _lost_for := 0.0
var _shut_for := -1.0
var _until_walk := 300.0
var _walks := false
var _lent := false


func lay_out() -> void:
	doc = DOC.instantiate()
	doc.name = "Doc"
	doc.player = player
	add_child(doc)
	doc.go_away()
	doc.left.connect(_on_left)
	for floor_name: String in ["Basement", "FirstFloor", "SecondFloor", "ThirdFloor"]:
		for door: DoubleDoor in _level.get_node(floor_name + "/Doors").get_children():
			if door.get_node_or_null("LeafLeft") == null or door.get_node_or_null("LeafRight") == null:
				doc.narrow.append(door)
	var up := _level.door_up(STAIRS)
	_level.lock(up, BrianFight.BADGE, "Hold the name tag to the slot", SHUT_UP)
	up.closed.connect(_on_shut)
	_until_walk = randf_range(EVERY.x, EVERY.y)


func is_fighting() -> bool:
	return stage == Stage.CHASE or not doc.away and not _walks


## Somebody else decides about him for a while: the laboratory.
func lend(on: bool) -> void:
	_lent = on
	_walks = false
	_until_walk = randf_range(EVERY.x, EVERY.y)


func _in_corridor(at: Vector3) -> bool:
	return at.y < -2.0 and at.x > -19.7 and at.x < -16.0 and at.z > -33.6 and at.z < -20.0


func is_up(at: Vector3) -> bool:
	return at.y > 3.5 and at.z > -13.9


func _physics_process(delta: float) -> void:
	match stage:
		Stage.READY:
			if player.items.has(BrianFight.BADGE) and _level.any_in(_in_corridor) and not player.frozen:
				SharedWorld.agree(self, "begin", [Craben.id_of(_level.nearest(HOLE))])
		Stage.CHASE:
			_chase(delta)
		Stage.DONE:
			if not _lent:
				_walk_by(delta)


func begin(who: int) -> void:
	if stage != Stage.READY:
		return
	stage = Stage.CHASE
	_shut_for = -1.0
	doc.go_away()
	SharedHunters.hand(doc, who)
	doc.patience = PATIENCE
	doc.break_through(HOLE, PI)
	player.hud.show_message(COMES_SAYS)


func _chase(delta: float) -> void:
	# He does not lose him that easily this time: his patience ends it, or the door.
	_lost_for = 0.0 if doc.state in [Hunter.State.HUNT, Hunter.State.SWING, Hunter.State.HURT] else _lost_for + delta
	if _lost_for > FINDS_AGAIN and not doc.is_coming_through():
		_lost_for = 0.0
		_level.chase(doc)
	if _shut_for < 0.0:
		return
	_shut_for += delta
	if _shut_for > BEATS_ON:
		SharedWorld.agree(self, "end_it", [LOCK_HOLDS])


## Behind him, and Doc is still on the stairs.
func _on_shut() -> void:
	if stage != Stage.CHASE or not _level.any_in(is_up) or is_up(doc.global_position):
		return
	if _level.all_in(is_up):
		SharedWorld.agree(self, "is_shut")
	else:
		player.hud.show_message(DutyRoom.NOT_ALL)


func is_shut() -> void:
	if stage != Stage.CHASE:
		return
	_level.door_up(STAIRS).holds_them = true
	_shut_for = 0.0


func _on_left() -> void:
	if stage == Stage.CHASE:
		SharedWorld.order(self, "end_it", [LOST_HIM])
	elif stage == Stage.DONE and _walks:
		doc.patience = INF


func end_it(says: String) -> void:
	if stage != Stage.CHASE:
		return
	stage = Stage.DONE
	_shut_for = -1.0
	if _level.door_up(STAIRS).holds_them:
		doc.go_away()
	else:
		_walks = true
		doc.retreat(PackedVector3Array([Vector3(-18, UP if doc.global_position.y > 2.0 else doc.global_position.y, -28)]))
	player.hud.show_message(says)
	_level.checkpoint("the second floor" if player.global_position.y > 2.0 else "the stairs")
	await pause(5.0)
	_level.door_up(STAIRS).holds_them = false
	player.hud.show_subtitle(HARRY_SAYS)


# ---------------------------------------------------------------- later on

func _walk_by(delta: float) -> void:
	if not doc.away:
		if _walks and SharedWorld.leads() and doc.state == Hunter.State.PATROL and (doc.has_strolled() or not _seen_now() and doc.global_position.distance_to(_level.nearest(doc.global_position).global_position) > 24.0) and not _seen_now():
			_walks = false
			_level.send_away(doc)
			_until_walk = randf_range(EVERY.x, EVERY.y)
		return
	_walks = false
	_until_walk -= delta
	if _until_walk > 0.0:
		return
	_until_walk = 20.0
	if not SharedWorld.leads():
		return
	var him := _level.next_one()
	var high := him.global_position.y
	var floor_at := 0.0 if absf(high) < 0.6 else UP if absf(high - UP) < 0.6 else INF
	if floor_at == INF or not _level.is_quiet() or _level.is_busy():
		return
	var ways := WALKS.duplicate()
	ways.shuffle()
	for way: Array in ways:
		var from: Vector3 = way[0] + Vector3.UP * floor_at
		if from.distance_to(_level.nearest(from).global_position) > NOT_NEARER and not sees(from):
			SharedWorld.agree(self, "walk_by", [from, way[1] + Vector3.UP * floor_at, Craben.id_of(him)])
			return


func walk_by(from: Vector3, to: Vector3, who := 1) -> void:
	SharedHunters.hand(doc, who)
	_walks = true
	doc.patience = 22.0
	doc.stroll(from, PackedVector3Array([to]))
	player.hud.show_message(WALKS_BY)


func _seen_now() -> bool:
	return _level.is_looked_at(doc.global_position, 1.2)


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"stage": stage}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	if stage == Stage.CHASE:
		stage = Stage.READY
	if stage == Stage.DONE:
		WallHole.make(self, HOLE, 0.0)
