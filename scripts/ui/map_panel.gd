class_name MapPanel
extends ColorRect
## Over the squad lobby: CHANGE MAP shows all the maps the squad can go to, side by side. A tap on one takes it.

signal chosen(map: MapData)

const GREEN := Color("4fb477")

var cards: Array[Button] = []


func _ready() -> void:
	hide()
	%CloseMaps.pressed.connect(hide)


func open(maps: Array[MapData], now: MapData) -> void:
	for card in cards:
		card.queue_free()
	cards.clear()
	for map in maps:
		var card := _card(map, map == now)
		%Maps.add_child(card)
		cards.append(card)
	show()
	cards[maxi(maps.find(now), 0)].grab_focus.call_deferred()


func _card(map: MapData, is_now: bool) -> Button:
	var card := Button.new()
	card.theme_type_variation = &"CardButton"
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	card.clip_contents = true
	card.toggle_mode = true
	card.button_pressed = is_now
	card.pressed.connect(func() -> void:
		hide()
		chosen.emit(map))
	var banner := TextureRect.new()
	banner.texture = map.banner
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	banner.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(banner)
	banner.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	banner.anchor_bottom = 0.52
	var lines := VBoxContainer.new()
	lines.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(lines)
	lines.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	lines.anchor_top = 0.52
	lines.offset_left = 20.0
	lines.offset_top = 16.0
	lines.offset_right = -14.0
	lines.offset_bottom = -12.0
	_say(lines, map.display_name.to_upper(), &"Name", 30)
	_say(lines, map.subtitle, &"Eyebrow", 14)
	_say(lines, map.levels + " · " + map.sectors, &"Eyebrow", 14)
	var kept := SaveGame.read_squad(map.map_id) if map.keeps_squad else {}
	if kept:
		_say(lines, "YOUR SQUAD: " + str(kept.get("lantern", "")).to_upper(), &"Eyebrow", 14)
	var gap := Control.new()
	gap.custom_minimum_size.y = 8.0
	gap.mouse_filter = MOUSE_FILTER_IGNORE
	lines.add_child(gap)
	var brief := _say(lines, map.brief.get_slice("\n", 0), &"Body", 17)
	brief.max_lines_visible = 4
	if is_now:
		_say(lines, "CHOSEN NOW", &"Eyebrow", 15).add_theme_color_override("font_color", GREEN)
		var edge := ColorRect.new()
		edge.color = Color("d93829")
		edge.mouse_filter = MOUSE_FILTER_IGNORE
		card.add_child(edge)
		edge.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
		edge.offset_bottom = 5.0
	return card


func _say(lines: Node, text: String, look: StringName, size_of: int) -> Label:
	var one := Label.new()
	one.text = text
	one.theme_type_variation = look
	one.add_theme_font_size_override("font_size", size_of)
	one.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(one)
	return one
