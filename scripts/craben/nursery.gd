class_name Nursery
extends CrabenPart
## Mission 12 of Craben, "Twelve cots": nobody hurts anybody in here. One cot has no card any more. The music box plays when
## its keys are pressed in the order of the pictures above the cots, and the nurse next door opens. She got the babies out.

const ORDERS := ["talk"]
const COTS_X: Array[float] = [0.0, 1.5, 3.0, 4.5]
const COTS_Z: Array[float] = [-1.6, -3.7, -5.8]
const NO_CARD := Vector2(0.0, -5.8)
const MOBILE := Vector3(2.25, UP + 3.2, -0.75)
const BOX := Vector3(6.88, UP + 0.785, -5.0)
const ORDER: Array[String] = ["moon", "star", "star", "bird"]
const DOOR := "z 8 -2_5"
const KEY := "key_icu"
const NURSE := Vector3(11.4, UP, -2.2)
const LOCKED := "NEWBORN NURSERY. Locked. Something in there ticks like a music box."
const NURSE_SHUT := "Somebody is in there, and holds their breath."
const COT_SAYS := "The card is gone. Eleven cots have a name. This one has none."
const HARRY_SAYS := "Harry: \"They are empty. All of them. The beds are made.\""
const WRONG := "The box winds back. It wants another tune."
const PLAYS := "The lullaby plays. Next door somebody turns a key."
const TALK: Array[String] = [
	"A nurse: \"That song. Only we know it. Who are you?\"",
	"Harry: \"I look for a boy. Aliebel. Where are the children?\"",
	"The nurse: \"Safe. Eleven of them. They left with their mothers, down the fire stairs, the first night.\"",
	"Harry: \"There are twelve cots.\"",
	"The nurse: \"The twelfth was gone before that. Somebody in a white coat took him out. She sang to him.\"",
	"The nurse: \"I stay until the last mother calls. Take the key of Intensive care. But do not go near the two at the beds.\"",
]
const GIVEN := "The key of Intensive care. \"They are strong. But their backs are soft.\""
const AGAIN := "The nurse: \"Go. I lock behind you.\""
## Under the beds of the ward, and which way they lie.
const UNDER := [[Vector3(-11.8, UP, -2.0), 0.0], [Vector3(-5.0, UP, -8.1), PI]]
const WAKES_WITHIN := 2.3
const WAKES_CROUCHED := 1.1

enum Stage { SEARCH, PLAYED, DONE }

var stage := Stage.SEARCH
var seen_cot := false

var _pressed: Array[String] = []
var _line := 0
var _nurse: Nurse
var _song := AudioStreamPlayer3D.new()


class Nurse extends StaticBody3D:
	var room: Nursery

	func get_prompt(_who: Player) -> String:
		return "Talk to the nurse"

	func interact(who: Player) -> void:
		if room.stage == Stage.DONE:
			who.hud.show_message(AGAIN)
		else:
			SharedWorld.order(room, "talk", [room._line])


func lay_out() -> void:
	for title: String in ["x 6_5 -10", "z -2 -8"]:
		_level.lock(_level.door_up(title), Lounge.KEY, "Unlock the nursery", LOCKED)
	for title: String in [DOOR, "x 14_5 -5"]:
		_level.door_up(title).opens_by_hand = false
		_level.door_up(title).locked_message = NURSE_SHUT
	_level.door_up("z 8 -7_5").opens_by_hand = true
	for x in COTS_X:
		for z in COTS_Z:
			if Vector2(x, z) != NO_CARD:
				var card := show_thing("notice", Vector3(x, UP + 0.72, z - 0.475), 180.0)
				card.scale = Vector3.ONE * 0.30
	var cot := use("notice", Vector3(NO_CARD.x, UP + 0.1, NO_CARD.y), 180.0, Vector3(0.7, 1.0, 1.1), "EmptyCot", func() -> String: return "Look at the cot", _on_cot)
	(cot.get_node("Mesh") as MeshInstance3D).visible = false
	show_thing("mobile", MOBILE, 180.0).scale = Vector3(1.5, 1.35, 1.5)
	show_thing("music_box", BOX, -90.0)
	for i in 3:
		var title: String = ["moon", "star", "bird"][i]
		var at := BOX + Vector3(-0.20, 0, -0.21 + 0.21 * i)
		use("key_" + title, at, -90.0, Vector3(0.20, 0.10, 0.17), "Key" + title.capitalize(), _ask_key.bind(title), _press.bind(title))
	_song.stream = Sounds.ALL.craben_lullaby
	_song.bus = &"SFX"
	_song.unit_size = 7.0
	_song.max_distance = 35.0
	_song.position = BOX
	add_child(_song)
	_level.bullets(Vector3(12.6, UP + 0.94, -0.6), 10.0, 6, "MilkBullets")
	_level.bandage(Vector3(13.3, UP + 0.94, -0.55), 60.0, "MilkBandage1")
	_level.bandage(Vector3(13.7, UP + 0.94, -0.65), 0.0, "MilkBandage2")
	_make_nurse()
	for i in UNDER.size():
		var one: Dragger = guest(DRAGGER, "UnderBed%d" % (i + 1))
		one.lurk(UNDER[i][0], UNDER[i][1])


func _make_nurse() -> void:
	_nurse = Nurse.new()
	_nurse.room = self
	_nurse.name = "Nurse"
	_nurse.collision_layer = 1 | LooseThings.REACH_LAYER
	_nurse.collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	_nurse.add_child(shape)
	var model: Node3D = preload("res://assets/characters/october/nurse.glb").instantiate()
	model.rotation.y = PI
	_nurse.add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 4
		mesh.set_surface_override_material(0, DrClara.SKIN)
	var moves: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	moves.get_animation("Alone").loop_mode = Animation.LOOP_LINEAR
	moves.play("Alone")
	_nurse.position = NURSE
	add_child(_nurse)


func _on_cot() -> void:
	player.hud.show_message(COT_SAYS)
	if not seen_cot:
		seen_cot = true
		await pause(4.5)
		player.hud.show_subtitle(HARRY_SAYS)


func _ask_key(title: String) -> String:
	return "Press the key with the %s" % title if stage == Stage.SEARCH else ""


func _press(title: String) -> void:
	Sounds.at(self, "box_" + title, BOX, 2.0)
	_pressed.append(title)
	if _pressed[-1] != ORDER[_pressed.size() - 1]:
		_pressed.clear()
		if title == ORDER[0]:
			_pressed.append(title)
		player.hud.show_message(WRONG)
		return
	if _pressed.size() == ORDER.size():
		stage = Stage.PLAYED
		_open(false)
		_level.checkpoint("the nursery")
		await pause(0.9)
		_song.play()
		player.hud.show_message(PLAYS)


func _open(at_once: bool) -> void:
	for title: String in [DOOR, "x 14_5 -5"]:
		_level.door_up(title).opens_by_hand = true
		_level.door_up(title).unlock()
	if not at_once:
		await pause(2.2)
		_level.door_up(DOOR).open()


func talk(next: int) -> void:
	if stage != Stage.PLAYED or next != _line:
		return
	if _line < TALK.size():
		player.hud.show_message(TALK[_line])
		_line += 1
		return
	stage = Stage.DONE
	player.items.append(KEY)
	Sounds.on(player, "take_key")
	player.hud.show_message(GIVEN)
	_level.checkpoint("the nurse's room")


## Those under the beds of the ward wake up only when somebody comes near.
func _physics_process(delta: float) -> void:
	for i in guests.size():
		var one: Dragger = guests[i]
		if not one.is_lurking():
			continue
		var him := _level.nearest(one.global_position)
		if absf(him.global_position.y - UP) < 1.0 and not (him is Player and player.is_away()) \
				and one.global_position.distance_to(him.global_position) < (WAKES_CROUCHED if Craben.is_low(him) else WAKES_WITHIN):
			call_out(i)
	if player.global_position.distance_to(NURSE) < 6.0:
		var to := player.global_position - _nurse.global_position
		_nurse.rotation.y = lerp_angle(_nurse.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-2.4 * delta))


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"stage": stage, "cot": seen_cot}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	seen_cot = state.cot
	if stage >= Stage.PLAYED:
		_open(true)
