#!/usr/bin/env bash
[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || exit 0


cmd_hyprctl="$(command -v hyprctl 2>/dev/null || true)"
[ -n "$cmd_hyprctl" ] || exit 0

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/ukishima"
state="$state_dir/gamemode.state"

strips="
animations:enabled=false
decoration:blur:enabled=false
decoration:active_opacity=1.0
decoration:inactive_opacity=1.0
decoration:dim_inactive=false
decoration:rounding=0
misc:disable_hyprland_logo=true
"
if [ -n "${UKISHIMA_GAMEMODE_EXTRA:-}" ]; then
    strips="$strips"$'\n'"$UKISHIMA_GAMEMODE_EXTRA"
fi

run_hyprctl() {
    if command -v timeout >/dev/null 2>&1; then
        timeout -k 1 3 "$cmd_hyprctl" "$@"
    else
        "$cmd_hyprctl" "$@"
    fi
}

lua=0
if [ "$(run_hyprctl repl 'return type(hl.config)' 2>&1)" = function ]; then
    lua=1
fi

get_value() {
    local out
    out="$(run_hyprctl getoption "$1" 2>/dev/null)" || return 1
    out="$(printf '%s\n' "$out" | sed -n '1{/^[A-Za-z][A-Za-z]*: /s/^[A-Za-z][A-Za-z]*: //p}')"
    if [ -z "$out" ]; then
        out="$(run_hyprctl getoption "$1" -j 2>/dev/null)" || return 1
        case "$out" in
            \{*)
                command -v jq >/dev/null 2>&1 || return 1
                out="$(printf '%s' "$out" | jq -r 'if has("bool") then .bool elif has("float") then .float elif has("int") then .int elif has("str") then .str else empty end' 2>/dev/null)" || return 1
                ;;
            *) out="" ;;
        esac
    fi
    [ -n "$out" ] || return 1
    printf '%s' "$out"
}

lua_val() {
    case "$1" in
        true|false|''|*[!0-9.eE+-]*)
            if [ "$1" = true ] || [ "$1" = false ]; then
                printf '%s' "$1"
            else
                printf '"%s"' "$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g')"
            fi
            ;;
        *)
            printf '%s' "$1" ;;
    esac
}

apply_one() {
    [ -n "$1" ] || return 0
    if [ "$lua" = 1 ]; then
        local lk="${1//:/\.}"
        if run_hyprctl eval "hl.config({[\"$lk\"]=$(lua_val "$2")})" >/dev/null 2>&1; then
            return 0
        fi
    fi
    run_hyprctl keyword "$1" "$2" >/dev/null 2>&1 || true
}

case "${1:-}" in
    on)
        mkdir -p "$state_dir" 2>/dev/null || true
        keep=""
        keep_keys=""
        if [ -f "$state" ] && [ "$(head -n 1 "$state" 2>/dev/null)" = active ]; then
            keep="$(tail -n +2 "$state" 2>/dev/null)"
            keep_keys="$(printf '%s\n' "$keep" | cut -f 1)"
        fi
        new="$state_dir/.gamemode.$$"
        printf 'active\n' > "$new"
        [ -n "$keep" ] && printf '%s\n' "$keep" >> "$new"

        count=0
        while IFS='=' read -r key want; do
            [ -n "$key" ] || continue
            if [ -n "$keep_keys" ] && printf '%s\n' "$keep_keys" | grep -Fqx "$key"; then
                apply_one "$key" "$want"
                continue
            fi
            val="$(get_value "$key")" || continue
            printf '%s\t%s\n' "$key" "$val" >> "$new"
            count=$((count + 1))
            apply_one "$key" "$want"
        done <<< "$strips"

        if [ -z "$keep" ] && [ "$count" -eq 0 ]; then
            rm -f "$new"
        else
            mv -f "$new" "$state" 2>/dev/null || rm -f "$new"
        fi
        ;;
    off)
        if [ ! -f "$state" ]; then
            run_hyprctl reload >/dev/null 2>&1 || true
            exit 0
        fi
        tail -n +2 "$state" | while IFS="$(printf '\t')" read -r key val; do
            [ -n "$key" ] || continue
            apply_one "$key" "$val"
        done
        rm -f "$state"
        ;;
esac
exit 0