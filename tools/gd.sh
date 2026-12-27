#!/bin/sh
# Kullanım: tools/gd.sh <saniye> <godot argümanları>  — süre sınırlı başsız Godot
T=$1; shift
exec perl -e 'alarm shift; exec @ARGV' "$T" "${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}" --headless --path "$(dirname "$0")/.." "$@"
