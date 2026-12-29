class_name BagakayStory
extends CrabenClip
## What happened before Harry comes to Bagakay, in two clips, one after the other. The script is by the maker of the game,
## docs/story/bagakay.md. The first: Nicole among the patients who were held in Waipu Hospital. The second: the evening in
## her house, several years later. The last pictures are of the town of the level itself, 300 m below.

const HOSPITAL := "res://scenes/clip/craben_sets.scn"
const WARDS := "res://scenes/clip/october_sets.scn"
const HOUSE := "res://scenes/clip/bagakay_sets.scn"
const BODY := preload("res://assets/characters/bagakay/body.tres")
const TAR := preload("res://assets/characters/bagakay/tar.tres")
const OWN := "res://assets/characters/bagakay/%s.glb"
const SOUNDS := "res://assets/bagakay/sounds/%s.wav"
const HERS := "res://assets/characters/bagakay/sounds/%s.wav"
## From up here down to the streets.
const TOWN := Vector3(0, -HIGH_UP, 0)
const SOFA := Vector3(-7.72, 0.0, 24.6)
const BASIN := Vector3(-7.1, 0.0, 16.92)
const MIRROR_Z := 16.2
const BATH_DOOR := Vector3(-7.27, 0.0, 21.87)
## How much of the day there is, in a room in the evening and in the streets afterwards.
const EVENING := 0.10
const AFTER := 1.5

var _pool: MeshInstance3D
var _day := -1.0


func _init() -> void:
	lasts = 111.0
	places = {HOSPITAL: ["Waipu", "WaipuLights"], WARDS: ["Ward", "Stool", "Hallway", "HallwayTubes"], HOUSE: ["HerHouse"]}
	people = ["lady"]
	shots = [
		{"at": 0.0, "play": "_come", "air": "morning", "eye": [Vector3(-3.6, 1.4, 19.5), Vector3(-2.6, 1.5, 17.6)], "look": [Vector3(0.6, 2.8, 0.0), Vector3(0.4, 2.4, 0.0)], "fov": [46.0, 42.0]},
		{"at": 7.0, "play": "_wait", "air": "ward", "eye": [Vector3(1.75, 1.36, -2.3), Vector3(1.62, 1.32, -1.9)], "look": [Vector3(0.40, 1.02, -0.25), Vector3(0.40, 1.04, -0.25)], "fov": [42.0, 38.0]},
		{"at": 13.0, "play": "_shut", "air": "hallway", "eye": [Vector3(-0.42, 1.45, 9.6), Vector3(-0.30, 1.40, 8.6)], "look": [Vector3(0.05, 1.30, 0.0), Vector3(0.05, 1.35, 0.0)], "fov": [44.0, 38.0], "shake": 0.5},
		{"at": 19.0, "play": "_held", "air": "dark", "eye": [Vector3(2.9, 1.10, -3.3), Vector3(2.5, 1.00, -2.8)], "look": [Vector3(0.6, 0.72, -0.6), Vector3(0.6, 0.66, -0.7)], "fov": [44.0, 40.0], "shake": 0.3},
		{"at": 26.4, "play": "_held", "air": "dark", "eye": [Vector3(2.75, 1.45, -2.45), Vector3(2.45, 1.25, -2.15)], "look": [Vector3(1.00, 0.60, -1.00), Vector3(1.20, 0.30, -1.15)], "fov": [42.0, 36.0], "shake": 0.4},
		{"at": 32.0, "play": "_years", "air": "black"},
		{"at": 35.4, "play": "_sofa", "air": "home", "eye": [Vector3(-4.0, 1.50, 22.7), Vector3(-4.7, 1.36, 23.1)], "look": [Vector3(-7.6, 0.92, 24.8), Vector3(-7.6, 0.94, 24.7)], "fov": [46.0, 42.0]},
		{"at": 42.4, "play": "_sofa", "air": "home", "eye": [Vector3(-5.9, 1.18, 25.5), Vector3(-6.2, 1.12, 25.4)], "look": [Vector3(-7.6, 0.96, 24.95), Vector3(-7.55, 0.88, 24.95)], "fov": [44.0, 36.0], "shake": 0.2},
		{"at": 48.4, "play": "_leaves", "air": "home", "eye": [Vector3(-4.3, 1.45, 26.6), Vector3(-4.4, 1.45, 26.2)], "look": [Vector3(-7.2, 1.05, 22.6), Vector3(-7.2, 1.05, 22.2)], "fov": [50.0, 46.0]},
		{"at": 53.0, "play": "_mirror", "air": "bath", "eye": [Vector3(-6.35, 1.56, 18.25), Vector3(-6.50, 1.50, 17.95)], "look": [Vector3(-7.14, 1.40, 16.2), Vector3(-7.14, 1.36, 16.2)], "fov": [50.0, 40.0]},
		{"at": 63.0, "play": "_wonders", "air": "home", "eye": [Vector3(-5.4, 1.36, 26.4), Vector3(-5.5, 1.36, 26.1)], "look": [Vector3(-7.6, 1.0, 24.2), Vector3(-7.6, 1.05, 24.2)], "fov": [46.0, 44.0]},
		{"at": 69.4, "play": "_hour", "air": "black"},
		{"at": 72.4, "play": "_knocks", "air": "home", "eye": [Vector3(-5.2, 1.55, 24.3), Vector3(-5.5, 1.55, 23.9)], "look": [Vector3(-7.25, 1.25, 22.0), Vector3(-7.25, 1.30, 22.0)], "fov": [46.0, 42.0], "shake": 0.2},
		{"at": 78.6, "play": "_opens", "air": "after", "eye": [Vector3(-7.05, 1.30, 25.2), Vector3(-7.15, 1.05, 24.6)], "look": [Vector3(-7.25, 1.25, 20.6), Vector3(-7.25, 1.70, 20.6)], "fov": [48.0, 44.0], "shake": 0.8},
		{"at": 86.6, "play": "_town", "air": "town", "eye": [TOWN + Vector3(14.0, 5.4, 2.6), TOWN + Vector3(10.0, 4.6, 2.2)], "look": [TOWN + Vector3(-14.0, 1.0, -1.0), TOWN + Vector3(-14.0, 1.2, -1.0)], "fov": [50.0, 46.0]},
		{"at": 94.4, "play": "_hidden", "air": "town", "eye": [TOWN + Vector3(50.0, 1.62, -33.4), TOWN + Vector3(50.5, 1.45, -32.7)], "look": [TOWN + Vector3(52.6, 0.7, -30.6), TOWN + Vector3(52.6, 0.7, -30.6)], "fov": [46.0, 42.0], "shake": 0.2},
		{"at": 100.6, "play": "_rings", "air": "town", "eye": [TOWN + Vector3(56.0, 1.6, 0.6), TOWN + Vector3(53.6, 1.6, 0.4)], "look": [TOWN + Vector3(20.0, 2.0, 0.0), TOWN + Vector3(20.0, 2.0, 0.0)], "fov": [50.0, 46.0]},
		{"at": 109.4, "play": "_nothing", "air": "black"},
	]
	lines = [
		[0.8, 6.6, "The survivors, and Nicole among them, had come to\nWaipu Hospital for medical treatment."],
		[7.6, 12.6, "They never expected to be held hostage in there."],
		[13.6, 18.4, "The doors were shut, and nobody could leave."],
		[19.8, 25.8, "Night after night something went through the wards."],
		[26.8, 31.6, "Nicole got out alive.\nBut the virus was already in her."],
		[36.0, 41.8, "Years later Nicole was happy again,\nin her hometown, a small town called Bagakay."],
		[42.8, 48.0, "One night, while she talked with her friend,\nher stomach began to tingle."],
		[48.8, 52.6, "She could not explain it.\nShe went to the bathroom."],
		[54.0, 57.4, "She looked into the mirror."],
		[58.4, 62.8, "Something black was spreading\nacross her stomach."],
		[63.6, 68.6, "Her friend began to wonder\nwhy Nicole took so long."],
		[73.0, 77.8, "\"Nicole? Are you all right in there?\""],
		[80.0, 85.8, "Her eyes were all black. Dark arms with hands\nhad grown out of her back."],
		[87.4, 93.6, "The virus spread through all of Bagakay.\nEven under the sun it stayed cold and dark."],
		[95.0, 100.0, "Only a few people were left,\neach hidden somewhere else."],
		[101.6, 107.6, "And all the time a doorbell rings.\nNobody knows where."],
	]
	stamps = [
		[0.4, 5.6, "WAIPU HOSPITAL  /  1988"], [19.4, 24.4, "WARD 2F  /  NIGHT"], [35.8, 41.4, "BAGAKAY  /  EVENING"], [87.0, 92.0, "BAGAKAY  /  THE NEXT DAY, NOON"],
	]
	cues = [
		[4.6, "door_open", -10.0], [7.4, "cloth", -14.0], [13.4, "door_slam", 0.0], [15.4, "tubes_die", -6.0], [16.4, "tubes_die", -2.0], [17.4, "tubes_die", 0.0],
		[20.6, "bare_step", -10.0], [21.8, "bare_step", -8.0], [23.0, "bare_step", -6.0], [25.0, HERS % "gulp", -10.0], [27.4, "veins_slither", -6.0], [29.4, "growth", -4.0], [31.2, "heartbeat", 0.0], [32.0, "cut_to_black", -2.0],
		[41.4, "cloth", -14.0], [44.2, "heartbeat", -4.0], [45.2, "heartbeat", 0.0], [46.6, "veins_slither", -14.0], [51.2, "door_open", -8.0], [54.6, "drip", -8.0], [56.4, "drip", -10.0], [57.9, "growth", -4.0], [58.6, "veins_slither", -6.0], [60.0, "breath", -4.0], [61.4, "heartbeat", 0.0], [62.2, "heartbeat", 2.0],
		[65.2, "lamp_click", -14.0], [66.2, "lamp_click", -14.0], [67.2, "lamp_click", -14.0], [69.4, "cut_to_black", -4.0], [73.0, SOUNDS % "knock", -2.0], [76.4, "growth", -8.0],
		[79.2, "door_open", -2.0], [79.8, HERS % "nicole_wake", -2.0], [82.4, "veins_slither", 0.0], [84.0, HERS % "nicole_scream", 2.0], [86.6, "cut_to_black", -8.0],
		[96.0, "breath", -8.0], [98.2, HERS % "step", -10.0], [102.2, SOUNDS % "doorbell_far", 2.0], [106.2, SOUNDS % "doorbell_far", 2.0], [109.4, SOUNDS % "doorbell", 0.0],
	]
	beds = [
		["night_wind", 0.0, 7.0, -24.0], ["tube_hum", 7.0, 17.4, -22.0], ["october", 13.0, 32.0, -13.0], ["night_wind", 63.0, 69.4, -26.0], ["october", 53.0, 63.0, -13.0], ["october", 72.4, 86.6, -11.0],
		[SOUNDS % "wind", 86.6, 109.4, -10.0], ["october", 86.6, 109.4, -20.0],
	]
	airs = {
		"black": [Color.BLACK, Color.BLACK, 0.0, Color.BLACK, 0.0],
		"morning": [Color(0.70, 0.74, 0.74), Color(0.86, 0.90, 0.96), 0.62, Color(0.74, 0.77, 0.76), 0.010],
		"ward": [Color(0.9, 0.86, 0.76), Color(1.0, 0.93, 0.82), 0.46, Color(1.0, 0.88, 0.66), 0.010],
		"hallway": [Color(0.02, 0.03, 0.03), Color(0.66, 0.82, 0.80), 0.26, Color(0.03, 0.045, 0.05), 0.05],
		"dark": [Color.BLACK, Color(0.48, 0.62, 0.86), 0.26, Color(0.015, 0.02, 0.035), 0.03],
		"home": [Color(0.010, 0.014, 0.030), Color(1.0, 0.86, 0.70), 0.42, Color(0.05, 0.04, 0.03), 0.004],
		"bath": [Color(0.010, 0.014, 0.030), Color(0.90, 0.96, 1.0), 0.40, Color(0.03, 0.035, 0.04), 0.004],
		"after": [Color.BLACK, Color(0.58, 0.62, 0.80), 0.30, Color(0.010, 0.010, 0.018), 0.03],
		"town": [Color(0.23, 0.25, 0.27), Color(0.66, 0.74, 0.84), 0.70, Color(0.23, 0.25, 0.27), 0.014],
	}


func _build() -> void:
	_shine("Street", Color(1.0, 0.94, 0.82), 0.55, Vector3(-46, -30, 0))
	_sign("Street", "WAIPU HOSPITAL", Vector3(0, 4.35, 4.56), 0.95, Color(0.92, 0.90, 0.78))
	_hang("Ward", Vector3(1.6, 2.5, -2.2), Color(1.0, 0.94, 0.82), 1.8, 6.5)
	_hang("Ward", Vector3(-1.4, 2.3, -4.6), Color(1.0, 0.90, 0.70), 1.6, 6.0)
	for z: float in [0.6, 5.0, 9.4]:
		_hang("Hall", Vector3(0, 2.45, z), Color(0.82, 1.0, 0.94), 1.5, 5.0)
	# The moon through the windows of the ward, and what little comes from the hallway.
	_hang("Night", Vector3(1.9, 2.5, -3.4), Color(0.52, 0.66, 1.0), 1.5, 6.5)
	_hang("Night", Vector3(-0.6, 2.2, 0.6), Color(0.45, 0.58, 0.9), 0.7, 4.0)
	_hang("Home", Vector3(-4.6, 2.2, 24.6), Color(1.0, 0.80, 0.54), 2.0, 7.0)
	_hang("Bath", Vector3(-7.0, 2.4, 17.5), Color(0.94, 1.0, 1.0), 1.7, 4.5)
	_hang("Bath", Vector3(-7.0, 2.4, 14.9), Color(0.94, 1.0, 1.0), 1.7, 4.5)
	_hang("After", Vector3(-7.2, 1.0, 19.2), Color(0.50, 0.44, 0.86), 1.6, 4.5)
	_hang("After", Vector3(-6.6, 2.2, 23.6), Color(0.80, 0.78, 0.92), 1.1, 5.0)
	_hang("Town", Vector3.ZERO, Color.BLACK, 0.0, 0.1)
	_invite("Nurse", load("res://assets/characters/october/nurse.glb"))
	_invite("Jose", load("res://assets/characters/october/doctor.glb"))
	for one: Array in [["Nicole", "nicole_before"], ["InGlass", "nicole_before"], ["Friend", "friend"], ["Keeper", "keeper"], ["Teacher", "teacher"], ["Changed", "nicole"], ["Man", "townsman"], ["Woman", "townswoman"], ["Man2", "townsman"]]:
		var body := _invite(one[0], load(OWN % one[1]))
		for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			mesh.set_surface_override_material(0, BODY)
			if mesh.mesh.get_surface_count() > 1:
				mesh.set_surface_override_material(1, TAR)
	var black := ShaderMaterial.new()
	black.shader = preload("res://assets/characters/bagakay/puddle.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.7, 1.7)
	_pool = _add("Pool", plane, black)


func _show(t: float) -> void:
	super(t)
	var wanted: float = {"town": AFTER, "after": 0.05}.get(_shot.air, EVENING)
	if wanted != _day:
		_day = wanted
		RenderingServer.global_shader_parameter_set("bagakay_day", wanted)


func _exit_tree() -> void:
	super()
	RenderingServer.global_shader_parameter_set("bagakay_day", 1.0)


## What has come onto her stomach.
func _stained(who: String, is_there: bool) -> void:
	_part(_who(who), "Stain").visible = is_there


func _leaf(title: String, open: float) -> void:
	var leaf: Node3D = _piece("HerHouse").get_node("Leaf" + title)
	leaf.rotation.y = open


# ---------------------------------------------------------------- the first clip: Waipu Hospital
func _come(since: float, t: float) -> void:
	_open(["Waipu"], "Street")
	for one: Array in [["Nicole", 0.35, 12.2, 0.0], ["lady", -0.75, 13.4, 0.4], ["Keeper", 1.35, 14.6, 0.7]]:
		_stand(_who(one[0]), Vector3(one[1], 0, one[2] - 1.05 * since), PI, "Walk", t + one[3])
	_stained("Nicole", false)
	_dim(smoothstep(0.8, 0.0, since))


func _wait(_since: float, t: float) -> void:
	_open(["Ward", "Stool"], "Ward")
	_put($Places/Sets/Stool, Vector3(1.30, 0, -0.30))
	_stand(_who("Nicole"), Vector3(0.36, 0, -0.30), PI / 2.0, "Sit", t)
	_stand(_who("Jose"), Vector3(1.28, 0, -0.30), -PI / 2.0, "Bandage", _since)
	_stained("Nicole", false)


## The doors at the end fall shut, and the lamps die, one after the other, toward us.
func _shut(since: float, t: float) -> void:
	var lamps := _open(["Hallway", "HallwayTubes"], "Hall")
	for i in 3:
		var dies := 2.4 + i * 1.0
		(lamps.get_child(i) as Light3D).light_energy = 1.5 * (0.0 if since > dies else 0.4 + 0.6 * float(sin(t * 31.0) > -0.2) if since > dies - 0.5 else 1.0)
	_piece("HallwayTubes").visible = since < 4.4
	_stand(_who("lady"), Vector3(0.35, 0, 3.6 + since * 0.9), 0.0, "Walk", t)
	_stand(_who("Nicole"), Vector3(-0.35, 0, 2.9 + since * 0.9), 0.0, "Walk", t + 0.3)
	_stained("Nicole", false)
	_dim(smoothstep(5.2, 5.8, since))


## In the dark, on the floor beside the beds.
func _held(_since: float, t: float) -> void:
	_open(["Ward"], "Night")
	var late := t - 19.0
	_stand(_who("Nicole"), Vector3(0.95, 0, -1.05), 2.1, "Huddles", late)
	_stained("Nicole", false)
	_stand(_who("Keeper"), Vector3(-0.35, 0, -2.6), 1.6, "Cower", late)
	if late < 7.4:
		_stand(_who("Nurse"), Vector3(-1.75 + 0.22 * late, 0, 0.30), PI / 2.0, "Alone", late * 1.35)
	_pool.visible = late > 7.4
	_pool.position = Vector3(1.40, 0.03, -1.40)
	_pool.rotation.y = 0.6
	_shade(_pool, "grown", smoothstep(7.4, 12.2, late))
	_dim(smoothstep(12.4, 13.0, late))


func _years(since: float, _t: float) -> void:
	_write_card("SEVERAL YEARS LATER", "THE TOWN OF BAGAKAY", since, 3.4)


func _write_card(title: String, where: String, since: float, long: float) -> void:
	%Card.get_node("Title").text = title
	%Card.get_node("Where").text = where
	_card.show()
	_card.modulate.a = smoothstep(0.3, 0.8, since) * smoothstep(long - 0.1, long - 0.6, since)


# ---------------------------------------------------------------- the second clip: that evening
func _at_home() -> void:
	_open(["HerHouse"], "Home")
	_leaf("HerBath", 0.0)
	_leaf("HerRoom", 0.0)
	_leaf("Hers", 0.0)


func _sofa(since: float, t: float) -> void:
	_at_home()
	var said_for := t - 35.4
	# She tells something for a while, and then she stops.
	var when := said_for * 0.75 if said_for < 7.0 else 5.25 + (said_for - 7.0) * 0.46
	_stand(_who("Nicole"), SOFA + Vector3(0, 0, 0.46), PI / 2.0, "Talks", when)
	_stand(_who("Friend"), SOFA - Vector3(0, 0, 0.46), PI / 2.0, "Listens", when)
	_stained("Nicole", false)
	if said_for < 7.0:
		_dim(smoothstep(0.7, 0.0, since))


func _leaves(since: float, t: float) -> void:
	_at_home()
	var gone := clampf(since / 3.4, 0.0, 1.0)
	_leaf("HerBath", 1.5 * smoothstep(2.3, 3.0, since))
	_stand(_who("Nicole"), Vector3(lerpf(-6.6, -7.2, gone), 0, lerpf(24.3, 20.6, gone)), PI, "Walk", t)
	_stand(_who("Friend"), SOFA - Vector3(0, 0, 0.46), PI / 2.0, "Listens", 6.6 + since * 0.3)
	_stained("Nicole", false)


## Behind the frame she stands once more, the other way round.
func _mirror(since: float, _t: float) -> void:
	_open(["HerHouse"], "Bath")
	_leaf("HerBath", 0.0)
	var is_seen := since > 2.0
	for who: String in ["Nicole", "InGlass"]:
		_stand(_who(who), BASIN, PI, "Sees", since)
		_stained(who, is_seen)
	var glass := _who("InGlass")
	glass.transform = Transform3D(Basis.from_scale(Vector3(1, 1, -1)), Vector3(0, 0, 2.0 * MIRROR_Z)) * glass.transform


func _wonders(since: float, _t: float) -> void:
	_at_home()
	_stand(_who("Friend"), SOFA - Vector3(0, 0, 0.46), PI / 2.0, "Wonders", since * 0.95)
	_dim(smoothstep(5.8, 6.4, since))


func _hour(since: float, _t: float) -> void:
	_write_card("AN HOUR LATER", "", since, 3.0)


func _knocks(since: float, _t: float) -> void:
	_at_home()
	_stand(_who("Friend"), BATH_DOOR + Vector3(0.05, 0, 0.72), PI, "Knocks", since)


## The lamps are out. What stands up in there is too tall for the door.
func _opens(since: float, t: float) -> void:
	var lamps := _open(["HerHouse"], "After")
	_leaf("HerBath", 1.9 * smoothstep(0.4, 2.2, since))
	var her := _who("Changed")
	_stand(her, Vector3(-7.25, 0, 20.5), 0.0, "Rise", clampf((since - 1.4) * 0.85, 0.0, 3.95))
	her.transform.basis = her.transform.basis.scaled(Vector3.ONE * 1.25)
	(lamps.get_child(1) as Light3D).light_energy = 1.1 * (0.3 if sin(t * 19.0) * sin(t * 5.3) > 0.35 else 1.0)
	_dim(smoothstep(7.3, 7.9, since))


# ---------------------------------------------------------------- the town of the level
func _town(since: float, t: float) -> void:
	_open([], "Town")
	for one: Array in [["Man", Vector3(3.6, 0, -1.4), -1.9, 0.0], ["Woman", Vector3(-2.0, 0, 1.6), -1.4, 0.5], ["Man2", Vector3(-8.0, 0, -0.6), -1.7, 0.8]]:
		var way := Vector3(sin(one[2]), 0, cos(one[2]))
		_stand(_who(one[0]), TOWN + one[1] + way * 0.62 * since, one[2], "Walk", t * 0.75 + one[3])
	_dim(smoothstep(0.8, 0.0, since))


## Somebody who is still alive, in the third room of the school. If the level is there, its teacher sits there anyway.
func _hidden(_since: float, t: float) -> void:
	_open([], "Town")
	if not get_parent() is Bagakay:
		_stand(_who("Teacher"), TOWN + Vector3(52.6, 0.02, -30.6), 2.2 + PI, "Cower", t)


func _rings(since: float, _t: float) -> void:
	_open([], "Town")
	_dim(smoothstep(8.0, 8.7, since))


func _nothing(_since: float, _t: float) -> void:
	pass
