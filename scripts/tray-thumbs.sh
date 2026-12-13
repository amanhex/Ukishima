#!/bin/sh
src="$1"
[ -f "$src" ] || exit 0

cache="${XDG_CACHE_HOME:-$HOME/.cache}/ukishima/file-tray-thumbs"
mkdir -p "$cache" || exit 0

key="$(printf '%s' "$src" | sha256sum | cut -c1-16)"
stamp="$(stat -c %Y -- "$src" 2>/dev/null || echo 0)"
out="$cache/$key-$stamp.png"
if [ -s "$out" ]; then
    printf '%s\n' "$out"
    exit 0
fi

case "$(printf '%s' "$src" | tr '[:upper:]' '[:lower:]')" in
    *.mp4 | *.mkv | *.webm | *.mov | *.avi | *.m4v)
        ffmpeg -y -ss 1 -i "$src" -frames:v 1 -vf scale=320:-2 "$out.tmp.png" >/dev/null 2>&1
        [ -s "$out.tmp.png" ] || ffmpeg -y -ss 0 -i "$src" -frames:v 1 -vf scale=320:-2 "$out.tmp.png" >/dev/null 2>&1
        ;;
esac

if [ -s "$out.tmp.png" ]; then
    mv -f "$out.tmp.png" "$out"
else
    rm -f "$out.tmp.png"
fi

[ -s "$out" ] && printf '%s\n' "$out"
