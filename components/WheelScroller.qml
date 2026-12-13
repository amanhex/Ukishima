import QtQuick

MouseArea {
    id: root

    property real s: 1
    property bool horizontal: false
    required property Flickable flick

    acceptedButtons: Qt.NoButton

    onWheel: function(event) {
        var step = event.angleDelta.y / 120 * 36 * s;
        if (root.horizontal) {
            var maxX = Math.max(0, flick.contentWidth - flick.width);
            flick.contentX = Math.max(0, Math.min(maxX, flick.contentX - step));
        } else {
            var maxY = Math.max(0, flick.contentHeight - flick.height);
            flick.contentY = Math.max(0, Math.min(maxY, flick.contentY - step));
        }
        event.accepted = true;
    }
}
