class_name Laboratory
extends CrabenPart
## Mission 15 of Craben, "What stops a heart": silver from the X-ray booth, blood of the group 0, and the drop that Bella
## carried, in the order of the poster. The machine spins for two minutes, and they come for it. In the middle of it Doc comes
## through the wall, but the door to the blood bank is too narrow for him.

const ORDERS := ["doc_comes", "doc_goes", "stop_it"]
const SILVER := "silver"
const BLOOD := "blood_0"
const SERUM := "serum"
const COUNTER := Vector3(1.0, 0.925, -35.0)
const SILVER_AT := Vector3(21.5, 0.0, -33.35)
const TROLLEY := Vector3(9.62, 0, -34.0)
const BAGS := [["A", Vector3(9.6, 0, -34.32)], ["0", Vector3(9.6, 0, -34.0)], ["B", Vector3(9.6, 0, -33.68)]]
const POSTER := Vector3(5.88, 1.65, -33.6)
const POSTER_SAYS := "WHAT STOPS A HEART\n\n1  Blood that everybody can take\n2  Silver\n3  A drop of the illness\n\nThen spin it for two minutes."
const ORDER: Array[String] = ["blood", "silver", "virus"]
const LOCKED := "LABORATORY. Locked."
const BANK := "BLOOD BANK. Locked."
const WRONG_BAG := "Group %s. Not everybody can take that."
const RIGHT_BAG := "Group 0. Everybody can take it."
const SILVER_SAYS := "Silver, for the X-ray films."
const MISSING := "It still needs: %s."
const READY_SAYS := "All three stand beside the machine. The poster on the wall says in which order."
const FOAMS := "It foams over. Wrong order! You wipe it out and start again."
const IN_IT := ["The blood is in.", "The silver is in.", "The drop falls in, and the blood draws back from it. Now start the machine."]
const SPINS := "It spins, for two minutes. And it hums right through the walls."
const DOC_SAYS := "Doc! Out through the narrow door, to the blood bank!"
const DONE_SAYS := "The machine stops. Three syringes."
const TAKEN := "Three syringes. It cures nobody. It stops a big heart, for a few seconds."
const HARRY_SAYS := "Harry: \"A few seconds. That has to be enough.\""

const LASTS := 120.0
## When, and which of the guests: 0 and 1 are the cooks, the others lie under the benches.
const COMES := [[6.0, 2], [16.0, 0], [30.0, 3], [84.0, 4], [92.0, 1], [101.0, 5]]
const DOC_COMES := 52.0
const DOC_STAYS := 20.0
const HOLE := Vector3(-3.86, 0, -31.35)
const FROM := [Vector3(-14, 0, -28), Vector3(14, 0, -28), Vector3(0, 0, -28)]
const UNDER := [[Vector3(-0.4, 0, -35.2), PI / 2.0], [Vector3(2.6, 0, -35.2), -PI / 2.0], [Vector3(-1.4, 0, -39.4), PI / 2.0], [Vector3(3.2, 0, -39.4), -PI / 2.0]]
const BENCHES: Array[Rect2] = [Rect2(-1.6, -35.8, 5.2, 1.2)]

enum Stage { SEARCH, MIX, READY, SPIN, STOPPED, DONE }

var stage := Stage.SEARCH
var since := 0.0

var _filled := 0
var _came := 0
var _doc_came := false
var _rotor: MeshInstance3D
var _bottles := {}
var _syringes: StaticBody3D
var _hum := AudioStreamPlayer3D.new()

@onready var _chase: DocChase = $"../DocChase"


func lay_out() -> void:
	for title: String in ["x 1 -30", "z 6 -37_5"]:
		_level.lock(_level.door(title), Recovery.KEY_LAB, "Unlock the laboratory", LOCKED)
	_level.lock(_level.door("x 8 -30"), Recovery.KEY_LAB, "Unlock the blood bank", BANK)
	var silver := _level.thing(Pickup.new(), "silver_bottle", SILVER_AT + Vector3.UP * 1.02, 0.0, Vector3(0.7, 0.4, 0.6), "Silver") as Pickup
	silver.item = SILVER
	silver.prompt = "Take the silver"
	silver.taken_message = SILVER_SAYS
	silver.taken.connect(func() -> void: _level.checkpoint("the X-ray booth"))
	show_thing("trolley", TROLLEY, 90.0)
	for bag: Array in BAGS:
		var at: Vector3 = bag[1] + Vector3.UP * 0.876
		var one := use("blood_bag", at, -90.0, Vector3(0.31, 0.4, 0.5), "Blood" + bag[0], _ask_bag.bind(bag[0]), _take_bag.bind(bag[0]))
		words(one, bag[0], Vector3(0, 0.0545, 0.013), Basis(Vector3.RIGHT, -PI / 2.0), 0.075, Color("a32318"))
	var poster := use("notice", POSTER, -90.0, Vector3(1.3, 1.4, 0.5), "Poster", func() -> String: return "Read the poster", _read, true)
	poster.alone = true
	(poster.get_node("Mesh") as MeshInstance3D).scale = Vector3(2.6, 1.7, 1.0)
	words(poster, POSTER_SAYS, Vector3(0, 0, 0.026), Basis.IDENTITY, 0.085)
	use("spinner", COUNTER, 0.0, Vector3(0.75, 0.6, 0.7), "Machine", _ask_machine, _on_machine)
	_rotor = show_thing("rotor", COUNTER + Vector3(0, 0.31, -0.02))
	for i in 3:
		var title: String = ["virus", "blood", "silver"][i]
		var model: String = ["vial", "blood_bag", "silver_bottle"][i]
		var one := use(model, COUNTER + Vector3(0.62 + 0.42 * i, 0, 0.1), 0.0, Vector3(0.4, 0.4, 0.5), "Fill" + title.capitalize(), _ask_fill.bind(title), _fill.bind(title))
		one.visible = false
		_bottles[title] = one
	_syringes = use("syringes", COUNTER + Vector3(-0.75, 0, 0.1), 0.0, Vector3(0.6, 0.4, 0.6), "Syringes", func() -> String: return "Take the syringes" if stage == Stage.STOPPED else "", _take)
	_syringes.visible = false
	_hum.stream = _looped(preload("res://assets/sounds/spinner_loop.wav"))
	_hum.bus = &"SFX"
	_hum.unit_size = 5.0
	_hum.max_distance = 35.0
	_hum.position = COUNTER
	add_child(_hum)
	_level.bullets(Vector3(-0.8, 0.94, -35.2), 20.0, 6, "LabBullets1")
	_level.bullets(Vector3(9.0, 0.02, -36.6), 70.0, 6, "LabBullets2")
	_level.bandage(Vector3(-1.2, 0.94, -35.1), 0.0, "LabBandage1")
	_level.bandage(Vector3(9.3, 0.02, -36.0), 30.0, "LabBandage2")
	guest(KETTLE, "LabCook1")
	guest(KETTLE, "LabCook2")
	for i in UNDER.size():
		var one: Dragger = guest(DRAGGER, "UnderBench%d" % (i + 1))
		one.shelves.assign(BENCHES)
		one.lurk(UNDER[i][0], UNDER[i][1])


func _looped(from: AudioStreamWAV) -> AudioStreamWAV:
	var loop: AudioStreamWAV = from.duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	return loop


func is_fighting() -> bool:
	return stage == Stage.SPIN


func left() -> float:
	return maxf(0.0, LASTS - since)


# ---------------------------------------------------------------- what it takes

func _ask_bag(group: String) -> String:
	return "" if player.items.has(BLOOD) or stage >= Stage.MIX else "Take the blood, group %s" % group


func _take_bag(group: String) -> void:
	if group != "0":
		say_to_him(WRONG_BAG % group)
		return
	player.items.append(BLOOD)
	Sounds.on(player, "take")
	player.hud.show_message(RIGHT_BAG)
	_show_bag()
	_level.checkpoint("the blood bank")


func _show_bag() -> void:
	(_level.get_node("Blood0") as Node3D).visible = not player.items.has(BLOOD) and stage < Stage.MIX


func _read() -> void:
	player.hud.show_message("Blood that everybody can take. Then silver. Then a drop of the illness.")


func _missing() -> PackedStringArray:
	var all := PackedStringArray()
	for one: Array in [[BLOOD, "blood of the group 0"], [SILVER, "silver"], [Recovery.VIRUS, "a drop of the illness"]]:
		if not player.items.has(one[0]):
			all.append(one[1])
	return all


func _ask_machine() -> String:
	match stage:
		Stage.SEARCH:
			return "Put everything beside the machine" if _missing().is_empty() else "Look at the machine"
		Stage.READY:
			return "Start the machine"
	return ""


func _on_machine() -> void:
	if stage == Stage.READY:
		_start()
		return
	var missing := _missing()
	if missing:
		say_to_him(MISSING % ", ".join(missing))
		return
	for one: String in [BLOOD, SILVER, Recovery.VIRUS]:
		player.items.erase(one)
	stage = Stage.MIX
	_filled = 0
	_show_bottles()
	Sounds.on(player, "take")
	player.hud.show_message(READY_SAYS)
	_level.checkpoint("the laboratory")


func _show_bottles() -> void:
	for title: String in _bottles:
		(_bottles[title] as Node3D).visible = stage == Stage.MIX and ORDER.find(title) >= _filled


func _ask_fill(title: String) -> String:
	if stage != Stage.MIX or ORDER.find(title) < _filled:
		return ""
	return {"blood": "Pour in the blood", "silver": "Pour in the silver", "virus": "Pour in the drop"}[title]


func _fill(title: String) -> void:
	if title != ORDER[_filled]:
		_filled = 0
		_show_bottles()
		Sounds.at(self, "foams_over", COUNTER)
		Puffs.burst(self, COUNTER + Vector3.UP * 0.4, Color(0.85, 0.35, 0.25, 0.6), 14, 0.35, 1.0, 0.9)
		player.hud.show_message(FOAMS)
		return
	Sounds.on(player, "take")
	player.hud.show_message(IN_IT[_filled])
	_filled += 1
	if _filled == ORDER.size():
		stage = Stage.READY
		_level.checkpoint("the laboratory")
	_show_bottles()


# ---------------------------------------------------------------- two minutes

func _start() -> void:
	stage = Stage.SPIN
	since = 0.0
	_came = 0
	_doc_came = false
	_hum.play()
	player.hud.show_message(SPINS)


func _physics_process(delta: float) -> void:
	if stage != Stage.SPIN:
		return
	since += delta
	_rotor.rotate_y(minf(since, 5.0) * 6.0 * delta)
	_hum.pitch_scale = lerpf(0.6, 1.0, minf(since / 6.0, 1.0))
	while _came < COMES.size() and since > COMES[_came][0]:
		var one := guests[COMES[_came][1]]
		if one is Dragger:
			call_out(COMES[_came][1])
		else:
			send(one, FROM)
		_came += 1
	if not _doc_came and since > DOC_COMES:
		SharedWorld.agree(self, "doc_comes", [Craben.id_of(_level.nearest(HOLE))])
	if _doc_came and not _chase.doc.away and since > DOC_COMES + DOC_STAYS + 6.0:
		if _chase.doc.state == Hunter.State.HUNT and not _chase.doc.puppet:
			_chase.doc.give_up()
		if not sees(_chase.doc.global_position) or since > DOC_COMES + DOC_STAYS + 16.0:
			SharedWorld.agree(self, "doc_goes")
	call_all(delta)
	if since >= LASTS:
		SharedWorld.agree(self, "stop_it")


func doc_comes(who: int) -> void:
	if stage != Stage.SPIN or _doc_came:
		return
	_doc_came = true
	_chase.doc.go_away()
	SharedHunters.hand(_chase.doc, who)
	_chase.doc.patience = DOC_STAYS
	_chase.lend(true)
	_chase.doc.break_through(HOLE, -PI / 2.0)
	player.hud.show_message(DOC_SAYS)


func doc_goes() -> void:
	_chase.doc.go_away()
	_chase.lend(false)


func stop_it() -> void:
	if stage != Stage.SPIN:
		return
	stage = Stage.STOPPED
	doc_goes()
	_hum.stop()
	Sounds.at(self, "monitors_on", COUNTER)
	_syringes.visible = true
	player.hud.show_message(DONE_SAYS)
	_level.checkpoint("the laboratory")


func _take() -> void:
	stage = Stage.DONE
	_syringes.visible = false
	for i in 3:
		player.items.append(SERUM)
	Sounds.on(player, "take_metal")
	player.hud.show_message(TAKEN)
	_level.checkpoint("the laboratory")
	await pause(5.0)
	player.hud.show_subtitle(HARRY_SAYS)


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"stage": stage}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage
	if stage == Stage.SPIN:
		stage = Stage.READY
	_filled = 0 if stage <= Stage.MIX else ORDER.size()
	_show_bottles()
	_syringes.visible = stage == Stage.STOPPED
	if stage >= Stage.STOPPED:
		WallHole.make(self, HOLE, PI / 2.0)


func after_resume() -> void:
	_show_bag()
