extends SceneTree
## What players get, and what stays in the test builds, see config/test_build in project.godot:
##   godot --headless --path . --fixed-fps 60 -s tests/public.gd [-- part]
##   (parts: menu, credits, game)

const MENU := "res://scenes/ui/main_menu.tscn"
const LEVEL := "res://scenes/greybox.tscn"
const BUILD := "application/config/test_build"

var failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["menu", "credits", "game"]):
		await call("_test_" + part)
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _test_menu() -> void:
	var version: String = ProjectSettings.get_setting("application/config/version")
	ProjectSettings.set_setting(BUILD, 0)
	await _open(MENU)
	check(current_scene.get_node("%Version").text == "v%s · GODOT 4.8" % version, "the corner says %s" % current_scene.get_node("%Version").text)
	check(not current_scene.get_node("%ThirdFloorTest").visible, "there is no button to the third floor")
	check(Network.version() == version + "/0", "phones with the same public version find each other: %s" % Network.version())
	check(not _says_test(current_scene), "and nothing on the screen speaks of a test")
	check(not (load("res://scripts/start_diary.gd") as GDScript).new().active, "nobody takes notes")

	ProjectSettings.set_setting(BUILD, 5)
	await _open(MENU)
	check(current_scene.get_node("%Version").text == "v%s · TEST 5 · GODOT 4.8" % version, "a test build says which one it is: %s" % current_scene.get_node("%Version").text)
	check(current_scene.get_node("%ThirdFloorTest").visible, "and has the button")

	var preset := ConfigFile.new()
	preset.load("res://export_presets.cfg")
	check(preset.get_value("preset.0.options", "version/code") > 47, "phones with test 47 take it as an update: %d" % preset.get_value("preset.0.options", "version/code"))


## Whatever comes with the game under a license is in the credits.
func _test_credits() -> void:
	await _open(MENU)
	check(current_scene.get_node("%Licenses").text == "", "the licenses do not slow down the menu")
	var start := Time.get_ticks_usec()
	current_scene.get_node("%Credits").pressed.emit()
	var longest := 0
	var count := 0
	var texts := Engine.get_license_info()
	# The last paragraph of the last license.
	var end: String = texts.values()[-1].get_slice("\n\n", texts.values()[-1].get_slice_count("\n\n") - 1)
	while count < 600 and not _credits().ends_with(end + "\n"):
		var now := Time.get_ticks_usec()
		await process_frame
		longest = maxi(longest, Time.get_ticks_usec() - now)
		count += 1
	var text := _credits()
	check(count < 600 and longest < 60000, "%d letters come in %d frames, the longest takes %.0f ms, all of it %.0f ms" % [text.length(), count, longest / 1000.0, (Time.get_ticks_usec() - start) / 1000.0])
	check((current_scene.find_child("Creator", true, false) as Label).text.begins_with("Created by "), "the maker of the game comes first")
	for what: String in ["Google Gemini", "elevenlabs.io", "The Barlow Project Authors", "The JetBrains Mono Project Authors", "Godot Engine contributors"]:
		check(what in text, "they name %s" % what)
	for part: Dictionary in Engine.get_copyright_info():
		if not part.name + ": ©" in text:
			check(false, "%s is missing" % part.name)
	for license: String in texts:
		if not texts[license].replace("\n", "") in text.replace("\n", ""):
			check(false, "the license %s is missing" % license)
	check("The FreeType Project: ©" in text and "Mbed TLS: ©" in text and "Apache License" in text, "and all %d parts of the engine, with their licenses" % Engine.get_copyright_info().size())
	current_scene.get_node("%CloseCredits").pressed.emit()
	current_scene.get_node("%Credits").pressed.emit()
	await _frames(30)
	check(_credits() == text, "opened again they are there once")
	# Gone again before all of it is there.
	await _open(MENU)
	current_scene.get_node("%Credits").pressed.emit()
	await _frames(5)
	await _open(MENU)
	check(current_scene.get_node("%Licenses").text == "", "leaving in the middle of it is fine")


func _test_game() -> void:
	ProjectSettings.set_setting(BUILD, 0)
	await _open(LEVEL)
	var hud: Node = current_scene.get_node("Player").hud
	check(not hud.get_node("Readout").visible and hud.get_node("Readout").text == "", "no numbers in the corner")
	hud.show_working(true)
	hud.show_working(false)
	await _frames(3)
	check(not hud.get_node("Readout").visible and hud.get_node("Satchel").visible, "and none after a puzzle")

	ProjectSettings.set_setting(BUILD, 5)
	await _open(LEVEL)
	hud = current_scene.get_node("Player").hud
	check(hud.get_node("Readout").visible and "FPS" in hud.get_node("Readout").text, "a test build has them")
	hud.show_working(true)
	check(not hud.get_node("Readout").visible, "but not at a puzzle")
	hud.show_working(false)
	check(hud.get_node("Readout").visible, "after it they are back")


func _credits() -> String:
	var text := ""
	for label: Label in current_scene.get_node("%CreditsPanel").find_children("*", "Label", true, false):
		text += label.text + "\n"
	return text


func _says_test(scene: Node) -> bool:
	for thing: Node in scene.find_children("*", "Control", true, false):
		if (thing is Label or thing is Button) and thing.is_visible_in_tree() and "TEST" in thing.text.to_upper():
			return true
	return false


func _open(path: String) -> void:
	change_scene_to_file(path)
	await _frames(20)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func check(passed: bool, text: String) -> void:
	print(("ok    " if passed else "FAIL  ") + text)
	if not passed:
		failures += 1
