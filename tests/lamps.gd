extends SceneTree
## The lamps with shadows: on where the player can see them, off elsewhere.
##   godot --headless --path . --fixed-fps 60 -s tests/lamps.gd

const LANDING := "Landing/GuardDesk/Lantern/Light"
const THIRD := "ThirdFloor/Lantern/Light"
const CHAPEL := "Chapel/Lantern/Light"
const CELL := "PaddedCell/Bulb/Light"
const NIGHT_LAMP := "ChildrensRoom/NightLamp/Light"
const SURGERY := "SurgerySuite/Rig/Beam"
const LAUNDRY := "LaundryRoom/Bulb/Light"
const PHARMACY := "Pharmacy/Spotlight/Beam"

var level: Node
var player: Player
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://lamps_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	var jose: Jose = level.get_node("Jose")
	jose.process_mode = Node.PROCESS_MODE_DISABLED
	jose.position.y = -20.0
	_run()


func _run() -> void:
	await _wait(10)
	var known := LampKeeper.SEEN_FROM.keys().map(func(path: NodePath) -> Node: return level.get_node(path))
	for lamp: Light3D in level.find_children("*", "Light3D", true, false):
		if lamp.shadow_enabled and not player.is_ancestor_of(lamp) and not level.get_node("Jose").is_ancestor_of(lamp):
			check(known.has(lamp), "%s has shadows and is kept" % level.get_path_to(lamp))
	for place: Array in [
		["Emergency", Vector3(34, 0, -8), []],
		["the hallway", Vector3(20, 0, -9), []],
		["the X-ray booth", Vector3(18, 0, -12.4), []],
		["the waiting room, near the way to the pharmacy", Vector3(-16, 0, -10.6), [PHARMACY]],
		["the pharmacy", Vector3(-30.3, 0, -9.5), [PHARMACY]],
		["the lobby, where Pedro's lantern shines down the stairs", Vector3(4, 0, -8), [LANDING]],
		["the laundry", Vector3(14.3, -4, -7.5), [LAUNDRY]],
		["the boiler room", Vector3(-15, -4, -6), []],
		["the second floor landing", Vector3(0, 4, -5), [LANDING]],
		["the children's room", Vector3(-28, 4, -9), [NIGHT_LAMP]],
		["the third floor", Vector3(-4, 8, -5), [LANDING, THIRD]],
		["surgery", Vector3(20, 8, -8), [SURGERY]],
		["the chapel", Vector3(-24, 8, -6), [CHAPEL]],
	]:
		player.global_position = place[1]
		await _wait(3)
		var on := known.filter(func(lamp: Light3D) -> bool: return lamp.visible).map(func(lamp: Light3D) -> String: return str(level.get_path_to(lamp)))
		on.sort()
		var wanted: Array = place[2].duplicate()
		wanted.sort()
		check(on == wanted, "in %s: %s" % [place[0], ", ".join(on) if on else "none"])
	# A lantern that is out stays out.
	var lantern: Lantern = level.get_node("Landing/GuardDesk/Lantern")
	player.global_position = Vector3(0, 4, -5)
	lantern.lit = false
	await _wait(3)
	check(not level.get_node(LANDING).visible, "a lantern that is out stays out")
	lantern.lit = true
	await _wait(3)
	check(level.get_node(LANDING).visible, "and lights again")
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame
