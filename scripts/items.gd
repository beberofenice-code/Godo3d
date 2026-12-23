class_name Items
## What the pause menu says about the things Lukas carries. The keys are the `item` of a Pickup.

const INFO := {
	"bolt_cutters": {
		"name": "Bolt cutters", "does": "Cuts one chain. The blades will not take a second.",
		"icon": preload("res://assets/menu/icons/bolt_cutters.svg"),
	},
	"keycard": {
		"name": "Upper floors keycard", "does": "Opens the card gates by the stairs.",
		"icon": preload("res://assets/menu/icons/keycard.svg"),
	},
	"key_3f": {
		"name": "Third floor key", "does": "Unlocks the gate on the second floor landing.",
		"icon": preload("res://assets/menu/icons/key.svg"),
	},
}


static func info(item: String) -> Dictionary:
	return INFO.get(item, {"name": item.capitalize(), "does": "", "icon": null})
