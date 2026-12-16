# Contributing

tertulia (the `meet` command) is a small personal tool. Bug reports and fixes are welcome, above all for setups it
has not been tried on (other distributions, desktops, browsers).

- For a bug, include the output of `meet doctor`, your distribution and desktop, and the command that failed.
  Never attach real recordings or transcripts.
- Before sending a change, run what CI runs:

  ```sh
  bash -n bin/meet install.sh
  shellcheck -S warning bin/meet install.sh
  python3 -m py_compile meet-tabs/host.py
  node --check meet-tabs/extension/background.js
  ```

- To try it without touching your own meetings, point it somewhere else: `MEET_DIR=/tmp/meet-test bin/meet …`.
- Keep it one script with few dependencies. A new required tool needs a good reason and a line in `meet doctor`.
