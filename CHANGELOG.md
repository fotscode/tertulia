# Changelog

## 0.1.0 (unreleased)

First public version of tertulia (the `meet` command).

- `meet record`, `stop`, `tail`: record mic + call audio, transcribe locally with whisper.cpp, label Me / Them.
- `meet summarize`, `review`: notes written and fixed by Claude (optional).
- `meet compact`, `kill`, `doctor`.
- Beta: `meet watch` (auto-record Zoom / Meet / Teams), participant names from the meet-tabs browser extension.
- Settings through `MEET_*` environment variables or `~/.config/meet/config`.
