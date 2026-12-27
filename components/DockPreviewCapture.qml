pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Wayland
import "../Singletons"

Item {
    id: root

    property var source: null
    property real fitW: 100
    property real fitH: 100
    readonly property bool hasContent: loader.item ? loader.item.hasContent : false

    Loader {
        id: loader
        anchors.fill: parent
        active: root.source !== null

        sourceComponent: ScreencopyView {
            anchors.centerIn: parent
            width: root.fitW
            height: root.fitH
            captureSource: root.source
            constraintSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
            live: false
            opacity: hasContent ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Motion.dockFast } }
        }
    }
}
