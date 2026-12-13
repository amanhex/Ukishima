import QtQuick
import "../Singletons"

Item {
    id: head

    property real s: 1
    property string glyph: ""
    property string title: ""
    property bool showBack: false
    property var pal: null

    readonly property color ink: head.pal ? head.pal.ink : Theme.cream
    readonly property color subInk: head.pal ? head.pal.sub : Theme.subtle
    readonly property color iconInk: head.pal ? head.pal.sub : Theme.iconDim

    width: parent ? parent.width : 0
    height: 22 * head.s

    readonly property bool glyphShown: Flags.showGlyphs && head.glyph.length > 0

    readonly property real labelInset: 44
    readonly property real bareLabelInset: 12

    Text {
        id: headTitle
        anchors.left: parent.left
        anchors.leftMargin: (head.glyphShown ? head.labelInset : head.bareLabelInset) * head.s
        anchors.verticalCenter: parent.verticalCenter
        text: head.title
        color: head.subInk
        font.family: Theme.font
        font.pixelSize: 10 * head.s
        font.weight: Font.DemiBold
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 1.6 * head.s
    }

    Text {
        anchors.right: headTitle.left
        anchors.rightMargin: 8 * head.s
        anchors.verticalCenter: parent.verticalCenter
        visible: head.glyphShown
        text: head.glyph
        color: head.ink
        font.family: Theme.fontJp
        font.weight: Theme.fontJpWeight
        font.pixelSize: 16 * head.s
    }

    GlyphIcon {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 16 * head.s
        height: 16 * head.s
        name: head.showBack ? "chevron-left" : "cog"
        color: head.iconInk
        stroke: head.showBack ? 2.2 : 1.7
    }
}
