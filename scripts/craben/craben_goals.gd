class_name CrabenGoals
extends GoalKeeper
## What Harry has to do next, see docs/story/craben_missions.md. Works like scripts/goals.gd: from the state of the level.

const DESK := Vector3(27.6, 0, -9.0)
const HALL := Vector3(22.5, 0, -10.4)
const BED := Vector3(25.0, 0, -18.45)
const XRAY := Vector3(25.5, 0, -29.0)
const PHARMACY := Vector3(14.5, 0, -9.6)
const CASHIER := Vector3(-11.0, 0, -3.9)
const SECURITY := Vector3(8.0, 0, -2.6)
const LOBBY := Vector3(0, 0, -4.6)
const DUTY := Vector3(13, 0, -30)
const STAIRS := Vector3(18, 0, -6)
const BASEMENT := Vector3(18, -4, -5.5)
const AXE := Vector3(16, -4, -8)
const ARCHIVE := Vector3(8, -4, -5)
const STORE := Vector3(-8, -4, -5)
const GENERATOR := Vector3(1, -4, -33)
const PUMPS := Vector3(12, -4, -34)

@onready var _level: Craben = get_parent()
@onready var _films: CrabenFilms = $"../Films"
@onready var _guard: GuardRoom = $"../GuardRoom"
@onready var _duty: DutyRoom = $"../DutyRoom"
@onready var _archive: Archive = $"../Archive"
@onready var _engine: GeneratorRoom = $"../GeneratorRoom"


func next_step() -> Step:
	var doctor := _level.doctor
	if _has(Craben.KEY):
		return _films_step() if _films.stage != CrabenFilms.Stage.DONE else _guard_step()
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


func _films_step() -> Step:
	match _films.stage:
		CrabenFilms.Stage.SEARCH:
			var have := _player.items.count(CrabenFilms.FILM)
			if have < 3:
				return Step.new("films", 3, "Find the three X-rays (%d of 3)" % have, "They lie in the X-ray room, off the east corridor.",
						"One lies on the X-ray table, one on the floor left of it, and one on the floor near the cabinet.")
			return Step.new("order", 3, "Put the X-rays in order", "The light box hangs in the small room beside them. Each film has a time in its corner.",
					"From left to right: 08:10, 13:40, 19:05. Then switch the box on.")
		CrabenFilms.Stage.HUNG:
			return Step.new("plaster", 3, "Look in the Plaster room", "Its door is in the back wall of the X-ray room. Somebody stands in there, all in plaster.",
					"The key is on his coat. Have the pipe ready, and look at the sink.")
	return Step.new("spills", 3, "Kill what comes out of the sink", "One hit is enough. They bite and draw back: hit them then, or let them come to a door.").at_once()


func _guard_step() -> Step:
	match _guard.stage:
		GuardRoom.Stage.CLEAR:
			return _duty_step()
		GuardRoom.Stage.ALARM:
			return Step.new("lobby", 4, "Get out of the lobby alive", "Four of them, two and two. Keep the benches between you. One bullet into the light is worth two.").at_once()
		GuardRoom.Stage.OPEN:
			return Step.new("gun", 4, "Take the guard's revolver", "It lies on the desk in the security room, and six more bullets beside it. Take a breath first: the alarm will go off.")
	if not _level.door(GuardRoom.PHARMACY).was_opened:
		return Step.new("pharmacy", 4, "Get bandages from the pharmacy", "The pharmacy is off the south corridor, near its east end.")
	if not _guard.has_read:
		return Step.new("guards", 4, "Get the guard's revolver", "The security room, off the lobby, has a lock with a code. The guards write everything down: their book is at the cashier.",
				"The book lies on a desk at the cashier, on the other side of the lobby.")
	return Step.new("code", 4, "Open the security room", "When was she carried out? They write everything down.", "September 8: type 0908.")


func _duty_step() -> Step:
	match _duty.stage:
		DutyRoom.Stage.KEY:
			return Step.new("listen", 5, "Listen", "Something is wrong with the lamps.")
		DutyRoom.Stage.CHASE:
			if DutyRoom.in_stairwell(_player.global_position):
				return Step.new("shut", 5, "Shut the doors behind you", "Turn round and look at them.").at_once()
			return Step.new("run", 5, "Run to the south stairs", "Down the east corridor, the doors at its south end. A shut door holds him for a while. Behind him he sees nothing.").at_once()
		DutyRoom.Stage.DONE:
			return _archive_step()
	if _duty.talks():
		return Step.new("clara", 5, "Talk to Dr. Clara", "Look at her and press INTERACT. She has something for you.")
	if _level.door(DutyRoom.DOOR).was_opened:
		return Step.new("clara", 5, "Talk to the doctor", "Look at her and press INTERACT.")
	return Step.new("duty", 5, "Go to the duty room", "It is in the north corridor, near its east end.")


func _archive_step() -> Step:
	var below := _player.global_position.y < Craben.BELOW
	match _archive.stage:
		Archive.Stage.CLEAR:
			return _engine_step(below)
		Archive.Stage.SEARCH:
			var inside := Archive.DOORS.any(func(title: String) -> bool: return _level.door_below(title).was_opened)
			if inside:
				return Step.new("file", 6, "Find Aliebel's file", "The letters on the shelves are the first letters of the names.", "Aliebel begins with A. The first shelf from the wide doors says A - B.")
			return Step.new("archive", 6, "Break into the archive", "The wide doors beside the axe box, in the north corridor. Dr. Clara said he is asleep. The files will say more.")
		Archive.Stage.FIGHT:
			return Step.new("draggers", 6, "Kill what lies under the shelves", "Three of them, and they grab your leg. Jump when a hand comes, or hit it. The head hurts them most.").at_once()
	if not below:
		return Step.new("basement", 6, "Go down to the basement", "Down the south stairs. The generator is down there, and so are the files of the patients.")
	return Step.new("axe", 6, "Take the fire axe", "It hangs behind glass in the corridor, near the foot of the stairs.", "Break the glass with INTERACT, then take the axe.")


func _engine_step(below: bool) -> Step:
	match _engine.stage:
		GeneratorRoom.Stage.HOLD:
			var left := _engine.left()
			var shown := ceili(left / 10.0) * 10 if left > 10.0 else ceili(left / 5.0) * 5
			return Step.new("hold%d" % shown, 7, "Stay alive for %d seconds" % shown, "Shut the two small doors: they have a bolt. The wide one does not hold them.").at_once()
		GeneratorRoom.Stage.ON:
			return Step.new("next", 8, "Mission 8 comes in the next test version", "The elevators have power now. What you have done is saved.")
	if not below:
		return Step.new("down", 7, "Go back down to the basement", "The generator is down there.")
	if not _engine.fused:
		if _has(GeneratorRoom.FUSE):
			return Step.new("holder", 7, "Put the fuse into the generator", "The generator room is off the wide corridor at the back. The holder is on the front of the machine.")
		return Step.new("fuse", 7, "Find a fuse for the generator", "The medical store lies behind the archive, through the single door in its back wall.", "The fuse lies on a crate at the wall, behind the shelves.")
	if not _engine.tap.done:
		return Step.new("tap", 7, "Open the fuel tap", "The pump room is next to the generator, through the small door on its right.", "The red wheel on the pipe between the tanks. Hold INTERACT until it is open.")
	return Step.new("crank", 7, "Crank the generator", "It is loud, and takes a minute and a half. Shut the two small doors first, and load the revolver.", "Hold INTERACT at the crank until it runs.")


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
		"films":
			return [XRAY]
		"order":
			return [CrabenFilms.BOX]
		"plaster", "spills":
			return [CrabenFilms.DOCTOR]
		"pharmacy":
			return [PHARMACY]
		"guards":
			return [CASHIER, SECURITY]
		"code", "gun":
			return [SECURITY]
		"lobby":
			return [LOBBY]
		"duty", "clara":
			return [DUTY]
		"run", "shut":
			return [STAIRS]
		"basement":
			return [BASEMENT]
		"axe":
			return [AXE]
		"archive", "file", "draggers":
			return [ARCHIVE]
		"down", "holder", "crank":
			return [GENERATOR]
		"fuse":
			return [STORE]
		"tap":
			return [PUMPS]
	return []
