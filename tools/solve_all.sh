#!/bin/sh
# Dört bölümü paralel kanıtlar: tools/solve_all.sh [saniye] [tohum]
cd "$(dirname "$0")/.."; T=${1:-40}; O=$(mktemp -d)
for l in ${LEVELS:-1-1 1-2 1-3 1-B}; do tools/gd.sh $((T+25)) -s tools/solve.gd -- $l $T ${2:-7} > $O/$l 2>&1 & done; wait
grep -hE '^\{|SCRIPT|ERROR: (Fail|Cannot)' $O/*
