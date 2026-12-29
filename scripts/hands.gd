class_name Hands
extends Node3D
## His own two hands before his eyes, part B of docs/sketches/characters/01_char_lukas.svg, and what he holds in the right
## one. They swing with his steps, reach for what he uses, stab and throw. Only he sees them: teammates see his whole body.
## tools/build_hands.gd builds the meshes.

const OPEN := preload("res://assets/models/hand_open.res")
const GRIP := preload("res://assets/models/hand_grip.res")
const WATCH := preload("res://assets/models/hand_watch.res")
const LOOK := preload("res://assets/hands.gdshader")

## Where the right hand is before his eyes, in m, and how it is turned, in degrees. The left one is the same the other way round.
const POSES := {
	"walk": [Vector3(0.215, -0.275, -0.40), Vector3(24, 14, -34)],
	"low": [Vector3(0.235, -0.255, -0.38), Vector3(30, 20, -44)],
	"run": [Vector3(0.200, -0.235, -0.38), Vector3(48, 22, -62)],
	"armed": [Vector3(0.205, -0.225, -0.42), Vector3(28, 16, -72)],
	"haul": [Vector3(0.200, -0.300, -0.50), Vector3(16, 6, -58)],
	"gun": [Vector3(0.115, -0.150, -0.44), Vector3(3, 3, -88)],
	"shotgun": [Vector3(0.110, -0.165, -0.40), Vector3(4, 4, -88)],
	"stormglass": [Vector3(0.190, -0.275, -0.36), Vector3(5, 13, -86)],
	"aim": [Vector3(0.250, -0.060, -0.33), Vector3(62, 6, -52)],
}
## The other one, under the barrel of something long.
const UNDER := {"stormglass": [Vector3(-0.055, -0.235, -0.58), Vector3(14, 34, -60)]}
## Raised to his eye: the ring of the Stormglass, or the barrel, is in the middle of the view.
const SCOPED := {
	"revolver": [Vector3(0.024, -0.124, -0.46), Vector3(0, 0, -90)],
	"shotgun": [Vector3(0.024, -0.118, -0.34), Vector3(0, 0, -90)],
	"stormglass": [Vector3(0.024, -0.232, -0.137), Vector3(0, 0, -90)],
}
const SCOPED_UNDER := {"stormglass": [Vector3(0.045, -0.205, -0.40), Vector3(10, 22, -62)]}
## What the right hand does: at so many seconds, moved and turned by so much.
const MOVES := {
	"stab": [[0.0, Vector3.ZERO, Vector3.ZERO], [0.06, Vector3(0.04, 0.03, 0.08), Vector3(14, -6, 0)], [0.15, Vector3(-0.15, 0.12, -0.26), Vector3(-4, 10, 20)],
			[0.24, Vector3(-0.16, 0.10, -0.25), Vector3(-8, 12, 24)], [0.52, Vector3.ZERO, Vector3.ZERO]],
	"swing": [[0.0, Vector3.ZERO, Vector3.ZERO], [0.17, Vector3(0.10, 0.15, 0.04), Vector3(26, -30, -26)], [0.29, Vector3(-0.18, 0.10, -0.18), Vector3(2, 24, 44)],
			[0.40, Vector3(-0.30, -0.06, -0.10), Vector3(-6, 40, 70)], [0.80, Vector3.ZERO, Vector3.ZERO]],
	"throw": [[0.0, Vector3.ZERO, Vector3.ZERO], [0.11, Vector3(0.05, 0.19, 0.16), Vector3(30, 0, 0)], [0.21, Vector3(-0.08, 0.13, -0.24), Vector3(-30, 6, 16)],
			[0.55, Vector3.ZERO, Vector3.ZERO]],
	"reach": [[0.0, Vector3.ZERO, Vector3.ZERO], [0.15, Vector3(-0.08, 0.13, -0.20), Vector3(-8, 6, 14)], [0.24, Vector3(-0.08, 0.13, -0.20), Vector3(-8, 6, 14)],
			[0.50, Vector3.ZERO, Vector3.ZERO]],
	"shoot": [[0.0, Vector3.ZERO, Vector3.ZERO], [0.05, Vector3(0.0, 0.045, 0.06), Vector3(24, 0, 0)], [0.40, Vector3.ZERO, Vector3.ZERO]],
	"load": [[0.0, Vector3(0.0, 0.045, 0.06), Vector3(24, 0, 0)], [0.35, Vector3(-0.04, -0.09, 0.05), Vector3(38, 26, 20)], [1.65, Vector3(-0.04, -0.08, 0.05), Vector3(34, 26, 24)],
			[2.0, Vector3.ZERO, Vector3.ZERO]],
	"buzz": [[0.0, Vector3.ZERO, Vector3.ZERO], [0.03, Vector3(0.0, 0.006, 0.030), Vector3(3.0, 0, 0)], [0.15, Vector3.ZERO, Vector3.ZERO]],
	"boom": [[0.0, Vector3.ZERO, Vector3.ZERO], [0.05, Vector3(0.0, 0.035, 0.11), Vector3(13, 0, 0)], [0.55, Vector3.ZERO, Vector3.ZERO]],
	"cell": [[0.0, Vector3.ZERO, Vector3.ZERO], [0.30, Vector3(-0.09, 0.075, -0.02), Vector3(12, 14, 24)], [1.30, Vector3(-0.09, 0.075, -0.02), Vector3(12, 14, 24)], [1.38, Vector3(-0.09, 0.095, -0.02), Vector3(15, 14, 24)],
			[1.75, Vector3.ZERO, Vector3.ZERO]],
	"draw": [[0.0, Vector3(0.05, -0.24, 0.08), Vector3(-30, 0, 0)], [0.26, Vector3.ZERO, Vector3.ZERO]],
}
## The thing's grip in his fist: up is where his thumb is.
const IN_FIST := Transform3D(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, -0.024, -0.086))
## It leans forward so far, in rad.
const LEANS := {"axe": 0.62, "knife": 0.62, "pipe": 0.42, "bottle": 0.35, "dish": 0.2}
## The knife and the axe show their side.
const TURNS := {"knife": 0.75, "axe": 0.55}
## He holds the axe higher up, in m.
const HIGHER := {"axe": 0.19}
## To the right, out of his sight, in rad.
const TILTS := {"axe": 0.50}
## Of each survivor.
const SLEEVES := {"lukas": Color("4d5947"), "pedro": Color("3c4f63"), "jose": Color("7d8f8b"), "harry": Color("b5622f"),
		# Short sleeves: that is their arms.
		"erol": Color("92603f"), "kent": Color("a87350")}

## In a throw it leaves his hand after so many s.
const LEAVES_AT := 0.2

const HIDDEN_BELOW := 0.34
const COMES := 5.5
const FOLLOWS := 11.0
## How far they stay behind when he turns, in m for each radian per second, and at the most.
const LAG := 0.012
const LAG_MOST := 0.045
const BRIGHT := 2.6

var _right := Node3D.new()
var _left := Node3D.new()
var _right_hand := MeshInstance3D.new()
var _held := MeshInstance3D.new()
var _material := ShaderMaterial.new()

## What brings a look of its own: kind -> node, see scripts/bagakay/stormglass.gd.
var _own := {}
var _kind := ""
var _aims := false
var _then := Callable()
var _move := ""
var _moved := 0.0
var _shown := 0.0
var _at := Vector3.ZERO
var _turn := Vector3.ZERO
var _left_at := Vector3.ZERO
var _left_turn := Vector3.ZERO
var _lag := Vector2.ZERO
var _faced := Vector2.ZERO
var _fall := 0.0

@onready var _player: Player = owner


func _ready() -> void:
	_material.shader = LOOK
	_material.set_shader_parameter("sleeve", SLEEVES.get(GameSession.character_id(), SLEEVES.lukas))
	var left_hand := MeshInstance3D.new()
	left_hand.mesh = OPEN
	var watch := MeshInstance3D.new()
	watch.mesh = WATCH
	_left.add_child(left_hand)
	_left.add_child(watch)
	_right.add_child(_right_hand)
	_right.add_child(_held)
	for mesh: MeshInstance3D in pieces():
		mesh.material_override = _material
		mesh.layers = SurvivorBody.OWN_LAYER
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_right)
	add_child(_left)
	hold("")
	_at = POSES.walk[0]
	_turn = POSES.walk[1]
	_left_at = _at
	_left_turn = _turn
	visible = false


func pieces() -> Array[MeshInstance3D]:
	return [_left.get_child(0), _left.get_child(1), _right_hand, _held]


## A kind of Arms.KINDS, or empty.
func hold(kind: String) -> void:
	if _right_hand.mesh and kind == _kind:
		return
	_kind = kind
	_right_hand.mesh = GRIP if kind else OPEN
	for title: String in _own:
		_own[title].visible = title == kind
	_held.mesh = Arms.mesh_of(kind) if kind and not _own.has(kind) else null
	var lies := Basis(Vector3.BACK, -TILTS.get(kind, 0.0)) * Basis(Vector3.RIGHT, -LEANS.get(kind, 0.0)) * Basis(Vector3.UP, TURNS.get(kind, 0.0))
	_held.transform = IN_FIST * Transform3D(lies, lies * Vector3(0, -HIGHER.get(kind, 0.0), 0))
	if kind:
		play("draw")


func bring(kind: String, one: Node3D) -> void:
	_own[kind] = one
	one.transform = IN_FIST
	one.visible = false
	_right.add_child(one)


## then: what happens when it leaves his hand, in a throw.
func play(move: String, then := Callable()) -> void:
	if _then:
		_then.call()
	_then = then
	_move = move
	_moved = 0.0


func aim(on: bool) -> void:
	_aims = on


func is_up() -> bool:
	return _shown > 0.6


func _process(delta: float) -> void:
	var up := _player.view == Player.View.EYES and not _player.frozen
	if _then and (_moved >= LEAVES_AT or _move != "throw"):
		var then := _then
		_then = Callable()
		then.call()
	_shown = move_toward(_shown, 1.0 if up else 0.0, COMES * delta)
	visible = _shown > 0.0 and _player.view == Player.View.EYES
	if not visible:
		_moved += delta
		return
	_material.set_shader_parameter("lit", clampf(_player.flashlight.light_energy / BRIGHT, 0.0, 1.2) if _player.flashlight.visible else 0.0)

	var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	var runs := speed > (_player.walk_speed + _player.run_speed) / 2.0
	var armed := _kind != ""
	var pose: Array = POSES["aim" if _aims else "haul" if _player.hauling else "gun" if _kind == Revolver.KIND else "shotgun" if _kind == Revolver.SHOTGUN else _kind if _own.has(_kind) else "armed" if armed else "run" if runs else "low" if _player.crouched else "walk"]
	var raised := _player.gun.raised if _player.gun and SCOPED.has(_kind) else 0.0
	if _player.gun and _player.gun.is_scoped() and SCOPED.has(_kind):
		pose = SCOPED[_kind]
	var near := 1.0 - exp(-FOLLOWS * (1.0 + raised) * delta)
	_at = _at.lerp(pose[0], near)
	_turn = _turn.lerp(pose[1], near)

	var faces := Vector2(_player.rotation.y, _player.head.rotation.x)
	var turned := Vector2(angle_difference(_faced.x, faces.x), faces.y - _faced.y) / maxf(delta, 0.001)
	_faced = faces
	_lag = _lag.lerp((turned * LAG).limit_length(LAG_MOST), 1.0 - exp(-9.0 * delta))
	_fall = lerpf(_fall, clampf(-_player.velocity.y * 0.016, -0.05, 0.07) if not _player.is_on_floor() else 0.0, 1.0 - exp(-12.0 * delta))

	var calm: float = (1.0 - Settings.value("less_bob")) * (1.0 - 0.92 * raised)
	_lag *= 1.0 - 0.9 * raised
	var stride := _player.stride() * PI
	var sway := _player.sway() * calm
	var both := Vector3(_lag.x, -_lag.y + _fall - HIDDEN_BELOW * (1.0 - smoothstep(0.0, 1.0, _shown)), 0.0)
	# Each arm goes forward with the leg on the other side.
	var pump := sin(stride) * sway * (0.055 if runs else 0.022)
	var lift := absf(cos(stride)) * sway * 0.010
	var breath := sin(Time.get_ticks_msec() / 1000.0 * (4.5 if _player.winded else 1.7)) * (0.006 if _player.winded else 0.0025) * calm
	_right.position = _at + both + Vector3(0, lift + breath + pump * 0.45, -pump)
	_right.rotation_degrees = _turn + Vector3(pump * 130.0, 0, 0)
	var left_pose: Array = UNDER[_kind] if UNDER.has(_kind) and not runs else POSES["haul" if _player.hauling else "run" if runs else "low" if _player.crouched or armed else "walk"]
	if pose == SCOPED.get(_kind) and SCOPED_UNDER.has(_kind):
		left_pose = SCOPED_UNDER[_kind]
	_left_at = _left_at.lerp(left_pose[0] - Vector3(0, 0.035 if armed and not runs and not UNDER.has(_kind) else 0.0, 0), near)
	_left_turn = _left_turn.lerp(left_pose[1], near)
	_left.position = _left_at * Vector3(-1, 1, 1) + both + Vector3(0, lift + breath - pump * 0.45, pump)
	_left.rotation_degrees = Vector3(_left_turn.x - pump * 130.0, -_left_turn.y, -_left_turn.z)
	# Its mirror image.
	_left.scale = Vector3(-1, 1, 1)
	_play(delta)


func _play(delta: float) -> void:
	if _move == "":
		return
	_moved += delta
	var keys: Array = MOVES[_move]
	if _moved >= keys[-1][0]:
		_move = ""
		return
	var k := 1
	while keys[k][0] < _moved:
		k += 1
	var part := smoothstep(0.0, 1.0, inverse_lerp(keys[k - 1][0], keys[k][0], _moved))
	_right.position += (keys[k - 1][1] as Vector3).lerp(keys[k][1], part)
	_right.rotation_degrees += (keys[k - 1][2] as Vector3).lerp(keys[k][2], part)
