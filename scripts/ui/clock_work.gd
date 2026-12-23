class_name ClockWork
extends Control
## The controls of mission 01 in the puzzle frame: the clock, a button for each hand, what he has read, and the lock.
## Keys: 1 and 2 choose a hand, A and D or the arrows turn it, E tries the lock.

var _lock: TimeLock

@onready var _face: ClockFace = %Face
@onready var _time: Label = %Time
@onready var _tags: Array[Node] = %Tags.get_children()
@onready var _minute: Label = %Minute
@onready var _said: Label = %Said
@onready var _tick: AudioStreamPlayer = $Tick


func setup(lock: TimeLock) -> void:
	_lock = lock
	_face.pointed.connect(_on_pointed)
	%Hour.pressed.connect(_choose.bind(true))
	%Minutes.pressed.connect(_choose.bind(false))
	%Open.pressed.connect(_lock.try_time)
	_lock.changed.connect(_show)
	_show()


func _choose(hour: bool) -> void:
	_face.hour_is_chosen = hour
	_show()


func _on_pointed(step: int) -> void:
	_turn_to(step if _face.hour_is_chosen else step * TimeLock.STEP)


func _turn_to(to: int) -> void:
	var before := _lock.time_text()
	if _face.hour_is_chosen:
		_lock.set_hour(to)
	else:
		_lock.set_minute(to)
	if _lock.time_text() != before:
		_tick.play()
		Settings.buzz(8)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	var key := (event as InputEventKey).physical_keycode
	if event.is_action_pressed("move_left", true):
		_step(-1)
	elif event.is_action_pressed("move_right", true):
		_step(1)
	elif key == KEY_1 or key == KEY_2:
		_choose(key == KEY_1)
	elif event.is_action_pressed("interact"):
		_lock.try_time()
	else:
		return
	get_viewport().set_input_as_handled()


func _step(by: int) -> void:
	_turn_to(_lock.hour + by if _face.hour_is_chosen else _lock.minute + by * TimeLock.STEP)


func _show() -> void:
	_face.hour = _lock.hour
	_face.minute = _lock.minute
	_face.queue_redraw()
	_time.text = _lock.time_text()
	for i in _tags.size():
		var tag: Label = _tags[i]
		tag.text = "%s  %s" % [TimeLock.COLORS[i], "%d:__" % _lock.hours[i] if _lock.knows_tags[i] else "?"]
	_minute.text = "WARD CLOCK  %s" % ("__:%02d" % _lock.right_minute if _lock.knows_minute else "?")
	_said.text = _lock.said
	var still := _lock.solved or _lock.is_busy()
	%Hour.set_pressed_no_signal(_face.hour_is_chosen)
	%Minutes.set_pressed_no_signal(not _face.hour_is_chosen)
	%Hour.disabled = still
	%Minutes.disabled = still
	%Open.disabled = still
