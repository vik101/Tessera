#!/usr/bin/env bash
# Stages a real desktop for the README's hero picture: the released Tessera tiling real apps with real
# content (Tessera on GitHub, a Wikipedia page, a to-do list, Calendar, Finder, Terminal running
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

# --- The look: a roomy (Retina if offered) screen, light or dark, our own wallpaper, the Dock tucked away.
limit 120 swift scripts/ci/hero/screen.swift > "$OUT/screen.txt" 2>&1
python3 -m pip install --quiet --break-system-packages pillow numpy 2>/dev/null || python3 -m pip install --quiet pillow numpy
python3 scripts/ci/hero/wallpaper.py "$MODE" "$WORK/wallpaper.png" 2880 1800
dark=false; [[ "$MODE" == dark ]] && dark=true
if [[ $dark == true ]]; then defaults write -g AppleInterfaceStyle -string Dark; else defaults delete -g AppleInterfaceStyle 2>/dev/null; fi
# Not System Events: on a Mac that hasn't allowed it, macOS would show a permission prompt in the picture.
limit 120 swift scripts/ci/hero/appearance.swift "$MODE" > "$OUT/appearance.txt" 2>&1
defaults read -g AppleInterfaceStyle >> "$OUT/appearance.txt" 2>&1
limit 120 swift scripts/ci/hero/set-wallpaper.swift "$WORK/wallpaper.png"
defaults write com.apple.dock autohide -bool true
defaults write com.apple.finder FXPreferredViewStyle -string icnv
defaults write com.apple.finder ShowStatusBar -bool false
defaults write com.apple.TextEdit ShowRuler -bool false
killall Dock Finder SystemUIServer 2>/dev/null
# Chrome came from Homebrew on this Mac and still carries the download mark: clear it so no prompt shows.
[[ -d "/Applications/Google Chrome.app" ]] && sudo xattr -dr com.apple.quarantine "/Applications/Google Chrome.app"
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
  read -r -t 2 _ || true   # waits on the keyboard, so the title shows no "sleep"
done
COMMAND
chmod +x "$WORK/tessera.command"

swiftc -O scripts/ci/hero/press-button.swift -o /tmp/press-button 2> "$OUT/press-button-build.txt"
swiftc -O scripts/ci/keys.swift -o /tmp/keys 2> "$OUT/keys-build.txt"
major=$(sw_vers -productVersion | cut -d. -f1)
readme="https://github.com/vik101/Tessera#readme"   # the repo page, scrolled to the README: icon, name, tagline
# Wikipedia sometimes turns GitHub's test Macs away ("Too many requests"); then show Tessera's own docs.
second="https://en.wikipedia.org/wiki/Tessellation"
[[ "$(curl -s -o /dev/null -w '%{http_code}' -A 'Mozilla/5.0 (Macintosh)' "$second")" == 200 ]] \
  || second="https://github.com/vik101/Tessera/blob/main/docs/auto-tile.md"
echo "second page: $second" > "$OUT/pages.txt"
chrome() { limit 30 open -na "Google Chrome" --args --no-first-run --no-default-browser-check --new-window "$1"; sleep 8; }
# Safari draws nothing on GitHub's macOS 26 Macs (it does on 15), so there Chrome shows both pages.
if (( major >= 26 )); then chrome "$readme"; first=com.google.Chrome; else limit 30 open -a Safari "$readme"; sleep 15; first=com.apple.Safari; fi
# The jump to #readme lands with the README low in the window: scroll down so its icon and name sit at the top.
/tmp/keys activate "$first"; sleep 1
for i in 1 2 3 4 5 6; do /tmp/keys press "" 0x7D; sleep 0.3; done
sleep 2
shot 1-first-page
[[ -d "/Applications/Google Chrome.app" ]] && chrome "$second"
limit 30 open -a TextEdit "$WORK/Launch week.rtf"; sleep 3
/tmp/keys activate com.apple.TextEdit; sleep 1; /tmp/keys press cmd 0x0F; sleep 1   # ⌘R hides the ruler
limit 30 open -a Calendar; sleep 6
/tmp/press-button com.apple.iCal Continue >> "$OUT/pages.txt" 2>&1; sleep 2
limit 30 open /System/Applications; sleep 3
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
limit 30 open -a "Activity Monitor"; sleep 6
shot 7-auto
pkill -x "Activity Monitor"; sleep 4
pkill -x Calendar; sleep 5
shot 5-auto
pkill -x "Google Chrome"; sleep 5
shot 4-auto
ls -la "$OUT" > "$OUT/files.txt"
