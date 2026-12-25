class_name BreakerLever
extends StaticBody3D
## One circuit of the breaker board: a lever, and a bulb that is red while it is off and green while it is on.
## The growth holds two of them down until the bone saw cuts them free, in mission 10.

signal pulled(player: Player)

const OFF := deg_to_rad(55.0)
const ON := deg_to_rad(-55.0)

@export var circuit := ""
@export var dark: Material
@export var red: Material
@export var green: Material
## The growth holds it down.
@export var overgrown := false

@onready var sawing: SawCut = get_node_or_null("SawCut")
@onready var _handle: Node3D = $Handle
@onready var _bulb: MeshInstance3D = $Bulb


func _ready() -> void:
	if sawing:
		sawing.held = overgrown
		sawing.done.connect(func(_player: Player) -> void: overgrown = false)


func get_prompt(player: Player) -> String:
	if overgrown and player.items.has(BoneSaw.FULL):
		return "Keep holding" if sawing.by else "Hold to saw"
	return "Breaker %s" % circuit


func interact(player: Player) -> void:
	if overgrown and player.items.has(BoneSaw.FULL):
		sawing.begin(player)
	else:
		pulled.emit(player)


## 0 to 1, for the save.
func cut_so_far() -> float:
	return sawing.cut if sawing else 0.0


func cut_to(part: float) -> void:
	if sawing:
		overgrown = part < 1.0
		sawing.cut = part
		sawing.held = overgrown


func show_on(on: bool, powered: bool, at_once := false) -> void:
	_bulb.material_override = (green if on else red) if powered else dark
	var turn := ON if on else OFF
	if at_once:
		_handle.rotation.x = turn
	elif _handle.rotation.x != turn:
		Sounds.at(self, "lever")
		create_tween().set_trans(Tween.TRANS_BACK).tween_property(_handle, "rotation:x", turn, 0.25)


## It goes up and falls back.
func fall_back() -> void:
	Sounds.at(self, "lever")
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_handle, "rotation:x", 0.0, 0.18)
	tween.tween_property(_handle, "rotation:x", OFF, 0.12)
