#!/usr/bin/env bash
# Frame-rate bench on the real GPU: launches the game off-screen and in the background (never steals focus),
# boots a spot, waits, and prints the average uncapped FPS, draw calls and primitives over the last 25 seconds.
# Queues on the same lock as tools/shot.sh, so it never overlaps a screenshot or another bench.
# Usage: tools/dev/fps_bench.sh <out_prefix> [WxH] [game args...]
#   tools/dev/fps_bench.sh /tmp/b 2560x1440 --quality=high --boot=macclesfield@20,12 --clock=12:00 --weather=clear
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="$("$ROOT/tools/get_godot.sh")" || exit 1
OUT="$1"; RES="${2:-1280x720}"; shift 2
APP="${GODOT%/Contents/MacOS/*}"
L="${TMPDIR:-/tmp}/wildlore_shot.lock"
until mkdir "$L" 2>/dev/null; do
	[ -n "$(find "$L" -maxdepth 0 -mmin +5 2>/dev/null)" ] && rmdir "$L" 2>/dev/null
	sleep 3
done
trap 'rmdir "$L" 2>/dev/null' EXIT
open -g -n -W -a "$APP" --stdout "$OUT.log" --stderr /dev/null --args --audio-driver Dummy --position 0,-4000 \
	--resolution "$RES" --path "$ROOT" -- --quiet-window --shot="$OUT.png" --shot-delay=40 --fps "$@"
grep FPS "$OUT.log" | tail -25 | awk '{f+=$2; d+=$4; p+=$6; n++} END {if (n) printf "avg FPS %.0f draws %.0f prims %.0f over %d s\n", f/n, d/n, p/n, n; else print "no FPS lines"}'
