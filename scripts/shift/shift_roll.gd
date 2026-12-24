class_name ShiftRoll
extends RefCounted
## What one number makes of the hospital, sheet docs/sketches/systems/07. The same number gives the same shift on every
## phone. Each stage has its own dice, so a change to one never changes the others.

## A: the fire doors of both loops. One of each is chained, so every room can still be reached.
## (Not packed arrays: as a constant inside another array those come out as garbage.)
const LOOPS: Array[Array] = [[1, 2, 3], [4, 5, 6]]
## B: one thing in each place.
const ITEMS: Array[String] = ["fuse_30a_1", "fuse_30a_2", "quarantine_keycard", "override_code"]
const MORGUE := "morgue"
const CAGE := "cage"
const WARD := "ward"
const CELL := "cell"
## How many spots each place has. Of the 15 drawers, 04 is the hiding place and stands in the way of 05 and 09, and 10
## and 14 have their own story. Of the nightstands, one is walled in by beds.
const PLACES: Dictionary[String, int] = {MORGUE: 10, CAGE: 3, WARD: 8, CELL: 3}
## C: the way out.
const AMBULANCE := "ambulance"
const DRAIN := "drain"
const RADIO := "radio"
const EXITS: Array[String] = [AMBULANCE, DRAIN, RADIO]

var number := 0
var chained: Array[int] = []
## Item -> [place, spot]
var hidden: Dictionary[String, Array] = {}
var way_out := ""
## For whatever the way out has to roll: where the fuel stands, when the signal is lost.
var dice: RandomNumberGenerator


func _init(of_number: int) -> void:
	number = of_number
	var a := _dice("A")
	for loop in LOOPS:
		chained.append(loop[a.randi_range(0, loop.size() - 1)])
	var b := _dice("B")
	var left := ITEMS.duplicate()
	for place in PLACES:
		var item: String = left.pop_at(b.randi_range(0, left.size() - 1))
		hidden[item] = [place, b.randi_range(0, PLACES[place] - 1)]
	way_out = EXITS[_dice("C").randi_range(0, EXITS.size() - 1)]
	dice = _dice("D")


## What lies in this spot, or "".
func at(place: String, spot: int) -> String:
	for item in hidden:
		if hidden[item][0] == place and hidden[item][1] == spot:
			return item
	return ""


func _dice(stage: String) -> RandomNumberGenerator:
	var one := RandomNumberGenerator.new()
	one.seed = hash("%d/%s" % [number, stage])
	return one
