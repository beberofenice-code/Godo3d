class_name Morgue
extends Node3D
## The morgue, sheet 14. Its doors are frozen shut until he has fallen down the chute from the third floor. The key of the
## basement stair hangs on the toe tag in drawer 14. When he takes it the tubes die and somebody comes, see
## scripts/morgue_visitor.gd. Drawer 04, right below, hides him. When he slides out again, drawer 14 is empty.
## The report of mission 09, filed wrong, brings it back, see scripts/autopsy_report.gd.

## In the drawer, in s: when the frost starts to show, and when he cannot stand it any longer.
const FROST_FROM := 9.0
const TOO_COLD := 20.0
const WARMS := 2.5
## East of this, and below this, it can still come after him.
const AREA_WEST := 18.0
const AREA_TOP := -2.5
## What the tubes give, before and after.
const TUBES := 2.2
const TUBES_AFTER := 1.1
## Slow enough for sensitive eyes.
const DIP_FOR := Vector2(0.06, 0.16)
const DIP_EVERY := Vector2(0.8, 4.0)
## In co-op the tubes stay dark this long at most, in s, for those it is not after.
const DARK_MOST := 45.0

@export var player: Player
@export var laundry: LaundryRoom
@export var tube_on: Material
@export var tube_off: Material
@export var mist: ShaderMaterial
@export var frost: ShaderMaterial

## The key is taken and the visitor is gone.
var over := false
var dark := false

var _cold := 0.0
var _dip := 0.0
var _until_dip := 2.0
var _tell := false
var _dark_for := 0.0

@onready var doors: DoubleDoor = $Doors
@onready var drawer: MorgueDrawer = $Drawer04
@onready var visitor: MorgueVisitor = $Visitor
@onready var report: AutopsyReport = $Report
@onready var _key: Pickup = $StairKey
@onready var _body: Node3D = $Drawer14/Body
@onready var _shroud: Node3D = $Drawer14/Shroud
@onready var _prints: Node3D = $Footprints
@onready var _tubes: Array[Node] = $Tubes.get_children()
@onready var _lights: Array[Node] = $Lights.get_children()
@onready var _scale: Node3D = $Scale
@onready var _die: AudioStreamPlayer3D = $TubesDie
@onready var _ice: AudioStreamPlayer3D = $Ice
@onready var _frost: ColorRect = $Cold/Frost


func _ready() -> void:
	for leaf: String in ["LeafLeft/Mesh", "LeafRight/Mesh"]:
		(doors.get_node(leaf) as MeshInstance3D).layers = 128 | 16384
	doors.opened.connect(_ice.play)
	_key.taken.connect(func() -> void:
		report.key_taken = true
		# In co-op it only comes for whoever took it.
		if not SharedWorld.applying:
			_call_visitor())
	report.alarmed.connect(_call_visitor)
	visitor.player = player
	visitor.left.connect(_end)
	_show_tubes()


## The level calls it after loading. Saves from before the morgue was built already have the key.
func settle() -> void:
	if over or player.items.has("key_stair"):
		over = true
		report.key_taken = true
		if is_instance_valid(_key):
			_key.queue_free()
		_body.visible = false
		_shroud.visible = true
		_prints.visible = true
	_show_tubes()


func save_state() -> Dictionary:
	return {"over": over}


func load_state(state: Dictionary) -> void:
	over = state.get("over") == true
	# From before mission 09 was built.
	if state.get("board") == true:
		report.knows[0] = true


func shared_state() -> Dictionary:
	return {"over": over, "dark": dark}


func take_state(state: Dictionary) -> void:
	if state.over and not over:
		_empty_drawer()
		_end()
	elif state.dark != dark and visitor.state == MorgueVisitor.State.AWAY:
		dark = state.dark
		_dark_for = 0.0
		_show_tubes()
		if dark:
			_die.play()


func _process(delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	_scale.rotation = Vector3(sin(time * 0.9) * 0.012, 0.0, sin(time * 1.1) * 0.02)
	_dip -= delta
	_until_dip -= delta
	if _until_dip <= 0.0:
		_dip = randf_range(DIP_FOR.x, DIP_FOR.y)
		_until_dip = randf_range(DIP_EVERY.x, DIP_EVERY.y)
		_show_tubes.call_deferred()
	elif _dip <= 0.0 and _dip + delta > 0.0:
		_show_tubes()
	mist.set_shader_parameter("walker", visitor.global_position)
	var shown := smoothstep(FROST_FROM, TOO_COLD, _cold)
	_frost.visible = shown > 0.0
	frost.set_shader_parameter("amount", shown)


func _physics_process(delta: float) -> void:
	doors.opens_by_hand = laundry.clear
	if dark and visitor.state == MorgueVisitor.State.AWAY and Network.in_match():
		# In case whoever it came for has left the match, or lies on the floor.
		_dark_for += delta
		if _dark_for > DARK_MOST:
			_empty_drawer()
			_end()
	if drawer.holds():
		_cold += delta
		if player.hidden_in == drawer and _cold > TOO_COLD and drawer.way_out_is_clear():
			player._come_out()
			_cold = FROST_FROM
			player.hud.show_message("Too cold. You cannot feel your hands any more.")
	else:
		_cold = maxf(0.0, _cold - WARMS * delta)
		if _tell and not player.frozen:
			_tell = false
			player.hud.show_message("The drawer above you is empty.")
	if visitor.state != MorgueVisitor.State.AWAY:
		if drawer.holds():
			if _empty_drawer():
				_tell = true
		var at := player.global_position
		if at.x < AREA_WEST or at.y > AREA_TOP:
			# He got away up the stair or into the laundry.
			visitor.go()
			_empty_drawer()
			_end()


func _call_visitor() -> void:
	dark = true
	_show_tubes()
	_die.play()
	if visitor.state == MorgueVisitor.State.AWAY:
		visitor.come()


func _end() -> void:
	over = over or report.key_taken
	dark = false
	_prints.visible = over
	_show_tubes()


## Only once the key is gone. True if it was still full.
func _empty_drawer() -> bool:
	if not report.key_taken or not _body.visible:
		return false
	_body.visible = false
	_shroud.visible = true
	return true


## The last tube is dead from the start. The first two flicker. Afterwards only the first one still burns.
func _show_tubes() -> void:
	for i in _tubes.size():
		var on := not dark and i < (1 if over else _tubes.size() - 1) and not (i < 2 and _dip > 0.0)
		(_tubes[i] as CSGBox3D).material = tube_on if on else tube_off
	for i in _lights.size():
		var light := _lights[i] as OmniLight3D
		light.visible = not dark and (i == 0 or not over)
		light.light_energy = (TUBES_AFTER if over else TUBES) * (0.55 if _dip > 0.0 else 1.0)
