class_name TouchControls
extends Control
## The touch side of sheet docs/sketches/ui/04_hud_touch_controls.svg. Left of the line: the move stick. Right of it:
## dragging looks around. The buttons press input actions. Each finger keeps to what it started on.

const ZONE := 0.42
const LOOK_SENSITIVITY := 0.005

const RING := 73.6
const PUCK := 29.0
## Middle of the resting stick, from the safe left edge and the bottom.
const HOME := Vector2(143, -144)

const PAUSE_SIZE := 56.0
## Where the pause square starts, from the safe right edge and the top.
const PAUSE_AT := Vector2(-73, 45)
## Only in co-op: the microphone below it, as wide. See scripts/net/voice.gd.
const MIC_BELOW := 88.0
## Every button takes touches in a circle or square at least this wide.
const TOUCH := 85.0

## LIGHT held this long switches the work light instead of the flashlight.
const HOLD := 0.4

const USE := "interact"
const LIGHT := "light"
## Only there while he has something to fight with, see scripts/fight.gd. Its name says what a tap does.
const ATTACK := "attack"
const JUMP := "jump"
## Name -> label, middle from the safe right edge and the bottom, radius. All but LIGHT are input actions.
const BUTTONS := {
	USE: ["INTERACT", Vector2(-69, -114), 45.5],
	"crouch": ["CROUCH", Vector2(-212, -101), 32.5],
	"run": ["SPRINT", Vector2(-172, -211), 32.5],
	LIGHT: ["LIGHT / GEAR", Vector2(-58, -254), 32.5],
	ATTACK: ["ATTACK", Vector2(-264, -190), 37.0],
	JUMP: ["JUMP", Vector2(-242, -291), 30.0],
}
## Only in co-op, sheet UI 06. Its name stands above it.
const PING := "ping"
const PING_BUTTON := ["PING", Vector2(-156, -302), 27.0]
## In Craben that place is for the gun.
const PING_BY_GUN := ["PING", Vector2(-58, -348), 27.0]
## Only once he has the revolver, in Craben: a red button with a gun on it, and no word. A tap fires.
const SHOOT := "shoot"
const SHOOT_BUTTON := ["", Vector2(-154, -311), 42.0]
const ICONS := {
	SHOOT: preload("res://assets/menu/icons/hud_fire.svg"),
	Revolver.SHOTGUN: preload("res://assets/menu/icons/hud_fire_shotgun.svg"),
	"stormglass": preload("res://assets/menu/icons/hud_fire_storm.svg"),
	PING: preload("res://assets/menu/icons/hud_ping.svg"),
	USE: preload("res://assets/menu/icons/hud_use.svg"),
	"crouch": preload("res://assets/menu/icons/hud_crouch.svg"),
	"run": preload("res://assets/menu/icons/hud_sprint.svg"),
	LIGHT: preload("res://assets/menu/icons/hud_light.svg"),
	JUMP: preload("res://assets/menu/icons/hud_jump.svg"),
}
## Of the ring round ATTACK: how long what he holds still lasts.
const LASTS := Color("d99b38")
const STICK := "stick"
const LOOK := "look"
## Seconds from bright to bright.
const BLINKS := 1.1

const FONT := preload("res://assets/menu/fonts/barlow_condensed_600.woff2")

const GLASS := Color("141a22a8")
const LINE := Color("3a4653")
const HELD := Color("2a3541e0")
const EDGE := Color("5b6a78")
const RED := Color("d93829")
const INK := Color("eef3f8")
## The button of the gun.
const FIRES := Color("a8281d")
const STORM := Color("62e3ff")
const STORM_DARK := Color("0f3f4c")
const WARM := Color("fff1cf")
const TIP := Color("ffd27a")

## Those that are there now.
var buttons := BUTTONS
## What a tip is about just now: a button, STICK or LOOK. See scripts/first_steps.gd.
var pointed_at := "":
	set(to):
		pointed_at = to
		queue_redraw()

var _stick_finger := -1
var _stick_origin := Vector2.ZERO
var _stick_at := Vector2.ZERO
var _look_finger := -1
var _look_by := Vector2.ZERO
var _mic_finger := -1
var _button_fingers := {}
var _light_since := 0.0
var _light_done := false
var _drawn := []

@onready var _hud: Hud = owner
@onready var _player: Player = _hud.owner


func _ready() -> void:
	add_to_group("settings")
	if Network.in_match():
		buttons = BUTTONS.merged({PING: PING_BY_GUN if GameSession.building else PING_BUTTON})
	switch_on(DisplayServer.is_touchscreen_available())


## A level that starts again must not inherit a pressed button.
func _exit_tree() -> void:
	let_go()


func switch_on(on: bool) -> void:
	visible = on
	set_process_input(on)
	set_process(on)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index, event.position)
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _stick_finger:
			_stick_at = event.position
			_push_stick()
		# The thumb that holds ATTACK or SHOOT aims with it, too.
		elif event.index == _look_finger or _button_fingers.get(event.index) in [ATTACK, SHOOT]:
			_look_by += event.relative


func _process(delta: float) -> void:
	if _look_by:
		_player.look(_look_by * LOOK_SENSITIVITY)
		_look_by = Vector2.ZERO
	if _button_fingers.values().has(LIGHT) and not _light_done:
		_light_since += delta
		if _light_since >= HOLD:
			_light_done = true
			_tap_action("work_light")
			Settings.buzz(20)
	if pointed_at:
		queue_redraw()
	if not has(ATTACK):
		_drop(ATTACK)
	var state := [_hud.can_use, _player.crouched, _player.flashlight.visible, _player.winded, _player.fight.belt.hash(), _player.fight.aiming, _player.hauling,
			_mic_is_on(), _mic_hears(), [_player.gun.loaded, _player.gun.spare, snappedf(_player.gun.loaded_part(), 0.05), _player.gun.shells, _player.gun.spare_shells, _player.gun.is_near, snappedf(_player.gun.charged_part(), 0.05)] if _player.gun else []]
	if state != _drawn:
		_drawn = state
		queue_redraw()


func add_gun() -> void:
	buttons = buttons.merged({SHOOT: SHOOT_BUTTON})
	queue_redraw()


## Is this button there now?
func has(button: String) -> bool:
	return button != ATTACK or _player.fight.can_act()


## Its finger has nothing to hold on to any more.
func _drop(button: String) -> void:
	for finger: int in _button_fingers.keys():
		if _button_fingers[finger] == button:
			_button_fingers.erase(finger)
			Input.action_release(button)


## Drops every finger, or Lukas would keep walking through a pause.
func let_go() -> void:
	for action: String in _button_fingers.values():
		if action != LIGHT:
			Input.action_release(action)
	_button_fingers.clear()
	_stick_finger = -1
	_look_finger = -1
	_mic_finger = -1
	_look_by = Vector2.ZERO
	_player.touch_move = Vector2.ZERO
	queue_redraw()


func apply_settings() -> void:
	queue_redraw()


func pause_rect() -> Rect2:
	return _pause_square().grow((TOUCH - PAUSE_SIZE) / 2.0)


## Empty in a solo game.
func mic_rect() -> Rect2:
	return _mic_square().grow((TOUCH - PAUSE_SIZE) / 2.0) if Network.in_match() else Rect2()


func button_position(button: String) -> Vector2:
	return Vector2(size.x - SafeArea.insets(self).y, size.y) + buttons[button][1]


func stick_home() -> Vector2:
	return Vector2(SafeArea.insets(self).x, size.y) + HOME


## Width in the middle of the screen, down there, that neither the resting stick nor a button takes.
func room_between_thumbs() -> float:
	var middle := size.x / 2.0
	return 2.0 * minf(middle - stick_home().x - RING, button_position(ATTACK).x - TOUCH / 2.0 - middle)


func _pause_square() -> Rect2:
	return Rect2(Vector2(size.x - SafeArea.insets(self).y, 0.0) + PAUSE_AT, Vector2(PAUSE_SIZE, PAUSE_SIZE))


func _mic_square() -> Rect2:
	var square := _pause_square()
	square.position.y += MIC_BELOW
	return square


func _mic_is_on() -> bool:
	return Network.in_match() and Network.it.voice.mic == Voice.Mic.ON


func _mic_hears() -> bool:
	return Network.in_match() and Network.it.voice.speaks(Network.it.my_id())


## Buttons first, then the two halves of the screen.
func _press(finger: int, at: Vector2) -> void:
	if pause_rect().has_point(at):
		_player.get_node("%PauseMenu").pause()
		return
	if mic_rect().has_point(at):
		_mic_finger = finger
		return
	for button: String in buttons:
		if has(button) and at.distance_to(button_position(button)) <= maxf(buttons[button][2], TOUCH / 2.0):
			_press_button(finger, button)
			return
	var tile := _hud.satchel.tile_at(at)
	if tile != -1:
		_hud.satchel.tap(tile)
	elif at.x >= size.x * ZONE:
		if _look_finger == -1:
			_look_finger = finger
	elif _stick_finger == -1:
		var fixed: bool = Settings.value("stick") == "fixed"
		if fixed and at.distance_to(stick_home()) > RING * 1.5:
			return
		_stick_finger = finger
		_stick_origin = stick_home() if fixed else at
		_stick_at = at
		_push_stick()


func _press_button(finger: int, button: String) -> void:
	_button_fingers[finger] = button
	if button == LIGHT:
		_light_since = 0.0
		_light_done = false
		return
	Input.action_press(button)


func _release(finger: int, at: Vector2) -> void:
	if _button_fingers.has(finger):
		var button: String = _button_fingers[finger]
		_button_fingers.erase(finger)
		if button == LIGHT:
			if not _light_done:
				_tap_action("flashlight")
		elif not _button_fingers.values().has(button):
			Input.action_release(button)
	elif finger == _stick_finger:
		_stick_finger = -1
		_player.touch_move = Vector2.ZERO
	elif finger == _look_finger:
		_look_finger = -1
	elif finger == _mic_finger:
		_mic_finger = -1
		# A thumb that only slid over it does not open the microphone.
		if mic_rect().has_point(at):
			Settings.buzz(20)
			Network.it.voice.switch()


func _push_stick() -> void:
	var push := _stick_at - _stick_origin
	_player.touch_move = (push / RING).limit_length(1.0)
	queue_redraw()


func _tap_action(action: String) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)


func _draw() -> void:
	_draw_stick()
	for button: String in buttons:
		if has(button):
			_draw_button(button)
	if pointed_at:
		_point()
	if Network.in_match():
		_draw_mic()
	var pause := _pause_square()
	draw_rect(pause, GLASS)
	draw_rect(pause, LINE, false, 1.0)
	for x: float in [-6.5, 6.5]:
		draw_rect(Rect2(pause.get_center() + Vector2(x - 2.7, -11.0), Vector2(5.4, 22.0)), Color.WHITE)


func _draw_mic() -> void:
	var square := _mic_square()
	var is_on := _mic_is_on()
	draw_rect(square, HELD if _mic_finger != -1 else GLASS)
	draw_rect(square, MicSign.GREEN if is_on else LINE, false, 2.0 if is_on else 1.0)
	MicSign.draw(self, square.get_center(), 40.0, is_on, _mic_hears())
	draw_string(FONT, Vector2(square.position.x - 20.0, square.end.y + 18.0), "MIC ON" if is_on else "MIC OFF", HORIZONTAL_ALIGNMENT_CENTER, square.size.x + 40.0, 16, Color(MicSign.GREEN if is_on else INK, 0.85))


## A bright ring round what the tip is about, or an arrow both ways where the thumb slides.
func _point() -> void:
	var bright := 0.55 + 0.45 * sin(Time.get_ticks_msec() / 1000.0 * TAU / BLINKS)
	if pointed_at == LOOK:
		var middle := Vector2(size.x * 0.7, size.y * 0.52)
		draw_line(middle + Vector2(-70, 0), middle + Vector2(70, 0), Color(TIP, bright), 4.0, true)
		for side: float in [-1.0, 1.0]:
			draw_polyline([middle + Vector2(52 * side, -18), middle + Vector2(72 * side, 0), middle + Vector2(52 * side, 18)], Color(TIP, bright), 4.0, true)
		return
	var at := stick_home() if pointed_at == STICK else button_position(pointed_at)
	var radius: float = RING if pointed_at == STICK else buttons[pointed_at][2]
	draw_arc(at, radius + 9.0, 0.0, TAU, 64, Color(TIP, bright), 4.0, true)
	draw_arc(at, radius + 15.0, 0.0, TAU, 64, Color(TIP, bright * 0.35), 5.0, true)


func _draw_stick() -> void:
	var held := _stick_finger != -1
	var middle := _stick_origin if held else stick_home()
	var shade := 1.0 if held else 0.55
	draw_circle(middle, RING, Color(GLASS, 0.4 * shade), true, -1.0, true)
	draw_arc(middle, RING, 0.0, TAU, 64, Color(INK, 0.4 * shade), 2.0, true)
	for i in 4:
		var way := Vector2.UP.rotated(i * PI / 2.0)
		var side := way.orthogonal() * 5.0
		draw_colored_polygon([middle + way * 65.0, middle + way * 57.0 + side, middle + way * 57.0 - side], Color(INK, 0.45 * shade))
	var puck := middle + _player.touch_move * (RING - PUCK * 0.6)
	draw_circle(puck, PUCK, Color(HELD, 0.92 * shade), true, -1.0, true)
	draw_arc(puck, PUCK, 0.0, TAU, 48, Color(INK, 0.9 * shade), 1.7, true)
	draw_arc(puck, PUCK * 0.63, 0.0, TAU, 32, Color(EDGE, shade), 1.0, true)


func _draw_button(button: String) -> void:
	var at := button_position(button)
	var radius: float = buttons[button][2]
	var held := _button_fingers.values().has(button)
	# Out of breath: SPRINT does nothing for a while.
	var fade := 0.35 if (button == "run" or button == JUMP) and _player.winded else 1.0
	if button == ATTACK:
		_draw_attack(at, radius, held)
		return
	if button == SHOOT:
		_draw_shoot(at, radius, held)
		return
	var hot: bool = button == USE and _hud.can_use
	draw_circle(at, radius, HELD if held else GLASS, true, -1.0, true)
	if hot:
		for i in 4:
			draw_arc(at, radius + 2.0 + i * 3.0, 0.0, TAU, 64, Color(RED, 0.22 - i * 0.05), 4.0, true)
	draw_arc(at, radius, 0.0, TAU, 64, RED if hot else Color.WHITE if held and fade == 1.0 else EDGE, 3.7 if hot else 1.7, true)
	var icon := Vector2.ONE * radius * 1.45
	var tint := WARM if button == LIGHT and _player.flashlight.visible else Color(INK, fade)
	draw_texture_rect(ICONS[button], Rect2(at - icon / 2.0, icon), false, tint)
	if button == "crouch" and _player.crouched:
		draw_circle(at + Vector2(23, -23), 6.5, Color("090c10"), true, -1.0, true)
		draw_circle(at + Vector2(23, -23), 4.6, RED, true, -1.0, true)
	draw_string(FONT, at + Vector2(-60, -radius - 9.0 if button == PING else radius + 20.0), buttons[button][0], HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Color.WHITE if hot else Color(INK, 0.85 * fade))


## What he has in his hand, how long it still lasts, and how many things he has to throw.
func _draw_attack(at: Vector2, radius: float, held: bool) -> void:
	var fight := _player.fight
	var one := fight.to_throw() if fight.aiming else fight.in_hand()
	var info: Dictionary = Arms.KINDS[one.kind]
	draw_circle(at, radius, HELD if held else GLASS, true, -1.0, true)
	draw_arc(at, radius, 0.0, TAU, 64, RED if fight.aiming else Color.WHITE if held else EDGE, 3.2 if fight.aiming else 1.7, true)
	if info.left > 1:
		draw_arc(at, radius - 4.0, -PI / 2.0, -PI / 2.0 + TAU * one.left / info.left, 48, LASTS, 2.6, true)
	var icon := Vector2.ONE * radius * 1.25
	draw_texture_rect(info.icon, Rect2(at - icon / 2.0, icon), false)
	if fight.belt.size() > 1:
		var spot := at + Vector2(radius * 0.72, -radius * 0.72)
		draw_circle(spot, 11.0, Color("090c10"), true, -1.0, true)
		draw_arc(spot, 11.0, 0.0, TAU, 32, EDGE, 1.2, true)
		draw_string(FONT, spot + Vector2(-11, 5.5), str(fight.belt.size()), HORIZONTAL_ALIGNMENT_CENTER, 22, 16, INK)
	draw_string(FONT, at + Vector2(-60, radius + 18.0), "LET GO: THROW" if fight.aiming else info.tap, HORIZONTAL_ALIGNMENT_CENTER, 120, 16, INK)


## The gun he would fire, on red. Round it the six chambers, and how many bullets he has besides in the corner. While he
## loads it is dark, and a ring goes round.
func _draw_shoot(at: Vector2, radius: float, held: bool) -> void:
	var gun := _player.gun
	if gun.rounds() > Revolver.HOLDS:
		_draw_storm(at, radius, held)
		return
	var near := gun.is_near
	var part := gun.loaded_part()
	var ready := part >= 1.0 and (near or gun.loaded > 0)
	draw_circle(at, radius, Color(FIRES.lightened(0.25) if held else FIRES, 0.95) if ready else GLASS, true, -1.0, true)
	draw_arc(at, radius, 0.0, TAU, 64, Color.WHITE if ready else EDGE, 3.0 if held else 2.0, true)
	if part < 1.0:
		draw_arc(at, radius - 4.0, -PI / 2.0, -PI / 2.0 + TAU * part, 48, LASTS, 4.0, true)
	var icon := Vector2.ONE * radius * (1.35 if held else 1.45)
	draw_texture_rect(ICONS[Revolver.SHOTGUN if near else SHOOT], Rect2(at - icon / 2.0, icon), false, Color(1, 1, 1, 1.0 if ready else 0.45))
	for i in Revolver.HOLDS:
		var spot := at + Vector2.UP.rotated((i - 2.5) * 0.30) * (radius + 9.0)
		draw_circle(spot, 4.4, LASTS if i < gun.loaded else Color("090c10"), true, -1.0, true)
		draw_arc(spot, 4.4, 0.0, TAU, 20, EDGE, 1.0, true)
	if gun.has_shotgun:
		# His shells, in red under the bullets.
		for i in Revolver.BARRELS:
			var spot := at + Vector2.DOWN.rotated(-1.15 - 0.30 * i) * (radius + 9.0)
			draw_circle(spot, 4.4, RED if i < gun.shells else Color("090c10"), true, -1.0, true)
			draw_arc(spot, 4.4, 0.0, TAU, 20, EDGE, 1.0, true)
	var spare := at + Vector2(0, radius + 3.0)
	draw_circle(spare, 13.0, Color("090c10"), true, -1.0, true)
	draw_arc(spare, 13.0, 0.0, TAU, 32, EDGE, 1.2, true)
	draw_string(FONT, spare + Vector2(-15, 5.5), str(gun.spare_shells if near else gun.spare), HORIZONTAL_ALIGNMENT_CENTER, 30, 16, INK)


## The Stormglass: a ring for what is left in the cell, the number under the gun, and a white ring while the big shot grows.
func _draw_storm(at: Vector2, radius: float, held: bool) -> void:
	var gun := _player.gun
	var part := gun.loaded_part()
	var ready := part >= 1.0 and gun.loaded > 0
	draw_circle(at, radius, Color(STORM_DARK.lightened(0.12) if held else STORM_DARK, 0.95) if ready else GLASS, true, -1.0, true)
	draw_arc(at, radius, 0.0, TAU, 64, EDGE, 2.0, true)
	var left := part if part < 1.0 else float(gun.loaded) / gun.rounds()
	if left > 0.0:
		draw_arc(at, radius, -PI / 2.0, -PI / 2.0 + TAU * left, 64, LASTS if part < 1.0 else STORM, 4.0, true)
	if gun.charged_part() > 0.0:
		draw_arc(at, radius + 8.0, -PI / 2.0, -PI / 2.0 + TAU * gun.charged_part(), 64, Color.WHITE, 5.0, true)
	var icon := Vector2.ONE * radius * (1.3 if held else 1.4)
	draw_texture_rect(ICONS["stormglass"], Rect2(at - icon / 2.0 - Vector2(0, 7), icon), false, Color(1, 1, 1, 1.0 if ready else 0.45))
	draw_string(FONT, at + Vector2(-30, 29), str(gun.loaded), HORIZONTAL_ALIGNMENT_CENTER, 60, 22, INK)
	var spare := at + Vector2(-radius * 0.80, -radius * 0.80)
	draw_circle(spare, 14.0, Color("090c10"), true, -1.0, true)
	draw_arc(spare, 14.0, 0.0, TAU, 32, EDGE, 1.2, true)
	draw_string(FONT, spare + Vector2(-15, 5.5), str(gun.spare), HORIZONTAL_ALIGNMENT_CENTER, 30, 16, INK)
