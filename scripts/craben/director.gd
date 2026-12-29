class_name Director
extends CrabenPart
## Mission 17 of Craben, "The director's safe": four portraits hang in the board room, in the wrong order. The safe next door
## wants the last number of each year, the oldest first. In it lies the shotgun, and a letter that nobody answered. Fiona wrote
## it, with the hand of Dr. Clara.

const ORDERS := ["open_safe", "comes_in", "be_done"]
const CODE := "1864"
const NOTE := "SAFE\n\nFour of us.\nOldest first.\nThe last number\nof each year."
const GOAL := "Open the director's safe"
const PORTRAITS := [["1956", Vector3(-26.35, TOP + 1.72, -20.13), "Dr. E. Harlow, director since 1956."], ["1921", Vector3(-24.75, TOP + 1.72, -20.13), "Dr. A. Craben, founder, 1921. His beard is painted very carefully."],
		["1974", Vector3(-23.15, TOP + 1.72, -20.13), "Dr. V. Stroud, director since 1974. The new rule about money was his."], ["1938", Vector3(-21.55, TOP + 1.72, -20.13), "Dr. J. Craben, his son, director since 1938."]]
## The safe, from tools/craben/plan.py, and its front.
const SAFE := Vector3(-29.3, TOP, -10.8)
const FRONT := Vector3(-28.84, TOP, -10.8)
const TURN := 90.0
const CHAPEL_KEY := "key_chapel"
const COLD_KEY := "key_cold"
const DOOR := "z -20 -15"
const COMES_FROM := Vector3(-17.6, TOP, -15.0)

const OPEN_SAYS := "It swings open. Two keys, a letter, and a gun with two barrels."
const GUN_SAYS := "The director's shotgun. Two shells at once, but only near: it comes into your hands by itself when one of them is close."
const LETTER := "\"You let my son die because I had no money.\""
const BACK := "On the back, in another hand: NO ANSWER NEEDED."
const HARRY_SAYS := "Harry: \"I know this writing. The coffee list. Dr. Clara wrote this.\""
const ORDERLY_SAYS := "Somebody stands in the door. The bed on his front fills it."
const LETTER_AGAIN := "\"You let my son die because I had no money. Fiona, mother of Aliebel.\""

enum Stage { SHUT, OPEN, FIGHT, DONE }

var stage := Stage.SHUT
var has_read := false
var seen: Array[bool] = [false, false, false, false]

var _loot: Use
var _open: MeshInstance3D
var _gun: MeshInstance3D
var _strong: Orderly

@onready var _screen: KeypadScreen = $"../KeypadScreen"


func lay_out() -> void:
	for i in PORTRAITS.size():
		var one := use("portrait_" + PORTRAITS[i][0], PORTRAITS[i][1], 180.0, Vector3(0.9, 1.3, 0.35), "Portrait" + PORTRAITS[i][0], func() -> String: return "Look at the portrait", _look.bind(i), true)
		shine(one, 0.5)
		words(one, PORTRAITS[i][0], Vector3(0, -0.512, 0.034), Basis.IDENTITY, 0.055, Color("1c1208"))
	spot(FRONT + Vector3(0.10, 0.6, 0), Vector3(0.42, 1.1, 0.95), "Safe", _ask_safe, _on_safe).alone = true
	var pad := show_thing("keypad", FRONT + Vector3(0.035, 0.86, 0.26), TURN)
	pad.scale = Vector3.ONE * 0.7
	pad.name = "SafePad"
	_open = show_thing("safe_open", FRONT, TURN)
	_gun = show_thing("shotgun", FRONT + Vector3(0.11, 0.62, 0.16), 0.0)
	_gun.rotation = Vector3(deg_to_rad(82), deg_to_rad(90), 0)
	_loot = use("letter", FRONT + Vector3(0.19, 0.635, -0.12), 100.0, Vector3(0.75, 0.6, 0.8), "Loot", func() -> String: return "Take what is in it" if stage == Stage.OPEN else "", _take)
	_loot.get_node("Mesh").scale = Vector3.ONE * 0.8
	_show_open(false)
	_screen.solved.connect(_on_code)
	_strong = guest(preload("res://scenes/characters/orderly.tscn"), "DirectorsStrong")
	_level.bandage(Vector3(-26.5, TOP + 0.79, -14.2), 20.0, "DirectorsBandage")


func is_fighting() -> bool:
	return stage == Stage.FIGHT


func _show_open(on: bool) -> void:
	_open.visible = on
	_gun.visible = on and stage == Stage.OPEN
	_loot.visible = on and stage == Stage.OPEN
	_loot.collision_layer = LooseThings.REACH_LAYER if _loot.visible else 0
	(get_node("SafePad") as Node3D).visible = not on


func _look(which: int) -> void:
	seen[which] = true
	say_to_him(PORTRAITS[which][2])


func _ask_safe() -> String:
	return "Open the safe" if stage == Stage.SHUT else ""


func _on_safe() -> void:
	_screen.open(player, FRONT + Vector3(0.95, 0, 0), CODE, NOTE, GOAL)


func _on_code(with: String) -> void:
	if with == CODE:
		SharedWorld.order(self, "open_safe")


func open_safe() -> void:
	if stage != Stage.SHUT:
		return
	if _screen.code == CODE:
		_screen.step_back()
	stage = Stage.OPEN
	_show_open(true)
	Sounds.at(self, "freezer_shut", FRONT + Vector3.UP * 0.6)
	player.hud.show_message(OPEN_SAYS)
	_level.checkpoint("the director's room")


func _take() -> void:
	stage = Stage.FIGHT
	player.items.append_array([CHAPEL_KEY, COLD_KEY])
	var gun: Revolver = (_level.get_node("GuardRoom") as GuardRoom).gun
	if gun:
		gun.give_shotgun(Revolver.BARRELS, 6)
	_show_open(true)
	Sounds.on(player, "take_metal")
	player.hud.show_message(GUN_SAYS)
	await pause(4.6)
	Sounds.on(player, "paper")
	player.hud.show_message(LETTER)
	await pause(4.4)
	player.hud.show_message(BACK)
	await pause(3.6)
	has_read = true
	SharedWorld.agree(self, "comes_in", [Craben.id_of(_level.nearest(FRONT))])


func comes_in(who: int) -> void:
	if stage != Stage.FIGHT or not _strong.away or _strong.dead:
		return
	var door := _level.door_top(DOOR)
	door.unlock()
	SharedHunters.hand(_strong, who)
	_strong.come(COMES_FROM, PI / 2.0)
	_level.tell_of(_strong, 60.0)
	player.hud.show_message(ORDERLY_SAYS)


func _physics_process(delta: float) -> void:
	if stage == Stage.FIGHT:
		call_all(delta)


func _on_guest_died() -> void:
	SharedWorld.agree(self, "be_done")


func be_done() -> void:
	if stage != Stage.FIGHT:
		return
	stage = Stage.DONE
	_level.checkpoint("the director's room")
	await pause(2.5)
	player.hud.show_subtitle(HARRY_SAYS)


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"stage": stage}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	if stage == Stage.FIGHT:
		stage = Stage.OPEN
	_show_open(stage > Stage.SHUT)
