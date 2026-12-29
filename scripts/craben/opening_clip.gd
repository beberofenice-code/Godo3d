class_name CrabenOpening
extends CrabenClip
## How Craben began: Fiona, her son, and what she brought into the hospital. It plays once before a new game of Craben.
##
## The story is by the maker of the game, docs/story/craben_hospital.md. No harm to a child is shown, only what is left
## behind. And it does not say who the new doctor is: she is never seen from the front.

const SETS := "res://scenes/clip/craben_sets.scn"
const AMBULANCE := "res://scenes/props/ambulance.tscn"
const LAUGH := "res://assets/characters/mother/sounds/laugh.wav"
## Set by the loading screen for a new game. Whoever starts the hospital by itself, like the tests, does not see it.
static var is_due := false

const BOY := 0.64
const CUPS: Array[Vector3] = [Vector3(-0.13, 0.008, -0.06), Vector3(0.0, 0.008, 0.06), Vector3(0.13, 0.008, -0.06)]


func _init() -> void:
	lasts = 104.0
	places = {SETS: ["Beach", "Craben", "CrabenLights", "Bay", "BayLights", "Bedroom", "Park", "ParkLights", "Swing", "Rite", "RiteLights", "Newborns", "NewbornsLights", "Lounge", "LoungeLights", "Cup", "CupTray", "Harrys", "HarrysLights", "Receiver", "Blanket"]}
	people = ["fiona", "boy", "harry", "doc", "brian", "bella", "lady", "guard", "newcomer"]
	shots = [
		{"at": 0.0, "play": "_beach", "air": "evening", "eye": [Vector3(-2.3, 1.05, 0.5), Vector3(-2.0, 1.00, 0.6)], "look": [Vector3(2.6, 0.85, 5.6), Vector3(3.2, 0.95, 6.2)], "fov": [50.0, 46.0]},
		{"at": 6.4, "play": "_empty", "air": "evening", "eye": [Vector3(1.5, 0.62, 5.3), Vector3(1.4, 0.55, 5.0)], "look": [Vector3(0.1, 0.30, 0.6), Vector3(0.0, 0.42, 0.0)], "fov": [42.0, 40.0]},
		{"at": 10.8, "play": "_rescue", "air": "evening", "eye": [Vector3(3.4, 1.15, 5.4), Vector3(3.0, 1.15, 5.0)], "look": [Vector3(-0.6, 0.95, -4.0), Vector3(-0.9, 1.05, -2.0)], "fov": [32.0, 34.0], "shake": 0.5},
		{"at": 16.6, "play": "_arrival", "air": "dusk", "eye": [Vector3(-8.5, 1.5, 21.0), Vector3(-7.6, 1.5, 19.6)], "look": [Vector3(1.0, 5.2, 0.0), Vector3(0.6, 4.6, 0.0)], "fov": [50.0, 48.0]},
		{"at": 22.2, "play": "_help", "air": "ward", "eye": [Vector3(-1.9, 1.35, 3.1), Vector3(-1.6, 1.38, 2.9)], "look": [Vector3(0.45, 1.22, 0.2), Vector3(0.5, 1.24, 0.2)], "fov": [46.0, 43.0], "shake": 0.4},
		{"at": 28.0, "play": "_wait", "air": "ward", "eye": [Vector3(-2.55, 1.52, 1.55), Vector3(-2.70, 1.48, 1.75)], "look": [Vector3(-4.1, 1.32, 4.3), Vector3(-4.1, 1.32, 4.3)], "fov": [44.0, 40.0]},
		{"at": 33.0, "play": "_too_late", "air": "late", "eye": [Vector3(3.6, 2.45, 4.0), Vector3(4.1, 2.6, 4.6)], "look": [Vector3(0.1, 0.85, 0.0), Vector3(0.1, 0.80, 0.0)], "fov": [40.0, 42.0]},
		{"at": 38.6, "play": "_led_away", "air": "night", "eye": [Vector3(1.6, 1.25, 17.5), Vector3(1.2, 1.25, 17.8)], "look": [Vector3(0.0, 2.0, 0.0), Vector3(0.0, 2.1, 0.0)], "fov": [42.0, 42.0]},
		{"at": 44.6, "play": "_alone", "air": "moon", "eye": [Vector3(0.95, 1.15, 2.1), Vector3(0.45, 1.02, 1.25)], "look": [Vector3(-0.10, 0.85, -0.3), Vector3(-0.02, 0.98, -0.2)], "fov": [46.0, 40.0]},
		{"at": 54.6, "play": "_park", "air": "park", "eye": [Vector3(-3.4, 1.1, 5.6), Vector3(-2.7, 1.0, 5.2)], "look": [Vector3(0.6, 1.0, -0.4), Vector3(0.7, 1.0, -0.4)], "fov": [44.0, 42.0]},
		{"at": 60.6, "play": "_rite", "air": "candles", "eye": [Vector3(1.9, 1.75, 2.5), Vector3(1.2, 1.35, 1.9)], "look": [Vector3(0.0, 0.75, -0.6), Vector3(0.0, 0.70, -0.5)], "fov": [50.0, 46.0]},
		{"at": 65.6, "play": "_virus", "air": "candles", "eye": [Vector3(0.42, 0.62, 0.62), Vector3(0.36, 0.54, 0.54)], "look": [Vector3(0.0, 0.18, 0.0), Vector3(0.0, 0.20, 0.0)], "fov": [40.0, 36.0]},
		{"at": 70.6, "play": "_hunted", "air": "night", "eye": [Vector3(-3.4, 1.35, 13.0), Vector3(-2.9, 1.40, 12.4)], "look": [Vector3(0.2, 1.7, 3.0), Vector3(0.1, 1.8, 2.0)], "fov": [38.0, 36.0]},
		{"at": 76.6, "play": "_nursery", "air": "ward", "eye": [Vector3(-1.75, 1.62, 3.2), Vector3(-1.45, 1.60, 2.8)], "look": [Vector3(0.55, 1.08, -1.0), Vector3(0.62, 1.04, -1.0)], "fov": [44.0, 40.0]},
		{"at": 83.0, "play": "_cup", "air": "lounge", "eye": [Vector3(0.24, 1.12, 0.34), Vector3(0.15, 1.02, 0.24)], "look": [Vector3(0.02, 0.86, 0.02), Vector3(0.0, 0.86, 0.0)], "fov": [36.0, 30.0]},
		{"at": 87.4, "play": "_drink", "air": "lounge", "eye": [Vector3(0.9, 1.55, 3.0), Vector3(0.55, 1.45, 2.55)], "look": [Vector3(-0.05, 1.25, -0.8), Vector3(0.0, 1.22, -0.8)], "fov": [50.0, 48.0], "shake": 0.3},
		{"at": 94.6, "play": "_call", "air": "home", "eye": [Vector3(1.75, 1.60, 1.15), Vector3(1.40, 1.62, 0.95)], "look": [Vector3(-0.10, 1.48, -0.10), Vector3(-0.05, 1.53, -0.05)], "fov": [42.0, 38.0]},
		{"at": 100.4, "play": "_title", "air": "black"},
	]
	lines = [
		[0.8, 6.0, "Fiona's husband died in a car accident.\nShe raised her son Aliebel alone."],
		[6.8, 10.4, "She went to buy food. Only for a moment."],
		[11.2, 16.2, "A man named Harry pulled him out of the sea.\nHe was still breathing."],
		[17.2, 21.6, "The ambulance took them to Craben Hospital."],
		[22.8, 27.4, "Fiona: \"Please! Somebody help my son!\""],
		[28.4, 32.6, "But the doctors saw the wealthy patients first."],
		[33.6, 38.0, "When they came to Aliebel, it was too late."],
		[39.0, 44.0, "The guards took her home.\nHer son stayed in the morgue."],
		[45.0, 49.4, "She did not sleep. At night she still heard him cry."],
		[50.4, 54.2, "And one night, she began to laugh."],
		[55.0, 60.0, "Then children disappeared from Luneta Park.\nSeven of them."],
		[60.9, 65.2, "She traded their souls to a demon."],
		[66.0, 70.2, "What it gave her began as a virus."],
		[71.0, 76.2, "The police looked for her everywhere.\nBut by then she looked like somebody else."],
		[77.0, 83.0, "A new doctor came to Craben, kind and hardworking.\nThe next day, a newborn was gone."],
		[83.4, 87.0, "That night, the doctors asked her for coffee."],
		[87.8, 93.4, "The same doctors who let Aliebel wait."],
		[95.2, 100.0, "A voice on the phone:\n\"He is asking for you. Come to Craben.\""],
	]
	stamps = [
		[0.4, 5.8, "SUN 8 SEP 1985  /  THE BEACH"], [17.0, 21.8, "CRABEN HOSPITAL  /  17:50"], [33.4, 38.0, "EMERGENCY  /  20:40"], [54.9, 60.0, "LUNETA PARK"], [76.9, 82.4, "FRI 11 OCT 1985  /  SECOND FLOOR"], [94.9, 100.0, "MON 14 OCT 1985  /  19:00"],
	]
	voices = [
		[0.8, "opening_000_8"], [6.8, "opening_006_8"], [11.2, "opening_011_2"], [17.2, "opening_017_2"], [22.9, "fiona_help"], [28.4, "opening_028_4"],
		[33.6, "opening_033_6"], [39.0, "opening_039_0"], [45.0, "opening_045_0"], [50.4, "opening_050_4"], [55.0, "opening_055_0"], [60.9, "opening_060_9"],
		[66.0, "opening_066_0"], [71.0, "opening_071_0"], [77.0, "opening_077_0"], [83.4, "opening_083_4"], [87.8, "opening_087_8"], [94.9, "opening_095_2"],
		[96.6, "caller"],
	]
	cues = [
		[8.0, "splash", -14.0], [11.4, "splash", -10.0], [12.8, "splash", -14.0], [14.2, "splash", -12.0],
		[20.4, "door_slam", -10.0], [22.4, "buzzer", -20.0], [25.4, "shoes", -14.0], [28.2, "drawer_bell", -12.0], [31.4, "pen", -14.0],
		[33.0, "clock_bell", -12.0], [39.2, "door_shut", -10.0], [45.2, "res://assets/characters/mother/sounds/cry.wav", -18.0], [50.6, LAUGH, -6.0],
		[55.0, "gate_squeal", -20.0], [57.6, "creak", -14.0], [60.8, "match", -8.0], [62.4, "chapel_chord", -10.0], [65.8, "growth", -8.0], [68.2, "heartbeat", 0.0], [69.4, "heartbeat", 2.0],
		[73.4, "shoes", -14.0], [79.6, "fright", -10.0], [83.2, "tray", -14.0], [84.7, "drip", 2.0], [85.0, "veins_slither", -14.0],
		[89.0, "res://assets/characters/sleepless/sounds/gulp.wav", -8.0], [92.2, "growth", -6.0], [92.8, "heartbeat", 0.0], [93.4, "glass_break", -6.0], [93.9, "tubes_die", -2.0],
		[95.0, "take", -14.0], [99.4, "craben_lullaby", -22.0], [100.4, "cut_to_black", 0.0],
	]
	beds = [
		["night_wind", 0.0, 16.6, -18.0], ["siren", 14.4, 21.0, -16.0], ["engine_loop", 16.6, 20.6, -16.0], ["tube_hum", 22.2, 38.6, -22.0], ["night_wind", 38.6, 60.6, -14.0], ["october", 33.0, 38.6, -20.0], ["october", 49.6, 60.6, -18.0], ["october", 60.6, 70.6, -9.0],
		["night_wind", 70.6, 76.6, -16.0], ["siren", 70.6, 76.0, -24.0], ["tube_hum", 76.6, 83.0, -22.0], ["craben_lullaby", 77.0, 83.0, -14.0], ["october", 83.0, 94.0, -14.0], ["tube_hum", 83.0, 93.9, -26.0], ["night_wind", 94.6, 104.0, -20.0],
	]
	airs = {
		"black": [Color.BLACK, Color.BLACK, 0.0, Color.BLACK, 0.0],
		"evening": [Color(1.0, 0.74, 0.46), Color(0.92, 0.80, 0.76), 0.55, Color(1.0, 0.72, 0.46), 0.003],
		"dusk": [Color(0.16, 0.14, 0.22), Color(0.62, 0.60, 0.78), 0.55, Color(0.18, 0.15, 0.22), 0.012],
		"ward": [Color(0.02, 0.03, 0.03), Color(0.78, 0.88, 0.84), 0.40, Color(0.06, 0.08, 0.08), 0.015],
		"late": [Color(0.01, 0.015, 0.02), Color(0.52, 0.66, 0.74), 0.26, Color(0.02, 0.03, 0.04), 0.04],
		"night": [Color(0.012, 0.018, 0.034), Color(0.46, 0.58, 0.82), 0.34, Color(0.014, 0.02, 0.036), 0.016],
		"moon": [Color(0.05, 0.08, 0.15), Color(0.46, 0.58, 0.84), 0.20, Color(0.01, 0.015, 0.03), 0.03],
		"park": [Color(0.014, 0.022, 0.042), Color(0.46, 0.60, 0.86), 0.34, Color(0.016, 0.024, 0.042), 0.03],
		"candles": [Color.BLACK, Color(0.70, 0.44, 0.30), 0.10, Color(0.02, 0.01, 0.005), 0.05],
		"lounge": [Color(0.01, 0.01, 0.01), Color(0.80, 0.70, 0.56), 0.22, Color(0.03, 0.025, 0.02), 0.03],
		"home": [Color(0.01, 0.01, 0.015), Color(0.62, 0.60, 0.70), 0.22, Color(0.02, 0.02, 0.03), 0.02],
	}


func _build() -> void:
	# The sea, and the sky over it, with the sun low.
	var water := PlaneMesh.new()
	water.size = Vector2(1600.0, 801.2)
	water.center_offset = Vector3(0, 0, -399.4)
	var sea := ShaderMaterial.new()
	sea.shader = preload("res://assets/shaders/clip_sea.gdshader")
	_add("Sea", water, sea).position.y = 0.0
	var dome := SphereMesh.new()
	dome.radius = 860.0
	dome.height = 1720.0
	dome.radial_segments = 32
	dome.rings = 24
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://assets/shaders/dawn_sky.gdshader")
	sky.set_shader_parameter("toward", Vector3(-0.28, 0.10, -1.0))
	# Under the water, which is see-through where it meets the sand.
	sky.render_priority = -10
	_add("Sky", dome, sky)
	_shine("Evening", Color(1.0, 0.74, 0.46), 1.5, Vector3(-14, 195, 0))
	# Craben from the street.
	_shine("Street", Color(0.55, 0.66, 1.0), 0.35, Vector3(-40, 30, 0))
	_hang("Street", Vector3(0, 2.9, 3.4), Color(1.0, 0.88, 0.66), 3.2, 9.0)
	_hang("Street", Vector3(0, 1.6, 1.4), Color(1.0, 0.88, 0.66), 1.6, 7.0)
	for x: float in [-11.0, 11.0]:
		_hang("Street", Vector3(x, 4.3, 8.8), Color(1.0, 0.82, 0.55), 2.4, 10.0)
	var blue := _hang("Street", Vector3(0, 3.0, 9.0), Color(0.3, 0.45, 1.0), 0.0, 16.0)
	blue.name = "Blue"
	_sign("Street", "CRABEN HOSPITAL", Vector3(0, 4.35, 4.56), 0.95, Color(0.95, 0.86, 0.66))
	_sign("Street", "EMERGENCY", Vector3(0, 3.48, 4.56), 0.34, Color(0.95, 0.30, 0.22))
	var car: Node3D = (load(AMBULANCE) as PackedScene).instantiate()
	car.name = "Car"
	_places.add_child(car)
	for solid: Node in car.find_children("*", "CollisionShape3D", true, false):
		solid.set("disabled", true)
	# Emergency.
	for x: float in [-3.6, 0.0, 3.6]:
		_hang("Bay", Vector3(x, 2.7, 0.4), Color(0.88, 1.0, 0.95), 1.3, 6.5)
	_hang("Late", Vector3(0.0, 2.9, 0.2), Color(0.85, 0.97, 1.0), 4.5, 6.0, Vector3(0.0, 0.0, 0.1), 32.0, true)
	# Her room: only the moon.
	_hang("Moon", Vector3(0.4, 3.4, -5.2), Color(0.55, 0.70, 1.0), 9.0, 13.0, Vector3(-0.1, 0.4, 0.6), 24.0, true)
	_hang("Moon", Vector3(1.2, 1.6, 1.4), Color(0.45, 0.58, 0.85), 0.5, 3.6)
	_shine("Park", Color(0.55, 0.68, 1.0), 0.4, Vector3(-35, 30, 0))
	_hang("Park", Vector3(-3.6, 3.7, -4.0), Color(1.0, 0.84, 0.56), 5.0, 12.0)
	_sign("Park", "LUNETA PARK", Vector3(2.6, 1.75, -8.9), 0.5, Color(0.80, 0.80, 0.74))
	_hang("Candles", Vector3(0, 0.55, 0.3), Color(1.0, 0.58, 0.26), 2.6, 5.5)
	_hang("Candles", Vector3(0, 0.45, -0.7), Color(1.0, 0.52, 0.22), 1.6, 4.5)
	_hang("Candles", Vector3(0, 0.30, 0.0), Color(1.0, 0.10, 0.08), 0.0, 2.2)
	for x: float in [-2.4, 2.4]:
		_hang("Newborns", Vector3(x, 2.5, -2.2), Color(0.92, 1.0, 0.96), 1.3, 6.0)
	_hang("Newborns", Vector3(0.0, 2.4, 2.4), Color(0.80, 0.90, 0.95), 0.6, 5.0)
	_sign("Newborns", "NEWBORNS", Vector3(0, 2.5, 0.08), 0.26, Color(0.20, 0.32, 0.30))
	_hang("Lounge", Vector3(0, 1.95, 0), Color(1.0, 0.84, 0.58), 3.0, 5.0)
	_hang("Lounge", Vector3(0.4, 2.4, 2.0), Color(0.85, 0.80, 0.75), 0.5, 5.0)
	_hang("Home", Vector3(1.05, 1.45, -0.1), Color(1.0, 0.76, 0.46), 2.2, 4.5)
	_hang("Home", Vector3(-1.6, 1.9, 1.4), Color(0.45, 0.58, 0.90), 0.8, 4.5)
	# The virus: a drop that is alive.
	var tar := StandardMaterial3D.new()
	tar.albedo_color = Color(0.012, 0.012, 0.016)
	tar.roughness = 0.08
	tar.metallic_specular = 0.9
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 16
	ball.rings = 10
	for i in 6:
		_add("Drop%d" % i, ball, tar)
	for i in 3:
		var copy := (_piece("Cup") as MeshInstance3D).duplicate()
		copy.name = "Cup%d" % i
		_piece("Cup").get_parent().add_child(copy)
	for i in 2:
		var copy := (_piece("Swing") as MeshInstance3D).duplicate()
		copy.name = "Swing%d" % i
		_piece("Swing").get_parent().add_child(copy)
	_invite("guard2", load(PEOPLE % "guard"))


func _small(one: Node3D) -> void:
	one.scale = Vector3.ONE * BOY


# ---------------------------------------------------------------- the shots
func _at_sea(t: float) -> void:
	_open(["Beach"], "Evening")
	$Places/Sea.visible = true
	$Places/Sky.visible = true
	_shade($Places/Sea, "clock", t)


## He builds a castle, and she goes over to the stall.
func _beach(since: float, t: float) -> void:
	_at_sea(t)
	_stand(_who("boy"), Vector3(0.62, 0.05, 2.20), 0.25, "Plays", t)
	_small(_who("boy"))
	_stand(_who("fiona"), Vector3(1.6, 0.20, 3.6) + Vector3(0.83, 0.0, 0.93) * 1.15 * since * 0.75, atan2(0.83, 0.93), "Walk", t * 0.95)


## Shoes, a towel, a castle, and nobody.
func _empty(_since: float, t: float) -> void:
	_at_sea(t)


func _rescue(since: float, t: float) -> void:
	_at_sea(t)
	var deep := lerpf(-6.6, -1.4, since / 5.8)
	var at := Vector3(-0.9, minf(-0.05, 0.02 + deep * 0.105), deep)
	var harry := _who("harry")
	_stand(harry, at, 0.35, "Carry", t)
	var boy := _who("boy")
	_carried(boy, harry, t)


## Across his arms, with his head at the left one.
func _carried(boy: Node3D, by: Node3D, t: float) -> void:
	var left := _bone(by, "LeftHand").origin
	var right := _bone(by, "RightHand").origin
	var along := (left - right).normalized()
	_act(boy, "Sleeps", t)
	boy.visible = true
	# His length lies along the arms, and he looks up.
	var turned := Basis(along.cross(Vector3.UP), along, Vector3.UP)
	boy.transform = Transform3D(turned.orthonormalized().scaled_local(Vector3.ONE * BOY), (left + right) / 2.0 - along * 0.62 + Vector3(0, 0.10, 0))


func _arrival(since: float, t: float) -> void:
	_open(["Craben", "CrabenLights"], "Street")
	var car: Node3D = $Places/Car
	var u := clampf(since / 3.6, 0.0, 1.0)
	_put(car, Vector3(lerpf(21.0, 3.2, 1.0 - pow(1.0 - u, 2.2)), 0, 8.6))
	car.rotation.y = PI / 2.0
	_blue(Vector3(car.position.x - 1.5, 3.2, 8.6), t, Color(1.0, 0.16, 0.10))


func _blue(at: Vector3, t: float, color: Color) -> void:
	var lamp: Light3D = $Places/Lamps/Street/Blue
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = 5.0 * maxf(0.0, sin(t * 9.0))


func _in_bed(t: float) -> void:
	var boy := _who("boy")
	_act(boy, "Sleeps", t)
	boy.visible = true
	boy.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)).scaled_local(Vector3.ONE * BOY), Vector3(0, 0.775, 0.42))


## She stands at his bed. Two doctors walk by.
func _help(since: float, t: float) -> void:
	_open(["Bay", "BayLights", "Blanket"], "Bay")
	_put(_piece("Blanket"), Vector3.ZERO)
	_in_bed(t)
	_stand(_who("fiona"), Vector3(0.72, 0, -0.05), 0.25, "Beg", since + 0.4)
	var on := since * 1.22
	_stand(_who("brian"), Vector3(-3.4 + on, 0, 1.55), PI / 2.0, "Strolls", t)
	_stand(_who("lady"), Vector3(6.2 - on, 0, 2.15), -PI / 2.0, "Walk", t + 0.3)
	_stand(_who("doc"), Vector3(6.9 - on, 0, 1.60), -PI / 2.0, "Strides", t)


## Bella does not even look up.
func _wait(since: float, t: float) -> void:
	_open(["Bay", "BayLights"], "Bay")
	_stand(_who("bella"), Vector3(-4.15, 0, 4.15), PI - 0.35, "Waits", since)
	_stand(_who("lady"), Vector3(-6.3, 0, 4.9 - 0.0 * since), PI / 2.0, "Walk", 0.27)
	var on := 1.2 * since
	_stand(_who("doc"), Vector3(-7.4 + on * 0.85, 0, 5.3), PI / 2.0, "Strides", t)
	_who("lady").position = Vector3(-6.6 + on * 0.85, 0, 5.5)
	_act(_who("lady"), "Walk", t)


## Only the lamp over the bed is on. The blanket covers him.
func _too_late(since: float, _t: float) -> void:
	_open(["Bay", "Blanket"], "Late")
	var sheet := _piece("Blanket")
	sheet.visible = true
	sheet.transform = Transform3D(Basis().scaled(Vector3(1.0, 1.0, 1.32)), Vector3(0, 0, -0.14))
	_stand(_who("fiona"), Vector3(0.86, 0, 0.10), -PI / 2.0, "Bowed", since)


func _led_away(since: float, t: float) -> void:
	_open(["Craben", "CrabenLights"], "Street")
	$Places/Lamps/Street/Blue.light_energy = 0.0
	var at := Vector3(0, 0.0, 6.2 + 0.8 * since)
	_stand(_who("fiona"), at, 0.0, "Led", t)
	_stand(_who("guard"), at + Vector3(0.58, 0, -0.10), 0.0, "Leads", t + 0.2)
	_stand(_who("guard2"), at + Vector3(-0.58, 0, -0.12), 0.0, "Leads", t + 0.75)


func _alone(since: float, _t: float) -> void:
	_open(["Bedroom"], "Moon")
	_stand(_who("fiona"), Vector3(0.0, 0.02, 0.32), 0.12, "Sits", since)


func _park(since: float, t: float) -> void:
	_open(["Park", "ParkLights"], "Park")
	for i in 3:
		var swing := _piece("Swing" if i == 2 else "Swing%d" % i)
		_put(swing, Vector3(-1.6 + 1.6 * i, 2.6, 0))
		# The one in the middle still moves, less and less.
		swing.rotation.x = [0.03, 0.42 * exp(-since * 0.22), 0.05][i] * sin(t * [1.9, 2.2, 2.0][i])


func _candles(t: float) -> Node3D:
	var lamps := _open(["Rite", "RiteLights"], "Candles")
	var flicker := 0.90 + 0.10 * sin(t * 13.0) * sin(t * 7.7)
	lamps.get_child(0).light_energy = 2.6 * flicker
	lamps.get_child(1).light_energy = 1.6 * (1.8 - flicker)
	return lamps


func _rite(since: float, t: float) -> void:
	_candles(t).get_child(2).light_energy = 1.4 * smoothstep(3.0, 5.0, since)
	_stand(_who("fiona"), Vector3(0, 0, -0.75), 0.0, "Rite", since * 1.5)


## In the bowl something black rises, and it beats.
func _virus(since: float, t: float) -> void:
	_candles(t).get_child(2).light_energy = 1.2 + 0.9 * maxf(0.0, sin(t * 5.2))
	_stand(_who("fiona"), Vector3(0, 0, -0.75), 0.0, "Rite", 7.9)
	var grown := smoothstep(0.0, 3.6, since)
	var beat := 1.0 + 0.10 * pow(maxf(0.0, sin(t * 5.2)), 4.0)
	for i in 6:
		var drop: MeshInstance3D = $Places.get_node("Drop%d" % i)
		drop.visible = true
		if i == 0:
			drop.position = Vector3(0, 0.13, 0)
			drop.scale = Vector3(0.34, 0.04 + 0.10 * grown, 0.34) * beat
		else:
			var a := i * TAU / 5.0 + 0.3 * t
			var rises := grown * (0.10 + 0.045 * sin(t * 1.7 + i * 2.1))
			drop.position = Vector3(sin(a) * 0.065, 0.14 + rises, cos(a) * 0.065)
			drop.scale = Vector3(0.05, 0.10 + 1.2 * rises, 0.05) * beat


## A police car goes by. The woman in the white coat walks on.
func _hunted(since: float, t: float) -> void:
	_open(["Craben", "CrabenLights"], "Street")
	_stand(_who("newcomer"), Vector3(0.35, 0, 8.6 - 0.9 * since), PI, "Tray", t)
	_blue(Vector3(lerpf(-20.0, 24.0, since / 6.0), 1.6, 15.5), t, Color(0.25, 0.42, 1.0))


## From behind, at the window of the newborns. One crib in front is empty.
func _nursery(since: float, _t: float) -> void:
	_open(["Newborns", "NewbornsLights"], "Newborns")
	_stand(_who("newcomer"), Vector3(-1.05, 0, 0.75), PI - 0.45, "LooksIn", since)


func _tray_of_cups(at: Vector3) -> void:
	_put(_piece("CupTray"), at)
	for i in 3:
		_put(_piece("Cup%d" % i), at + CUPS[i])


## Black into black.
func _cup(since: float, _t: float) -> void:
	_open(["Lounge", "LoungeLights"], "Lounge")
	$Places/Lamps/Lounge.get_child(0).light_energy = 3.0
	_tray_of_cups(Vector3(0, 0.775, 0))
	var top := Vector3(0, 0.775, 0) + CUPS[1] + Vector3(0, 0.069, 0)
	for i in 3:
		var falls := (since - 1.2 - 0.7 * i) / 0.42
		var drop: MeshInstance3D = $Places.get_node("Drop%d" % i)
		drop.visible = falls > -0.9 and falls < 1.0
		drop.position = top + Vector3(0.004 * i, 0.20 - 0.20 * pow(maxf(falls, 0.0), 2.0), 0)
		drop.scale = Vector3(0.010, 0.016 + 0.008 * clampf(falls + 0.9, 0.0, 1.0), 0.010)
	# It spreads on the coffee, thin, and it moves.
	for i in range(3, 6):
		var spot: MeshInstance3D = $Places.get_node("Drop%d" % i)
		var spread := smoothstep(1.6 + 0.7 * (i - 3), 4.2, since)
		spot.visible = spread > 0.0
		var a := i * 2.1 + since * 0.9
		spot.position = top + Vector3(sin(a) * 0.012, -0.0005, cos(a) * 0.012)
		spot.scale = Vector3(0.036 * spread + 0.004 * sin(since * 6.0 + i) * spread, 0.0025, 0.030 * spread)


func _drink(since: float, t: float) -> void:
	_open(["Lounge", "LoungeLights"], "Lounge")
	_put(_piece("CupTray"), Vector3(0, 0.775, 0.1))
	var when := since * 1.28
	var them: Array[Node3D] = [_who("doc"), _who("bella"), _who("brian")]
	for i in 3:
		_stand(them[i], [Vector3(-0.95, 0, -0.85), Vector3(0.05, 0, -1.0), Vector3(0.98, 0, -0.75)][i], [0.25, 0.0, -0.3][i], "Drinks", when)
		var hand := _bone(them[i], "RightMiddleProximal")
		var cup := _piece("Cup%d" % i)
		cup.visible = true
		var falls := maxf(0.0, when - 7.6 - 0.3 * i)
		var tilt := smoothstep(1.4 + 0.3 * i, 2.4 + 0.3 * i, when) * smoothstep(4.0, 3.4, when)
		cup.transform = Transform3D(Basis(Vector3.RIGHT, -0.9 * tilt + falls * 3.0), hand.origin + Vector3(0.0, -0.03 - 4.9 * falls * falls, 0.05))
		cup.visible = cup.position.y > 0.03
	# The lamp does not hold.
	var weak := smoothstep(5.0, 6.2, since)
	var on := 1.0 - weak * (0.45 + 0.45 * sin(t * 23.0) * sin(t * 7.3))
	on *= float(since < 6.5)
	$Places/Lamps/Lounge.get_child(0).light_energy = 3.0 * on
	$Places/Lamps/Lounge.get_child(1).light_energy = 0.5 * on
	_piece("LoungeLights").visible = on > 0.3
	_dim(smoothstep(6.45, 6.55, since))


func _call(since: float, t: float) -> void:
	_open(["Harrys", "HarrysLights"], "Home")
	var harry := _who("harry")
	_stand(harry, Vector3(0.05, 0, 0.12), PI - 0.10, "Phone", since)
	var hand := _bone(harry, "RightMiddleProximal")
	var head := _bone(harry, "Head")
	var receiver := _piece("Receiver")
	receiver.visible = true
	receiver.transform = Transform3D(head.basis.orthonormalized() * Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, 0.25), hand.origin)
	$Places/Lamps/Home.get_child(0).light_energy = 2.2 * (0.97 + 0.03 * sin(t * 11.0))


func _title(since: float, _t: float) -> void:
	_card.show()
	_card.modulate.a = smoothstep(0.35, 0.9, since) * smoothstep(3.5, 3.0, since)
