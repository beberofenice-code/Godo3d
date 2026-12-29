class_name Rescue
extends Node
## Co-op, sheet docs/sketches/ui/06: whoever is caught goes down and bleeds for 45 s. A teammate beside him holds INTERACT
## and helps him up. Meanwhile the clock stands still, and letting go starts over. Out of time he watches the others until
## one of them comes to a lit lantern. With everybody down, all wake at the last lantern the squad has reached. The
## hospital stays as it is then. Each phone runs the clock of its own player. Alone this node does nothing.

signal changed

enum State { UP, DOWN, OUT }

const BLEEDS := 45.0
## In m and s, to help somebody up. Dr. Jose is a surgeon.
const REACH := 1.8
const TAKES := 3.5
const SURGEON_TAKES := 2.0
## Then he is slow for so long, in s.
const WEAK := 3.0
const EYE_DOWN := 0.34
const ROLLS := 0.3
## Until the host is sure that nobody stands any more, in s.
const SURE := 1.0
## The same lantern counts again after this long, in s, for somebody who is out.
const LANTERN_EVERY := 1.0

const ORDERS := ["help", "lift", "reach_lantern"]

static var it: Rescue

@export var player: Player
## What wakes them, for his eyes: Craben has no lanterns.
@export var place := "lantern"

var state := State.UP
## Until he is out, in s.
var left := BLEEDS
## Whom this player helps up now, and since when.
var patient: Teammate
var held := 0.0
## Whom he watches while he is out.
var watched: Teammate
## The last lantern of the squad: its name, and where to wake. Empty before the first one.
var lantern := {}

## Who helps this player up: peer id -> true
var _helpers := {}
var _none_up := 0.0
var _all_woken := false
var _lantern_wait := 0.0
var _tween: Tween


func _enter_tree() -> void:
	it = self


func _exit_tree() -> void:
	if it == self:
		it = null


func _ready() -> void:
	# He bleeds on while he reads his menu.
	process_mode = PROCESS_MODE_ALWAYS
	set_physics_process(Network.in_match())


func is_helped() -> bool:
	return not _helpers.is_empty()


## Caught. how: what he reads.
func fall(how: String) -> void:
	if state != State.UP:
		return
	_stop_helping()
	state = State.DOWN
	left = BLEEDS
	_helpers.clear()
	player.frozen = true
	player.end_fall()
	player.velocity = Vector3.ZERO
	player.hud.show_target("", "", false)
	player.hud.show_message(how)
	Settings.buzz(400)
	_lay(true)
	changed.emit()


func _lay(down: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if down else Tween.EASE_OUT)
	_tween.tween_property(player.head, "position:y", EYE_DOWN if down else player.eye_height(), 0.45)
	_tween.tween_property(player.head, "rotation:z", ROLLS if down else 0.0, 0.45)


## The nearest teammate in reach who lies there and can still be helped, or null.
func somebody_down() -> Teammate:
	var best: Teammate = null
	var nearest := REACH
	for mate in Team.others():
		var to := mate.global_position - player.global_position
		if mate.is_down() and not mate.is_out() and absf(to.y) < 1.0 and Vector2(to.x, to.z).length() < nearest:
			nearest = Vector2(to.x, to.z).length()
			best = mate
	return best


func seconds_to_help() -> float:
	return SURGEON_TAKES if GameSession.character_id() == "jose" else TAKES


# The player looks at him like at anything else that can be used.
func get_prompt(_by: Player) -> String:
	var mate := somebody_down()
	return "Hold: help %s up" % mate.character.display_name if mate else ""


func interact(by: Player) -> void:
	patient = somebody_down()
	if patient == null:
		return
	held = 0.0
	by.is_helping = true
	by.frozen = true
	by.velocity = Vector3.ZERO
	SharedWorld.tell(self, "help", [patient.peer, Network.it.my_id(), true])
	changed.emit()


func _help(delta: float) -> void:
	if not is_instance_valid(patient) or patient != somebody_down() or not Input.is_action_pressed("interact"):
		_stop_helping()
		return
	held += delta
	player.hud.show_prompt("Keep holding · %.1f s" % maxf(0.0, seconds_to_help() - held))
	if held >= seconds_to_help():
		SharedWorld.tell(self, "lift", [patient.peer, Network.it.my_id()])
		_stop_helping()


func _stop_helping() -> void:
	if not player.is_helping:
		return
	if is_instance_valid(patient):
		SharedWorld.tell(self, "help", [patient.peer, Network.it.my_id(), false])
	patient = null
	held = 0.0
	player.is_helping = false
	player.frozen = false
	player.hud.show_prompt("")
	changed.emit()


## Somebody has begun to help whom up, or has let go.
func help(whom: int, by: int, on: bool) -> void:
	if whom != Network.it.my_id():
		return
	if on:
		_helpers[by] = true
	else:
		_helpers.erase(by)
	changed.emit()


func lift(whom: int, by: int) -> void:
	if whom != Network.it.my_id() or state != State.DOWN:
		return
	var mate := SharedWorld.who(by) as Teammate
	_stand_up()
	player.snagged = WEAK
	player.hud.show_message("%s helped you up." % mate.character.display_name if mate else "You are up again.")


func _stand_up() -> void:
	state = State.UP
	_helpers.clear()
	if player.wounds:
		player.wounds.helped_up()
	_lay(false)
	await _tween.finished
	if state == State.UP:
		player.frozen = false
		changed.emit()


# ---------------------------------------------------------------- out of time

func _give_up() -> void:
	state = State.OUT
	_helpers.clear()
	if _tween:
		_tween.kill()
	player.head.rotation.z = 0.0
	player.watch_from_behind(true)
	player.hud.show_message("You bled out. The next %s your squad reaches brings you back." % place)
	changed.emit()


## His camera goes along behind a teammate. INTERACT changes to the next one.
func _watch() -> void:
	var up: Array[Teammate] = Team.others().filter(func(mate: Teammate) -> bool: return not mate.is_out())
	if up.is_empty():
		return
	if not is_instance_valid(watched) or watched not in up:
		watched = up[0]
		changed.emit()
	elif Input.is_action_just_pressed("interact"):
		watched = up[(up.find(watched) + 1) % up.size()]
		changed.emit()
	player.global_position = watched.global_position
	player.rotation.y = watched.rotation.y
	player.head.position.y = 1.45


## Near a lit lantern: the scene that saves a solo game calls this instead.
func see_lantern(where: Lantern, is_new: bool) -> void:
	if not is_new and (_lantern_wait > 0.0 or not Team.others().any(func(mate: Teammate) -> bool: return mate.is_out())):
		return
	_lantern_wait = LANTERN_EVERY
	SharedWorld.order(self, "reach_lantern", [where.save_name, player.global_position, player.rotation.y, player.crouched])


func reach_lantern(title: String, at: Vector3, facing: float, crouched: bool) -> void:
	var is_new: bool = lantern.get("name") != title
	lantern = {"name": title, "at": at, "facing": facing, "crouched": crouched}
	if state == State.OUT:
		come_back()
		player.hud.show_message("Your squad reached %s. You are back." % title)
	elif is_new:
		player.hud.show_message("The squad reached %s." % title)


## At the last lantern, or at the start before the first one. Beside the others, if there is room.
func come_back(start := Transform3D.IDENTITY) -> void:
	_stop_helping()
	if _tween:
		_tween.kill()
	state = State.UP
	_helpers.clear()
	watched = null
	player.watch_from_behind(false)
	player.head.rotation = Vector3.ZERO
	player.head.position.y = player.eye_height()
	if lantern:
		player.wake_at(lantern.at, lantern.facing, lantern.crouched)
	else:
		player.wake_at(start.origin, start.basis.get_euler().y, false)
	player.move_and_collide(player.global_basis * Team.PLACES[Network.it.me().slot])
	player.rest()
	if player.wounds:
		player.wounds.heal_all()
	player.frozen = false
	changed.emit()


## The host asks the level for it once nobody stands any more.
func nobody_is_up() -> bool:
	return state != State.UP and Team.it.mates.values().all(func(mate: Teammate) -> bool: return mate.is_down())


func _physics_process(delta: float) -> void:
	_lantern_wait = maxf(0.0, _lantern_wait - delta)
	if patient:
		_help(delta)
	for id: int in _helpers.keys():
		var mate := SharedWorld.who(id) as Teammate
		if mate == null or mate.is_down():
			_helpers.erase(id)
			changed.emit()
	match state:
		State.DOWN:
			player.velocity = Vector3.ZERO
			if not is_helped():
				left -= delta
				if left <= 0.0:
					_give_up()
		State.OUT:
			_watch()
	if not Network.it.is_host():
		return
	if not nobody_is_up():
		_none_up = 0.0
		_all_woken = false
		return
	_none_up += delta
	if _none_up > SURE and not _all_woken:
		_all_woken = true
		SharedWorld.order(owner, "wake_all")
