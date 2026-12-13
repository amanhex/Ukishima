#!/bin/sh
MAGICK_CONFIGURE_PATH="$(dirname "$0")/magick-policy"
export MAGICK_CONFIGURE_PATH

STATE="${XDG_STATE_HOME:-$HOME/.local/state}"
flags="$STATE/ukishima/flags.json"
raw=$(jq -r '.wallpaperDir // ""' "$flags" 2>/dev/null || echo "")
[ -n "$raw" ] || raw=$(cat "$STATE/ukishima/wallpaper-dir" 2>/dev/null || true)
[ -n "$raw" ] || raw="$HOME/Pictures/Wallpapers"
wpdir=$(printf %s "$raw" | sed 's#/*$##')
cache="${XDG_CACHE_HOME:-$HOME/.cache}/ukishima/wp-thumbs"
key=$(printf %s "$wpdir" | md5sum | cut -d' ' -f1)
dir="$cache/$key"
mkdir -p "$dir"
printf %s "$wpdir" > "$dir/.srcdir"

sources() {
    find "$1" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.gif' \
        -o -iname '*.webp' -o -iname '*.mp4' -o -iname '*.webm' \
        -o -iname '*.mkv' -o -iname '*.mov' \) -printf '%f\n' | sort -u
}

thumbs() {
    find "$1" -maxdepth 1 -type f -name '*.png' -printf '%f\n' \
        | sed 's/\.png$//' | sort -u
}

prune_dir() {
    s=$(mktemp)
    h=$(mktemp)
    sources "$2" > "$s"
    thumbs "$1" > "$h"
    comm -23 "$h" "$s" | while IFS= read -r base; do
        rm -f "$1/$base.png"
    done
    rm -f "$s" "$h"
}

prune_dir "$dir" "$wpdir"

find "$wpdir" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.gif' \
    -o -iname '*.webp' -o -iname '*.mp4' -o -iname '*.webm' \
    -o -iname '*.mkv' -o -iname '*.mov' \) | while IFS= read -r src; do
    thumb="$dir/$(basename "$src").png"
    if [ ! -s "$thumb" ] || [ "$src" -nt "$thumb" ]; then
        case "$src" in
            *.[Mm][Pp]4|*.[Ww][Ee][Bb][Mm]|*.[Mm][Kk][Vv]|*.[Mm][Oo][Vv])
                ffmpeg -y -loglevel quiet -i "$src" -frames:v 1 -vf 'scale=512:-2' -f image2 -c:v png "$thumb.tmp" 2>/dev/null
                ;;
            *)
                magick "${src}[0]" -strip -resize 512x "png:$thumb.tmp" 2>/dev/null
                ;;
        esac
        if [ -s "$thumb.tmp" ]; then
            mv "$thumb.tmp" "$thumb"
        else
            rm -f "$thumb.tmp"
        fi
    fi
done

raw_flags=$(jq -r '.wallpaperDir // ""' "$flags" 2>/dev/null || echo "")
raw_state=$(cat "$STATE/ukishima/wallpaper-dir" 2>/dev/null || true)
for d in "$cache"/*/; do
    [ -d "$d" ] || continue
    k=$(basename "$d")
    [ "$k" = "$key" ] && continue
    if [ -f "$d/.srcdir" ]; then
        src=$(cat "$d/.srcdir")
    else
        src=""
        for r in "$raw_flags" "$raw_state"; do
            [ -n "$r" ] || continue
            if [ "$(printf %s "$r" | md5sum | cut -d' ' -f1)" = "$k" ]; then
                src="$r"
                break
            fi
        done
    fi
    nsrc=$(printf %s "$src" | sed 's#/*$##')
    if [ -n "$nsrc" ] && [ -d "$nsrc" ] && [ "$nsrc" != "$wpdir" ]; then
        printf %s "$nsrc" > "$d/.srcdir"
        prune_dir "$d" "$nsrc"
        if [ -z "$(find "$d" -maxdepth 1 -type f -name '*.png' -print -quit)" ]; then
            rm -rf "$d"
        fi
    else
        rm -rf "$d"
    fi
done
