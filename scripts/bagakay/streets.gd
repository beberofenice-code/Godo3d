class_name Streets
extends TownPart
## Mission 1, the way into the town: something to hit with, the first of them, and the first doorbell. The others in the
## streets stand there from the start, and go where it rings.

const FIRST_BELL := Vector3(50, 1.4, 4.6)

var has_heard := false
## Nicole, far off, on his way out of the hardware store.
var has_seen_her := false

var _looks_for := 0.0
var _is_there := false


func lay_out() -> void:
	guest("First", Vector3(40.5, 0, -1.2), -PI / 2.0 - 0.5, [Vector3(40, 0, 1), Vector3(46, 0, 0), Vector3(37, 0, 3)])
	guest("AtThePark", Vector3(4.0, 0, -2.4), 0.4, [Vector3(4, 0, 0), Vector3(-6, 0, -1), Vector3(9, 0, 2)])
	guest("AtTheStop", Vector3(-22.5, 0, 4.5), 2.4, [Vector3(-22, 0, 0), Vector3(-23, 0, 14), Vector3(-30, 0, 0)])
	guest("AtTheWall", Vector3(23.4, 0, 27.0), 1.2, [Vector3(23, 0, 24), Vector3(22, 0, 33), Vector3(30, 0, 33)])
	guest("BehindTheHouses", Vector3(-14.5, 0, 32.4), 0.2, [Vector3(-14, 0, 33), Vector3(-2, 0, 32), Vector3(-22, 0, 33)])
	_level.doorbell.rang.connect(_on_rang)


func _on_rang(_at: Vector3) -> void:
	if has_heard:
		return
	has_heard = true
	await pause(3.4)
	if not player.frozen:
		_level.talk(["Harry: \"A doorbell? Who rings a doorbell here?\""])


## Every door of the town rings, and there stands somebody, far too tall.
func show_her() -> void:
	if not has_seen_her:
		_is_there = true


func _physics_process(delta: float) -> void:
	if not _is_there:
		return
	var her := _level.nicole
	if her.away:
		var at := player.global_position
		# From the street before the hardware store he looks east.
		if absf(at.z) < 4.6 and at.x > -42.0 and at.x < -20.0:
			var there := Vector3(at.x + 24.0, 0, 0.6)
			her.stand_there(there, PI / 2.0)
			_level.doorbell.ring(there + Vector3(8, 1.4, 3), true)
		return
	var to := her.global_position + Vector3.UP * 1.8 - player.head.global_position
	if (-player.head.global_basis.z).angle_to(to) < 0.45 and not player.frozen:
		_looks_for += delta
	if _looks_for > 2.2 or to.length() < 13.0 or to.length() > 40.0:
		_is_there = false
		has_seen_her = true
		her.scream()
		her.go_away()
		_level.talk(["Harry: \"What was that? Nobody is that tall.\""])


func next_step() -> GoalKeeper.Step:
	if not _level.door("Store").was_opened and not (_level.part("Store") as Store).has_told and player.fight.in_hand().is_empty() and not guests[0].dead and player.global_position.x > 30.0:
		return GoalKeeper.Step.new("weapon", 1, "Find something to hit with", "Look on the street, beside the blue tricycle.", "The tricycle stands on the left, ten steps from the gate. An iron pipe lies on the ground beside it.")
	return null


func save_state() -> Dictionary:
	return {"heard": has_heard, "seen": has_seen_her}


func load_state(state: Dictionary) -> void:
	has_heard = state.heard
	has_seen_her = state.seen
