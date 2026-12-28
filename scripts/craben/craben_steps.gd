class_name CrabenSteps
extends FirstSteps
## The first minutes in Craben: look, walk, take, light, hit, and step back. The later ones wait until he can use them.

## So near something he can take, in m.
const NEAR := 3.2


func _ready() -> void:
	order = [Tip.LOOK, Tip.WALK, Tip.TAKE, Tip.LIGHT, Tip.HIT, Tip.BACK]
	super()


func _is_time() -> bool:
	match tip:
		Tip.TAKE:
			return _player.has_light or _player.global_position.distance_to(CrabenGoals.DESK) < NEAR
		Tip.LIGHT:
			return _player.has_light
		Tip.HIT:
			return _player.fight.can_act()
		Tip.BACK:
			var doctor := (get_parent() as Craben).doctor
			return doctor.dead or doctor.state == Hunter.State.HUNT or doctor.state == Hunter.State.SWING
	return true


func _has_done() -> bool:
	match tip:
		Tip.TAKE:
			return _player.has_light
		Tip.HIT, Tip.BACK:
			return _since > READS or (get_parent() as Craben).doctor.dead
	return super()
