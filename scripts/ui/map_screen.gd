class_name MapScreen
extends CanvasLayer
## The map, opened from the pause menu: a button for each floor, where he is, and where the goal is. On HARD the goal is
## not marked.

signal closed

const TITLES: Array[String] = ["BASEMENT", "FIRST FLOOR", "SECOND FLOOR", "THIRD FLOOR"]

var player: Player

var _goals: Array = []

@onready var view: MapView = %View
## From the third floor down, as they lie in the building.
@onready var floors: Array[Node] = %Floors.get_children()


func _ready() -> void:
	hide()
	Sounds.wire(self)
	var group := ButtonGroup.new()
	for i in floors.size():
		var tab: Button = floors[i]
		tab.button_group = group
		tab.pressed.connect(show_floor.bind(3 - i))
	%Back.pressed.connect(go_back)


func open() -> void:
	var known: GoalKeeper = get_tree().get_first_node_in_group("goals")
	_goals = known.places() if known else []
	view.goals = _goals
	view.him = player.global_position
	view.facing = player.rotation.y
	view.others.assign(Team.others().map(func(mate: Teammate) -> Vector3: return mate.global_position))
	var step := known.step if known else null
	%Next.text = step.goal if step else ""
	(%Next.get_parent() as Control).modulate.a = 1.0 if step else 0.0
	var here := GoalPlaces.floor_at(view.him.y)
	var there := here
	if _goals and not _goals.any(func(at: Vector3) -> bool: return GoalPlaces.floor_at(at.y) == here):
		there = GoalPlaces.floor_at(_goals[0].y)
	%Where.text = "NOT MARKED ON HARD" if step and Difficulty.now() == "hard" else "NOT ON THE MAP" if step and _goals.is_empty() else \
			"" if step == null or _is_town() else "ON THIS FLOOR" if there == here else "ON THE " + TITLES[there] if there else "IN THE BASEMENT"
	for i in floors.size():
		var at := 3 - i
		(floors[i] as Button).visible = not _is_town()
		(floors[i] as Button).disabled = not MapView.has_floor(at)
		(floors[i].get_node("You") as Control).visible = at == here
		(floors[i].get_node("Goal") as Control).visible = _goals.any(func(goal: Vector3) -> bool: return GoalPlaces.floor_at(goal.y) == at)
	show_floor(here)
	show()
	if not DisplayServer.is_touchscreen_available() and not _is_town():
		(floors[3 - here] as Button).grab_focus()


func show_floor(floor: int) -> void:
	view.floor = floor
	%Floor.text = GameSession.building.name if _is_town() else TITLES[floor]
	for i in floors.size():
		(floors[i] as Button).set_pressed_no_signal(3 - i == floor)


## A town has no floors.
func _is_town() -> bool:
	return GameSession.building.get("is_town", false)


func go_back() -> void:
	hide()
	closed.emit()
