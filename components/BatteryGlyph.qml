import QtQuick
import "../Singletons"

Item {
    id: root

    property real s: 1
    property real frac: 0
    property bool charging: false
    property bool low: false
    property color color: Theme.cream

    implicitWidth: 20 * s
    implicitHeight: 10 * s

    Rectangle {
        id: shell
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 18 * root.s
        height: 9.5 * root.s
        radius: 2 * root.s
        color: "transparent"
        border.width: 1.25 * root.s
        border.color: root.low ? Theme.vermLit : Qt.alpha(root.color, 0.7)
    }
    Rectangle {
        anchors.left: shell.left
        anchors.leftMargin: 1.6 * root.s
        anchors.verticalCenter: shell.verticalCenter
        width: Math.max(0, (shell.width - 3.2 * root.s) * Math.max(0, Math.min(1, root.frac)))
        height: shell.height - 3.2 * root.s
        radius: 0.8 * root.s
        color: root.low ? Theme.vermLit
            : (root.charging ? Qt.alpha(root.color, 0.55) : root.color)
    }
    GlyphIcon {
        anchors.centerIn: shell
        visible: root.charging
        width: 7 * root.s
        height: 7 * root.s
        name: "bolt"
        color: root.color
        stroke: 1.6
    }
    Rectangle {
        anchors.left: shell.right
        anchors.verticalCenter: shell.verticalCenter
        width: 1.8 * root.s
        height: 3.2 * root.s
        radius: 0.6 * root.s
        color: shell.border.color
    }
}
