class_name Hud
extends CanvasLayer
## Sheet docs/sketches/ui/04_hud_touch_controls.svg: reticle, prompt, subtitle bar, item slots and touch buttons.
## Added beyond the sheet: the goal line at the top, see goal_line.gd.
## Also a readout for checking sizes against the sheets.

## Sheet, name, corner and size in m. The second floor is at Y 4, the third at Y 8.
const ROOMS := {
	"03 EMERGENCY": AABB(Vector3(24, -1, -22), Vector3(22, 4, 16)),
	"07 WEST ELEVATOR": AABB(Vector3(-2.05, -4.6, -11.85), Vector3(1.95, 13, 1.95)),
	"16 BOILER ROOM": AABB(Vector3(-28, -4.6, -16), Vector3(18.15, 4.2, 14)),
	"04 BASEMENT WEST": AABB(Vector3(-9.85, -4.6, -9.9), Vector3(17.85, 3.6, 3.5)),
	"15 LAUNDRY": AABB(Vector3(8, -4.5, -10), Vector3(10.15, 3.4, 8)),
	"04 BASEMENT STAIR": AABB(Vector3(18.15, -4.5, -7), Vector3(6, 7.2, 2.7)),
	"14 MORGUE": AABB(Vector3(30.1, -4.5, -13.3), Vector3(14, 3.6, 12.4)),
	"04 BASEMENT": AABB(Vector3(18.15, -4.5, -4.3), Vector3(12, 3.2, 2.6)),
	"06 X-RAY": AABB(Vector3(14, -1, -15), Vector3(9.85, 4, 4)),
	"06 MRI": AABB(Vector3(14, -1, -23), Vector3(9.85, 4, 8)),
	"04 HALLWAY": AABB(Vector3(8, -1, -11), Vector3(16, 4, 4)),
	"02 WAITING ROOM": AABB(Vector3(-20, -1, -12), Vector3(12, 4, 10)),
	"05 PHARMACY": AABB(Vector3(-32, -1, -16), Vector3(10, 4, 8)),
	"04 WEST CORRIDOR": AABB(Vector3(-32, -1, -8), Vector3(12, 4, 3.8)),
	"01 LOBBY": AABB(Vector3(-8, -1, -14), Vector3(16, 4, 14)),
	"07 CAFETERIA": AABB(Vector3(-26, -1, -28), Vector3(16, 4, 16)),
	"04b REAR CORRIDOR": AABB(Vector3(-10, -1, -22), Vector3(24, 4, 11)),
	"08b EAST WARD": AABB(Vector3(14, 3, -16), Vector3(18, 4.3, 9)),
	"08 ROOM 204": AABB(Vector3(26, 3, -7), Vector3(6, 4.3, 5)),
	"04 EAST WING": AABB(Vector3(10, 3, -10.7), Vector3(16, 4.3, 8)),
	"01b LANDING": AABB(Vector3(-10, 3, -14), Vector3(20, 4, 14)),
	"01c PSYCHIATRY": AABB(Vector3(-10, 7, -14), Vector3(20, 4.2, 14)),
	"04 WEST STAIR": AABB(Vector3(-20, 3, -7.4), Vector3(3, 8.2, 5.4)),
	"09 CHILDREN'S ROOM": AABB(Vector3(-32.1, 3, -12.1), Vector3(7, 4.3, 5.2)),
	"10 ISOLATION SUITE": AABB(Vector3(-20, 3, -16), Vector3(8, 4.3, 6)),
	"11 PADDED CELL": AABB(Vector3(-16.8, 7, -7.3), Vector3(5, 4.4, 4.6)),
	"12 SURGERY": AABB(Vector3(10, 7, -16.2), Vector3(16.3, 5, 12.4)),
	"13 CHAPEL": AABB(Vector3(-32, 7, -12), Vector3(12, 4.6, 10)),
	"04 WEST WING": AABB(Vector3(-32, 3, -15.4), Vector3(22, 8.2, 8)),
	"15 CHUTE": AABB(Vector3(16.4, -2.5, -7), Vector3(1.2, 12.5, 1)),
}

const MESSAGE_SIZE := 24
## The subtitle bar: its widest, and what it keeps free beside the thumbs.
const BAR_WIDTH := 747.0
const BAR_GAP := 10.0
## Middle of the prompt, below the reticle.
const PROMPT_BELOW := 57.0

## Something in reach can be used now.
var can_use := false

var _saved_fade: Tween
var _had_crosshair := true
var _had_touch := false

@onready var _player: Player = owner
@onready var touch: TouchControls = $Touch
@onready var satchel: Satchel = $Satchel
@onready var goal: GoalLine = $Goal
@onready var squad: SquadHud = $Squad
@onready var _vitals: Control = $Vitals
@onready var _prompt: Control = $Prompt
@onready var _prompt_text: Label = $Prompt/Row/Text
@onready var _prompt_need: Label = $Prompt/Row/Need
@onready var _message: Label = $Message
@onready var _readout: Label = $Readout
@onready var _crosshair: Reticle = $Crosshair
@onready var _black: ColorRect = $Black
@onready var _saved: Label = $Saved
@onready var _timer: Timer = $MessageTimer


func _ready() -> void:
	_timer.timeout.connect(func() -> void: _write("", MESSAGE_SIZE))
	var is_test: bool = ProjectSettings.get_setting("application/config/test_build", 0) > 0
	set_process(is_test)
	_readout.visible = is_test


## Only in a test build: the numbers in the corner.
func _process(_delta: float) -> void:
	var at := _player.global_position
	var ahead := _player.distance_ahead()
	_readout.text = "%s   X %.1f  Z %.1f\n%d FPS   %d%%   ahead %s%s" % [
		room_at(at), at.x, at.z, Engine.get_frames_per_second(), roundi(get_tree().root.scaling_3d_scale * 100.0),
		"%.2f m" % ahead if ahead >= 0.0 else "-", _line_now() if Network.in_match() else ""]


func _line_now() -> String:
	var line := Network.it.line()
	return "   ping %d%s" % [Network.it.slowest(), "   new lines %d" % line.renewals if line and line.renewals else ""]


## What he looks at, and the item it takes, if any. Marks that item, or says that it is missing.
func show_target(text: String, item: String, carried: bool) -> void:
	can_use = text != ""
	_crosshair.open = can_use
	satchel.wanted = item if can_use and carried else ""
	show_prompt(text, "[%s REQUIRED]" % Items.info(item).name if can_use and item and not carried else "")


func show_prompt(text: String, need := "") -> void:
	_prompt.visible = text != ""
	if _prompt_text.text == text.to_upper() and _prompt_need.text == need.to_upper():
		return
	_prompt_text.text = text.to_upper()
	_prompt_need.text = need.to_upper()
	_prompt_need.visible = need != ""
	# Back to the middle: a container only ever grows by itself.
	_prompt.reset_size()
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_prompt.position.y += PROMPT_BELOW


func show_message(text: String) -> void:
	_write(text, MESSAGE_SIZE)


## Nothing to read right now.
func is_silent() -> bool:
	return not _message.visible


## Something a person says. The settings can hide it or change its size.
func show_subtitle(text: String) -> void:
	if not Settings.value("subtitles"):
		return
	_write(text, Settings.subtitle_size(MESSAGE_SIZE))


## The bar is as wide as its text, but stays between the thumbs. Longer text takes more lines, upward.
func _write(text: String, font_size: int) -> void:
	_message.text = text
	_message.visible = text != ""
	_message.add_theme_font_size_override("font_size", font_size)
	var margins := _message.get_theme_stylebox("normal").get_minimum_size().x
	var width := _message.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	width = minf(ceilf(width) + margins + 2.0, minf(BAR_WIDTH, touch.room_between_thumbs() - 2.0 * BAR_GAP))
	_message.offset_left = -width / 2.0
	_message.offset_right = width / 2.0
	if text:
		_timer.start()


## At a puzzle only messages stay.
func show_working(on: bool) -> void:
	if on:
		show_target("", "", false)
		_had_crosshair = _crosshair.visible
		_had_touch = touch.visible
		touch.let_go()
		touch.switch_on(false)
		_write("", MESSAGE_SIZE)
	else:
		touch.switch_on(_had_touch)
	_crosshair.visible = _had_crosshair and not on
	for part: Control in [satchel, _vitals, goal, squad]:
		part.visible = not on
	_readout.visible = is_processing() and not on


func show_saved(worked: bool) -> void:
	_saved.text = "GAME SAVED" if worked else "COULD NOT SAVE"
	_saved.position.y = goal.get_rect().end.y + 6.0
	_saved.modulate.a = 1.0
	if _saved_fade:
		_saved_fade.kill()
	_saved_fade = create_tween()
	_saved_fade.tween_interval(2.5)
	_saved_fade.tween_property(_saved, "modulate:a", 0.0, 0.6)


func show_crosshair(shown: bool) -> void:
	_crosshair.visible = shown


func show_black(shown: bool) -> void:
	_black.visible = shown


static func room_at(at: Vector3) -> String:
	var rooms: Dictionary = GameSession.building.get("rooms", ROOMS)
	for room: String in rooms:
		if rooms[room].has_point(at):
			return room
	return "OUTSIDE"
