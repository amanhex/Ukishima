pragma ComponentBehavior: Bound

import QtQuick
import "../Singletons"
import "../components"

SettingsSurface {
    id: root

    backSurface: ""

    rows: [
        { item: dispTile, kind: "nav", surface: "display" },
        { item: appearTile, kind: "nav", surface: "appcat" },
        { item: fontTile, kind: "nav", surface: "fontpicker" },
        { item: ifaceTile, kind: "nav", surface: "interface" },
        { item: lockTile, kind: "nav", surface: "locksettings" },
        { item: updateTile, kind: "nav", surface: "update" }
    ]

    glyph: "相"
    title: "SETTINGS"
    showBack: false

    SettingsRow {
        id: dispTile
        surface: root
        glyph: "時"
        name: "Display"
        sub: "Time · glyphs · modules"

        chevron: true
    }

    SettingsRow {
        id: appearTile
        surface: root
        glyph: "相"
        name: "Appearance"
        sub: "Theme, accent, glass, font"

        chevron: true
    }

    SettingsRow {
        id: fontTile
        surface: root
        glyph: "字"
        name: "Font"
        sub: "UI family and fallback"

        chevron: true
    }

    SettingsRow {
        id: ifaceTile
        surface: root
        glyph: "面"
        name: "Interface"
        sub: "Scale, motion, auto-hide"

        chevron: true
    }

    SettingsRow {
        id: lockTile
        surface: root
        glyph: "錠"
        name: "Lock screen"
        sub: "Method, backdrop, indicators"

        chevron: true
    }

    SettingsRow {
        id: updateTile
        surface: root
        glyph: "更"
        name: "Update"
        sub: "Pull latest from GitHub"
        last: true

        chevron: true
    }

}
