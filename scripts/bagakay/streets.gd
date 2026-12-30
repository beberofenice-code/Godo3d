class_name Streets
extends TownPart
## Mission 1, the way through the town to the park, where the weapon is, see scripts/bagakay/park.gd: the first of them, and
## the first doorbell. The others in the
## streets stand there from the start, and go where it rings.

const ORDERS := ["put_her", "take_her"]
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
	if not is_held_up():
		_level.talk(["Harry: \"A doorbell? Who rings a doorbell here?\""])


## Every door of the town rings, and there stands somebody, far too tall.
func show_her() -> void:
	if not has_seen_her:
		_is_there = true


func _physics_process(delta: float) -> void:
	if not _is_there or not SharedWorld.leads():
		return
	var her := _level.nicole
	if her.away:
		for one in _level.standing():
			var at := one.global_position
			# From the street before the hardware store he looks east.
			if absf(at.z) < 4.6 and at.x > -42.0 and at.x < -20.0:
				SharedWorld.agree(self, "put_her", [Vector3(at.x + 24.0, 0, 0.6)])
				return
		return
	var face := her.global_position + Vector3.UP * 1.8
	var one := _level.nearest(face)
	var to := face - Bagakay.eye_of(one)
	if _level.looks_from(one).angle_to(to) < 0.45 and not (one is Player and player.frozen):
		_looks_for += delta
	if _looks_for > 2.2 or to.length() < 13.0 or to.length() > 40.0:
		SharedWorld.agree(self, "take_her")


func put_her(there: Vector3) -> void:
	_level.nicole.stand_there(there, PI / 2.0)
	_level.doorbell.ring(there + Vector3(8, 1.4, 3), true)


func take_her() -> void:
	_is_there = false
	has_seen_her = true
	_level.nicole.scream()
	_level.nicole.go_away()
	_level.talk(["Harry: \"What was that? Nobody is that tall.\""])


func next_step() -> GoalKeeper.Step:
	return (_level.part("Park") as ParkChase).first_step()


func save_state() -> Dictionary:
	return {"heard": has_heard, "seen": has_seen_her}


func load_state(state: Dictionary) -> void:
	has_heard = state.heard
	has_seen_her = state.seen
