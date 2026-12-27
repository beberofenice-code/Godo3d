class_name SquadBay
extends Control
## The frame of one slot in the squad lobby: who stands there, and whether he is ready.

signal invited

const CRIMSON := Color("d93829")
const EDGE := Color("2c3642")
const OPEN_EDGE := Color("3a4754")
const GREEN := Color("4ca67a")
const QUIET := Color("7a8896")
const DASH := 9.0

@export var slot := 0

var is_open := true

@onready var _info: Control = %Info


func _ready() -> void:
	_show_slot(false)
	%Invite.pressed.connect(invited.emit)


## Nobody yet.
func show_open(character: CharacterData, can_invite: bool) -> void:
	is_open = true
	_show_slot(false)
	%Host.hide()
	%Invite.visible = can_invite
	%Name.text = "OPEN SLOT"
	%Name.modulate = QUIET
	%State.text = "WAITING" if can_invite else "FREE"
	%State.modulate = QUIET
	%Dot.hide()
	%Who.text = "FREE: " + character.display_name.to_upper()
	%Who.modulate = QUIET
	%GoodAt.text = character.role
	%Ping.text = ""
	queue_redraw()


func show_player(one: Dictionary, character: CharacterData, is_host: bool, is_me: bool) -> void:
	is_open = false
	%Host.visible = is_host
	%Invite.hide()
	%Name.text = one.name
	%Name.modulate = Color.WHITE
	_show_slot(is_me)
	# Online: his line is cut, or he looks at another app.
	var is_away: bool = one.get("away", false)
	%State.text = "AWAY" if is_away else "READY" if one.ready else "NOT READY"
	%State.modulate = CRIMSON if is_away else GREEN if one.ready else QUIET
	%Dot.show()
	%Dot.modulate = %State.modulate
	%Who.text = character.display_name.to_upper()
	%Who.modulate = Color.WHITE
	%GoodAt.text = character.good_at
	%Ping.text = "%d ms" % one.ping if one.ping > 0 else ""
	queue_redraw()


func _show_slot(is_me: bool) -> void:
	%Slot.text = ("YOU · " if is_me else "") + "SLOT %02d" % (slot + 1)


func _draw() -> void:
	var top := _info.position.y
	draw_rect(Rect2(0, top, size.x, size.y - top), Color("0e1319"))
	if is_open:
		var corners: Array[Vector2] = [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
		for i in 4:
			draw_dashed_line(corners[i], corners[(i + 1) % 4], OPEN_EDGE, 1.5, DASH)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), EDGE, false, 1.0)
	draw_line(Vector2(0, top), Vector2(size.x, top), EDGE, 1.0)
	if %Host.visible:
		draw_rect(Rect2(0, 0, size.x, 3), CRIMSON)
