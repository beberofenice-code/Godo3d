class_name CharacterData
extends Resource
## One card on the character select screen. To add someone, make a .tres of this in characters/, named like
## its character_id, and add it to `characters` there.

const UNLOCK_NOTE := "Finish the game as %s to unlock"
const LATER_NOTE := "Coming in a future update"
const ELSEWHERE_NOTE := "Not in this hospital"

@export var character_id := ""
@export var display_name := ""
@export var role := ""
@export var portrait: Texture2D
## The character_id the game must be finished with first. Empty: free from the start.
@export var unlocked_by := ""

@export_group("File")
@export var file_no := ""
@export var job_title := ""
@export var gear_name := ""
@export_multiline var gear_text := ""
@export_range(0, 5) var light := 0
@export_range(0, 5) var repair := 0
@export_range(0, 5) var stealth := 0

@export_group("Story")
## Stands on the pedestal. Leave it empty until there is a story to play: the card stays locked.
@export var model_scene: PackedScene
## His story plays here, not on the map that was picked.
@export var own_map: MapData
## The map_id of others he is the one for.
@export var also_on: Array[String] = []

@export_group("Co-op")
## His body in a match, where nobody is locked.
@export var body_scene: PackedScene
## In two words, for the lobby.
@export var good_at := ""


func can_play() -> bool:
	return model_scene != null and _is_unlocked() and (own_map == null or own_map.can_enter())


## That map is his.
func belongs_to(map: MapData) -> bool:
	return map != null and (own_map == map or map.map_id in also_on)


## What the card says while it is locked.
func locked_note() -> String:
	return LATER_NOTE if _is_unlocked() else UNLOCK_NOTE % unlocked_by.capitalize()


func _is_unlocked() -> bool:
	return unlocked_by.is_empty() or Progress.has_finished(unlocked_by)
