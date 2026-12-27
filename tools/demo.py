#!/usr/bin/env python3
"""tests/replays kaydını cihaz gösteri dosyasına çevirir: tools/demo.py 1-1 > demo.json"""
import json, os, sys
d = json.load(open(os.path.join(os.path.dirname(__file__), '..', 'tests', 'replays', sys.argv[1] + '.json')))
print(json.dumps([sys.argv[1], d[0], d[1], d[2]]))
