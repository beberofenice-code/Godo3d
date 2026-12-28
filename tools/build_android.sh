#!/bin/bash
# Builds the Android app: tools/build_android.sh out.apk
# Needs Godot 4.8 with its Android export templates, Java 17 or newer, and apksigner and adb (Ubuntu: apt install apksigner adb).
# KEYSTORE is the key it is signed with, KEYSTORE_USER its name and KEYSTORE_PASSWORD its password. Keep it: a phone only
# installs an update that is signed with the same key. Without KEYSTORE a test build gets a key of its own.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=$(realpath -m "${1:?where to write the .apk}")
WORK=${WORK:-$HOME/.cache/bettertobeout}
if grep -q '^config/test_build=0$' project.godot && [ ! -f "${KEYSTORE:-}" ]; then
	echo "The public version (config/test_build=0) is only built with its own key: set KEYSTORE." >&2
	exit 1
fi
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=${KEYSTORE:-$WORK/test.keystore}
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=${KEYSTORE_USER:-test}
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=${KEYSTORE_PASSWORD:-bettertobeout}
mkdir -p "$WORK/sdk/platform-tools" "$WORK/sdk/build-tools/36.1.0" "$WORK/sdk/platforms/android-36" "$WORK/sdk/cmdline-tools/latest"
JAVA=$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")

# The few files of the Android SDK that Godot asks for. The empty folders are only checked for, not used: nothing is compiled.
ln -sf "$(command -v adb)" "$WORK/sdk/platform-tools/adb"
ln -sf "$(readlink -f "$(command -v apksigner)")" "$WORK/sdk/build-tools/36.1.0/apksigner"
if [ ! -f "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ]; then
	keytool -genkeypair -keystore "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" -alias "$GODOT_ANDROID_KEYSTORE_RELEASE_USER" \
		-storepass "$GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD" -keypass "$GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD" \
		-keyalg RSA -keysize 2048 -validity 10000 -dname "CN=BetterToBeOut test"
fi
# Settings of its own, so that nobody's editor settings are touched.
export XDG_CONFIG_HOME=$WORK/config
mkdir -p "$XDG_CONFIG_HOME/godot"
cat > "$XDG_CONFIG_HOME/godot/editor_settings-4.8.tres" <<S
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA"
export/android/android_sdk_path = "$WORK/sdk"
S
godot --headless --path . --import > /dev/null 2>&1 || true
godot --headless --path . --export-release Android "$OUT"
apksigner verify "$OUT"
