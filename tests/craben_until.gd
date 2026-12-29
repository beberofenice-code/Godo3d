extends RefCounted
## Everything before this mission of Craben is done, on this phone. In co-op every phone has to do it, see tests/coop_craben.gd.


static func bury(level: Craben, part: String) -> void:
	for one: Hunter in level.part(part).guests:
		one.load_state({"dead": true, "at": [one.position.x, one.position.y, one.position.z], "facing": 0.0})


static func done(level: Craben, player: Player, mission: int) -> void:
	SharedWorld.applying = true
	var items: Array = [Craben.KEY, DutyRoom.KEY]
	level.give_light()
	level.has_read = true
	level.doctor.load_state({"dead": true, "at": [26.0, 0.0, -14.0], "facing": 0.0})
	level.get_node("Films").load_state({"stage": CrabenFilms.Stage.DONE})
	level.get_node("GuardRoom").load_state({"stage": GuardRoom.Stage.CLEAR, "read": true, "gun": [6, 30]})
	level.get_node("DutyRoom").load_state({"stage": DutyRoom.Stage.DONE})
	if mission > 6:
		for i in 3:
			level.get_node("Archive").draggers[i].load_state({"dead": true, "at": [6.0 + i, -4.0, -8.8], "facing": 1.0})
		level.get_node("Archive").load_state({"stage": Archive.Stage.CLEAR, "broken": true})
	if mission > 7:
		level.get_node("GeneratorRoom").load_state({"stage": GeneratorRoom.Stage.ON, "fused": true, "tap": true})
	if mission > 8:
		level.part("SteamRoom").load_state({"stage": SteamRoom.Stage.DONE})
	if mission > 9:
		items.append(BrianFight.BADGE)
		level.part("BrianFight").load_state({"stage": BrianFight.Stage.DONE, "at": [-24.0, -4.0, -33.0], "facing": 0.0})
	if mission > 10:
		level.part("DocChase").load_state({"stage": DocChase.Stage.DONE})
	if mission > 11:
		items.append(Lounge.KEY)
		level.part("Lounge").load_state({"stage": Lounge.Stage.DONE, "name": true, "list": true, "opened": true})
		bury(level, "Lounge")
	if mission > 12:
		items.append(Nursery.KEY)
		level.part("Nursery").load_state({"stage": Nursery.Stage.DONE, "cot": true})
	if mission > 13:
		items.append(IntensiveCare.KEY)
		level.part("IntensiveCare").load_state({"stage": IntensiveCare.Stage.DONE, "bar": false})
		bury(level, "IntensiveCare")
	if mission > 14:
		items.append_array(["bell", Recovery.KEY_UP, Recovery.KEY_LAB, Recovery.VIRUS])
		level.part("Recovery").load_state({"stage": Recovery.Stage.DONE, "open": [true, true, true]})
		bury(level, "Recovery")
	if mission > 15:
		items.append_array([Laboratory.SERUM, Laboratory.SERUM, Laboratory.SERUM])
		level.part("Laboratory").load_state({"stage": Laboratory.Stage.DONE})
		bury(level, "Laboratory")
	if mission > 16:
		items.append(FreeWard.DIRECTOR_KEY)
		level.part("FreeWard").load_state({"stage": FreeWard.Stage.DONE, "safe": [true, true, true]})
		bury(level, "FreeWard")
	if mission > 17:
		items.append_array([Director.CHAPEL_KEY, Director.COLD_KEY])
		level.part("Director").load_state({"stage": Director.Stage.DONE, "seen": [true, true, true, true]})
		bury(level, "Director")
	if mission > 18:
		items.append(SevenNames.LOCKER_KEY)
		level.part("Chapel").load_state({"stage": SevenNames.Stage.DONE, "read": true, "lit": [], "baby": true})
	if mission > 19:
		level.part("SealedRoom").load_state({"stage": SealedRoom.Stage.DONE, "lit": [], "sent": true, "tray": true})
		bury(level, "SealedRoom")
	level.is_deadly = false
	player.wounds.deadly = false
	player.items.append_array(items)
	SharedWorld.applying = false
	if SharedWorld.it:
		SharedWorld.it._bag_was = SharedWorld.it._bag()
