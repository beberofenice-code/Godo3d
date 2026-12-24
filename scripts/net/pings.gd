class_name Pings
extends Node
## Co-op, sheet docs/sketches/ui/06: PING marks what is straight ahead for the whole squad, at most 25 m away. A second tap
## at once turns it into a threat. Everybody has one mark at a time, and it stays for 6 s. Drawn by scripts/ui/squad_hud.gd.

const REACHES := 25.0
const DOUBLE := 0.25
const STAYS := 6.0
## So many ms must lie between two marks of the same player. A threat overrules his last one at once.
const NOT_BEFORE := 500

const ORDERS := ["place"]

static var it: Pings

@export var player: Player

## peer id -> {"at", "text", "threat", "since" in ms}
var marks := {}

var _tapped := -1000
## Where the first tap went, for the second.
var _aim := {}

@onready var _here: AudioStreamPlayer = $Here
@onready var _threat: AudioStreamPlayer = $Threat


func _enter_tree() -> void:
	it = self


func _exit_tree() -> void:
	if it == self:
		it = null


func _ready() -> void:
	set_physics_process(Network.in_match())


func _physics_process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	for id: int in marks.keys():
		if now - marks[id].since > STAYS * 1000.0 or not GameSession.players.has(id):
			marks.erase(id)
	if Input.is_action_just_pressed("ping") and not player.is_down() and player.puzzle == null:
		if now - _tapped < DOUBLE * 1000.0 and _aim:
			SharedWorld.order(self, "place", [Network.it.my_id(), _aim.at, "", true])
			_tapped = -1000
		else:
			_aim = _look_ahead()
			if _aim:
				SharedWorld.order(self, "place", [Network.it.my_id(), _aim.at, _aim.text, _aim.threat])
			_tapped = now


## What the eyes point at: {"at", "text", "threat"}. Empty when there is nothing within reach.
func _look_ahead() -> Dictionary:
	var eyes := player.get_viewport().get_camera_3d()
	var from := eyes.global_position
	var ask := PhysicsRayQueryParameters3D.create(from, from - eyes.global_basis.z * REACHES, 0xFFFFFFFF, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(ask)
	if hit.is_empty():
		return {}
	var node := hit.collider as Node
	while node and node != owner:
		if node is Hunter:
			return {"at": hit.position, "text": "", "threat": true}
		if node is Pickup:
			return {"at": hit.position, "text": Items.info(node.item).name, "threat": false}
		if node is DoubleDoor or node is SwingDoor or node is Gate or node is CellDoor or node is OneWayDoor:
			return {"at": hit.position, "text": "DOOR", "threat": false}
		node = node.get_parent()
	return {"at": hit.position, "text": "HERE", "threat": false}


## On all phones, in the order of the host. So all throw away the same ones that come too fast.
func place(id: int, at: Vector3, text: String, threat: bool) -> void:
	var now := Time.get_ticks_msec()
	var old: Dictionary = marks.get(id, {})
	if not at.is_finite() or old and not (threat and not old.threat) and now - old.since < NOT_BEFORE:
		return
	marks[id] = {"at": at, "text": text.left(24).to_upper(), "threat": threat, "since": now}
	(_threat if threat else _here).play()
	if threat:
		Settings.buzz(80)
