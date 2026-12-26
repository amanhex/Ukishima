pragma ComponentBehavior: Bound

import QtQuick
import "../Singletons"
import "../components"

SettingsSurface {
    id: root

    backSurface: "appearance"

    rows: [
        { item: themeTile, kind: "nav", surface: "theme" },
        { item: accentTile, kind: "nav", surface: "accent" },
        { item: glassTile, kind: "nav", surface: "glass" },
        { item: fontColorTile, kind: "nav", surface: "fontcolor" },
        { item: stylesTile, kind: "nav", surface: "surfacestyles" },
        { item: widgetsTile, kind: "nav", surface: "widgets" }
    ]

    glyph: "相"
    title: "APPEARANCE"
    showBack: true

    SettingsRow {
        id: themeTile
        surface: root
        glyph: "色"
        name: "Theme"
        sub: "Light, dark, dynamic or manual"

        chevron: true
    }

    SettingsRow {
        id: accentTile
        surface: root
        glyph: "彩"
        name: "Accent"
        sub: "Override the warm accent colour"

        chevron: true
    }

    SettingsRow {
        id: glassTile
        surface: root
        glyph: "玻"
        name: "Glass"
        sub: "Pill material and copy contrast"

        chevron: true
    }

    SettingsRow {
        id: fontColorTile
        surface: root
        glyph: "字"
        name: "Font colour"
        sub: "Recolour the text family"

        chevron: true
    }

    SettingsRow {
        id: stylesTile
        surface: root
        glyph: "枠"
        name: "Surface Styles"
        sub: "Pill face, players, lock layout"

        chevron: true
    }

    SettingsRow {
        id: widgetsTile
        surface: root
        glyph: "飾"
        name: "Widgets"
        sub: "Home-screen clocks, media and stats"
        last: true

        chevron: true
    }

}
