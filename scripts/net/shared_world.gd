class_name SharedWorld
extends Node
## Co-op: one hospital for everybody. Alone it does nothing.
##
## Doors, items, puzzles and machines keep running on each phone by themselves. Ten times a second this node looks which
## of them have changed, and tells the others only what is different. They take it over with `take_open()` or
## `take_state()`. Things that happen, such as an elevator that starts, go out with `order()` instead.
##
## Found by itself: every DoubleDoor, Gate and Pickup, and every node with `shared_state()` or `save_state()`.
## `shared_state()` counts first. An empty one keeps the node out.
##
## In Craben the missions run on every phone, and go on by orders only, see `scripted`.

const LOOKS_EVERY := 0.1
const ITEMS := "items"
## Everybody carries his own. Anything else in the bag belongs to the whole squad.
const OWN_ITEMS: Array[String] = ["battery"]

static var it: SharedWorld
## Somebody else did what happens now.
static var applying := false

@export var player: Player
## Craben: of the level itself only doors and things are compared. Whatever an order puts into the bag or takes out of it,
## it does on every phone, and what a player takes is told as one more, so that two who take at once both count.
@export var scripted := false

## What everybody knows: path -> what the node says about itself.
var facts: Dictionary[String, Dictionary] = {}

var _nodes: Dictionary[String, Node] = {}
## A node whose mark is the same has not changed.
var _marks: Dictionary[String, int] = {}
## Told, but not yet back from the host: path -> {key: how often}. Until then others cannot overrule it.
var _on_the_way := {}
## Told of something that is not there yet on this phone.
var _early := {}
## Scripted: what was in the bag when it was last looked at.
var _bag_was := {}
var _since := 0.0


func _enter_tree() -> void:
	it = self


func _exit_tree() -> void:
	if it == self:
		it = null


func _ready() -> void:
	set_physics_process(false)


## The level calls it once everything is ready.
func begin() -> void:
	if not Network.in_match():
		return
	_find(owner)
	for path in _nodes:
		facts[path] = _plain(_read(path))
		_marks[path] = _read(path).hash()
	if scripted:
		_bag_was = _bag()
	else:
		facts[ITEMS] = _plain(_bag())
		_marks[ITEMS] = _bag().hash()
	Network.it.world_told.connect(_on_told)
	for letter in Network.it.mail:
		_on_told(letter[0], letter[1])
	Network.it.mail.clear()
	set_physics_process(true)


## Something the level has laid out later, on every phone.
func add(node: Node) -> void:
	if not is_physics_processing():
		return
	var path := str(owner.get_path_to(node))
	_nodes[path] = node
	facts[path] = _plain(_read(path))
	_marks[path] = _read(path).hash()
	if _early.has(path):
		applying = true
		_change(node, _early[path])
		applying = false
		_early.erase(path)


## The level starts again.
func stop() -> void:
	if is_physics_processing():
		set_physics_process(false)
		Network.it.world_told.disconnect(_on_told)


## This phone says how it goes on: alone, or as the host.
static func leads() -> bool:
	return not Network.in_match() or Network.it.is_host()


## What happens by itself. Every phone sees it come, the host says when it is so.
static func agree(node: Node, method: String, args := []) -> void:
	if leads():
		order(node, method, args)


## Calls it on every phone, in the same order everywhere. The node lists what may be called in ORDERS.
static func order(node: Node, method: String, args := []) -> void:
	if it and Network.in_match():
		Network.it.tell_world(["do", str(it.owner.get_path_to(node)), method, args])
	else:
		node.callv(method, args)


## The same, but only on the phones of the others.
static func tell(node: Node, method: String, args := []) -> void:
	if it and Network.in_match() and not applying:
		Network.it.tell_world(["tell", str(it.owner.get_path_to(node)), method, args])


## The player on this phone, or a teammate. Null if he has left.
static func who(id: int) -> Node3D:
	if it == null or id == Network.it.my_id():
		return it.player if it else null
	return Team.it.mates.get(id)


## On the screen of everybody.
static func say(text: String) -> void:
	if it:
		it.player.hud.show_message(text)


func _physics_process(delta: float) -> void:
	_since += delta
	if _since < LOOKS_EVERY:
		return
	_since = fmod(_since, LOOKS_EVERY)
	look()


## Tells what has changed on this phone.
func look() -> void:
	if scripted:
		_look_into_bag()
	for path in facts:
		var now := _bag() if path == ITEMS else _read(path)
		var mark := now.hash()
		if mark == _marks[path]:
			continue
		_marks[path] = mark
		now = _plain(now)
		var changed := {}
		for key: String in now:
			if now[key] != facts[path].get(key):
				changed[key] = now[key]
		if not changed:
			continue
		facts[path] = now
		var sent: Dictionary = _on_the_way.get_or_add(path, {})
		for key: String in changed:
			sent[key] = sent.get(key, 0) + 1
		Network.it.tell_world(["fact", path, changed])


func _on_told(from: int, what: Array) -> void:
	var mine := from == Network.it.my_id()
	if what[0] == "fact":
		if mine:
			_arrived(what[1], what[2])
		else:
			_take(what[1], what[2], from)
		return
	if what[0] == "bag":
		if not mine:
			_take_more(what[1], from)
		return
	if what[0] == "tell" and mine:
		return
	var node := owner.get_node_or_null(NodePath(what[1]))
	if node == null or not _may(node, what[2]):
		return
	var was := applying
	if scripted and not was:
		# What this phone has done before. Within another order it would be told twice.
		_look_into_bag()
	applying = true
	node.callv(what[2], what[3])
	applying = was
	if scripted:
		_bag_was = _bag()


## What an order may call: ORDERS of the node, and OF_ALL of its kind.
static func _may(node: Node, method: String) -> bool:
	for list: String in ["ORDERS", "OF_ALL"]:
		var all: Variant = node.get(list)
		if all is Array and method in all:
			return true
	return false


func _arrived(path: String, changed: Dictionary) -> void:
	for key: String in changed:
		_on_the_way[path][key] -= 1


func _take(path: String, changed: Dictionary, from: int) -> void:
	if not facts.has(path):
		_early.get_or_add(path, {}).merge(changed, true)
		return
	# What this phone has not told yet goes out first, or it would be lost.
	var before := facts[path].duplicate()
	look()
	var sent: Dictionary = _on_the_way.get(path, {})
	var news := {}
	for key: String in changed:
		# Ours comes after his in the line of the host, so ours will count.
		# The host has its own back at once, but it still came after his.
		if sent.get(key, 0) == 0 and facts[path].get(key) == before.get(key):
			news[key] = changed[key]
	if not news:
		return
	var fresh := news.keys().filter(func(key: String) -> bool: return not facts[path].has(key))
	facts[path].merge(news, true)
	applying = true
	if path == ITEMS:
		_take_items(news, fresh, from)
	else:
		_change(_nodes[path], facts[path])
	applying = false
	_marks[path] = (_bag() if path == ITEMS else _read(path)).hash()


func _change(node: Variant, now: Dictionary) -> void:
	# Untyped: it may be gone.
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	if node is Pickup:
		if now.gone:
			node.vanish()
	elif node is DoubleDoor or node is Gate:
		if node.is_open != now.open:
			node.take_open(now.open)
	elif node.has_method("take_state"):
		node.take_state(now)
	else:
		node.load_state(now)


func _read(path: String) -> Dictionary:
	# Untyped: it may be gone.
	var node: Variant = _nodes[path]
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return {"gone": true}
	if node is Pickup:
		return {"gone": false}
	if node is DoubleDoor or node is Gate:
		return {"open": node.is_open}
	return node.shared_state() if node.has_method("shared_state") else node.save_state()


func _find(node: Node) -> void:
	if node is Player:
		return
	if node is Pickup or node is DoubleDoor or node is Gate or node.has_method("shared_state") or not scripted and node.has_method("save_state"):
		var path := str(owner.get_path_to(node))
		_nodes[path] = node
		if _read(path).is_empty():
			_nodes.erase(path)
	for child in node.get_children():
		_find(child)


## As it is written in a save, which is what `load_state()` expects.
static func _plain(state: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(state))


## How many of each the squad has. Once it had one, it stays in the list with 0.
func _bag() -> Dictionary:
	var bag := {}
	for item: String in facts.get(ITEMS, {}):
		bag[item] = 0
	for item in player.items:
		if item and item not in OWN_ITEMS:
			bag[item] = bag.get(item, 0) + 1
	return bag


func _look_into_bag() -> void:
	var now := _bag()
	if now == _bag_was:
		return
	var more := {}
	for item: String in now.merged(_bag_was):
		var by: int = now.get(item, 0) - _bag_was.get(item, 0)
		if by:
			more[item] = by
	_bag_was = now
	Network.it.tell_world(["bag", more])


## Somebody else has taken so many of them, or has used them up.
func _take_more(more: Dictionary, from: int) -> void:
	_look_into_bag()
	for item: String in more:
		if more[item] > 0 and Items.INFO.has(item) and not player.items.has(item):
			_tell_who_has(item, from)
		for i in maxi(0, more[item]):
			player.items.append(item)
		for i in maxi(0, -more[item]):
			player.items.erase(item)
	_bag_was = _bag()


func _tell_who_has(item: String, from: int) -> void:
	var mate := who(from) as Teammate
	say("%s has the %s. The squad shares it." % [mate.character.display_name if mate else "Your teammate", Items.INFO[item].name.to_lower()])


func _take_items(news: Dictionary, fresh: Array, from: int) -> void:
	for item: String in news:
		var want := int(news[item])
		if want > 0 and item in fresh and Items.INFO.has(item):
			_tell_who_has(item, from)
		while player.items.count(item) > want:
			player.items.erase(item)
		while player.items.count(item) < want:
			player.items.append(item)
