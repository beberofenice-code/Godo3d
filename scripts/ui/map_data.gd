class_name MapData
extends Resource
## One card on the map select screen. To add a map, make a .tres of this and add it to `maps` there.

@export var map_id := ""
@export var display_name := ""
## What the button says: ENTER HOSPITAL.
@export var kind := "HOSPITAL"
@export var subtitle := ""
@export var banner: Texture2D
@export var case_tag := ""
@export var levels := ""
@export var sectors := ""
@export var threat := ""
@export_multiline var brief := ""
@export var playtime := ""
## Off: the name stays hidden and the card cannot be picked.
@export var is_unlocked := false
@export_file("*.tscn") var entry_scene_path := ""
## Pedro calls while it loads.
@export var pedro_calls := true
## It is saved in a file of its own, see SaveGame.keep_apart().
@export var own_save := false
## In co-op: who can be played there. Empty: all the survivors of Waipu.
@export var squad: Array[String] = []
## Nobody can come along there yet.
@export var is_solo := false
## The night shift can be played there, see scripts/shift.
@export var shifts := true


func can_enter() -> bool:
	return is_unlocked and ResourceLoader.exists(entry_scene_path)


## Co-op: the host's phone keeps how far the squad has come.
@export var keeps_squad := false


func has_shifts() -> bool:
	return shifts
