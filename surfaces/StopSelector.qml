pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import "../Singletons"
import "../components"

Item {
    id: root

    property real s: 1
    property bool active: false

    visible: root.active || opacity > 0
    opacity: root.active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Motion.fast } }

    onActiveChanged: {
        card.ready = false;
        card.pointerSeen = false;
        if (active) {
            readyTimer.restart();
            sweepRun.restart();
            tileStage.reveal();
        }
    }

    readonly property bool gridMode: Selector.options.length > 7
    readonly property int tileCols: root.gridMode ? 4 : Math.max(1, Selector.options.length)
    readonly property real tileGap: 8 * root.s

    readonly property real tileW: root.gridMode ? 94 * root.s : (Selector.options.length >= 4 ? 96 * root.s : 130 * root.s)

    readonly property real tileRowW: root.tileCols * root.tileW + (root.tileCols - 1) * root.tileGap

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.04)

        MouseArea {
            anchors.fill: parent
            enabled: root.active
            acceptedButtons: Qt.AllButtons
            onClicked: Selector.close()
        }
    }

    Rectangle {
        id: card

        objectName: "card"

        readonly property real pad: 16 * root.s
        readonly property real maxW: Math.min(root.width - 80 * root.s, 440 * root.s)

        readonly property Gradient panel: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Theme.cardTop }
            GradientStop { position: 1.0; color: Theme.cardBot }
        }
        readonly property real optionsW: root.tileRowW
        readonly property real naturalW: Math.max(Math.max(header.visible ? header.implicitWidth : 0, optionsW),
                                                  hintRow.implicitWidth) + 2 * pad

        readonly property real tileH: 94 * root.s

        readonly property real gridStep: 26 * root.s
        readonly property int gridCols: Math.max(1, Math.floor((width - 2 * pad) / gridStep) + 1)
        readonly property int gridRows: Math.max(1, Math.floor((height - 2 * pad) / gridStep) + 1)

        property real px: 0
        property real py: 0
        property bool pointerIn: false

        property bool pointerSeen: false

        function cursorCentre() {
            const c = tileCursor;
            return Qt.point(col.x + tileStage.x + c.x - tileFlick.contentX + c.width / 2,
                            card.cursorTop() + card.cursorH() / 2);
        }

        function cursorTop() {
            return col.y + tileStage.y + tileCursor.y;
        }

        function cursorH() {
            return tileCursor.height;
        }

        readonly property point light: (card.pointerIn && card.pointerSeen)
                                       ? Qt.point(card.px, card.py) : cursorCentre()

        function pointAt(hit) {
            const p = hit.mapToItem(card, hit.mouseX, hit.mouseY);
            card.px = p.x;
            card.py = p.y;
            card.pointerSeen = true;
        }

        property bool ready: false

        anchors.centerIn: parent
        width: Math.max(248 * root.s, Math.min(maxW, naturalW))
        height: col.implicitHeight + 2 * pad
        radius: 16 * root.s

        color: "transparent"
        gradient: Flags.glass ? null : card.panel

        LiquidGlass {
            id: glassBg
            anchors.fill: parent
            radius: card.radius
            style: "clear"
            legacyOpacity: 1
            accent: 0.09
            veil: 0.08
            borderColor: Theme.border
            visible: Flags.glass
            z: 0
        }

        border.width: 1
        border.color: Theme.border
        scale: root.active ? 1 : 0.96

        Behavior on scale {
            NumberAnimation {
                duration: Motion.fast
                easing.type: Easing.OutCubic
            }
        }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theme.shadow
            shadowBlur: 0.8
            shadowVerticalOffset: 6 * root.s
        }

        HoverHandler {
            id: cardHover

            onHoveredChanged: {
                card.pointerIn = cardHover.hovered;
                if (!cardHover.hovered)
                    card.pointerSeen = false;
            }
        }

        property real twinkle: 1

        SequentialAnimation on twinkle {
            running: root.active
            loops: Animation.Infinite
            NumberAnimation { from: 1.0; to: 0.62; duration: 2600; easing.type: Easing.InOutSine }
            NumberAnimation { from: 0.62; to: 1.0; duration: 2600; easing.type: Easing.InOutSine }
        }

        Item {
            id: paper

            anchors.fill: parent
            clip: true
            visible: !Flags.glass

            Rectangle {
                width: parent.width - 30 * root.s
                height: 1
                y: 0.5
                anchors.horizontalCenter: parent.horizontalCenter
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.5; color: Qt.alpha(Theme.cream, 0.16) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            Repeater {
                model: 4

                Item {
                    required property int index

                    readonly property real mark: 11 * root.s
                    readonly property real arm: 9 * root.s
                    readonly property bool isRight: (index % 2) === 1
                    readonly property bool isLow: index > 1

                    x: isRight ? card.width - mark : mark
                    y: isLow ? card.height - mark : mark

                    Rectangle {
                        width: arm
                        height: 1
                        radius: 0.5
                        x: isRight ? -width : 0
                        y: isLow ? -height : 0
                        color: Qt.alpha(Theme.vermLit, 0.30)
                    }

                    Rectangle {
                        width: 1
                        height: arm
                        radius: 0.5
                        x: isRight ? -width : 0
                        y: isLow ? -height : 0
                        color: Qt.alpha(Theme.vermLit, 0.30)
                    }
                }
            }

            Repeater {
                model: card.gridCols * card.gridRows

                Rectangle {
                    id: dot

                    required property int index

                    readonly property real gx: card.pad + (dot.index % card.gridCols) * card.gridStep
                    readonly property real gy: card.pad + Math.floor(dot.index / card.gridCols) * card.gridStep

                    x: dot.gx - width / 2
                    y: dot.gy - height / 2
                    width: 1.7 * root.s
                    height: width
                    radius: width / 2
                    color: Theme.vermLit
                    opacity: {
                        const dx = dot.gx - card.light.x;
                        const dy = dot.gy - card.light.y;
                        const d = Math.sqrt(dx * dx + dy * dy);
                        const t = Math.max(0, 1 - d / (96 * root.s));
                        return t * t * 0.34 * card.twinkle;
                    }
                }
            }

            Rectangle {
                id: sweep

                property real progress: 0

                y: 0
                width: card.width * 0.34
                height: paper.height
                x: -width + sweep.progress * (card.width + width)
                opacity: Math.sin(sweep.progress * Math.PI) * 0.9
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.5; color: Qt.alpha(Theme.cream, 0.06) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }
        }

        Column {
            id: col

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: card.pad
            spacing: 11 * root.s
            z: 2

            Text {
                id: header

                visible: Selector.title.length > 0
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Selector.title
                color: Theme.creamMenu
                font.family: Theme.font
                font.pixelSize: 12 * root.s
                font.weight: Font.DemiBold
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 1.4 * root.s
            }

            Item {
                visible: header.visible
                width: parent.width
                height: titleGlyph.height + 6 * root.s

                GlyphIcon {
                    id: titleGlyph

                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18 * root.s
                    height: width
                    name: "ukishima"
                    color: Theme.vermLit
                    stroke: 1.8
                }

                Rectangle {
                    anchors.left: titleGlyph.right
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 8 * root.s
                    height: 2 * root.s
                    radius: height / 2
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.5; color: Qt.alpha(Theme.vermLit, 0.7) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }
            }

            Item {
                id: tileStage

                width: parent.width
                height: tileRow.height

                function reveal() {
                    const max = Math.max(0, tileFlick.contentWidth - tileFlick.width);
                    if (max <= 0) {
                        tileFlick.contentX = 0;
                        return;
                    }
                    const x0 = Selector.index * (root.tileW + root.tileGap);
                    const x1 = x0 + root.tileW;
                    if (x0 < tileFlick.contentX || x1 > tileFlick.contentX + tileFlick.width)
                        tileFlick.contentX = Math.max(0, Math.min(x0 + root.tileW / 2 - tileFlick.width / 2, max));
                }

                Connections {
                    target: Selector
                    function onIndexChanged() { if (root.active) tileStage.reveal(); }
                }

                Flickable {
                    id: tileFlick

                    anchors.fill: parent
                    contentWidth: tileRow.width
                    contentHeight: height
                    clip: true
                    flickableDirection: Flickable.HorizontalFlick
                    boundsBehavior: Flickable.StopAtBounds

                    onWidthChanged: if (root.active && !card.ready) tileStage.reveal()
                    onContentWidthChanged: if (root.active && !card.ready) tileStage.reveal()

                    Rectangle {
                        id: tileCursor

                        readonly property var target: (Selector.index >= 0 && Selector.index < tileRep.count)
                                                      ? tileRep.itemAt(Selector.index) : null

                        visible: tileCursor.target !== null
                        x: tileCursor.target ? tileCursor.target.x : 0
                        y: tileCursor.target ? tileCursor.target.y : 0
                        width: tileCursor.target ? tileCursor.target.width : 0
                        height: tileCursor.target ? tileCursor.target.height : 0
                        radius: 13 * root.s
                        color: "transparent"

                        gradient: Gradient {
                            orientation: Gradient.Vertical
                            GradientStop { position: 0.0; color: Qt.alpha(Theme.vermLit, 0.20) }
                            GradientStop { position: 1.0; color: Qt.alpha(Theme.vermLit, 0.09) }
                        }

                        Behavior on x {
                            enabled: card.ready
                            NumberAnimation {
                                duration: Motion.pillFast
                                easing.type: Motion.pillEase
                            }
                        }
                        Behavior on width {
                            enabled: card.ready
                            NumberAnimation {
                                duration: Motion.pillFast
                                easing.type: Motion.pillEase
                            }
                        }
                    }

                    Grid {
                        id: tileRow

                        width: Math.max(root.tileRowW, tileStage.width)
                        columns: root.tileCols
                        columnSpacing: root.tileGap
                        rowSpacing: root.tileGap

                        Repeater {
                            id: tileRep

                            model: Selector.options

                            Rectangle {
                                id: tile

                                required property var modelData
                                required property int index

                                readonly property bool current: String(Selector.value) === String(tile.modelData.value)
                                readonly property bool lit: Selector.index === tile.index
                                readonly property bool hasIcon: tile.modelData.icon !== undefined && String(tile.modelData.icon).length > 0
                                readonly property color ink: tile.current ? Theme.vermLit
                                                           : (tile.lit ? Theme.cream : Theme.subtle)

                                width: root.tileW
                                height: card.tileH
                                radius: 13 * root.s
                                color: "transparent"
                                border.width: 0

                                Item {
                                    id: tileBody

                                    anchors.centerIn: parent
                                    width: tile.width - 18 * root.s
                                    height: (tile.hasIcon ? 46 * root.s + 11 * root.s : 0) + tileLabel.implicitHeight

                                    Rectangle {
                                        anchors.top: parent.top
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        visible: tile.hasIcon
                                        width: 46 * root.s
                                        height: width
                                        radius: 14 * root.s
                                        color: tile.lit ? Qt.alpha(Theme.cream, 0.10) : Theme.frameBg
                                        border.width: 1
                                        border.color: tile.lit ? Qt.alpha(Theme.vermLit, 0.30) : Theme.frameBorder

                                        GlyphIcon {
                                            anchors.centerIn: parent
                                            width: 26 * root.s
                                            height: width
                                            name: tile.hasIcon ? tile.modelData.icon : ""
                                            color: tile.ink
                                            stroke: 1.6
                                        }
                                    }

                                    Text {
                                        id: tileLabel

                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        horizontalAlignment: Text.AlignHCenter
                                        elide: Text.ElideRight
                                        text: tile.modelData.label
                                        color: tile.ink
                                        font.family: Theme.font
                                        font.pixelSize: (tile.hasIcon ? (root.gridMode ? 10.5 : 12.5) : 15) * root.s
                                        font.weight: tile.current ? Font.Bold : (tile.lit ? Font.DemiBold : Font.Medium)
                                    }
                                }

                                GlyphIcon {
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: 10 * root.s
                                    visible: tile.current
                                    width: 14 * root.s
                                    height: 14 * root.s
                                    name: "check"
                                    color: Theme.vermLit
                                    stroke: 2.2

                                    scale: root.active ? 1 : 0.55
                                    Behavior on scale { NumberAnimation { duration: Motion.pillFast; easing.type: Easing.OutBack } }
                                }

                                MouseArea {
                                    id: tileHit

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: {
                                        Selector.index = tile.index;
                                        card.pointAt(tileHit);
                                    }
                                    onPositionChanged: card.pointAt(tileHit)
                                    onClicked: Selector.pick(tile.modelData.value)
                                }

                                Rectangle {
                                    anchors.top: parent.top
                                    anchors.left: tile.width < 120 * root.s ? parent.left : tileBody.left
                                    anchors.right: tile.width < 120 * root.s ? parent.right : tileBody.right
                                    anchors.topMargin: 2 * root.s
                                    height: 1
                                    radius: 0.5
                                    opacity: tile.lit ? 0.35 : 0.18
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: "transparent" }
                                        GradientStop { position: 0.5; color: Qt.alpha(Theme.cream, 0.18) }
                                        GradientStop { position: 1.0; color: "transparent" }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        visible: tileCursor.target !== null
                        x: tileCursor.x - 3 * root.s
                        y: tileCursor.y - 3 * root.s
                        width: tileCursor.width + 6 * root.s
                        height: tileCursor.height + 6 * root.s
                        radius: 16 * root.s
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.alpha(Theme.vermLit, 0.26)
                    }
                }

                WheelScroller {
                    anchors.fill: parent
                    s: root.s
                    flick: tileFlick
                    horizontal: true
                }

                readonly property real scrollMax: Math.max(0, tileFlick.contentWidth - tileFlick.width)
                readonly property bool moreLeft: tileFlick.contentX > 0.5
                readonly property bool moreRight: tileFlick.contentX < scrollMax - 0.5

                function page(dir) {
                    const n = Selector.options.length;
                    if (n === 0)
                        return;
                    const step = Math.max(1, Math.floor((tileFlick.width + root.tileGap) / (root.tileW + root.tileGap)));
                    Selector.index = Math.max(0, Math.min(n - 1, Selector.index + dir * step));
                    reveal();
                }

                Rectangle {
                    visible: tileStage.moreLeft
                    x: -9 * root.s
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24 * root.s
                    height: width
                    radius: width / 2
                    color: Theme.frameBg
                    border.width: 1
                    border.color: Theme.frameBorder

                    GlyphIcon {
                        anchors.centerIn: parent
                        width: 13 * root.s
                        height: width
                        name: "chevron-left"
                        color: Theme.creamMenu
                        stroke: 2
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: tileStage.page(-1)
                    }
                }

                Rectangle {
                    visible: tileStage.moreRight
                    anchors.right: parent.right
                    anchors.rightMargin: -9 * root.s
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24 * root.s
                    height: width
                    radius: width / 2
                    color: Theme.frameBg
                    border.width: 1
                    border.color: Theme.frameBorder

                    GlyphIcon {
                        anchors.centerIn: parent
                        width: 13 * root.s
                        height: width
                        name: "chevron-right"
                        color: Theme.creamMenu
                        stroke: 2
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: tileStage.page(1)
                    }
                }
            }

            Item {
                width: parent.width
                height: hintRow.implicitHeight

                Row {
                    id: hintRow

                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 6 * root.s

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 26 * root.s
                        height: 19 * root.s
                        radius: 6 * root.s
                        color: Theme.frameBg
                        border.width: 1
                        border.color: Theme.frameBorder

                        Text {
                            anchors.centerIn: parent
                            text: "←→"
                            color: Theme.creamMenu
                            font.family: Theme.font
                            font.pixelSize: 9.5 * root.s
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "move"
                        color: Theme.faint
                        font.family: Theme.font
                        font.pixelSize: 9.5 * root.s
                        font.weight: Font.Medium
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 1.1 * root.s
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "·"
                        color: Theme.faint
                        font.pixelSize: 11 * root.s
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 24 * root.s
                        height: 19 * root.s
                        radius: 6 * root.s
                        color: Theme.frameBg
                        border.width: 1
                        border.color: Theme.frameBorder

                        GlyphIcon {
                            anchors.centerIn: parent
                            width: 12 * root.s
                            height: width
                            name: "return"
                            color: Theme.creamMenu
                            stroke: 1.7
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "pick"
                        color: Theme.faint
                        font.family: Theme.font
                        font.pixelSize: 9.5 * root.s
                        font.weight: Font.Medium
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 1.1 * root.s
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "·"
                        color: Theme.faint
                        font.family: Theme.font
                        font.pixelSize: 11 * root.s
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28 * root.s
                        height: 19 * root.s
                        radius: 6 * root.s
                        color: Theme.frameBg
                        border.width: 1
                        border.color: Theme.frameBorder

                        Text {
                            anchors.centerIn: parent
                            text: "esc"
                            color: Theme.creamMenu
                            font.family: Theme.font
                            font.pixelSize: 9.5 * root.s
                            font.weight: Font.DemiBold
                            font.capitalization: Font.AllUppercase
                            font.letterSpacing: 0.6 * root.s
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "close"
                        color: Theme.faint
                        font.family: Theme.font
                        font.pixelSize: 9.5 * root.s
                        font.weight: Font.Medium
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 1.1 * root.s
                    }
                }
            }
        }
    }

    NumberAnimation {
        id: sweepRun

        target: sweep
        property: "progress"
        from: 0
        to: 1
        duration: 600
        easing.type: Easing.OutCubic
    }

    Timer {
        id: readyTimer
        interval: 160
        onTriggered: card.ready = true
    }
}
