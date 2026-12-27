#!/bin/sh
# Runs parts of tests/online.gd at the same time, each with a bad line of its own to the room server on this computer.
#   tests/online.sh [part ...]
# The server has to run already:  cd relay && npx wrangler dev --port 8787
cd "$(dirname "$0")/.." || exit 1
[ $# -gt 0 ] || set -- line refused order dead cut slow asleep forgotten jam room touch typed moves away takes_over too_long host_dies traffic
logs=$(mktemp -d)
port=${BAD_PORT:-8800}
for part; do
	port=$((port + 2))
	(
		python3 relay/bad_line.py $port 8787 < /dev/null > "$logs/$part.line" 2>&1 &
		line=$!
		sleep 1
		GOOD_ROOMS=ws://127.0.0.1:8787 ROOMS=ws://127.0.0.1:$port XDG_DATA_HOME="$logs/$part" \
			timeout "${LIMIT:-110}" godot --headless --path . --fixed-fps 60 -s tests/online.gd -- "$part" < /dev/null > "$logs/$part.log" 2>&1
		kill $line
	) &
done
wait
bad=0
for part; do
	echo "== $part"
	grep -v "ALSA\|^Godot Engine\|^$" "$logs/$part.log"
	grep -q "^0 failed" "$logs/$part.log" && ! grep -q "SCRIPT ERROR" "$logs/$part.log" || bad=$((bad + 1))
done
echo "$bad bad parts"
rm -r "$logs"
exit $bad
