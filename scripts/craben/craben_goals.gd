class_name CrabenGoals
extends GoalKeeper
## What Harry has to do next, see docs/story/craben_missions.md. Works like scripts/goals.gd: from the state of the level.

const DESK := Vector3(27.6, 0, -9.0)
const HALL := Vector3(22.5, 0, -10.4)
const BED := Vector3(25.0, 0, -18.45)

@onready var _level: Craben = get_parent()


func next_step() -> Step:
	var doctor := _level.doctor
	if _has(Craben.KEY):
		return Step.new("look_round", 2, "Look round the first floor", "The key opens the doors out of Emergency. Mission 3 comes in the next test version.")
	if doctor.dead:
		return Step.new("key", 2, "Take the doctor's key", "It fell on the floor beside him.").at_once()
	if not doctor.drinks:
		if _player.fight.in_hand():
			return Step.new("fight", 2, "Defend yourself", "The light in his chest is where it hurts him.").at_once()
		return Step.new("weapon", 2, "Find something to hit with", "An iron pipe lies on the bed at the back wall.").at_once()
	if _level.hall.was_opened:
		return Step.new("pipe", 2, "Take the iron pipe from the bed", "On the bed at the back wall of the hall, on the right of the curtain. Go slowly: he drinks, and hears little.",
				"Crouch, go round the cart to the back wall, look at the bed and take the pipe.")
	if not _player.has_light:
		return Step.new("light", 1, "Find a light", "A flashlight lies on the desk, below the notice board.", "Turn right at the benches. The desk stands at the wall with the clock. Look at the flashlight and press INTERACT.")
	if not _level.has_read:
		return Step.new("book", 1, "Read the book on the desk", "It lies open beside the place where the flashlight was.")
	return Step.new("hall", 1, "Open the doors to the Emergency hall", "The doors in the same wall as the desk, on its left.")


func places() -> Array:
	if step == null or Difficulty.now() == "hard":
		return []
	match step.id:
		"light", "book":
			return [DESK]
		"hall":
			return [HALL]
		"pipe", "weapon":
			return [BED]
		"fight", "key":
			return [_level.doctor.global_position]
	return []
