#!/bin/sh
if [ -n "${NIRI_SOCKET:-}" ]; then
    UKISHIMA_WM=niri
else
    case "${UKISHIMA_WM:-}" in
        hypr | hyprland) UKISHIMA_WM=hyprland ;;
        niri) UKISHIMA_WM=niri ;;
        generic) UKISHIMA_WM=generic ;;
        *)
            if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
                UKISHIMA_WM=hyprland
            else
                case "${XDG_CURRENT_DESKTOP:-}" in
                    *Hyprland* | *hyprland*) UKISHIMA_WM=hyprland ;;
                    *niri* | *Niri*) UKISHIMA_WM=niri ;;
                    *) UKISHIMA_WM=generic ;;
                esac
            fi
            ;;
    esac
fi
export UKISHIMA_WM
