class_name BagakayGoals
extends GoalKeeper
## The goal line of Bagakay: every mission says itself what comes next, see scripts/bagakay/town_part.gd. The first one that
## has something to say is the one.

const ORDER: Array[String] = ["Tower", "Streets", "Store", "Hardware", "School", "Generator", "Eatery", "Arm", "Houses", "Health", "Nest", "Vaccine", "Cure", "Taken", "Park", "Sick", "Church", "Ride"]
## Where the steps are, for the map.
const AT := {"storm": Vector3(0, 0, -17.6), "storm_try": Vector3(0, 0, -17.6), "light": Vector3(-11, 0, -13), "store": Vector3(36, 0, 6), "store_two": Vector3(36, 0, 10), "knock": Vector3(34.5, 0, 16), "keeper": Vector3(31.4, 0, 16),
	"hardware": Vector3(-36, 0, 6), "code": Vector3(-32, 0, 12), "cutters": Vector3(-38.5, 0, 14), "gate": Vector3(43, 0, -6.3), "grade3": Vector3(49, 0, -28.6), "teacher": Vector3(52.6, 0, -30.6),
	"generator": Vector3(-14.7, 0, 15.4), "eatery": Vector3(8, 0, 5), "boards": Vector3(9.95, 0, 9.4), "eats": Vector3(8, 0, 8), "cook": Vector3(8.6, 0, 11), "arm": Vector3(-36, 0, 13.6), "arm_light": Vector3(-36, 0, 13.6),
	"friend": Vector3(12.5, 0, 28), "house": Vector3(-3, 0, 28), "mirror": Vector3(-7, 0, 17), "wait": Vector3(-3, 0, 28), "rings": Vector3(-3, 0, 28), "health": Vector3(31.95, 0, 29), "health_door": Vector3(31.95, 0, 29), "page": Vector3(33, 0, 23.5),
	"trail": Vector3(27.4, 0, 23.4), "knots": Vector3(0, 0, -38.4), "scissors": Vector3(1.7, 0, -37.8), "strands": Vector3(0, 0, -38), "lead": Vector3(31.95, 0, 29), "nurse": Vector3(35.8, 0, 25), "nurse_table": Vector3(35.8, 0, 25), "street": Vector3(-36, 0, 4),
	"ice": Vector3(30.2, 0, 4.4), "carry": Vector3(35.8, 0, 25), "yard": Vector3(47, 0, -20), "big": Vector3(47, 0, -20), "blood": Vector3(12.5, 0, 28), "draw": Vector3(13.6, 0, 24.6), "bring": Vector3(35.8, 0, 25),
	"mix": Vector3(35.8, 0, 25), "flame": Vector3(36, 0, 25.4), "boil": Vector3(35.8, 0, 25), "dose": Vector3(-36, 0, 13.6), "arm_wait": Vector3(-36, 0, 13.6),
	"night_driver": Vector3(26.8, 0, -1.6), "pull_out": Vector3(35.4, 0, -0.2), "sick": Vector3(-40, 0, -23), "last_dose": Vector3(-40, 0, -23), "horn": Vector3(-29, 0, -23), "ride": Vector3(-23, 0, -17),
	"tower": Vector3(10.5, 0, -13),
	"church_key": Vector3(0, 0, -17.6), "church": Vector3(-30.3, 0, -23),
	"side": Vector3(-52, 0, -16.6), "bell": Vector3(-33.6, 0, -32.4), "her": Vector3(-33.6, 0, -32.4), "hold": Vector3(-40, 0, -23), "shut": Vector3(-30.6, 0, -23), "barred": Vector3(-40, 0, -23)}

@onready var _level: Bagakay = get_parent()


func next_step() -> Step:
	for title in ORDER:
		var one := (_level.part(title) as TownPart).next_step()
		if one:
			return one
	return null


func places() -> Array:
	return [AT[step.id]] if step and AT.has(step.id) and Difficulty.now() != "hard" else []
