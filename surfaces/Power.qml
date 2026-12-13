pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import "../Singletons"
import "../components"

PillSurface {
    id: root

    mTop: 15
    mLeft: 17
    mRight: 17
    mBottom: 14

    property string hovered: ""
    property int focusIndex: -1
    property bool keyHeld: false

    property int holdingIndex: -1
    property real holdProgress: 0

    readonly property real anchorX: tiles.x + tiles.width / 2
    readonly property real anchorY: tiles.y - 10 * root.s
    property real tileHeatX: 0
    property real tileHeatY: 0
    property string soulKey: ""
    property real hoverX: 0
    property real hoverY: 0
    readonly property real heatX: holdingIndex >= 0 ? tileHeatX : (soulKey.length ? hoverX : anchorX)
    readonly property real heatY: holdingIndex >= 0 ? tileHeatY : (soulKey.length ? hoverY : anchorY)

    ameForm: holdingIndex >= 0 ? "dock" : (soulKey.length ? "soul" : "off")
    amePoint: Qt.point(heatX, heatY)

    readonly property var actions: [
        { key: "lock",     glyph: "lock",     label: "Lock",     confirm: false, argv: [Config.hyprPath("scripts", "lock.sh")] },
        { key: "logout",   glyph: "logout",   label: "Logout",   confirm: true,  argv: [] },
        { key: "suspend",  glyph: "suspend",  label: "Sleep",    confirm: false, argv: ["systemctl", "suspend"] },
        { key: "reboot",   glyph: "reboot",   label: "Restart",  confirm: true,  argv: ["systemctl", "reboot"] },
        { key: "shutdown", glyph: "shutdown", label: "Shutdown", confirm: true,  argv: ["systemctl", "poweroff"] }
    ]

    readonly property int splitAfter: 2

    function run(a) {
        if (a.key === "logout")
            Wm.logout();
        else
            Quickshell.execDetached(a.argv);
        root.requestClose();
    }

    function move(dir) {
        keyHeld = false;
        if (focusIndex < 0)
            focusIndex = dir > 0 ? 0 : actions.length - 1;
        else
            focusIndex = Math.max(0, Math.min(actions.length - 1, focusIndex + dir));
    }

    function pressFocused() {
        if (focusIndex < 0 || focusIndex >= actions.length)
            return false;
        if (actions[focusIndex].confirm) {
            keyHeld = true;
            return true;
        }
        run(actions[focusIndex]);
        return true;
    }

    function releaseFocused() {
        keyHeld = false;
    }

    onActiveChanged: if (!active) {
        hovered = "";
        soulKey = "";
        focusIndex = -1;
        keyHeld = false;
        holdingIndex = -1;
        holdProgress = 0;
    }

    Item {
        id: header
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 22 * root.s

        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8 * root.s
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: Flags.showGlyphs
                text: "電"
                color: Theme.cream
                font.family: Theme.fontJp
                font.weight: Theme.fontJpWeight
                font.pixelSize: 16 * root.s
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "POWER"
                color: Theme.subtle
                font.family: Theme.font
                font.pixelSize: 10 * root.s
                font.weight: Font.DemiBold
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 1.6 * root.s
            }
        }
    }

    Row {
        id: tiles
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: header.bottom
        anchors.topMargin: 14 * root.s
        spacing: 12 * root.s

        Repeater {
            model: root.actions

            delegate: Row {
                id: cell
                required property int index
                required property var modelData
                spacing: 12 * root.s

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: cell.index === root.splitAfter
                    width: 1
                    height: 26 * root.s
                    color: Theme.hair
                }

                Item {
                    id: tile
                    width: 50 * root.s
                    height: 50 * root.s

                    readonly property real hold: heat.hold
                    readonly property bool kbFocus: root.focusIndex === cell.index
                    readonly property bool isHover: root.hovered === cell.modelData.key || tile.kbFocus
                    readonly property bool holding: heat.holding
                    readonly property bool lit: isHover || tile.holding
                    readonly property color accent: cell.modelData.confirm ? Theme.vermLit : Theme.cream

                    onKbFocusChanged: {
                        if (!tile.kbFocus)
                            return;
                        root.hovered = cell.modelData.key;
                        root.soulKey = cell.modelData.key;
                        const c = tile.mapToItem(root, tile.width / 2, 0);
                        root.hoverX = c.x;
                        root.hoverY = c.y - 9 * root.s;
                    }

                    readonly property bool keyDriving: tile.kbFocus && root.keyHeld && cell.modelData.confirm
                    onKeyDrivingChanged: {
                        if (tile.keyDriving)
                            heat.press();
                        else
                            heat.release();
                    }

                    onHoldChanged: {
                        if (cell.modelData.confirm && tile.hold > 0.001) {
                            root.holdingIndex = cell.index;
                            root.holdProgress = tile.hold;
                            const c = tile.mapToItem(root, tile.width / 2, tile.height / 2);
                            root.tileHeatX = c.x;
                            root.tileHeatY = c.y;
                        } else if (root.holdingIndex === cell.index) {
                            root.holdingIndex = -1;
                            root.holdProgress = 0;
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Motion.rTile * root.s
                        color: tile.isHover ? Theme.frameBg : "transparent"
                        border.width: 1
                        border.color: tile.isHover ? Theme.frameBorder : Theme.border
                        Behavior on color { ColorAnimation { duration: Motion.fast } }
                    }

                    ClippingRectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        radius: (Motion.rTile - 1) * root.s
                        color: "transparent"

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: tile.height * tile.hold
                            visible: tile.holding
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Qt.alpha(Theme.verm, 0.7) }
                                GradientStop { position: 1.0; color: Qt.alpha(Theme.vermLit, 0.15) }
                            }
                        }
                    }

                    GlyphIcon {
                        anchors.centerIn: parent
                        width: 22 * root.s
                        height: 22 * root.s
                        name: cell.modelData.glyph
                        color: tile.holding ? Theme.flameCore : (tile.lit ? tile.accent : Theme.iconDim)
                        stroke: 1.9
                    }

                    HeatHold {
                        id: heat
                        onConfirmed: root.run(cell.modelData)
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            root.hovered = cell.modelData.key;
                            root.soulKey = cell.modelData.key;
                            const c = tile.mapToItem(root, tile.width / 2, 0);
                            root.hoverX = c.x;
                            root.hoverY = c.y - 9 * root.s;
                        }
                        onExited: {
                            if (root.hovered === cell.modelData.key)
                                root.hovered = "";
                            if (cell.modelData.confirm)
                                heat.cancel();
                        }
                        onPressed: if (cell.modelData.confirm) heat.press()
                        onReleased: if (cell.modelData.confirm) heat.release()
                        onClicked: {
                            if (!cell.modelData.confirm)
                                root.run(cell.modelData);
                        }
                    }
                }
            }
        }
    }

    Text {
        id: label
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: tiles.bottom
        anchors.topMargin: 12 * root.s
        readonly property string focusKey: root.holdingIndex >= 0
            ? root.actions[root.holdingIndex].key : root.hovered
        readonly property var act: {
            for (var i = 0; i < root.actions.length; i++)
                if (root.actions[i].key === label.focusKey)
                    return root.actions[i];
            return null;
        }
        text: act ? (act.confirm ? act.label + " — hold" : act.label) : ""
        color: act && act.confirm ? Theme.vermLit : Theme.subtle
        font.family: Theme.font
        font.pixelSize: 11 * root.s
        font.weight: Font.Medium
        font.letterSpacing: 0.4 * root.s
        opacity: text.length > 0 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.fast } }
    }
}
