pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "../Singletons"
import "../components"
import "../lib/utilities.js" as Tools

/**
 * 具 UTILITIES surface: the small tools that do not belong to a media, network
 * or notification surface. Capture grabs the screen or a dragged region with
 * grim and leaves the PNG on the clipboard; Colour picks one pixel the same way
 * and copies its hex. The wake/night-light/game toggles moved here from the
 * mixer header, where they sat beside the faders they have nothing to do with.
 *
 * Both capture paths close the pill first: grim photographs the compositor
 * output, and the open card would otherwise be in the picture. slurp's own
 * overlay makes the pause invisible for a region pick.
 */
PillSurface {
    id: root

    mTop: 14
    mLeft: 18
    mRight: 18
    mBottom: 14

    implicitHeight: content.implicitHeight

    property string screenName: ""

    property string lastShot: ""
    property string lastColor: ""
    property bool shotBusy: false
    property bool colorBusy: false
    property string pending: ""

    /**
     * XDG_PICTURES_DIR is often unset even when user-dirs.dirs names a folder,
     * so ask xdg-user-dir once. A missing tool leaves the conventional
     * ~/Pictures fallback in place — the folder is created on first capture.
     */
    property string picturesDir: Quickshell.env("XDG_PICTURES_DIR") || (Quickshell.env("HOME") + "/Pictures")
    readonly property string shotDir: Flags.shotDir.length > 0 ? Flags.shotDir : picturesDir + "/Screenshots"
    readonly property string lastShotName: lastShot.length > 0 ? lastShot.split("/").pop() : ""

    Process {
        id: picturesProc
        command: ["xdg-user-dir", "PICTURES"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var d = this.text.trim().replace(/\/+$/, "");
                if (d.charAt(0) === "/")
                    root.picturesDir = d;
            }
        }
    }

    function notify(title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Ukishima", title, body]);
    }

    function run(kind) {
        if (shotBusy || colorBusy)
            return;
        pending = kind;
        requestClose();
        closeDelay.restart();
    }

    /**
     * Folder picker for the capture directory, matching the recorder's: kdialog
     * when present, zenity otherwise. Picking the default folder is also how a
     * custom path is undone — Flags.shotDir stays set to that same folder.
     */
    function pickDir() {
        pickProc.command = ["sh", "-c",
            "d=\"$1\"; if command -v kdialog >/dev/null 2>&1; then kdialog --getexistingdirectory \"$d\"; else zenity --file-selection --directory --filename=\"$d/\"; fi",
            "_", root.shotDir];
        pickProc.running = true;
    }

    Process {
        id: pickProc
        stdout: StdioCollector {
            onStreamFinished: {
                var d = this.text.trim();
                if (d.length > 0)
                    Flags.shotDir = d;
            }
        }
    }

    /**
     * Fired once the pill has morphed away, so the capture never includes the
     * utilities card. A cancelled slurp exits 0 with no output, which reads as
     * "nothing happened" rather than a failure.
     */
    Timer {
        id: closeDelay
        interval: Motion.pillMorph + 60
        repeat: false
        onTriggered: {
            if (root.pending === "color") {
                root.colorBusy = true;
                colorProc.running = true;
            } else if (root.pending.length > 0) {
                root.shotBusy = true;
                shotProc.kind = root.pending;
                shotProc.running = true;
            }
            root.pending = "";
        }
    }

    Process {
        id: shotProc
        property string kind: "region"
        command: ["sh", "-c", Tools.shotScript(), "ukishima-shot", kind, root.shotDir, root.screenName]

        stdout: StdioCollector {
            onStreamFinished: {
                var path = this.text.trim();
                if (path.length > 0) {
                    root.lastShot = path;
                    root.notify("Screenshot saved", path);
                }
            }
        }

        onExited: function(code) {
            root.shotBusy = false;
            if (code !== 0)
                root.notify("Screenshot failed", "grim, slurp or the output name is missing");
        }
    }

    Process {
        id: colorProc
        command: ["sh", "-c", Tools.colorScript()]

        stdout: StdioCollector {
            onStreamFinished: {
                var hex = Tools.normalizeHex(this.text);
                if (hex.length > 0) {
                    root.lastColor = hex;
                    root.notify("Colour copied", hex);
                }
            }
        }

        onExited: function(code) {
            root.colorBusy = false;
        }
    }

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
                text: root.colorBusy ? "PICKING"
                    : (root.shotBusy ? "CAPTURING" : (root.lastColor.length > 0 ? root.lastColor : "TOOLS"))
                color: root.colorBusy || root.shotBusy ? Theme.vermLit
                    : (root.lastColor.length > 0 ? Theme.subtle : Theme.dim)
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
                busy: root.pending === "region"
                onFired: root.run("region")
            }
            CaptureTile {
                width: (captureRow.width - 8 * root.s) / 2
                glyph: "monitor"
                label: "Screen"
                desc: "this display"
                busy: root.pending === "screen"
                onFired: root.run("screen")
            }
        }

        Item {
            width: parent.width
            height: 24 * root.s

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - links.width - 12 * root.s
                text: root.lastShotName.length > 0
                    ? "LAST · " + root.lastShotName
                    : root.shotDir.replace(Quickshell.env("HOME"), "~")
                color: Theme.subtle
                elide: Text.ElideMiddle
                font.family: Theme.font
                font.pixelSize: 9.5 * root.s
            }

            Row {
                id: links
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12 * root.s

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "SET"
                    color: setArea.containsMouse ? Theme.vermLit : Theme.dim
                    font.family: Theme.font
                    font.pixelSize: 9 * root.s
                    font.weight: Font.Bold
                    font.letterSpacing: 1.2 * root.s

                    MouseArea {
                        id: setArea
                        anchors.fill: parent
                        anchors.margins: -6 * root.s
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pickDir()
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
                        onClicked: Quickshell.execDetached(["xdg-open", root.shotDir])
                    }
                }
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
                color: root.lastColor.length > 0 ? root.lastColor : Theme.tileBg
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
                    text: root.colorBusy ? "PICKING…" : "PICK FROM SCREEN"
                    color: Theme.cream
                    font.family: Theme.font
                    font.pixelSize: 9.5 * root.s
                    font.weight: Font.Bold
                    font.capitalization: Font.AllUppercase
                    font.letterSpacing: 1.2 * root.s
                }
                Text {
                    width: parent.width
                    text: root.lastColor.length > 0 ? root.lastColor + " copied" : "click, then click a pixel"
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
                enabled: !root.colorBusy
                cursorShape: Qt.PointingHandCursor
                onClicked: root.run("color")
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
