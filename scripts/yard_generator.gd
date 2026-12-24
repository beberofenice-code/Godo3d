class_name YardGenerator
extends Generator
## Generator F in the yard, sheet 00. It feeds the ward. The crank does nothing until its fuse is in the box beside the
## ambulance doors, see fuse_box.gd.

## By hand. Not when a save is loaded.
signal cranked

const SHAKE := 0.006

var fused := false

var _time := 0.0

@onready var _housing: Node3D = $Housing
@onready var _red: Node3D = $Housing/Red
@onready var _smoke: CPUParticles3D = $Smoke


func _process(delta: float) -> void:
	super(delta)
	if running:
		_time += delta
		_housing.position = Vector3(sin(_time * 71.0), absf(sin(_time * 53.0)), sin(_time * 61.0)) * SHAKE


func put_fuse_in() -> void:
	fused = true
	_red.visible = not running


func get_prompt(player: Player) -> String:
	return super(player) if fused and not running else "" if _busy else "Look at the generator"


func interact(player: Player) -> void:
	if running:
		player.hud.show_message("It roars and shakes, all on its own. A cable runs up the wall to the second floor.")
	elif not fused:
		player.hud.show_message("The crank turns, but nothing sparks. The plate says: FUSE BOX BY THE AMBULANCE DOORS.")
	else:
		await super(player)
		if running:
			player.hud.show_message("It catches and roars. The ward has power. And everybody has heard it.")


func run() -> void:
	if running:
		return
	super()
	_red.visible = false
	_smoke.emitting = true
	if _busy:
		cranked.emit()


func save_state() -> Dictionary:
	return {"running": running}


func load_state(state: Dictionary) -> void:
	if state.get("running") == true:
		run()


## In co-op somebody else has cranked it.
func take_state(state: Dictionary) -> void:
	if state.running and not running:
		_start.play()
		run()
