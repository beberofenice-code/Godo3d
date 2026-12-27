class_name JoinPanel
extends ColorRect
## Over the squad lobby: type the code of a friend, or tap his room in the list. Sheet docs/sketches/ui/05.

signal chosen(code: String)
signal cancelled

const ROWS := 4

var typed := ""

var _keys: Array[Button] = []

@onready var _boxes: Array[Node] = %Boxes.find_children("Box*", "Label", true, false)


func _ready() -> void:
	hide()
	for key in RoomCode.KEYS:
		var button := Button.new()
		button.text = key
		button.name = "Key" + key
		button.theme_type_variation = &"KeyButton"
		button.custom_minimum_size = Vector2(0, 85)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_type.bind(key))
		%Keys.add_child(button)
		_keys.append(button)
	%Delete.pressed.connect(_type.bind(""))
	%Cancel.pressed.connect(cancelled.emit)
	%Join.pressed.connect(func() -> void: chosen.emit(typed))
	for row: Button in %Rooms.get_children():
		row.pressed.connect(_on_row.bind(row))


func open(can_list: bool) -> void:
	typed = ""
	%Empty.text = ("Looking for rooms on this Wi-Fi..." if can_list else "Rooms cannot be listed right now. The code still works.") + "\n\nOnline rooms are not in this list. Type the code your friend has sent you."
	say("")
	_show_typed()
	show_rooms({})
	show()


func say(text: String) -> void:
	%Say.text = text


## While it waits for the host nothing else can be tapped.
func show_busy(busy: bool) -> void:
	for button in _keys + [%Delete, %Join] + %Rooms.get_children():
		button.disabled = busy
	if not busy:
		_show_typed()
	else:
		say("Knocking at %s..." % RoomCode.shown(typed))


func show_rooms(rooms: Dictionary) -> void:
	var list := rooms.values()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.code < b.code)
	%Empty.visible = list.is_empty()
	for i in ROWS:
		var row: Button = %Rooms.get_child(i)
		row.visible = i < list.size()
		if not row.visible:
			continue
		var room: Dictionary = list[i]
		var full: bool = room.in >= room.most
		row.set_meta("code", room.code)
		row.get_node("Line/Code").text = RoomCode.shown(room.code)
		row.get_node("Line/Map").text = "FULL" if full else room.map
		row.get_node("Line/In").text = "%d/%d" % [room.in, room.most]
		row.get_node("Line/Ms").text = "%d ms" % room.ms if room.ms else ""
		row.get_node("Line/Dot").modulate = SquadBay.QUIET if full else SquadBay.GREEN
		row.set_pressed_no_signal(room.code == typed)


func _on_row(row: Button) -> void:
	typed = row.get_meta("code")
	_show_typed()


func _type(key: String) -> void:
	if not key:
		typed = typed.left(-1)
	elif typed.length() < RoomCode.LENGTH:
		typed += key
	say("")
	_show_typed()


func _show_typed() -> void:
	for i in _boxes.size():
		_boxes[i].text = typed[i] if i < typed.length() else ""
		_boxes[i].theme_type_variation = &"CodeBoxNext" if i == typed.length() else &"CodeBox"
	%Join.disabled = not RoomCode.is_whole(typed)
	%Delete.disabled = typed.is_empty()
	for row: Button in %Rooms.get_children():
		row.set_pressed_no_signal(row.has_meta("code") and row.get_meta("code") == typed)
