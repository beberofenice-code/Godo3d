class_name CrabenFilms
extends Node3D
## Mission 3 of Craben, "Three X-rays": find the films, hang them in the order of their times, and take the key from the coat
## of the doctor in plaster. Then the sink gives back what was poured into it.

const ORDERS := ["hang", "take_key", "calm_down"]

const FILM := "film_craben"
const PLASTER_KEY := "key_plaster"
const KEY := "key_craben_pharmacy"
const PLASTER_DOORS: Array[String] = ["x 27_5 -34", "z 20 -37"]
const PLACES := [
	["film_1", Vector3(25.45, 0.857, -29.78), 24.0, Vector3(0.55, 0.3, 0.8)],
	["film_2", Vector3(28.6, 0.005, -27.7), 140.0, Vector3(0.6, 0.3, 0.6)],
	["film_3", Vector3(23.5, 0.005, -30.2), -35.0, Vector3(0.6, 0.3, 0.6)],
]
const BOX := Vector3(20.1, 1.5, -32.3)
const DOCTOR := Vector3(28.35, 0, -36.1)
const SINK := Vector3(28.0, 0.9, -39.5)
const BANDAGE := Vector3(21.3, 0.0, -38.6)
const SPILLS := 4
const FIRST_AFTER := 1.6
const NEXT_AFTER := 1.1

const FOUND: Array[String] = ["An X-ray of a man. 08:10 stands in the corner. Something glows in him.", "13:40. The same man. It has moved.", "19:05. The same man again."]
const TOO_FEW := "A light box for three films. %s"
const HARRY_SAYS := "Harry: \"Stomach. Chest. Head. It climbs. So that is where I have to hit them.\""
const KEY_SAYS := "A key was taped behind the last film: PLASTER ROOM."
const DOCTOR_SAYS := "PHARMACY stands on the key. Something gurgles in the sink."
const DONE_SAYS := "Four puddles. It smells of coffee."

enum Stage { SEARCH, HUNG, SPILLS, DONE }

@export var player: Player

var stage := Stage.SEARCH
var spills: Array[Spill] = []

var _hung: Array[MeshInstance3D] = []
var _glass := MeshInstance3D.new()
var _light := OmniLight3D.new()
var _heart := OmniLight3D.new()
var _key: MeshInstance3D

@onready var _level: Craben = get_parent()
@onready var _screen: LightBoxScreen = $"../LightBoxScreen"


## The light box: he uses it once he has all three.
class Box extends StaticBody3D:
	var films: CrabenFilms

	func get_prompt(_player: Player) -> String:
		return "Look at the light box" if films.stage == Stage.SEARCH else ""

	func interact(_player: Player) -> void:
		films.use_box()


class PlasterDoctor extends StaticBody3D:
	var films: CrabenFilms

	func get_prompt(_player: Player) -> String:
		return "Take the key from his coat" if films.stage == Stage.HUNG else ""

	func interact(_player: Player) -> void:
		if films.stage == Stage.HUNG:
			SharedWorld.order(films, "take_key", [Craben.id_of(_player)])


func lay_out() -> void:
	for i in PLACES.size():
		var place: Array = PLACES[i]
		var film := _level.thing(Pickup.new(), place[0], place[1], place[2], place[3]) as Pickup
		film.item = FILM
		film.prompt = "Take the X-ray"
		film.taken_message = FOUND[i]
	var roll := _level.thing(Pickup.new(), "bandage", BANDAGE, 40.0, Vector3(0.4, 0.25, 0.4), "PlasterBandage") as Pickup
	roll.item = Wounds.BANDAGE
	roll.prompt = "Take the bandage"
	roll.taken_message = "A bandage."
	var box := Box.new()
	box.films = self
	_level.thing(box, "light_box", BOX, 90.0, Vector3(1.6, 0.9, 0.3), "LightBox", true)
	_dress_box(box)
	for title in PLASTER_DOORS:
		_level.lock(_level.door(title), PLASTER_KEY, "Unlock the Plaster room", "Locked. PLASTER ROOM. Somebody must have the key.")
	_stand_doctor()
	_screen.solved.connect(func() -> void: SharedWorld.order(self, "hang"))


## What shines in it, and the films, once they hang there.
func _dress_box(box: Node3D) -> void:
	var pane := QuadMesh.new()
	pane.size = Vector2(1.46, 0.60)
	_glass.mesh = pane
	_glass.position.z = 0.0715
	var glows := StandardMaterial3D.new()
	glows.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glows.albedo_color = Color("20282e")
	_glass.material_override = glows
	_glass.layers = LooseThings.LAYER
	box.add_child(_glass)
	for i in 3:
		var film := MeshInstance3D.new()
		film.mesh = load("res://assets/craben/film_%d.res" % (i + 1))
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.vertex_color_use_as_albedo = true
		film.material_override = paint
		film.layers = LooseThings.LAYER
		film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		film.rotation.x = PI / 2.0
		film.position = Vector3(-0.5 + 0.5 * i, -0.01, 0.074)
		film.scale = Vector3.ONE * 1.35
		film.visible = false
		box.add_child(film)
		_hung.append(film)
	_light.light_color = Color("cfe4f2")
	_light.light_energy = 0.45
	_light.omni_range = 4.2
	_light.position.z = 0.5
	_light.visible = false
	box.add_child(_light)


## He has put himself in plaster, up to the neck, and stands there.
func _stand_doctor() -> void:
	var body := PlasterDoctor.new()
	body.name = "PlasterDoctor"
	body.films = self
	body.collision_layer = 1 | LooseThings.REACH_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.78
	shape.shape = capsule
	shape.position.y = 0.89
	body.add_child(shape)
	var model: Node3D = preload("res://assets/characters/sleepless/sleepless.glb").instantiate()
	body.add_child(model)
	var skin: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	skin.layers = LooseThings.LAYER
	var plaster := StandardMaterial3D.new()
	plaster.albedo_color = Color("6f6b60")
	plaster.roughness = 1.0
	for i in skin.mesh.get_surface_count():
		skin.set_surface_override_material(i, plaster)
	var moves: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	moves.play("Idle")
	moves.seek(0.0, true)
	moves.pause()
	_key = MeshInstance3D.new()
	_key.mesh = preload("res://assets/craben/key.res")
	_key.material_override = preload("res://assets/craben/loose.tres")
	_key.layers = LooseThings.LAYER
	_key.position = Vector3(-0.12, 0.98, 0.17)
	_key.rotation = Vector3(PI / 2.0, 0, 0.3)
	_key.scale = Vector3.ONE * 0.6
	body.add_child(_key)
	_heart.light_color = Color(1.0, 0.56, 0.16)
	_heart.light_energy = 0.0
	_heart.omni_range = 3.0
	_heart.position = Vector3(0, 1.22, 0.3)
	_heart.visible = false
	body.add_child(_heart)
	body.position = DOCTOR
	body.rotation.y = -0.25
	add_child(body)


func use_box() -> void:
	if stage != Stage.SEARCH:
		return
	var have := player.items.count(FILM)
	if have < 3:
		player.hud.show_message(TOO_FEW % ("You have none yet. They must lie next door." if have == 0 else "One is missing." if have == 2 else "Two are missing."))
		return
	_screen.open(player, BOX)


func hang() -> void:
	if stage != Stage.SEARCH:
		return
	# Somebody else was at it, too.
	_screen.step_back()
	_screen.put_right()
	while player.items.has(FILM):
		player.items.erase(FILM)
	player.items.append(PLASTER_KEY)
	stage = Stage.HUNG
	_show_hung()
	Sounds.on(player, "take_key")
	player.hud.show_message(KEY_SAYS)
	_level.checkpoint("the X-ray booth")
	await get_tree().create_timer(4.5, false).timeout
	player.hud.show_subtitle(HARRY_SAYS)


func _show_hung() -> void:
	Sleepless.is_known = true
	(_glass.material_override as StandardMaterial3D).albedo_color = Color("dbe9f2")
	_light.visible = true
	for film in _hung:
		film.visible = true


## who: whose hand was in his coat. They go for him.
func take_key(who := 1) -> void:
	if stage != Stage.HUNG:
		return
	player.items.append(KEY)
	player.items.erase(PLASTER_KEY)
	stage = Stage.SPILLS
	_show_taken()
	_heart.visible = true
	create_tween().tween_property(_heart, "light_energy", 0.8, 2.5)
	Sounds.on(player, "take_key")
	player.hud.show_message(DOCTOR_SAYS)
	for i in SPILLS:
		_climb(i, who)


## Without power the box is only glass.
func go_dark() -> void:
	_light.visible = false
	(_glass.material_override as StandardMaterial3D).albedo_color = Color("20282e")


func light_again() -> void:
	if stage != Stage.SEARCH:
		_show_hung()


## Both doors stay unlocked from now on.
func _show_taken() -> void:
	_key.visible = false
	for title in PLASTER_DOORS:
		_level.door(title).required_item = ""


func _climb(i: int, who: int) -> void:
	var spill: Spill = preload("res://scenes/characters/spill.tscn").instantiate()
	spill.name = "Spill%d" % (i + 1)
	spill.player = player
	spill.position = SINK + Vector3.DOWN
	add_child(spill)
	spill.go_away()
	spill.died.connect(_on_spill_died)
	spills.append(spill)
	if SharedHunters.it:
		SharedHunters.it.enroll(spill)
		SharedHunters.hand(spill, who)
	await get_tree().create_timer(FIRST_AFTER + NEXT_AFTER * i, false).timeout
	var x := SINK.x + (i - 1.5) * 0.6
	spill.climb_out(Vector3(x, SINK.y, SINK.z), Vector3(x + (i - 1.5) * 0.25, 0.0, -38.55))


func _on_spill_died() -> void:
	if stage == Stage.SPILLS and spills.all(func(one: Spill) -> bool: return one.dead):
		SharedWorld.agree(self, "calm_down")


func calm_down() -> void:
	stage = Stage.DONE
	player.hud.show_message(DONE_SAYS)
	_level.checkpoint("the Plaster room")


# ---------------------------------------------------------------- kept with the level

## In the middle of the fight nothing is saved.
func save_state() -> Dictionary:
	return {"stage": stage}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	if stage == Stage.SEARCH:
		return
	_screen.put_right()
	_show_hung()
	if stage == Stage.DONE:
		_show_taken()
