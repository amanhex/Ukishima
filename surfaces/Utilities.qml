pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../Singletons"
import "../components"

/**
 * 具 UTILITIES surface: the small tools that do not belong to a media, network
 * or notification surface. Capture grabs the screen or a dragged region with
 * grim and leaves the PNG on the clipboard; Colour picks one pixel the same way
 * and copies its hex. The wake/night-light/game toggles moved here from the
 * mixer header, where they sat beside the faders they have nothing to do with.
 *
 * The capture processes live in the Shot singleton, so they survive the pill
 * closing — and a keybind can fire them without this surface at all. Region and
 * colour close the pill and start slurp at once; its overlay covers the morph.
 * Only whole-screen capture waits for the card to retract (Shot does that).
 */
PillSurface {
    id: root

    mTop: 14
    mLeft: 18
    mRight: 18
    mBottom: 14

    implicitHeight: content.implicitHeight

    property string screenName: ""

    component SectionLabel: Text {
        text: ""
        color: Theme.dim
        font.family: Theme.fontMono
        font.pixelSize: 8.5 * root.s
        font.letterSpacing: 1.3 * root.s
    }

    component CaptureTile: Rectangle {
        id: tile
        property string glyph: ""
        property string label: ""
        property string desc: ""
        property bool busy: false
        signal fired()

        height: 58 * root.s
        radius: 10 * root.s
        color: hover.hovered ? Theme.frameBg : "transparent"
        border.width: 1
        border.color: hover.hovered ? Theme.frameBorder : Theme.border

        GlyphIcon {
            id: icon
            anchors.left: parent.left
            anchors.leftMargin: 12 * root.s
            anchors.verticalCenter: parent.verticalCenter
            width: 19 * root.s
            height: 19 * root.s
            name: tile.glyph
            color: hover.hovered ? Theme.cream : Theme.iconDim
            stroke: 1.8
        }

        Column {
            anchors.left: icon.right
            anchors.leftMargin: 9 * root.s
            anchors.right: parent.right
            anchors.rightMargin: 8 * root.s
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3 * root.s

            Text {
                width: parent.width
                text: tile.label
                color: Theme.cream
                font.family: Theme.font
                font.pixelSize: 9.5 * root.s
                font.weight: Font.Bold
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 1.2 * root.s
            }
            Text {
                width: parent.width
                text: tile.busy ? "working…" : tile.desc
                color: Theme.subtle
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: 10 * root.s
            }
        }

        HoverHandler { id: hover }

        MouseArea {
            anchors.fill: parent
            enabled: !tile.busy
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.fired()
        }
    }

    component ToggleTile: Rectangle {
        id: tile
        property string glyph: ""
        property string label: ""
        property bool on: false
        signal toggled()

        height: 36 * root.s
        radius: 9 * root.s
        color: tile.on ? Qt.alpha(Theme.vermLit, 0.14)
            : (hover.hovered ? Theme.frameBg : "transparent")
        border.width: 1
        border.color: tile.on ? Qt.alpha(Theme.vermLit, 0.45) : Theme.border
        Behavior on color { ColorAnimation { duration: Motion.fast } }

        GlyphIcon {
            id: icon
            anchors.left: parent.left
            anchors.leftMargin: 10 * root.s
            anchors.verticalCenter: parent.verticalCenter
            width: 14 * root.s
            height: 14 * root.s
            name: tile.glyph
            color: tile.on ? Theme.vermLit : Theme.iconDim
            stroke: 1.7
        }

        Text {
            anchors.left: icon.right
            anchors.leftMargin: 7 * root.s
            anchors.right: sw.left
            anchors.rightMargin: 5 * root.s
            anchors.verticalCenter: parent.verticalCenter
            text: tile.label
            elide: Text.ElideRight
            color: tile.on ? Theme.cream : Theme.iconDim
            font.family: Theme.font
            font.pixelSize: 10 * root.s
            font.weight: Font.DemiBold
        }

        LinkToggle {
            id: sw
            anchors.right: parent.right
            anchors.rightMargin: 9 * root.s
            anchors.verticalCenter: parent.verticalCenter
            s: root.s
            on: tile.on
            onToggled: tile.toggled()
        }

        HoverHandler { id: hover }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.toggled()
        }
    }

    Column {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 0

        Item {
            width: parent.width
            height: 24 * root.s

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 9 * root.s

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Flags.showGlyphs
                    text: "具"
                    color: Theme.cream
                    font.family: Theme.fontJp
                    font.weight: Theme.fontJpWeight
                    font.pixelSize: 16 * root.s
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "UTILITIES"
                    color: Theme.subtle
                    font.family: Theme.font
                    font.pixelSize: 10 * root.s
                    font.weight: Font.DemiBold
                    font.capitalization: Font.AllUppercase
                    font.letterSpacing: 1.8 * root.s
                }
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: Shot.colorBusy ? "PICKING"
                    : (Shot.shotBusy ? "CAPTURING" : (Shot.lastHex.length > 0 ? Shot.lastHex : "TOOLS"))
                color: Shot.colorBusy || Shot.shotBusy ? Theme.vermLit
                    : (Shot.lastHex.length > 0 ? Theme.subtle : Theme.dim)
                font.family: Theme.fontMono
                font.pixelSize: 9 * root.s
                font.weight: Font.DemiBold
                font.letterSpacing: 1.1 * root.s
            }
        }

        Item { width: 1; height: 12 * root.s }

        SectionLabel { text: "CAPTURE" }

        Item { width: 1; height: 7 * root.s }

        Row {
            id: captureRow
            width: parent.width
            spacing: 8 * root.s

            CaptureTile {
                width: (captureRow.width - 8 * root.s) / 2
                glyph: "camera"
                label: "Region"
                desc: "drag to select"
                busy: Shot.busy
                onFired: {
                    root.requestClose();
                    Shot.region();
                }
            }
            CaptureTile {
                width: (captureRow.width - 8 * root.s) / 2
                glyph: "monitor"
                label: "Screen"
                desc: "this display"
                busy: Shot.busy
                onFired: {
                    root.requestClose();
                    Shot.screen(root.screenName);
                }
            }
        }

        Item {
            width: parent.width
            height: 24 * root.s

            Text {
                id: saveLabel
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "SAVE TO"
                color: Theme.faint
                font.family: Theme.font
                font.pixelSize: 9 * root.s
                font.weight: Font.Bold
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 1.2 * root.s
            }

            Row {
                id: links
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12 * root.s

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "CHANGE"
                    color: changeArea.containsMouse ? Theme.vermLit : Theme.dim
                    font.family: Theme.font
                    font.pixelSize: 9 * root.s
                    font.weight: Font.Bold
                    font.letterSpacing: 1.2 * root.s

                    MouseArea {
                        id: changeArea
                        anchors.fill: parent
                        anchors.margins: -6 * root.s
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Shot.pickFolder()
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "OPEN"
                    color: openArea.containsMouse ? Theme.vermLit : Theme.dim
                    font.family: Theme.font
                    font.pixelSize: 9 * root.s
                    font.weight: Font.Bold
                    font.letterSpacing: 1.2 * root.s

                    MouseArea {
                        id: openArea
                        anchors.fill: parent
                        anchors.margins: -6 * root.s
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached(["xdg-open", Shot.dir])
                    }
                }
            }

            Text {
                anchors.left: saveLabel.right
                anchors.leftMargin: 10 * root.s
                anchors.right: links.left
                anchors.rightMargin: 12 * root.s
                anchors.verticalCenter: parent.verticalCenter
                text: Shot.dir.replace(Quickshell.env("HOME"), "~")
                color: Theme.cream
                elide: Text.ElideMiddle
                maximumLineCount: 1
                font.family: Theme.font
                font.pixelSize: 9.5 * root.s
                font.weight: Font.DemiBold
            }
        }

        Item { width: 1; height: 10 * root.s }
        SectionLabel { text: "COLOUR" }
        Item { width: 1; height: 7 * root.s }

        Rectangle {
            id: colorRow
            width: parent.width
            height: 52 * root.s
            radius: 10 * root.s
            color: colorHover.hovered ? Theme.frameBg : "transparent"
            border.width: 1
            border.color: colorHover.hovered ? Theme.frameBorder : Theme.border

            Rectangle {
                id: swatch
                anchors.left: parent.left
                anchors.leftMargin: 12 * root.s
                anchors.verticalCenter: parent.verticalCenter
                width: 26 * root.s
                height: 26 * root.s
                radius: 7 * root.s
                color: Shot.lastHex.length > 0 ? Shot.lastHex : Theme.tileBg
                border.width: 1
                border.color: Theme.border
            }

            Column {
                anchors.left: swatch.right
                anchors.leftMargin: 10 * root.s
                anchors.right: pickIcon.left
                anchors.rightMargin: 8 * root.s
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3 * root.s

                Text {
                    text: Shot.colorBusy ? "PICKING…" : "PICK FROM SCREEN"
                    color: Theme.cream
                    font.family: Theme.font
                    font.pixelSize: 9.5 * root.s
                    font.weight: Font.Bold
                    font.capitalization: Font.AllUppercase
                    font.letterSpacing: 1.2 * root.s
                }
                Text {
                    width: parent.width
                    text: Shot.lastHex.length > 0 ? Shot.lastHex + " copied" : "click, then click a pixel"
                    color: Theme.subtle
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: 10 * root.s
                }
            }

            GlyphIcon {
                id: pickIcon
                anchors.right: parent.right
                anchors.rightMargin: 12 * root.s
                anchors.verticalCenter: parent.verticalCenter
                width: 18 * root.s
                height: 18 * root.s
                name: "palette"
                color: colorHover.hovered ? Theme.cream : Theme.iconDim
                stroke: 1.7
            }

            HoverHandler { id: colorHover }

            MouseArea {
                anchors.fill: parent
                enabled: !Shot.colorBusy
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.requestClose();
                    Shot.color();
                }
            }
        }

        Item { width: 1; height: 14 * root.s }
        SectionLabel { text: "QUICK" }
        Item { width: 1; height: 7 * root.s }

        Flow {
            id: quickToggles
            width: parent.width
            spacing: 8 * root.s

            ToggleTile {
                width: (quickToggles.width - 8 * root.s) / 2
                glyph: "dnd"
                label: "DND"
                on: Flags.dnd
                onToggled: Flags.dnd = !Flags.dnd
            }
            ToggleTile {
                width: (quickToggles.width - 8 * root.s) / 2
                glyph: "awake"
                label: "Keep awake"
                on: Flags.keepAwake
                onToggled: Flags.keepAwake = !Flags.keepAwake
            }
            ToggleTile {
                width: (quickToggles.width - 8 * root.s) / 2
                visible: Wm.caps.nightLight
                glyph: "sun"
                label: "Night light"
                on: Flags.nightLightMode !== "off"
                onToggled: NightLight.setMode(Flags.nightLightMode === "off" ? "on" : "off")
            }
            ToggleTile {
                width: (quickToggles.width - 8 * root.s) / 2
                glyph: "gamepad"
                label: "Game mode"
                on: Flags.gameMode
                onToggled: Flags.gameMode = !Flags.gameMode
            }
        }
    }
}
