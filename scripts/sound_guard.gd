extends Node
## Works around a bug of Godot 4.6 to 4.8, github.com/godotengine/godot/issues/124217: the engine deletes the bus settings of
## a playing sound two frames after they changed, even when the sound thread is still reading them, and the game closes.
## Taking the lock of the sound driver once a frame waits until that thread is done. Remove it when the engine is fixed.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().process_frame.connect(_wait_for_sound)


func _wait_for_sound() -> void:
	AudioServer.lock()
	AudioServer.unlock()
