extends OmniLight3D
## The chapel's window lamps, seen under its doors: violet, then amber, then dark.

const VIOLET := Color("8a5cb0")
const AMBER := Color("c28438")
const PERIOD := 9.0

var _time := 0.0

@onready var _energy := light_energy
@onready var _gap: StandardMaterial3D = ($"../Gap" as CSGBox3D).material


func _process(delta: float) -> void:
	_time = fmod(_time + delta, PERIOD)
	var part := _time / PERIOD
	# A third of the round each, fading in and out.
	light_color = VIOLET if part < 1.0 / 3.0 else AMBER
	var strength := sin(fmod(part * 3.0, 1.0) * PI) if part < 2.0 / 3.0 else 0.0
	light_energy = _energy * strength
	_gap.albedo_color = Color.BLACK.lerp(light_color, strength)
