class_name NoiseDirector
extends RefCounted
## Loud things in a quarantine shift, sheet SYS 07: whatever hunts hears them by plain distance, through walls and floors.
## One that cannot leave its floor goes to the place right above or below.

const RADIO := 18.0
const CHUTE := 18.0
const PUMP := 24.0


static func make(at: Vector3, carries: float) -> void:
	if ShiftDirector.it == null:
		return
	for one in ShiftDirector.it.get_tree().get_nodes_in_group("threats"):
		if one is Hunter and one.global_position.distance_to(at) <= carries:
			one.hear(Vector3(at.x, one.global_position.y, at.z), carries)
