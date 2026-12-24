class_name ShiftHandle
extends StaticBody3D
## Something to use in a quarantine shift: a lever, a wheel, a socket. Whoever makes it says what it reads and what it does.

## So long he has to hold. 0: one tap.
var hold := 0.0
## (player) -> what it reads. "" for nothing to do.
var reads: Callable
## (player) -> what stands in the way, or "".
var refuses: Callable
## (player) Once it is done.
var does: Callable

var _held := 0.0
var _by: Player


static func make(parent: Node3D, title: String, at: Vector3, yaw: float, size: Vector3) -> ShiftHandle:
	var one := ShiftHandle.new()
	one.name = title
	one.position = at
	one.rotation.y = yaw
	ShiftProp.solid(one, size)
	parent.add_child(one)
	return one


func get_prompt(player: Player) -> String:
	if _by:
		return "Keep holding · %.1f s" % maxf(0.0, hold - _held)
	return reads.call(player) if reads else ""


func interact(player: Player) -> void:
	if _by or get_prompt(player) == "":
		return
	var why: String = refuses.call(player) if refuses else ""
	if why:
		player.hud.show_message(why)
	elif hold == 0.0:
		does.call(player)
	else:
		_by = player
		_held = 0.0


func _physics_process(delta: float) -> void:
	if _by == null:
		return
	if not Input.is_action_pressed("interact") or _by.frozen or _by.interaction_target() != self:
		_by = null
		return
	_held += delta
	if _held >= hold:
		var player := _by
		_by = null
		# Things may have changed meanwhile.
		var why: String = refuses.call(player) if refuses else ""
		if why:
			player.hud.show_message(why)
		else:
			does.call(player)
