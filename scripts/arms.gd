class_name Arms
## What he can hit and throw with. Nothing here kills: a hit makes it stagger, and after enough of them it runs off, see
## Hunter.hurt().

## near: how far a stab or a blow reaches, in m, 0 for things that are only good for throwing. at: the moment it lands, and
## rest: when the next may come, in s. hurts and thrown_hurts: how badly. left: how many hits until it breaks, 0 for never.
## loud: how far off it is heard when it lands, in m. stays: he does not throw it, and it takes no room on his belt.
const KINDS := {
	"axe": {
		"name": "Fire axe", "does": "Hits hardest, and never breaks. Tap ATTACK near one of them.",
		"near": 2.4, "at": 0.24, "rest": 1.05, "hurts": 4.0, "thrown_hurts": 0.0, "left": 0, "loud": 15.0, "breath": 0.12,
		"tap": "SWING", "move": "swing", "breaks": "", "stays": true,
		"take": "Take the fire axe", "mesh": preload("res://assets/models/axe.res"), "icon": preload("res://assets/menu/icons/axe.svg"),
	},
	"pipe": {
		"name": "Iron pipe", "does": "Hits hard. Tap ATTACK near one of them.",
		"near": 2.4, "at": 0.24, "rest": 0.95, "hurts": 2.5, "thrown_hurts": 2.0, "left": 8, "loud": 15.0, "breath": 0.10,
		"tap": "SWING", "move": "swing", "breaks": "The pipe bends and is no good any more.",
		"take": "Take the pipe", "mesh": preload("res://assets/models/pipe.res"), "icon": preload("res://assets/menu/icons/pipe.svg"),
	},
	"knife": {
		"name": "Kitchen knife", "does": "Tap ATTACK to stab. Hold it, look at one of them, and let go to throw.",
		"near": 2.15, "at": 0.13, "rest": 0.55, "hurts": 2.0, "thrown_hurts": 3.0, "left": 5, "loud": 9.0, "breath": 0.04,
		"tap": "STAB", "move": "stab", "breaks": "The blade snaps.",
		"take": "Take the knife", "mesh": preload("res://assets/models/knife.res"), "icon": preload("res://assets/menu/icons/knife.svg"),
	},
	"dish": {
		"name": "Steel dish", "does": "To throw. It rings loud, so it can also lead them away from you.",
		"near": 0.0, "at": 0.0, "rest": 0.7, "hurts": 0.0, "thrown_hurts": 1.0, "left": 0, "loud": 17.0, "breath": 0.0,
		"tap": "THROW", "move": "throw", "breaks": "",
		"take": "Take the steel dish", "mesh": preload("res://assets/models/dish.res"), "icon": preload("res://assets/menu/icons/dish.svg"),
	},
	"bottle": {
		"name": "Glass bottle", "does": "To throw. It shatters, and they come to where it does.",
		"near": 0.0, "at": 0.0, "rest": 0.7, "hurts": 0.0, "thrown_hurts": 2.0, "left": 1, "loud": 17.0, "breath": 0.0,
		"tap": "THROW", "move": "throw", "breaks": "",
		"take": "Take the bottle", "mesh": preload("res://assets/models/bottle.res"), "icon": preload("res://assets/menu/icons/bottle.svg"),
	},
	"fire": {
		"name": "Burning bottle", "does": "To throw. It burns everything within two meters of where it breaks. You too.",
		"near": 0.0, "at": 0.0, "rest": 0.7, "hurts": 0.0, "thrown_hurts": 1.0, "left": 1, "loud": 17.0, "breath": 0.0,
		"tap": "THROW", "move": "throw", "breaks": "",
		"take": "Take the burning bottle", "mesh": preload("res://assets/craben/fire_bottle.res"), "icon": preload("res://assets/menu/icons/fire.svg"),
	},
}
## That one is no thing to hit with, and has a button of its own, see scripts/craben/revolver.gd.
const GUN := preload("res://assets/craben/revolver.res")
const SHOTGUN := preload("res://assets/craben/shotgun.res")
## The first of these that he has is in his hand. Thrown is the last of them first.
const IN_HAND: Array[String] = ["axe", "pipe", "knife", "dish", "bottle", "fire"]


static func mesh_of(kind: String) -> Mesh:
	return GUN if kind == Revolver.KIND else SHOTGUN if kind == Revolver.SHOTGUN else KINDS[kind].mesh
