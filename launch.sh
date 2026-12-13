#!/usr/bin/env bash
export MALLOC_CONF="background_thread:true,retain:false,dirty_decay_ms:100,muzzy_decay_ms:100,narenas:2"
export QT_LOGGING_RULES="${QT_LOGGING_RULES:+$QT_LOGGING_RULES;}qt.qpa.wayland.textinput=false"
export QT_LOGGING_RULES="${QT_LOGGING_RULES:+$QT_LOGGING_RULES;}qt.qpa.wayland.input=false"
export QT_LOGGING_RULES="${QT_LOGGING_RULES:+$QT_LOGGING_RULES;}qt.text.font.db.info=false"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$DIR/scripts/wm.sh"

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/ukishima"
LOG_FILE="$STATE_DIR/ukishima.log"
if mkdir -p "$STATE_DIR" 2>/dev/null; then
  if [ -f "$LOG_FILE" ] && [ "$(wc -c < "$LOG_FILE" 2>/dev/null)" -ge 5242880 ] 2>/dev/null; then
    mv -f -- "$LOG_FILE" "$LOG_FILE.1" 2>/dev/null || true
  fi
  if { : >> "$LOG_FILE"; } 2>/dev/null; then
    if command -v tee >/dev/null 2>&1; then
      exec > >(tee -a -- "$LOG_FILE") 2>&1
    else
      exec >> "$LOG_FILE" 2>&1
    fi
    printf '\n--- Ukishima launch %s (%s) ---\n' "$(date '+%Y-%m-%d %H:%M:%S %z')" "$UKISHIMA_WM"
  fi
fi

if command -v quickshell >/dev/null 2>&1; then
  exec quickshell --path "$DIR" "$@"
elif command -v qs >/dev/null 2>&1; then
  exec qs --path "$DIR" "$@"
fi

echo "launch.sh: quickshell not found in PATH" >&2
exit 127
