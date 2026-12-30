extends RefCounted
## Everything in Bagakay is done up to this part, on this phone. In co-op every phone has to do it, see tests/coop_bagakay.gd.

const PARTS: Array[String] = ["Store", "Hardware", "School", "Generator", "Eatery", "Arm", "Houses", "Health", "Nest", "Vaccine", "Cure", "Taken", "Park"]


static func done(level: Bagakay, player: Player, last: String) -> void:
	SharedWorld.applying = true
	level.is_deadly = false
	player.wounds.deadly = false
	level.doorbell.is_silent = true
	for title in Bagakay.PARTS:
		for one: Infected in level.part(title).guests:
			one.go_away()
	level.take_gun()
	level.part("Park").is_tried = true
	level.give_light()
	for title: String in ["Stormglass", "Flashlight"]:
		if level.has_node(title):
			level.get_node(title).free()
	for title in PARTS if last else [] as Array[String]:
		var part: TownPart = level.part(title)
		if title == "Park":
			player.items.append(ParkChase.KEY)
			part.load_state({"stage": ParkChase.Stage.DONE})
			break
		part.load_state({"tin": true, "taken": 4.0, "left": true, "key": true, "read": true, "moved": [false, false, true], "stage": Nest.Stage.DONE, "soft": [-1.0, -1.0, -1.0, -1.0, -1.0], "rung": true, "walked": 60.0, "surprised": 2, "found": 2, "open": true, "told": true, "looked": true, "on": true, "free": true, "shown": true, "done": true})
		match title:
			"Vaccine":
				part.stage = Vaccine.Stage.DONE
			"Cure":
				part.stage = Cure.Stage.DONE
			"Taken":
				part.stage = Taken.Stage.DONE
			"Hardware":
				level.door("SchoolGate").open(true)
		if title == last:
			break
	SharedWorld.applying = false
	if SharedWorld.it:
		SharedWorld.it._bag_was = SharedWorld.it._bag()


## All of them sit in the church, and the doors are barred.
static func seated(level: Bagakay, player: Player, stage: int, sits := true) -> void:
	done(level, player, "Park")
	SharedWorld.applying = true
	var church: Church = level.part("Church")
	church.load_state({"stage": Church.Stage.READY, "side": true})
	church.after_resume()
	church.stage = stage as Church.Stage
	if sits:
		for one: Array in Church.COMING:
			var who: Survivor = level.someone(one[0])
			who.seat = Transform3D(Basis(Vector3.UP, PI / 2.0), one[3])
			who.sit_down(true)
	SharedWorld.applying = false
