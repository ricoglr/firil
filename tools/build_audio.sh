#!/bin/sh
# Müzik ve efektleri yeniden üretir (cc + ffmpeg/libvorbis gerekir)
set -e; cd "$(dirname "$0")/.."; T=$(mktemp -d); cc -O2 -o $T/a tools/audio.c -lm 2>/dev/null; mkdir $T/w; $T/a $T/w
ls $T/w/*.wav | xargs -P 6 -I{} sh -c 'ffmpeg -v error -y -i "$1" -c:a libvorbis -q:a 3 "assets/audio/$(basename "$1" .wav).ogg"' _ {}
ls assets/audio/*.ogg | wc -l; du -sh assets/audio
