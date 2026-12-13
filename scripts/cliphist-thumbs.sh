#!/bin/sh
MAGICK_CONFIGURE_PATH="$(dirname "$0")/magick-policy"
export MAGICK_CONFIGURE_PATH

cache="${XDG_CACHE_HOME:-$HOME/.cache}/ukishima/cliphist-thumbs"
mkdir -p "$cache"

list="$(cliphist list 2>/dev/null)"

ids="$(mktemp)"
have="$(mktemp)"
trap 'rm -f "$ids" "$have"' EXIT

printf '%s\n' "$list" | cut -f1 | sort -n > "$ids"

if [ -s "$ids" ]; then
    find "$cache" -maxdepth 1 -type f -name '*.png' -printf '%f\n' \
        | sed 's/\.png$//' | sort -n > "$have"
    comm -23 "$have" "$ids" | while IFS= read -r id; do
        rm -f "$cache/$id.png"
    done
fi

printf '%s\n' "$list" | awk -F '\t' '/\[\[ binary data / && /(png|jpg|jpeg|gif|bmp|webp)/ {print $1}' | while IFS= read -r id; do
    thumb="$cache/$id.png"
    [ -s "$thumb" ] && continue
    if cliphist decode "$id" 2>/dev/null | magick - -strip -resize 128x128 "png:$thumb.tmp" 2>/dev/null; then
        if [ -s "$thumb.tmp" ]; then
            mv "$thumb.tmp" "$thumb"
        else
            rm -f "$thumb.tmp"
        fi
    else
        rm -f "$thumb.tmp"
    fi
done