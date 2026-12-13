pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import "../Singletons"
import "../components"

SettingsSurface {
    id: root

    backSurface: "appcat"

    property string hueArg: String(Math.round(Flags.manualHue))
    property string modeArg: Flags.manualDark ? "dark" : "light"
    property string satArg: String(Flags.manualSat)

    readonly property string themeMode: Flags.paletteMode === "static" ? "dark" : Flags.paletteMode

    readonly property color accentColor: Qt.hsla(Flags.manualHue / 360, Flags.manualSat, Flags.manualDark ? 0.5 : 0.62, 1)
    readonly property string currentHex: Theme.hexUpper(accentColor)

    function applyManual() {
        hueArg = String(Math.round(Flags.manualHue));
        modeArg = Flags.manualDark ? "dark" : "light";
        satArg = String(Flags.manualSat);
        applyTimer.restart();
    }

    function applyMode(v) {
        Flags.paletteMode = v;
        if (v !== "dark")
            Flags.oled = false;
        if (v === "manual")
            applyManual();
        else if (v === "dynamic")
            paletteRegen.running = true;
    }

    Timer {
        id: applyTimer
        interval: 260
        repeat: false
        onTriggered: paletteProc.running = true
    }

    Process {
        id: paletteProc
        command: ["sh", "-c",
            "wallscript=\"" + Config.hyprPath("scripts", "wallcolors.py") + "\"; python3 \"$wallscript\" --hue \"$1\" \"$2\" \"$3\" && { [ -z \"${HYPRLAND_INSTANCE_SIGNATURE:-}\" ] || hyprctl reload >/dev/null 2>&1; }; busctl --user call com.mitchellh.ghostty /com/mitchellh/ghostty org.gtk.Actions Activate \"sava{sv}\" reload-config 0 0 >/dev/null 2>&1; command -v kitty >/dev/null 2>&1 && timeout -k 1 5 kitty @ set-colors \"${XDG_CACHE_HOME:-$HOME/.cache}/ukishima/kitty-colors\" >/dev/null 2>&1 || true",
            "sh", root.hueArg, root.modeArg, root.satArg]
    }

    Process {
        id: paletteRegen
        command: ["bash", Config.hyprPath("scripts", "wallpaper.sh"), "regen"]
    }

    Connections {
        target: Flags
        function onManualHueChanged() {
            if (Flags.paletteMode === "manual")
                root.applyManual();
        }
        function onManualSatChanged() {
            if (Flags.paletteMode === "manual")
                root.applyManual();
        }
    }

    rows: {
        var base = [
            { item: paletteRow, kind: "seg", vals: ["light", "dark", "dynamic", "manual"], get: function () { return root.themeMode; }, set: function (v) { root.applyMode(v); } }
        ];
        if (root.themeMode === "dark")
            base.push({ item: oledRow, kind: "toggle", get: function () { return Flags.oled; }, set: function (v) { Flags.oled = v; } });
        base.push(
            { item: wpDirRow, kind: "text", activate: function () {
                wpDirRow.editing = !wpDirRow.editing;
                if (wpDirRow.editing) {
                    wpDirField.text = Flags.wallpaperDir;
                    Qt.callLater(wpDirField.forceActiveFocus);
                }
            } }
        );
        return base;
    }

    glyph: "色"
    title: "THEME"
    showBack: true

    SettingsRow {
        id: paletteRow
        surface: root
        name: "Theme"
        icon: "palette"

        Dropdown {
            id: paletteDrop
            s: root.s
            options: [{ label: "Light", value: "light" }, { label: "Dark", value: "dark" }, { label: "Dynamic", value: "dynamic" }, { label: "Manual", value: "manual" }]
            value: root.themeMode
            onChipClicked: paletteDrop.open = !paletteDrop.open
            onPicked: (v) => root.applyMode(v)
        }
    }

    SettingsRow {
        id: oledRow
        surface: root
        name: "OLED"
        icon: "moon"
        visible: root.themeMode === "dark"

        LinkToggle {
            s: root.s
            on: Flags.oled
            onToggled: Flags.oled = !Flags.oled
        }
    }

    Item {
        id: manualSection
        width: parent.width
        height: Flags.paletteMode === "manual" && !Flags.oled ? manualCol.implicitHeight : 0
        clip: true
        Behavior on height { NumberAnimation { duration: Motion.standard; easing.type: Motion.easeStandard } }

        Column {
            id: manualCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12 * root.s
            anchors.rightMargin: 12 * root.s
            topPadding: 4 * root.s
            bottomPadding: 16 * root.s
            spacing: 14 * root.s

            HueStrip {
                s: root.s
                hue: Flags.manualHue
                sat: Flags.manualSat
                thumbColor: root.accentColor
                thumbBorder: Theme.cream
                onSatSeeded: Flags.manualSat = 0.5
                onHuePicked: (h) => Flags.manualHue = h
            }

            Item {
                width: parent.width
                height: Math.max(34 * root.s, toneSeg.implicitHeight)

                Rectangle {
                    id: accentSwatch
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34 * root.s
                    height: 34 * root.s
                    radius: 9 * root.s
                    color: root.accentColor
                    border.width: 1
                    border.color: Theme.border
                }

                Column {
                    anchors.left: accentSwatch.right
                    anchors.leftMargin: 12 * root.s
                    anchors.right: toneSeg.left
                    anchors.rightMargin: 12 * root.s
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3 * root.s

                    Text {
                        text: "Accent hue"
                        color: Theme.cream
                        font.family: Theme.font
                        font.pixelSize: 12 * root.s
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: root.currentHex + " · " + (Flags.manualDark ? "dark" : "light")
                        color: Theme.faint
                        font.family: Theme.font
                        font.pixelSize: 10.5 * root.s
                        font.features: { "tnum": 1 }
                        elide: Text.ElideRight
                        width: parent.width
                    }
                }

                SettingsSeg {
                    id: toneSeg
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    s: root.s
                    options: [{ label: "Dark", value: true }, { label: "Light", value: false }]
                    value: Flags.manualDark
                    onPicked: (v) => { Flags.manualDark = v; root.applyManual(); }
                }
            }

            HexField {
                s: root.s
                placeholder: root.currentHex
                ink: Theme.cream
                faint: Theme.faint
                accent: Theme.verm
                onCommitted: (hue, sat) => {
                    if (hue >= 0) {
                        Flags.manualHue = hue;
                        Flags.manualSat = sat;
                    } else {
                        Flags.manualSat = 0;
                    }
                    root.applyManual();
                }
            }
        }
    }

    SettingsRow {
        id: wpDirRow
        surface: root
        name: "Wallpaper folder"
        icon: "wallpaper"
        sub: wpDirRow.editing ? "" : Walls.wpDir
        captionOnFocus: true
        last: true

        property bool editing: false

        Item {
            width: wpDirRow.editing ? wpDirRow.width - 58 * root.s : 26 * root.s
            height: 26 * root.s

            TextInput {
                id: wpDirField
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.rightMargin: 12 * root.s
                anchors.verticalCenter: parent.verticalCenter
                visible: wpDirRow.editing
                enabled: wpDirRow.editing
                clip: true
                color: Theme.cream
                font.family: Theme.font
                font.pixelSize: 11 * root.s
                selectByMouse: true
                selectionColor: Theme.verm

                Keys.onPressed: (e) => {
                    if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                        Flags.wallpaperDir = text.trim();
                        Walls.refresh();
                        wpDirRow.editing = false;
                        focus = false;
                        e.accepted = true;
                    } else if (e.key === Qt.Key_Escape) {
                        wpDirRow.editing = false;
                        focus = false;
                        e.accepted = true;
                    }
                }

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: wpDirField.text.length === 0
                    text: Walls.wpDir
                    elide: Text.ElideMiddle
                    color: Theme.faint
                    font.family: Theme.font
                    font.pixelSize: 11 * root.s
                }
            }

            GlyphIcon {
                anchors.centerIn: parent
                visible: !wpDirRow.editing
                width: 15 * root.s
                height: 15 * root.s
                name: "wallpaper"
                color: wpDirRow.focused ? Theme.cream : Theme.iconDim
                stroke: 1.7
            }
        }
    }

}
