#!/bin/bash
# Starts both hospitals from a built app where nothing but the app can be reached: tools/check_apk.sh game.apk
# A file that is missing from the app loads fine on the computer that has it, and closes the game on a phone.
# Needs root, for a view of the disk without the home folders and /tmp.
set -euo pipefail
APK=$(realpath "$1")
ROOM=$(mktemp -d /opt/check_apk.XXXX)
trap 'rm -rf "$ROOM"' EXIT
unzip -q "$APK" 'assets/*' -d "$ROOM"
cat > "$ROOM/start.gd" <<'G'
extends SceneTree
func _initialize() -> void:
	await process_frame
	change_scene_to_file("res://scenes/greybox.tscn")
	for i in 300:
		await process_frame
	var first := current_scene and current_scene.name == "Greybox"
	change_scene_to_file("res://scenes/craben/craben.tscn")
	for i in 120:
		await process_frame
	var second := current_scene and current_scene.name == "Craben"
	print("STARTED" if first and second else "NOT STARTED %s %s" % [first, second])
	quit()
G
unshare -m bash -c "mount -t tmpfs none /tmp; mount -t tmpfs none /home; HOME=/tmp timeout 100 godot --headless --path '$ROOM/assets' --fixed-fps 60 -s '$ROOM/start.gd'" > "$ROOM/log" 2>&1 || true
grep -E "SCRIPT ERROR|Parse Error|non-existent|not found|crashed" "$ROOM/log" | cut -c1-200 | head -12 || true
if grep -q "^STARTED" "$ROOM/log" && ! grep -qE "SCRIPT ERROR|Parse Error|non-existent|not found|crashed" "$ROOM/log"; then echo "ok"; else echo "FAIL"; exit 1; fi
