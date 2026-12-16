# Troubleshooting

Start with `meet doctor`: it lists every tool `meet` uses, whether it was found, and what it is for.

## The transcript is empty

- Look at `whisper.log` in the meeting folder: whisper.cpp writes its errors there.
- Check the model path (`meet doctor` prints it) and that `whisper-cli` runs by hand. It reads WAV only, so convert
  first: `ffmpeg -i audio.opus -ar 16000 test.wav`, then `whisper-cli -m <model> -f test.wav`.
- `gawk` must be installed. The default `awk` on Debian and Ubuntu cannot read whisper's output.

## Everything is labelled `Me`, or `Them` is missing

- `Them` is the monitor of your default output device. If the call plays through another device, set that device as
  the default before recording.
- Without headphones the call's audio reaches the mic and is labelled `Me`.

## No summary was written

The recording output says why. Common causes: `claude` is not installed or not signed in, or the request failed. The
transcript is safe; run `meet summarize` in the meeting folder (or `meet summarize <part of its name>`) to try again.

## `meet watch` does not notice a call

- `meet doctor` shows whether a browser is reporting. If none is: load the extension in the profile you use for calls,
  and run `./install.sh` again if that browser was installed after `meet`.
- After updating the repo, reload the extension on the browser's extensions page.
- Without the extension and without Hyprland, only the native Zoom app is detected.
- Brave profiles started with `--user-data-dir` in a folder outside `~/.config/BraveSoftware` need
  `MEET_BROWSER_DIRS=/that/folder ./install.sh`.

## `meet watch` recorded something that was not a call

Close finished meeting tabs: an open Meet or Zoom tab plus any audio from the browser looks like a call where you are
muted. `meet stop` ends the recording, and it is not started again until that call is no longer detected.

## A recording did not stop, or something is stuck

`meet kill` lists every running `meet` process with what it started (ffmpeg, whisper, claude) and ends them after you
confirm. Recordings cut off this way keep their audio; `meet summarize <name>` transcribes and summarizes them.

## Live transcription falls behind

Each 30-second chunk has to be transcribed in under 30 seconds. On a slow machine use a smaller model
(`MEET_WHISPER_MODEL`), build whisper.cpp with GPU support, or set `MEET_LIVE=0` to transcribe after the call.
