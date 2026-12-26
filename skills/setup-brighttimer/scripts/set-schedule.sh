#!/bin/bash
# Sets BrightTimer's Auto Schedule curve. Quit BrightTimer first, and open it again afterwards.
#
#   set-schedule.sh 05:00=8 09:00=22 13:40=58 17:20=14
#   set-schedule.sh --check 05:00=8 09:00=22     Only check the points, change nothing
#
# Each point is a 24-hour time (00:00-23:59) and a brightness in percent (0-100).
# The current settings are backed up first. Uses only tools that come with macOS.
set -euo pipefail

app_domain="io.github.not-cr4ck3d.BrightTimer"
domain="${BRIGHTTIMER_DOMAIN:-$app_domain}" # Another domain is only for testing this script

fail() {
    echo "Error: $1" >&2
    exit 1
}

check_only=false
if [[ "${1:-}" == "--check" ]]; then
    check_only=true
    shift
fi
[[ $# -gt 0 ]] || fail "give at least one point, such as 08:00=50"

# Check everything before changing anything. The app ignores a schedule with even one bad point.
lines=""
for point in "$@"; do
    [[ "$point" =~ ^([0-9]{1,2}):([0-9]{2})=([0-9]{1,3})$ ]] || fail "'$point' isn't a time and level such as 08:00=50"
    hour=$((10#${BASH_REMATCH[1]}))
    minute=$((10#${BASH_REMATCH[2]}))
    level=$((10#${BASH_REMATCH[3]}))
    [[ $hour -le 23 && $minute -le 59 ]] || fail "'$point' needs a time from 00:00 to 23:59"
    [[ $level -le 100 ]] || fail "'$point' needs a brightness from 0 to 100"
    lines+="$((hour * 60 + minute)) $level"$'\n'
done
lines=$(printf '%s' "$lines" | sort -n)
[[ -z "$(printf '%s\n' "$lines" | cut -d ' ' -f 1 | uniq -d)" ]] || fail "two points have the same time"

json=""
summary=""
while read -r minute level; do
    json+="${json:+,}{\"id\":\"$(uuidgen)\",\"minute\":$minute,\"brightness\":$level}"
    summary+=$(printf '  %02d:%02d  %d%%' $((minute / 60)) $((minute % 60)) "$level")$'\n'
done <<< "$lines"
json="[$json]"

if $check_only; then
    printf 'These points are valid. Nothing was changed.\n%s' "$summary"
    exit 0
fi

# The app reads its settings only when it opens, and would save over these while it's running.
if [[ "$domain" == "$app_domain" ]] && pgrep -x BrightTimer > /dev/null; then
    fail "BrightTimer is open. Quit it, then run this again"
fi

backup_folder="${BRIGHTTIMER_BACKUP_FOLDER:-$HOME/Library/Application Support/BrightTimer Backups}"
mkdir -p "$backup_folder"
backup="$backup_folder/settings-$(date +%Y%m%d-%H%M%S)-$$.plist"
defaults export "$domain" "$backup"
[[ -s "$backup" ]] || fail "the current settings couldn't be backed up, so nothing was changed"

echo "Backup of the previous settings: $backup"
echo "To go back, quit BrightTimer and run:"
echo "  defaults delete $domain; defaults import $domain \"$backup\""
echo

defaults write "$domain" schedulePoints -data "$(printf '%s' "$json" | xxd -p | tr -d '\n')"
defaults write "$domain" matchesMac -bool false
defaults write "$domain" autoTimerEnabled -bool true

saved=$(defaults export "$domain" - | plutil -extract schedulePoints raw -o - - | base64 -D)
[[ "$saved" == "$json" ]] || fail "the saved schedule doesn't match. Go back to the backup with the command above"

printf 'Saved this schedule and turned on Auto Schedule:\n%s' "$summary"
echo "Open BrightTimer to use it."
