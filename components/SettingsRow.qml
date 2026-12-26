pragma ComponentBehavior: Bound

import QtQuick
import "../Singletons"

Item {
    id: srow

    property var surface: null
    property string glyph: ""
    property string icon: ""
    property string name: ""
    property string sub: ""
    property bool last: false
    property bool captionOnFocus: false
    property bool chevron: false
    property color chevronIdle: Theme.iconDim
    default property alias control: controlSlot.data

    readonly property real s: srow.surface ? srow.surface.s : 1
    readonly property bool focused: srow.surface ? srow.surface.focusRowItem === srow : false

    readonly property var pal: srow.surface ? srow.surface.pal : null
    readonly property color ink: srow.pal ? srow.pal.ink : Theme.cream
    readonly property color subInk: srow.pal ? srow.pal.sub : Theme.subtle
    readonly property color faint: srow.pal ? srow.pal.faint : Theme.faint
    readonly property color iconIdle: srow.pal ? srow.pal.sub : Theme.iconDim
    readonly property color tile: srow.pal ? srow.pal.tile : Theme.frameBg
    readonly property color hair: srow.pal ? srow.pal.hair : Theme.hairSoft

    width: parent ? parent.width : 0
    height: Math.max(textCol.implicitHeight, controlSlot.childrenRect.height) + 12 * srow.s

    readonly property bool controlOpen: {
        function anyOpen(item) {
            for (var i = 0; i < item.children.length; i++) {
                var c = item.children[i];
                if (c.open === true || anyOpen(c))
                    return true;
            }
            return false;
        }
        return anyOpen(controlSlot);
    }
    z: (srow.controlOpen || srowHover.hovered || srow.focused) ? 10 : 0

    HoverHandler {
        id: srowHover
        onHoveredChanged: if (srow.surface) srow.surface.reportRowHover(srow, hovered)
    }

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 3 * srow.s
        anchors.bottomMargin: 3 * srow.s
        radius: 9 * srow.s
        color: (srowHover.hovered || srow.focused || srow.controlOpen) ? srow.tile : "transparent"
        Behavior on color { ColorAnimation { duration: Motion.fast } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: if (srow.surface) srow.surface.activateRow(srow)
    }

    Text {
        id: rk
        anchors.left: parent.left
        anchors.leftMargin: 12 * srow.s
        anchors.verticalCenter: parent.verticalCenter
        visible: srow.glyph.length > 0 && srow.icon.length === 0 && Flags.showGlyphs
        text: srow.glyph
        color: srow.iconIdle
        font.family: Theme.fontJp
        font.weight: Theme.fontJpWeight
        font.pixelSize: 15 * srow.s
    }

    GlyphIcon {
        id: ri
        anchors.left: parent.left
        anchors.leftMargin: 14 * srow.s
        anchors.verticalCenter: parent.verticalCenter
        visible: srow.icon.length > 0
        width: 17 * srow.s
        height: 17 * srow.s
        name: srow.icon
        color: srow.focused ? srow.ink : srow.subInk
        stroke: 1.8
    }

    Column {
        id: textCol
        anchors.left: ri.visible ? ri.right : (rk.visible ? rk.right : parent.left)
        anchors.leftMargin: ri.visible ? 13 * srow.s : (rk.visible ? 11 * srow.s : 12 * srow.s)
        anchors.right: controlSlot.left
        anchors.rightMargin: 14 * srow.s
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5 * srow.s

        Text {
            text: srow.name
            width: parent.width
            elide: Text.ElideRight
            color: srow.ink
            font.family: Theme.font
            font.pixelSize: 12.5 * srow.s
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            visible: srow.sub.length > 0 && (!srow.captionOnFocus || srow.focused || srowHover.hovered)
            text: srow.sub
            color: srow.faint
            font.family: Theme.font
            font.pixelSize: 10.5 * srow.s
            wrapMode: Text.WordWrap
            lineHeight: 1.2
        }
    }

    Item {
        id: controlSlot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width + (srow.chevron ? 16 * srow.s : 0)
        height: implicitHeight
        implicitHeight: {
            var h = srow.chevron ? 16 * srow.s : 0;
            for (var i = 0; i < children.length; i++) {
                var c = children[i];
                if (c.height > h) h = c.height;
            }
            return h;
        }
    }

    GlyphIcon {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 16 * srow.s
        height: 16 * srow.s
        visible: srow.chevron
        name: "chevron-right"
        color: srow.focused ? srow.ink : srow.chevronIdle
        stroke: 1.9
    }

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 1
        color: srow.hair
        visible: !srow.last
    }
}