class_name Items
## What the pause menu says about the things Lukas carries. The keys are the `item` of a Pickup.

const INFO := {
	"key_hardware": {
		"name": "Hardware store key", "does": "Unlocks the hardware store in Bagakay, at the west end of Main Street.",
		"icon": preload("res://assets/menu/icons/key.svg"),
	},
	"key_nicole": {
		"name": "Nicole's key", "does": "Unlocks Nicole's house on the south street.",
		"icon": preload("res://assets/menu/icons/key.svg"),
	},
	"key_church": {
		"name": "Church key", "does": "Unlocks the church of Bagakay, west of the park.",
		"icon": preload("res://assets/menu/icons/key.svg"),
	},
	"wristband": {
		"name": "Wristband", "does": "WAIPU HOSPITAL. NICOLE. OCTOBER 14, 1988. She had kept it.",
		"icon": preload("res://assets/menu/icons/film.svg"),
	},
	"cold_bottles": {
		"name": "Frozen bottles", "does": "For the vaccine. They must not thaw: straight to the nurse with them.",
		"icon": preload("res://assets/menu/icons/bottle.svg"),
	},
	"needle": {
		"name": "The nurse's needle", "does": "For four small tubes of blood. She has boiled it.",
		"icon": preload("res://assets/menu/icons/needle.svg"),
	},
	"black_splinter": {
		"name": "Black splinter", "does": "Out of the large one at the school. It is cold, and it pulls at the hand.",
		"icon": preload("res://assets/menu/icons/splinter.svg"),
	},
	"vaccine": {
		"name": "Vaccine", "does": "Six doses, mixed in Bagakay. It makes the black lines go, for good.",
		"icon": preload("res://assets/menu/icons/vaccine.svg"),
	},
	"friends_blood": {
		"name": "Four tubes of blood", "does": "From Nicole's friend, who was near her and stayed well.",
		"icon": preload("res://assets/menu/icons/blood_tube.svg"),
	},
	"bolt_cutters": {
		"name": "Bolt cutters", "does": "Cuts one chain. The blades will not take a second.",
		"icon": preload("res://assets/menu/icons/bolt_cutters.svg"),
	},
	"keycard": {
		"name": "Upper floors keycard", "does": "Opens the card gates by the stairs.",
		"icon": preload("res://assets/menu/icons/keycard.svg"),
	},
	"battery": {
		"name": "Spare battery", "does": "For the lamp. Tap it in the game, or press R, to put it in.",
		"icon": preload("res://assets/menu/icons/battery.svg"),
	},
	"key_cage": {
		"name": "Pharmacy cage key", "does": "Opens the wire cage in the pharmacy.",
		"icon": preload("res://assets/menu/icons/key.svg"),
	},
	"key_pharmacy": {
		"name": "Pharmacy corridor key", "does": "Unlocks the door from the waiting room to the pharmacy.",
		"icon": preload("res://assets/menu/icons/key.svg"),
	},
	"key_diagnostics": {
		"name": "Diagnostics key", "does": "Unlocks the doors to X-ray and MRI, off the hallway.",
		"icon": preload("res://assets/menu/icons/key.svg"),
	},
	"film_4": {
		"name": "X-ray film 4", "does": "Belongs on the lightbox in the X-ray booth.",
		"icon": preload("res://assets/menu/icons/film.svg"),
	},
	"key_stair": {
		"name": "Basement stair key", "does": "Unlocks the gate at the foot of the basement stair.",
		"icon": preload("res://assets/menu/icons/key.svg"),
	},
	"bone_saw": {
		"name": "Bone saw", "does": "Gets through the growth, as long as its battery holds.",
		"icon": preload("res://assets/menu/icons/bone_saw.svg"),
	},
	"bone_saw_empty": {
		"name": "Bone saw, empty", "does": "The battery is dead. It has a plug, for a charger.",
		"icon": preload("res://assets/menu/icons/bone_saw.svg"),
	},
	"fuse_craben": {
		"name": "Generator fuse", "does": "For the generator in the basement of Craben. It goes into the holder beside the crank.",
		"icon": preload("res://assets/menu/icons/fuse.svg"),
	},
	"generator_fuse": {
		"name": "Generator fuse", "does": "For the yard generator. The box is by the ambulance doors.",
		"icon": preload("res://assets/menu/icons/fuse.svg"),
	},
	"fuse_30a_1": {
		"name": "30A fuse 1", "does": "For the lock box beside the way out.",
		"icon": preload("res://assets/menu/icons/fuse.svg"),
	},
	"fuse_30a_2": {
		"name": "30A fuse 2", "does": "For the lock box beside the way out.",
		"icon": preload("res://assets/menu/icons/fuse.svg"),
	},
	"quarantine_keycard": {
		"name": "Quarantine keycard", "does": "For the lock box beside the way out.",
		"icon": preload("res://assets/menu/icons/keycard.svg"),
	},
	"override_code": {
		"name": "Override code", "does": "For the lock box beside the way out.",
		"icon": preload("res://assets/menu/icons/padlock.svg"),
	},
	"flashlight": {
		"name": "Flashlight", "does": "Tap LIGHT, or press F, for on and off.",
		"icon": preload("res://assets/menu/icons/flashlight.svg"),
	},
	"bandage": {
		"name": "Bandage", "does": "Heals one wound. Tap it in the game, or press H. It takes 4 seconds.",
		"icon": preload("res://assets/menu/icons/bandage.svg"),
	},
	"key_emergency": {
		"name": "Emergency key", "does": "Unlocks the doors that lead out of Emergency.",
		"icon": preload("res://assets/menu/icons/key.svg"),
	},
	"film_craben": {
		"name": "X-ray", "does": "A doctor of this house, with a light in him. For the light box in the booth.",
		"icon": preload("res://assets/menu/icons/film.svg"),
	},
	"key_plaster": {
		"name": "Plaster room key", "does": "Unlocks the Plaster room, beside the X-ray room.",
		"icon": preload("res://assets/menu/icons/key.svg"),
	},
	"key_craben_pharmacy": {
		"name": "Pharmacy key", "does": "Unlocks the pharmacy, in the corridor behind the lobby.",
		"icon": preload("res://assets/menu/icons/key.svg"),
	},
	"key_stairs_c": {
		"name": "Basement stairs key", "does": "Unlocks the south stairs, at the end of the east corridor. Dr. Clara gave it to you.",
		"icon": preload("res://assets/menu/icons/key.svg"),
	},
	"revolver": {
		"name": "Revolver", "does": "Tap FIRE, or press the right mouse button. The whole floor hears it.",
		"icon": preload("res://assets/menu/icons/revolver.svg"),
	},
	"stormglass": {
		"name": "Stormglass SG-07", "does": "Hold FIRE for bolts. With SCOPE it is the big shot, which takes five. It turns them to glass, and glass breaks.",
		"icon": preload("res://assets/menu/icons/stormglass.svg"),
	},
	"key_3f": {
		"name": "Third floor key", "does": "Unlocks the gate on the second floor landing.",
		"icon": preload("res://assets/menu/icons/key.svg"),
	},
}


## Each kind of thing once, in the order he found them.
static func kinds(items: Array[String]) -> Array[String]:
	var found: Array[String] = []
	for item in items:
		if not found.has(item):
			found.append(item)
	return found


static func info(item: String) -> Dictionary:
	if Arms.KINDS.has(item):
		return Arms.KINDS[item]
	return INFO.get(item, {"name": item.capitalize(), "does": "", "icon": null})
