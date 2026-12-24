class_name PewBarricade
extends CrawlGap
## The three pews stacked behind the doors of the chapel, sheets 13 and characters/04: "smashes wooden barricades".
##
## The stalker hacks at them when it has hunted him in here, a few blows each time (scripts/stalker.gd, State.SMASH). They
## tilt and splinter, and the last blow bursts them. Then the way in is open for both of them, for good.

## So many blows they take, and so many it gets done each time.
const BLOWS := 9
const EACH_TIME := 3

const SHAKES := 0.4
const FLIES := 0.8
const CHIPS_EACH := 7
const GRAVITY := 9.8
## A pew is so many pieces in Oak and in OakEdges, one pew after the other.
const PEWS := 3
## Longer than this, in m, a piece breaks in two.
const BREAKS_AT := 1.5
## Where the wall with the doors is, seen from the middle of the stack, and half the width of the doors.
const DOOR_WALL := -0.5
const DOOR_HALF := 0.95
## So far from the middle the high piles begin.
const WAY_IN := 1.0

@export var hit_sound: AudioStream
@export var break_sound: AudioStream

var blows := 0
var is_broken: bool:
	get:
		return blows >= BLOWS

## Each piece as it was built, and in the burst where it comes from and where it ends up.
var _built: Dictionary[MultiMeshInstance3D, Array] = {}
var _from: Dictionary[MultiMeshInstance3D, Array] = {}
var _to: Dictionary[MultiMeshInstance3D, Array] = {}
var _chips: Array[Dictionary] = []
var _since := INF

@onready var _collision: CollisionShape3D = $Collision
@onready var _smash: AudioStreamPlayer3D = $Smash
@onready var _wood: Array[MultiMeshInstance3D] = [$Oak, $OakEdges]
@onready var _bedding: Array[MultiMeshInstance3D] = [$Rolls0, $Rolls1, $Rolls2, $Cords]
@onready var _splinters: MultiMeshInstance3D = $Chips


func _ready() -> void:
	for part: MultiMeshInstance3D in _wood + _bedding:
		# The one in the file stays as it is, for the next time the level starts.
		part.multimesh = part.multimesh.duplicate()
		var pieces := []
		for i in part.multimesh.instance_count:
			pieces.append(part.multimesh.get_instance_transform(i))
		_built[part] = pieces
	_splinters.multimesh = _splinters.multimesh.duplicate()
	_splinters.multimesh.instance_count = BLOWS * CHIPS_EACH
	_splinters.multimesh.visible_instance_count = 0
	set_process(false)


func save_state() -> Dictionary:
	return {"blows": blows}


func load_state(state: Dictionary) -> void:
	blows = 0
	_chips.clear()
	for i in int(state.get("blows", 0)):
		blows += 1
		_throw_chips()
	_since = INF
	if is_broken:
		_fall_apart()
	_show()


## In co-op the stalker hacks at them on another phone.
func take_state(state: Dictionary) -> void:
	while blows < int(state.blows):
		hit()


func get_prompt(player: Player) -> String:
	return "" if is_broken else super(player)


func interact(player: Player) -> void:
	if not is_broken:
		super(player)


## One blow with the blade.
func hit() -> void:
	if is_broken:
		return
	if is_broken_next():
		_fall_apart()
	blows += 1
	_throw_chips()
	_since = 0.0
	_smash.stream = break_sound if is_broken else hit_sound
	_smash.pitch_scale = randf_range(0.94, 1.06)
	_smash.play()
	set_process(true)


func is_broken_next() -> bool:
	return blows == BLOWS - 1


func _process(delta: float) -> void:
	_since += delta
	_show()
	if _since > 2.0:
		set_process(false)


func _show() -> void:
	for i in _chips.size():
		var chip := _chips[i]
		# Those of the last blow are still on their way.
		var time: float = minf(_since if i >= _chips.size() - CHIPS_EACH else INF, chip.lands)
		var at: Vector3 = chip.at + chip.way * time + Vector3.DOWN * GRAVITY / 2.0 * time * time
		_splinters.multimesh.set_instance_transform(i, Transform3D(Basis(chip.axis, chip.spin * (1.0 - time / chip.lands)) * (chip.lies as Basis), at))
	_splinters.multimesh.visible_instance_count = _chips.size()
	if is_broken:
		_show_burst()
		return
	var shake := sin(_since * 46.0) * 0.045 * maxf(0.0, 1.0 - _since / SHAKES)
	for part in _wood:
		var each := part.multimesh.instance_count / PEWS
		for i in part.multimesh.instance_count:
			part.multimesh.set_instance_transform(i, _tilt(i / each, shake) * (_built[part][i] as Transform3D))


## How far a pew has been knocked out of its place.
func _tilt(pew: int, shake := 0.0) -> Transform3D:
	var times := (blows + PEWS - 1 - pew) / PEWS
	var side := -1.0 if pew % 2 else 1.0
	var middle := Vector3(0.0, 0.5 + 0.45 * pew, 0.0)
	var turn := Basis(Vector3.UP, side * deg_to_rad(2.4) * times) * Basis(Vector3.BACK, side * deg_to_rad(1.7) * times)
	return Transform3D(turn, middle - turn * middle + Vector3(0.0, 0.0, 0.05 * times + shake))


func _throw_chips() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1988 + blows
	for i in CHIPS_EACH:
		var at := Vector3(dice.randf_range(-0.8, 0.8), dice.randf_range(0.7, 1.7), dice.randf_range(-0.1, 0.4))
		# Most of them into the chapel.
		var way := Vector3(dice.randf_range(-1.6, 1.6), dice.randf_range(0.6, 2.4), dice.randf_range(1.2, 4.2) if i % 4 else dice.randf_range(-2.4, -1.0))
		var lands := (way.y + sqrt(way.y * way.y + 2.0 * GRAVITY * (at.y - 0.012))) / GRAVITY
		_chips.append({
			"at": at, "way": way, "lands": lands,
			"axis": Vector3(dice.randf_range(-1, 1), dice.randf_range(-1, 1), 0.3).normalized(), "spin": dice.randf_range(8.0, 20.0),
			"lies": Basis(Vector3.UP, dice.randf_range(0.0, TAU)) * Basis.from_scale(Vector3(dice.randf_range(0.12, 0.34), 0.012, dice.randf_range(0.02, 0.05))),
		})


# ---------------------------------------------------------------- the end of it

## Cuts the long pieces in two and finds a place for each on the floor: the long ones left and right of the way in.
func _fall_apart() -> void:
	_collision.set_deferred("disabled", true)
	var dice := RandomNumberGenerator.new()
	dice.seed = 88
	var piled := {-1.0: 0, 1.0: 0}
	for part in _wood:
		var each := (_built[part] as Array).size() / PEWS
		var from := []
		var to := []
		for i in (_built[part] as Array).size():
			var whole: Transform3D = _tilt(i / each) * (_built[part][i] as Transform3D)
			for piece: Transform3D in _in_two(whole, dice.randf_range(0.36, 0.64)):
				from.append(piece)
				to.append(_place_for(piece, dice, piled))
		_from[part] = from
		_to[part] = to
		part.multimesh.instance_count = from.size()
	for part in _bedding:
		_from[part] = _built[part]
		_to[part] = (_built[part] as Array).map(func(roll: Transform3D) -> Transform3D: return roll.translated(Vector3(0.75 * signf(roll.origin.x), 0.0, 0.12)))


func _in_two(whole: Transform3D, cut: float) -> Array[Transform3D]:
	if whole.basis.x.length() < BREAKS_AT:
		return [whole]
	var parts: Array[Transform3D] = []
	for piece: Vector2 in [Vector2(cut, (cut - 1.0) / 2.0), Vector2(1.0 - cut, cut / 2.0)]:
		parts.append(Transform3D(Basis(whole.basis.x * piece.x, whole.basis.y, whole.basis.z), whole.origin + whole.basis.x * piece.y))
	return parts


func _place_for(piece: Transform3D, dice: RandomNumberGenerator, piled: Dictionary) -> Transform3D:
	var size := piece.basis.get_scale().abs()
	var least := size[size.min_axis_index()]
	var longest := size[size.max_axis_index()]
	var side := 1.0 if piece.origin.x >= 0.0 else -1.0
	var at: Vector3
	var turn: float
	var lean := 0.0
	if longest > 0.8:
		turn = dice.randf_range(-0.5, 0.5)
		# Half as long as it is to the side. Nothing of it lies in the way in.
		var half := 0.5 * (longest * cos(turn) + size[3 - size.min_axis_index() - size.max_axis_index()] * absf(sin(turn)))
		at = Vector3(side * (WAY_IN + half + dice.randf_range(0.0, 0.6)), 0.0, dice.randf_range(0.0, 1.1))
		if size[3 - size.min_axis_index() - size.max_axis_index()] > 0.2:
			# Boards lie on top of each other.
			at.y = 0.05 + 0.05 * piled[side]
			lean = dice.randf_range(-0.09, 0.09)
			piled[side] += 1
		else:
			at.y = least / 2.0 + 0.004
	else:
		at = Vector3(side * dice.randf_range(0.2, 3.2), least / 2.0 + 0.004, dice.randf_range(-1.7, 1.5))
		if at.z < DOOR_WALL:
			at.x = side * dice.randf_range(0.1, DOOR_HALF)
		elif longest > 0.3 and size[3 - size.min_axis_index() - size.max_axis_index()] > 0.2:
			at.x = side * dice.randf_range(1.5, 3.2)
			at.z = dice.randf_range(0.0, 1.4)
		turn = dice.randf_range(0.0, PI)
	# Its thinnest side up, its longest side along the floor.
	var up := size.min_axis_index()
	var along := size.max_axis_index()
	if along == up:
		along = (up + 1) % 3
	var lies := Basis(Vector3.UP, turn) * Basis(Vector3.BACK, lean)
	var basis := Basis()
	basis[up] = lies.y
	basis[along] = lies.x
	var third := 3 - up - along
	basis[third] = basis[(third + 1) % 3].cross(basis[(third + 2) % 3])
	return Transform3D(basis * Basis.from_scale(size), at)


func _show_burst() -> void:
	for part: MultiMeshInstance3D in _from:
		var pieces: Array = _from[part]
		for i in pieces.size():
			var from: Transform3D = pieces[i]
			var to: Transform3D = _to[part][i]
			var gone := clampf(_since / (FLIES + 0.35 * fmod(i * 0.618, 1.0)), 0.0, 1.0)
			if gone >= 1.0:
				part.multimesh.set_instance_transform(i, to)
				continue
			var at := from.origin.lerp(to.origin, 1.0 - pow(1.0 - gone, 1.6))
			if part in _wood:
				at.y = lerpf(from.origin.y, to.origin.y, gone * gone) + 0.9 * gone * (1.0 - gone)
			var turn := from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), gone)
			var spun := Basis(Vector3(1.0, 0.0, 0.4).normalized(), sin(gone * PI) * (1.5 if part in _wood else 0.0)) * Basis(turn)
			part.multimesh.set_instance_transform(i, Transform3D(spun * Basis.from_scale(from.basis.get_scale().abs()), at))
