class_name LampKeeper
extends Node
## Switches off the lamps with shadows that the player cannot see from where he is. Every one that is on draws the things
## around it again, through floors and walls, and takes room in the shadow map from the lamps he does see.

## Where he may stand and see its light, stairs and open doors included, with room to spare. A lamp that is not listed
## here stays on.
const SEEN_FROM: Dictionary[NodePath, Array] = {
	# Shines down both stairs into the lobby and the end of the hallway.
	^"Landing/GuardDesk/Lantern/Light": [AABB(Vector3(-12, -1, -15), Vector3(26, 12.5, 16)), AABB(Vector3(-24, 3, -17), Vector3(12, 4.5, 18))],
	^"ThirdFloor/Lantern/Light": [AABB(Vector3(-22, 5.5, -17), Vector3(38, 7.5, 18))],
	^"Chapel/Lantern/Light": [AABB(Vector3(-33, 7, -17), Vector3(19, 6, 18))],
	^"PaddedCell/Bulb/Light": [AABB(Vector3(-22, 7, -17), Vector3(14, 6, 18))],
	^"ChildrensRoom/NightLamp/Light": [AABB(Vector3(-33, 3, -17), Vector3(21, 4.5, 18))],
	^"SurgerySuite/Rig/Beam": [AABB(Vector3(2, 6.5, -18), Vector3(26, 7, 17))],
	# The basement, its stair, and the chute he falls down.
	^"LaundryRoom/Bulb/Light": [AABB(Vector3(-4, -5, -12), Vector3(36, 4.4, 12)), AABB(Vector3(17, -5, -8), Vector3(8, 8, 6)), AABB(Vector3(15.5, -5, -8), Vector3(3, 16, 3))],
	^"Pharmacy/Spotlight/Beam": [AABB(Vector3(-33, -1, -17), Vector3(19, 4.4, 16))],
}

@export var player: Player

var _lamps: Dictionary[Light3D, Array] = {}


func _ready() -> void:
	for path in SEEN_FROM:
		_lamps[get_parent().get_node(path) as Light3D] = SEEN_FROM[path]


func _process(_delta: float) -> void:
	apply(player.global_position)


func apply(at: Vector3) -> void:
	for lamp in _lamps:
		var lantern := lamp.get_parent() as Lantern
		var burns := lantern == null or lantern.lit
		lamp.visible = burns and _lamps[lamp].any(func(place: AABB) -> bool: return place.has_point(at))
