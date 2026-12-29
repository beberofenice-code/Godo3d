extends MenuScreen
## Sheet docs/sketches/ui/02_character_select_screen. One card for each CharacterData in `characters`.

const CARD := preload("res://scenes/ui/character_card.tscn")

@export var characters: Array[CharacterData] = []
@export_file("*.tscn") var loading_scene := ""
## Shown when this scene is run on its own.
@export var default_map: MapData

var selected: CharacterData

@onready var stage: CharacterStage = %CharacterStage
@onready var _start: Button = %Start


func _ready() -> void:
	super()
	if not GameSession.selected_map:
		GameSession.selected_map = default_map
	# A map that belongs to somebody is only played as him. On the others he can be picked too, and leads to his own.
	var is_owned := characters.any(func(one: CharacterData) -> bool: return one.belongs_to(GameSession.selected_map))
	var group := ButtonGroup.new()
	var first: CharacterCard
	for character in characters:
		var card: CharacterCard = CARD.instantiate()
		%Cards.add_child(card)
		card.setup(character, not is_owned or character.belongs_to(GameSession.selected_map))
		if card.disabled:
			continue
		card.button_group = group
		card.pressed.connect(_select.bind(character))
		# Whoever was picked before, or else the first one who can be.
		if not first or character == GameSession.selected_character:
			first = card
	if first:
		first.button_pressed = true
		_select(first.character)
	_start.disabled = first == null
	%Look.changed.connect(stage.dress)
	%Turn.gui_input.connect(_on_turn_input)
	%Back.pressed.connect(go_back)
	_start.pressed.connect(_on_start)
	focus(_start)


func _select(character: CharacterData) -> void:
	if character == selected:
		return
	selected = character
	stage.show_character(character)
	%Eyebrow.text = "BETTER TO BE OUT // MAP: " + _map().display_name.to_upper()
	%File.text = "%s // PERSONNEL FILE #%s" % [character.display_name.to_upper(), character.file_no]
	%JobTitle.text = character.job_title
	%GearName.text = character.gear_name
	%GearText.text = character.gear_text
	var dressed := Looks.can_dress(character.character_id)
	%Look.visible = dressed
	%Gear.visible = not dressed
	%Meters.visible = not dressed
	if dressed:
		%Look.show_look(character.character_id)
	_show_meter(%Light, character.light)
	_show_meter(%Repair, character.repair)
	_show_meter(%Stealth, character.stealth)


func _map() -> MapData:
	return selected.own_map if selected.own_map and not selected.belongs_to(GameSession.selected_map) else GameSession.selected_map


func _show_meter(row: Control, value: int) -> void:
	(row.get_node("Pips") as Pips).value = value
	(row.get_node("Top/Value") as Label).text = "%d/%d" % [value, Pips.COUNT]


## Fingers arrive here as a mouse, see MenuScreen.
func _on_turn_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		stage.turn(event.relative.x)


func _on_start() -> void:
	GameSession.selected_character = selected
	GameSession.selected_map = _map()
	start_level(loading_scene)
