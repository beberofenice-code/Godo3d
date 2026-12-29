class_name CrabenClip
extends FilmClip
## The frame of the two clips of Craben: opening_clip.gd, how it began, and ending_clip.gd, three years later. Like the one
## of October 1988 it stands far above the hospital, and _show() puts everything where it belongs at one second.

signal finished

const HIGH_UP := 300.0
const PEOPLE := "res://assets/characters/craben_clip/%s.glb"
const SKIP_SHOWS := 3.5
const WARMS_UP := 2
const LONGEST_STEP := 0.2
const BODY_LAYER := 1
const VOICES := "res://assets/voices/clips/%s.wav"
const VOICE_LOUD := 2.0
## While somebody speaks, everything that goes on is so much quieter, in dB.
const GIVES_WAY := 6.0

## What a clip says about itself, in its _init().
## Each one: at, play, air, and eye, look, fov as from and to. A shot may shake.
var shots: Array[Dictionary] = []
## From, to, and what is said.
var lines: Array[Array] = []
var stamps: Array[Array] = []
## Second, sound, dB.
var cues: Array[Array] = []
## Second, and who speaks or tells. Never two at once.
var voices: Array[Array] = []
## Sound, from, to, dB.
var beds: Array[Array] = []
## Behind everything, the light from everywhere, its strength, and the fog.
var airs := {}
## Its scenes with the places, and the pieces out of them.
var places := {}
var people: Array[String] = []
var lasts := 60.0

var _shot: Dictionary = {}
var _beds: Dictionary[String, AudioStreamPlayer] = {}
var _voice := AudioStreamPlayer.new()
var _way := 0.0


func _ready() -> void:
	$Screen.hide()
	_voice.name = "Voice"
	_voice.bus = &"SFX"
	_voice.volume_db = VOICE_LOUD
	add_child(_voice)
	_places.position.y = HIGH_UP
	_black.show()


## Behind a black screen: a phone gets every surface ready when it first sees it, and that must not happen in the middle.
func get_ready() -> void:
	$Screen.show()
	_black.show()
	_skip.hide()
	_card.hide()
	for file: String in places:
		var sets: Node3D = (load(file) as PackedScene).instantiate()
		for piece: Node3D in sets.get_children():
			if piece.name in places[file]:
				piece.owner = null
				sets.remove_child(piece)
				$Places/Sets.add_child(piece)
		sets.free()
	for who in people:
		_invite(who, load(PEOPLE % who))
	_build()
	for thing in _things():
		thing.visible = false
	for cue in cues:
		_get_sound(cue[1])
	for one in voices:
		_get_sound(VOICES % one[1])
	for bed in beds:
		if not _beds.has(bed[0]):
			_beds[bed[0]] = _bed(bed[0])
	_camera.make_current()
	for shot in shots:
		if shot.air == "black":
			continue
		_show(shot.at + 0.7 * (_end_of(shot) - shot.at))
		_line.text = ""
		_stamp.text = ""
		_black.show()
		for i in WARMS_UP:
			await get_tree().process_frame
	_shot = {}


## Its lamps, and whatever else is not in the places.
func _build() -> void:
	pass


func play() -> void:
	time = 0.0
	running = true
	_skip_for = SKIP_SHOWS
	_show(0.0)


func skip() -> void:
	if running:
		skipped = true
		stop()


## Black, and nothing of it goes on.
func stop() -> void:
	running = false
	for thing in _things():
		thing.visible = false
	for sound: AudioStreamPlayer in $Once.get_children() + $Beds.get_children() + [_voice]:
		sound.stop()
	for label: CanvasItem in [_skip, _card]:
		label.hide()
	_line.text = ""
	_stamp.text = ""
	said = ""
	_black.show()
	finished.emit()


func _process(delta: float) -> void:
	if not running:
		return
	var before := time
	# A phone that comes back from a call must not jump ahead.
	time += minf(delta, LONGEST_STEP)
	_skip_for -= delta
	_skip.visible = _skip_for > 0.0
	if time >= lasts:
		stop()
		return
	_show(time)
	_hear(before)


func _input(event: InputEvent) -> void:
	if not running:
		return
	var tapped: bool = event is InputEventMouseButton and event.pressed or event is InputEventScreenTouch and event.pressed
	if event.is_action_pressed("ui_cancel"):
		skip()
	elif tapped or event is InputEventKey and event.pressed and not event.echo:
		if tapped and _skip.visible and _skip.get_global_rect().has_point(event.position):
			skip()
		_skip_for = SKIP_SHOWS
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		skip()


# ---------------------------------------------------------------- one second of it
func _show(t: float) -> void:
	var shot := shots[0]
	for one in shots:
		if t >= one.at:
			shot = one
	if shot != _shot:
		_shot = shot
		for thing in _things():
			thing.visible = false
		var air: Array = airs[shot.air]
		_air.background_color = air[0]
		_air.ambient_light_color = air[1]
		_air.ambient_light_energy = air[2]
		_air.fog_light_color = air[3]
		_air.fog_density = air[4]
		_card.hide()
	_black.visible = shot.air == "black"
	_black.modulate.a = 1.0
	var long := _end_of(shot) - float(shot.at)
	if shot.has("eye"):
		var u := smoothstep(-0.25, 1.15, (t - shot.at) / long)
		var shake: float = shot.get("shake", 0.0)
		var hand := Vector3(sin(t * 9.1) + 0.6 * sin(t * 14.7), sin(t * 11.3) + 0.7 * sin(t * 17.9), 0.0) * 0.011 * shake
		_look((shot.eye[0] as Vector3).lerp(shot.eye[1], u) + hand, (shot.look[0] as Vector3).lerp(shot.look[1], u) + hand * 0.6, lerpf(shot.fov[0], shot.fov[1], u))
	call(shot.play, t - shot.at, t)
	said = ""
	for line in lines:
		if t >= line[0] and t < line[1]:
			said = line[2]
	var stamp := ""
	for line in stamps:
		if t >= line[0] and t < line[1]:
			stamp = _typed(line[2], t - line[0])
	_print(stamp)


func _end_of(shot: Dictionary) -> float:
	for one in shots:
		if one.at > shot.at:
			return one.at
	return lasts


func _hear(before: float) -> void:
	for cue in cues:
		if cue[0] > before and cue[0] <= time or before == 0.0 and cue[0] == 0.0:
			_sound(cue[1], cue[2])
	for one in voices:
		if one[0] > before and one[0] <= time:
			_voice.stream = _get_sound(VOICES % one[1])
			_voice.play()
	_way = move_toward(_way, GIVES_WAY if _voice.playing else 0.0, (time - before) * 20.0)
	for title in _beds:
		var loud := -80.0
		for bed in beds:
			if bed[0] == title and time >= bed[1] and time < bed[2]:
				loud = bed[3] - 26.0 * maxf(smoothstep(bed[1] + 0.7, bed[1], time), smoothstep(bed[2] - 0.5, bed[2], time)) - _way
		var player := _beds[title]
		if loud > -79.0:
			if absf(player.volume_db - loud) > 0.3:
				player.volume_db = loud
			if not player.playing:
				player.play()
		elif player.playing:
			player.stop()


# ---------------------------------------------------------------- how it is done
func _things() -> Array[Node3D]:
	var all: Array[Node3D] = []
	for one: Node in _places.get_children():
		if one == $Places/Sets or one == _cast or one == $Places/Lamps:
			all.append_array(one.get_children())
		else:
			all.append(one)
	return all


func _invite(title: String, body: PackedScene) -> Node3D:
	var one: Node3D = body.instantiate()
	one.name = title
	_cast.add_child(one)
	_learn(one)
	return one


func _who(title: String) -> Node3D:
	return _cast.get_node(title)


func _piece(title: String) -> Node3D:
	return $Places/Sets.get_node(title)


## The pieces and the lamps of one place.
func _open(pieces: Array, lamps: String) -> Node3D:
	var them: Node3D = $Places/Lamps.get_node(lamps)
	_set_up(pieces, them)
	return them


## A lamp of one place. With toward it is a beam, wide in degrees to each side.
func _hang(place: String, at: Vector3, color: Color, strength: float, far: float, toward := Vector3.INF, wide := 45.0, shadow := false) -> Light3D:
	if not $Places/Lamps.has_node(place):
		var group := Node3D.new()
		group.name = place
		$Places/Lamps.add_child(group)
	var lamp: Light3D
	if toward == Vector3.INF:
		var bulb := OmniLight3D.new()
		bulb.omni_range = far
		lamp = bulb
	else:
		var beam := SpotLight3D.new()
		beam.spot_range = far
		beam.spot_angle = wide
		beam.spot_attenuation = 0.7
		beam.shadow_bias = 0.05
		lamp = beam
	lamp.light_color = color
	lamp.light_energy = strength
	$Places/Lamps.get_node(place).add_child(lamp)
	lamp.position = at
	if toward != Vector3.INF:
		var way := (toward - at).normalized()
		lamp.basis = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.98 else Vector3.BACK)
	if shadow:
		lamp.add_to_group("throws_shadows")
	return lamp


## The sun or the moon of one place.
func _shine(place: String, color: Color, strength: float, degrees: Vector3) -> void:
	_hang(place, Vector3.ZERO, color, 0.0, 0.1)
	var light := DirectionalLight3D.new()
	light.light_color = color
	light.light_energy = strength
	light.rotation_degrees = degrees
	$Places/Lamps.get_node(place).add_child(light)


func _add(title: String, mesh: Mesh, skin: Material) -> MeshInstance3D:
	var thing := MeshInstance3D.new()
	thing.name = title
	thing.mesh = mesh
	thing.material_override = skin
	thing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_places.add_child(thing)
	return thing


## Letters on a wall of one place: they come and go with its lamps.
func _sign(place: String, text: String, at: Vector3, height: float, color: Color, turn := 0.0) -> void:
	var letters := Label3D.new()
	letters.font = preload("res://assets/menu/fonts/barlow_condensed_700.woff2")
	letters.font_size = 96
	letters.pixel_size = height / 96.0
	letters.outline_size = 0
	letters.modulate = color
	letters.text = text
	letters.position = at
	letters.rotation.y = turn
	letters.double_sided = false
	$Places/Lamps.get_node(place).add_child(letters)


## Down to black, and back up. share: 0 to 1.
func _dim(share: float) -> void:
	_black.visible = share > 0.0
	_black.modulate.a = clampf(share, 0.0, 1.0)


func _bed(sound: String) -> AudioStreamPlayer:
	var loop: AudioStreamWAV = load(sound if sound.begins_with("res://") else "res://assets/sounds/%s.wav" % sound).duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	var player := AudioStreamPlayer.new()
	player.stream = loop
	player.bus = &"SFX"
	$Beds.add_child(player)
	return player
