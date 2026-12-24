class_name LampKeeper
extends Node
## Switches off the lamps with shadows that the player cannot see from where he is. Every one that is on draws the things
## around it again, through floors and walls, and takes room in the shadow map from the lamps he does see.
## In the east wing his eyes also skip the areas that no window or stair there looks out on.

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

## The ward, the corridor behind it and room 204. Not the shaft of the chute between them.
const EAST_WING: Array[AABB] = [
	AABB(Vector3(14, 3.5, -16.5), Vector3(18.5, 3.8, 9.4)), AABB(Vector3(14, 3.5, -5.95), Vector3(12, 3.8, 3.5)),
	AABB(Vector3(26, 3.5, -7), Vector3(6.5, 3.8, 5)),
]
const EVERYTHING := 0xFFFFF
## Chapel, cell, surgery, laundry, basement stair and passage, elevator car, waiting room and X-ray booth, pharmacy
## and MRI.
const NOT_FROM_THERE := 128 | 256 | 4096 | 8192 | 16384 | 65536 | 131072 | 262144 | 524288

@export var player: Player

## Where the camera hangs that he watches on the security desk. Meanwhile nothing else is drawn.
var watched := Vector3.INF

var _lamps: Dictionary[Light3D, Array] = {}


func _ready() -> void:
	for path in SEEN_FROM:
		_lamps[get_parent().get_node(path) as Light3D] = SEEN_FROM[path]


func _process(_delta: float) -> void:
	apply(watched if watched.is_finite() else player.global_position)


func apply(at: Vector3) -> void:
	var in_east_wing := EAST_WING.any(func(place: AABB) -> bool: return place.has_point(at))
	player.see_layers(EVERYTHING & ~NOT_FROM_THERE if in_east_wing else EVERYTHING)
	for lamp in _lamps:
		var lantern := lamp.get_parent() as Lantern
		var burns := lantern == null or lantern.lit
		lamp.visible = burns and _lamps[lamp].any(func(place: AABB) -> bool: return place.has_point(at))
