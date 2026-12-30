class_name Refill
extends TownPart
## The refill box on the back wall of the barangay hall, next to the generator. To somebody with few shots left it gives some
## more, and then it needs a while. In co-op it does so for each of them. So nobody is ever stuck without the Stormglass.

const AT := Vector3(-11.9, 1.25, 13.5)
const GIVES := 15
## It gives only to those who have fewer.
const FEW := 10
const NEEDS := 180.0
const READY := Color("5fe3ff")
const WAITS := Color("e2452f")
const SAYS_WHERE := "Few shots left. The refill box is behind the barangay hall."

## In s, until it gives again.
var needs := 0.0

var _has_said := false
var _lamp := StandardMaterial3D.new()


func lay_out() -> void:
	use("refill_box", AT, 0.0, Vector3(0.8, 1.0, 0.4), "RefillBox", _ask, _refill, true).alone = true
	_lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var glass := BoxMesh.new()
	glass.size = Vector3(0.40, 0.035, 0.012)
	glass.material = _lamp
	var shown := MeshInstance3D.new()
	shown.mesh = glass
	shown.position = AT + Vector3(0, 0.235, 0.226)
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.visibility_range_end = 30.0
	add_child(shown)
	var title := Label3D.new()
	title.font = preload("res://assets/menu/fonts/barlow_condensed_700.woff2")
	title.text = "REFILL"
	title.font_size = 64
	title.pixel_size = 0.0018
	title.outline_size = 0
	title.modulate = Color("1a1712")
	title.shaded = true
	title.double_sided = false
	title.visibility_range_end = 14.0
	title.position = AT + Vector3(0, 0.325, 0.224)
	add_child(title)
	_paint()


func _shots() -> int:
	return _level.gun.loaded + _level.gun.spare


func is_ready() -> bool:
	return needs <= 0.0


func _ask() -> String:
	return "Refill the gun" if _level.gun and is_ready() else "Refill box"


func _refill() -> void:
	if _level.gun == null:
		player.hud.show_message("It fills the cells of a lightning gun.")
	elif not is_ready():
		player.hud.show_message("The refill box is empty. Ready in %d:%02d." % [ceili(needs) / 60, ceili(needs) % 60])
	elif _shots() >= FEW:
		player.hud.show_message("Only for those with fewer than %d shots. You have %d." % [FEW, _shots()])
	else:
		_level.gun.add(GIVES)
		needs = NEEDS
		_has_said = false
		_paint()
		Sounds.at(self, "storm_wake", AT, 0.0, 14.0)
		player.hud.show_message("%d shots for the Stormglass." % GIVES)


func _physics_process(delta: float) -> void:
	if needs > 0.0:
		needs -= delta
		if needs <= 0.0:
			_paint()
	if _level.gun == null or Engine.get_physics_frames() % 30:
		return
	if _shots() >= FEW:
		_has_said = false
	elif not _has_said and is_ready() and _is_free():
		_has_said = true
		player.hud.show_message(SAYS_WHERE)


## Nobody is after him, and he can go there: once the church is shut he cannot.
func _is_free() -> bool:
	return not player.frozen and player.hud.is_silent() and _level.is_quiet() and (_level.part("Church") as Church).stage == Church.Stage.BEFORE


func _paint() -> void:
	_lamp.albedo_color = READY if is_ready() else WAITS


func save_state() -> Dictionary:
	return {"needs": maxf(needs, 0.0)}


func load_state(state: Dictionary) -> void:
	needs = float(state.needs)
	_paint()
