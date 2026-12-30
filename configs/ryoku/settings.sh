#!/bin/sh
set -eu

repo=$(cd "$(dirname "$0")/settings" && pwd)
live=${XDG_CONFIG_HOME:-$HOME/.config}/ryoku
state=${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles
stores="brand desktop launcher matugen plugins ryogami shell stage theme visualizer widgets"
overlays="niri/rebinds.kdl niri/settings.kdl"

save() {
    for name in $stores; do
        [ -f "$live/$name.json" ] || continue
        jq 'if type == "object" then del(.general.weather_location_query, .phone.scrcpy.wirelessIp) else . end' \
            "$live/$name.json" > "$repo/$name.json.tmp"
        mv "$repo/$name.json.tmp" "$repo/$name.json"
    done
    for file in $overlays; do
        [ -f "$live/user_edits/$file" ] || continue
        mkdir -p "$repo/user_edits/$(dirname "$file")"
        cp "$live/user_edits/$file" "$repo/user_edits/$file"
    done
    echo "Saved Ryoku settings to $repo"
}

restore() {
    [ -f "$repo/shell.json" ] || { echo "No saved settings in $repo" >&2; exit 1; }
    [ -d "$live" ] || { echo "$live is missing, log in to Ryoku once first" >&2; exit 1; }
    backup=$state/ryoku-backup-$(date +%Y%m%d-%H%M%S)
    mkdir -p "$backup"
    cp -a "$live/." "$backup/"
    for name in $stores; do
        [ -f "$repo/$name.json" ] || continue
        if [ "$name" = shell ] && [ -f "$live/shell.json" ]; then
            jq -s '.[0] * .[1]' "$live/shell.json" "$repo/shell.json" > "$live/shell.json.tmp"
        else
            cp "$repo/$name.json" "$live/$name.json.tmp"
        fi
        mv "$live/$name.json.tmp" "$live/$name.json"
    done
    for file in $overlays; do
        [ -f "$repo/user_edits/$file" ] || continue
        mkdir -p "$live/user_edits/$(dirname "$file")"
        cp "$repo/user_edits/$file" "$live/user_edits/$file"
    done
    ryoku materialize
    ryoku reload
    touch "$state/ryoku-restored"
    echo "Restored Ryoku settings, previous ones are in $backup"
}

case "${1:-}" in
    save) save ;;
    restore) restore ;;
    *) echo "Usage: $0 save|restore" >&2; exit 1 ;;
esac
