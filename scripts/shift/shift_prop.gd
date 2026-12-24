class_name ShiftProp
extends RefCounted
## Builds the few things that are only there in a quarantine shift. They are made when the shift starts, so the hospital of
## the solo game carries nothing of them.

const STEEL := Color("6b747c")
const DARK := Color("1d2328")
const RED := Color("d93829")
const GREEN := Color("4ca67a")
const AMBER := Color("d99b38")
const CREAM := Color("cfc6ac")
const FONT := preload("res://assets/menu/fonts/barlow_condensed_600.woff2")

static var _paints: Dictionary[Color, StandardMaterial3D] = {}


static func paint(color: Color) -> StandardMaterial3D:
	if not _paints.has(color):
		var one := StandardMaterial3D.new()
		one.albedo_color = color
		one.roughness = 0.75
		_paints[color] = one
	return _paints[color]


static func shape(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color, layer: int) -> MeshInstance3D:
	var one := MeshInstance3D.new()
	one.mesh = mesh
	one.position = at
	one.material_override = paint(color)
	one.layers = layer
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(one)
	return one


static func box(parent: Node3D, size: Vector3, at: Vector3, color: Color, layer: int) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return shape(parent, mesh, at, color, layer)


## Lies along Z.
static func disc(parent: Node3D, radius: float, thick: float, at: Vector3, color: Color, layer: int) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = thick
	mesh.radial_segments = 20
	mesh.rings = 1
	var one := shape(parent, mesh, at, color, layer)
	one.rotation.x = PI / 2.0
	return one


static func text(parent: Node3D, words: String, at: Vector3, size: int, color: Color, layer: int) -> Label3D:
	var one := Label3D.new()
	one.text = words
	one.font = FONT
	one.font_size = size
	one.pixel_size = 0.001
	one.outline_size = 0
	one.modulate = color
	one.shaded = true
	one.double_sided = false
	one.position = at
	one.layers = layer
	parent.add_child(one)
	return one


## A small light that shows a state. It needs no real lamp.
static func bulb(parent: Node3D, at: Vector3, layer: int) -> MeshInstance3D:
	var one := box(parent, Vector3(0.035, 0.035, 0.02), at, RED, layer)
	one.material_override = StandardMaterial3D.new()
	light_up(one, RED)
	return one


static func light_up(one: MeshInstance3D, color: Color) -> void:
	var glass: StandardMaterial3D = one.material_override
	glass.albedo_color = color
	glass.emission_enabled = true
	glass.emission = color
	glass.emission_energy_multiplier = 0.55


static func solid(body: CollisionObject3D, size: Vector3, at := Vector3.ZERO) -> CollisionShape3D:
	var one := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = size
	one.shape = form
	one.position = at
	body.add_child(one)
	return one


static func sound(parent: Node3D, file: String, volume_db := 0.0, reach := 24.0) -> AudioStreamPlayer3D:
	var one := AudioStreamPlayer3D.new()
	one.stream = load("res://assets/sounds/%s.wav" % file)
	one.volume_db = volume_db
	one.max_distance = reach
	parent.add_child(one)
	return one


## A chain from one place to another, as one mesh.
static func chain(parent: Node3D, from: Vector3, to: Vector3, layer: int) -> void:
	var link := TorusMesh.new()
	link.inner_radius = 0.016
	link.outer_radius = 0.034
	link.rings = 8
	link.ring_segments = 4
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = link
	var along := (to - from).normalized()
	many.instance_count = int(from.distance_to(to) / 0.048)
	var side := along.cross(Vector3.BACK).normalized()
	for i in many.instance_count:
		var up := side if i % 2 else along.cross(side)
		var middle := from.lerp(to, (i + 0.5) / many.instance_count)
		many.set_instance_transform(i, Transform3D(Basis(along * 1.25, up, along.cross(up)), middle))
	var one := MultiMeshInstance3D.new()
	one.multimesh = many
	one.material_override = paint(Color("8a8f94"))
	one.layers = layer
	parent.add_child(one)
