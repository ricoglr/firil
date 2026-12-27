#!/bin/sh
# Bütün testleri paralel çalıştırır (~20 sn)
cd "$(dirname "$0")/.."; O=$(mktemp -d)
for g in fizik kayit 1-1 1-2 1-3 1-B fuzz:1-1 fuzz:1-2 fuzz:1-3 fuzz:1-B; do tools/gd.sh 45 -s tests/run.gd -- $g > "$O/$g" 2>&1 & done; wait
grep -hE 'TAMAM|HATA|BAŞARISIZ|gömülme|SCRIPT ERROR|Parse' "$O"/*; [ $(cat "$O"/* | grep -c '^TAMAM') = 10 ]
