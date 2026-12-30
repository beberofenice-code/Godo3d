class_name Sounds
extends RefCounted
## The short sounds of doors, locks, steps, things and menus. Who makes one needs no node for it in the scene: its player
## is made the first time. tools/build_sounds.py mixes them, most from free recordings (tools/recordings/kenney).

const ALL: Dictionary[String, AudioStream] = {
	"storm_bolt": preload("res://assets/bagakay/sounds/storm_bolt.wav"),
	"storm_charge": preload("res://assets/bagakay/sounds/storm_charge.wav"),
	"storm_big": preload("res://assets/bagakay/sounds/storm_big.wav"),
	"storm_cell": preload("res://assets/bagakay/sounds/storm_cell.wav"),
	"storm_wake": preload("res://assets/bagakay/sounds/storm_wake.wav"),
	"ice_slides": preload("res://assets/bagakay/sounds/ice_slides.wav"),
	"man_screams": preload("res://assets/bagakay/sounds/man_screams.wav"),
	"tower_siren": preload("res://assets/bagakay/sounds/tower_siren.wav"),
	"giant_roars": preload("res://assets/bagakay/sounds/giant_roars.wav"),
	"steel_step": preload("res://assets/bagakay/sounds/steel_step.wav"),
	"steel_hit": preload("res://assets/bagakay/sounds/steel_hit.wav"),
	"giant_slams": preload("res://assets/bagakay/sounds/giant_slams.wav"),
	"giant_reaches": preload("res://assets/bagakay/sounds/giant_reaches.wav"),
	"locker": preload("res://assets/bagakay/sounds/locker.wav"),
	"jeep_horn": preload("res://assets/bagakay/sounds/jeep_horn.wav"),
	"jeep_calls": preload("res://assets/bagakay/sounds/jeep_calls.wav"),
	"doorbell_last": preload("res://assets/bagakay/sounds/doorbell_last.wav"),
	"big_roars": preload("res://assets/bagakay/sounds/big_roars.wav"),
	"doorbell": preload("res://assets/bagakay/sounds/doorbell.wav"),
	"rope": preload("res://assets/bagakay/sounds/rope.wav"),
	"board_snap": preload("res://assets/sounds/board_snap.wav"),
	"knock": preload("res://assets/bagakay/sounds/knock.wav"),
	"door_open": preload("res://assets/sounds/door_open.wav"),
	"door_shut": preload("res://assets/sounds/door_shut.wav"),
	"door_slam": preload("res://assets/sounds/door_slam.wav"),
	"door_locked": preload("res://assets/sounds/door_locked.wav"),
	"bolt": preload("res://assets/sounds/bolt.wav"),
	"key_turn": preload("res://assets/sounds/key_turn.wav"),
	"chain_cut": preload("res://assets/sounds/chain_cut.wav"),
	"chain_pull": preload("res://assets/sounds/chain_pull.wav"),
	"gate_squeal": preload("res://assets/sounds/gate_squeal.wav"),
	"gate_lock": preload("res://assets/sounds/gate_lock.wav"),
	"gate_locked": preload("res://assets/sounds/gate_locked.wav"),
	"reader_yes": preload("res://assets/sounds/reader_yes.wav"),
	"reader_no": preload("res://assets/sounds/reader_no.wav"),
	"lever": preload("res://assets/sounds/lever.wav"),
	"take": preload("res://assets/sounds/take.wav"),
	"take_key": preload("res://assets/sounds/take_key.wav"),
	"take_metal": preload("res://assets/sounds/take_metal.wav"),
	"paper": preload("res://assets/sounds/paper.wav"),
	"cloth": preload("res://assets/sounds/cloth.wav"),
	"lamp_click": preload("res://assets/sounds/lamp_click.wav"),
	"menu_click": preload("res://assets/sounds/menu_click.wav"),
	"radio_call": preload("res://assets/sounds/radio_call.wav"),
	"knocked_down": preload("res://assets/sounds/knocked_down.wav"),
	"bandage": preload("res://assets/sounds/bandage.wav"),
	"gunshot": preload("res://assets/sounds/gunshot.wav"),
	"gun_click": preload("res://assets/sounds/gun_click.wav"),
	"gun_load": preload("res://assets/sounds/gun_load.wav"),
	"keypad": preload("res://assets/sounds/keypad.wav"),
	"no_entry": preload("res://assets/sounds/buzzer.wav"),
	"breaker": preload("res://assets/sounds/breaker_trip.wav"),
	"power_down": preload("res://assets/sounds/power_down.wav"),
	"door_bang": preload("res://assets/sounds/door_bang.wav"),
	"door_burst": preload("res://assets/sounds/door_burst.wav"),
	"film": preload("res://assets/sounds/film_slide.wav"),
	"glass_break": preload("res://assets/sounds/glass_break.wav"),
	"tap_turns": preload("res://assets/sounds/tap_turns.wav"),
	"wall_bang": preload("res://assets/sounds/wall_bang.wav"),
	"engine_start": preload("res://assets/sounds/engine_start.wav"),
	"monitors_on": preload("res://assets/sounds/monitors_on.wav"),
	"drawer_knock": preload("res://assets/sounds/drawer_knock.wav"),
	"chair_scrape": preload("res://assets/sounds/chair_scrape.wav"),
	"veins_slither": preload("res://assets/sounds/veins_slither.wav"),
	"steam": preload("res://assets/sounds/steam.wav"),
	"hair_burns": preload("res://assets/sounds/hair_burns.wav"),
	"freezer_shut": preload("res://assets/sounds/freezer_shut.wav"),
	"wall_breaks": preload("res://assets/sounds/wall_breaks.wav"),
	"paddles_load": preload("res://assets/sounds/paddles_load.wav"),
	"paddles_shock": preload("res://assets/sounds/paddles_shock.wav"),
	"fire_burst": preload("res://assets/sounds/fire_burst.wav"),
	"box_moon": preload("res://assets/sounds/box_moon.wav"),
	"box_star": preload("res://assets/sounds/box_star.wav"),
	"box_bird": preload("res://assets/sounds/box_bird.wav"),
	"craben_lullaby": preload("res://assets/sounds/craben_lullaby.wav"),
	"foams_over": preload("res://assets/sounds/foams_over.wav"),
	"crash_cot": preload("res://assets/sounds/crash_cot.wav"),
	"cold_drawer": preload("res://assets/sounds/cold_drawer.wav"),
	"growth": preload("res://assets/sounds/growth.wav"),
	"swish": preload("res://assets/sounds/swish.wav"),
	"chapel_chord": preload("res://assets/sounds/chapel_chord.wav"),
	"landing": preload("res://assets/sounds/landing.wav"),
	"splash": preload("res://assets/sounds/splash.wav"),
	"blade_clink": preload("res://assets/sounds/blade_clink.wav"),
	"car_falls": preload("res://assets/sounds/car_falls.wav"),
	"engine_loop": preload("res://assets/sounds/engine_loop.wav"),
	"siren": preload("res://assets/sounds/siren.wav"),
	"gurney": preload("res://assets/sounds/gurney.wav"),
	"cut_to_black": preload("res://assets/sounds/cut_to_black.wav"),
	"drawer": preload("res://assets/sounds/drawer.wav"),
	"shotgun": preload("res://assets/sounds/shotgun.wav"),
	"bed_rolls": preload("res://assets/sounds/bed_rolls.wav"),
	"match": preload("res://assets/sounds/match.wav"),
	"house_falls": preload("res://assets/sounds/house_falls.wav"),
	"mother_laugh": preload("res://assets/characters/mother/sounds/laugh.wav"),
	"mother_cries": preload("res://assets/characters/mother/sounds/cry.wav"),
	"mother_scissors": preload("res://assets/characters/mother/sounds/scissors.wav"),
	"mother_drops": preload("res://assets/characters/mother/sounds/drops.wav"),
	"mother_hums": preload("res://assets/characters/mother/sounds/hums.wav"),
	"bella_bell": preload("res://assets/characters/bella/sounds/bell.wav"),
	"boot_1": preload("res://assets/sounds/boot_1.wav"),
	"boot_2": preload("res://assets/sounds/boot_2.wav"),
	"boot_3": preload("res://assets/sounds/boot_3.wav"),
	"boot_4": preload("res://assets/sounds/boot_4.wav"),
	"boot_5": preload("res://assets/sounds/boot_5.wav"),
}
const BOOTS := 5
## How loud a step is, in dB: crouched, walking, running. Under those of what hunts him, which he has to hear.
const STEP_DB := Vector3(-16.0, -8.0, -4.0)
## Steps and doors never sound twice quite the same.
const VARIES := 0.06
const BUS := &"SFX"

static var _last_boot := 0
static var _menu: AudioStreamPlayer


## Somewhere in the building, at a place seen from `who`. far: how far off it can be heard, in m.
static func at(who: Node3D, sound: String, place := Vector3.ZERO, loud := 0.0, far := 24.0) -> void:
	var one: AudioStreamPlayer3D = who.get_node_or_null(_name(sound))
	if one == null:
		one = AudioStreamPlayer3D.new()
		one.name = _name(sound)
		one.stream = ALL[sound]
		one.bus = BUS
		one.unit_size = 4.0
		one.max_polyphony = 2
		who.add_child(one)
	one.position = place
	one.volume_db = loud
	one.max_distance = far
	one.pitch_scale = randf_range(1.0 - VARIES, 1.0 + VARIES)
	one.play()


## In his own hands or on his own body: the same on both sides.
static func on(who: Node, sound: String, loud := 0.0) -> void:
	var one: AudioStreamPlayer = who.get_node_or_null(_name(sound))
	if one == null:
		one = AudioStreamPlayer.new()
		one.name = _name(sound)
		one.stream = ALL[sound]
		one.bus = BUS
		one.max_polyphony = 2
		who.add_child(one)
	one.volume_db = loud
	one.pitch_scale = randf_range(1.0 - VARIES, 1.0 + VARIES)
	one.play()


static func off(who: Node, sound: String) -> void:
	var one: AudioStreamPlayer = who.get_node_or_null(_name(sound))
	if one:
		one.stop()


## One of the boots, never the same twice in a row.
static func boot() -> String:
	_last_boot = (_last_boot + randi_range(1, BOOTS - 1)) % BOOTS
	return "boot_%d" % (_last_boot + 1)


static func step_db(crouched: bool, running: bool) -> float:
	return STEP_DB.x if crouched else STEP_DB.z if running else STEP_DB.y


## Every button of a menu clicks. It goes on while the next screen comes.
static func wire(screen: Node) -> void:
	for button: BaseButton in screen.find_children("*", "BaseButton", true, false):
		if not button.has_meta("clicks"):
			button.set_meta("clicks", true)
			button.pressed.connect(_click.bind(button))


static func _click(button: BaseButton) -> void:
	if not is_instance_valid(_menu):
		_menu = AudioStreamPlayer.new()
		_menu.name = _name("menu_click")
		_menu.stream = ALL["menu_click"]
		_menu.bus = BUS
		_menu.process_mode = Node.PROCESS_MODE_ALWAYS
		button.get_tree().root.add_child(_menu)
	_menu.play()


static func _name(sound: String) -> String:
	return "Sound_" + sound
