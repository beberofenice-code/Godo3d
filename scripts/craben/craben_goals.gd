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
const BOILERS := Vector3(-10.2, -4, -33)
const KITCHEN := Vector3(-23, -4, -26)
const STORES := Vector3(-23.4, -4, -35.5)
const MAIN_STAIRS := Vector3(-13, 0, -15.2)
const LOUNGE := Vector3(-26.2, 4, -33)
const LOCKERS := Vector3(-13.6, 4, -34.6)
const WARD := Vector3(-9, 4, -6)
const NURSERY := Vector3(3.2, 4, -7.5)
const MUSIC := Vector3(6.0, 4, -5.0)
const NURSE := Vector3(11.6, 4, -3.0)
const ICU := Vector3(8, 4, -35)
const BAR := Vector3(18, 4, -7.2)
const RECOVERY := Vector3(24.5, 4, -30.5)
const BOOTH := Vector3(21.6, 0, -31.9)
const BANK := Vector3(8.6, 0, -34)
const LAB := Vector3(1, 0, -33)
const SOUTH_STAIRS := Vector3(18, 0, -4)
const GATES: Array[Vector3] = [Vector3(-11.5, 4, -16), Vector3(17, 4, -4)]
const MENS_WARD := Vector3(-5, 8, -33)
const WARD_NURSE := Vector3(8.0, 8, -36.4)
const WOMENS_WARD := Vector3(24.4, 8, -31.8)
const BOARD := Vector3(-24, 8, -22)
const SAFE := Vector3(-28.0, 8, -10.8)
const PLAYROOM := Vector3(24.6, 8, -15.4)
const CHAPEL := Vector3(-25, 8, -37.9)
const CRIB := Vector3(-27.6, 8, -38.2)
const COLD_ROOM := Vector3(27.6, -4, -14.2)
const LAST_LOCKER := Vector3(-27.5, -4, -11.4)
const SORTING := Vector3(7.2, -4, -16)
const CISTERN := Vector3(0, -4, -17.4)
const AMBULANCE := Vector3(28.8, 0, -15)

@onready var _level: Craben = get_parent()
@onready var _films: CrabenFilms = $"../Films"
@onready var _guard: GuardRoom = $"../GuardRoom"
@onready var _duty: DutyRoom = $"../DutyRoom"
@onready var _archive: Archive = $"../Archive"
@onready var _engine: GeneratorRoom = $"../GeneratorRoom"
@onready var _steam: SteamRoom = $"../SteamRoom"
@onready var _brian: BrianFight = $"../BrianFight"
@onready var _doc: DocChase = $"../DocChase"
@onready var _lounge: Lounge = $"../Lounge"
@onready var _nursery: Nursery = $"../Nursery"
@onready var _icu: IntensiveCare = $"../IntensiveCare"
@onready var _recovery: Recovery = $"../Recovery"
@onready var _lab: Laboratory = $"../Laboratory"
@onready var _ward: FreeWard = $"../FreeWard"
@onready var _director: Director = $"../Director"
@onready var _names: SevenNames = $"../Chapel"
@onready var _sealed: SealedRoom = $"../SealedRoom"
@onready var _run: LastRun = $"../LastRun"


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
			var shown := _round(_engine.left())
			return Step.new("hold%d" % shown, 7, "Stay alive for %d seconds" % shown, "Shut the two small doors: they have a bolt. The wide one does not hold them.").at_once()
		GeneratorRoom.Stage.ON:
			return _steam_step(below)
	if not below:
		return Step.new("down", 7, "Go back down to the basement", "The generator is down there.")
	if not _engine.fused:
		if _has(GeneratorRoom.FUSE):
			return Step.new("holder", 7, "Put the fuse into the generator", "The generator room is off the wide corridor at the back. The holder is on the front of the machine.")
		return Step.new("fuse", 7, "Find a fuse for the generator", "The medical store lies behind the archive, through the single door in its back wall.", "The fuse lies on a crate at the wall, behind the shelves.")
	if not _engine.tap.done:
		return Step.new("tap", 7, "Open the fuel tap", "The pump room is next to the generator, through the small door on its right.", "The red wheel on the pipe between the tanks. Hold INTERACT until it is open.")
	return Step.new("crank", 7, "Crank the generator", "It is loud, and takes a minute and a half. Shut the two small doors first, and load the revolver.", "Hold INTERACT at the crank until it runs.")


## In steps of ten seconds, and of five at the end.
func _round(left: float) -> int:
	return ceili(left / 10.0) * 10 if left > 10.0 else ceili(left / 5.0) * 5


func _steam_step(below: bool) -> Step:
	match _steam.stage:
		SteamRoom.Stage.FIGHT:
			return Step.new("cooks", 8, "Kill the kettles", "They spit hot coffee from far away. Step aside. From afar they burst, and hurt who stands near them. The other valves blow steam at them.").at_once()
		SteamRoom.Stage.DONE:
			return _brian_step(below)
	if not below:
		return Step.new("steam_down", 8, "Go back to the basement", "The hair holds the main stairs and the kitchen. The boiler room makes steam, and that burns hair.")
	if not _steam.in_room(_player.global_position):
		return Step.new("boilers", 8, "Burn the hair off the stairs", "Steam burns hair. The boiler room is off the wide corridor at the back, left of the generator.")
	return Step.new("valves", 8, "Open the right valve", "Three valves, three pipes. Only one pipe is red all the way.", "It ends at the plate STAIRS A, beside the doors. It starts at the boiler in the middle.")


func _brian_step(below: bool) -> Step:
	match _brian.stage:
		BrianFight.Stage.FIGHT:
			var boss := _brian.brian
			if boss.is_shut_in():
				return Step.new("ready", 9, "He is in the freezer. Load, and step back", "He beats the door open in a moment. Then he is stiff with cold, and everything hurts him twice.").at_once()
			if boss.cold > 0.0:
				return Step.new("cold", 9, "Now! He is stiff with cold", "Hit him with everything you have, until he shakes the ice off.").at_once()
			if boss.is_lured() and Freezer.holds(boss.global_position):
				return Step.new("shut_him", 9, "Shut the freezer!", "Look at the doorway of the freezer and press INTERACT.").at_once()
			return Step.new("brian", 9, "Get Brian into the freezer (%d of 3)" % mini(boss.times + 1, 3), "What falls in the freezer, he goes to look at. Throw a bottle into it, then shut the door behind him.",
					"Bottles stand in the crate on the long counter in the kitchen. The freezer is in the food stores, at the back.").at_once()
		BrianFight.Stage.DONE:
			if _has(BrianFight.BADGE):
				return _doc_step(below)
			return Step.new("tag", 9, "Take Brian's name tag", "It fell on the floor beside him.")
	if not below:
		return Step.new("kitchen_down", 9, "Go to the kitchen in the basement", "The hair at the kitchen doors is gone. You have to get past Brian.")
	if _level.door_below("z -20 -28").was_opened or _level.door_below("z -20 -32").was_opened:
		return Step.new("stores", 9, "Kill Brian between the stores", "Take bottles from the crate on the long counter first. What falls in the freezer, he goes to look at.")
	return Step.new("kitchen", 9, "Go into the kitchen", "The wide doors in the west corridor. Something heavy walks behind them. Load the revolver.")


func _doc_step(below: bool) -> Step:
	match _doc.stage:
		DocChase.Stage.CHASE:
			if _doc.is_up(_player.global_position):
				return Step.new("up", 10, "Shut the doors behind you", "Turn round and look at them. Or get behind a narrow door: he does not fit through.").at_once()
			return Step.new("doc", 10, "Run to the second floor", "Down the corridor, left, and up the main stairs. The name tag opens the doors up there.", "Do not run all the time. He hears your heart.").at_once()
		DocChase.Stage.DONE:
			return _lounge_step()
	return Step.new("leave", 10, "Leave the kitchen", "The main stairs are free now. The name tag opens the staff doors on the second floor." if below else "The basement, the west corridor.")


func _to_second(mission: int) -> Step:
	return Step.new("second", mission, "Go to the second floor", "Up the main stairs. The name tag opens the doors.")


func _is_up() -> bool:
	return _player.global_position.y > Craben.ABOVE


func _lounge_step() -> Step:
	match _lounge.stage:
		Lounge.Stage.DONE:
			return _nursery_step()
		Lounge.Stage.FIGHT:
			if _lounge.opened:
				return Step.new("fire", 11, "Burn them", "The burning bottles stand on the bench in the locker room. Let them come together, then throw. Not too near!").at_once()
			return Step.new("drinkers", 11, "Defend yourself", "They wake up one after another. Keep the door between you, and come back for the cups.").at_once()
	if not _is_up():
		return _to_second(11)
	if not _lounge.knows_name:
		return Step.new("cups", 11, "Find who did not drink", "The doctors' lounge, west on the north side. Five of them stand in there and drink. Crouch, and go slowly.", "Four of them drank. Look into the cups on the round table.")
	if not _lounge.knows_list:
		return Step.new("list", 11, "Find the number of her locker", "Dr. Reyes did not drink. A list hangs on the wall of the lounge, beside the wide doors.")
	return Step.new("locker", 11, "Open the locker of Dr. Reyes", "The staff lockers are across the west corridor.", "Number 7, on the long row at the wall on the left.")


func _nursery_step() -> Step:
	if _nursery.stage == Nursery.Stage.DONE:
		return _icu_step()
	if not _is_up():
		return _to_second(12)
	if _nursery.stage == Nursery.Stage.PLAYED:
		return Step.new("nurse", 12, "Talk to the nurse next door", "The small door beside the desk has opened.")
	if _level.door_up("x 6_5 -10").was_opened or _level.door_up("z -2 -8").was_opened:
		if not _nursery.seen_cot:
			return Step.new("cots", 12, "Look at the twelve cots", "Eleven of them have a card. One has none.")
		return Step.new("lullaby", 12, "Play the lullaby", "A music box stands on the desk. Its keys have pictures.", "Look up at what hangs above the cots: moon, star, star, bird.")
	return Step.new("nursery", 12, "Open the nursery", "It is on the south corridor. The key was in the locker.", "The small door in the south corridor, or through the ward. If you go through the ward, crouch: something sleeps under the beds.")


func _icu_step() -> Step:
	match _icu.stage:
		IntensiveCare.Stage.DONE:
			return _recovery_step()
		IntensiveCare.Stage.KEY_LIES:
			return Step.new("surgery_key", 13, "Take the key of Surgery", "It fell on the floor beside him.")
		IntensiveCare.Stage.FIGHT:
			return Step.new("strong", 13, "Kill the strong ones", "Their backs are soft, and the front stops every bullet. The paddles on the carts stop all who stand near. Then run behind them.").at_once()
	if not _is_up():
		return _to_second(13)
	return Step.new("icu", 13, "Get the surgery key", "Intensive care is on the north corridor. Two of them stand at the beds, with their backs to you.")


func _recovery_step() -> Step:
	match _recovery.stage:
		Recovery.Stage.DONE:
			return _lab_step()
		Recovery.Stage.LIES:
			return Step.new("bell", 14, "Take what she carried", "It lies on the floor beside her.")
		Recovery.Stage.FIGHT:
			return Step.new("bella", 14, "Shoot her mouths when she screams", "Six mouths under her coat. Shut, they feel almost nothing. She is slow: walk backward, wait for the scream, then shoot.").at_once()
	if not _is_up():
		return _to_second(14)
	if _recovery.in_room(_player.global_position):
		return Step.new("rings", 14, "Find the one who rings", "Three voices behind three curtains. A patient does not have a bell.", "The curtain at the east wall, on the side of the operating rooms.")
	return Step.new("surgery", 14, "Go to the recovery room", "Surgery is on the east corridor. Take bullets along: you will need them.")


func _lab_step() -> Step:
	var ground := absf(_player.global_position.y) < 2.0
	match _lab.stage:
		Laboratory.Stage.DONE:
			return _ward_step()
		Laboratory.Stage.STOPPED:
			return Step.new("syringes", 15, "Take the three syringes", "They lie beside the machine in the laboratory.")
		Laboratory.Stage.SPIN:
			var left := _round(_lab.left())
			return Step.new("spin%d" % left, 15, "Stay alive for %d seconds" % left, "It spins by itself. The narrow door leads to the blood bank: Doc does not fit through.").at_once()
	if not ground:
		return Step.new("first", 15, "Go down to the first floor", "The laboratory and the blood bank are on the north corridor of the first floor. The main stairs, or lift the bar at the south stairs.")
	if _lab.stage == Laboratory.Stage.MIX:
		return Step.new("mix", 15, "Mix the serum", "Three things stand beside the machine. The poster on the wall says in which order.", "First the blood, then the silver, then the drop.")
	if _lab.stage == Laboratory.Stage.READY:
		return Step.new("spinner", 15, "Start the machine", "It spins for two minutes, and they will hear it. Load the revolver, and open the narrow door to the blood bank first.")
	if not _has(Laboratory.SILVER):
		return Step.new("silver", 15, "Find silver", "X-ray films need silver. A brown bottle stands in the small booth at the X-ray room.")
	if not _has(Laboratory.BLOOD):
		return Step.new("blood", 15, "Get blood that everybody can take", "The blood bank is on the north corridor. Bella's key opens it.", "Group 0 is for everybody.")
	return Step.new("lab", 15, "Put everything beside the machine", "The laboratory is next to the blood bank. The machine stands on the long bench in the middle.")


func _is_top() -> bool:
	return _player.global_position.y > 6.0


func _to_third(mission: int) -> Step:
	return Step.new("third", mission, "Go up to the third floor", "The main stairs or the south stairs. Both go on up from the second floor.")


func _ward_step() -> Step:
	match _ward.stage:
		FreeWard.Stage.GATE:
			if _player.global_position.y < 2.0:
				return _to_second(16)
			return Step.new("gate", 16, "Unlock the gate to the third floor", "Both stairs have a gate above the second floor. Bella's keys open it.")
		FreeWard.Stage.SEARCH:
			if not _is_top():
				return _to_third(16)
			return Step.new("ward", 16, "Clear the men's ward", "It is on the north corridor. Load everything, and stay near the doors.", "Eleven of them, in three waves. A pushed bed holds a door for a while.")
		FreeWard.Stage.FIGHT:
			return Step.new("ward_fight", 16, "Kill %d more" % _ward.guests.filter(func(one: Hunter) -> bool: return not one.dead).size(), "Beds have wheels: push one against each door. It holds them for a while, and they come one after the other then.").at_once()
	if not _has(FreeWard.DIRECTOR_KEY) and _director.stage == Director.Stage.SHUT:
		return Step.new("director_key", 16, "Take the key from the ward nurse's room", "The small door at the end of the men's ward.")
	if _ward.stage == FreeWard.Stage.WALK:
		if _ward.waiting() > 0:
			return Step.new("people", 16, "Take the three patients with you", "They hide behind their beds in the men's ward: at both ends and in the middle.", "Talk to each of them. They follow you.")
		return Step.new("women", 16, "Bring them to the women's ward", "Out to the north corridor, east, and then the door on the right hand of the east corridor.", "They know their beds. Go right into the room.")
	return _director_step()


func _director_step() -> Step:
	match _director.stage:
		Director.Stage.FIGHT:
			return Step.new("director_fight", 17, "Kill the strong one", "Let him come near. The shotgun comes into your hands by itself. His back is soft.").at_once()
		Director.Stage.OPEN:
			return Step.new("safe_loot", 17, "Take what is in the safe", "Load the revolver first. Somebody may have heard the door.")
		Director.Stage.SHUT:
			if not _is_top():
				return _to_third(17)
			if _director.seen.has(false):
				return Step.new("portraits", 17, "Look at the four portraits", "They hang in the board room, on the west corridor.", "Each has a year on its frame. Use a portrait to read who it is.")
			return Step.new("safe", 17, "Open the director's safe", "Oldest first. The last number of each year.", "1921, 1938, 1956, 1974. The last numbers: 1, 8, 6, 4.")
	return _names_step()


func _names_step() -> Step:
	match _names.stage:
		SevenNames.Stage.CLARA:
			return Step.new("she", 18, "Talk to Dr. Clara", "She stands at the door of the chapel. Look into the mirror beside her.").at_once()
		SevenNames.Stage.KEY:
			return Step.new("she_key", 18, "Take the key she left", "It lies on the floor at the door of the chapel.")
		SevenNames.Stage.DONE:
			return _sealed_step()
	if not _is_top():
		return _to_third(18)
	if not _names.has_read:
		return Step.new("newspaper", 18, "Find the names of the seven children", "A newspaper lies on the round table in the playroom, on the east corridor.")
	return Step.new("candles", 18, "Light the seven candles", "From Monday to Sunday. The chapel is at the end of the west corridor.", "Rosa, Ben, Ines, Toto, Mina, Carlo, Lea.")


func _sealed_step() -> Step:
	var below := _player.global_position.y < -2.0
	match _sealed.stage:
		SealedRoom.Stage.DONE:
			return _run_step()
		SealedRoom.Stage.BRAIDS:
			return Step.new("braids%d" % _sealed.mother.braids_left, 19, "Cut her braids: %d left" % _sealed.mother.braids_left, "Crouch when the scissors open, or be far away. The braid that struck sticks in the floor. Cut that one.").at_once()
		SealedRoom.Stage.DARK:
			return Step.new("four%d" % _sealed.lit.count(false), 19, "Light the candles: %d left" % _sealed.lit.count(false), "The small lights show you the next candle. When she laughs, run out of the ring on the floor.").at_once()
		SealedRoom.Stage.BLANKET:
			return Step.new("blanket", 19, "Give her her son", "She does not want to fight. She wants him back. Wait until she holds out the blanket, and lay the wristband in it.").at_once()
		SealedRoom.Stage.OPEN:
			if not below:
				return _to_basement(19)
			return Step.new("behind", 19, "Go through the door behind the locker", "Load everything, and heal yourself first. She is in there.")
	if not below:
		return _to_basement(19)
	if _sealed.stage == SealedRoom.Stage.BAND and _has(SealedRoom.WRISTBAND):
		return Step.new("last_locker", 19, "Find her old locker", "The old changing room is on the west corridor of the basement. Her small key opens it.", "It is the last locker of the long row, and another green than the others.")
	return Step.new("drawer", 19, "Bring Aliebel's wristband", "The cold room is on the east corridor of the basement. His file names the drawer: 9.", "Something lies under the tables. Shoot it from far away, or be quick.")


func _to_basement(mission: int) -> Step:
	return Step.new("under", mission, "Go down to the basement", "The main stairs or the south stairs, all the way down.")


func _run_step() -> Step:
	match _run.stage:
		LastRun.Stage.WAITS:
			return Step.new("listen", 19, "Listen to her", "It is over. Load your guns.")
		LastRun.Stage.CHASE:
			if _player.global_position.x < -20.0:
				return Step.new("hole", 20, "Get out through the hole", "Around him, along the wall. Or back through the lockers.").at_once()
			return Step.new("ring", 20, "Ring Bella's bell in the sorting room", "He runs straight ahead. Walls have two sides. Stand at the bricks and ring.", "The sorting room is on the south corridor, below the lobby. Go to the walled door in it.").at_once()
		LastRun.Stage.CHARGE:
			return Step.new("aside", 20, "Get out of his way", "To the side, into a corner of the room.").at_once()
		LastRun.Stage.POOL:
			if _run._doc.calms > 0.0:
				return Step.new("now", 20, "Hit him now", "The serum works for ten seconds. The shotgun, near, and then the axe.").at_once()
			if _has("serum"):
				return Step.new("serum", 20, "Give Doc the serum", "He cannot get out of the pool, but he reaches far. Wait until he has swung, then go to him.").at_once()
			return Step.new("doc_end", 20, "Kill Doc", "From far away with the revolver. He cannot come out.").at_once()
	if not _run.has_man:
		return Step.new("ambulance", 20, "To the ambulance! %d seconds" % _round(_run.left), "Up the south stairs to the first floor, and through Emergency to the ambulance doors.").at_once()
	return Step.new("drive", 20, "Drive the ambulance out", "The wide doors at the end of the hall.").at_once()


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
		"steam_down", "boilers", "valves":
			return [BOILERS]
		"kitchen_down", "kitchen":
			return [KITCHEN]
		"stores", "brian", "shut_him":
			return [STORES]
		"tag":
			return [_brian.brian.global_position]
		"leave", "doc", "up", "second":
			return [MAIN_STAIRS]
		"cups", "list":
			return [LOUNGE]
		"locker", "fire":
			return [LOCKERS]
		"nursery", "cots":
			return [NURSERY]
		"lullaby":
			return [MUSIC]
		"nurse":
			return [NURSE]
		"icu", "surgery_key", "strong":
			return [ICU]
		"surgery", "rings", "bell":
			return [RECOVERY]
		"first":
			return [MAIN_STAIRS, SOUTH_STAIRS]
		"silver":
			return [BOOTH]
		"blood":
			return [BANK]
		"lab", "mix", "spinner", "syringes":
			return [LAB]
		"gate":
			return GATES
		"third", "under":
			return [MAIN_STAIRS, SOUTH_STAIRS]
		"ward", "ward_fight", "people":
			return [MENS_WARD]
		"director_key":
			return [WARD_NURSE]
		"women":
			return [WOMENS_WARD]
		"portraits":
			return [BOARD]
		"safe", "safe_loot", "director_fight":
			return [SAFE]
		"newspaper":
			return [PLAYROOM]
		"candles":
			return [CHAPEL]
		"she", "she_key":
			return [SevenNames.CLARA]
		"drawer":
			return [COLD_ROOM]
		"last_locker", "behind":
			return [LAST_LOCKER]
		"ring", "aside":
			return [SORTING]
		"serum", "now", "doc_end":
			return [CISTERN]
		"ambulance", "drive":
			return [AMBULANCE]
	return []
