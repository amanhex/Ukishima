pragma ComponentBehavior: Bound

import QtQuick
import "../Singletons"
import "../components"

SettingsSurface {
    id: root

    backSurface: "appearance"

    rows: [
        { item: expandRow, kind: "seg", vals: ["media", "pill"], get: function () { return Flags.expandTo; }, set: function (v) { Flags.expandTo = v; } },
        { item: timeRow, kind: "seg", vals: [false, true], get: function () { return Flags.time12h; }, set: function (v) { Flags.time12h = v; } },
        { item: secRow, kind: "toggle", get: function () { return Flags.clockSeconds; }, set: function (v) { Flags.clockSeconds = v; } },
        { item: glyphRow, kind: "toggle", get: function () { return Flags.showGlyphs; }, set: function (v) { Flags.showGlyphs = v; } },
        { item: vizRow, kind: "toggle", get: function () { return Flags.musicViz; }, set: function (v) { Flags.musicViz = v; } },
        { item: modulesTile, kind: "nav", surface: "modules" },
        { item: dockRow, kind: "toggle", get: function () { return Flags.dockEnabled; }, set: function (v) { Flags.dockEnabled = v; } }
    ]

    glyph: "時"
    title: "DISPLAY"
    showBack: true

    SettingsRow {
        id: expandRow
        surface: root
        name: "Expand"
        icon: "layers"
        sub: "What the media card opens into"

        Dropdown {
            id: expandDrop
            s: root.s
            options: [{ label: "Media", value: "media" }, { label: "Full pill", value: "pill" }]
            value: Flags.expandTo
            onChipClicked: expandDrop.open = !expandDrop.open
            onPicked: (v) => Flags.expandTo = v
        }
    }

    SettingsRow {
        id: timeRow
        surface: root
        name: "Time format"
        icon: "clock"

        Dropdown {
            id: timeDrop
            s: root.s
            options: [{ label: "24H", value: false }, { label: "12H", value: true }]
            value: Flags.time12h
            onChipClicked: timeDrop.open = !timeDrop.open
            onPicked: (v) => Flags.time12h = v
        }
    }

    SettingsRow {
        id: secRow
        surface: root
        name: "Clock seconds"
        icon: "stopwatch"

        LinkToggle {
            s: root.s
            on: Flags.clockSeconds
            onToggled: Flags.clockSeconds = !Flags.clockSeconds
        }
    }

    SettingsRow {
        id: glyphRow
        surface: root
        name: "Japanese glyphs"
        icon: "language"

        LinkToggle {
            s: root.s
            on: Flags.showGlyphs
            onToggled: Flags.showGlyphs = !Flags.showGlyphs
        }
    }

    SettingsRow {
        id: clockIconRow
        surface: root
        name: "Clock icon"
        icon: "clock"
        sub: "Icon left of the time"
        visible: !Flags.showGlyphs

        LinkToggle {
            s: root.s
            on: Flags.clockIcon
            onToggled: Flags.clockIcon = !Flags.clockIcon
        }
    }

    SettingsRow {
        id: vizRow
        surface: root
        name: "Music visualizer"
        icon: "music"

        LinkToggle {
            s: root.s
            on: Flags.musicViz
            onToggled: Flags.musicViz = !Flags.musicViz
        }
    }

    SettingsRow {
        id: modulesTile
        surface: root
        glyph: "器"
        name: "Toggle modules"

        chevron: true
    }

    SettingsRow {
        id: pillGapRow
        surface: root
        name: "Window gap"
        icon: "monitor"
        visible: !Flags.autoHide

        Dropdown {
            id: pillGapDrop
            s: root.s
            options: [{ label: "25%", value: 0.25 }, { label: "50%", value: 0.5 }, { label: "100%", value: 1 }, { label: "150%", value: 1.5 }]
            value: Flags.appGap
            onChipClicked: pillGapDrop.open = !pillGapDrop.open
            onPicked: (v) => Flags.appGap = v
        }
    }

    SettingsRow {
        id: dockRow
        surface: root
        name: "Dock"
        icon: "dock"
        last: true

        LinkToggle {
            s: root.s
            on: Flags.dockEnabled
            onToggled: Flags.dockEnabled = !Flags.dockEnabled
        }
    }

}
