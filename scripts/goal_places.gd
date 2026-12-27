class_name GoalPlaces
## Where each step of scripts/goals.gd is done, for the map in the pause menu: its id, and one place or more in the level.
## The height only says which floor. A step without a place here has no mark on the map.

const FLOORS: Array[float] = [-4.0, 0.0, 4.0, 8.0]

const PLACES := {
	# Mission 1
	"chain": [Vector3(24.4, 0, -9)], "cutters": [Vector3(35.2, 0, -9)], "lock": [Vector3(35.2, 0, -9)], "log": [Vector3(35.9, 0, -8.2)],
	"tag": [Vector3(34, 0, -17)], "clock": [Vector3(24.7, 0, -12.6)], "tag_and_clock": [Vector3(34, 0, -17), Vector3(24.7, 0, -12.6)],
	# Mission 2
	"corridor": [Vector3(-19.4, 0, -6)], "lobby": [Vector3(6.5, 0, -9)], "waiting_room": [Vector3(-9.0, 0, -9)], "coin_return": [Vector3(-19.2, 0, -7.1)],
	"tape_note": [Vector3(-16.1, 0, -10.7)], "channel_note": [Vector3(-19.2, 0, -8.6)], "tv_notes": [Vector3(-16.1, 0, -10.7), Vector3(-19.2, 0, -8.6)],
	"tv": [Vector3(-9.2, 0, -11)],
	# Mission 3
	"staff_door": [Vector3(-26.4, 0, -8.4)], "diagnostics": [Vector3(22, 0, -10.6)], "drawer": [Vector3(-28.7, 0, -8.8)], "shutter": [Vector3(-30.4, 0, -7.4)],
	"rx": [Vector3(-31.3, 0, -10.9)], "code": [Vector3(-31.3, 0, -12.3)], "rx_and_code": [Vector3(-31.3, 0, -10.9), Vector3(-31.3, 0, -12.3)],
	"scale": [Vector3(-28.7, 0, -8.8)],
	# Mission 4, and down
	"hatch": [Vector3(17, 0, -7.6)], "keycard": [Vector3(-24, 0, -15.4)], "cage": [Vector3(-25, 0, -14)], "magnet": [Vector3(18.7, 0, -17.3)],
	"number": [Vector3(16.8, 0, -14.5)], "films": [Vector3(16.8, 0, -14.5)], "film_back": [Vector3(16.8, 0, -14.5)], "lightbox": [Vector3(16.8, 0, -14.5)],
	"film_4": [Vector3(21.6, 0, -14.5)],
	# Mission 5
	"generator": [Vector3(-25.6, -4, -13.8)], "valves": [Vector3(-13.9, -4, -7.4)], "board": [Vector3(-22.5, -4, -15.4)], "elevator": [Vector3(-1.1, -4, -10.4)],
	# Mission 6
	"stairs": [Vector3(4.6, 4, -8.4)], "key_3f": [Vector3(31.4, 4, -15.2)], "order": [Vector3(30.6, 4, -4.6)], "iv_chart": [Vector3(31.4, 4, -13)],
	"monitor": [Vector3(31.2, 4, -6.2)], "room_204": [Vector3(31.2, 4, -6.2)], "yard": [Vector3(-40, 0, -11)], "fuse_in": [Vector3(41.5, 0, -6.5)],
	"fuse_box": [Vector3(41.5, 0, -6.5)], "fuse": [Vector3(-23.1, 0, -27)],
	"free_santos": [Vector3(28.6, 4, -5.3)],
	# Missions 7 and 8
	"lever": [Vector3(-5.3, 8, -2.9)], "lullaby": [Vector3(-27.6, 4, -10.8)], "chalk": [Vector3(-28.5, 4, -11.7)], "childrens_room": [Vector3(-25.6, 4, -9.3)],
	"drawing": [Vector3(-27.4, 4, -11.7)], "cell": [Vector3(-14.8, 8, -7.0)], "marks": [Vector3(-14.2, 8, -3.4)], "rose": [Vector3(-26, 8, -2.4)],
	"free_vidal": [Vector3(-13.2, 8, -5.3)], "free_cruz": [Vector3(-21.6, 8, -4)],
	# Mission 9
	"surgery": [Vector3(21.5, 8, -8.5)], "chute": [Vector3(17, 8, -7.4)], "stay": [Vector3(36.8, -4, -9.9)], "hide": [Vector3(36.8, -4, -9.9)],
	"morgue": [Vector3(30.8, -4, -3)], "facts": [Vector3(43.6, -4, -6), Vector3(37.2, -4, -10), Vector3(37.7, -4, -5)], "report": [Vector3(39.4, -4, -10.6)],
	"note": [Vector3(37.8, -4, -10.8)], "saw": [Vector3(38.1, -4, -3.4)], "stair_key": [Vector3(37.2, -4, -10)],
	# Mission 10
	"west_door": [Vector3(8.2, -4, -7.4)], "charging": [Vector3(-23.8, -4, -15.4)], "charged": [Vector3(-23.8, -4, -15.4)], "charger": [Vector3(-23.8, -4, -15.4)],
	"throw": [Vector3(-22.5, -4, -15.4)], "run": [Vector3(-10.4, -4, -8.9)], "ride": [Vector3(-1.1, -4, -10.4)], "stair_key_10": [Vector3(37.2, -4, -10)],
	"stairs_up": [Vector3(23.4, -4, -4.6)], "circuit": [Vector3(0.6, 0, -6.6)], "tone": [Vector3(18.4, 0, -14)], "boards": [Vector3(0, 0, -0.6)],
	"evacuate": [Vector3(-7, 0, -4.5)],
}


static func of(id: String) -> Array:
	if id.begins_with("facts_"):
		var facts: Array = PLACES.facts
		var left := []
		for i in 3:
			if ["room", "time of death", "heart weight"][i] in id:
				left.append(facts[i])
		return left
	if id.begins_with("levers_"):
		return PLACES.throw
	return PLACES.get(id, [])


## 0 is the basement, 3 the third floor.
static func floor_at(height: float) -> int:
	return 0 if height < -2.0 else 1 if height < 2.5 else 2 if height < 6.5 else 3
