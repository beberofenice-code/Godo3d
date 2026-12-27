class_name SquadHud
extends Control
## The co-op part of the HUD, sheet docs/sketches/ui/06_multiplayer_coop_hud_overlay.svg: a row for each teammate below the
## heart line, names over their heads, a cross over whoever is down, the marks of PING, the ring while he helps somebody
## up, and his own clock when he lies there himself. Beside a row a microphone, while it is on. Alone nothing of it is there.

const ROW := Vector2(262, 40)
const ROW_GAP := 6.0
## Middle of the microphone, from the end of the row.
const MIC_AT := 23.0
## Names end here, in m, and are as faint as this.
const NAME_TO := 15.0
const FAINT := 0.4
## Marks stay this far from the edges of the screen.
const EDGE_GAP := Vector2(60, 90)
const HEAD := 2.02
const RING := 7.0

const MONO := preload("res://assets/menu/fonts/jetbrains_mono_400.ttf")
const BOLD := preload("res://assets/menu/fonts/barlow_condensed_600.woff2")
const GLASS := Color("141a22b0")
const EDGE := Color("3a4653")
const INK := Color("eef3f8")
const SOFT := Color("a9b6c2")
const RED := Color("d93829")
const PALE_RED := Color("ff8a7a")
const GREEN := Color("6fd6a0")

## The one he can help up now.
var _near: Teammate

@onready var _hud: Hud = owner
@onready var _player: Player = _hud.owner
@onready var _vitals: Vitals = $"../Vitals"


func _ready() -> void:
	if not Network.in_match():
		visible = false
		set_process(false)


func _process(_delta: float) -> void:
	queue_redraw()


## Of the teammate so and so, counted from 0.
func row_rect(number: int) -> Rect2:
	var panel := _vitals.panel_rect()
	return Rect2(panel.position + Vector2(0.0, panel.size.y + ROW_GAP + number * (ROW.y + ROW_GAP)), ROW)


## What stands in his row.
static func says(mate: Teammate) -> String:
	if not mate.is_here:
		return "NO SIGNAL"
	if mate.is_out():
		return "OUT TILL A LANTERN"
	if mate.is_down():
		return "BLEEDING OUT (%ds)" % mate.bleeds_for()
	if mate.is_hidden():
		return "HIDING"
	var room := Hud.room_at(mate.global_position)
	return room.substr(room.find(" ") + 1)


func _draw() -> void:
	if not Network.in_match():
		return
	if Rescue.it.state != Rescue.State.UP:
		_draw_red_edges()
	_near = Rescue.it.somebody_down()
	var number := 0
	for mate: Teammate in Team.it.mates.values():
		_draw_row(row_rect(number), mate)
		number += 1
		if mate.is_here and not mate.is_out():
			_draw_over_him(mate)
	for id: int in Pings.it.marks:
		_draw_mark(id, Pings.it.marks[id])
	if Rescue.it.patient:
		_draw_ring()
	if Rescue.it.state != Rescue.State.UP:
		_draw_own_clock()


func _title(mate: Teammate) -> String:
	return mate.character.display_name.to_upper()


## Once a second.
func _pulse() -> float:
	return 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU)


func _draw_row(area: Rect2, mate: Teammate) -> void:
	var down := mate.is_down() and not mate.is_out()
	draw_rect(area, Color(Color("4a1512"), lerpf(0.55, 0.9, _pulse())) if down else GLASS)
	draw_rect(area, RED if down else EDGE, false, 2.0 if down else 1.0)
	var base := area.position.y + 26.0
	draw_string(MONO, Vector2(area.position.x + 14.0, base), "[%s]" % _title(mate), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
	var text := says(mate)
	var ink := PALE_RED if down else SOFT if mate.is_out() or not mate.is_here else GREEN
	var room := area.size.x - 100.0
	var tall := 15
	while tall > 10 and MONO.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x > room:
		tall -= 1
	draw_string(MONO, Vector2(area.end.x - 12.0 - room, base - 1.0), text, HORIZONTAL_ALIGNMENT_RIGHT, room, tall, ink)
	if Network.it.voice.is_open(mate.peer):
		MicSign.draw(self, Vector2(area.end.x + MIC_AT, area.get_center().y), 28.0, true, Network.it.voice.speaks(mate.peer))


## Where a place in the hospital is on the screen. Behind him or beside the view: at the edge.
func on_screen(at: Vector3) -> Vector2:
	var eyes := get_viewport().get_camera_3d()
	var way := eyes.global_transform.affine_inverse() * at
	var place := eyes.unproject_position(at) if way.z < -0.1 else Vector2(size.x * (1.0 if way.x > 0.0 else 0.0), size.y / 2.0)
	return place


func _is_in_view(at: Vector3) -> bool:
	var eyes := get_viewport().get_camera_3d()
	return eyes.is_position_in_frustum(at)


func _far(at: Vector3) -> int:
	return roundi(_player.global_position.distance_to(at))


func _draw_over_him(mate: Teammate) -> void:
	if mate.is_down():
		if _near == mate:
			# The prompt says it already.
			return
		var at := mate.global_position + Vector3.UP * 0.75
		var place := on_screen(at).clamp(EDGE_GAP, size - EDGE_GAP)
		_diamond(place, 17.0, RED)
		draw_rect(Rect2(place - Vector2(7.5, 2.5), Vector2(15, 5)), INK)
		draw_rect(Rect2(place - Vector2(2.5, 7.5), Vector2(5, 15)), INK)
		_tag(place + Vector2(30.0, 0.0), "[+] REVIVE %s · %dm" % [_title(mate), _far(mate.global_position)], INK, RED, 1.0)
	elif mate != Rescue.it.watched and _far(mate.global_position) <= NAME_TO and absf(mate.global_position.y - _player.global_position.y) < 3.0:
		var at := mate.global_position + Vector3.UP * (HEAD if not mate.is_crouched() else HEAD - 0.6)
		if _is_in_view(at):
			_tag(on_screen(at), "%s · %dm" % [_title(mate), _far(mate.global_position)], INK, Color.TRANSPARENT, FAINT, true)


func _tag(at: Vector2, text: String, ink: Color, edge: Color, shade: float, centered := false) -> void:
	var wide := MONO.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20.0
	var area := Rect2(at - Vector2(wide / 2.0 if centered else 0.0, 13.0), Vector2(wide, 26.0))
	if area.end.x > size.x - 10.0:
		# On the other side of its mark.
		area.position.x = at.x - 60.0 - wide
	draw_rect(area, Color(GLASS, 0.8 * shade))
	if edge.a > 0.0:
		draw_rect(area, edge, false, 1.5)
	draw_string(MONO, area.position + Vector2(10.0, 18.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(ink, shade))


func _diamond(at: Vector2, half: float, edge: Color) -> void:
	var points := PackedVector2Array([at + Vector2(0, -half), at + Vector2(half, 0), at + Vector2(0, half), at + Vector2(-half, 0)])
	draw_colored_polygon(points, Color(Color("0b0f13"), 0.85))
	points.append(points[0])
	draw_polyline(points, edge, 2.5, true)


func _draw_mark(id: int, mark: Dictionary) -> void:
	var age := (Time.get_ticks_msec() - int(mark.since)) / 1000.0
	var shade := clampf((Pings.STAYS - age) / 0.5, 0.0, 1.0)
	var ink := RED if mark.threat else INK
	var place := on_screen(mark.at).clamp(EDGE_GAP, size - EDGE_GAP)
	_diamond(place, 13.0 + 9.0 * maxf(0.0, 1.0 - age / 0.25), Color(ink, shade))
	draw_circle(place, 3.0, Color(ink, shade), true, -1.0, true)
	var who := ""
	if id != Network.it.my_id() and Team.it.mates.has(id):
		who = "%s: " % _title(Team.it.mates[id])
	_tag(place + Vector2(24.0, 0.0), "%s%s · %dm" % [who, "THREAT" if mark.threat else mark.text, _far(mark.at)], PALE_RED if mark.threat else INK, Color(ink, shade), shade)


## Round INTERACT, or round the middle of the screen when there are no buttons.
func _draw_ring() -> void:
	var done := clampf(Rescue.it.held / Rescue.it.seconds_to_help(), 0.0, 1.0)
	var at := size / 2.0
	var radius := 40.0
	if _hud.touch.visible:
		at = _hud.touch.button_position(TouchControls.USE)
		radius = TouchControls.BUTTONS[TouchControls.USE][2] + 5.0
	draw_arc(at, radius, 0.0, TAU, 64, Color(RED, 0.25), RING, true)
	draw_arc(at, radius, -PI / 2.0, -PI / 2.0 + TAU * done, 64, PALE_RED, RING, true)
	draw_circle(at + Vector2.UP.rotated(TAU * done) * radius, 6.0, Color.WHITE, true, -1.0, true)


func _draw_red_edges() -> void:
	var deep := 150.0
	var red := Color(RED, lerpf(0.28, 0.45, _pulse()) if Rescue.it.state == Rescue.State.DOWN else 0.12)
	var none := Color(RED, 0.0)
	var a := Vector2.ZERO
	var b := Vector2(size.x, 0)
	var c := size
	var d := Vector2(0, size.y)
	var inner := [Vector2(deep, deep), Vector2(size.x - deep, deep), size - Vector2(deep, deep), Vector2(deep, size.y - deep)]
	for side: Array in [[a, b, inner[1], inner[0]], [b, c, inner[2], inner[1]], [c, d, inner[3], inner[2]], [d, a, inner[0], inner[3]]]:
		draw_polygon(PackedVector2Array(side), PackedColorArray([red, red, none, none]))


func _draw_own_clock() -> void:
	var title := "BLEEDING OUT  %d" % ceili(Rescue.it.left)
	var below := "Hold on. A teammate beside you can help you up."
	if Rescue.it.is_helped():
		title = "HOLD STILL"
		below = "Somebody helps you up."
	elif Rescue.it.state == Rescue.State.OUT:
		title = "WATCHING " + (_title(Rescue.it.watched) if is_instance_valid(Rescue.it.watched) else "...")
		below = "The next lantern your squad reaches brings you back."
		if Team.it.mates.size() > 1:
			below += " INTERACT: the other one."
	var middle := Vector2(size.x / 2.0, 190.0)
	draw_string_outline(BOLD, middle - Vector2(300, 0), title, HORIZONTAL_ALIGNMENT_CENTER, 600, 46, 8, Color(0, 0, 0, 0.8))
	draw_string(BOLD, middle - Vector2(300, 0), title, HORIZONTAL_ALIGNMENT_CENTER, 600, 46, PALE_RED if Rescue.it.state == Rescue.State.DOWN else INK)
	draw_string_outline(BOLD, middle + Vector2(-300, 32), below, HORIZONTAL_ALIGNMENT_CENTER, 600, 22, 6, Color(0, 0, 0, 0.8))
	draw_string(BOLD, middle + Vector2(-300, 32), below, HORIZONTAL_ALIGNMENT_CENTER, 600, 22, INK)
