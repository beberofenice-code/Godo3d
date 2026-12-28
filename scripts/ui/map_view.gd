class_name MapView
extends Control
## One floor of the hospital, drawn by tools/build_map.gd, with the names of its rooms, an arrow where he stands, and a ring
## where the goal is. In a co-op match also a dot for each of the others.

## Where the pictures lie in the level: X and Z, in m.
const AREA := Rect2(-43, -29, 90, 32)
const FLOORS: Array[Texture2D] = [
	preload("res://assets/menu/map_0.png"), preload("res://assets/menu/map_1.png"), preload("res://assets/menu/map_2.png"), preload("res://assets/menu/map_3.png"),
]
const FONT := preload("res://assets/menu/fonts/barlow_condensed_600.woff2")
const INK := Color("c9d6e2")
const SHADE := Color("0a0e13")
const HIM := Color("ffd27a")
const GOAL := Color("ff5a48")
const OTHERS := Color("6fe39a")
const TEXT := 17
const PULSE := 1.2

## The middle of each name, X and Z in m. A line break where the room is narrow.
const NAMES := [
	{"BOILER ROOM": Vector2(-19, -12), "ELEVATOR": Vector2(-1.1, -13), "LAUNDRY": Vector2(13, -6.6), "MORGUE": Vector2(38.4, -7.2), "STAIR 1F": Vector2(21.2, -8.2)},
	{"EMERGENCY": Vector2(33.4, -12.4), "HALLWAY": Vector2(14.4, -5.9), "LOBBY": Vector2(0, -2.9), "WAITING\nROOM": Vector2(-13.8, -9.9), "PHARMACY": Vector2(-26.6, -12.6),
		"CORRIDOR": Vector2(-26, -5.9), "CAFETERIA": Vector2(-18, -21.8), "REAR CORRIDOR": Vector2(4.6, -18.6), "X-RAY": Vector2(18.9, -12.6), "MRI": Vector2(16, -20.4),
		"FRONT DOORS": Vector2(0, 1.5), "AMBULANCE\nDOORS": Vector2(38.8, -3.9), "YARD\nGENERATOR": Vector2(-39.4, -14.4)},
	{"WARD": Vector2(22.4, -11.4), "ROOM 204": Vector2(29, -0.9), "LANDING": Vector2(0, -6.6), "CHILDREN'S\nROOM": Vector2(-28.6, -14.2), "ISOLATION": Vector2(-15.6, -17.4),
		"STAIR 3F": Vector2(-18.4, -0.6)},
	{"CHAPEL": Vector2(-26, -7.2), "PADDED\nCELL": Vector2(-14.3, -1.5), "PSYCHIATRY": Vector2(-0.6, -6.6), "SURGERY": Vector2(21, -5.6)},
]

var floor := 1:
	set(to):
		floor = to
		queue_redraw()
var him := Vector3.ZERO
## His turn, in rad.
var facing := 0.0
var goals: Array = []
var others: Array[Vector3] = []

var _time := 0.0


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


## Where a place of the level is on this map, in pixels.
func spot(at: Vector2) -> Vector2:
	var to := picture()
	return to.position + (at - area().position) / area().size * to.size


static func area() -> Rect2:
	return GameSession.building.area if GameSession.building else AREA


## There is a picture of this floor.
static func has_floor(which: int) -> bool:
	return GameSession.building.is_empty() or GameSession.building.floors.has(which)


func picture() -> Rect2:
	var big := minf(size.x / area().size.x, size.y / area().size.y)
	return Rect2((size - area().size * big) / 2.0, area().size * big)


func _draw() -> void:
	draw_texture_rect(GameSession.building.floors[floor] if GameSession.building else FLOORS[floor], picture(), false)
	var names: Dictionary = GameSession.building.names[floor] if GameSession.building else NAMES[floor]
	for title: String in names:
		var lines := title.split("\n")
		var at := spot(names[title]) + Vector2(0, TEXT * (0.36 - 0.5 * (lines.size() - 1)))
		for line in lines:
			var from := at - Vector2(FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT).x / 2.0, 0)
			draw_string_outline(FONT, from, line, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT, 7, SHADE)
			draw_string(FONT, from, line, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT, INK)
			at.y += TEXT
	for goal: Vector3 in goals:
		if GoalPlaces.floor_at(goal.y) != floor:
			continue
		var at := spot(Vector2(goal.x, goal.z))
		var beat := fposmod(_time / PULSE, 1.0)
		draw_circle(at, 6.0, GOAL)
		draw_arc(at, 11.0, 0, TAU, 32, GOAL, 3.0, true)
		draw_arc(at, 11.0 + 13.0 * beat, 0, TAU, 32, Color(GOAL, 1.0 - beat), 2.0, true)
	for other in others:
		if GoalPlaces.floor_at(other.y) == floor:
			var at := spot(Vector2(other.x, other.z))
			draw_circle(at, 8.0, SHADE)
			draw_circle(at, 6.0, OTHERS)
	if GoalPlaces.floor_at(him.y) == floor:
		var edge := area().grow(-1.0)
		_draw_arrow(spot(Vector2(him.x, him.z).clamp(edge.position, edge.end)))


func _draw_arrow(at: Vector2) -> void:
	var ahead := Vector2(-sin(facing), -cos(facing))
	var side := ahead.orthogonal()
	for big: float in [19.0, 14.0]:
		draw_colored_polygon(PackedVector2Array([at + ahead * big, at - ahead * big * 0.75 + side * big * 0.72, at - ahead * big * 0.35, at - ahead * big * 0.75 - side * big * 0.72]),
				SHADE if big > 15.0 else HIM)
