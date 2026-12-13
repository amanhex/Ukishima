#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$SCRIPT_DIR/wm.sh"

STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
STATE_DIR="$STATE_HOME/ukishima"
mkdir -p "$STATE_DIR"
WALLPAPER_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/ukishima/wallpapers"
mkdir -p "$WALLPAPER_CACHE"

for name in wallpaper-dir wallpaper wallpaper-map wallpaper-bag wallpaper-fit wallpaper-fps; do
    legacy="$STATE_HOME/ukishima-$name"
    [ -f "$legacy" ] && cp -n -- "$legacy" "$STATE_DIR/$name"
done
for legacy in "$STATE_HOME"/ukishima-wallpaper-still*.png "$STATE_DIR"/wallpaper-still*.png; do
    [ -f "$legacy" ] || continue
    name=${legacy##*/}
    case "$name" in ukishima-*) name=${name#ukishima-} ;; esac
    cp -n -- "$legacy" "$WALLPAPER_CACHE/$name"
done

flags_file="$STATE_DIR/flags.json"
WPDIR=$(jq -r '.wallpaperDir // ""' "$flags_file" 2>/dev/null || echo "")
[ -n "$WPDIR" ] || WPDIR=$(cat "$STATE_DIR/wallpaper-dir" 2>/dev/null || true)
FIT=$(jq -r '.wallpaperFit // "crop"' "$flags_file" 2>/dev/null || echo crop)
FPS=$(jq -r '.wallpaperFps // 60' "$flags_file" 2>/dev/null || echo 60)
FPS=${FPS:-60}
TRANS=$(jq -r '.wallpaperTransition // "wave"' "$flags_file" 2>/dev/null || echo wave)
TRANS=${TRANS:-wave}
case "$FIT" in no|crop|fit|stretch) ;; *) FIT=crop ;; esac
case "$TRANS" in
    none|simple|fade|left|right|top|bottom|wipe|wave|grow|center|outer|random) ;;
    *) TRANS=wave ;;
esac
if [ -z "$WPDIR" ]; then
    for cand in "$HOME/Pictures/Wallpapers" "$HOME/Pictures/wallpapers" "$HOME/Wallpapers" "$HOME/wallpapers"; do
        [ -d "$cand" ] || continue
        n=$(find "$cand" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.gif' -o -iname '*.webp' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' \) | awk 'NR<=2' | wc -l)
        if [ "$n" -ge 2 ]; then WPDIR="$cand"; break; fi
    done
    [ -n "$WPDIR" ] || WPDIR="$HOME/Pictures/Wallpapers"
fi
RESOLVED="$STATE_DIR/wallpaper-dir"
printf '%s\n' "$WPDIR" > "$RESOLVED"
[ "${1:-}" = "resolve" ] && exit 0
STATE="$STATE_DIR/wallpaper"
MAP="$STATE_DIR/wallpaper-map"
BAG="$STATE_DIR/wallpaper-bag"
STILL="$WALLPAPER_CACHE/wallpaper-still.png"
FIT_STATE="$STATE_DIR/wallpaper-fit"
FPS_STATE="$STATE_DIR/wallpaper-fps"
WLOG="$STATE_DIR/wallcolors.log"

is_video() {
    case "${1##*.}" in
        [Mm][Pp]4|[Ww][Ee][Bb][Mm]|[Mm][Kk][Vv]|[Mm][Oo][Vv]) return 0 ;;
        *) return 1 ;;
    esac
}

MPV_PAT='[m]pvpaper'
mpv_running() { pgrep -f "$MPV_PAT" >/dev/null 2>&1; }
mpv_list() { pgrep -af "$MPV_PAT" || true; }
mpv_kill() { pkill -f "$MPV_PAT" 2>/dev/null || true; }

stop_mpv() {
    mpv_running || return 0
    mpv_kill
    for _ in $(seq 1 10); do
        mpv_running || return 0
        sleep 0.1
    done
    pkill -9 -f "$MPV_PAT" 2>/dev/null || true
    for _ in $(seq 1 10); do
        mpv_running || return 0
        sleep 0.1
    done
}

opts_for_fit() {
    fps_opt="fps=$FPS"
    case "$FIT" in
        no)      printf '%s' "no-audio loop-file=inf hwdec=auto video-unscaled=yes panscan=0 $fps_opt" ;;
        fit)     printf '%s' "no-audio loop-file=inf hwdec=auto panscan=0 $fps_opt" ;;
        stretch) printf '%s' "no-audio loop-file=inf hwdec=auto keepaspect=no panscan=0 $fps_opt" ;;
        *)       printf '%s' "no-audio loop-file=inf hwdec=auto panscan=1.0 $fps_opt" ;;
    esac
}

ensure_daemon() {
    awww query >/dev/null 2>&1 && return 0
    local i
    for i in $(seq 1 5); do
        sleep 0.2
        awww query >/dev/null 2>&1 && return 0
    done
    local attempt
    for attempt in 1 2 3 4 5; do
        awww-daemon >/dev/null 2>&1 &
        for i in $(seq 1 15); do
            awww query >/dev/null 2>&1 && return 0
            sleep 0.2
        done
    done
    return 1
}

list_pics() {
    find "$WPDIR" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.gif' -o -iname '*.webp' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' \)
}

refill_bag() {
    local current="" shuffled
    [ -r "$STATE" ] && current=$(cat "$STATE")
    shuffled=$(list_pics | shuf)
    [ -n "$shuffled" ] || return 0
    if [ "$(printf '%s\n' "$shuffled" | head -n1)" = "$current" ] && [ "$(printf '%s\n' "$shuffled" | wc -l)" -gt 1 ]; then
        shuffled=$(printf '%s\n' "$shuffled" | tail -n +2; printf '%s\n' "$current")
    fi
    mkdir -p "$(dirname "$BAG")"
    printf '%s\n' "$shuffled" > "$BAG"
}

pop_bag() {
    local line refilled=false
    mkdir -p "$(dirname "$BAG")"
    (
        flock 9
        while :; do
            if [ ! -s "$BAG" ]; then
                [ "$refilled" = true ] && exit 1
                refill_bag
                refilled=true
                [ -s "$BAG" ] || exit 1
            fi
            line=$(head -n1 "$BAG")
            tail -n +2 "$BAG" > "$BAG.tmp" && mv "$BAG.tmp" "$BAG"
            if [ -f "$line" ]; then
                printf '%s\n' "$line"
                exit 0
            fi
        done
    ) 9>"$BAG.lock"
}

daemon_painted() {
    local js
    js=$(awww query -j 2>/dev/null) || return 1
    if command -v jq >/dev/null 2>&1; then
        printf '%s' "$js" \
            | jq -e '[ .[]?[]?.displaying?.image? | select(type == "string" and length > 0) ] | length > 0' \
            >/dev/null 2>&1
        return $?
    fi
    printf '%s' "$js" | grep -qE '"image"[[:space:]]*:[[:space:]]*"[^"]+"'
}

outputs() {
    if [ "$UKISHIMA_WM" = hyprland ] && command -v hyprctl >/dev/null 2>&1; then
        hyprctl monitors -j 2>/dev/null | jq -r '.[].name'
    elif [ "$UKISHIMA_WM" = niri ] && command -v niri >/dev/null 2>&1; then
        niri msg --json outputs 2>/dev/null | jq -r 'keys[]'
    fi
}

focused_output() {
    if [ "$UKISHIMA_WM" = hyprland ] && command -v hyprctl >/dev/null 2>&1; then
        hyprctl monitors -j 2>/dev/null | jq -r '[.[] | select(.focused)] | first.name // empty'
    elif [ "$UKISHIMA_WM" = niri ] && command -v niri >/dev/null 2>&1; then
        niri msg --json focused-output 2>/dev/null | jq -r '.name // empty'
    fi
}

cursor_output() {
    local pos cx cy hit
    if [ "$UKISHIMA_WM" != hyprland ] || ! command -v hyprctl >/dev/null 2>&1; then
        focused_output
        return
    fi
    pos=$(hyprctl cursorpos 2>/dev/null) || { focused_output; return; }
    cx=${pos%%,*}
    cy=${pos##*, }
    hit=$(hyprctl monitors -j 2>/dev/null | jq -r --argjson cx "$cx" --argjson cy "$cy" \
        'map(select(
            $cx >= .x and $cx < .x + ((if (.transform % 2) == 1 then .height else .width end) / .scale) and
            $cy >= .y and $cy < .y + ((if (.transform % 2) == 1 then .width else .height end) / .scale)
        )) | first.name // empty')
    [ -n "$hit" ] && printf '%s\n' "$hit" || focused_output
}

map_get() {
    awk -F'\t' -v o="$1" '$1 == o { print $2; exit }' "$MAP" 2>/dev/null || true
}

map_put() {
    mkdir -p "$(dirname "$MAP")"
    { awk -F'\t' -v o="$1" '$1 != o' "$MAP" 2>/dev/null || true; printf '%s\t%s\n' "$1" "$2"; } > "$MAP.tmp"
    mv "$MAP.tmp" "$MAP"
}

map_put_all() {
    local o
    mkdir -p "$(dirname "$MAP")"
    : > "$MAP.tmp"
    for o in $(outputs); do
        printf '%s\t%s\n' "$o" "$1" >> "$MAP.tmp"
    done
    mv "$MAP.tmp" "$MAP"
}

make_still() {
    ffmpeg -y -loglevel error -i "$1" -frames:v 1 -f image2 -c:v png "$2.tmp" && mv "$2.tmp" "$2"
}

apply_visual() {
    local pic="$1" out="${2:-}" show="$1" st
    local -a oflag=() tflag=()
    [ -n "$out" ] && oflag=(--outputs "$out")
    case "${pic##*.}" in
        [Mm][Pp]4|[Ww][Ee][Bb][Mm]|[Mm][Kk][Vv]|[Mm][Oo][Vv]|[Gg][Ii][Ff])
            st="$STILL"
            [ -n "$out" ] && st="${STILL%.png}-$out.png"
            make_still "$pic" "$st" && show="$st"
            ;;
    esac
    if [ "$TRANS" = none ]; then
        tflag=(--transition-type none --transition-step 255)
    else
        tflag=(--transition-type "$TRANS" --transition-angle 30 \
               --transition-wave "60,30" --transition-fps 60 --transition-step 90)
    fi
    awww img ${oflag[@]+"${oflag[@]}"} "$show" \
        --resize "$FIT" ${tflag[@]+"${tflag[@]}"}
    if [ "$show" != "$pic" ] && ! is_video "$pic"; then
        sleep 0.9
        awww img ${oflag[@]+"${oflag[@]}"} "$pic" --resize "$FIT" --transition-type none
    fi
}

sync_videos() {
    local desired="" actual="" o pic outs n_out n_vid VOPTS
    outs=$(outputs)
    for o in $outs; do
        pic=$(map_get "$o")
        [ -n "$pic" ] && [ -f "$pic" ] && is_video "$pic" || continue
        desired+="$o"$'\t'"$pic"$'\n'
    done
    n_out=$(printf '%s\n' "$outs" | sed '/^$/d' | wc -l)
    n_vid=$(printf '%s' "$desired" | sed '/^$/d' | wc -l)
    if [ "$n_vid" -gt 0 ] && [ "$n_vid" = "$n_out" ] && [ "$(printf '%s' "$desired" | cut -f2 | sort -u | wc -l)" = 1 ]; then
        desired="*"$'\t'"$(printf '%s' "$desired" | head -n1 | cut -f2)"$'\n'
    fi
    desired=$(printf '%s' "$desired" | sort)
    actual=$(for o in $outs; do
        mpv_list | awk -v o="$o" '
            { n = 0; for (i = 1; i <= NF; i++) if ($i == o || $i == "*") n = i }
            n { for (j = 1; j <= n; j++) $j = ""; sub(/^ +/, ""); print o "\t" $0 }'
    done | sort -u)
    if [ "$(printf '%s' "$desired" | head -n1 | cut -f1)" = "*" ] \
        && [ "$(printf '%s' "$actual" | cut -f2 | sort -u | wc -l)" = 1 ] \
        && [ -n "$(printf '%s' "$actual" | cut -f2 | head -n1)" ]; then
        actual="*"$'\t'"$(printf '%s' "$actual" | cut -f2 | sort -u)"
    fi
    VOPTS=$(opts_for_fit)
    if [ "$(cat "$FIT_STATE" 2>/dev/null || true)" != "$VOPTS" ]; then
        if mpv_running; then
            stop_mpv
            actual=""
        fi
    fi
    mkdir -p "$(dirname "$FIT_STATE")"
    printf '%s\n' "$VOPTS" > "$FIT_STATE.tmp" && mv "$FIT_STATE.tmp" "$FIT_STATE"
    [ "$desired" = "$actual" ] && return 0
    if mpv_running; then
        stop_mpv
    fi
    [ -n "$desired" ] || return 0
    sleep 0.8
    while IFS=$'\t' read -r o pic; do
        [ -n "$o" ] || continue
        setsid -f mpvpaper -p -o "$VOPTS" "$o" "$pic" >/dev/null 2>&1
    done <<< "$desired"
}

palette_update() {
    local pmode focused pic show mh md
    focused=$(focused_output)
    pic=""
    [ -n "$focused" ] && pic=$(map_get "$focused")
    [ -n "$pic" ] || pic=$(cat "$STATE" 2>/dev/null || true)
    [ -n "$pic" ] && [ -f "$pic" ] || return 0
    show="$pic"
    if is_video "$pic"; then
        make_still "$pic" "$STILL" && show="$STILL" || return 0
    fi
    mkdir -p "$(dirname "$STATE")"
    printf '%s\n' "$pic" > "$STATE"
    pmode=$(jq -r '.paletteMode // "static"' "$flags_file" 2>/dev/null || echo static)
    mkdir -p "$(dirname "$WLOG")"
    mh=$(jq -r '.manualHue // 30' "$flags_file" 2>/dev/null || echo 30)
    md=$(jq -r 'if .manualDark == false then "light" else "dark" end' "$flags_file" 2>/dev/null || echo dark)
    ms=$(jq -r '.manualSat // 0.5' "$flags_file" 2>/dev/null || echo 0.5)
    setsid sh -c '
        python3 "$1" "$2" >>"$3" 2>&1 || true
        if [ "$4" = manual ]; then
            python3 "$1" --hue "$5" "$6" "$7" >>"$3" 2>&1 || true
        fi
    ' sh "$SCRIPT_DIR/wallcolors.py" "$show" "$WLOG" "$pmode" "$mh" "$md" "$ms" \
        >/dev/null 2>&1 &
    if [ "$UKISHIMA_WM" = hyprland ]; then
        hyprctl reload >/dev/null 2>&1 || true
    fi
    busctl --user call com.mitchellh.ghostty /com/mitchellh/ghostty org.gtk.Actions \
        Activate "sava{sv}" reload-config 0 0 >/dev/null 2>&1 || true
    command -v kitty >/dev/null 2>&1 \
        && timeout -k 1 5 kitty @ set-colors "${XDG_CACHE_HOME:-$HOME/.cache}/ukishima/kitty-colors" >/dev/null 2>&1 || true
}

map_has_video() {
    local o pic
    for o in $(outputs); do
        pic=$(map_get "$o")
        if [ -n "$pic" ] && [ -f "$pic" ] && is_video "$pic"; then
            return 0
        fi
    done
    return 1
}

silent_reapply() {
    local o pic st
    for o in $(outputs); do
        pic=$(map_get "$o")
        [ -n "$pic" ] && [ -f "$pic" ] || pic=$(cat "$STATE" 2>/dev/null || true)
        [ -n "$pic" ] && [ -f "$pic" ] || continue
        if is_video "$pic"; then
            st="$STILL"
            [ -n "$o" ] && st="${STILL%.png}-$o.png"
            make_still "$pic" "$st" && pic="$st"
        fi
        awww img --outputs "$o" --resize "$FIT" --transition-type none "$pic" >/dev/null 2>&1 || true
    done
}

restore_all() {
    local o pic any=false
    for o in $(outputs); do
        pic=$(map_get "$o")
        [ -n "$pic" ] && [ -f "$pic" ] || pic=$(cat "$STATE" 2>/dev/null || true)
        [ -n "$pic" ] && [ -f "$pic" ] || pic=$(pop_bag) || continue
        map_put "$o" "$pic"
        apply_visual "$pic" "$o"
        any=true
    done
    [ "$any" = true ] || exit 0
    sync_videos
    palette_update
    exit 0
}

cmd="${1:-}"
target=""

if [ "$cmd" = "regen" ]; then
    palette_update
    exit 0
fi

daemon_was_running=true
awww query >/dev/null 2>&1 || daemon_was_running=false
ensure_daemon || exit 0

if [ "$cmd" = "init" ]; then
    if [ ! -s "$MAP" ] && [ -s "$STATE" ]; then
        pic=$(cat "$STATE")
        [ -f "$pic" ] && map_put_all "$pic"
    fi
    if [ "$daemon_was_running" = true ]; then
        if map_has_video && ! mpv_running; then
            sync_videos
        fi
        if { [ -s "$STATE" ] || [ -s "$MAP" ]; } && ! daemon_painted; then
            restore_all
        fi
        exit 0
    fi
    restore_all
elif [ "$cmd" = "set" ]; then
    pic="${2:-}"
    [ -f "$pic" ] || exit 1
    target="${3:-}"
    [ "$target" = "all" ] && target=""
elif [ "$cmd" = "fit" ]; then
    mode="${2:-crop}"
    case "$mode" in no|crop|fit|stretch) ;; *) mode=crop ;; esac
    if command -v jq >/dev/null 2>&1; then
        jq --arg v "$mode" '.wallpaperFit = $v' "$flags_file" > "$flags_file.tmp" 2>/dev/null \
            && mv "$flags_file.tmp" "$flags_file" || true
    fi
    FIT="$mode"
    silent_reapply
    sync_videos
    exit 0
elif [ "$cmd" = "fps" ]; then
    fps="${2:-60}"
    FPS="$fps"
    silent_reapply
    sync_videos
    exit 0
elif [ "$cmd" = "transition" ]; then
    mode="${2:-wave}"
    case "$mode" in
        none|simple|fade|left|right|top|bottom|wipe|wave|grow|center|outer|random) ;;
        *) mode=wave ;;
    esac
    if command -v jq >/dev/null 2>&1; then
        jq --arg v "$mode" '.wallpaperTransition = $v' "$flags_file" > "$flags_file.tmp" 2>/dev/null \
            && mv "$flags_file.tmp" "$flags_file" || true
    fi
    exit 0
else
    scope=$(jq -r '.randomScope // "all"' "$flags_file" 2>/dev/null || echo all)
    if [ "$scope" = "cursor" ]; then
        target=$(cursor_output)
    fi
    pic=$(pop_bag) || exit 0
fi

[ -n "$pic" ] || exit 0

if [ -n "$target" ]; then
    map_put "$target" "$pic"
else
    map_put_all "$pic"
fi

apply_visual "$pic" "$target"
sync_videos
palette_update
