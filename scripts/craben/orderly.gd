class_name Orderly
extends Sleepless
## A strong one, sheet 08_fighting: a hospital bed has grown to his front, and nothing gets through it. The light sits in his
## back. He turns slowly, and the paddles hold him, see scripts/craben/icu.gd.

const BLOCKS := "The bed stops everything. Get behind him."
## Nothing from before him gets through, up to so far to the side.
const FRONT := deg_to_rad(100.0)

static var _told := false

@onready var _clang: AudioStreamPlayer3D = $Clang


func _init() -> void:
	super()
	walk_speed = 1.1
	search_speed = 1.5
	hunt_speed = 2.15
	walk_pace = 1.32
	hunt_pace = 1.92
	hunts_above = 1.7
	turns = 1.5
	broad = true
	reach = 1.9
	comes_close = 1.2
	life = 12.0
	blow_start = 0.78
	blow_end = 1.08
	blow_reach = 2.0
	blow_wide = 0.8
	light_at = Vector3(0, 0.036, -0.225)
	light_wide = 0.36
	reels = 0.5
	eyes = 1.9
	lies = 1.9
	length = 2.4
	cry = preload("res://assets/characters/orderly/sounds/hurt.wav")


func _ready() -> void:
	super()
	_told = false


func hits_home(from: Vector3, ahead: Vector3) -> bool:
	return _from_behind(from) and (middle() - from - ahead * maxf((middle() - from).dot(ahead), 0.0)).length() < light_wide


func _from_behind(from: Vector3) -> bool:
	var to := (from - global_position) * Vector3(1, 0, 1)
	return to.length() > 0.05 and (-global_basis.z).angle_to(to) > FRONT


func hurt(much: float, from: Vector3) -> bool:
	if not can_be_hurt():
		return false
	if _from_behind(from):
		return super(much, from)
	_clang.pitch_scale = randf_range(0.9, 1.1)
	_clang.play()
	if drinks and puppet:
		SharedHunters.it.pass_on(self, "hear", [player.global_position, 100.0])
	elif drinks:
		_last_known = player.global_position
		_enter(State.HUNT)
	if not _told:
		_told = true
		player.hud.show_message(BLOCKS)
	return false


func first_hit() -> String:
	return "That hurt him! Stay behind him."


## His back is where the light shines from.
func _place_parts(delta: float) -> void:
	super(delta)
	var place := _light_place()
	_light.global_position = place * Vector3(0, 0, -0.16)
	_halo.global_position = place * Vector3(0, 0, -0.05)


## On his face.
func _room_behind() -> float:
	return 0.0
