class_name Bagakay
extends SquadLevel
## Map 3, the town of Bagakay, several years after Waipu Hospital: docs/story/bagakay.md. The town itself is one scene of
## tools/bagakay/build_town.gd. Harry walks through it in its missions, each a node of its own (PARTS). It saves by itself,
## like Craben, at the places the missions name. In co-op Erol and Kent are with him, see scripts/net/squad_level.gd.

const MAP_ID := "bagakay"
const OF_ALL := ["speaks_to", "is_spoken_to", "says_all"]
const NAME := "TOWN OF BAGAKAY"
const START := "the town gate"
const OPENING := "res://scenes/clip/bagakay_story.tscn"
const MAP := preload("res://assets/bagakay/map.png")
## The size of the map picture: x, z, wide, deep.
const AREA := Rect2(-62, -44, 124, 84)
const PARTS: Array[String] = ["Streets", "Store", "Hardware", "School", "Generator", "Eatery", "Arm", "Houses", "Health", "Nest", "Vaccine", "Cure", "Taken", "Sick", "Ride", "Park", "Church", "Tower", "Refill", "Hiding"]
const TAR := Color("0c0a10")
const WELCOME := "Nicole's friend had called you: \"Something is wrong with her. Go to the park first. There is a weapon at the monument, and a light on the bandstand.\""
const COLD := "Harry: \"It is noon, and it is as cold and dark as a cellar.\""
## Kind, where it lies, its turn, and the box for his hand.
const PLACES := [
	["pipe", Vector3(49.6, 0.02, 4.1), 30.0, Vector3(0.9, 0.3, 0.9)],
	["bottle", Vector3(40.5, 1.0, 8.95), 0.0, Vector3(0.4, 0.4, 0.4)],
	["knife", Vector3(-30.1, 1.005, 10.35), 80.0, Vector3(0.6, 0.3, 0.5)],
	["pipe", Vector3(-41.9, 0.905, 10.6), 90.0, Vector3(0.6, 0.3, 0.9)],
	["bottle", Vector3(-6.2, 0.43, 24.6), 0.0, Vector3(0.4, 0.4, 0.4)],
	["pipe", Vector3(1.0, 0.02, 4.6), 70.0, Vector3(0.9, 0.3, 0.9)],
	["pipe", Vector3(-33.2, 0.03, -19.0), 20.0, Vector3(0.9, 0.3, 0.9)],
	["axe", Vector3(-51.6, 0.0, -20.6), 90.0, Vector3(1.1, 0.4, 0.9)],
]
## What the screen and the map call the places: title, and its floor from above. The first that fits counts.
const ROOMS := {
	"1 CHURCH OF BAGAKAY": Rect2(-54, -36, 24.3, 20.5), "2 CHURCH YARD": Rect2(-59, -38, 31.4, 31.6),
	"18 BEHIND THE POND": Rect2(-18, -41, 36, 4.6), "17 HEALTH CENTER": Rect2(28.5, 20.5, 9, 7.6),
	"19 WATCHTOWER": Rect2(7.3, -16.2, 6.4, 6.4), "3 BAGAKAY PARK": Rect2(-18, -40, 36, 34), "4 BAGAKAY SCHOOL": Rect2(30, -38, 26, 9.6), "5 SCHOOL YARD": Rect2(28, -41, 31, 34.8),
	"6 STORE": Rect2(29, 6, 14, 12), "7 HARDWARE STORE": Rect2(-43, 6, 14, 11), "8 NICOLE'S HOUSE": Rect2(-9, 16, 12, 12), "9 HOUSE NEXT DOOR": Rect2(8, 18, 9, 10),
	"10 MAIN STREET": Rect2(-62, -6, 124, 12), "11 SOUTH STREET": Rect2(-62, 28, 124, 10), "12 WEST STREET": Rect2(-28, -44, 10, 84), "13 EAST STREET": Rect2(18, -44, 10, 84),
	"14 CARINDERIA": Rect2(4.5, 6, 7, 7.5), "15 BEHIND THE BARANGAY HALL": Rect2(-18.5, 13.5, 11.5, 3.6),
	"16 ALLEY": Rect2(-9, 6, 28, 22),
}
const NAMES := {"CHURCH": Vector2(-43, -23), "PARK": Vector2(-2, -26), "TOWER": Vector2(10.5, -13), "SCHOOL": Vector2(43, -33.4), "STORE": Vector2(36, 11), "HARDWARE\nSTORE": Vector2(-36, 11), "NICOLE'S\nHOUSE": Vector2(-3, 21.6),
	"CARINDERIA": Vector2(8, 8.2), "GENERATOR\n+ REFILL": Vector2(-14.4, 15.6), "FRIEND": Vector2(12.6, 23), "HEALTH\nCENTER": Vector2(33, 24), "MAIN STREET": Vector2(4, 0.4), "SOUTH STREET": Vector2(4, 33.2), "GATE": Vector2(56.6, 0.4)}
## Where somebody goes who is sent away.
const CORNERS: Array[Vector3] = [Vector3(50, 0, 0), Vector3(30, 0, 2), Vector3(23, 0, 0), Vector3(23, 0, 16), Vector3(23, 0, -20), Vector3(5, 0, 0), Vector3(0, 0, -9), Vector3(-6, 0, -26), Vector3(6, 0, -26), Vector3(-23, 0, 0), Vector3(-23, 0, 14),
	Vector3(-23, 0, -18), Vector3(-44, 0, 0), Vector3(5, 0, 32), Vector3(23, 0, 33), Vector3(44, 0, 33), Vector3(-14, 0, 33), Vector3(-40, 0, 32)]
const STORM_SAYS := "The Stormglass. Hold FIRE to shoot. With SCOPE, holding it is the big shot."
## So long a line stays: for each letter, and at least, in s.
const LETTER := 0.055
const LINE := 2.4

## The clips are due: a new game from the menu.
static var is_due := false

var gun: Stormglass
var people: Dictionary[String, Survivor] = {}

var _tall_map := RID()
var _tall_region := RID()
var _said := 0
## Whose hand it was, see TownPart.is_used().
var by := 1

@onready var nicole: Nicole = $Nicole
@onready var doorbell: Doorbell = $Doorbell


## Before the player and the HUD wake up.
func _enter_tree() -> void:
	SaveGame.keep_apart(MAP_ID)
	_come_in()
	Sleepless.is_known = false
	_set_steps(Nicole.WAYS.cell_size)
	Power.set_on(true, self)
	RenderingServer.global_shader_parameter_set("bagakay_day", 1.0)
	$LooseThings.places = PLACES
	$LooseThings.drops = TAR
	var boxes: Dictionary[String, AABB] = {}
	for title: String in ROOMS:
		var box: Rect2 = ROOMS[title]
		boxes[title] = AABB(Vector3(box.position.x, -1.0, box.position.y), Vector3(box.size.x, 12.0, box.size.y))
	GameSession.building = {"name": NAME, "is_town": true, "rooms": boxes, "start": START, "area": AREA, "floors": {1: MAP}, "names": {1: NAMES}}


func _exit_tree() -> void:
	_set_steps(ProjectSettings.get_setting("navigation/3d/default_cell_size"))
	Power.set_on(true, self)
	SaveGame.back_to_main()
	GameSession.building = {}
	GameSession.selected_character = null
	for one: RID in [_tall_region, _tall_map]:
		if one.is_valid():
			NavigationServer3D.free_rid(one)


## A whole town is measured in larger steps than a hospital.
func _set_steps(size: float) -> void:
	NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map, size)


func _ready() -> void:
	_player.wounds = Wounds.new()
	_player.add_child(_player.wounds)
	_player.wounds.deadly = is_deadly
	add_child(StormEffects.new())
	_player.has_light = false
	_player.flashlight.visible = false
	_make_ways()
	nicole.go_away()
	for title in PARTS:
		part(title).lay_out()
	_player.wounds.died.connect(_on_died)
	(part("Ride") as Ride).over.connect(_on_over)
	saving.find_all()
	if SaveGame.resuming:
		_go_on(_after_resume)
		return
	_begin_together()
	if is_due:
		await _tell()
	await get_tree().create_timer(1.0, false).timeout
	_player.hud.show_message(WELCOME)
	await get_tree().create_timer(6.5, false).timeout
	if _player.hud.is_silent():
		_player.hud.show_subtitle(COLD)


func _after_resume() -> void:
	_wants_save = ""
	if _player.items.has(Revolver.KIND):
		_player.items.erase(Revolver.KIND)
		_player.items.append(Stormglass.STORM)
	for title in PARTS:
		(part(title) as TownPart).after_resume()


## Nicole needs more room than the others: a map of ways of her own.
func _make_ways() -> void:
	_tall_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_tall_map, Nicole.WAYS.cell_size)
	NavigationServer3D.map_set_cell_height(_tall_map, Nicole.WAYS.cell_height)
	NavigationServer3D.map_set_active(_tall_map, true)
	_tall_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_navigation_mesh(_tall_region, Nicole.WAYS)
	NavigationServer3D.region_set_map(_tall_region, _tall_map)
	nicole.walk_on(_tall_map)


## The two clips of the story, before his first step.
func _tell() -> void:
	is_due = false
	var eyes := get_viewport().get_camera_3d()
	_player.frozen = true
	_player.hud.hide()
	Music.hush()
	var clip: CrabenClip = (load(OPENING) as PackedScene).instantiate()
	add_child(clip)
	await clip.get_ready()
	$Wind.stop()
	clip.play()
	await clip.finished
	eyes.make_current()
	clip.queue_free()
	RenderingServer.global_shader_parameter_set("bagakay_day", 1.0)
	$Wind.play()
	Music.speak_up()
	_player.hud.show()
	_player.frozen = false


func part(title: String) -> Node:
	return get_node(title)


func door(title: String) -> DoubleDoor:
	return $Town/Doors.get_node(title)


func lock(one: DoubleDoor, key: String, prompt: String, why: String) -> void:
	one.required_item = key
	one.item_prompt = prompt
	one.locked_message = why


# ---------------------------------------------------------------- what people say

## One line after another. Whoever starts to speak next cuts it short. Returns once it is said.
func talk(lines: Array) -> void:
	_said += 1
	var mine := _said
	for line: String in lines:
		if ": \"" in line:
			_player.hud.show_subtitle(line)
		else:
			_player.hud.show_message(line)
		await get_tree().create_timer(maxf(LINE, line.length() * LETTER), false).timeout
		if mine != _said or not is_inside_tree():
			return


func person(model: String, title: String, at: Vector3, facing: float) -> Survivor:
	var one := Survivor.make(model, title, at, facing)
	add_child(one)
	people[title] = one
	one.interacted.connect(func(who: Player) -> void: SharedWorld.order(self, "speaks_to", [title, id_of(who)]))
	return one


func says_all(text: String) -> void:
	_player.hud.show_message(text)


func someone(title: String) -> Survivor:
	return people[title]


## Somebody wants to talk to one of them. The host says whether they have an answer just now.
func speaks_to(title: String, who: int) -> void:
	if SharedWorld.leads() and people[title].ask.is_valid() and people[title].ask.call():
		SharedWorld.order(self, "is_spoken_to", [title, who])


func is_spoken_to(title: String, who: int) -> void:
	by = who
	people[title].does.call()


# ---------------------------------------------------------------- saved

func _physics_process(_delta: float) -> void:
	if _wants_save and is_quiet() and _stands_free():
		write_down(_wants_save)


func floor_name() -> String:
	return NAME


## A save does not change that. In the end nothing can kill him any more.
func _is_deadly_now() -> bool:
	return _player.wounds.deadly


func is_quiet() -> bool:
	return not PARTS.any(func(title: String) -> bool: return (part(title) as TownPart).is_fighting()) \
			and get_tree().get_nodes_in_group("hunters").all(func(one: Hunter) -> bool: return one.away or one.state == Hunter.State.PATROL)


## He must stand his ground: no time to hide.
func is_held() -> bool:
	return (part("Church") as Church).is_fighting()


func save_state() -> Dictionary:
	return {"light": _player.has_light, "lit": _player.flashlight.visible, "gun": _shots(), "bullets": _in_pocket}


func _shots() -> Array:
	return [gun.loaded, gun.spare, Stormglass.STORM] if gun else []


func own_things() -> Dictionary:
	return {"belt": _player.fight.to_save(), "gun": _shots(), "lit": _player.flashlight.visible, "bullets": _in_pocket}


func _give_own(states: Dictionary, own: Dictionary) -> void:
	states.LooseThings.belt = own.belt
	states["."].gun = own.gun
	states["."].lit = own.lit
	states["."].bullets = own.get("bullets", 0)


func _gun_of(states: Dictionary) -> Array:
	return states.get(".", {}).get("gun", [])


func load_state(state: Dictionary) -> void:
	# Before the light lay in the park, he had it from the start.
	if state.get("light", true):
		give_light()
		_player.switch_light(state.lit)
	_in_pocket = int(state.bullets)
	if state.gun:
		# Before the Stormglass there was a revolver in the school.
		give_gun(int(state.gun[0]) if state.gun.size() > 2 else Stormglass.CELL, int(state.gun[1]))


func give_light() -> void:
	_player.has_light = true
	_player.switch_light(true)
	if not _player.items.has(ParkChase.LIGHT):
		_player.items.append(ParkChase.LIGHT)


## Somebody he was to save is lost: from the last place on, once more.
func go_back_soon() -> void:
	if not is_deadly:
		return
	if Network.in_match():
		SharedWorld.agree(self, "wake_all")
	else:
		_on_died()


func _on_over() -> void:
	var end := BagakayClosing.new()
	add_child(end)
	end.play(_player)


## Three of these places that are so far away from all of them, in m, the nearest first.
func corners(from: Array[Vector3], least: float) -> Array[Vector3]:
	var near := from.filter(func(at: Vector3) -> bool: return how_near(at) > least)
	near.sort_custom(func(a: Vector3, b: Vector3) -> bool: return how_near(a) < how_near(b))
	return near.slice(0, 3)


# ---------------------------------------------------------------- the light of their lamps

## Does the lamp of any of them shine on this place, from so near, in m, and with it so near the middle of the light, in rad?
func is_lit(at: Vector3, reach_of: float, wide: float) -> bool:
	return standing().any(func(one: Node3D) -> bool: return is_lit_by(one, at, reach_of, wide))


func is_lit_by(one: Node3D, at: Vector3, reach_of: float, wide: float) -> bool:
	if not has_lamp_on(one):
		return false
	var to := at - eye_of(one)
	return to.length() < reach_of and looks_from(one).angle_to(to) < wide


func has_lamp_on(one: Node3D) -> bool:
	if one is Player:
		return one.has_light and one.flashlight.visible and not one.is_away()
	return (one as Teammate).has_lamp_on()


func looks_from(one: Node3D) -> Vector3:
	return -(one.head.global_basis.z if one is Player else (one as Teammate)._light.global_basis.z)


# ---------------------------------------------------------------- things

static func _mesh_of(model: String) -> Mesh:
	var own := "res://assets/bagakay/%s.res" % model.get_file()
	return load(own if ResourceLoader.exists(own) else "res://assets/craben/%s.res" % model)


## Something he can use, with a box for his hand. title: of its own, for the save. on_wall: the box is before it, not on top.
func thing(body: StaticBody3D, model: String, at: Vector3, turn: float, reach: Vector3, title: String, on_wall := false) -> StaticBody3D:
	body.name = title
	body.collision_layer = LooseThings.REACH_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = reach
	shape.shape = box
	shape.position = Vector3(0, 0, reach.z / 2.0) if on_wall else Vector3(0, reach.y / 2.0, 0)
	body.add_child(shape)
	body.add_child(_look(model))
	body.position = at
	body.rotation.y = deg_to_rad(turn)
	add_child(body)
	if body is CaseNote:
		# One reads, and all know it.
		body.read.connect(func() -> void: SharedWorld.tell(self, "was_read", [str(get_path_to(body))]))
	if SharedWorld.it:
		SharedWorld.it.add(body)
	return body


func _look(model: String) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	mesh.mesh = _mesh_of(model)
	mesh.material_override = preload("res://assets/craben/loose.tres")
	mesh.layers = LooseThings.LAYER
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.visibility_range_end = 30.0
	return mesh


## Only to look at.
func show_thing(model: String, at: Vector3, turn := 0.0) -> MeshInstance3D:
	var one := _look(model)
	one.position = at
	one.rotation.y = deg_to_rad(turn)
	add_child(one, true)
	return one


## An open book. The right page is written.
func paper(text: String) -> CaseNote:
	var book := CaseNote.new()
	var page := Label3D.new()
	page.font = preload("res://assets/menu/fonts/barlow_condensed_600.woff2")
	page.font_size = 40
	page.outline_size = 0
	page.pixel_size = 0.00036
	page.modulate = Color("23180f")
	page.shaded = true
	page.layers = 4
	page.visibility_range_end = 5.0
	page.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.142, 0.034, 0.0))
	book.add_child(page)
	page.name = "Text"
	book.text = text
	return book


func give(item: String, says := "") -> void:
	_player.items.append(item)
	Sounds.on(_player, "take_key" if item.begins_with("key_") else "take")
	if says:
		_player.hud.show_message(says)


func bandage(at: Vector3, turn: float, title: String) -> void:
	var roll := thing(Pickup.new(), "bandage", at, turn, Vector3(0.5, 0.3, 0.5), title) as Pickup
	roll.item = Wounds.BANDAGE
	roll.prompt = "Take the bandage"
	roll.taken_message = "A bandage. It heals one wound."


## Shots without the gun wait in his pocket.
var _in_pocket := 0


func cell(at: Vector3, turn: float, count: int, title: String) -> void:
	var box := thing(Pickup.new(), "stormglass_cell", at + Vector3.UP * 0.017, turn, Vector3(0.5, 0.3, 0.5), title) as Pickup
	var lies: MeshInstance3D = box.get_node("Mesh")
	lies.rotation.z = PI / 2.0
	lies.scale = Vector3.ONE * 1.25
	lies.material_override = Stormglass.paint()
	box.prompt = "Take the cell"
	box.taken_message = "%d shots for the Stormglass." % count
	box.taken.connect(func() -> void:
		_player.items.erase("")
		if gun:
			gun.add(count)
		else:
			_in_pocket += count)


func give_gun(loaded: int, spare: int) -> void:
	if gun:
		gun.queue_free()
	gun = Stormglass.new()
	gun.loaded = loaded
	gun.spare = spare
	_player.add_child(gun)


## Out of its case. What he found before goes into it.
func take_gun() -> void:
	give_gun(Stormglass.CELL, _in_pocket)
	_in_pocket = 0
