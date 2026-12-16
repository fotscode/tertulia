# How it works

## Recording

`meet record` starts one `ffmpeg` with two PulseAudio inputs: the default source (your mic) and the monitor of the
default sink (everything your computer plays). Each becomes one channel of a 16 kHz stereo file: left is you, right is
the call. Keeping them apart is what makes the `Me` / `Them` labels possible without any voice recognition.

While recording, ffmpeg also cuts the audio into 30-second chunks. A loop transcribes each finished chunk with
whisper.cpp (`--diarize`, which says which channel each sentence came from) and appends it to `transcript.txt`.
With `MEET_LIVE=0` there are no chunks: the whole file is transcribed once after the call.

When the recording stops, the audio is compressed to Opus (still stereo, so a later re-transcription keeps the labels)
and the summary is written.

## Summaries

`meet` runs `claude -p` with no tools, no MCP servers and no settings, and gives it the transcript, `notes.md`, the
participant list, the glossary and `CORRECTIONS.md`. The reply becomes `summary.md`; the token count and cost go to
`meta.json`. If Claude is missing or fails, the transcript and audio are kept and `meet summarize` can be run later.

`meet review` sends the same material plus your feedback, replaces the summary (the old one is kept as
`summary.vN.md`) and proposes new lines for `CORRECTIONS.md`.

## Detecting calls (`meet watch`, beta)

Every 5 seconds `meet watch` asks PulseAudio which programs use the mic or play audio:

- The native Zoom app holding the mic counts as a call.
- A browser counts only when one of its tabs is a meeting. Browsers do not say which tab uses the mic, so that
  information comes from the meet-tabs extension, or on Hyprland from window titles.
- Teams tabs are often open all day, so a Teams tab counts only while it plays audio or its title looks like a call.
  Once a recording has started, any Teams tab keeps it going while the browser holds the microphone, so the
  recording does not stop while only you talk.

Two positive checks in a row start a recording. Two minutes without a call (`MEET_GRACE`) stop it. If you stop a
recording yourself during a call (`meet stop` or Ctrl+C), that call is not recorded again: `meet watch` forgets this
after the same two minutes without a call, so a call that starts sooner than that is skipped too.

## The meet-tabs extension

A Manifest V3 extension for Chromium-family browsers, loaded unpacked. Its permissions:

- `host_permissions` for Zoom, Google Meet and Teams only. It cannot see the URL or title of any other tab.
- `scripting`, to read the participant names shown on those pages.
- `nativeMessaging`, to talk to `meet-tabs/host.py`. It has no network access of its own.

Every 30 seconds, and when tabs change, it sends `{app, title, audible, self, names}` for each meeting tab. The URL is
never sent, because meeting links carry passwords. `host.py` writes the latest report to
`$XDG_RUNTIME_DIR/meet/browser-calls/<host pid>.json` and deletes it when the browser disconnects. `meet` reads
only reports newer than 90 seconds.

The `key` in `manifest.json` is a public key. It gives the unpacked extension the same id on every machine, which the
native host's `allowed_origins` needs. The matching private key is not in this repo and is not needed to use it.

## Files outside the meeting folders

| Path | What |
|---|---|
| `~/.config/meet/config` | settings (optional) |
| `<MEET_DIR>/.recording` | the running recording: pid, manual or auto, folder |
| `<MEET_DIR>/.watch.log` | output of recordings started by `meet watch` |
| `<MEET_DIR>/.merged/` | meetings that `meet compact` merged into another |
| `$XDG_RUNTIME_DIR/meet/browser-calls/` | the extension's reports |
