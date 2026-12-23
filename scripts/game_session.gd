class_name GameSession
## What was picked in the menus, for the loading screen and the level.

const DEFAULT_CHARACTER := "lukas"

static var selected_map: MapData
## Null when a level is run on its own.
static var selected_character: CharacterData


static func character_id() -> String:
	return selected_character.character_id if selected_character else DEFAULT_CHARACTER
