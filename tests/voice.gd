extends SceneTree
## The microphone in co-op, on one phone. Two copies that really talk to each other are in tests/coop.gd, part voice.
##   godot --headless --path . --fixed-fps 60 -s tests/voice.gd [-- part]
##   (parts: packing, gate, knocks, mic, silent, away, hud, lobby)

const LINE := "res://assets/characters/pedro/sounds/line_%d.wav"

var failures := 0
var net: Network
var voice: Voice
var told: Array[String] = []
var Spoken: GDScript = load("res://tests/spoken.gd")
## Who speaks into the microphone right now.
var spoken: RefCounted


func _initialize() -> void:
	Network.port = 20000 + OS.get_process_id() % 20000 * 2
	RoomFinder.port = Network.port + 1
	RoomFinder.call_to = "127.0.0.1"
	Network.server = ""
	await process_frame
	await process_frame
	net = Network.it
	voice = net.voice
	voice.told.connect(func(text: String) -> void: told.append(text))
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["packing", "gate", "knocks", "mic", "silent", "away", "hud", "lobby"]):
		await call("_test_" + part)
		net.leave()
		Microphone.instead = Callable()
		told.clear()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func check(passed: bool, what: String) -> void:
	print("ok    " if passed else "FAIL  ", what)
	if not passed:
		failures += 1


func _frames(count: int) -> void:
	for i in count:
		await process_frame


# ---------------------------------------------------------------- small enough, and still a voice

func _test_packing() -> void:
	var said: PackedByteArray = Spoken.new(LINE % 1).samples
	var heard := PackedVector2Array()
	var sizes := {}
	var began := PackedByteArray()
	began.resize(VoiceCode.SLICE * 2)
	said = began + said
	for at in range(0, said.size() - VoiceCode.LONG * 2, VoiceCode.BLOCK * 2):
		var packed := VoiceCode.pack(said.slice(at, at + VoiceCode.LONG * 2))
		sizes[packed.size()] = true
		heard.append_array(VoiceCode.unpack(packed))
	check(sizes.keys() == [VoiceCode.PACKED], "60 ms are always %d bytes: %s" % [VoiceCode.PACKED, sizes.keys()])
	check(heard.size() % VoiceCode.BLOCK == 0 and heard.size() * 2 > said.size() - 2 * VoiceCode.LONG * 2, "and come out as %d frames each" % VoiceCode.BLOCK)
	var signal_ := 0.0
	var wrong := 0.0
	var worst := 0.0
	for i in heard.size():
		var was := said.decode_s16((i + VoiceCode.SLICE) * 2) / 32768.0
		signal_ += was * was
		wrong += (heard[i].x - was) ** 2
		if i % VoiceCode.BLOCK < 10:
			worst = maxf(worst, absf(heard[i].x - was))
	var clean := 10.0 * log(signal_ / wrong) / log(10.0)
	check(clean > 15.0, "the voice stays the voice: %.1f dB over the noise" % clean)
	check(worst < 0.12, "without a click where two blocks meet: %.3f" % worst)
	check(VoiceCode.unpack(PackedByteArray(range(VoiceCode.PACKED).map(func(_i: int) -> int: return randi() & 255))).size() == VoiceCode.BLOCK, "and garbage is only a noise")

	# The engine's way to the microphone, on phones that record 44100 or 48000 times a second.
	for rate: int in [44100, 48000]:
		var edge := rate / VoiceCode.EDGES
		var tone := PackedVector2Array()
		for i in 20 * edge:
			tone.append(Vector2.ONE * 0.5 * sin(TAU * 600.0 * i / rate))
		var small := VoiceCode.shrink(tone)
		var off := 0.0
		for i in VoiceCode.BLOCK:
			off = maxf(off, absf(small.decode_s16(i * 2) / 32768.0 - 0.5 * sin(TAU * 600.0 * (i + 0.5 + VoiceCode.EDGE) / VoiceCode.RATE - TAU * 600.0 * 0.5 / rate)))
		check(small.size() == VoiceCode.BLOCK * 2 and off < 0.01, "%d a second become %d: off by %.4f" % [rate, VoiceCode.RATE, off])
		var fine := VoiceCode.loudness(small)
		var fast := VoiceCode.loudness_of(tone)
		check(absf(fast / fine - 1.0) < 0.25, "and the quick measure agrees: %.4f, %.4f" % [fine, fast])


# ---------------------------------------------------------------- when somebody speaks

## What the gate makes of a microphone and of what the phone plays, both in blocks. Adds which of them it lets through.
func _through(gate: SpeechGate, heard: PackedFloat32Array, played: PackedFloat32Array) -> Array[bool]:
	var open: Array[bool] = []
	for i in heard.size():
		open.append(gate.hear(heard[i], played[i] if i < played.size() else 0.0))
		if open[-1] and (i == 0 or not open[i - 1]):
			for before in range(maxi(0, i - SpeechGate.STARTS), i):
				open[before] = true
	return open


func _blocks(samples: PackedByteArray) -> PackedFloat32Array:
	var all := PackedFloat32Array()
	for at in range(0, samples.size() - VoiceCode.BLOCK * 2, VoiceCode.BLOCK * 2):
		all.append(VoiceCode.loudness(samples.slice(at, at + VoiceCode.BLOCK * 2)))
	return all


func _share(open: Array[bool], blocks: PackedFloat32Array, loud: bool) -> float:
	var count := 0
	var good := 0
	for i in mini(open.size(), blocks.size()):
		var near := false
		for k in range(maxi(0, i - 10), mini(blocks.size(), i + 4)):
			near = near or blocks[k] > 0.002
		if blocks[i] > 0.006 if loud else not near:
			count += 1
			good += 1 if open[i] else 0
	return good / float(maxi(count, 1))


func _test_gate() -> void:
	var mine := _blocks(Spoken.new(LINE % 1, 2.0, 0.3).samples + Spoken.new(LINE % 3, 2.0, 0.3).samples + Spoken.new(LINE % 4, 2.0, 0.3).samples)
	var his := _blocks(Spoken.new(LINE % 2, 1.0, 0.7).samples + Spoken.new(LINE % 1, 1.0, 0.7).samples + Spoken.new(LINE % 2, 1.0, 0.7).samples)
	var steps := _blocks(Spoken.new("res://assets/music/chase.ogg", 0.0, 0.3).samples.slice(0, 40 * VoiceCode.RATE))

	var open := _through(SpeechGate.new(), mine, [])
	check(_share(open, mine, true) > 0.95, "in a quiet room %d %% of his words go out" % roundi(100 * _share(open, mine, true)))
	check(_share(open, mine, false) < 0.02, "and %d %% of the silence" % roundi(100 * _share(open, mine, false)))

	for how: Array in [["a friend's voice", his], ["the music of a chase", steps]]:
		var played: PackedFloat32Array = how[1]
		for back: float in [0.05, 0.7]:
			# It comes back 180 ms later, never quite the same, and nobody says a word. Ten times.
			var out := 0.0
			for turn in 10:
				var echo := PackedFloat32Array()
				for i in played.size():
					echo.append(Vector2(0.0003, played[i - 3] * back * randf_range(0.85, 1.15) if i >= 3 else 0.0).length())
				open = _through(SpeechGate.new(), echo, played)
				out += open.count(true) / float(open.size()) / 10.0
			check(out < 0.05, "%s from the speaker, %d %% of it back in the microphone: %.1f %% of the time goes out" % [how[0], roundi(back * 100), 100.0 * out])
		# Earphones: he talks over it.
		open = _through(SpeechGate.new(), mine, played)
		check(_share(open.slice(40), mine.slice(40), true) > 0.93, "with earphones %d %% of his words go out over it" % roundi(100 * _share(open.slice(40), mine.slice(40), true)))


func _test_knocks() -> void:
	# A thumb that taps the glass three times a second: a short knock each time.
	var knocks := PackedFloat32Array()
	for i in 300:
		knocks.append(0.03 if i % 5 == 0 else 0.0005)
	var open := _through(SpeechGate.new(), knocks, [])
	check(open.count(true) == 0, "a knock on the glass is no voice: %d of 300 blocks" % open.count(true))
	# A fan that begins to run is a voice only for a moment.
	var fan := PackedFloat32Array()
	for i in 400:
		fan.append((0.0004 if i < 60 else 0.006) * randf_range(0.93, 1.07))
	open = _through(SpeechGate.new(), fan, [])
	check(not open.slice(300).has(true) and open.count(true) < 200, "a fan goes out for %.1f s, then it is the silence of this room" % (open.count(true) * 0.06))


# ---------------------------------------------------------------- on and off

func _speak(waits: float) -> void:
	spoken = Spoken.new(LINE % 3, waits)
	Microphone.instead = spoken.hears


func _host() -> void:
	net.host(load("res://maps/waipu_hospital.tres"))
	for i in 200:
		await process_frame
		if net.phase == Network.Phase.LOBBY:
			break


func _test_mic() -> void:
	_speak(1.5)
	voice.switch()
	check(voice.mic == Voice.Mic.OFF and told.is_empty(), "outside a room there is no microphone")
	await _host()
	check(voice.mic == Voice.Mic.OFF, "in a room it is off until he wants it")
	var effects := AudioServer.get_bus_effect_count(0)
	voice.switch()
	check(voice.mic == Voice.Mic.ON and voice.microphone.is_on and told == ([Voice.ON_NOW] as Array[String]), "one tap, and it is on: %s" % told)
	check(voice.is_open(net.my_id()) and not voice.speaks(net.my_id()), "and nobody speaks yet")
	var spoke := false
	for i in 900:
		OS.delay_msec(8)
		await process_frame
		spoke = spoke or voice.speaks(net.my_id())
		if spoken.is_over:
			break
	check(spoke, "then he speaks")
	for i in 90:
		OS.delay_msec(8)
		await process_frame
	check(not voice.speaks(net.my_id()), "and is silent again")
	voice.switch()
	check(voice.mic == Voice.Mic.OFF and not voice.microphone.is_on and told[-1] == Voice.OFF_NOW, "another tap, and it is off: %s" % told[-1])
	check(AudioServer.get_bus_effect_count(0) == effects, "and nothing of it is left on the way to the speaker")

	# Android asks him first.
	voice._turn(Voice.Mic.ASKING)
	on_request_permissions_result.emit("android.permission.CAMERA", true)
	check(voice.mic == Voice.Mic.ASKING, "an answer about something else does not count")
	on_request_permissions_result.emit(Microphone.PERMISSION, false)
	check(voice.mic == Voice.Mic.OFF and told[-1] == Voice.REFUSED, "NO: %s" % told[-1])
	voice._turn(Voice.Mic.ASKING)
	on_request_permissions_result.emit(Microphone.PERMISSION, true)
	check(voice.mic == Voice.Mic.ON, "YES: it is on")
	voice._turn(Voice.Mic.ASKING)
	voice.switch()
	check(voice.mic == Voice.Mic.ON, "and when the question went away without an answer, the next tap asks again")

	net.leave()
	check(voice.mic == Voice.Mic.OFF and not voice.microphone.is_on, "out of the room it is off")


func _test_silent() -> void:
	await _host()
	# Nothing comes at all.
	var starts := [0]
	Microphone.instead = func() -> PackedByteArray: return PackedByteArray()
	voice.noted.connect(func(what: String) -> void: if what.begins_with("microphone on"): starts[0] += 1)
	voice.switch()
	for i in 600:
		await process_frame
		if voice.mic == Voice.Mic.OFF:
			break
	check(voice.mic == Voice.Mic.OFF and told[-1] == Voice.DEAD and starts[0] == Voice.TRIES, "a microphone that gives nothing is started %d times, then it is off: %s" % [starts[0], told[-1]])

	# Only zeros: a phone that calls it silence, or another app that has it.
	told.clear()
	var zeros := PackedByteArray()
	zeros.resize(VoiceCode.BLOCK * 2)
	Microphone.instead = func() -> PackedByteArray: return zeros
	voice.switch()
	await _frames(600)
	check(voice.mic == Voice.Mic.ON and told.count(Voice.DEAD) == 1, "with nothing but zeros he is told once, and it stays on: %s" % str(told))
	var hum := zeros.duplicate()
	for i in range(0, hum.size(), 2):
		hum.encode_s16(i, randi_range(-5, 5))
	Microphone.instead = func() -> PackedByteArray: return hum
	await _frames(20)
	var loud := zeros.duplicate()
	for i in range(0, loud.size(), 2):
		loud.encode_s16(i, randi_range(-5000, 5000))
	Microphone.instead = func() -> PackedByteArray: return loud
	await _frames(4)
	check(voice.speaks(net.my_id()), "and when it comes back, he is heard")


func _test_away() -> void:
	await _host()
	_speak(0.0)
	voice.switch()
	voice.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(voice.mic == Voice.Mic.ON and not voice.microphone.is_on, "in another app the microphone is off")
	await _frames(200)
	check(not voice.microphone.is_on, "and stays off")
	voice.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(voice.microphone.is_on, "back in the game it is on again")
	voice.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	voice.switch()
	voice.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(voice.mic == Voice.Mic.OFF and not voice.microphone.is_on, "unless he has switched it off")


# ---------------------------------------------------------------- the button

func _touch(at: Vector2, down: bool, finger := 0) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = root.get_final_transform() * at
	touch.pressed = down
	Input.parse_input_event(touch)
	await _frames(3)


func _test_hud() -> void:
	_speak(0.0)
	await _host()
	net.start_match()
	net.phase = Network.Phase.MATCH
	change_scene_to_file("res://scenes/greybox.tscn")
	for i in 3000:
		await process_frame
		if current_scene and current_scene.name == "Greybox":
			break
	await _frames(5)
	var player: Player = current_scene.get_node("Player")
	var touch: TouchControls = player.hud.touch
	touch.switch_on(true)
	await _frames(3)
	for shape: Vector2i in [Vector2i(960, 720), Vector2i(1280, 720), Vector2i(1600, 720)]:
		root.content_scale_size = shape
		root.size = shape
		await _frames(2)
		var mic := touch.mic_rect()
		var alone := not mic.intersects(touch.pause_rect()) and not mic.intersects(player.hud.squad.row_rect(0)) and not mic.intersects(player.hud.squad.row_rect(1))
		for button: String in touch.buttons:
			alone = alone and mic.get_center().distance_to(touch.button_position(button)) > TouchControls.TOUCH
		check(mic.size.x >= 84.0 and mic.size.y >= 84.0 and Rect2(Vector2.ZERO, shape).encloses(mic) and alone, "at %d x %d the microphone is under PAUSE, big enough and alone: %s" % [shape.x, shape.y, mic])
	var at := touch.mic_rect().get_center()
	await _touch(at, true)
	check(voice.mic == Voice.Mic.OFF, "a thumb on it does nothing yet")
	await _touch(at, false)
	check(voice.mic == Voice.Mic.ON and touch._mic_is_on(), "it lets go, and the microphone is on")
	check(player.hud._message.text == Voice.ON_NOW and player.hud._message.visible, "and the game says so: %s" % player.hud._message.text)
	await _touch(at, true)
	await _touch(at + Vector2(-200, 0), false)
	check(voice.mic == Voice.Mic.ON, "a thumb that slides off it changes nothing")
	await _touch(at, true)
	await _touch(at, false)
	check(voice.mic == Voice.Mic.OFF, "another tap, and it is off")

	# While Android asks him, the game does not go into its menu.
	var menu: Node = player.get_node("%PauseMenu")
	voice._turn(Voice.Mic.ASKING)
	menu.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(not menu.visible, "the question of the phone does not open the menu")
	voice.close()
	menu.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(menu.visible, "and another app does")

	# Alone there is nobody to talk to.
	net.leave()
	await _frames(3)
	check(touch.mic_rect() == Rect2(), "alone there is no such button")


func _test_lobby() -> void:
	_speak(0.0)
	change_scene_to_file("res://scenes/ui/squad_lobby.tscn")
	await _frames(60)
	var bays: Array[Node] = current_scene.get_node("%Bays").get_children()
	var button: MicButton = bays[0].get_node("%Mic")
	check(net.phase == Network.Phase.LOBBY and button.is_visible_in_tree() and not bays[1].get_node("%Mic").is_visible_in_tree(), "in the lobby it is on his own picture")
	var at := button.get_global_rect().get_center()
	await _touch(at, true)
	await _touch(at, false)
	check(voice.mic == Voice.Mic.ON and current_scene.get_node("%Say").text == Voice.ON_NOW, "a tap: %s" % current_scene.get_node("%Say").text)
	await _touch(at, true)
	await _touch(at, false)
	check(voice.mic == Voice.Mic.OFF and current_scene.get_node("%Say").text == Voice.OFF_NOW, "and again: %s" % current_scene.get_node("%Say").text)
