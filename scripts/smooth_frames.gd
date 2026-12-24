class_name SmoothFrames
extends Node
## Keeps the picture moving: when a phone cannot keep up, the hospital is drawn at fewer dots, a step at a time. The
## writing on the screen stays sharp. It never goes above the RESOLUTION setting.

const STEP := 0.1
const LOWEST := 0.5
## How long it watches before it decides, in s, and how long it leaves a step alone that was too much last time.
const WATCH := 1.5
const PATIENCE := 12.0
const LONG_PATIENCE := 90.0
## Under this share of the wanted frames it is too slow, over the other there may be room.
const SLOW := 0.88
const FINE := 0.97
## A step down that brings less than this was no use: something else is slow.
const WORTH := 1.04

@export var on_phones_only := true

var scale := 1.0

var _time := 0.0
var _frames := 0
var _fine_for := 0.0
var _wait := PATIENCE
var _before := 0.0
## Fewer dots do not help here. Asked again after a while.
var _useless_for := 0.0


func _ready() -> void:
	add_to_group("settings")
	apply_settings()
	set_process(not on_phones_only or OS.has_feature("mobile"))


func _exit_tree() -> void:
	get_tree().root.scaling_3d_scale = Settings.value("scale")


func apply_settings() -> void:
	_use(Settings.value("scale"))
	_before = 0.0
	_useless_for = 0.0


func _process(delta: float) -> void:
	# The one long frame after loading or a call says nothing, nor do the short ones at the security desk.
	if delta > 0.5 or get_tree().root.disable_3d:
		_time = 0.0
		_frames = 0
		return
	_time += delta
	_frames += 1
	if _time >= WATCH:
		judge(_frames / _time, _time)
		_time = 0.0
		_frames = 0


## What to do after so many frames per second for so long.
func judge(fps: float, passed: float) -> void:
	var wanted: float = Settings.value("fps")
	_useless_for = maxf(0.0, _useless_for - passed)
	if _before > 0.0:
		if fps < _before * WORTH:
			_use(scale + STEP)
			_useless_for = LONG_PATIENCE
		_before = 0.0
	elif fps < wanted * SLOW:
		if _fine_for < 0.0:
			# The step up was too much.
			_wait = LONG_PATIENCE
		_fine_for = 0.0
		if scale > LOWEST + 0.001 and _useless_for == 0.0:
			_before = fps
			_use(scale - STEP)
	elif fps > wanted * FINE and scale < Settings.value("scale") - 0.001:
		_fine_for = maxf(0.0, _fine_for) + passed
		if _fine_for >= _wait:
			_wait = PATIENCE
			_use(scale + STEP)
			_fine_for = -1.0
	else:
		_fine_for = 0.0


func _use(wanted: float) -> void:
	var most: float = Settings.value("scale")
	scale = clampf(snappedf(wanted, 0.01), minf(LOWEST, most), most)
	get_tree().root.scaling_3d_scale = scale
