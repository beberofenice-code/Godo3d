extends MenuScreen
## Sheet docs/sketches/ui/01. One card for each MapData in `maps`.

const CARD := preload("res://scenes/ui/map_card.tscn")

@export var maps: Array[MapData] = []
@export_file("*.tscn") var character_scene := ""

var selected: MapData

@onready var _cards: HBoxContainer = %CardRow
@onready var _selected: Label = %Selected
@onready var _enter: Button = %Enter


func _ready() -> void:
	super()
	var group := ButtonGroup.new()
	var unlocked := 0
	for map in maps:
		var card: MapCard = CARD.instantiate()
		_cards.add_child(card)
		card.setup(map)
		if not map.is_unlocked:
			continue
		unlocked += 1
		card.button_group = group
		card.pressed.connect(_select.bind(map))
		if not selected:
			card.button_pressed = true
			_select(map)
	# Any room left goes between the last card and the ones before it.
	if maps.size() > 1:
		_cards.get_child(-1).size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	%Count.text = "MAPS AVAILABLE: %02d" % unlocked
	%Back.pressed.connect(go_back)
	_enter.pressed.connect(_on_enter)
	focus(_enter)


func _select(map: MapData) -> void:
	selected = map
	# The whole card, also if only its edge was in sight.
	(_cards.get_parent() as ScrollContainer).ensure_control_visible.call_deferred(_cards.get_child(maps.find(map)))
	_enter.disabled = not map.can_enter()
	_enter.text = "ENTER " + map.kind
	_selected.text = "SELECTED: " + map.display_name.to_upper()
	if map.playtime:
		_selected.text += " (EST. PLAYTIME %s)" % map.playtime


func _on_enter() -> void:
	# The difficulty counts from now on, also after the game has been closed.
	var result := Settings.save_file()
	if result != OK:
		push_error("Saving %s failed: %s" % [Settings.path, error_string(result)])
	GameSession.selected_map = selected
	go_to(character_scene)
