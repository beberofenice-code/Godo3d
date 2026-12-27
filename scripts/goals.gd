class_name Goals
extends Node
## Tells the player what to do next, through all ten missions, on the line at the top of the screen.
##
## It saves nothing: a few times a second it works out the step from the state of the level, the last mission first. So it
## is also right after loading any save, in the third floor start, and when somebody does things in another order.
## A step that takes long gets a hint, and later the answer, if there is one.

## The seconds on one step until the hint comes, and until the answer, are in scripts/difficulty.gd. They stand still while
## he is hunted. On HARD there is neither.
const LOOK_EVERY := 0.25
const BASEMENT := -2.0
const SECOND_FLOOR := 3.0
const THIRD_FLOOR := 7.0
## West of here, in the basement, is not the morgue.
const MORGUE_FROM := 30.0
const TAG_PLACES: Array[String] = ["first", "second", "third", "last"]

## One thing to do. Kept short: the goal is one line on a phone, the hint three at most.
class Step:
	var id: String
	var mission: int
	var goal: String
	var hint: String
	var answer: String
	## No time to lose: the hint is there from the start.
	var urgent := false

	func _init(an_id: String, a_mission: int, a_goal: String, a_hint: String, an_answer := "") -> void:
		id = an_id
		mission = a_mission
		goal = a_goal
		hint = a_hint
		answer = an_answer

	func at_once() -> Step:
		urgent = true
		return self


## Seconds spent on each step, by its id. Kept when he is caught and the level starts again from the save.
static var waited := {}

var step: Step

var _until_look := 0.0

@onready var _player: Player = $"../Player"
@onready var _lock: TimeLock = $"../Emergency/TriageBooth/Cabinet"
@onready var _red_doors: DoubleDoor = $"../Emergency/Quarantine/Doors"
@onready var _fuse_box: FuseBox = $"../Emergency/FuseBox"
@onready var _fire_doors: DoubleDoor = $"../Hallway/Doors/FireDoors"
@onready var _diagnostics: DoubleDoor = $"../Hallway/Doors/DiagnosticsDoors"
@onready var _to_hallway: DoubleDoor = $"../Lobby/Doors/ToHallway"
@onready var _to_waiting: DoubleDoor = $"../Lobby/Doors/ToWaitingRoom"
@onready var _front_doors: FrontDoors = $"../Lobby/Doors/MainDoors"
@onready var _television: Television = $"../WaitingRoom/Television/Set"
@onready var _to_pharmacy: DoubleDoor = $"../Pharmacy/CorridorDoor"
@onready var _staff_door: DoubleDoor = $"../Pharmacy/StaffDoor"
@onready var _scale: Compound = $"../Pharmacy/Counter/Compound"
@onready var _cage: Gate = $"../Pharmacy/Cage/Gate"
@onready var _films: XrayFilms = $"../Radiology/Lightboxes/Puzzle"
@onready var _tuner: MriTuner = $"../Radiology/Console/Tuner"
@onready var _laundry: LaundryRoom = $"../LaundryRoom"
@onready var _boilers: BoilerRoom = $"../BoilerRoom"
@onready var _landing: Landing = $"../Landing"
@onready var _monitor: HeartMonitor = $"../Room204/Bedside/MonitorB"
@onready var _yard: Yard = $"../Yard"
@onready var _third_floor: ThirdFloor = $"../ThirdFloor"
@onready var _tape: CassettePlayer = $"../ChildrensRoom/Tray/Cassette"
@onready var _cell: PaddedCell = $"../PaddedCell"
@onready var _rose: RoseWindow = $"../Chapel/Window/Rose"
@onready var _surgery: SurgerySuite = $"../SurgerySuite"
@onready var _morgue: Morgue = $"../Morgue"
@onready var _stair_gate: Gate = $"../LaundryRoom/Stair/Gate"
## Gone once it has been taken.
@onready var _bone_saw: Node3D = $"../Morgue/BoneSaw"
@onready var _exterior: Exterior = $"../Exterior"
## Not there in a quarantine shift.
@onready var _patients: Patients = $"../Patients"


func _ready() -> void:
	add_to_group("goals")
	if not SaveGame.resuming:
		waited.clear()


func _physics_process(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOK_EVERY
		_look()
	if step == null:
		return
	if not _player.heart.hunted and (not _player.frozen or _player.puzzle):
		waited[step.id] = waited.get(step.id, 0.0) + delta
	_show_help()


## What there is to do now, or null once it is over.
func next_step() -> Step:
	if ShiftDirector.is_on():
		return ShiftDirector.it.next_step()
	if _exterior.walking:
		return _evacuate()
	if _front_doors.is_open:
		return null
	if _boilers.crawl.state == VeinCrawl.State.CRAWLING:
		return Step.new("run", 10, "RUN to the door you came in by!", "Right along the back wall to the corner, then right again. Stay off the veins.").at_once()
	if _boilers.crawl.state == VeinCrawl.State.SEALED:
		return _way_out()
	if _laundry.clear:
		return _basement()
	var height := _player.global_position.y
	var stairs := _landing.third_floor_gate
	if stairs.is_open or stairs.is_on_stairs(_player) or _third_floor.released or height > THIRD_FLOOR:
		return _upstairs()
	var elevator := _boilers.elevator
	if elevator.spent or elevator.place == Elevator.At.UPSTAIRS or height > SECOND_FLOOR:
		return _mission_6()
	if _laundry.snapped or height < BASEMENT:
		return _mission_5()
	if not _red_doors.was_opened:
		return _mission_1()
	if not _to_pharmacy.was_opened:
		return _mission_2()
	if not _diagnostics.was_opened:
		return _mission_3()
	return _mission_4()


func _mission_1() -> Step:
	if _has("bolt_cutters"):
		return Step.new("chain", 1, "Cut the chain on the red EXIT doors", "They are at the left end of Emergency, seen from the ambulance doors. Go close and press INTERACT.")
	if _lock.solved:
		return Step.new("cutters", 1, "Take the bolt cutters from the cabinet", "The cabinet in the triage booth is open now. Look at the cutters and press INTERACT.")
	if not _lock.knows_log:
		return Step.new("log", 1, "Read the ambulance log in the triage booth", "The booth is the glass room on the left of where you started. Its doorway is on the far side. The log hangs beside the cabinet.")
	var color := _lock.right_color
	var tag := "The four tags hang along the back wall. %s is the %s from the left." % [TimeLock.COLORS[color], TAG_PLACES[color]]
	var clock := "The ward clock hangs high up, right of the red EXIT doors. It has only a minute hand."
	if not _lock.knows_tags[color] and not _lock.knows_minute:
		return Step.new("tag_and_clock", 1, "Find the %s tag (hour) and the ward clock (minute)" % TimeLock.COLORS[color], tag + " " + clock)
	if not _lock.knows_tags[color]:
		return Step.new("tag", 1, "Find the hour on the %s tag" % TimeLock.COLORS[color], tag)
	if not _lock.knows_minute:
		return Step.new("clock", 1, "Find the minute on the ward clock", clock)
	return Step.new("lock", 1, "Set the time you found on the cabinet lock", "Hour hand to %d, minute hand to %d minutes. Then press TRY THE LOCK." % [_lock.hours[color], _lock.right_minute])


func _mission_2() -> Step:
	if _has("key_pharmacy"):
		return Step.new("corridor", 2, "Unlock the pharmacy corridor", "The doors are at the far end of the waiting room, left of the soda machine.")
	if not _fire_doors.was_opened or not _to_hallway.was_opened:
		return Step.new("lobby", 2, "Follow the hallway to the lobby", "Straight on through every pair of doors. Do not run: Dr. Jose hears it.")
	if not _to_waiting.was_opened:
		return Step.new("waiting_room", 2, "Cross the lobby to the waiting room", "The waiting room doors are straight across from the hallway doors.")
	if _television.solved:
		return Step.new("coin_return", 2, "Take the key from the smashed soda machine", "It is at the far end of the waiting room. Crouch and look low, at the coin return.")
	var tape_note := "The tape is on a note on the leaflet rack, by the right wall."
	var channel_note := "The channel is on a note on the lit vending machine, at the far end."
	if not _television.knows_tape and not _television.knows_channel:
		return Step.new("tv_notes", 2, "Find two notes about the waiting room TV", tape_note + " " + channel_note)
	if not _television.knows_tape:
		return Step.new("tape_note", 2, "Find out which tape the TV needs", tape_note)
	if not _television.knows_channel:
		return Step.new("channel_note", 2, "Find out which channel the TV needs", channel_note)
	return Step.new("tv", 2, "Play tape %d on the TV at %.1f MHz" % [_television.right_tape, _television.right_channel / 10.0], "The TV hangs right of the lobby doors. Put the tape in, turn the dial until the picture is clear, then press PLAY.")


func _mission_3() -> Step:
	if _has("key_diagnostics"):
		if not _staff_door.was_opened and _is_in_pharmacy():
			return Step.new("staff_door", 3, "Unbolt the staff door to get out", "The staff door is left of the counter, seen from inside. It opens only from in here.")
		return Step.new("diagnostics", 3, "Unlock Diagnostics in the hallway", "Back through the waiting room and the lobby. It is on the left, past the fire doors, just before the red EXIT doors.")
	if _scale.solved:
		return Step.new("drawer", 3, "Take the Diagnostics key from the drawer", "The drawer under the scale on the pharmacy counter stands open.")
	if not _scale.knows_weight and not _scale.knows_word and not _is_in_pharmacy():
		return Step.new("shutter", 3, "Crawl under the bent pharmacy shutter", "Follow the corridor to its end. The shutter on the right is bent up at one side.")
	var ledger := "The prescription is in the open book on the desk by the left wall."
	var terminal := "The stock code is on the computer screen on that desk."
	if not _scale.knows_weight and not _scale.knows_word:
		return Step.new("rx_and_code", 3, "Find the prescription and the stock code", ledger + " " + terminal)
	if not _scale.knows_weight:
		return Step.new("rx", 3, "Find the prescription in the pharmacy", ledger)
	if not _scale.knows_word:
		return Step.new("code", 3, "Find the stock code in the pharmacy", "It is on the computer screen, on the desk by the left wall.")
	return Step.new("scale", 3, "Weigh the prescription on the counter scale",
			"In %s, %s is 1, %s is 2, and the last letter is 0. That turns %s into mg. Weights left, powder right until it is level." % [_scale.word, _scale.word[0], _scale.word[1], _scale.code()],
			"%s is %d mg. Weights for %d on the left, as much powder on the right, then PUT IT IN THE DRAWER." % [_scale.code(), _scale.right_weight, _scale.right_weight])


func _mission_4() -> Step:
	if _has("keycard"):
		return Step.new("hatch", 5, "Drop down the laundry hatch in the hallway", "The card gates on the lobby stairs have no power. It comes from the boiler room. The hatch is on the right, between the lobby and the fire doors.")
	if _cage.was_opened:
		return Step.new("keycard", 4, "Take the keycard in the pharmacy cage", "It lies on the cabinet at the back of the cage.")
	if _has("key_cage"):
		return Step.new("cage", 4, "Unlock the cage in the pharmacy", "The wire cage is in the back right corner, seen from the staff door in the corridor.")
	if _films.solved:
		return Step.new("magnet", 4, "Take the cage key off the big magnet", "Go through the lead door in the X-ray room. Taking the key is loud. Then hide under the console and wait.")
	if _films.clipped() == XrayFilms.FILMS:
		return Step.new("number", 4, "Enter the patient number from the films", "Together the four films show three digits. Set them, then press CALL THE NUMBER.", "The number is %03d." % _films.right_number)
	if _films.has_film_4:
		return Step.new("films", 4, "Line up the four films on the lightbox", "Choose a film and drag it over the first one until it clips on.")
	if _has(XrayFilms.ITEM):
		return Step.new("film_back", 4, "Clip film 4 to the lightbox", "The lightbox is on the wall of the X-ray room, left of the console.")
	if _films.seen:
		return Step.new("film_4", 4, "Find film 4 in the pocket of a lead apron", "The aprons hang straight across from the way in, left of the lead door.")
	return Step.new("lightbox", 4, "Look at the films in the X-ray room", "Go in through the Diagnostics doors. The last lightbox on the wall, left of the console, has the films.")


func _mission_5() -> Step:
	if not _boilers.generator.running:
		return Step.new("generator", 5, "Start the generator in the boiler room", "Straight across the laundry is a door to a long corridor. The generator is at the far end of the boiler room. Hold INTERACT for 5 seconds.")
	var valves := _boilers.valves
	if not valves.solved:
		return Step.new("valves", 5, "Bring the boilers to exactly 200 PSI", "Use a chain on the boilers. Turn each valve once to see what it adds, then find the turns that make 200. Over 220 they all fall shut.",
				"Turns: A %d, B %d, C %d. A fourth turn shuts a valve again." % valves.answer)
	var grid := _boilers.grid
	if not grid.is_on("2F") or not grid.is_on("B1"):
		return Step.new("board", 5, "Switch on 2F and B1 at the breaker board", "The board is on the wall beside the generator. Look at a lever and press INTERACT.")
	return Step.new("elevator", 5, "Take the elevator up", "Leave the boiler room by the door you came in. The elevator is a few steps on, on the left. Press the button outside, then the one inside.")


## Three of them have to be free before the front doors open. mission: where the story is.
func _free(id: String, mission: int) -> Step:
	match id:
		"santos":
			return Step.new("free_santos", mission, "Free the patient in room 204", "Second floor, room 204, on the first bed. Look at the patient and hold INTERACT.")
		"vidal":
			return Step.new("free_vidal", mission, "Free the patient in the padded cell", "Third floor, the first door on the left past the bars. The patient sits at the wall. Hold INTERACT.")
	return Step.new("free_cruz", mission, "Free the patient in the chapel", "Third floor, at the end of the corridor, round the corner. The patient sits in the corner beside the big window. Hold INTERACT.")


## The ending, with the front doors open.
func _evacuate() -> Step:
	if _patients.all_aboard():
		return Step.new("get_in", 10, "Get into the ambulance", "Look in at the back and press INTERACT.").at_once()
	var led := _patients.led_by(_player)
	if led:
		return Step.new("lead", 10, "Lead %s to the ambulance" % led.title, "Through a turnstile and out of the front doors. The patient walks exactly where you walk. Do not run too far ahead.").at_once()
	return Step.new("evacuate", 10, "Bring the patients to the ambulance (%d of %d)" % [_patients.aboard(), _patients.safe()],
			"They wait at the west wall of the lobby. Look at one and press INTERACT. Dr. Jose cannot pass the turnstiles: see where he walks before you go in.").at_once()


func _mission_6() -> Step:
	if _has("key_3f"):
		return Step.new("stairs", 6, "Unlock the stairs to the third floor", "The barred gate is on the landing, beside Pedro's desk. Somebody will follow you: lock it behind you.")
	if _monitor.solved and not _patients.is_safe("santos"):
		return _free("santos", 6)
	if _monitor.solved:
		return Step.new("key_3f", 6, "Take the third floor key in the nurses' station", "The station is at the far end of the ward. The glass case on its wall is open now.")
	if _monitor.powered:
		if not _monitor.knows_order:
			return Step.new("order", 6, "Read the order on bed B in room 204", "The ward has power now. Up the lobby stairs, then the corridor to room 204. The order hangs at the foot of bed B.")
		if not _monitor.knows_chart:
			return Step.new("iv_chart", 6, "Read the IV chart in the nurses' station", "The station is at the far end of the ward. Keep the light off and crouch behind the lockers: the night nurse walks there.")
		return Step.new("monitor", 6, "Set pulse and drip on the monitor of bed B", "Count the squares from one beat to the next. 300 divided by them is the pulse. The IV chart has the drip for it.",
				"Pulse %d, drip %d. Then press END ALARM." % [_monitor.right_pulse(), _monitor.right_drip()])
	if _fuse_box.on:
		return Step.new("yard", 6, "Crank the generator in the yard", "Push the ambulance door open, turn right and follow the front of the building to its end. Hold INTERACT for 5 seconds.")
	if _has(FuseBox.FUSE):
		return Step.new("fuse_in", 6, "Put the fuse in the box by the ambulance doors", "The box is on the wall in Emergency, beside the doors where you started.")
	if _monitor.knows_fuse:
		return Step.new("fuse", 6, "Get the spare fuse from the cafeteria freezer", "Take the first door on the left in the hallway, coming from the lobby. Follow the back corridor to the cafeteria. The freezer is behind the kitchen.")
	if _monitor.seen_dark:
		return Step.new("fuse_box", 6, "Look at the fuse box by the ambulance doors", "Down the lobby stairs: the red gates open with a push from up here. Then along the hallway, back to where you started.")
	return Step.new("room_204", 6, "Find the heart monitor in room 204", "From the elevator go left into the corridor. Turn right at the ward doors and follow it to its end. The monitor is over bed B.")


## Missions 7 and 8, and the way to the chute.
func _upstairs() -> Step:
	var at := _player.global_position
	if not _tape.solved or not _rose.solved or not _third_floor.released:
		var is_east := at.y > THIRD_FLOOR and at.x > _third_floor.gate.global_position.x
		if not _third_floor.released or is_east and not _third_floor.gate.is_open:
			return Step.new("lever", 7, "Pull the lever in the glass booth", "The booth is beside the bars, left of the sliding gate. The lever opens it.")
	if not _tape.solved:
		if _tape.knows_marks:
			return Step.new("lullaby", 7, "Play the lullaby on the cassette player", "In the children's room. Turn the dial until the dots stand still, then press the animals in the order of the notes. The chalk dots are their notes.",
					"Dial to %+d %%. Then %s." % [_tape.right_speed * 2, ", ".join(_tape.song.map(func(animal: int) -> String: return CassettePlayer.ANIMALS[animal]))])
		if at.y > SECOND_FLOOR and at.y < THIRD_FLOOR and at.x < _tape.global_position.x + 2.4:
			return Step.new("chalk", 7, "Read the chalk dots on the painted forest", "The painting is on the wall behind the crib and the bed. Look at the dots and press INTERACT.")
		return Step.new("childrens_room", 7, "Find the children's room in the west wing", "Through the bars and along the corridor, then down the stairs on the left. At the bottom go left again: it is the last door.")
	if not _rose.solved:
		if not _tape.knows_drawing and not _rose.knows_marks:
			return Step.new("drawing", 7, "Look behind the glass in the painted forest", "A pane in the painting has slid down. Look at the drawing behind it.")
		if not _rose.knows_marks and not _cell.torn:
			return Step.new("cell", 8, "Look into the padded cell on the third floor", "The first door on the left past the bars. Go in, let it shut, and get out by the slot low in the door. Then listen.")
		if not _rose.knows_marks:
			return Step.new("marks", 8, "Go back in and count the marks in the cell", "The padding on the back wall has torn. The marks are beside the chalk rings.")
		if not _patients.is_safe("vidal"):
			return _free("vidal", 8)
		return Step.new("rose", 8, "Turn the rings of the chapel window", "The chapel is round the corner at the end of the third floor corridor. Crawl under the pews. The window is over the altar.",
				"Outer ring %d stops, middle %d, inner %d, clockwise from the top. Then SHINE LANTERN." % _rose.right)
	if not _surgery.holds and not _patients.is_safe("cruz") and _patients.safe() < Patients.NEEDED:
		return _free("cruz", 8)
	if _surgery.holds:
		return Step.new("chute", 9, "Get out through the laundry chute", "The door is held shut. The hatch is in the small room with the sinks, between that door and the operating room.")
	return Step.new("surgery", 9, "Look at the table in the operating room", "Through the steel doors on the third floor, across from the bars. If the bars are shut: down the stairs by the padded cell, through the red doors, up the main stairs.")


## Mission 9.
func _basement() -> Step:
	var report := _morgue.report
	if _boilers.cut or _has(BoneSaw.EMPTY) or _boilers.charger.plugged:
		return _breaker_board()
	if _morgue.visitor.state != MorgueVisitor.State.AWAY:
		return _hide_in_morgue(9)
	if not report.solved:
		var missing := PackedStringArray()
		var places := PackedStringArray()
		for i in 3:
			if not report.knows[i]:
				missing.append(["room", "time of death", "heart weight"][i])
				places.append(["The room is on the case log on the far wall.", "The time is on the toe tag in drawer 14.", "The heart lies on the scale between the tables."][i])
		if missing.size() == 3 and not _is_in_morgue():
			return Step.new("morgue", 9, "Find drawer 14 in the morgue", "The door to the boiler room is grown shut. Take the other one out of the laundry. The morgue is at the end of the corridor.")
		if missing.size() == 3:
			return Step.new("facts", 9, "Find three facts about case 14", " ".join(places))
		if missing.size() > 0:
			return Step.new("facts_" + "_".join(missing), 9, "Case 14: find the " + " and the ".join(missing), " ".join(places))
		return Step.new("report", 9, "Fill in the report on case 14", "It hangs on the wall right of the drawers.", "Room %s, died %s, heart %s grams. Then press FILE." % [report.right[0], report.right[1].insert(2, ":"), report.right[2]])
	if not report.knows_note:
		return Step.new("note", 9, "Read the note in drawer 10", "Drawer 10 has slid open, left of the report.")
	if is_instance_valid(_bone_saw) and not _bone_saw.is_queued_for_deletion() and not _has(BoneSaw.FULL):
		return Step.new("saw", 9, "Take the bone saw from the tray", "The tray stands between the two tables, on the side away from the drawers.")
	if not report.key_taken:
		return Step.new("stair_key", 9, "Take the stair key from drawer 14", "It is on the toe tag. Be ready: somebody comes, and drawer 04 right below is the place to hide.")
	if _laundry.west_door.grown:
		return Step.new("west_door", 10, "Saw through the grown door in the laundry", "Back along the corridor to the laundry. The door at its other end leads to the boiler room. Hold INTERACT for 6 seconds.")
	return _breaker_board()


func _hide_in_morgue(mission: int) -> Step:
	if _player.hidden_in == _morgue.drawer:
		return Step.new("stay", mission, "Stay in the drawer until it has gone", "Listen to the steps. Come out before the cold gets you.").at_once()
	return Step.new("hide", mission, "Hide in drawer 04, now!", "The open drawer low in the wall, right below drawer 14.").at_once()


## Mission 10, down in the boiler room.
func _breaker_board() -> Step:
	var charger := _boilers.charger
	if charger.plugged and charger.charge < 1.0:
		return Step.new("charging", 10, "Wait until the saw is charged", "It takes 20 seconds. The bulb turns green.").at_once()
	if charger.plugged:
		return Step.new("charged", 10, "Take the saw from the charger", "The charger is on the shelf left of the breaker board.")
	if _has(BoneSaw.EMPTY):
		return Step.new("charger", 10, "Charge the bone saw in the boiler room", "Along the corridor, to the far end of the boiler room. The charger is on the shelf left of the breaker board.")
	var held := PackedStringArray()
	for lever: BreakerLever in _boilers.levers:
		if lever.overgrown:
			held.append(lever.circuit)
	if held:
		return Step.new("levers_%d" % held.size(), 10, "Saw the veins off lever%s %s" % ["s" if held.size() > 1 else "", " and ".join(held)], "At the breaker board in the boiler room. Look at the lever and hold INTERACT for 3 seconds.")
	return Step.new("throw", 10, "Switch on B1 and 1F, then run", "It wakes the veins. Know your way first: right along the back wall to the corner, then right again to the door you came in by.")


## Mission 10, once the boiler room is shut for good.
func _way_out() -> Step:
	if _player.global_position.y < BASEMENT:
		return _up_again()
	if _patients.safe() < Patients.NEEDED:
		for id: String in ["santos", "vidal", "cruz"]:
			if not _patients.is_safe(id):
				return _free(id, 10)
	if _front_doors.used > 0.0 or _tuner.sounding > 0.0:
		return Step.new("boards", 10, "Saw the five boards off the front doors", "The front doors are in the lobby, past the turnstile. Hold INTERACT at the boards. The tone holds them back for 60 seconds." if _front_doors.used == 0.0
				else "Hold INTERACT and do not let go for long. The saw lasts for all five.").at_once()
	if not _tuner.powered:
		return Step.new("circuit", 10, "Switch on 1F at the desk in the lobby", "The security desk is in the reception. The MRI needs circuit 1F.")
	return Step.new("tone", 10, "Send the sleep tone from the MRI console", "The console is in the X-ray room, behind the Diagnostics doors. Turn both dials until your wave lies on the dashed one, then press SEND.",
			"Frequency %.1f Hz, amplitude %.2f. Then press SEND." % [_tuner.right_frequency / 10.0, _tuner.right_strength / 100.0])


## He has gone down once more, by the chute. The elevator is up there, so only the stairs are left, and their key may still
## be in the morgue: the story does not need it before.
func _up_again() -> Step:
	if _boilers.elevator.place != Elevator.At.LOBBY:
		return Step.new("ride", 10, "Take the elevator up to the lobby", "The elevator is a few steps on, on the left. Press the button inside.")
	if _morgue.visitor.state != MorgueVisitor.State.AWAY:
		return _hide_in_morgue(10)
	if not _stair_gate.is_open and not _has("key_stair"):
		return Step.new("stair_key_10", 10, "Take the stair key from drawer 14 in the morgue", "The stairs up are locked. The morgue is at the end of the corridor. Somebody comes when you take the key: hide in drawer 04, right below.")
	return Step.new("stairs_up", 10, "Go up the stairs to the first floor", "The gate is in the corridor between the laundry and the morgue, under the sign STAIR 1F.")


## Where that is, for the map. Empty on HARD, and where nothing is known.
func places() -> Array:
	if step == null or Difficulty.now() == "hard":
		return []
	return GoalPlaces.of(step.id)


func _look() -> void:
	var now := next_step()
	if now and step and now.id == step.id and now.goal == step.goal:
		step = now
		return
	step = now
	var line := _player.hud.goal
	if step:
		line.show_goal(step.mission, step.goal)
	else:
		line.clear()


func _show_help() -> void:
	var line := _player.hud.goal
	var so_far: float = waited.get(step.id, 0.0)
	if _player.heart.hunted and not step.urgent:
		line.show_help("", "")
	elif Difficulty.now() == "hard":
		line.show_help("", "")
	elif step.answer and so_far >= Difficulty.of("answer"):
		line.show_help("ANSWER", step.answer)
	elif step.urgent or so_far >= Difficulty.of("hint"):
		line.show_help("HINT", step.hint)
	else:
		line.show_help("", "")


func _has(item: String) -> bool:
	return _player.items.has(item)


func _is_in_pharmacy() -> bool:
	var at := _player.global_position
	return at.x > -32.5 and at.x < -22.0 and at.z > -16.0 and at.z < -8.0 and absf(at.y) < 2.0


func _is_in_morgue() -> bool:
	return _player.global_position.x > MORGUE_FROM and _player.global_position.y < BASEMENT
