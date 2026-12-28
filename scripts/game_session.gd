class_name GameSession
## What was picked in the menus, for the loading screen and the level.

const DEFAULT_CHARACTER := "lukas"

static var selected_map: MapData
## Null when a level is run on its own.
static var selected_character: CharacterData
## Co-op: everybody in the room, see scripts/net/network.gd. Empty in a solo game.
static var players := {}
## Of another hospital than Waipu: its "name", "rooms" as in Hud.ROOMS, "start" for the pause menu, and for the map its
## "area", and by the number of the floor "floors" and "names". A level puts it here before the player wakes up.
static var building := {}


static func character_id() -> String:
	return selected_character.character_id if selected_character else DEFAULT_CHARACTER
