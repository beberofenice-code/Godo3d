class_name CarpenterArm
extends TownPart
## Mission 10: the carpenter was scratched, and black lines climb up his arm. In the light of the lamp they draw back. That is
## the first thing anybody finds out about it.

const LINES := preload("res://assets/bagakay/arm_lines.gdshader")
## So long he has to hold the light on it, in s. Away from it they come back, slower.
const TAKES := 4.0
const COMES_BACK := 0.5
const REACH := 3.2
const HITS := 0.30
const FULL := 1.1
const SMALL := 0.16
const BONE := "LeftLowerArm"

var has_shown := false
var is_done := false
## 0: none yet, 1: they are back at his hand.
var lit := 0.0

var _paint := ShaderMaterial.new()
var _arm := BoneAttachment3D.new()
var _until_hiss := 0.0


func lay_out() -> void:
	_paint.shader = LINES
	_paint.set_shader_parameter("grown", FULL)
	_draw_on.call_deferred()


func _carpenter() -> Survivor:
	return _level.someone("Carpenter")


## He holds it out once more, for scripts/bagakay/cure.gd.
func show_again() -> void:
	_carpenter().stand_up(player)
	_carpenter().show_arm()


func set_lines(grown: float) -> void:
	_paint.set_shader_parameter("grown", grown)


## The lines wind up from his hand to the elbow: tools/bagakay/build_arm_lines.gd.
func _draw_on() -> void:
	put_on(_carpenter(), _arm, _paint, preload("res://assets/bagakay/arm_lines.res"))


static func put_on(who: Survivor, arm: BoneAttachment3D, look: ShaderMaterial, lines: Mesh) -> void:
	var bones: Skeleton3D = who.find_children("*", "Skeleton3D", true, false)[0]
	arm.bone_name = BONE
	bones.add_child(arm)
	var shown := MeshInstance3D.new()
	shown.name = "Lines"
	shown.mesh = lines
	shown.material_override = look
	shown.layers = 4
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.visibility_range_end = 12.0
	arm.add_child(shown)


func is_due() -> bool:
	return (_level.part("Eatery") as Eatery).has_told and not is_done


## What he says is said here. False if he has nothing to say about it.
func tell() -> bool:
	if not is_due():
		return false
	if has_shown:
		_level.talk(["The carpenter: \"Hold your light on it. It does not like that.\""])
		return true
	has_shown = true
	_carpenter().show_arm()
	_level.talk(["The carpenter: \"So they told you. One of them got me at the door, three days ago. It was a scratch!\"",
		"The carpenter: \"Then the lines came. Every hour they are a finger higher.\"",
		"Harry: \"Hold still. I want to see that in the light.\""])
	return true


func _physics_process(delta: float) -> void:
	if not has_shown or is_done:
		return
	var who := _carpenter()
	if who.state == Survivor.State.STANDS:
		who.show_arm()
	var on_it := _is_lit()
	lit = clampf(lit + (delta / TAKES if on_it else -delta / TAKES * COMES_BACK), 0.0, 1.0)
	_paint.set_shader_parameter("grown", lerpf(FULL, SMALL, lit))
	_until_hiss -= delta
	if on_it and _until_hiss <= 0.0:
		_until_hiss = 1.5
		Sounds.at(self, "hair_burns", _arm.global_position, -10.0, 12.0)
	if lit >= 1.0:
		_find_out()


func _is_lit() -> bool:
	if not player.has_light or not player.flashlight.visible or player.frozen:
		return false
	var to := _arm.global_position - player.head.global_position
	return to.length() < REACH and (-player.head.global_basis.z).angle_to(to) < HITS


func _find_out() -> void:
	is_done = true
	_carpenter().stand_up(player)
	_level.talk(["The black lines draw back, down to his hand. They run from the light.",
		"Harry: \"It fears the light. But it does not leave you. As soon as it is dark, it climbs again.\"",
		"The carpenter: \"Then I will sit by the candle, and you find out what makes it leave.\"",
		"The carpenter: \"Nicole carried it for years. Ask the friend who was with her. The blue house, on the south street.\""])
	_level.checkpoint("the hardware store")


func next_step() -> GoalKeeper.Step:
	if is_done:
		return null
	if not has_shown:
		return GoalKeeper.Step.new("arm", 10, "Look at the carpenter's arm", "He is in the stock room of the hardware store, at the west end of Main Street.")
	return GoalKeeper.Step.new("arm_light", 10, "Hold your light on the arm", "Turn on the flashlight, stand close, and look at the arm he holds out.").at_once()


func save_state() -> Dictionary:
	return {"shown": has_shown, "done": is_done}


func load_state(state: Dictionary) -> void:
	has_shown = state.shown
	is_done = state.done


func after_resume() -> void:
	is_done = is_done or (_level.part("Houses") as Houses).has_told
	if is_done:
		has_shown = true
		lit = 1.0
		_paint.set_shader_parameter("grown", SMALL)
