class_name Archive
extends Node3D
## Mission 6 of Craben, "He waited three hours": the fire axe from its box in the east corridor opens the archive. The files
## stand by the first letter of the name. Three patients without legs lie under the shelves, and one of them has his leg as
## soon as he holds the file. See scripts/craben/dragger.gd.

const ORDERS := ["use_box", "look_under", "wake", "be_clear"]
const FLOOR := -4.0
const DOORS: Array[String] = ["x 12 -10", "x 3 -10"]
## To the medical store.
const STORE := "z 0 -2"
const DRAGGER := preload("res://scenes/characters/dragger.tscn")

const BOX := Vector3(16.105, FLOOR + 1.34, -8.0)
const GLASS := Vector2(0.42, 0.92)
const DESK := FLOOR + 0.762
const BULLETS := Vector3(1.45, DESK, -5.25)
const BANDAGE := Vector3(2.1, DESK, -5.2)
const MORE := 6

## The eight shelves: X and Z of the middle, how wide, and what is written on them. As in tools/craben/plan.py and dress.py.
const ROWS := [
	[12.9, -7.6, 3.6, "A - B"], [6.4, -7.6, 5.6, "C - E"], [12.9, -5.8, 3.6, "F - H"], [6.4, -5.8, 5.6, "I - L"],
	[12.9, -4.0, 3.6, "M - O"], [6.4, -4.0, 5.6, "P - R"], [12.9, -2.2, 3.6, "S - T"], [6.4, -2.2, 5.6, "U - Z"],
]
const DEEP := 0.6
const WRONG: Array[String] = ["", "Carver, Dahl, Eriksen. No Aliebel.", "Falk, Greene, Hale. A headache. No Aliebel.", "Ibsen, Jansen, Lindqvist. A splinter. No Aliebel.",
		"Moss, Nilsen, Okafor. An ankle. No Aliebel.", "Park, Quinn, Rossi. No Aliebel.", "Sato, Santos, Tran. No Aliebel.", "Umali, Vega, Young. No Aliebel."]
## The file sticks out of the first shelf.
const FILE := Vector3(12.25, FLOOR + 1.27, -7.80)
const FOUND := "ALIEBEL. Drowning. Waited 3 hours 40 minutes. Under it, in red: COLD ROOM, DRAWER 9."
const HARRY_SAYS := "Harry: \"Three hours and forty minutes. And I went home.\""

const BREAK := "Break the glass"
const TAKE := "Take the fire axe"
const HAS_IT := "Your friend has the fire axe. The archive in the basement can be opened now."
const JAMMED := "Shelves have fallen against it from inside. With an axe it would give way."
const BREAK_DOOR := "Break the doors open"
const STICKS := "It sticks. And something scratches on the floor behind you."
const BROKEN := "It gives way. It smells of paper in there, and of coffee."

## Where they lie, how they are turned, in degrees, and when they come out after the file, in s.
const LIE := [[Vector3(12.7, FLOOR, -7.6), 90.0, 0.7], [Vector3(12.9, FLOOR, -5.8), -90.0, 6.0], [Vector3(7.2, FLOOR, -4.0), -90.0, 13.0]]
const CALLS_EVERY := 3.0

enum Stage { SHUT, SEARCH, FIGHT, CLEAR }

@export var player: Player

var stage := Stage.SHUT
var broken := false
var draggers: Array[Dragger] = []

var _since := 0.0
var _until_call := 0.0
var _pane := MeshInstance3D.new()
var _axe := MeshInstance3D.new()
var _file: StaticBody3D

@onready var _level: Craben = get_parent()


class Box extends StaticBody3D:
	var archive: Archive

	func get_prompt(_player: Player) -> String:
		return "" if archive.stage != Stage.SHUT else TAKE if archive.broken else BREAK

	func interact(who: Player) -> void:
		SharedWorld.order(archive, "use_box", [archive.broken, Craben.id_of(who)])


class Shelf extends StaticBody3D:
	var archive: Archive
	var which := 0

	func get_prompt(_player: Player) -> String:
		return "Look under " + ROWS[which][3] if archive.stage == Stage.SEARCH else ""

	func interact(who: Player) -> void:
		SharedWorld.order(archive, "look_under", [which, Craben.id_of(who)])


func lay_out() -> void:
	for title in DOORS:
		var door := _level.door_below(title)
		door.opens_by_hand = false
		door.locked_message = JAMMED
		door.opened.connect(_on_door.bind(door), CONNECT_ONE_SHOT)
	var store := _level.door_below(STORE)
	store.opens_by_hand = false
	store.locked_message = STICKS
	var box := Box.new()
	box.archive = self
	_level.thing(box, "axe_box", BOX, 90.0, Vector3(0.5, 1.0, 0.25), "", true)
	_pane.mesh = QuadMesh.new()
	(_pane.mesh as QuadMesh).size = GLASS
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.62, 0.78, 0.80, 0.22)
	glass.roughness = 0.08
	_pane.material_override = glass
	_pane.position.z = 0.150
	_axe.mesh = Arms.mesh_of("axe")
	_axe.material_override = preload("res://assets/craben/loose.tres")
	_axe.transform = Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, 0.0), Vector3(0.0, -0.27, 0.075))
	for one: MeshInstance3D in [_pane, _axe]:
		one.layers = LooseThings.LAYER
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.visibility_range_end = LooseThings.SEEN_TO
		box.add_child(one)
	for i in ROWS.size():
		var shelf := Shelf.new()
		shelf.archive = self
		shelf.which = i
		shelf.name = "Shelf%d" % (i + 1)
		shelf.collision_layer = LooseThings.REACH_LAYER
		shelf.collision_mask = 0
		var shape := CollisionShape3D.new()
		var room := BoxShape3D.new()
		room.size = Vector3(ROWS[i][2], 1.9, DEEP + 0.16)
		shape.shape = room
		shelf.add_child(shape)
		shelf.position = Vector3(ROWS[i][0], FLOOR + 1.25, ROWS[i][1])
		add_child(shelf)
	_file = _level.thing(StaticBody3D.new(), "file", FILE, 180.0, Vector3(0.05, 0.2, 0.05), "File")
	_file.collision_layer = 0
	_level.bullets(BULLETS, 20.0, MORE, "ArchiveBullets")
	_level.bandage(BANDAGE, 70.0, "ArchiveBandage")
	for i in LIE.size():
		var one: Dragger = DRAGGER.instantiate()
		one.name = "Dragger%d" % (i + 1)
		one.player = player
		for row: Array in ROWS:
			one.shelves.append(Rect2(row[0] - row[2] / 2.0, row[1] - DEEP / 2.0, row[2], DEEP))
		add_child(one)
		one.lurk(LIE[i][0], deg_to_rad(LIE[i][1]))
		one.died.connect(_on_died)
		draggers.append(one)


# ---------------------------------------------------------------- the axe

## was: whether the glass was broken for him. who: there is only one axe.
func use_box(was: bool, who: int) -> void:
	if stage != Stage.SHUT or was != broken:
		return
	var mine := who == Craben.id_of(player)
	if not broken:
		broken = true
		_pane.visible = false
		Sounds.at(self, "glass_break", BOX, 2.0)
		LooseThings.it.burst(BOX + Vector3(0.15, 0, 0), true)
		if mine:
			player.jolt(Vector3(0.03, 0, -0.02))
			Settings.buzz(90)
		return
	_axe.visible = false
	if mine:
		if player.gun:
			player.gun.put_away()
		player.fight.take("axe", 0)
	else:
		player.hud.show_message(HAS_IT)
	stage = Stage.SEARCH
	_give_way()
	_level.checkpoint("the fire axe")


## The doors of the archive, now that he has the axe.
func _give_way() -> void:
	for title in DOORS:
		var door := _level.door_below(title)
		door.opens_by_hand = true
		if not door.was_opened:
			door.prompt = BREAK_DOOR


func _on_door(door: DoubleDoor) -> void:
	_plain(door)
	Sounds.at(door, "door_burst", DoubleDoor.MIDDLE, 0.0, 40.0)
	player.jolt(Vector3(0.04, 0, -0.03))
	player.hud.show_message(BROKEN)


func _plain(door: DoubleDoor) -> void:
	door.prompt = "Open the doors" if door.get_node_or_null("LeafRight") else "Open the door"


# ---------------------------------------------------------------- the file

func look_under(which: int, who: int) -> void:
	if stage != Stage.SEARCH:
		return
	if who == Craben.id_of(player):
		Sounds.on(player, "paper")
		if which > 0:
			player.hud.show_message(WRONG[which])
	if which > 0:
		return
	_file.visible = false
	player.hud.show_message(FOUND)
	stage = Stage.FIGHT
	_since = 0.0
	_until_call = 0.0


func _physics_process(delta: float) -> void:
	if stage != Stage.FIGHT:
		return
	_since += delta
	var alive := draggers.filter(func(one: Dragger) -> bool: return not one.dead)
	for i in draggers.size():
		var one := draggers[i]
		# The next one, too, when all before it are dead.
		if one.is_lurking() and (_since > LIE[i][2] or i > 0 and alive.size() == draggers.size() - i and _since > LIE[0][2] + 2.0):
			SharedWorld.agree(self, "wake", [i, Craben.id_of(_level.next_one())])
			break
	_until_call -= delta
	if _until_call <= 0.0:
		_until_call = CALLS_EVERY
		for one: Dragger in alive:
			if not one.is_lurking():
				_level.tell_of(one, 120.0)


func wake(which: int, who: int) -> void:
	if draggers[which].is_lurking():
		SharedHunters.hand(draggers[which], who)
		draggers[which].come_out()


func _on_died() -> void:
	if stage == Stage.FIGHT and draggers.all(func(one: Dragger) -> bool: return one.dead):
		SharedWorld.agree(self, "be_clear")


func be_clear() -> void:
	if stage != Stage.FIGHT:
		return
	stage = Stage.CLEAR
	_open_store()
	_level.checkpoint("the archive")
	await get_tree().create_timer(2.5, false).timeout
	player.hud.show_subtitle(HARRY_SAYS)


func _open_store() -> void:
	_level.door_below(STORE).opens_by_hand = true


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"stage": stage, "broken": broken}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	broken = state.broken
	_pane.visible = not broken
	for title in DOORS:
		var door := _level.door_below(title)
		if door.was_opened:
			if door.opened.is_connected(_on_door):
				door.opened.disconnect(_on_door)
	if stage >= Stage.SEARCH:
		_axe.visible = false
		_give_way()
	if stage == Stage.CLEAR:
		_file.visible = false
		_open_store()
