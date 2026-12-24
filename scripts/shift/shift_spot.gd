class_name ShiftSpot
extends StaticBody3D
## One place to search in a quarantine shift: a drawer that slides out, or a tear in the padding. Its front is +Z.

const ORDERS := ["search"]
const SLIDES := 0.28

var item := ""
var searched := false
var title := ""
## The circuit that holds it shut, and the grid it hangs on.
var held_by := ""
var grid: PowerGrid

var _tray: Node3D
var _sound: AudioStreamPlayer3D


static func make(parent: Node3D, node_name: String, a_title: String, place: Transform3D, size: Vector2, layer: int, is_drawer: bool, seen := true) -> ShiftSpot:
	var one := ShiftSpot.new()
	one.name = node_name
	one.title = a_title
	one.transform = place
	ShiftProp.solid(one, Vector3(size.x, size.y, 0.05))
	if is_drawer:
		one._tray = Node3D.new()
		one._tray.visible = seen
		one.add_child(one._tray)
		ShiftProp.box(one._tray, Vector3(size.x, size.y, 0.015), Vector3(0, 0, 0.012), ShiftProp.STEEL, layer)
		ShiftProp.box(one._tray, Vector3(minf(size.x * 0.4, 0.14), 0.018, 0.03), Vector3(0, 0, 0.03), ShiftProp.DARK, layer)
		ShiftProp.box(one._tray, Vector3(size.x * 0.92, size.y * 0.25, SLIDES), Vector3(0, -size.y * 0.3, -SLIDES / 2.0), ShiftProp.DARK, layer)
	else:
		ShiftProp.box(one, Vector3(size.x, size.y * 0.55, 0.012), Vector3.ZERO, ShiftProp.DARK, layer)
		for i in 5:
			ShiftProp.box(one, Vector3(size.x / 6.0, 0.03 + 0.012 * (i % 3), 0.03), Vector3((i - 2) * size.x / 5.0, -size.y * (0.22 - 0.05 * (i % 2)), 0.01), ShiftProp.CREAM, layer)
	one._sound = ShiftProp.sound(one, "drawer" if is_drawer else "rip", -6.0, 12.0)
	parent.add_child(one)
	return one


func get_prompt(_player: Player) -> String:
	return "" if searched else "Search " + title


func interact(player: Player) -> void:
	if searched:
		return
	if held_by and grid.is_on(held_by):
		player.hud.show_message("Magnets hold it shut. They hang on circuit %s." % held_by)
		return
	SharedWorld.order(self, "search", [Network.it.my_id()])


## On all phones.
func search(by: int) -> void:
	if searched:
		return
	searched = true
	_sound.play()
	if _tray:
		_tray.show()
		create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_property(_tray, "position:z", SLIDES, 0.5)
	if by != Network.it.my_id():
		return
	var player: Player = ShiftDirector.it.player
	if not item:
		player.hud.show_message("Empty.")
		return
	player.items.append(item)
	Settings.buzz(60)
	player.hud.show_message("%s. It belongs in the lock box." % Items.INFO[item].name)
