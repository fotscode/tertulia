# tertulia

Meeting notes for Linux that stay on your disk. Its command, `meet`, records your microphone and the call audio,
transcribes them on your machine with [whisper.cpp](https://github.com/ggml-org/whisper.cpp), labels who spoke
(Me / Them), and can write a summary with Claude. It is a do-it-yourself alternative to Granola: one bash script, plain
files, no bot joining the call.

A *tertulia* is a regular gathering of people who meet to talk.

**Status:** built for one setup (Arch Linux, Hyprland, PipeWire, Brave) and shared as it is. Recording, transcription
and summaries are used daily. `meet watch` and participant names are beta. See [Limits](#limits).

## What it does

- `meet record "Weekly sync"` records until you press Ctrl+C or run `meet stop`.
- The transcript is written while the call runs (`meet tail` follows it), with `Me:` and `Them:` lines taken from the
  two audio channels: left is your mic, right is what your computer plays.
- After the call it writes `summary.md`: participants, summary, decisions, action items, open questions. Notes you type
  in `notes.md` during the call are treated as what mattered most.
- `meet review "the client is Acme, not Acne"` fixes a summary and remembers the correction for future meetings.
- Meetings are plain text files, so `grep` or Claude Code run in `~/meetings` can search them and answer questions
  about past meetings.
- `meet watch` (beta) starts and stops recordings by itself when a Zoom, Google Meet or Teams call is on.

`meet help` lists every command and setting.

## What leaves your machine

- **Audio and transcription: nothing.** Recording and whisper.cpp run locally.
- **Summaries and `review`: text goes to Anthropic.** These run the
  [Claude Code](https://claude.com/claude-code) CLI (`claude -p`) under your own account and send it the transcript,
  your notes, the participant names and your corrections file. Audio is never sent. Set `MEET_SUMMARY=none` and don't
  use those commands if nothing may leave the machine; everything else works without Claude.
- **The browser extension has no network access.** It passes the meeting tab's title, whether it is playing audio and
  the names shown in the call to a local program. It never passes the URL.

## Recording consent

`meet` records everyone on the call, not only you. Whether that is legal without telling them depends on where you and
they are: some places allow it when one participant consents, others require everyone's consent, and some treat secret
recording as a crime. Workplace rules and data-protection law (such as GDPR) can also apply to the transcripts and names
it stores. Tell people you are recording and get their agreement before you start. `meet watch` starts recording on its
own, so only use it where that is always fine. This is not legal advice.

## Requirements

| Needed for | Tools |
|---|---|
| Recording and transcription | Linux with PulseAudio or PipeWire (`pipewire-pulse`), bash 5+, GNU grep and coreutils, `gawk`, `jq`, `ffmpeg` (with PulseAudio input and libopus), whisper.cpp and a model |
| Summaries, `review` | Claude Code CLI (`claude`), signed in |
| `watch` | `pactl` 16+, and the browser extension (needs `python3`) or Hyprland |
| `compact` picker, notifications | `fzf`, `notify-send` |

On Arch: `sudo pacman -S --needed gawk jq ffmpeg fzf libnotify libpulse python`.
On Debian or Ubuntu (not tested): `sudo apt install gawk jq ffmpeg fzf libnotify-bin pulseaudio-utils python3`.

## Install

1. Build whisper.cpp and download a model (about 1.6 GB for `large-v3-turbo`):

   ```sh
   git clone https://github.com/ggml-org/whisper.cpp ~/.local/opt/whisper.cpp
   cd ~/.local/opt/whisper.cpp
   cmake -B build          # GPU: add -DGGML_VULKAN=1 (AMD, Intel, NVIDIA) or -DGGML_CUDA=1 (NVIDIA)
   cmake --build build -j --config Release
   sh ./models/download-ggml-model.sh large-v3-turbo
   ```

   Without a GPU you may need a smaller model (`small`, `base`) for the live transcript to keep up with the call.
   If whisper.cpp or the model live somewhere else, set `MEET_WHISPER_BIN` and `MEET_WHISPER_MODEL`.

2. Install tertulia. The repo has to stay where you clone it, because the installer only makes symlinks:

   ```sh
   git clone https://github.com/fotscode/tertulia ~/.local/opt/tertulia
   cd ~/.local/opt/tertulia
   ./install.sh
   ```

   It ends by running `meet doctor`, which shows what is installed and what each missing tool is for.

3. Optional, for `meet watch` and participant names: load the extension in Brave, Chrome, Chromium, Edge or Vivaldi.
   Open the extensions page, turn on developer mode, choose "Load unpacked" and pick
   `~/.local/share/meet-tabs/extension`. Do it once per browser profile.

`./install.sh uninstall` removes the links again and keeps your meetings.

## Use

```sh
meet record "Weekly sync" --with "Ana, Juan" --agenda "roadmap"
meet stop            # from another terminal; Ctrl+C in the first one does the same
meet review          # fix the latest summary
```

Each meeting is a folder in `~/meetings/`:

```
2026-12-05_1030_weekly-sync/
  notes.md         type here during the call
  transcript.txt   [00:01:12] Me: … / [00:01:15] Them: …
  summary.md       written by Claude (older versions: summary.v1.md, …)
  audio.opus       stereo, left = you, right = the call (about 11 MB per hour)
  meta.json        times, word count, cost of the summary
```

Three more files help accuracy, all optional:

- `~/meetings/CORRECTIONS.md`: known mishearings, people and terms. Every summary reads it and `meet review` adds to it.
- `~/meetings/.context/default.txt`: a glossary of names and terms given to whisper as spelling hints.
- `~/meetings/.me`: your display names in calls, one per line, so you are not listed as a participant.

### Settings

Set `MEET_*` variables in the environment, or as lines in `~/.config/meet/config` (the environment wins):

```
MEET_DIR=~/notes/meetings
MEET_LANG=es
MEET_WHISPER_MODEL=~/.local/opt/whisper.cpp/models/ggml-small.bin
MEET_SUMMARY=none
```

`meet help` lists all of them.

## Limits

- **Use headphones.** With speakers, the call's audio reaches your mic and other people's words get labelled `Me`.
- **`Them` is everything your computer plays**, including music and notification sounds.
- **The live transcript works in 30-second chunks**, so a word at a chunk boundary can be cut. `MEET_LIVE=0` transcribes
  the whole recording in one pass after the call.
- **Summaries need Claude Code.** There is no local-model option yet.
- **`meet watch` (beta)** sees the native Zoom app through its use of the mic. Calls in a browser need the extension
  (Chromium-family browsers only) or Hyprland, whose window titles it reads. Firefox calls are detected only on
  Hyprland. Its title rules know English and Spanish. It can start a recording by mistake when a finished meeting's tab
  is still open while the browser plays other audio.
- **Participant names (beta)** are read from the meeting page and break when Zoom, Meet or Teams change their pages.
- **Tested on one machine.** Other distributions, desktops and browsers should work but have not been tried. Issues
  and fixes are welcome.

More detail: [how it works](docs/how-it-works.md), [troubleshooting](docs/troubleshooting.md).

## Credits and licence

MIT, see [LICENSE](LICENSE). tertulia runs other people's work, which you install yourself:

- [whisper.cpp](https://github.com/ggml-org/whisper.cpp) and OpenAI's Whisper models (MIT)
- [FFmpeg](https://ffmpeg.org), [jq](https://jqlang.org), [fzf](https://github.com/junegunn/fzf)

Not affiliated with Granola, Anthropic, Zoom, Google or Microsoft.
