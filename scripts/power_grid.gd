class_name PowerGrid
extends Node
## What the breaker board in the boiler room feeds, sheets 16 and UI 06B. Two circuits at most: a third trips the oldest.

signal changed

const CIRCUITS: Array[String] = ["1F", "2F", "3F", "B1"]
const MOST := 2

## The circuits that are on, the oldest first.
var active: Array[String] = []


func is_on(circuit: String) -> bool:
	return active.has(circuit)


## The circuit that one more would trip, or "".
func trips_next() -> String:
	return active[0] if active.size() == MOST else ""


func turn_on(circuit: String) -> void:
	if is_on(circuit) or not CIRCUITS.has(circuit):
		return
	if active.size() == MOST:
		active.pop_front()
	active.append(circuit)
	changed.emit()


func turn_off(circuit: String) -> void:
	if is_on(circuit):
		active.erase(circuit)
		changed.emit()
