pragma ComponentBehavior: Bound

import QtQuick
import "../Singletons"

Item {
    id: root

    required property var options
    property var value: ""
    property var pal: null
    property string glyph: ""
    property string title: ""
    property string desc: ""
    property bool open: false
    property real s: 1

    signal picked(var value)
    signal chipClicked()

    readonly property string pickerTitle: {
        if (root.title.length > 0)
            return root.title;
        var p = root.parent;
        while (p) {
            if (p.name !== undefined && String(p.name).length > 0)
                return String(p.name);
            p = p.parent;
        }
        return "";
    }

    readonly property int curIndex: {
        for (var i = 0; i < options.length; i++)
            if (String(options[i].value) === String(root.value))
                return i;
        return -1;
    }

    readonly property string curLabel: curIndex >= 0 ? options[curIndex].label : ""

    readonly property color chipGlyph: root.pal ? root.pal.sub : Theme.iconDim
    readonly property color chipInk: root.pal ? root.pal.sub : Theme.subtle
    readonly property color chipTile: root.pal ? root.pal.tile : Theme.frameBg
    readonly property color chipActive: root.pal ? root.pal.accent : Theme.vermLit

    readonly property real chipH: 22 * root.s

    function hostKey() {
        var p = root.parent;
        while (p) {
            if (p.pickerKey !== undefined)
                return p.pickerKey;
            p = p.parent;
        }
        return "";
    }

    onOpenChanged: {
        if (root.open)
            Selector.show({ title: root.pickerTitle, options: root.options, value: root.value, tag: root, owner: root.hostKey() });
        else if (Selector.open && Selector.tag === root)
            Selector.close();
    }

    Connections {
        target: Selector

        function onPicked(value, tag) {
            if (tag === root)
                root.picked(value);
        }

        function onOpenChanged() {
            if (!Selector.open && root.open && Selector.tag === root)
                root.open = false;
        }

        function onTagChanged() {
            if (root.open && Selector.tag !== root)
                root.open = false;
        }
    }

    function moveSel(dir) {
        if (Selector.tag === root)
            Selector.move(dir);
    }

    function pickSel() {
        if (Selector.tag === root)
            Selector.activate();
    }

    width: chip.width
    height: visible ? chip.height : 0

    Rectangle {
        id: chip
        width: iconGlyph.visible ? root.chipH : chipLabel.implicitWidth + 15 * root.s
        height: root.chipH
        radius: height / 2
        color: root.open ? Qt.alpha(root.chipActive, 0.16)
             : (chipHover.hovered ? root.chipTile : "transparent")
        border.width: 0
        Behavior on color { ColorAnimation { duration: Motion.fast } }

        GlyphIcon {
            id: iconGlyph
            anchors.centerIn: parent
            visible: root.glyph.length > 0
            width: 13 * root.s
            height: 13 * root.s
            name: root.glyph
            color: root.open ? root.chipActive : root.chipGlyph
            stroke: 1.8
            Behavior on color { ColorAnimation { duration: Motion.fast } }
        }

        Text {
            id: chipLabel
            anchors.centerIn: parent
            visible: root.glyph.length === 0
            text: root.curLabel
            color: root.open ? root.chipActive : root.chipInk
            font.family: Theme.font
            font.pixelSize: 10 * root.s
            font.weight: Font.DemiBold
        }

        HoverHandler {
            id: chipHover
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.chipClicked()
        }

        Tooltip {
            placement: "below"
            align: "right"
            title: root.title
            desc: root.desc
            show: chipHover.hovered && !root.open && (root.title.length > 0 || root.desc.length > 0)
        }
    }
}
