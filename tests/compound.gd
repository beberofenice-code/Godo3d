extends SceneTree
## Mission 03, the scale on the pharmacy counter, with real input: the code, the weights, the powder, the drawer, the bell.
##   godot --headless --path . --fixed-fps 60 -s tests/compound.gd -- way
##   (parts: way, touch, wrong, answers, saved)

const AT_SCALE := Vector3(-28.75, 0.02, -9.6)

var level: Node
var player: Player
var jose: Jose
var scale: Compound
var frame: PuzzleFrame
var case_file: CaseFile
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://compound_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	scale = level.get_node("Pharmacy/Counter/Compound")
	frame = level.get_node("PuzzleFrame")
	case_file = level.get_node("CaseFile")


func _put_jose_away() -> void:
	jose.process_mode = Node.PROCESS_MODE_DISABLED
	jose.position.y = -20.0


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "touch", "wrong", "answers", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## The weights that make this many mg, biggest first.
func _weights_for(mg: int) -> Array[int]:
	var which: Array[int] = []
	for i in Compound.WEIGHTS.size():
		if Compound.WEIGHTS[i] <= mg:
			mg -= Compound.WEIGHTS[i]
			which.append(i)
	return which if mg == 0 else ([] as Array[int])


func _fill(mg: int) -> void:
	scale.on_pan = 0
	scale.powder = 0
	for i in _weights_for(mg):
		scale.move_weight(i)
	scale.pour(mg / Compound.PINCH)


## From under the shutter to the ledger, the terminal, the scale, the key and the doors to Diagnostics, on the keyboard.
func _test_way() -> void:
	_put_jose_away()
	player.global_position = Vector3(-30.3, 0.02, -9.2)
	await _go([Vector2(-30.4, -10.8)])
	await _look(scale.weight_note.global_position)
	check(player.interaction_target() == scale.weight_note, "the prescription in the ledger")
	await _use()
	check("counter drawer" in _message() and "in what code" in case_file.lines[3], "names the weight in code: " + case_file.lines[3])
	await _go([Vector2(-30.2, -12.0), Vector2(-30.5, -13.2)])
	await _look(scale.word_note.global_position)
	check(player.interaction_target() == scale.word_note, "the screen of the terminal")
	await _use()
	check(scale.word in _message() and case_file.lines[3] == "%s mg, word %s" % [scale.code(), scale.word], "names the word: " + case_file.lines[3])
	check(not str(scale.right_weight) in case_file.lines[3], "the notebook leaves the sum to him")
	# As a player would work it out.
	var letters := scale.code().split(" ")
	var mg := 0
	for letter in letters:
		mg = mg * 10 + "1234567890".substr(scale.word.find(letter), 1).to_int()
	check(mg == scale.right_weight, "the code says %d mg" % mg)
	await _go([Vector2(-30.2, -12.0), Vector2(-30.0, -10.0), Vector2(-28.75, -9.6)])
	await _look(scale.global_position + Vector3(0, 0.1, 0))
	check(player.interaction_target() == scale, "the scale is in reach")
	await _use()
	check(frame.is_open() and player.puzzle == frame and scale.on_pan == 0, "opens the puzzle")
	for i in _weights_for(mg):
		await _key((KEY_1 + i) as Key)
	check(scale.weights() == mg, "number keys put %d mg on the pan" % mg)
	await _key(KEY_E)
	check(not scale.solved and not scale.is_busy(), "the drawer waits until the pans are level")
	for i in mg / Compound.PINCH + 2:
		await _key(KEY_D)
	check(scale.tilt() > 0.0 and not scale.is_level(), "too much powder tips it")
	await _key(KEY_A)
	await _key(KEY_A)
	check(scale.is_level() and "2 OF 2" in (frame.get_node("%Step") as Label).text, "level")
	await _key(KEY_E)
	check(scale.solved and case_file.solved.has(3) and "SOLVED" in (frame.get_node("%Step") as Label).text, "the drawer opens")
	await _key(KEY_ESCAPE)
	await _wait(50)
	await _look(scale.key.global_position)
	check(player.interaction_target() == scale.key, "the key lies in it")
	await _use()
	check(player.items == (["key_diagnostics"] as Array[String]), "he takes it")
	(level.get_node("Hallway/Doors/FireDoors") as DoubleDoor).open(true)
	player.global_position = Vector3(22, 0.02, -9)
	await _look(Vector3(22, 1.2, -10.8))
	await _use()
	await _wait(90)
	check((level.get_node("Hallway/Doors/DiagnosticsDoors") as DoubleDoor).is_open and player.items.is_empty(), "it opens Diagnostics and stays in the lock")


## The same with a finger.
func _test_touch() -> void:
	_put_jose_away()
	player.hud.touch.switch_on(true)
	player.global_position = AT_SCALE
	await _look(scale.global_position)
	scale.interact(player)
	await _wait(20)
	var work: Control = frame.get_node("%Work").get_child(0)
	var weights: Array[Node] = work.get_node("%Weights").get_children()
	await _tap(weights[2])
	check(scale.weights() == 100, "a tap puts a weight on the pan")
	await _tap(weights[2])
	check(scale.weights() == 0, "another takes it off")
	var add: Button = work.get_node("%Add")
	await _tap(add)
	check(scale.powder == Compound.PINCH, "a tap is one pinch of powder")
	await _finger(true, add.get_global_rect().get_center())
	await _wait(90)
	await _finger(false, add.get_global_rect().get_center())
	var poured := scale.powder
	check(poured > 100, "a held button pours: %d mg in 1.5 s" % poured)
	await _wait(30)
	check(scale.powder == poured, "and stops when he lets go")
	for button: Control in [work.get_node("%Take"), add, work.get_node("%Drawer")] + weights:
		check(button.size.x >= 85.0 and button.size.y >= 85.0 and root.get_visible_rect().encloses(button.get_global_rect()), "%s is big enough for a thumb: %s" % [button.name, button.size])
	await _tap(frame.get_node("%StepBack"))
	await _wait(20)
	check(not player.frozen and not frame.visible, "STEP BACK")
	scale.interact(player)
	await _wait(5)
	check(scale.powder == poured, "the powder is as he left it")


## A level scale with the wrong weight rings the bell.
func _test_wrong() -> void:
	jose.visits.stay()
	player.global_position = AT_SCALE
	jose.global_position = Vector3(-11.4, 0.02, -10.2)
	await _look(scale.global_position)
	scale.interact(player)
	scale.pour(5)
	scale.move_weight(0)
	scale.use_drawer()
	check(not scale.is_busy() and scale.said != "", "uneven pans only say so")
	await _wait(3)
	check(jose.state == Jose.State.PATROL, "Dr. Jose has heard nothing so far")
	_fill(scale.right_weight + 10 if scale.right_weight < 890 else 880)
	scale.use_drawer()
	check(not scale.solved and scale.is_busy() and scale.powder == 0, "10 mg off is wrong and costs the powder")
	await _wait(3)
	check(jose.state != Jose.State.PATROL, "he hears the bell from %.0f m" % jose.global_position.distance_to(scale.global_position))
	scale.pour(3)
	scale.move_weight(1)
	check(scale.powder == 0, "nothing works while it rings")
	await _wait(150)
	check(not scale.is_busy(), "then it is quiet")
	_fill(scale.right_weight)
	scale.use_drawer()
	check(scale.solved, "the right weight still opens it")


func _test_answers() -> void:
	_put_jose_away()
	var words := {}
	var amounts := {}
	var good := true
	for word in Compound.WORDS:
		var once := {}
		for letter in word:
			once[letter] = true
		check(word.length() == 10 and once.size() == 10, word + " has ten different letters")
	for night in 3000:
		scale.night = night
		words[scale.word] = true
		amounts[scale.right_weight] = true
		good = good and not _weights_for(scale.right_weight).is_empty() and scale.right_weight <= Compound.MOST_POWDER
	check(good, "3,000 nights, and the weights can make every one")
	check(words.size() == 4 and amounts.size() == 78, "%d words, %d amounts" % [words.size(), amounts.size()])
	scale.night = 2196
	var first := [scale.word, scale.right_weight]
	scale.night = 5
	scale.night = 2196
	check(first == [scale.word, scale.right_weight], "the same night gives the same answer")
	level.free()
	_load()
	await _wait(5)
	check(scale.night == (level.get_node("BoilerRoom") as BoilerRoom).valves.night, "the level gives it the night of the boiler room")


func _test_saved() -> void:
	_put_jose_away()
	var answer := [scale.word, scale.right_weight]
	scale.weight_note.interact(player)
	scale.move_weight(1)
	scale.pour(7)
	await _save()
	await _load_again()
	check(answer == [scale.word, scale.right_weight], "the answer is the same after loading")
	check(scale.weights() == 200 and scale.powder == 70 and "in what code" in case_file.lines[3], "weights, powder and clue too")
	_fill(scale.right_weight)
	scale.use_drawer()
	await _save()
	await _load_again()
	check(scale.solved and case_file.solved.has(3) and scale.key.visible and scale._drawer.position.z > scale._shut.z + 0.2, "solved, the drawer is open and the key waits")
	scale.key.interact(player)
	await _save()
	await _load_again()
	check(player.items == (["key_diagnostics"] as Array[String]) and not is_instance_valid(scale.key), "the key is taken once")
	# A save from before there was a lock, with the doors open.
	var data := SaveGame.read()
	data.states.erase("Pharmacy/Counter/Compound")
	data.open = ["Hallway/Doors/DiagnosticsDoors"]
	data.taken = []
	data.items = []
	SaveGame.write(data)
	await _load_again()
	check((level.get_node("Hallway/Doors/DiagnosticsDoors") as DoubleDoor).is_open and not scale.solved and not case_file.lines.has(3), "an old save still loads, with those doors open")


func _save() -> void:
	player.global_position = Vector3(30, 0.02, -5)
	await _wait(5)
	player.global_position = Vector3(14.3, -3.98, -6.4)
	await _wait(10)
	check(SaveGame.exists(), "saved in the laundry")


func _key(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await physics_frame


func _scaled(event: InputEvent) -> InputEvent:
	return event.xformed_by(root.get_final_transform())


func _finger(down: bool, at: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.pressed = down
	touch.position = root.get_final_transform() * at
	Input.parse_input_event(touch)
	await process_frame
	await process_frame


func _tap(button: Control) -> void:
	await _finger(true, button.get_global_rect().get_center())
	await _finger(false, button.get_global_rect().get_center())
	await _wait(3)


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1


func _start_over() -> void:
	SaveGame.erase()
	level.free()
	_load()
	await _wait(10)


func _load_again() -> void:
	level.free()
	SaveGame.resuming = true
	_load()
	await _wait(10)


func _message() -> String:
	return (player.get_node("Hud/Message") as Label).text


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _until(done: Callable, most: int) -> int:
	var ticks := 0
	while ticks < most and not done.call():
		await physics_frame
		ticks += 1
	if ticks == most:
		check(false, "waited %d ticks for nothing" % most)
	return ticks


func _face(at: Vector3) -> void:
	var to := at - player.head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	player.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())


func _look(at: Vector3) -> void:
	_face(at)
	await _wait(4)


func _use() -> void:
	Input.action_press("interact")
	await _wait(2)
	Input.action_release("interact")
	await _wait(4)


func _go(points: Array[Vector2]) -> void:
	for point in points:
		var left := 720
		Input.action_press("move_forward")
		while left > 0 and Vector2(player.global_position.x, player.global_position.z).distance_to(point) > 0.12:
			_face(Vector3(point.x, player.head.global_position.y, point.y))
			await physics_frame
			left -= 1
		Input.action_release("move_forward")
		if left == 0:
			check(false, "reach %s, stuck at %s" % [point, player.global_position])
	await _wait(15)


func _push(toward: Vector2, ticks: int) -> void:
	Input.action_press("move_forward")
	for i in ticks:
		_face(Vector3(toward.x, player.head.global_position.y, toward.y))
		await physics_frame
	Input.action_release("move_forward")
	await _wait(15)
