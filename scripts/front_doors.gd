class_name FrontDoors
extends Notice
## The boarded front doors of the lobby, sheet 01d. When he has got out of the boiler room, the growth has come up here and
## holds the boards. The tone of the MRI makes it let go. Then the bone saw takes the five boards down, from the top, while
## he holds USE. scripts/way_out.gd counts the time of the saw.

signal first_bite
signal board_down(left: int)
## All five are down.
signal gave_way

const LETS_GO_IN := 3.0
const COMES_BACK_IN := 6.0
## What stays on the floor under the doors.
const LEAST := 0.2

## In s, of the saw.
const PER_BOARD := 6.0
const BATTERY := 40.0
## Each start, the blade has to get up to speed. That costs battery, and the nurse walks.
const SPINS_UP := 0.4
## North of this the turnstiles are in the way of his arms.
const TOO_FAR := -1.45
const BUZZ_EVERY := 0.2
## From the middle: how much of a board falls. The stubs stay.
const FALLS := 0.95
const OPENS := 100.0
const OPENS_IN := 2.4
const SHUTS_IN := 0.5
const BURSTS_IN := 0.22
const KNOCKED := 7.0
## Where all of a squad have to be before the first board.
const LOBBY := AABB(Vector3(-9, -1, -16.5), Vector3(18, 7, 17))

@export var skin: ShaderMaterial
@export var mesh: MeshInstance3D
## From the top down.
@export var boards: Array[CSGBox3D] = []
@export var saw: BoneSaw
@export var leaves: Node3D

## The growth has come up here.
var grown := false
## The tone holds it.
var soothed := false
## Of the battery, in s.
var used := 0.0
## Boards that are down, and how far the next one is cut, 0 to 1.
var down := 0
var cut := 0.0
var is_open := false
var by: Player
## In co-op a teammate saws, with the saw of the squad.
var other_saws := false

var _there := 1.0
var _spin := 0.0
var _time := 0.0
var _buzz := 0.0

@onready var _snap: AudioStreamPlayer3D = $Snap
@onready var _dies: AudioStreamPlayer3D = $SawDies
@onready var _groan: AudioStreamPlayer3D = $Groan
@onready var _slam: AudioStreamPlayer3D = $Slam


func _ready() -> void:
	leaves.visible = false
	_show()


func _physics_process(delta: float) -> void:
	var to := LEAST if soothed else 1.0
	if grown and _there != to:
		_there = move_toward(_there, to, delta / (LETS_GO_IN if soothed else COMES_BACK_IN))
		_show()
	if by:
		_saw(delta)


func grow() -> void:
	grown = true
	_show()


func soothe(on: bool) -> void:
	soothed = on
	_show()


## The saw reaches the boards.
func is_free() -> bool:
	return grown and soothed and _there <= LEAST


func is_sawing() -> bool:
	return by != null or other_saws


func shared_state() -> Dictionary:
	return {"used": used, "down": down, "cut": cut, "sawing": by != null}


## What a teammate saws.
func take_state(state: Dictionary) -> void:
	if other_saws != state.sawing:
		other_saws = state.sawing
		saw.run(other_saws)
	var first: bool = used == 0.0 and state.used > 0.0
	used = state.used
	if first:
		first_bite.emit()
	while down < state.down:
		_fall(boards[down])
		down += 1
		_snap.play()
		board_down.emit(boards.size() - down)
	cut = state.cut
	if down == boards.size() and not is_open:
		_open()
	elif other_saws:
		_place_saw()


func get_prompt(player: Player) -> String:
	if is_open:
		return ""
	if by:
		return "Keep holding  /  saw %d %%" % battery()
	return "Hold to saw" if is_free() and player.items.has(BoneSaw.FULL) else prompt


## For the HUD.
func needed_item(_player: Player) -> String:
	return BoneSaw.FULL if is_free() and not is_open else ""


func battery() -> int:
	return ceili(100.0 * (1.0 - used / BATTERY))


func interact(player: Player) -> void:
	if is_open or by:
		return
	if not grown:
		player.hud.show_message(message)
	elif not is_free():
		player.hud.show_message("The veins are letting go of the boards." if soothed else "The veins have come up here. They hold the boards, too many of them for a saw.")
	elif not player.items.has(BoneSaw.FULL):
		player.hud.show_message("Five boards, long screws. The saw has no power." if player.items.has(BoneSaw.EMPTY) else "It has let go of the boards. Five of them, long screws. It takes a saw.")
	elif player.global_position.z < TOO_FAR:
		player.hud.show_message("Too far. Go through the turnstile.")
	elif other_saws:
		player.hud.show_message("One saw, one pair of hands. Watch the lobby.")
	elif not Team.others().all(func(mate: Teammate) -> bool: return mate.is_down() or LOBBY.has_point(mate.global_position)):
		player.hud.show_message("Wait for the others. Once the saw bites, nobody gets into the lobby any more.")
	else:
		by = player
		_spin = SPINS_UP
		saw.run(true)
		_place_saw()


## The boards that are down stay down, but the battery is full again.
func rest() -> void:
	_stop()
	used = 0.0


func _saw(delta: float) -> void:
	if not Input.is_action_pressed("interact") or by.frozen or by.global_position.z < TOO_FAR:
		_stop()
		return
	var first := used == 0.0
	used += delta
	_time += delta
	if first:
		first_bite.emit()
	_buzz -= delta
	if _buzz <= 0.0:
		_buzz = BUZZ_EVERY
		Settings.buzz(30)
	if _spin > 0.0:
		_spin -= delta
		saw.strain(lerpf(1.0, 0.6, _spin / SPINS_UP))
	else:
		cut = minf(1.0, cut + delta / PER_BOARD)
		saw.strain(0.92 + 0.07 * sin(_time * 5.0) - 0.2 * smoothstep(0.35, 0.5, fposmod(cut, 0.5)))
	_place_saw()
	if cut == 1.0:
		_drop()
	elif used >= BATTERY:
		_empty()


func _drop() -> void:
	var player := by
	_fall(boards[down])
	down += 1
	cut = 0.0
	_snap.play()
	Settings.buzz(120)
	board_down.emit(boards.size() - down)
	if down == boards.size():
		_empty()
		player.hud.show_message("The last board falls. The saw coughs and dies.")
		_open()


func _empty() -> void:
	by.items.erase(BoneSaw.FULL)
	by.items.append(BoneSaw.EMPTY)
	by.hud.show_message("The saw coughs and dies.")
	_dies.play()
	_stop()


func _stop() -> void:
	by = null
	saw.run(false)


## First through the left end of the board, then through the right one.
func _place_saw() -> void:
	if down == boards.size():
		return
	var board := boards[down]
	var side := -1.0 if cut < 0.5 else 1.0
	var way := fposmod(cut, 0.5) * 2.0
	saw.global_position = board.global_position + Vector3(FALLS * side, lerpf(0.13, -0.11, way), -0.05) \
			+ Vector3(sin(_time * 71.0), sin(_time * 83.0), 0.0) * 0.004


func _fall(board: CSGBox3D) -> void:
	var long := board.size.x
	var middle: CSGBox3D = board.duplicate()
	var stub: CSGBox3D = board.duplicate()
	board.get_parent().add_child(middle)
	board.get_parent().add_child(stub)
	middle.size.x = 2.0 * FALLS
	var stays := long / 2.0 - FALLS
	board.size.x = stays
	stub.size.x = stays
	board.position.x = -FALLS - stays / 2.0
	stub.position.x = FALLS + stays / 2.0
	var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(middle, "position", Vector3(0.1 - 0.05 * down, 0.03 + 0.05 * down, -0.32 - 0.05 * down), 0.45)
	tween.tween_property(middle, "rotation", Vector3(PI / 2.0, 0.12 * (1 if down % 2 else -1), 0.0), 0.45)


## Outward.
func _open() -> void:
	is_open = true
	_groan.play()
	_wall(false)
	leaves.visible = true
	_swing(OPENS, OPENS_IN)
	gave_way.emit()


## Behind him, for good.
func shut() -> void:
	_wall(true)
	await _swing(0.0, SHUTS_IN)
	_slam.play()
	Settings.buzz(300)


## From inside, before he comes.
func knock() -> void:
	_slam.play()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for side: float in [-1.0, 1.0]:
		var leaf: Node3D = leaves.get_node("Left" if side < 0.0 else "Right")
		tween.parallel().tween_property(leaf, "rotation:y", deg_to_rad(KNOCKED * side), 0.06)
	tween.chain()
	for title: String in ["Left", "Right"]:
		tween.parallel().tween_property(leaves.get_node(title), "rotation:y", 0.0, 0.2).set_trans(Tween.TRANS_BOUNCE)


## Dr. Jose comes through.
func burst() -> void:
	_wall(false)
	_slam.play()
	_snap.play()
	_swing(OPENS, BURSTS_IN)


## Shut again without a sound, for another try.
func put_shut() -> void:
	_wall(true)
	for title: String in ["Left", "Right"]:
		(leaves.get_node(title) as Node3D).rotation.y = 0.0


func _swing(degrees: float, seconds: float) -> void:
	var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	tween.tween_property(leaves.get_node("Left"), "rotation:y", deg_to_rad(-degrees), seconds)
	tween.tween_property(leaves.get_node("Right"), "rotation:y", deg_to_rad(degrees), seconds)
	await tween.finished


## This node is the shut pair, and what stops him.
func _wall(there: bool) -> void:
	var box: Node = self
	box.set("use_collision", there)
	box.set("visible", there and not leaves.visible)


func _show() -> void:
	mesh.visible = grown
	skin.set_shader_parameter("grown", 1.05 * _there)
	skin.set_shader_parameter("awake", 0.0 if soothed else 0.8)
