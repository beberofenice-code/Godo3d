class_name Fight
extends Node
## He can defend himself. A tap on ATTACK stabs or swings what he has in his hand. Held, he raises his arm, and throws when
## he lets go. What he looks at roughly he hits: thumbs are not that exact. See scripts/arms.gd for the things.

## So many things hang from his belt at most.
const BELT := 4
## ATTACK held this long means throwing, in s.
const HOLDS := 0.28
## How far to the side a stab or a blow still lands.
const WIDE := deg_to_rad(42.0)
## Right before him nearly anywhere, in m.
const WIDE_NEAR := deg_to_rad(80.0)
const NEAR := 1.2
## In m/s, and a little upward.
const THROWS := 14.0
const UPWARD := deg_to_rad(3.0)
## Thrown nearly at one of them, it goes where that one is.
const HELPS := deg_to_rad(9.0)
const HELPS_TO := 16.0
## Out of his hand, seen from his eyes.
const LEAVES := Vector3(0.16, -0.06, -0.35)
## A blow into the weak spot counts so many times, see Hunter.hits_home().
const HOME := 2.0
## A blow against a wall is heard this far, in m.
const WALL := 1.7
const WALL_LOUD := 9.0
## With a gun he has three boxes to choose from: the gun, what he strikes with, and what he throws. FIRE does it.
const GUN := "gun"
const BLADE := "blade"
const THROW := "throw"
## Or nothing at all: he has put it away, and its buttons are gone from the screen.
const HIDDEN := "hidden"
const EMPTY := {BLADE: "Nothing to strike with yet.", THROW: "Nothing to throw yet."}
const KEEPS := "The axe stays in your hand. Nothing else to throw."

## Each: {"kind", "left"}
var belt: Array[Dictionary] = []
var aiming := false
## Caught, he can tear himself loose with what he has in his hand, see scripts/catch_scene.gd. Once, until the next lantern.
var may_break_free := true
## Which of the three. It only counts once he has a gun.
var weapon := GUN

## What he had in his hand before he put it away.
var _before := GUN
var _pressed := false
var _held := 0.0
var _rest := 0.0
var _lands := -1.0
var _with: Dictionary = {}
var _known := {}
var _hit_once := false

@onready var _player: Player = get_parent()
@onready var _hands: Hands = $"../Head/Camera/Hands"
@onready var _whoosh: AudioStreamPlayer = $Whoosh


func _ready() -> void:
	show_hand()


func has_room() -> bool:
	return belt.filter(func(one: Dictionary) -> bool: return not Arms.KINDS[one.kind].get("stays", false)).size() < BELT


func count(kind: String) -> int:
	return belt.filter(func(one: Dictionary) -> bool: return one.kind == kind).size()


func kinds() -> Array[String]:
	var all: Array[String] = []
	for one in belt:
		all.append(one.kind)
	return all


## What a tap uses. Empty: he has nothing.
func in_hand() -> Dictionary:
	for kind in Arms.IN_HAND:
		var worn := {}
		for one in belt:
			# The most worn first.
			if one.kind == kind and (worn.is_empty() or one.left < worn.left):
				worn = one
		if worn:
			return worn
	return {}


## What he throws: bottles and dishes first, his last blade at the end.
func to_throw() -> Dictionary:
	for i in range(Arms.IN_HAND.size() - 1, -1, -1):
		for one in belt:
			if one.kind == Arms.IN_HAND[i] and not Arms.KINDS[one.kind].get("stays", false):
				return one
	return {}


## What he would do it with. Empty: nothing, or he has done it already.
func to_break_free() -> Dictionary:
	if not may_break_free:
		return {}
	var one := in_hand()
	return one if one and Arms.KINDS[one.kind].near > 0.0 else {}


## It stays in there.
func break_free(one: Dictionary) -> void:
	may_break_free = false
	belt.erase(one)
	show_hand()


## What lies in the box for throwing. His only pipe or blade stays in the box for striking.
func in_box(which: String) -> Dictionary:
	var hits := in_hand()
	if which == BLADE:
		return hits if hits and Arms.KINDS[hits.kind].near > 0.0 else {}
	var one := to_throw()
	return {} if one.is_empty() or is_same(one, hits) and Arms.KINDS[one.kind].near > 0.0 else one


func can_choose(which: String) -> bool:
	return _player.gun != null if which in [GUN, HIDDEN] else not in_box(which).is_empty()


func choose(which: String) -> void:
	if not can_choose(which):
		_player.hud.show_message(EMPTY.get(which, ""))
		return
	drop_aim()
	weapon = which
	# What he had before is down already.
	_rest = minf(_rest, 0.12)
	show_hand()


func is_hidden() -> bool:
	return _player.gun != null and weapon == HIDDEN


## The gun, the pipe and whatever he throws go away, and at the second time what he had comes back.
func hide_or_show() -> void:
	if _player.gun == null:
		return
	if is_hidden():
		choose(_before if can_choose(_before) else GUN)
	else:
		_before = weapon
		_player.gun.scoped = false
		choose(HIDDEN)
	_player.hud.touch.gun_was_hidden()


func can_act() -> bool:
	return not belt.is_empty() and _player.hauling == null and not (_player.wounds and _player.wounds.is_wrapping())


func take(kind: String, left: int) -> void:
	var new := not _known.has(kind)
	_known[kind] = true
	belt.append({"kind": kind, "left": left})
	Sounds.on(_player, "take" if kind == "bottle" else "take_metal")
	show_hand()
	var info: Dictionary = Arms.KINDS[kind]
	var says: String = info.does if DisplayServer.is_touchscreen_available() else info.does.replace("ATTACK", "the left mouse button")
	_player.hud.show_message("%s. %s" % [info.name, says] if new else info.name + ".")


## All of it at once: from a save, or nothing.
func carry(all: Array) -> void:
	belt.clear()
	for one: Dictionary in all:
		if Arms.KINDS.has(one.kind) and (has_room() or Arms.KINDS[one.kind].get("stays", false)):
			belt.append({"kind": one.kind, "left": int(one.left)})
	_stop()
	show_hand()


## The player calls it while he is free to move.
func act(delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	if _lands > 0.0:
		_lands -= delta
		if _lands <= 0.0:
			_land()
	if Input.is_action_just_pressed("hide_gun"):
		hide_or_show()
	if not can_act() or is_hidden():
		_stop()
		return
	if _player.gun and weapon == GUN and (Input.is_action_just_pressed("throw") or Input.is_action_just_pressed("attack")):
		_player.gun.put_away()
	if Input.is_action_just_pressed("throw") and _rest == 0.0:
		if to_throw():
			_throw()
		else:
			_player.hud.show_message(KEEPS)
		return
	if Input.is_action_just_pressed("attack"):
		_pressed = true
		_held = 0.0
	if not _pressed:
		return
	if _player.gun and weapon == BLADE:
		# As long as he holds it, blow after blow.
		if _rest == 0.0 and in_box(BLADE):
			_strike(Arms.KINDS[in_hand().kind])
		_pressed = Input.is_action_pressed("attack")
		return
	if Input.is_action_pressed("attack"):
		_held += delta if not _player.gun else HOLDS
		if _held >= HOLDS and not aiming and _rest == 0.0 and to_throw():
			aiming = true
			_hands.hold(to_throw().kind)
			_hands.aim(true)
			Settings.buzz(15)
	else:
		var aimed := aiming
		_stop()
		if _rest > 0.0:
			return
		var info: Dictionary = Arms.KINDS[in_hand().kind]
		if aimed or info.near == 0.0 or _player.gun and weapon == THROW:
			_throw()
		else:
			_strike(info)


## Caught, or at a puzzle: his arm goes down.
func drop_aim() -> void:
	_lands = -1.0
	_stop()


func _stop() -> void:
	_pressed = false
	if aiming:
		aiming = false
		_hands.aim(false)
		show_hand()


func show_hand() -> void:
	if _player.gun and not can_choose(weapon):
		weapon = GUN
	var one := in_hand()
	if _player.gun and weapon == THROW:
		one = in_box(THROW)
	if is_hidden():
		one = {}
	_hands.hold(_player.gun.kind() if _player.gun and _player.gun.is_out() else one.kind if one else "")


# ---------------------------------------------------------------- near

func _strike(info: Dictionary) -> void:
	_rest = info.rest
	_lands = info.at
	_with = in_hand()
	_player.stamina = maxf(0.02, _player.stamina - info.breath)
	_hands.play(info.move)
	_whoosh.pitch_scale = randf_range(0.8, 0.95) if info.move == "swing" else randf_range(1.15, 1.35)
	_whoosh.play()


## The moment it hits something, or nothing.
func _land() -> void:
	if not belt.has(_with):
		return
	var info: Dictionary = Arms.KINDS[_with.kind]
	var eye := _player.head.global_position
	var hit := _in_reach(info.near)
	if hit:
		var at := hit.middle()
		var home := hit.hits_home(eye, -_player.head.global_basis.z)
		if hit.hurt(info.hurts * (HOME if home else 1.0), _player.global_position):
			LooseThings.it.burst(at + (eye - at).normalized() * 0.25, false)
			LooseThings.it.sound("hit", at)
			_player.jolt(Vector3(0.03, 0.0, -0.03))
			Settings.buzz(90)
			LooseThings.it.heard(at, info.loud, hit)
			has_hit(hit)
			if info.move == "swing":
				_sweep(info, hit)
			_wear(_with)
		return
	var ahead := -_player.head.global_basis.z
	var wall := _ray(eye, eye + ahead * WALL)
	if wall:
		LooseThings.it.sound("clink", wall.position)
		LooseThings.it.heard(wall.position, WALL_LOUD)
		Settings.buzz(40)


## All the small ones at his feet go with it.
func _sweep(info: Dictionary, already: Hunter) -> void:
	var eye := _player.head.global_position
	for one: Hunter in _player.get_tree().get_nodes_in_group("hunters"):
		if one != already and one.is_swept and _reaches(one, eye, info.near) and one.hurt(info.hurts, _player.global_position):
			LooseThings.it.burst(one.middle(), false)


## The nearest of them before him that nothing stands in front of.
func _in_reach(near: float) -> Hunter:
	var eye := _player.head.global_position
	var best: Hunter = null
	var least := near
	for one: Hunter in _player.get_tree().get_nodes_in_group("hunters"):
		var to := one.middle() - eye
		var flat := Vector2(to.x, to.z).length()
		if flat < least and _reaches(one, eye, near):
			least = flat
			best = one
	return best


func _reaches(one: Hunter, eye: Vector3, near: float) -> bool:
	if not one.can_be_hurt():
		return false
	var to := one.middle() - eye
	var flat := Vector2(to.x, to.z)
	return flat.length() < near and absf(to.y) < near and absf(flat.angle_to(_flat_look())) < (WIDE_NEAR if flat.length() < NEAR else WIDE) and _ray(eye, one.middle()).is_empty()


func _flat_look() -> Vector2:
	return Vector2(-_player.global_basis.z.x, -_player.global_basis.z.z)


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return _player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


## The first time he reads what it is good for.
func has_hit(one: Hunter) -> void:
	_player.hud.crosshair.hit()
	if not _hit_once and one.state == Hunter.State.HURT:
		_player.hud.show_message(one.first_hit())
	_hit_once = true


## One hit less. It breaks after the last.
func _wear(one: Dictionary) -> void:
	var info: Dictionary = Arms.KINDS[one.kind]
	if info.left == 0:
		return
	one.left -= 1
	if one.left > 0:
		return
	belt.erase(one)
	_player.hud.show_message(info.breaks)
	LooseThings.it.sound("clink", _player.head.global_position)
	show_hand()


# ---------------------------------------------------------------- far

func _throw() -> void:
	var one := to_throw()
	belt.erase(one)
	_rest = Arms.KINDS[one.kind].rest
	_hands.hold(one.kind)
	_hands.play("throw", show_hand)
	_whoosh.pitch_scale = randf_range(0.95, 1.1)
	_whoosh.play()
	Settings.buzz(25)
	var eye: Transform3D = _player.head.global_transform
	var from := eye * LEAVES
	# Not out of the other side of a wall.
	if _ray(eye.origin, from):
		from = eye.origin
	LooseThings.it.throw(one.kind, one.left, from, _aim(eye, from))


func _aim(eye: Transform3D, from: Vector3) -> Vector3:
	var ahead := -eye.basis.z
	var way := ahead.rotated(eye.basis.x.normalized(), UPWARD) * THROWS
	var least := HELPS
	for one: Hunter in _player.get_tree().get_nodes_in_group("hunters"):
		if not one.can_be_hurt():
			continue
		var to := one.middle() - eye.origin
		var off := ahead.angle_to(to)
		if to.length() > HELPS_TO or off > least and to.length() > 1.5 or not _ray(eye.origin, one.middle()).is_empty():
			continue
		least = minf(off, least)
		var time := from.distance_to(one.middle()) / THROWS
		# Where it will be then, and as much higher as it falls on the way.
		way = (one.middle() + one.velocity * time - from) / time + Vector3.UP * LooseThings.FALLS * time / 2.0
	return way


# ---------------------------------------------------------------- kept with the level, see scripts/loose_things.gd

func to_save() -> Array:
	return belt.duplicate(true)
