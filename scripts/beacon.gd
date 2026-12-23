extends Node3D
## The amber beacon over the isolation suite. Runs on a battery.

const TURN := 1.6


func _process(delta: float) -> void:
	rotation.y = wrapf(rotation.y + delta * TAU / TURN, 0.0, TAU)
