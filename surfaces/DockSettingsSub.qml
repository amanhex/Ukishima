pragma ComponentBehavior: Bound

import QtQuick
import "../Singletons"
import "../components"

DockPanel {
    id: root

    backSurface: ""
    implicitHeight: col.implicitHeight + (root.padTop + root.padBottom) * root.s

    readonly property string pinSummary: DockPins.pins.length === 0
        ? "Choose which apps to pin"
        : DockPins.pins.length + (DockPins.pins.length === 1 ? " app pinned" : " apps pinned") + " · drag to reorder"

    rows: [
        { item: behaviorTile, kind: "nav", surface: "dockBehavior" },
        { item: appearanceTile, kind: "nav", surface: "dockAppearance" },
        { item: appsTile, kind: "nav", surface: "dockApps" },
        { item: motionTile, kind: "nav", surface: "dockMotion" }
    ]

    Column {
        id: col
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 0

        SettingsHeader {
            s: root.s
            pal: root.pal
            glyph: "泊"
            title: "DOCK SETTINGS"
            showBack: false
        }

        Item { width: 1; height: 10 * root.s }

        SettingsRow {
            id: behaviorTile
            surface: root
            glyph: "制"
            name: "Behavior"
            sub: "Auto-hide, UI scale, window gap, minimal"

            chevron: true
            chevronIdle: root.dim
        }

        SettingsRow {
            id: appearanceTile
            surface: root
            glyph: "相"
            name: "Appearance"
            sub: "Theme, OLED, glass, manual hue"

            chevron: true
            chevronIdle: root.dim
        }

        SettingsRow {
            id: appsTile
            surface: root
            glyph: "品"
            name: "Apps"
            sub: root.pinSummary

            chevron: true
            chevronIdle: root.dim
        }

        SettingsRow {
            id: motionTile
            surface: root
            glyph: "動"
            name: "Motion"
            sub: "Standard, snap, float, bounce"
            last: true

            chevron: true
            chevronIdle: root.dim
        }
    }
}