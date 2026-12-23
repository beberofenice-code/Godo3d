class_name JoseChain
extends MultiMeshInstance3D
## The chain wound in his left fingers. Each link follows the one before it and drags on the floor.

const LINKS := 40
const LINK_LENGTH := 0.036
const FLOOR_GAP := 0.012
const FALL := 9.8
const DAMPING := 0.90

var _points := PackedVector3Array()
var _before := PackedVector3Array()


func _ready() -> void:
	global_transform = Transform3D.IDENTITY
	multimesh = multimesh.duplicate()
	multimesh.instance_count = LINKS
	for i in LINKS:
		multimesh.set_instance_color(i, Color("8a5230").srgb_to_linear() if i % 3 == 1 else Color("6d767d").srgb_to_linear())


## hand and floor_y are in world space. A jump, such as a reset, lays the chain out again.
func drag(hand: Vector3, floor_y: float, delta: float) -> void:
	if _points.is_empty() or _points[0].distance_to(hand) > 1.0:
		_points.resize(LINKS + 1)
		for i in LINKS + 1:
			_points[i] = hand + Vector3(0.0, -i * LINK_LENGTH, 0.0)
		_before = _points.duplicate()
	_points[0] = hand
	var low := floor_y + FLOOR_GAP
	for i in range(1, LINKS + 1):
		var point := _points[i]
		var speed := (point - _before[i]) * DAMPING
		_before[i] = point
		if point.y <= low + 0.002:
			speed *= 0.3
		point += speed + Vector3.DOWN * FALL * delta * delta
		point = _points[i - 1] + _points[i - 1].direction_to(point) * LINK_LENGTH
		if point.y < low:
			# Keep the link's length along the floor.
			var above := minf(_points[i - 1].y - low, LINK_LENGTH)
			var flat := Vector2(point.x - _points[i - 1].x, point.z - _points[i - 1].z)
			flat = (flat.normalized() if flat.length() > 0.0001 else Vector2.RIGHT) * sqrt(LINK_LENGTH ** 2 - above ** 2)
			point = Vector3(_points[i - 1].x + flat.x, low, _points[i - 1].z + flat.y)
		_points[i] = point
	_place_links()


func _place_links() -> void:
	var side := Vector3.RIGHT
	for i in LINKS:
		var along := (_points[i + 1] - _points[i]).normalized()
		side = side.slide(along)
		side = side.normalized() if side.length() > 0.01 else along.cross(Vector3.FORWARD).normalized()
		var up := side.cross(along)
		# Every other link is turned a quarter. A torus lies in its own XZ plane.
		var link := Basis(side, up, along) if i % 2 else Basis(up, -side, along)
		multimesh.set_instance_transform(i, Transform3D(link * Basis.from_scale(Vector3(0.75, 1.0, 1.35)), (_points[i] + _points[i + 1]) / 2.0))


func lowest() -> float:
	var y := INF
	for point in _points:
		y = minf(y, point.y)
	return y
