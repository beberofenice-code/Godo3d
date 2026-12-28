class_name SquadStage
extends Node3D
## The three pedestals of the squad lobby, side by side in one picture behind the bays. Sheet docs/sketches/ui/05.

const SLOTS := 3
## How much of the height of the picture a survivor may take, and where the floor is, from below.
const TALL := 1.80
const STANDS_AT := 0.125
const FILLS := 0.80

## Of an open slot: the outline of somebody who is not here.
@export var ghost: Material

var _spots: Array[Node3D] = []
## slot -> what stands there: [character_id, is a ghost, his look]
var _shown: Array[Array] = [["", false, []], ["", false, []], ["", false, []]]
var _bodies: Array[SurvivorBody] = [null, null, null]

@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	_spots.append($Spot)
	for i in SLOTS - 1:
		var copy := $Spot.duplicate()
		add_child(copy)
		_spots.append(copy)
	add_to_group("settings")
	apply_settings()


func _process(_delta: float) -> void:
	for slot in SLOTS:
		if _bodies[slot]:
			(_spots[slot].get_node("Beam") as Node3D).global_position = _bodies[slot].lamp_place()


## The middles of the bays, in pixels from the middle of a picture so high.
func fit(middles: PackedFloat32Array, height: float) -> void:
	var meters := TALL / FILLS
	_camera.position.y = meters * (0.5 - STANDS_AT)
	_camera.fov = rad_to_deg(2.0 * atan(meters / 2.0 / _camera.position.z))
	for slot in SLOTS:
		_spots[slot].position.x = middles[slot] / height * meters


func show_survivor(slot: int, character: CharacterData, is_ghost: bool, look := []) -> void:
	var now := [character.character_id, is_ghost, look]
	if _shown[slot] == now:
		return
	_shown[slot] = now
	if _bodies[slot]:
		_bodies[slot].queue_free()
	var body: SurvivorBody = character.body_scene.instantiate()
	_spots[slot].add_child(body)
	body.rotation.y = PI
	body.dress(look)
	body.set_layer(1)
	body.set_lamp(not is_ghost)
	_bodies[slot] = body
	if is_ghost:
		for part: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			# Not material_override: the engine would then miss that his own lamp material is gone when he is freed.
			for surface in part.get_surface_override_material_count():
				part.set_surface_override_material(surface, ghost)
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for light: String in ["Lamp", "ColdCone", "TopLight"]:
		(_spots[slot].get_node(light) as Node3D).visible = not is_ghost
	# Pedro and Jose point their light at whoever looks at the screen.
	(_spots[slot].get_node("Beam") as Node3D).visible = not is_ghost and body.has_shoulder_lamp()


func apply_settings() -> void:
	get_viewport().scaling_3d_scale = Settings.value("scale")
	for spot in _spots:
		(spot.get_node("TopLight") as SpotLight3D).shadow_enabled = Settings.value("shadows")
