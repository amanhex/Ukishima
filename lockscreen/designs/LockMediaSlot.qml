import QtQuick
import ".."

Item {
    id: root

    property var host: null
    property real amount: 1
    property string variant: "default"

    implicitWidth: 382 * root.amount
    implicitHeight: 64 * root.amount

    LockMedia {
        id: media

        host: root.host
        variant: root.variant
        scale: root.amount
        transformOrigin: Item.TopLeft
    }
}