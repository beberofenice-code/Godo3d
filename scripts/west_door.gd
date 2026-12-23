class_name WestDoor
extends SwingDoor
## The laundry's door to the boilers, sheet 15. It opens until the growth has it. In mission 10 the bone saw from the
## morgue cuts it free. Then the saw is empty.

signal cut_free

var grown := false:
	set(value):
		grown = value
		if is_node_ready():
			sawing.held = value

@onready var sawing: SawCut = $SawCut
@onready var _dies: AudioStreamPlayer3D = $SawDies


func _ready() -> void:
	sawing.held = grown
	sawing.done.connect(_on_cut)


func get_prompt(player: Player) -> String:
	if not grown:
		return super(player)
	if sawing.by:
		return "Keep holding"
	return "Hold to saw" if player.items.has(BoneSaw.FULL) else prompt


## For the HUD.
func needed_item(_player: Player) -> String:
	return BoneSaw.FULL if grown else ""


func interact(player: Player) -> void:
	if grown and player.items.has(BoneSaw.FULL):
		sawing.begin(player)
	else:
		super(player)


func _on_cut(player: Player) -> void:
	grown = false
	player.items.erase(BoneSaw.FULL)
	player.items.append(BoneSaw.EMPTY)
	_dies.play()
	player.hud.show_message("The growth lets go of the door. The saw coughs and dies.")
	cut_free.emit()


func _refusal() -> String:
	return "Grown shut. A saw could get through that." if grown else ""
