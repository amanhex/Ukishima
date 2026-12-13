pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import "../Singletons"

Item {
    id: root

    property real s: 1
    property bool open: false

    property var pal: null

    property string backSurface: ""

    readonly property real padTop: 14
    readonly property real padBottom: 12
    readonly property real padLeft: 16

    readonly property real panelW: 400
    implicitWidth: panelW * root.s

    readonly property color ink: root.pal ? root.pal.ink : "white"
    readonly property color faint: root.pal ? root.pal.faint : "gray"
    readonly property color dim: root.pal ? root.pal.dim : "gray"
    readonly property color accent: root.pal ? root.pal.accent : "gray"
    readonly property color tile: root.pal ? root.pal.tile : "transparent"

    property string pickerKey: ""

    property var rows: []

    signal requestClose()
    signal requestSurface(string name)

    function surfaceBack() {
        if (root.backSurface && root.backSurface.length > 0) {
            root.requestSurface(root.backSurface);
            return;
        }
        root.requestClose();
    }

    readonly property SettingsRows nav: SettingsRows {
        active: root.open
        rows: root.rows
        onRequestSurface: (name) => root.requestSurface(name)
    }

    readonly property Item focusRowItem: nav.focusRowItem
    readonly property int kbIndex: nav.kbIndex

    function reportRowHover(item, hovered) { nav.reportRowHover(item, hovered); }
    function activateRow(item) { nav.activateRow(item); }
    function kbMove(dir) { nav.kbMove(dir); }
    function kbAdjust(dir) { nav.kbAdjust(dir); }
    function kbActivate() { nav.kbActivate(); }

    focus: true
    Keys.onUpPressed: (e) => { nav.kbMove(-1); e.accepted = true; }
    Keys.onDownPressed: (e) => { nav.kbMove(1); e.accepted = true; }
    Keys.onLeftPressed: (e) => { nav.kbAdjust(-1); e.accepted = true; }
    Keys.onRightPressed: (e) => { nav.kbAdjust(1); e.accepted = true; }
    Keys.onReturnPressed: (e) => { nav.kbActivate(); e.accepted = true; }
    Keys.onEnterPressed: (e) => { nav.kbActivate(); e.accepted = true; }
    Keys.onEscapePressed: (e) => { root.surfaceBack(); e.accepted = true; }

    readonly property real slideDistance: root.height + 20 * root.s

    property bool snappingOffset: false

    function playIntro() {
        root.opacity = 0;
        Qt.callLater(function() {
            if (!root.open)
                return;
            root.snappingOffset = true;
            root.introOffset = root.slideDistance;
            root.snappingOffset = false;
            Qt.callLater(function() {
                if (!root.open)
                    return;
                root.opacity = 1;
                root.introOffset = 0;
            });
        });
    }

    onOpenChanged: {
        if (open) {
            root.forceActiveFocus();
            playIntro();
        } else {
            root.opacity = 0;
            root.introOffset = root.slideDistance;
        }
    }

    height: implicitHeight
    width: implicitWidth

    enabled: open

    property real introOffset: 0

    opacity: 0
    visible: opacity > 0.01
    transform: Translate { y: root.introOffset }

    Behavior on opacity {
        NumberAnimation {
            duration: Motion.dockMorph
            easing.type: Motion.dockEase
            easing.bezierCurve: Motion.morphCurve
        }
    }
    Behavior on introOffset {
        enabled: !root.snappingOffset
        NumberAnimation {
            duration: Motion.dockMorph
            easing.type: Motion.dockEase
            easing.bezierCurve: Motion.morphCurve
        }
    }

    Component.onCompleted: if (root.open) root.playIntro()

    Rectangle {
        id: pane
        anchors.fill: parent
        radius: 16 * root.s
        clip: true
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.pal ? root.pal.paneTop : "transparent" }
            GradientStop { position: 1.0; color: root.pal ? root.pal.paneBot : "transparent" }
        }
        border.width: 1
        border.color: root.pal ? root.pal.edge : "transparent"

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.45)
            shadowBlur: 1.0
            shadowVerticalOffset: 10 * root.s
        }

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: parent.height * 0.42
            radius: pane.radius - 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.alpha(root.pal ? root.pal.ink : "transparent", 0.05) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
    }

    default property alias content: page.data

    Item {
        id: page
        anchors.fill: parent
        anchors.topMargin: root.padTop * root.s
        anchors.bottomMargin: root.padBottom * root.s
        anchors.leftMargin: root.padLeft * root.s
        anchors.rightMargin: root.padLeft * root.s
    }

    MouseArea {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: (root.padTop + 24) * root.s
        z: 10
        enabled: root.open
        cursorShape: Qt.PointingHandCursor
        onClicked: root.surfaceBack()
    }
}
