class_name CharacterCard
extends Button
## A survivor on the select screen, filled from its CharacterData. A locked one says how to unlock it.

const ON := Color("c8d2dc")
const OFF := Color("65727f")

var character: CharacterData


## Not `here`: the map that was picked is the story of somebody else.
func setup(data: CharacterData, here := true) -> void:
	character = data
	var open := here and data.can_play()
	disabled = not open
	focus_mode = FOCUS_ALL if open else FOCUS_NONE
	%Portrait.texture = data.portrait
	%Name.text = data.display_name.to_upper()
	%Role.text = data.role
	%Note.text = data.locked_note() if here else CharacterData.ELSEWHERE_NOTE
	%Note.visible = not open
	%LockedBadge.visible = not open
	toggled.connect(_show_picked)
	_show_picked(button_pressed)


func _show_picked(picked: bool) -> void:
	%Edge.visible = picked
	%SelectedBadge.visible = picked
	%Portrait.modulate = ON if picked else OFF
	%Name.modulate = Color.WHITE if picked else ON
	%Role.modulate = Color.WHITE if picked else Color(0.75, 0.75, 0.75)
