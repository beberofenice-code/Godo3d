class_name CrabenMirror
extends Node3D
## A mirror on a wall. Its glass looks along its own +Z. What stands on its layer only shows in here: Harry himself, and
## Fiona, where Dr. Clara stands. It costs a second picture of the room, so it is only drawn from near.

const LAYER := 1 << 18
## Not seen in it: the living and the dead who are not what they look like.
const HIDES := 4
const PICTURE := Vector2i(260, 390)
const FAR := 14.0
const SEEN_FROM := 5.5
const GLASS := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D room : source_color, filter_linear;
uniform float shows = 0.0;
void fragment() {
	vec2 at = vec2(1.0 - UV.x, UV.y);
	vec3 seen = texture(room, at).rgb * vec3(0.80, 0.88, 0.86);
	vec2 off = min(UV, 1.0 - UV);
	float worn = smoothstep(0.0, 0.12, min(off.x, off.y) + 0.03 * sin(UV.y * 31.0) * sin(UV.x * 17.0));
	ALBEDO = mix(vec3(0.020, 0.026, 0.028), seen, shows * mix(0.35, 1.0, worn));
}
"""

@export var player: Player
@export var size := Vector2(0.84, 1.26)
## Somebody is to be seen in it.
var is_on := false:
	set(value):
		is_on = value
		if not value:
			_show(false)

var _shows := false
var _view := SubViewport.new()
var _eye := Camera3D.new()
var _paint := ShaderMaterial.new()


func _ready() -> void:
	_view.size = PICTURE
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# Not 0: whatever the flashlight falls on would be left out.
	_view.positional_shadow_atlas_size = 256
	_view.msaa_3d = Viewport.MSAA_DISABLED
	_view.name = "View"
	add_child(_view)
	_eye.cull_mask = 0xFFFFF & ~HIDES & ~SurvivorBody.OWN_LAYER
	_eye.name = "Eye"
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color.BLACK
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.5, 0.58, 0.68)
	air.ambient_light_energy = 0.06
	_eye.environment = air
	_view.add_child(_eye)
	var glass := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = size
	glass.mesh = pane
	glass.name = "Glass"
	_paint.shader = Shader.new()
	_paint.shader.code = GLASS
	_paint.set_shader_parameter("room", _view.get_texture())
	glass.material_override = _paint
	glass.position.z = 0.012
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Not in itself.
	glass.layers = HIDES
	add_child(glass)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("3b2415")
	wood.roughness = 0.7
	for bar: Array in [[Vector3(0, size.y / 2.0 + 0.03, 0), Vector3(size.x + 0.12, 0.06, 0.045)], [Vector3(0, -size.y / 2.0 - 0.03, 0), Vector3(size.x + 0.12, 0.06, 0.045)],
			[Vector3(size.x / 2.0 + 0.03, 0, 0), Vector3(0.06, size.y, 0.045)], [Vector3(-size.x / 2.0 - 0.03, 0, 0), Vector3(0.06, size.y, 0.045)]]:
		var piece := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = bar[1]
		box.material = wood
		piece.mesh = box
		piece.position = bar[0]
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.layers = HIDES
		add_child(piece)


func _process(_delta: float) -> void:
	if not is_on:
		return
	var from := get_viewport().get_camera_3d()
	var at := to_local(from.global_position) if from else Vector3.ZERO
	var near := from != null and at.z > 0.12 and at.length() < SEEN_FROM and (-from.global_basis.z).dot(global_position - from.global_position) > 0.0
	if near != _shows:
		_show(near)
	if not near:
		return
	# From behind the wall, straight out of it, and only through the glass.
	_eye.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(at.x, at.y, -at.z))
	_eye.set_frustum(size.y, Vector2(at.x, -at.y), at.z, at.z + FAR)


func _show(on: bool) -> void:
	_shows = on
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	_paint.set_shader_parameter("shows", 1.0 if on else 0.0)
	# His own body is not drawn before his eyes, but he does see himself in here.
	if player and player.is_inside_tree():
		player.body.set_layer(LAYER if on else SurvivorBody.OWN_LAYER)
		player.body.set_seen(on)


func shows() -> bool:
	return _shows


func _exit_tree() -> void:
	is_on = false
