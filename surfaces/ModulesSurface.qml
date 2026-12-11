pragma ComponentBehavior: Bound

import QtQuick
import "../Singletons"
import "../components"

/**
 * 器 TOGGLE MODULES sub-surface: which optional items the expanded pill's hover
 * row draws. Everything core always draws — the workspaces, the
 * wifi/bluetooth/battery cluster, the clock, weather, notifications, mixer and
 * clipboard — so these switches hide the rest.
 *
 * The Appearance cog is deliberately absent: it is the only way into settings,
 * and a switch that hides the only door back to itself is the one-way door the
 * dock row on the DISPLAY surface warns about. Reached from DISPLAY and folds
 * back to it on the back chevron or an empty click.
 */
SettingsSurface {
    id: root

    backSurface: "display"

    rows: [
        { item: sysmonRow, kind: "toggle", get: function () { return Flags.pillShowSysmon; }, set: function (v) { Flags.pillShowSysmon = v; } },
        { item: recRow, kind: "toggle", get: function () { return Flags.pillShowRecorder; }, set: function (v) { Flags.pillShowRecorder = v; } },
        { item: timerRow, kind: "toggle", get: function () { return Flags.pillShowTimer; }, set: function (v) { Flags.pillShowTimer = v; } },
        { item: utilitiesRow, kind: "toggle", get: function () { return Flags.pillShowUtilities; }, set: function (v) { Flags.pillShowUtilities = v; } },
        { item: wallRow, kind: "toggle", get: function () { return Flags.pillShowWallpaper; }, set: function (v) { Flags.pillShowWallpaper = v; } },
        { item: scratchRow, kind: "toggle", get: function () { return Flags.pillShowScratch; }, set: function (v) { Flags.pillShowScratch = v; } },
        { item: launchRow, kind: "toggle", get: function () { return Flags.pillShowLauncher; }, set: function (v) { Flags.pillShowLauncher = v; } },
        { item: emojiRow, kind: "toggle", get: function () { return Flags.pillShowEmoji; }, set: function (v) { Flags.pillShowEmoji = v; } },
        { item: fileTrayRow, kind: "toggle", get: function () { return Flags.pillShowFileTray; }, set: function (v) { Flags.pillShowFileTray = v; } },
        { item: powerRow, kind: "toggle", get: function () { return Flags.pillShowPower; }, set: function (v) { Flags.pillShowPower = v; } }
    ]

    glyph: "器"
    title: "TOGGLE MODULES"
    showBack: true

    SettingsRow {
        id: sysmonRow
        surface: root
        name: "System monitor"
        icon: "monitor"

        LinkToggle {
            s: root.s
            on: Flags.pillShowSysmon
            onToggled: Flags.pillShowSysmon = !Flags.pillShowSysmon
        }
    }

    SettingsRow {
        id: recRow
        surface: root
        name: "Recorder"
        icon: "video"

        LinkToggle {
            s: root.s
            on: Flags.pillShowRecorder
            onToggled: Flags.pillShowRecorder = !Flags.pillShowRecorder
        }
    }

    SettingsRow {
        id: timerRow
        surface: root
        name: "Timer"
        icon: "stopwatch"

        LinkToggle {
            s: root.s
            on: Flags.pillShowTimer
            onToggled: Flags.pillShowTimer = !Flags.pillShowTimer
        }
    }

    SettingsRow {
        id: utilitiesRow
        surface: root
        name: "Utilities"
        icon: "grid"

        LinkToggle {
            s: root.s
            on: Flags.pillShowUtilities
            onToggled: Flags.pillShowUtilities = !Flags.pillShowUtilities
        }
    }

    SettingsRow {
        id: wallRow
        surface: root
        name: "Wallpaper"
        icon: "wallpaper"

        LinkToggle {
            s: root.s
            on: Flags.pillShowWallpaper
            onToggled: Flags.pillShowWallpaper = !Flags.pillShowWallpaper
        }
    }

    SettingsRow {
        id: scratchRow
        surface: root
        name: "Scratchpad"
        icon: "type"

        LinkToggle {
            s: root.s
            on: Flags.pillShowScratch
            onToggled: Flags.pillShowScratch = !Flags.pillShowScratch
        }
    }

    SettingsRow {
        id: launchRow
        surface: root
        name: "Launcher"
        icon: "app-window"

        LinkToggle {
            s: root.s
            on: Flags.pillShowLauncher
            onToggled: Flags.pillShowLauncher = !Flags.pillShowLauncher
        }
    }

    SettingsRow {
        id: emojiRow
        surface: root
        name: "Emoji"
        icon: "emoji"

        LinkToggle {
            s: root.s
            on: Flags.pillShowEmoji
            onToggled: Flags.pillShowEmoji = !Flags.pillShowEmoji
        }
    }

    SettingsRow {
        id: fileTrayRow
        surface: root
        name: "File tray"
        icon: "folder"

        LinkToggle {
            s: root.s
            on: Flags.pillShowFileTray
            onToggled: Flags.pillShowFileTray = !Flags.pillShowFileTray
        }
    }

    SettingsRow {
        id: powerRow
        surface: root
        name: "Power"
        icon: "shutdown"
        last: true

        LinkToggle {
            s: root.s
            on: Flags.pillShowPower
            onToggled: Flags.pillShowPower = !Flags.pillShowPower
        }
    }

}