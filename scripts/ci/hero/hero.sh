#!/usr/bin/env bash
# Stages a real desktop for the README's hero picture: the released Tessera tiling real apps with real
# content (Tessera on GitHub, a Wikipedia page, a to-do list, Finder, Activity Monitor, Terminal running
# the tessera tool), on our own wallpaper, with gaps and the focus border. Saves screenshots as windows
# come and go. Used by .github/workflows/hero.yml. Nothing here is mocked: every pixel is a real app.
#
#   ./scripts/ci/hero/hero.sh light hero-results
#   ./scripts/ci/hero/hero.sh dark  hero-results
set -uo pipefail
cd "$(dirname "$0")/../../.."
MODE="${1:-light}"
OUT="${2:-hero-results}"
mkdir -p "$OUT"
BUNDLE=com.vikram.Tessera
APP=/Applications/Tessera.app
CLI="$APP/Contents/Resources/bin/tessera"
WORK=/tmp/hero && rm -rf "$WORK" && mkdir -p "$WORK"
export PS4='+ $(date +%H:%M:%S) '
set -x
limit() { local secs=$1; shift; perl -e 'alarm shift; exec @ARGV' "$secs" "$@"; }
shot() {   # name: the screen, plus where every window was
  screencapture -x "$OUT/$1.png"
  limit 10 "$CLI" list-windows --json > "$OUT/$1.json" 2>&1
}
{ sw_vers; uname -m; system_profiler SPDisplaysDataType | grep -i -E "resolution|retina"; } > "$OUT/system.txt" 2>&1

# --- The released Tessera, the file people get from Homebrew.
for try in 1 2 3 4 5; do
  limit 60 curl -fsSL -o "$WORK/Tessera.zip" "${TESSERA_ZIP_URL:-https://github.com/vik101/Tessera/releases/latest/download/Tessera.zip}" && break
  sleep 20
done
ditto -x -k "$WORK/Tessera.zip" "$WORK/dl" || { echo "could not download Tessera"; exit 1; }
sudo rm -rf "$APP" && sudo ditto "$WORK/dl/Tessera.app" "$APP"
for db in "/Library/Application Support/com.apple.TCC/TCC.db" "$HOME/Library/Application Support/com.apple.TCC/TCC.db"; do
  sudo sqlite3 "$db" "INSERT OR REPLACE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, policy_id, indirect_object_identifier_type, indirect_object_identifier, indirect_object_code_identity, flags, last_modified) VALUES ('kTCCServiceAccessibility', '$BUNDLE', 0, 2, 4, 1, NULL, NULL, 0, 'UNUSED', NULL, 0, $(date +%s));" || true
done

# --- The look: light or dark, our own wallpaper, the Dock tucked away, Finder in icon view.
python3 -m pip install --quiet --break-system-packages pillow numpy 2>/dev/null || python3 -m pip install --quiet pillow numpy
python3 scripts/ci/hero/wallpaper.py "$MODE" "$WORK/wallpaper.png" 2560 1440
if [[ "$MODE" == dark ]]; then defaults write -g AppleInterfaceStyle -string Dark; else defaults delete -g AppleInterfaceStyle 2>/dev/null; fi
cat > "$WORK/theme.swift" <<'SWIFT'
import Foundation
DistributedNotificationCenter.default().postNotificationName(.init("AppleInterfaceThemeChangedNotification"), object: nil, userInfo: nil, deliverImmediately: true)
SWIFT
limit 120 swift "$WORK/theme.swift"
limit 120 swift scripts/ci/hero/set-wallpaper.swift "$WORK/wallpaper.png"
defaults write com.apple.dock autohide -bool true
defaults write com.apple.finder FXPreferredViewStyle -string icnv
defaults write com.apple.finder ShowStatusBar -bool false
killall Dock Finder SystemUIServer 2>/dev/null
sleep 5
shot 0-desktop

# --- Tessera: Auto layout on, gaps, the focus border, every window in front.
defaults delete "$BUNDLE" >/dev/null 2>&1
defaults write "$BUNDLE" settingsVersion -int 2
defaults write "$BUNDLE" autoTile -bool YES
defaults write "$BUNDLE" askedAboutMacTiling -bool YES
defaults write "$BUNDLE" gap -int 12
defaults write "$BUNDLE" outerGap -int 14
defaults write "$BUNDLE" border -bool YES
defaults write "$BUNDLE" borderWidth -float 3
defaults write "$BUNDLE" frontLimit -int -1
limit 30 open "$APP"
sleep 8

# --- Real content.
cat > "$WORK/plan.html" <<'HTML'
<html><body style="font-family: 'Helvetica Neue'; font-size: 15px; line-height: 1.5">
<h2 style="font-size: 22px">Launch week</h2>
<p>&#x2705; Record the demo<br>&#x2705; Write the release notes<br>&#x2705; Update the screenshots<br>
&#x2B1C; Share the launch post<br>&#x2B1C; Answer new issues<br>&#x2B1C; Plan 3.1</p>
<p style="color: #888">Shortcuts to show: &#x2303;&#x2325;A auto-tile, &#x2303;&#x2325;&#x2190; left half, &#x2303;&#x2325;Space pick a window</p>
</body></html>
HTML
textutil -convert rtf -output "$WORK/Launch week.rtf" "$WORK/plan.html"
cat > "$WORK/tessera.command" <<COMMAND
#!/bin/bash
# Shows the tessera tool's real answers, asked again every 2 seconds so they always match the screen.
export PATH="$APP/Contents/Resources/bin:\$PATH"
printf '\033]0;tessera\007'
while true; do
  out=\$( { printf '~ %% tessera list-desktops\n'; tessera list-desktops; printf '\n~ %% tessera list-windows --format "%%{state}  %%{app-name}"\n'; tessera list-windows --format '%{state}  %{app-name}'; printf '\n~ %% '; } 2>&1 )
  clear; printf '%s' "\$out"
  sleep 2
done
COMMAND
chmod +x "$WORK/tessera.command"

limit 30 open -a Safari "https://github.com/vik101/Tessera"; sleep 6
if [[ -d "/Applications/Google Chrome.app" ]]; then
  limit 30 open -na "Google Chrome" --args --no-first-run --no-default-browser-check --new-window "https://en.wikipedia.org/wiki/Tessellation"; sleep 6
fi
limit 30 open -a TextEdit "$WORK/Launch week.rtf"; sleep 3
limit 30 open /System/Applications; sleep 3
limit 30 open -a "Activity Monitor"; sleep 3
limit 30 open -a Terminal "$WORK/tessera.command"; sleep 10
shot 6-auto

# The layout picture Tessera shows when you switch (⌃⌥1 does the same).
limit 10 "$CLI" layout grid; sleep 3
limit 10 "$CLI" layout auto; sleep 0.4
screencapture -x "$OUT/6-auto-hud.png"
sleep 3
limit 10 "$CLI" layout main-and-side; sleep 4
shot 6-main-and-side
limit 10 "$CLI" layout auto; sleep 4

# One more app, then fewer.
limit 30 open -a Calendar; sleep 8
shot 7-auto
pkill -x Calendar; sleep 4
pkill -x "Activity Monitor"; sleep 5
shot 5-auto
pkill -x "Google Chrome"; sleep 5
shot 4-auto
ls -la "$OUT" > "$OUT/files.txt"
