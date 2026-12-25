#!/bin/zsh
set -eu
cd "${0:A:h}"
dir="$HOME/Library/Application Support/FLPresence"
hardware="$HOME/Documents/Image-Line/FL Studio/Settings/Hardware/FL Presence"
app="$HOME/Applications/FL Presence.app"
name=local.flpresence.listener
plist="$HOME/Library/LaunchAgents/$name.plist"
domain="gui/$(id -u)"
if [[ "${1:-}" == remove ]]; then
  launchctl bootout "$domain/$name" 2>/dev/null || true
  rm -f "$hardware/device_FLPresence.py" "$plist" "$dir/Presence" "$dir/id" "$dir/last-ack"
  if [[ -f "$app/Contents/MacOS/FLPresenceSettings" ]]; then
    mv "$app" "$HOME/.Trash/FL Presence-$(date +%s).app"
  fi
  echo "Settings retained in $dir/settings.json"
  exit
fi
if [[ $# == 0 ]]; then
  read "client?Discord Application ID (press Return to keep existing settings): "
else
  client="$1"
fi
if [[ -n "$client" && ! "$client" =~ '^[0-9]{17,20}$' ]]; then echo 'Invalid ID'; exit 1; fi
if [[ -z "$client" && ! -s "$dir/id" ]]; then echo "An application ID is required."; exit 1; fi
if [[ -f build.command ]]; then ./build.command; fi
mkdir -p "$HOME/Applications"
if [[ -e "$app" && ! -f "$app/Contents/MacOS/FLPresenceSettings" ]]; then echo "Another app exists at $app"; exit 1; fi
ditto "build/FL Presence.app" "$app"
mkdir -p "$hardware"
cp device_FLPresence.py "$hardware/"
mkdir -p "$dir" "$HOME/Library/LaunchAgents"
cp build/Presence "$dir/Presence.new"
launchctl bootout "$domain/$name" 2>/dev/null || true
mv "$dir/Presence.new" "$dir/Presence"
if [[ -n "$client" ]]; then print -r -- "$client" > "$dir/id"; fi
auto=yes
login=no
if [[ -f "$plist" ]]; then
  plutil -extract WatchPaths xml1 -o - "$plist" >/dev/null 2>&1 || auto=no
  if [[ "$(plutil -extract RunAtLoad raw "$plist" 2>/dev/null || true)" == true ]]; then login=yes; fi
fi
plutil -create xml1 "$plist"
plutil -insert Label -string "$name" "$plist"
plutil -insert ProgramArguments -json '[]' "$plist"
plutil -insert ProgramArguments.0 -string "$dir/Presence" "$plist"
plutil -insert ProgramArguments.1 -string rpc "$plist"
logs="$HOME/Documents/Image-Line/FL Studio/Support/Logs/Startup"
mkdir -p "$logs"
if [[ $auto == yes ]]; then
plutil -insert WatchPaths -json '[]' "$plist"
plutil -insert WatchPaths.0 -string "$logs" "$plist"
fi
if [[ $login == yes ]]; then plutil -insert RunAtLoad -bool YES "$plist"; fi
plutil -insert ThrottleInterval -integer 2 "$plist"
plutil -insert ProcessType -string Background "$plist"
launchctl bootstrap "$domain" "$plist"
if [[ $auto == yes ]] && pgrep -x OsxFL >/dev/null; then launchctl kickstart "$domain/$name"; fi
echo 'On-demand Presence installed.'
open "$app" 
