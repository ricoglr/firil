#!/bin/sh
perl -e 'alarm 40; exec @ARGV' "${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}" --path "$(dirname "$0")/.." --audio-driver Dummy --resolution ${2:-2400x1080} res://tools/prof.tscn -- "$1" 2>&1 | grep -E "FIRIL|us|SCRIPT"
