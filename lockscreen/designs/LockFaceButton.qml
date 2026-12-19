import QtQuick
import QtQuick.Shapes

Item {
    id: root

    property color ink: "#ffffff"
    property color muted: Qt.rgba(1, 1, 1, 0.55)
    property color accent: "#ffffff"
    property color line: Qt.rgba(1, 1, 1, 0.22)
    property bool active: false
    property real pulse: 1
    readonly property bool hot: mouse.containsMouse

    signal activated()

    implicitWidth: 26
    implicitHeight: 26

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.active
            ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.16)
            : (mouse.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : "transparent")
        border.color: root.active ? root.accent : root.line
        border.width: 1
        opacity: root.active ? root.pulse : 1
    }

    Shape {
        anchors.centerIn: parent
        width: 18
        height: 18
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer
        opacity: root.active ? 0.55 + 0.45 * root.pulse : 1

        ShapePath {
            strokeColor: root.active ? root.accent : (root.hot ? root.ink : root.muted)
            fillColor: "transparent"
            strokeWidth: 1.5
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: "M1 9c1.9-3.2 4.5-4.8 7.5-4.8S14.5 5.8 16.5 9c-1.9 3.2-4.5 4.8-7.5 4.8S3.5 12.2 1 9z"
            }
        }

        ShapePath {
            strokeColor: root.active ? root.accent : (root.hot ? root.ink : root.muted)
            fillColor: "transparent"
            strokeWidth: 1.5
            PathSvg {
                path: "M9 6.8a2.2 2.2 0 1 0 0 4.4a2.2 2.2 0 1 0 0-4.4z"
            }
        }
    }

    SequentialAnimation {
        running: root.active
        loops: Animation.Infinite
        onRunningChanged: if (!running) root.pulse = 1
        NumberAnimation {
            target: root
            property: "pulse"
            from: 1
            to: 0.45
            duration: 650
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: root
            property: "pulse"
            from: 0.45
            to: 1
            duration: 650
            easing.type: Easing.InOutSine
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
