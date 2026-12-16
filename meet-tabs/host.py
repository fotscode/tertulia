#!/usr/bin/python3 -I
# Native messaging host for the meet-tabs browser extension. Each browser profile with the extension runs its own
# copy, which keeps $XDG_RUNTIME_DIR/meet/browser-calls/<host pid>.json equal to that profile's latest report
# ({"calls": [{app, title, audible, self, names}]}) and removes it when the browser disconnects. The file is named
# after this process and not the browser: profiles of one browser share its pid and would overwrite each other.
# bin/meet reads the same folder (CALLS): keep the two in step.
import json, os, struct, sys

DIR = os.path.join(os.environ.get('XDG_RUNTIME_DIR') or os.path.expanduser('~/.cache'), 'meet', 'browser-calls')
OUT = os.path.join(DIR, f'{os.getpid()}.json')

os.makedirs(DIR, mode=0o700, exist_ok=True)
try:
    while len(header := sys.stdin.buffer.read(4)) == 4:
        msg = json.loads(sys.stdin.buffer.read(struct.unpack('=I', header)[0]))
        with open(OUT + '.tmp', 'w') as f:
            json.dump(msg, f)
        os.replace(OUT + '.tmp', OUT)
finally:
    try:
        os.remove(OUT)
    except FileNotFoundError:
        pass
