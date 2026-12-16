#!/usr/bin/env bash
# Installs tertulia (the `meet` command) by linking this repo into place.
# Safe to run again; the repo has to stay where it is (everything is a symlink into it).
#   ./install.sh            meet, plus the meet-tabs native host for every Chromium-family browser found
#   ./install.sh uninstall  remove the links and host files (keeps your meetings and whisper.cpp)
# whisper.cpp and its model are not installed by this script: see README.md. `meet doctor` shows what is missing.
# Browsers in unusual places: MEET_BROWSER_DIRS=/path/to/user-data-dir[:/another] ./install.sh
set -euo pipefail
shopt -s nullglob
R=$(cd "$(dirname "$0")" && pwd)
BIN=~/.local/bin
SHARE=~/.local/share/meet-tabs
HOST=dev.meet.tabs
EXT_ID=njnlbcjeolibbkpohkjdigdcibpbgdme   # follows from the public key in meet-tabs/extension/manifest.json

have() { command -v "$1" >/dev/null 2>&1; }
link() { mkdir -p "$(dirname "$2")"; [[ -L $2 || ! -e $2 ]] || mv "$2" "$2.bak"; ln -sfn "$1" "$2"; echo "  $2 → $1"; }
unlink_ours() { if [[ -L $1 && $(readlink "$1") == "$R"/* ]]; then rm "$1"; echo "  removed $1"; fi; }

# Browser data dirs that exist: each has its own NativeMessagingHosts folder. Brave keeps one dir per profile
# started with --user-data-dir under BraveSoftware.
browser_dirs() {
  local d extra=()
  [[ -z ${MEET_BROWSER_DIRS:-} ]] || IFS=: read -ra extra <<<"$MEET_BROWSER_DIRS"
  for d in ~/.config/BraveSoftware/*/ ~/.config/google-chrome*/ ~/.config/chromium/ ~/.config/microsoft-edge*/ \
           ~/.config/vivaldi*/ ${extra[@]+"${extra[@]}"}; do
    if [[ -d $d ]]; then echo "${d%/}"; fi
  done
}

if [[ ${1:-} == uninstall ]]; then
  echo "Removing meet:"
  unlink_ours "$BIN/meet"; unlink_ours "$SHARE/extension"; unlink_ours "$SHARE/host.py"
  while IFS= read -r d; do
    if [[ -e $d/NativeMessagingHosts/$HOST.json ]]; then rm "$d/NativeMessagingHosts/$HOST.json"; echo "  removed $d/NativeMessagingHosts/$HOST.json"; fi
  done < <(browser_dirs)
  echo "Kept: your meetings and whisper.cpp."
  echo "Also remove the meet-tabs extension from your browser's extensions page."
  exit 0
fi
[[ -z ${1:-} ]] || { echo "install.sh: unknown argument \"$1\" (use: nothing or uninstall)"; exit 1; }
have jq || { echo "install.sh: jq is needed (it is also one of meet's dependencies)."; exit 1; }

echo "Linking:"
link "$R/bin/meet" "$BIN/meet"
link "$R/meet-tabs/extension" "$SHARE/extension"
link "$R/meet-tabs/host.py" "$SHARE/host.py"

# Native messaging host: lets the extension tell meet which tabs are in a call. One manifest per browser data dir.
n=0
while IFS= read -r d; do
  mkdir -p "$d/NativeMessagingHosts"
  jq -n --arg name "$HOST" --arg path "$SHARE/host.py" --arg origin "chrome-extension://$EXT_ID/" \
    '{name: $name, description: "meet tabs native host", path: $path, type: "stdio", allowed_origins: [$origin]}' \
    > "$d/NativeMessagingHosts/$HOST.json"
  echo "  $d/NativeMessagingHosts/$HOST.json"
  n=$((n + 1))
done < <(browser_dirs)
if ((n)); then
  echo "Browser: open the extensions page (brave://extensions, chrome://extensions…), turn on developer mode and"
  echo "  \"Load unpacked\" $SHARE/extension, once per profile. Reload it there after updating this repo."
else
  echo "No Brave, Chrome, Chromium, Edge or Vivaldi data dir found: skipped the browser part (\`meet watch\` then only"
  echo "  sees native Zoom and, on Hyprland, window titles). Run this again after installing a browser."
fi

case :$PATH: in *":$BIN:"*) ;; *) echo "Note: $BIN is not on your PATH; add it to run \`meet\`." ;; esac
echo
"$R/bin/meet" doctor || true
