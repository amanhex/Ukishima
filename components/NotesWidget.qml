pragma ComponentBehavior: Bound

import QtQuick

import "../Singletons"

Item {
    id: nt

    function alphaColor(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
    function inkOn(c) {
        return (0.299 * c.r + 0.587 * c.g + 0.114 * c.b) > 0.56 ? "#111111" : "#ffffff";
    }
    function normDesign(v) {
        if (v === "glass" || v === "card")
            return "glass";
        if (v === "material" || v === "editorial")
            return "material";
        if (v === "paper" || v === "neon" || v === "gradient" || v === "aurora")
            return "paper";
        if (v === "retro" || v === "mono")
            return "retro";
        if (v === "brutal")
            return "brutal";
        return "minimal";
    }

    property real s: 1
    property var pal
    property string design: "minimal"
    property bool active: false

    readonly property string d: normDesign(design)
    readonly property bool glass: d === "glass"
    readonly property bool material: d === "material"
    readonly property bool paper: d === "paper"
    readonly property bool minimal: d === "minimal"
    readonly property bool retro: d === "retro"
    readonly property bool brutal: d === "brutal"
    readonly property bool minimalLight: minimal && !pal.dark
    readonly property color ink: brutal ? pal.cardBot : pal.cream
    readonly property color sub: brutal ? alphaColor(pal.cardBot, 0.88) : pal.subtle
    readonly property color faint: brutal ? alphaColor(pal.cardBot, 0.72) : pal.faint
    readonly property color mark: pal.vermLit
    readonly property color strong: pal.vermLit
    readonly property color onStrong: (brutal || paper) ? inkOn(pal.vermLit) : pal.cardBot
    readonly property string family: retro ? Theme.fontMono : Theme.font
    readonly property real pad: glass ? 22 * s : material ? 20 * s : paper ? 20 * s : minimal ? (minimalLight ? 16 * s : 0) : retro ? 14 * s : 16 * s
    readonly property real rightInset: pad + (minimal ? (minimalLight ? 4 * s : 20 * s) : 0) + (brutal ? 5 * s : 0)
    readonly property real bottomInset: pad + (brutal ? 5 * s : 0)
    readonly property real contentW: (glass ? 200 : material ? 190 : paper ? 198 : minimal ? 196 : retro ? 190 : 192) * s
    readonly property var items: {
        if (!nt.active)
            return [];
        void Scratch.notes;
        return Scratch.notes.slice(0, 4);
    }

    implicitWidth: pad + contentW + rightInset
    implicitHeight: pad + body.implicitHeight + bottomInset

    Timer {
        interval: 120000
        repeat: true
        running: nt.active
        triggeredOnStart: true
        onTriggered: if (nt.active) Scratch.scan()
    }

    WidgetBackdrop {
        anchors.fill: parent
        s: nt.s
        design: nt.design
        pal: nt.pal
    }

    Column {
        id: body

        x: nt.pad
        y: nt.pad
        width: nt.contentW
        spacing: nt.retro ? 6 * nt.s : 7 * nt.s

        Row {
            id: headRow

            visible: !nt.minimal
            spacing: 7 * nt.s

            Rectangle {
                visible: nt.glass
                anchors.verticalCenter: parent.verticalCenter
                width: 5 * nt.s
                height: 5 * nt.s
                radius: width / 2
                color: nt.mark
            }

            Rectangle {
                visible: nt.material || nt.paper || nt.brutal
                width: headBadge.implicitWidth + 14 * nt.s
                height: 18 * nt.s
                radius: nt.brutal ? 1 * nt.s : nt.paper ? 3 * nt.s : height / 2
                color: nt.strong

                Text {
                    id: headBadge
                    anchors.centerIn: parent
                    text: "NOTES"
                    color: nt.onStrong
                    font.family: Theme.font
                    font.pixelSize: 8 * nt.s
                    font.weight: Font.Bold
                    font.letterSpacing: 1.0 * nt.s
                }
            }

            Rectangle {
                visible: nt.retro
                anchors.verticalCenter: parent.verticalCenter
                width: 6 * nt.s
                height: 6 * nt.s
                radius: 1 * nt.s
                color: nt.mark
            }

            Text {
                visible: nt.glass || nt.retro
                anchors.verticalCenter: parent.verticalCenter
                text: nt.retro ? "NOTES  //  RECENT" : "RECENT NOTES"
                color: nt.sub
                font.family: nt.retro ? Theme.fontMono : Theme.font
                font.pixelSize: 9.5 * nt.s
                font.weight: Font.DemiBold
                font.letterSpacing: (nt.retro ? 0.6 : 1.5) * nt.s
            }
        }

        Column {
            width: parent.width
            spacing: nt.retro ? 2 * nt.s : nt.brutal ? 4 * nt.s : 3 * nt.s

            Repeater {
                model: nt.items

                Row {
                    id: nrow

                    required property var modelData

                    width: parent.width
                    height: nt.retro ? 18 * nt.s : 21 * nt.s
                    spacing: 7 * nt.s

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 5 * nt.s
                        height: 5 * nt.s
                        radius: nt.brutal || nt.retro ? 1 * nt.s : width / 2
                        color: nrow.modelData.pinned ? nt.mark : nt.faint
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 5 * nt.s - 28 * nt.s - 14 * nt.s
                        text: nrow.modelData.heading.length > 0 ? nrow.modelData.heading : nrow.modelData.title
                        elide: Text.ElideRight
                        color: nt.ink
                        font.family: nt.family
                        font.pixelSize: (nt.retro ? 9.5 : 10.5) * nt.s
                        font.weight: nt.brutal ? Font.Bold : Font.Medium
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28 * nt.s
                        horizontalAlignment: Text.AlignRight
                        text: nrow.modelData.age
                        color: nt.faint
                        font.family: nt.family
                        font.pixelSize: 8.5 * nt.s
                        font.weight: Font.Medium
                    }
                }
            }

            Text {
                visible: nt.items.length === 0
                text: "No notes yet"
                color: nt.sub
                font.family: nt.family
                font.pixelSize: 10.5 * nt.s
                font.weight: Font.Medium
            }
        }
    }
}
