#!/bin/sh
R=$1; shift
# Save.locked sayesinde gerçek kayda dokunmaz
perl -e 'alarm 80; exec @ARGV' "${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}" --path "$(dirname "$0")/.." --resolution $R --audio-driver Dummy res://tools/shoot.tscn -- "$@" 2>&1 | grep -E 'ERROR|error' -A3 | head -30
