#!/bin/sh
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/ukishima"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/ukishima"
LOG="$STATE_DIR/lock.log"
SHOT="$CACHE_DIR/lock-shot.jpg"
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
. "$SCRIPT_DIR/wm.sh"
LOCK_DIR="$SCRIPT_DIR/../lockscreen"
LOCK_QML="$LOCK_DIR/shell.qml"
mkdir -p "$CACHE_DIR" "$STATE_DIR" 2>/dev/null
if [ -f "$CACHE_DIR/lock.log" ] && [ ! -e "$LOG" ]; then
    cp -n -- "$CACHE_DIR/lock.log" "$LOG" 2>/dev/null || true
fi

note() {
    mkdir -p "$STATE_DIR" 2>/dev/null
    echo "$(date '+%F %T'): $*" >>"$LOG"
}

METHOD="hyprlock"
FLAGS_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/ukishima/flags.json"
if [ -f "$FLAGS_FILE" ]; then
    val=$(sed -n 's/.*"lockMethod"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$FLAGS_FILE" | head -1)
    [ -n "$val" ] && METHOD="$val"
fi

QS_BIN="$(command -v quickshell 2>/dev/null || command -v qs 2>/dev/null)"
have_hyprlock=0
have_swaylock=0
if [ "$UKISHIMA_WM" = hyprland ] && command -v hyprlock >/dev/null 2>&1; then
    have_hyprlock=1
elif [ "$UKISHIMA_WM" = niri ] && command -v swaylock >/dev/null 2>&1; then
    have_swaylock=1
fi

case "$UKISHIMA_WM:$METHOD" in
    niri:hyprlock)
        note "saved hyprlock choice is unsupported on niri; using the Quickshell lock"
        METHOD=quickshell
        ;;
    niri:swaylock)
        if [ "$have_swaylock" -ne 1 ]; then
            note "swaylock was selected but is not installed; using the Quickshell lock"
            echo "lock.sh: swaylock is selected but not installed; using the Quickshell lock" >&2
            METHOD=quickshell
        fi
        ;;
    hyprland:swaylock)
        note "saved swaylock choice is unsupported on Hyprland; using the Quickshell lock"
        METHOD=quickshell
        ;;
    generic:hyprlock | generic:swaylock)
        note "saved $METHOD choice is unsupported on this compositor; using the Quickshell lock"
        METHOD=quickshell
        ;;
esac
compositor_gone() {
    if [ "$UKISHIMA_WM" = hyprland ] && command -v hyprctl >/dev/null 2>&1; then
        ! hyprctl version >/dev/null 2>&1
    elif [ "$UKISHIMA_WM" = niri ] && command -v niri >/dev/null 2>&1; then
        ! niri msg version >/dev/null 2>&1
    else
        return 1
    fi
}
have_qs=0
[ -n "$QS_BIN" ] && [ -f "$LOCK_QML" ] && have_qs=1

PIDFILE="$CACHE_DIR/hyprlock.pid"

hyprlock_is_live() {
    [ -f "$PIDFILE" ] || return 1
    pid=$(cat "$PIDFILE" 2>/dev/null)
    case "$pid" in '' | *[!0-9]*) return 1 ;; esac
    kill -0 "$pid" 2>/dev/null || return 1
    [ "$(cat "/proc/$pid/comm" 2>/dev/null)" = "hyprlock" ] || return 1
    return 0
}

reap_stray_hyprlocks() {
    command -v pkill >/dev/null 2>&1 || return 0
    strays=$(pgrep -x hyprlock 2>/dev/null | wc -l)
    if [ "$strays" -gt 0 ]; then
        pkill -x hyprlock 2>/dev/null
        sleep 0.3
        note "reaped $strays stray hyprlock instance(s) from an earlier lock request"
    fi
    return 0
}

run_hyprlock() {
    if hyprlock_is_live; then
        note "hyprlock already running (pid $(cat "$PIDFILE" 2>/dev/null)) -> session is already locked, not spawning another"
        exit 0
    fi
    rm -f "$PIDFILE"
    reap_stray_hyprlocks
    mkdir -p "$CACHE_DIR" 2>/dev/null
    echo $$ >"$PIDFILE"
    exec hyprlock
}

run_swaylock() {
    note "method=swaylock -> swaylock"
    exec swaylock
}

run_external_fallback() {
    if [ "$UKISHIMA_WM" = hyprland ] && [ "$have_hyprlock" -eq 1 ]; then
        note "Quickshell lock unavailable or failed -> hyprlock"
        run_hyprlock
    elif [ "$UKISHIMA_WM" = niri ] && [ "$have_swaylock" -eq 1 ]; then
        note "Quickshell lock unavailable or failed -> swaylock"
        run_swaylock
    fi
    return 1
}

run_quickshell_lock() {
    note "starting $QS_BIN -p $LOCK_QML"

    rm -f "$SHOT"
    if command -v grim >/dev/null 2>&1; then
        if ! timeout 3 grim -t jpeg -q 90 "$SHOT" >>"$LOG" 2>&1; then
            note "grim failed or timed out (rc=$?), continuing without pre-capture"
            rm -f "$SHOT"
        fi
    else
        note "grim not found, continuing without pre-capture"
    fi

    "$QS_BIN" -p "$LOCK_QML" >>"$LOG" 2>&1
    rc=$?
    if [ $rc -eq 0 ]; then
        note "quickshell exited 0 — lock released cleanly"
        exit 0
    fi
    if [ $rc -gt 128 ] && [ $rc -ne 255 ]; then
        note "quickshell killed by signal $((rc - 128)) -- lock was granted, waiting for teardown"
        sleep 1
        if compositor_gone; then
            note "compositor is gone -- not re-locking"
            exit $rc
        fi
        run_external_fallback || true
        exit $rc
    fi
    note "quickshell exited $rc -- config never loaded"
}

if [ "$METHOD" = "hyprlock" ] && [ "$UKISHIMA_WM" = hyprland ] && [ "$have_hyprlock" = 1 ]; then
    note "method=hyprlock -> hyprlock"
    run_hyprlock
fi

if [ "$METHOD" = "swaylock" ] && [ "$UKISHIMA_WM" = niri ] && [ "$have_swaylock" = 1 ]; then
    run_swaylock
fi

if [ "$have_qs" = 1 ]; then
    if [ "$METHOD" = "hyprlock" ] && [ "$UKISHIMA_WM" = hyprland ]; then
        note "method=hyprlock but hyprlock is not installed -> downgrading to the Quickshell lock"
    elif [ "$METHOD" = "swaylock" ]; then
        note "method=swaylock but swaylock is not installed -> using the Quickshell lock"
    else
        note "method=$METHOD -> the Quickshell lock"
    fi
    run_quickshell_lock
fi

run_external_fallback || true

note "ERROR no compositor-supported locker installed and no Quickshell lockscreen at $LOCK_QML"
echo "lock.sh: no supported locker installed and no Quickshell lockscreen at $LOCK_QML — cannot lock" >&2
exit 1
