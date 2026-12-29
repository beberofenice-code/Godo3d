class_name CrabenEnding
extends CrabenClip
## Three years after Craben: how the virus came to Waipu Hospital. It plays when Harry is out, see closing.gd. The script is
## by the maker of the game. It ends where "October 1988" begins to be told: on the table of Dr. Jose.

const SETS := "res://scenes/clip/craben_sets.scn"
const ROADS := "res://scenes/clip/october_sets.scn"
const AMBULANCE := "res://scenes/props/ambulance.tscn"
const DRIVES := 9.0
## How the patient lies on the table, as in scripts/october_clip.gd.
const ON_TABLE := OctoberClip.ON_TABLE


func _init() -> void:
	lasts = 56.0
	places = {SETS: ["Waipu", "WaipuLights", "Washroom"], ROADS: ["Road", "Hallway", "HallwayTubes", "Theatre", "TheatreLights"]}
	people = ["survivor", "jose"]
	shots = [
		{"at": 0.0, "play": "_road", "air": "night", "eye": [Vector3(0.7, 1.35, -13.5), Vector3(0.5, 1.45, -12.6)], "look": [Vector3(0.6, 2.0, -2.0), Vector3(0.6, 2.1, -2.0)], "fov": [46.0, 44.0], "shake": 0.7},
		{"at": 9.6, "play": "_years", "air": "black"},
		{"at": 13.0, "play": "_mirror", "air": "bath", "eye": [Vector3(0.10, 1.52, -0.60), Vector3(0.06, 1.56, -0.42)], "look": [Vector3(-0.02, 1.42, 0.55), Vector3(0.0, 1.50, 0.55)], "fov": [48.0, 42.0]},
		{"at": 23.0, "play": "_hand", "air": "bath", "eye": [Vector3(-0.78, 1.60, -0.26), Vector3(-0.66, 1.46, -0.10)], "look": [Vector3(-0.08, 1.24, 0.36), Vector3(-0.10, 1.22, 0.34)], "fov": [44.0, 36.0], "shake": 0.3},
		{"at": 29.6, "play": "_street", "air": "street", "eye": [Vector3(-3.6, 1.4, 19.5), Vector3(-2.8, 1.5, 18.2)], "look": [Vector3(0.4, 3.0, 0.0), Vector3(0.2, 2.8, 0.0)], "fov": [46.0, 42.0]},
		{"at": 38.0, "play": "_asks", "air": "hallway", "eye": [Vector3(-1.12, 1.52, 0.75), Vector3(-1.08, 1.52, 1.00)], "look": [Vector3(0.36, 1.30, 2.65), Vector3(0.36, 1.34, 2.62)], "fov": [52.0, 48.0], "shake": 0.3},
		{"at": 47.0, "play": "_table", "air": "theatre", "eye": [Vector3(2.75, 1.78, 1.75), Vector3(2.0, 1.62, 1.35)], "look": [Vector3(-0.10, 1.10, -0.2), Vector3(-0.05, 1.05, -0.1)], "fov": [42.0, 38.0]},
		{"at": 53.6, "play": "_nothing", "air": "black"},
	]
	lines = [
		[0.8, 4.8, "Craben Hospital came down behind them."],
		[5.2, 9.2, "Only a few people came out of Craben alive."],
		[13.8, 17.6, "One of the survivors carried the virus inside him."],
		[18.2, 22.6, "For three years it slept. He never felt a thing."],
		[23.6, 29.0, "Now it was awake.\nAnd it began to take over his body."],
		[30.2, 33.6, "He knew what it was."],
		[34.0, 37.6, "He went to Waipu Hospital, and asked for Dr. Jose."],
		[38.8, 42.8, "\"Cut it out of me, Doctor. Please. Tonight.\""],
		[43.2, 46.6, "Dr. Jose: \"Lie down. I will help you.\""],
		[48.0, 52.6, "Dr. Jose did not know what was inside."],
	]
	stamps = [
		[0.4, 6.0, "MON 14 OCT 1985  /  NIGHT"], [13.4, 18.0, "OCTOBER 1988"], [30.0, 36.0, "FRI 14 OCT 1988  /  WAIPU HOSPITAL"], [47.4, 52.4, "OPERATING THEATRE, 3F"],
	]
	voices = [
		[0.8, "ending_000_8"], [5.2, "ending_005_2"], [13.8, "ending_013_8"], [18.2, "ending_018_2"], [23.6, "ending_023_6"], [30.2, "ending_030_2"],
		[34.0, "ending_034_0"], [38.8, "survivor"], [43.2, "jose"], [48.0, "ending_048_0"],
	]
	cues = [
		[0.0, "house_falls", -4.0], [9.6, "cut_to_black", -4.0], [14.0, "drip", -8.0], [16.4, "drip", -10.0], [19.4, "drip", -8.0], [21.4, "heartbeat", -6.0], [22.2, "heartbeat", -2.0],
		[24.4, "veins_slither", -8.0], [25.2, "growth", -8.0], [26.8, "heartbeat", 0.0], [27.8, "heartbeat", 2.0],
		[30.4, "bare_step", -12.0], [37.2, "door_open", -10.0], [38.6, "breath", -10.0], [42.6, "heartbeat", -6.0], [44.4, "heartbeat", -4.0],
		[47.2, "switch", -4.0], [48.4, "tray", -16.0], [49.8, "blade_clink", -14.0], [51.4, "growth", -8.0], [52.2, "veins_slither", -4.0], [53.0, "fright", -6.0], [53.6, "cut_to_black", 0.0],
	]
	beds = [
		["engine_loop", 0.0, 9.6, -14.0], ["night_wind", 13.0, 29.6, -20.0], ["october", 21.0, 29.6, -13.0], ["night_wind", 29.6, 38.0, -13.0], ["october", 29.6, 38.0, -20.0],
		["tube_hum", 38.0, 53.6, -20.0], ["october", 42.6, 47.0, -22.0], ["october", 47.0, 53.6, -11.0],
	]
	airs = {
		"black": [Color.BLACK, Color.BLACK, 0.0, Color.BLACK, 0.0],
		"night": [Color(0.050, 0.068, 0.115), Color(0.50, 0.60, 0.84), 0.65, Color(0.050, 0.068, 0.115), 0.006],
		"bath": [Color(0.01, 0.015, 0.015), Color(0.66, 0.78, 0.76), 0.20, Color(0.02, 0.03, 0.03), 0.03],
		"street": [Color(0.012, 0.018, 0.034), Color(0.46, 0.58, 0.82), 0.34, Color(0.014, 0.02, 0.036), 0.016],
		"hallway": [Color(0.02, 0.03, 0.03), Color(0.66, 0.82, 0.80), 0.26, Color(0.04, 0.06, 0.065), 0.05],
		"theatre": [Color(0.02, 0.03, 0.03), Color(0.62, 0.82, 0.80), 0.22, Color(0.05, 0.08, 0.08), 0.02],
	}


func _build() -> void:
	var car: Node3D = (load(AMBULANCE) as PackedScene).instantiate()
	car.name = "Car"
	_places.add_child(car)
	for solid: Node in car.find_children("*", "CollisionShape3D", true, false):
		solid.set("disabled", true)
	# Its doors at the back stand open in the game.
	for part in ["RearGlass", "RearRims"]:
		if car.has_node(part):
			(car.get_node(part) as Node3D).hide()
	_shine("Road", Color(0.6, 0.72, 1.0), 0.30, Vector3(-38, 50, 0))
	for x: float in [0.85, 2.35]:
		_hang("Road", Vector3(x, 0.95, -3.7), Color(1.0, 0.88, 0.66), 7.0, 34.0, Vector3(x * 0.4, 0.0, -21.0), 26.0)
	_hang("Road", Vector3(1.6, 0.95, -4.2), Color(1.0, 0.86, 0.62), 2.6, 2.8)
	_hang("Road", Vector3(1.6, 3.4, -2.0), Color(1.0, 0.12, 0.08), 1.6, 9.0)
	# Far behind them it burns.
	_hang("Road", Vector3(-6.0, 4.0, 60.0), Color(1.0, 0.45, 0.16), 8.0, 60.0)
	_hang("Bath", Vector3(0.0, 2.05, -0.45), Color(0.86, 1.0, 0.94), 2.2, 4.5)
	_hang("Bath", Vector3(-0.9, 1.9, 1.8), Color(0.5, 0.65, 0.9), 0.5, 4.0)
	_shine("Street", Color(0.55, 0.66, 1.0), 0.35, Vector3(-40, -30, 0))
	_hang("Street", Vector3(0, 2.9, 3.4), Color(1.0, 0.88, 0.66), 3.2, 9.0)
	_hang("Street", Vector3(0, 1.6, 1.4), Color(1.0, 0.88, 0.66), 1.6, 7.0)
	for x: float in [-11.0, 11.0]:
		_hang("Street", Vector3(x, 4.3, 8.8), Color(1.0, 0.82, 0.55), 2.4, 10.0)
	_sign("Street", "WAIPU HOSPITAL", Vector3(0, 4.35, 4.56), 0.95, Color(0.92, 0.90, 0.78))
	for z: float in [0.6, 3.5, 6.5]:
		_hang("Hall", Vector3(0, 2.45, z), Color(0.82, 1.0, 0.94), 1.5, 5.0)
	_hang("Theatre", Vector3(0.05, 2.9, -0.18), Color(0.96, 1.0, 0.97), 9.0, 5.0, Vector3(0.05, 0.0, 0.0), 48.0, true)
	_hang("Theatre", Vector3(0.4, 2.6, 1.6), Color(0.75, 0.95, 0.92), 0.55, 7.0)
	for who in ["operating", "nurse", "case14"]:
		_invite(who, load("res://assets/characters/october/%s.glb" % who))
	_part(_who("operating"), "Veins").visible = false
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://assets/shaders/moving_sheet.gdshader")
	cloth.set_shader_parameter("cloth", Color(0.36, 0.56, 0.5))
	cloth.set_shader_parameter("window", 1.0)
	_add("Cloth", preload("res://assets/models/oc_cloth.res"), cloth).transform = Transform3D(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(-0.94, 0.07, 0))


func _vein_skin() -> Material:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://assets/shaders/black_vein.gdshader")
	return skin


## How far the black has come, 0 to 1.
func _taken(share: float, t: float) -> void:
	var veins := _part(_who("survivor"), "Veins")
	veins.visible = share > 0.0
	_shade(veins, "grown", share)
	_shade(veins, "beat", 0.25 + 0.25 * sin(t * 6.0))


# ---------------------------------------------------------------- the shots
## The ambulance stands still, and the road runs under it.
func _road(since: float, t: float) -> void:
	var lamps := _open(["Road"], "Road")
	_piece("Road").position = Vector3(0, 0, -40.0 + DRIVES * since)
	_put($Places/Car, Vector3(1.6, -0.05 + 0.006 * sin(t * 15.0), 0.0))
	lamps.get_child(5).light_energy = 2.2 * maxf(0.0, sin(t * 9.0))
	_dim(smoothstep(0.5, 0.0, since))


func _years(since: float, _t: float) -> void:
	%Card.get_node("Title").text = "THREE YEARS LATER"
	%Card.get_node("Where").text = ""
	_card.show()
	_card.modulate.a = smoothstep(0.35, 0.9, since) * smoothstep(3.3, 2.8, since)


## He stands before his mirror, and we look out of it.
func _mirror(since: float, t: float) -> void:
	_bath(t)
	_stand(_who("survivor"), Vector3(0, 0, 0.62), PI, "Washes", since * 0.5)
	_taken(0.0, t)


func _bath(t: float) -> void:
	_open(["Washroom"], "Bath")
	$Places/Lamps/Bath.get_child(0).light_energy = 2.2 * (0.55 if sin(t * 2.3) * sin(t * 5.9) > 0.86 else 1.0)


## His left arm. It climbs.
func _hand(since: float, t: float) -> void:
	_bath(t)
	_stand(_who("survivor"), Vector3(0, 0, 0.62), PI, "Washes", 5.4 + since * 0.45)
	_taken(0.34 + 0.50 * smoothstep(0.6, 6.2, since), t)


func _street(since: float, t: float) -> void:
	_open(["Waipu", "WaipuLights"], "Street")
	_stand(_who("survivor"), Vector3(-0.5, 0, 12.6 - 0.8 * since), PI, "Drags", t)
	_taken(0.62, t)


## At night in the hallway of Waipu. Dr. Jose is still up.
func _asks(since: float, t: float) -> void:
	_open(["Hallway", "HallwayTubes"], "Hall")
	_stand(_who("survivor"), Vector3(0.52, 0, 2.00), -0.10, "Asks", since)
	_stand(_who("jose"), Vector3(0.18, 0, 3.12), PI - 0.30, "Listens", since)
	_taken(0.66, t)


func _table(since: float, t: float) -> void:
	var lamps := _open(["Theatre", "TheatreLights"], "Theatre")
	_stand(_who("operating"), Vector3(-0.05, 0, -0.54), 0.0, "Table", since)
	_stand(_who("nurse"), Vector3(-0.48, 0, 0.78), PI, "Table", since)
	_part(_who("operating"), "Veins").visible = false
	var lying := _who("case14")
	lying.visible = true
	lying.transform = ON_TABLE
	_act(lying, "Lie", t)
	var cloth: MeshInstance3D = $Places/Cloth
	cloth.visible = true
	_shade(cloth, "clock", t)
	_shade(cloth, "restless", smoothstep(3.2, 5.4, since))
	var weak := smoothstep(4.6, 5.6, since)
	var on := (1.0 - weak * (0.4 + 0.4 * sin(t * 23.0) * sin(t * 6.3))) * smoothstep(0.15, 0.3, since)
	lamps.get_child(0).light_energy = 9.0 * on
	lamps.get_child(1).light_energy = 0.05 + 0.5 * on
	_piece("TheatreLights").visible = on > 0.3
	_dim(smoothstep(6.4, 6.5, since))


func _nothing(_since: float, _t: float) -> void:
	pass
