class_name SevenNames
extends CrabenPart
## Mission 18 of Craben, "Seven names": the newspaper in the playroom names the seven children from Luneta Park, one for each
## day of a week. Seven candles stand on the altar of the chapel, each with a name. In the right order they stay lit, and Dr.
## Clara stands at the door. In the mirror beside her is Fiona. By the altar sleeps the twelfth baby.

const ORDERS := ["blow_out", "talk", "she_goes"]
const NAMES := {"Rosa": "Monday", "Ben": "Tuesday", "Ines": "Wednesday", "Toto": "Thursday", "Mina": "Friday", "Carlo": "Saturday", "Lea": "Sunday"}
## As they stand on the altar, from the left.
const STAND: Array[String] = ["Toto", "Lea", "Ben", "Carlo", "Rosa", "Mina", "Ines"]
const PAPER := Vector3(24.35, TOP + 0.762, -16.35)
const PAPER_SAYS := "THE SEVEN CHILDREN OF LUNETA PARK. Taken: Monday Rosa, Tuesday Ben, Wednesday Ines, Thursday Toto, Friday Mina, Saturday Carlo, Sunday Lea."
const FIONA_SAYS := "A photo of the police at the pond. Under it, by hand: \"She was the eighth who went into the water. We pulled her out.\""
const ALTAR := Vector3(-25.0, TOP + 0.97, -39.02)
const APART := 0.31
const DOOR := "z -20 -32"
const CLARA := Vector3(-21.9, TOP, -33.4)
const MIRROR := Vector3(-20.12, TOP + 1.45, -34.6)
const CRIB := Vector3(-28.4, TOP, -38.7)
const NURSE := Vector3(-27.5, TOP, -37.9)
const NURSE_FROM := Vector3(-22.4, TOP, -32.6)
const LOCKER_KEY := "key_lockers"

const LOCKED := "CHAPEL. Locked. It smells of candles."
const IN_SAYS := "Seven candles stand on the altar. A small card lies before each of them."
const WRONG := "A cold breath. All of them go out."
const LIT_SAYS := "All seven burn. Behind you, somebody shuts the door."
const SHE_SAYS: Array[String] = ["Dr. Clara: \"You know their names. Nobody else ever asked.\"", "Dr. Clara: \"They let him go, Harry. In the waiting room, on a chair.\"",
		"Dr. Clara: \"You pulled him out. They let him go. Bring him to me, and I let you go.\""]
const GONE_SAYS := "The candles bend, all at once. She is gone. A key lies where she stood."
const KEY_SAYS := "A small key. STAFF LOCKERS, BASEMENT. An old name is scratched out: Fiona."
const BABY_SAYS := "A baby in a blue blanket. He is warm, he breathes, and he sleeps."
const NURSE_SAYS: Array[String] = ["The nurse: \"There he is. Our twelfth. Oh, thank God.\"", "The nurse: \"She did not touch him. She only wanted to hold him.\"", "The nurse: \"I take him down the fire stairs, to his mother. Go. End this, please.\""]

enum Stage { DARK, CLARA, KEY, DONE }

var stage := Stage.DARK
var has_read := false
var lit: Array[String] = []
var baby_safe := false
var clara: DrClara
var mirror: CrabenMirror

var _flames := {}
var _candles: Node3D
var _glow := OmniLight3D.new()
var _key: Pickup
var _baby: Use
var _nurse: Node3D
var _was_in := false
var _talks := false
var _goes := false
## The last one was the wrong one: they go out in a moment.
var _wrong := false


func lay_out() -> void:
	_level.lock(_level.door_top(DOOR), Director.CHAPEL_KEY, "Unlock the chapel", LOCKED)
	var news := use("newspaper", PAPER, 15.0, Vector3(0.8, 0.3, 0.7), "Newspaper", func() -> String: return "Read the newspaper", _on_paper)
	shine(news, 0.45)
	_candles = Node3D.new()
	add_child(_candles)
	for i in STAND.size():
		var who := STAND[i]
		var at := ALTAR + Vector3(APART * (i - 3), 0, 0.02)
		var one := use("candle", at, 0.0, Vector3(APART - 0.01, 0.5, 0.5), "Candle" + who, func() -> String: return "" if stage != Stage.DARK or _wrong or lit.has(who) else "Light the candle of %s" % who, _light.bind(who))
		shine(one, 0.4)
		var card := Label3D.new()
		card.text = who
		card.font = preload("res://assets/menu/fonts/barlow_condensed_600.woff2")
		card.font_size = 48
		card.pixel_size = 0.0011
		card.modulate = Color("f0e6cf")
		card.outline_modulate = Color("241a10")
		card.outline_size = 14
		card.layers = 4
		card.visibility_range_end = 6.0
		card.position = Vector3(0, 0.03, 0.17)
		card.rotation.x = -0.5
		one.add_child(card)
		var flame := Flame.new()
		flame.position = Vector3(0, 0.215, 0)
		one.add_child(flame)
		_flames[who] = flame
	_glow.light_color = Color(1.0, 0.68, 0.32)
	_glow.omni_range = 6.5
	_glow.position = ALTAR + Vector3(0, 0.75, 0.45)
	add_child(_glow)
	show_thing("crib", CRIB, 90.0)
	_baby = use("baby", CRIB + Vector3(0, 0.62, 0), 90.0, Vector3(0.9, 0.5, 0.9), "Baby", func() -> String: return "" if baby_safe else "Look into the crib", func() -> void: say_to_him(BABY_SAYS))
	for one: Node in [get_child(-1), get_child(-2)]:
		shine(one, 0.45)
	mirror = CrabenMirror.new()
	mirror.name = "ChapelMirror"
	mirror.player = player
	mirror.position = MIRROR
	mirror.rotation.y = -PI / 2.0
	add_child(mirror)
	_key = _level.thing(Pickup.new(), "key", CLARA + Vector3(0, 0.03, 0), 30.0, Vector3(0.8, 0.5, 0.8), "LockerKey") as Pickup
	_key.item = LOCKER_KEY
	_key.prompt = "Take the key"
	_key.taken_message = KEY_SAYS
	_key.taken.connect(_on_key)
	_show_key(false)
	_level.bandage(Vector3(-29.0, TOP + 0.02, -31.2), 20.0, "ChapelBandage1")
	_level.bandage(Vector3(-22.9, TOP + 0.52, -36.2), 60.0, "ChapelBandage2")
	_show_flames()


## A small flame that leans and trembles.
class Flame extends MeshInstance3D:
	func _init() -> void:
		var drop := SphereMesh.new()
		drop.radius = 0.016
		drop.height = 0.075
		drop.radial_segments = 6
		drop.rings = 4
		mesh = drop
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color(1.0, 0.80, 0.36)
		material_override = paint
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visibility_range_end = 26.0

	func _process(_delta: float) -> void:
		var now := Time.get_ticks_msec() / 1000.0 + global_position.x * 7.0
		scale.y = 1.0 + 0.14 * sin(now * 9.0) + 0.08 * sin(now * 23.0)
		rotation.z = 0.10 * sin(now * 4.0)


func is_fighting() -> bool:
	return stage == Stage.CLARA


func in_chapel(at: Vector3) -> bool:
	return at.y > 7.0 and at.x > -30.0 and at.x < -20.2 and at.z < -30.2


func _on_paper() -> void:
	Sounds.on(player, "paper")
	player.hud.show_message(PAPER_SAYS)
	if has_read:
		return
	has_read = true
	_level.checkpoint("the playroom")
	await pause(9.0)
	player.hud.show_message(FIONA_SAYS)


func _show_flames() -> void:
	for who: String in _flames:
		(_flames[who] as Node3D).visible = lit.has(who)
	_glow.visible = not lit.is_empty()
	_glow.light_energy = 0.35 + 0.16 * lit.size()


func _light(who: String) -> void:
	Sounds.at(self, "match", ALTAR, -4.0)
	lit.append(who)
	_show_flames()
	if who != NAMES.keys()[lit.size() - 1]:
		_wrong = true
		await pause(0.9)
		SharedWorld.agree(self, "blow_out")
		return
	if lit.size() == NAMES.size():
		_all_lit()


func blow_out() -> void:
	if not _wrong:
		return
	_wrong = false
	lit.clear()
	_show_flames()
	Sounds.at(self, "swish", ALTAR, -4.0)
	player.hud.show_message(WRONG)


func _all_lit() -> void:
	stage = Stage.CLARA
	Sounds.at(self, "chapel_chord", ALTAR + Vector3.UP, 0.0, 40.0)
	await pause(1.6)
	clara = DrClara.new()
	clara.player = player
	clara.position = CLARA
	add_child(clara)
	clara.play("Idle")
	clara.prompt = "Talk to Dr. Clara"
	clara.used.connect(func() -> void: SharedWorld.order(self, "talk"))
	player.see_layers(0xFFFFF & ~CrabenMirror.LAYER)
	mirror.is_on = true
	Sounds.at(_level.door_top(DOOR), "door_shut", DoubleDoor.MIDDLE)
	player.hud.show_message(LIT_SAYS)


func talk() -> void:
	if _talks or clara == null:
		return
	_talks = true
	clara.prompt = ""
	clara.play("Talk")
	for line in SHE_SAYS:
		player.hud.show_subtitle(line)
		await pause(4.6)
		if _goes or stage != Stage.CLARA:
			return
	SharedWorld.agree(self, "she_goes")


## A phone that is behind with her words does not wait for the last ones.
func she_goes() -> void:
	if _goes or stage != Stage.CLARA or clara == null:
		return
	_goes = true
	clara.play("Idle")
	Sounds.at(self, "swish", CLARA + Vector3.UP, 0.0)
	var there := in_chapel(player.global_position)
	if there:
		player.hud.show_black(true)
	await pause(0.45)
	mirror.is_on = false
	clara.queue_free()
	clara = null
	stage = Stage.KEY
	_show_key(true)
	if there:
		player.hud.show_black(false)
	player.hud.show_message(GONE_SAYS)
	_talks = false


func _show_key(on: bool) -> void:
	if not is_instance_valid(_key):
		return
	_key.visible = on
	_key.collision_layer = LooseThings.REACH_LAYER if on else 0


func _on_key() -> void:
	stage = Stage.DONE
	_level.checkpoint("the chapel")
	await pause(3.0)
	if baby_safe:
		return
	_nurse = _stand_nurse(NURSE_FROM)
	Sounds.at(_level.door_top(DOOR), "door_open", DoubleDoor.MIDDLE)
	var way := _nurse.create_tween()
	var to := NURSE - NURSE_FROM
	_nurse.rotation.y = atan2(-to.x, -to.z)
	way.tween_property(_nurse, "position", NURSE, 4.4)
	for line in NURSE_SAYS:
		player.hud.show_subtitle(line)
		await pause(4.4)
	_go_with_baby()


func _stand_nurse(at: Vector3) -> Node3D:
	var one: Node3D = Node3D.new()
	one.name = "ChapelNurse"
	var model: Node3D = preload("res://assets/characters/october/nurse.glb").instantiate()
	model.rotation.y = PI
	one.add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 4
		mesh.set_surface_override_material(0, DrClara.SKIN)
	var moves: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	moves.get_animation("Alone").loop_mode = Animation.LOOP_LINEAR
	moves.play("Alone")
	one.position = at
	add_child(one)
	return one


## She takes him up, and out they go.
func _go_with_baby() -> void:
	baby_safe = true
	Sounds.on(player, "cloth")
	var bundle: Node3D = _baby.get_node("Mesh")
	bundle.reparent(_nurse, false)
	bundle.position = Vector3(0, 1.16, -0.27)
	bundle.rotation = Vector3(-0.5, 0, 0)
	_baby.collision_layer = 0
	var back := NURSE_FROM - NURSE
	_nurse.rotation.y = atan2(-back.x, -back.z)
	var way := _nurse.create_tween()
	way.tween_property(_nurse, "position", NURSE_FROM, 4.0)
	way.tween_property(_nurse, "position", Vector3(-18.0, TOP, -32.0), 3.0)
	way.tween_callback(_nurse.queue_free)
	_level.checkpoint("the chapel")


func _physics_process(_delta: float) -> void:
	if not _was_in and stage == Stage.DARK and in_chapel(player.global_position):
		_was_in = true
		player.hud.show_message(IN_SAYS)


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"stage": stage, "read": has_read, "lit": lit, "baby": baby_safe}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	has_read = state.read
	if stage == Stage.CLARA:
		stage = Stage.KEY
	if stage > Stage.DARK:
		lit.assign(NAMES.keys())
		_was_in = true
	_show_flames()
	_show_key(stage == Stage.KEY)
	# Whoever left early: she has come for him meanwhile.
	baby_safe = state.baby or stage == Stage.DONE
	if baby_safe:
		_baby.queue_free()
