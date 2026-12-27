pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../Singletons"
import "media"

Item {
    id: root

    property real s: 1

    readonly property var loc: Qt.locale("en_US")
    readonly property date now: sysClock.date
    readonly property string timeFormat: (Flags.time12h ? "h:mm" : "HH:mm")
        + (Flags.clockSeconds ? ":ss" : "")
        + (Flags.time12h ? " AP" : "")
    readonly property string timeText: Qt.formatTime(root.now, root.timeFormat)
    readonly property string dayName: root.loc.toString(root.now, "dddd")
    readonly property string dateText: root.loc.toString(root.now, "d MMMM yyyy")
    readonly property string monoDate: root.loc.toString(root.now, "ddd dd MMM yyyy").toUpperCase()

    readonly property real clockHitX: clockSlot.hitRect.x
    readonly property real clockHitY: clockSlot.hitRect.y
    readonly property real clockHitW: clockSlot.visible ? clockSlot.hitRect.width : 0
    readonly property real clockHitH: clockSlot.visible ? clockSlot.hitRect.height : 0
    readonly property real calendarHitX: calendarSlot.hitRect.x
    readonly property real calendarHitY: calendarSlot.hitRect.y
    readonly property real calendarHitW: calendarSlot.visible ? calendarSlot.hitRect.width : 0
    readonly property real calendarHitH: calendarSlot.visible ? calendarSlot.hitRect.height : 0
    readonly property real weatherHitX: weatherSlot.hitRect.x
    readonly property real weatherHitY: weatherSlot.hitRect.y
    readonly property real weatherHitW: weatherSlot.visible ? weatherSlot.hitRect.width : 0
    readonly property real weatherHitH: weatherSlot.visible ? weatherSlot.hitRect.height : 0
    readonly property real mediaHitX: mediaSlot.hitRect.x
    readonly property real mediaHitY: mediaSlot.hitRect.y
    readonly property real mediaHitW: mediaSlot.visible ? mediaSlot.hitRect.width : 0
    readonly property real mediaHitH: mediaSlot.visible ? mediaSlot.hitRect.height : 0
    readonly property real batteryHitX: batterySlot.hitRect.x
    readonly property real batteryHitY: batterySlot.hitRect.y
    readonly property real batteryHitW: batterySlot.visible ? batterySlot.hitRect.width : 0
    readonly property real batteryHitH: batterySlot.visible ? batterySlot.hitRect.height : 0
    readonly property real systemHitX: systemSlot.hitRect.x
    readonly property real systemHitY: systemSlot.hitRect.y
    readonly property real systemHitW: systemSlot.visible ? systemSlot.hitRect.width : 0
    readonly property real systemHitH: systemSlot.visible ? systemSlot.hitRect.height : 0
    readonly property real forecastHitX: forecastSlot.hitRect.x
    readonly property real forecastHitY: forecastSlot.hitRect.y
    readonly property real forecastHitW: forecastSlot.visible ? forecastSlot.hitRect.width : 0
    readonly property real forecastHitH: forecastSlot.visible ? forecastSlot.hitRect.height : 0
    readonly property real uptimeHitX: uptimeSlot.hitRect.x
    readonly property real uptimeHitY: uptimeSlot.hitRect.y
    readonly property real uptimeHitW: uptimeSlot.visible ? uptimeSlot.hitRect.width : 0
    readonly property real uptimeHitH: uptimeSlot.visible ? uptimeSlot.hitRect.height : 0
    readonly property real agendaHitX: agendaSlot.hitRect.x
    readonly property real agendaHitY: agendaSlot.hitRect.y
    readonly property real agendaHitW: agendaSlot.visible ? agendaSlot.hitRect.width : 0
    readonly property real agendaHitH: agendaSlot.visible ? agendaSlot.hitRect.height : 0
    readonly property real notesHitX: notesSlot.hitRect.x
    readonly property real notesHitY: notesSlot.hitRect.y
    readonly property real notesHitW: notesSlot.visible ? notesSlot.hitRect.width : 0
    readonly property real notesHitH: notesSlot.visible ? notesSlot.hitRect.height : 0
    readonly property real thermalsHitX: thermalsSlot.hitRect.x
    readonly property real thermalsHitY: thermalsSlot.hitRect.y
    readonly property real thermalsHitW: thermalsSlot.visible ? thermalsSlot.hitRect.width : 0
    readonly property real thermalsHitH: thermalsSlot.visible ? thermalsSlot.hitRect.height : 0
    readonly property real storageHitX: storageSlot.hitRect.x
    readonly property real storageHitY: storageSlot.hitRect.y
    readonly property real storageHitW: storageSlot.visible ? storageSlot.hitRect.width : 0
    readonly property real storageHitH: storageSlot.visible ? storageSlot.hitRect.height : 0
    readonly property real hackerNewsHitX: hackerNewsSlot.hitRect.x
    readonly property real hackerNewsHitY: hackerNewsSlot.hitRect.y
    readonly property real hackerNewsHitW: hackerNewsSlot.visible ? hackerNewsSlot.hitRect.width : 0
    readonly property real hackerNewsHitH: hackerNewsSlot.visible ? hackerNewsSlot.hitRect.height : 0
    readonly property bool manipulating: clockSlot.manipulating || calendarSlot.manipulating
        || weatherSlot.manipulating || mediaSlot.manipulating
        || batterySlot.manipulating || systemSlot.manipulating
        || forecastSlot.manipulating || uptimeSlot.manipulating
        || agendaSlot.manipulating || notesSlot.manipulating
        || thermalsSlot.manipulating || storageSlot.manipulating
        || hackerNewsSlot.manipulating
    readonly property var widgetDesigns: ["minimal", "glass", "material", "paper", "retro", "brutal"]

    function alphaColor(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
    function cycleDesign(v) {
        var list = root.widgetDesigns;
        return list[(list.indexOf(root.normDesign(v)) + 1) % list.length];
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
    function inkOn(c) {
        return (0.299 * c.r + 0.587 * c.g + 0.114 * c.b) > 0.56 ? "#111111" : "#ffffff";
    }
    function isWidgetDark(mode) {
        return mode !== "light";
    }
    function toggleWidgetMode(mode) {
        return root.isWidgetDark(mode) ? "light" : "dark";
    }
    function paletteFor(mode) {
        var dark = mode !== "light";
        var cream = Qt.color(dark ? "#ececec" : "#2a241f");
        return {
            dark: dark,
            cream: cream,
            bright: Qt.color(dark ? "#ffffff" : "#1d1814"),
            subtle: Qt.color(dark ? "#a8a8a8" : "#5f574f"),
            faint: Qt.color(dark ? "#6a6a6a" : "#6f665e"),
            dim: Qt.color(dark ? "#8c8c8c" : "#6b635c"),
            cardTop: Qt.color(dark ? "#171717" : "#f6f2ec"),
            cardBot: Qt.color(dark ? "#0c0c0c" : "#ece6df"),
            tileBg: Qt.color(dark ? "#141414" : "#e9e3dc"),
            border: Qt.color(dark ? "#2b2b2b" : "#c9bfb3"),
            ghost: Qt.color(dark ? "#242424" : "#e3ddd5"),
            hair: Qt.alpha(cream, 0.13),
            iconDim: Qt.color(dark ? "#bdbdbd" : "#5a524b"),
            vermLit: Qt.color(dark ? "#e0563b" : "#c25028"),
            todayWarm: Qt.color(dark ? "#ffb38a" : "#b0491f")
        };
    }

    SystemClock {
        id: sysClock
        enabled: Flags.widgetsEnabled && !Flags.gameMode && (Flags.widgetClock || Flags.widgetCalendar)
        precision: Flags.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    component FloatingWidget: Item {
        id: fw

        property real viewS: 1
        property real viewW: 1
        property real viewH: 1
        property real posXf: 0.03
        property real posYf: 0.06
        property real scaleFlag: 1
        property Item content: null
        property Item host: null
        onContentChanged: if (content) content.z = 2

        signal moved(real nx, real ny)
        signal scaled(real sc)
        signal cycled()
        signal clicked()

        property rect hitRect: Qt.rect(0, 0, 0, 0)
        readonly property bool manipulating: dragArea.pressed || dragArea.dragging
            || resizeArea.pressed || resizeArea.resizing
        readonly property real zoom: resizeArea.resizing
            ? resizeArea.liveScale
            : Math.max(0.5, Math.min(2.5, scaleFlag || 1))
        readonly property real savedX: Math.max(0, Math.min(Math.max(0, viewW - width), posXf * viewW))
        readonly property real savedY: Math.max(0, Math.min(Math.max(0, viewH - height), posYf * viewH))

        Binding {
            target: fw
            property: "hitRect"
            value: Qt.rect(fw.x, fw.y, fw.width, fw.height)
            when: !fw.manipulating
            restoreMode: Binding.RestoreNone
        }

        x: resizeArea.resizing ? resizeArea.baseX
            : (dragArea.dragging ? dragArea.liveX : savedX)
        y: resizeArea.resizing ? resizeArea.baseY
            : (dragArea.dragging ? dragArea.liveY : savedY)
        width: content ? content.implicitWidth * zoom : 0
        height: content ? content.implicitHeight * zoom : 0

        MouseArea {
            id: dragArea

            anchors.fill: parent
            z: 1
            hoverEnabled: true
            preventStealing: true
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

            property bool dragging: false
            property real pressX: 0
            property real pressY: 0
            property real baseX: 0
            property real baseY: 0
            property real liveX: 0
            property real liveY: 0

            onPressed: (mouse) => {
                const p = mapToItem(fw.host, mouse.x, mouse.y);
                pressX = p.x;
                pressY = p.y;
                baseX = fw.savedX;
                baseY = fw.savedY;
                liveX = fw.savedX;
                liveY = fw.savedY;
                dragging = false;
            }

            onPositionChanged: (mouse) => {
                if (!pressed)
                    return;
                const p = mapToItem(fw.host, mouse.x, mouse.y);
                const dx = p.x - pressX;
                const dy = p.y - pressY;
                dragging = true;
                liveX = Math.max(0, Math.min(Math.max(0, fw.viewW - fw.width), baseX + dx));
                liveY = Math.max(0, Math.min(Math.max(0, fw.viewH - fw.height), baseY + dy));
            }

            onReleased: {
                if (dragging) {
                    if (fw.viewW > 0 && fw.viewH > 0)
                        fw.moved(liveX / fw.viewW, liveY / fw.viewH);
                } else {
                    fw.clicked();
                }
                dragging = false;
            }

            onCanceled: dragging = false
        }

        MouseArea {
            anchors.fill: parent
            z: 4
            acceptedButtons: Qt.RightButton
            onClicked: fw.cycled()
        }

        Item {
            id: resizeGrip

            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: 18 * fw.viewS
            height: 18 * fw.viewS
            z: 3

            Rectangle {
                anchors.centerIn: parent
                width: 11 * fw.viewS
                height: 1.5 * fw.viewS
                color: fw.content && fw.content.pal ? fw.content.pal.subtle : Theme.subtle
                rotation: -45
                opacity: resizeArea.containsMouse || resizeArea.pressed ? 0.9 : 0.45
            }

            MouseArea {
                id: resizeArea

                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: Qt.SizeFDiagCursor

                property bool resizing: false
                property real pressX: 0
                property real pressY: 0
                property real baseX: 0
                property real baseY: 0
                property real baseScale: 1
                property real baseW: 1
                property real baseH: 1
                property real liveScale: 1

                onPressed: (mouse) => {
                    const p = mapToItem(fw.host, mouse.x, mouse.y);
                    pressX = p.x;
                    pressY = p.y;
                    baseX = fw.savedX;
                    baseY = fw.savedY;
                    baseScale = fw.zoom;
                    baseW = Math.max(1, fw.width);
                    baseH = Math.max(1, fw.height);
                    liveScale = fw.zoom;
                    resizing = false;
                }

                onPositionChanged: (mouse) => {
                    if (!pressed)
                        return;
                    const p = mapToItem(fw.host, mouse.x, mouse.y);
                    const dx = p.x - pressX;
                    const dy = p.y - pressY;
                    const denom = baseW * baseW + baseH * baseH;
                    const maxW = baseScale * Math.max(1, fw.viewW - baseX) / baseW;
                    const maxH = baseScale * Math.max(1, fw.viewH - baseY) / baseH;
                    const maxScale = Math.max(0.5, Math.min(2.5, maxW, maxH));
                    resizing = true;
                    liveScale = Math.max(0.5, Math.min(maxScale, baseScale * (1 + (dx * baseW + dy * baseH) / denom)));
                }

                onReleased: {
                    if (resizing)
                        fw.scaled(liveScale);
                    resizing = false;
                }

                onCanceled: resizing = false
            }
        }
    }

    component ClockWidget: Item {
        id: clock

        property real s: 1
        property var pal: root.paletteFor("")
        property string design: "minimal"
        property date now: new Date()
        property string timeText: ""
        property string dayName: ""
        property string dateText: ""
        property string monoDate: ""

        readonly property string d: root.normDesign(design)
        readonly property bool glass: d === "glass"
        readonly property bool material: d === "material"
        readonly property bool paper: d === "paper"
        readonly property bool minimal: d === "minimal"
        readonly property bool retro: d === "retro"
        readonly property bool brutal: d === "brutal"
        readonly property bool minimalLight: minimal && !pal.dark
        readonly property color ink: brutal ? pal.cardBot : pal.cream
        readonly property color sub: brutal ? root.alphaColor(pal.cardBot, 0.88) : pal.subtle
        readonly property color faint: brutal ? root.alphaColor(pal.cardBot, 0.72) : pal.faint
        readonly property color line: brutal ? root.alphaColor(pal.cardBot, 0.40) : pal.hair
        readonly property color mark: pal.vermLit
        readonly property color strong: pal.vermLit
        readonly property color onStrong: (brutal || paper) ? root.inkOn(pal.vermLit) : pal.cardBot
        readonly property string family: retro ? Theme.fontMono : Theme.font
        readonly property string dayUpper: dayName.toUpperCase()
        readonly property real pad: glass ? 26 * s : material ? 24 * s : paper ? 22 * s : minimal ? (minimalLight ? 16 * s : 0) : retro ? 16 * s : 18 * s
        readonly property real rightInset: pad + (minimal ? (minimalLight ? 4 * s : 20 * s) : 0) + (brutal ? 5 * s : 0)
        readonly property real bottomInset: pad + (brutal ? 5 * s : 0)
        readonly property real timeSize: glass ? 72 * s : material ? 70 * s : paper ? 70 * s : minimal ? 78 * s : retro ? 56 * s : 76 * s
        readonly property real timeTracking: minimal ? -2 * s : glass ? -2.2 * s : material ? -2.4 * s : paper ? -2.2 * s : retro ? 0 : -1.6 * s
        readonly property int timeWeight: retro ? Font.Medium : minimal ? Font.Light : glass ? Font.Light : material ? Font.DemiBold : paper ? Font.DemiBold : Font.Black
        readonly property real contentW: Math.max(clock.minimal ? 0 : headRow.implicitWidth, timeRow.implicitWidth, footRow.implicitWidth)

        implicitWidth: pad + contentW + rightInset
        implicitHeight: pad + body.implicitHeight + bottomInset

        WidgetBackdrop {
            anchors.fill: parent
            s: clock.s
            design: clock.design
            pal: clock.pal
        }

        Column {
            id: body

            x: clock.pad
            y: clock.pad
            width: clock.contentW
            spacing: clock.retro ? 7 * clock.s : clock.glass ? 4 * clock.s : 6 * clock.s

            Row {
                id: headRow

                visible: !clock.minimal
                spacing: 8 * clock.s

                Rectangle {
                    visible: clock.glass || clock.minimal
                    anchors.verticalCenter: parent.verticalCenter
                    width: 5 * clock.s
                    height: 5 * clock.s
                    radius: width / 2
                    color: clock.mark
                }

                Rectangle {
                    visible: clock.retro
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6 * clock.s
                    height: 6 * clock.s
                    radius: 1 * clock.s
                    color: clock.mark
                }

                Rectangle {
                    visible: clock.material || clock.brutal || clock.paper
                    width: headBadge.implicitWidth + 16 * clock.s
                    height: 19 * clock.s
                    radius: clock.brutal ? 1 * clock.s : clock.paper ? 3 * clock.s : height / 2
                    color: clock.strong

                    Text {
                        id: headBadge
                        anchors.centerIn: parent
                        text: "LOCAL TIME"
                        color: clock.onStrong
                        font.family: Theme.font
                        font.pixelSize: 8.5 * clock.s
                        font.weight: Font.Bold
                        font.letterSpacing: 1.0 * clock.s
                    }
                }

                Text {
                    visible: clock.glass || clock.minimal || clock.retro
                    anchors.verticalCenter: parent.verticalCenter
                    text: clock.glass ? clock.dayUpper : "LOCAL TIME"
                    color: clock.sub
                    font.family: clock.retro ? Theme.fontMono : Theme.font
                    font.pixelSize: 9.5 * clock.s
                    font.weight: Font.DemiBold
                    font.letterSpacing: (clock.retro ? 1.2 : 1.6) * clock.s
                }
            }

            Row {
                id: timeRow

                spacing: 8 * clock.s

                Text {
                    text: clock.timeText
                    color: clock.ink
                    font.family: clock.family
                    font.pixelSize: clock.timeSize
                    font.weight: clock.timeWeight
                    font.letterSpacing: clock.timeTracking
                    font.features: { "tnum": 1 }
                }
            }

            Rectangle {
                visible: clock.glass
                width: parent.width
                height: 1
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.alpha(pal.vermLit, 0.7) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            Rectangle {
                visible: clock.material || clock.paper
                width: 26 * clock.s
                height: 3 * clock.s
                radius: height / 2
                color: clock.mark
            }

            Item {
                visible: clock.retro
                width: parent.width
                height: 1

                Rectangle {
                    anchors.fill: parent
                    color: clock.line
                }
                Rectangle {
                    width: 18 * clock.s
                    height: parent.height
                    color: clock.mark
                }
            }

            Rectangle {
                visible: clock.brutal
                width: parent.width
                height: 2 * clock.s
                color: clock.ink
                opacity: 0.85
            }

            Row {
                id: footRow

                spacing: 8 * clock.s

                Rectangle {
                    visible: clock.brutal
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6 * clock.s
                    height: 6 * clock.s
                    color: clock.mark
                }

                Text {
                    visible: clock.minimal || clock.brutal
                    anchors.verticalCenter: parent.verticalCenter
                    text: clock.dayUpper
                    color: clock.minimal ? pal.vermLit : clock.ink
                    font.family: Theme.font
                    font.pixelSize: (clock.minimal ? 10.5 : 10) * clock.s
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.5 * clock.s
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: clock.retro ? clock.dayUpper + "  /  " + clock.monoDate : clock.dateText
                    color: clock.minimal ? pal.subtle : clock.brutal ? clock.ink : clock.sub
                    font.family: clock.family
                    font.pixelSize: (clock.retro ? 9.5 : clock.brutal ? 11 : 11.5) * clock.s
                    font.weight: clock.retro ? Font.Normal : clock.brutal ? Font.Bold : Font.Medium
                    font.letterSpacing: (clock.retro ? 0.3 : 0.4) * clock.s
                }
            }
        }
    }

    component CalendarWidget: Item {
        id: cal

        property real s: 1
        property var pal: root.paletteFor("")
        property string design: "minimal"
        property date now: new Date()

        readonly property string d: root.normDesign(design)
        readonly property bool glass: d === "glass"
        readonly property bool material: d === "material"
        readonly property bool paper: d === "paper"
        readonly property bool minimal: d === "minimal"
        readonly property bool retro: d === "retro"
        readonly property bool brutal: d === "brutal"
        readonly property bool minimalLight: minimal && !pal.dark
        readonly property color ink: brutal ? pal.cardBot : pal.cream
        readonly property color sub: brutal ? root.alphaColor(pal.cardBot, 0.88) : pal.subtle
        readonly property color faint: brutal ? root.alphaColor(pal.cardBot, 0.72) : pal.faint
        readonly property color line: brutal ? root.alphaColor(pal.cardBot, 0.40) : pal.hair
        readonly property color mark: pal.vermLit
        readonly property color strong: pal.vermLit
        readonly property color onStrong: (brutal || paper) ? root.inkOn(pal.vermLit) : pal.cardBot
        readonly property var loc: Qt.locale("en_US")
        readonly property string family: retro ? Theme.fontMono : Theme.font
        readonly property int year: now.getFullYear()
        readonly property int month: now.getMonth()
        readonly property int offset: (new Date(year, month, 1).getDay() + 6) % 7
        readonly property int monthLen: new Date(year, month + 1, 0).getDate()
        readonly property int prevMonthLen: new Date(year, month, 0).getDate()
        readonly property int rowCount: Math.ceil((offset + monthLen) / 7)
        readonly property real gridW: (glass ? 250 : material ? 248 : paper ? 248 : minimal ? 266 : retro ? 246 : 244) * s
        readonly property real cellH: (glass ? 26 : material ? 26 : paper ? 26 : minimal ? 27 : retro ? 22 : 25) * s
        readonly property real pad: glass ? 24 * s : material ? 22 * s : paper ? 22 * s : minimal ? (minimalLight ? 16 * s : 0) : retro ? 14 * s : 16 * s
        readonly property real rightInset: pad + (minimal ? (minimalLight ? 4 * s : 20 * s) : 0) + (brutal ? 5 * s : 0)
        readonly property real bottomInset: pad + (brutal ? 5 * s : 0)
        readonly property string monthName: loc.standaloneMonthName(month, Locale.LongFormat)
        readonly property string monthMono: String(year) + "-" + String(month + 1).padStart(2, "0")

        implicitWidth: pad + gridW + rightInset
        implicitHeight: pad + body.implicitHeight + bottomInset

        function dayKey(day) {
            return year + "-" + String(month + 1).padStart(2, "0") + "-" + String(day).padStart(2, "0");
        }

        function hasEvent(day) {
            return Events.hasEvents(dayKey(day));
        }

        function isToday(day) {
            return day === now.getDate() && month === now.getMonth() && year === now.getFullYear();
        }

        WidgetBackdrop {
            anchors.fill: parent
            s: cal.s
            design: cal.design
            pal: cal.pal
        }

        Column {
            id: body

            x: cal.pad
            y: cal.pad
            width: cal.gridW
            spacing: 6 * cal.s

            Item {
                width: parent.width
                height: 24 * cal.s

                Row {
                    id: headRow

                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8 * cal.s

                    Rectangle {
                        visible: cal.material || cal.paper
                        width: 22 * cal.s
                        height: 22 * cal.s
                        radius: cal.paper ? 4 * cal.s : 7 * cal.s
                        color: cal.strong

                        GlyphIcon {
                            anchors.centerIn: parent
                            width: 12 * cal.s
                            height: 12 * cal.s
                            name: "grid"
                            color: cal.onStrong
                            stroke: 1.6
                        }
                    }

                    Text {
                        visible: cal.minimal && Flags.showGlyphs
                        anchors.verticalCenter: parent.verticalCenter
                        text: "暦"
                        color: pal.vermLit
                        font.family: Theme.fontJp
                        font.weight: Theme.fontJpWeight
                        font.pixelSize: 13 * cal.s
                    }

                    Rectangle {
                        visible: cal.glass
                        anchors.verticalCenter: parent.verticalCenter
                        width: 5 * cal.s
                        height: 5 * cal.s
                        radius: width / 2
                        color: cal.mark
                    }

                    Rectangle {
                        visible: cal.retro
                        anchors.verticalCenter: parent.verticalCenter
                        width: 6 * cal.s
                        height: 6 * cal.s
                        radius: 1 * cal.s
                        color: cal.mark
                    }

                    Rectangle {
                        visible: cal.brutal
                        width: brutalMonth.implicitWidth + 14 * cal.s
                        height: 20 * cal.s
                        radius: 1 * cal.s
                        color: cal.strong

                        Text {
                            id: brutalMonth
                            anchors.centerIn: parent
                            text: cal.monthName.toUpperCase()
                            color: cal.onStrong
                            font.family: Theme.font
                            font.pixelSize: 10 * cal.s
                            font.weight: Font.Bold
                            font.letterSpacing: 0.6 * cal.s
                        }
                    }

                    Text {
                        visible: !cal.brutal
                        anchors.verticalCenter: parent.verticalCenter
                        text: cal.monthName
                        color: cal.ink
                        font.family: cal.family
                        font.pixelSize: (cal.retro ? 13 : cal.minimal ? 14 : 15) * cal.s
                        font.weight: (cal.material || cal.paper) ? Font.Bold : Font.DemiBold
                        font.capitalization: (cal.minimal || cal.retro) ? Font.AllUppercase : Font.MixedCase
                        font.letterSpacing: cal.retro ? 1.0 * cal.s : cal.minimal ? 1.2 * cal.s : 0.3 * cal.s
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: cal.year
                    color: cal.brutal ? cal.ink : cal.faint
                    font.family: cal.retro ? Theme.fontMono : cal.family
                    font.pixelSize: (cal.retro ? 9.5 : cal.brutal ? 11.5 : 10.5) * cal.s
                    font.weight: cal.brutal ? Font.Bold : Font.Medium
                    font.letterSpacing: 0.8 * cal.s
                    font.features: { "tnum": 1 }
                }
            }

            Rectangle {
                width: parent.width
                height: cal.brutal ? 2 * cal.s : 1
                color: cal.brutal ? cal.ink : cal.retro ? cal.line : cal.line
                opacity: cal.brutal ? 0.85 : 1
            }

            Row {
                id: weekdays

                width: parent.width

                Repeater {
                    model: 7

                    Item {
                        required property int index

                        width: weekdays.width / 7
                        height: (cal.retro ? 15 : cal.minimal ? 16 : 17) * cal.s

                        Text {
                            anchors.centerIn: parent
                            text: cal.loc.standaloneDayName((index + 1) % 7, Locale.NarrowFormat)
                            color: cal.minimal ? (index >= 5 ? cal.faint : pal.dim) : (index >= 5 ? cal.faint : cal.sub)
                            font.family: cal.family
                            font.pixelSize: (cal.retro || cal.minimal ? 9 : 9.5) * cal.s
                            font.weight: Font.DemiBold
                            font.letterSpacing: (cal.minimal ? 0.4 : 0.5) * cal.s
                        }
                    }
                }
            }

            Grid {
                id: grid

                width: parent.width
                columns: 7
                rowSpacing: (cal.retro ? 0 : 1) * cal.s

                Repeater {
                    model: cal.rowCount * 7

                    Item {
                        id: cell

                        required property int index

                        readonly property int dayNum: index - cal.offset + 1
                        readonly property bool inMonth: dayNum >= 1 && dayNum <= cal.monthLen
                        readonly property bool current: inMonth && cal.isToday(dayNum)
                        readonly property bool weekend: index % 7 >= 5
                        readonly property bool marked: inMonth && cal.hasEvent(dayNum)
                        readonly property int shownDay: inMonth ? dayNum
                            : (dayNum < 1 ? cal.prevMonthLen + dayNum : dayNum - cal.monthLen)
                        readonly property bool solidDay: cal.material || cal.brutal || cal.paper || cal.retro

                        width: grid.width / 7
                        height: cal.cellH

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.min(parent.width - 4 * cal.s, 23 * cal.s)
                            height: 21 * cal.s
                            radius: cal.brutal || cal.retro || cal.paper ? 3 * cal.s : 999
                            visible: cell.current
                            color: cell.solidDay ? cal.strong
                                : cal.minimal ? Qt.alpha(pal.vermLit, 0.18)
                                : cal.glass ? Qt.alpha(pal.vermLit, 0.2) : "transparent"
                            border.width: cal.glass || cal.minimal ? Math.max(1, 1.1 * cal.s) : 0
                            border.color: cal.minimal ? Qt.alpha(pal.vermLit, 0.55) : cal.mark
                        }

                        Text {
                            anchors.centerIn: parent
                            text: cell.shownDay
                            color: !cell.inMonth ? (cal.minimal ? pal.ghost : cal.faint)
                                : cell.current ? (cell.solidDay ? cal.onStrong : cal.minimal ? pal.todayWarm : cal.ink)
                                : cell.weekend ? (cal.minimal ? pal.subtle : cal.sub) : cal.ink
                            opacity: cell.inMonth ? 1 : (cal.minimal ? 0.65 : cal.brutal ? 0.82 : 0.6)
                            font.family: cal.family
                            font.pixelSize: (cal.retro ? 10 : 11) * cal.s
                            font.weight: cell.current || cell.marked ? Font.DemiBold : Font.Normal
                            font.features: { "tnum": 1 }
                        }

                        Rectangle {
                            visible: cell.marked && !cell.current
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 1 * cal.s
                            width: (cal.brutal ? 4 : 3) * cal.s
                            height: width
                            radius: cal.brutal || cal.retro ? 0 : width / 2
                            color: cal.mark
                        }
                    }
                }
            }
        }
    }

    component WeatherWidget: Item {
        id: w

        property real s: 1
        property var pal: root.paletteFor("")
        property string design: "minimal"

        readonly property string d: root.normDesign(design)
        readonly property bool glass: d === "glass"
        readonly property bool material: d === "material"
        readonly property bool paper: d === "paper"
        readonly property bool minimal: d === "minimal"
        readonly property bool retro: d === "retro"
        readonly property bool brutal: d === "brutal"
        readonly property bool minimalLight: minimal && !pal.dark
        readonly property color ink: brutal ? pal.cardBot : pal.cream
        readonly property color sub: brutal ? root.alphaColor(pal.cardBot, 0.88) : pal.subtle
        readonly property color faint: brutal ? root.alphaColor(pal.cardBot, 0.72) : pal.faint
        readonly property color line: brutal ? root.alphaColor(pal.cardBot, 0.40) : pal.hair
        readonly property color track: brutal ? root.alphaColor(pal.cardBot, 0.22) : pal.hair
        readonly property color mark: pal.vermLit
        readonly property color strong: pal.vermLit
        readonly property color onStrong: (brutal || paper) ? root.inkOn(pal.vermLit) : pal.cardBot
        readonly property string family: retro ? Theme.fontMono : Theme.font
        readonly property real pad: glass ? 22 * s : material ? 20 * s : paper ? 20 * s : minimal ? (minimalLight ? 16 * s : 0) : retro ? 15 * s : 17 * s
        readonly property real rightInset: pad + (minimal ? (minimalLight ? 4 * s : 20 * s) : 0) + (brutal ? 5 * s : 0)
        readonly property real bottomInset: pad + (brutal ? 5 * s : 0)
        readonly property string tempText: Weather.ready ? Weather.tempNow + "°" : "--°"
        readonly property string condText: Weather.ready ? Weather.labelFor(Weather.codeNow) : "No data"
        readonly property string cityText: Weather.city.length > 0 ? Weather.city : "Local"
        readonly property string glyphName: Weather.ready ? Weather.glyphFor(Weather.codeNow, Weather.isDay) : "cloud"
        readonly property string humText: Weather.ready ? Weather.humidity + "%" : "--"
        readonly property real humFrac: Weather.ready ? Math.max(0, Math.min(1, Weather.humidity / 100)) : 0
        readonly property real tempSize: retro ? 36 * s : minimal ? 48 * s : brutal ? 48 * s : material ? 46 * s : paper ? 46 * s : 48 * s
        readonly property int tempWeight: retro ? Font.Medium : minimal || glass ? Font.Light : brutal ? Font.Black : Font.DemiBold
        readonly property real contentW: Math.max(w.minimal ? 0 : headRow.implicitWidth, mainRow.implicitWidth, w.retro ? footRow.implicitWidth : 0)

        implicitWidth: pad + contentW + rightInset
        implicitHeight: pad + body.implicitHeight + bottomInset

        WidgetBackdrop {
            anchors.fill: parent
            s: w.s
            design: w.design
            pal: w.pal
        }

        Column {
            id: body

            x: w.pad
            y: w.pad
            width: w.contentW
            spacing: (w.minimal ? 5 : 6) * w.s

            Row {
                id: headRow

                visible: !w.minimal
                spacing: 9 * w.s

                Rectangle {
                    visible: w.material || w.brutal || w.paper
                    width: 30 * w.s
                    height: 30 * w.s
                    radius: w.brutal ? 1 * w.s : w.paper ? 4 * w.s : 15 * w.s
                    color: w.strong

                    GlyphIcon {
                        anchors.centerIn: parent
                        width: 16 * w.s
                        height: 16 * w.s
                        name: w.glyphName
                        color: w.onStrong
                        stroke: 1.8
                    }
                }

                GlyphIcon {
                    visible: w.glass || w.minimal
                    anchors.verticalCenter: parent.verticalCenter
                    width: (w.minimal ? 30 : 18) * w.s
                    height: width
                    name: w.glyphName
                    color: w.mark
                    stroke: 1.7
                }

                Rectangle {
                    visible: w.retro
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6 * w.s
                    height: 6 * w.s
                    radius: 1 * w.s
                    color: w.mark
                }

                Column {
                    visible: !w.retro
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2 * w.s

                    Text {
                        text: w.condText.toUpperCase()
                        color: w.ink
                        font.family: Theme.font
                        font.pixelSize: (w.minimal ? 10 : 10.5) * w.s
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2 * w.s
                    }

                    Text {
                        text: w.cityText
                        color: w.sub
                        font.family: Theme.font
                        font.pixelSize: 10 * w.s
                        font.weight: Font.Medium
                    }
                }

                Text {
                    visible: w.retro
                    anchors.verticalCenter: parent.verticalCenter
                    text: "WEATHER  //  " + w.cityText.toUpperCase()
                    color: w.sub
                    font.family: Theme.fontMono
                    font.pixelSize: 9.5 * w.s
                    font.weight: Font.Medium
                    font.letterSpacing: 0.6 * w.s
                }
            }

            Row {
                id: mainRow

                spacing: 11 * w.s

                GlyphIcon {
                    visible: w.retro
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20 * w.s
                    height: 20 * w.s
                    name: w.glyphName
                    color: w.mark
                    stroke: 1.7
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: w.tempText
                    color: w.ink
                    font.family: w.family
                    font.pixelSize: w.tempSize
                    font.weight: w.tempWeight
                    font.letterSpacing: w.retro ? 0 : -1 * w.s
                    font.features: { "tnum": 1 }
                }

                Text {
                    visible: w.retro
                    anchors.verticalCenter: parent.verticalCenter
                    text: w.condText.toUpperCase()
                    color: w.sub
                    font.family: Theme.fontMono
                    font.pixelSize: 9.5 * w.s
                    font.letterSpacing: 0.5 * w.s
                }

                Column {
                    visible: !w.retro
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: (w.minimal ? 3 : 1) * w.s

                    Text {
                        text: w.minimal ? w.condText.toUpperCase() : w.humText
                        color: w.ink
                        font.family: Theme.font
                        font.pixelSize: (w.minimal ? 10.5 : (w.material || w.paper ? 14 : 13)) * w.s
                        font.weight: Font.DemiBold
                        font.letterSpacing: (w.minimal ? 1.1 : 0) * w.s
                        font.features: { "tnum": 1 }
                    }

                    Text {
                        text: w.minimal
                            ? w.cityText + (Weather.ready ? "  ·  " + w.humText : "")
                            : "HUMIDITY"
                        color: w.minimal ? pal.subtle : w.faint
                        font.family: Theme.font
                        font.pixelSize: (w.minimal ? 10.5 : 7.5) * w.s
                        font.weight: w.minimal ? Font.Medium : Font.DemiBold
                        font.letterSpacing: (w.minimal ? 0 : 1.0) * w.s
                    }
                }
            }

            Row {
                id: footRow

                visible: w.retro
                spacing: 7 * w.s

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "RH"
                    color: w.sub
                    font.family: Theme.fontMono
                    font.pixelSize: 9 * w.s
                }

                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 84 * w.s
                    height: 5 * w.s

                    Rectangle {
                        anchors.fill: parent
                        radius: 1 * w.s
                        color: w.track
                    }
                    Rectangle {
                        width: parent.width * w.humFrac
                        height: parent.height
                        radius: 1 * w.s
                        color: w.mark
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: w.humText
                    color: w.sub
                    font.family: Theme.fontMono
                    font.pixelSize: 9.5 * w.s
                    font.features: { "tnum": 1 }
                }
            }
        }
    }

    component MediaWidget: Item {
        id: mw

        property real s: 1
        property var pal: root.paletteFor("")
        property string design: "minimal"
        property bool active: false
        property var player: Players.active
        property real positionSec: 0

        readonly property string d: root.normDesign(design)
        readonly property bool glass: d === "glass"
        readonly property bool material: d === "material"
        readonly property bool paper: d === "paper"
        readonly property bool minimal: d === "minimal"
        readonly property bool retro: d === "retro"
        readonly property bool brutal: d === "brutal"
        readonly property bool minimalLight: minimal && !pal.dark
        readonly property color ink: brutal ? pal.cardBot : pal.cream
        readonly property color sub: brutal ? root.alphaColor(pal.cardBot, 0.88) : pal.subtle
        readonly property color faint: brutal ? root.alphaColor(pal.cardBot, 0.72) : pal.faint
        readonly property color line: brutal ? root.alphaColor(pal.cardBot, 0.40) : pal.hair
        readonly property color track: brutal ? root.alphaColor(pal.cardBot, 0.22) : pal.hair
        readonly property color mark: pal.vermLit
        readonly property color strong: pal.vermLit
        readonly property color onStrong: (brutal || paper) ? root.inkOn(pal.vermLit) : pal.cardBot
        readonly property string family: retro ? Theme.fontMono : Theme.font
        readonly property real pad: glass ? 22 * s : material ? 20 * s : paper ? 20 * s : minimal ? (minimalLight ? 16 * s : 0) : retro ? 14 * s : 16 * s
        readonly property real rightInset: pad + (minimal ? (minimalLight ? 4 * s : 20 * s) : 0) + (brutal ? 5 * s : 0)
        readonly property real bottomInset: pad + (brutal ? 5 * s : 0)
        readonly property real artSize: (glass ? 58 : material ? 56 : paper ? 56 : minimal ? 54 : retro ? 46 : 50) * s
        readonly property real artBox: artSize + (brutal ? 3 * s : 0)
        readonly property real textW: (glass ? 154 : material ? 152 : paper ? 152 : minimal ? 158 : retro ? 150 : 148) * s
        readonly property real lengthSec: Players.lengthSec
        readonly property real frac: lengthSec > 0 ? Math.max(0, Math.min(1, positionSec / lengthSec)) : 0
        readonly property string coverSource: {
            if (!Players.has)
                return "";
            var u = Players.artUrl;
            if (u)
                return u.indexOf("file:") === 0 ? u + "#" + Players.trackKey : u;
            return Players.appIconFor(mw.player);
        }
        readonly property string sourceText: Players.serviceLabel.length > 0 ? Players.serviceLabel.toUpperCase() : "IDLE"
        readonly property real contentW: artBox + 12 * s + textW

        implicitWidth: pad + contentW + rightInset
        implicitHeight: pad + body.implicitHeight + bottomInset

        function fmtTime(sec) {
            var t = Math.max(0, Math.floor(sec));
            return Math.floor(t / 60) + ":" + String(t % 60).padStart(2, "0");
        }

        function tick() {
            positionSec = player ? player.position : 0;
        }

        onPlayerChanged: tick()

        onActiveChanged: if (active) tick()

        Timer {
            interval: 500
            repeat: true
            running: mw.active && !!mw.player && Players.playing
            onTriggered: mw.tick()
        }

        QtObject {
            id: artHost

            property real s: mw.s
            property bool everReady: false
            property string coverSource: mw.coverSource
            readonly property bool playing: Players.playing
            readonly property string trackNo: ""
            onCoverSourceChanged: if (coverSource.length === 0) everReady = false
        }

        WidgetBackdrop {
            anchors.fill: parent
            s: mw.s
            design: mw.design
            pal: mw.pal
        }

        Column {
            id: body

            x: mw.pad
            y: mw.pad
            width: mw.contentW
            spacing: (mw.minimal ? 6 : 9) * mw.s

            Row {
                id: headRow

                visible: !mw.minimal
                spacing: 7 * mw.s

                Rectangle {
                    visible: mw.material || mw.brutal || mw.paper
                    width: nowBadge.implicitWidth + 14 * mw.s
                    height: 18 * mw.s
                    radius: mw.brutal ? 1 * mw.s : mw.paper ? 3 * mw.s : height / 2
                    color: mw.strong

                    Text {
                        id: nowBadge
                        anchors.centerIn: parent
                        text: "NOW PLAYING"
                        color: mw.onStrong
                        font.family: Theme.font
                        font.pixelSize: 8 * mw.s
                        font.weight: Font.Bold
                        font.letterSpacing: 1.0 * mw.s
                    }
                }

                Rectangle {
                    visible: mw.glass
                    anchors.verticalCenter: parent.verticalCenter
                    width: 5 * mw.s
                    height: 5 * mw.s
                    radius: width / 2
                    color: mw.mark
                }

                Rectangle {
                    visible: mw.retro
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6 * mw.s
                    height: 6 * mw.s
                    radius: 1 * mw.s
                    color: mw.mark
                }

                GlyphIcon {
                    visible: mw.minimal
                    anchors.verticalCenter: parent.verticalCenter
                    width: 11 * mw.s
                    height: 11 * mw.s
                    name: "music"
                    color: mw.mark
                    stroke: 1.8
                }

                Text {
                    visible: mw.glass || mw.minimal
                    anchors.verticalCenter: parent.verticalCenter
                    text: "NOW PLAYING"
                    color: mw.sub
                    font.family: Theme.font
                    font.pixelSize: 9 * mw.s
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.4 * mw.s
                }

                Text {
                    visible: mw.retro
                    anchors.verticalCenter: parent.verticalCenter
                    text: "NOW PLAYING  //  " + mw.sourceText
                    color: mw.sub
                    font.family: Theme.fontMono
                    font.pixelSize: 9 * mw.s
                    font.weight: Font.Medium
                    font.letterSpacing: 0.5 * mw.s
                }
            }

            Row {
                id: mainRow

                spacing: 12 * mw.s

                Item {
                    id: artWrap

                    anchors.verticalCenter: parent.verticalCenter
                    width: mw.artBox
                    height: mw.artBox

                    Rectangle {
                        visible: mw.brutal
                        x: 3 * mw.s
                        y: 3 * mw.s
                        width: mw.artSize
                        height: mw.artSize
                        color: pal.vermLit
                    }

                    MediaArt {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        width: mw.artSize
                        height: mw.artSize
                        host: artHost
                        lineColor: mw.brutal ? pal.cardBot : mw.retro ? pal.vermLit : pal.border
                        tileColor: mw.pal.tileBg
                        iconColor: mw.pal.iconDim
                        accentColor: mw.pal.vermLit
                    }

                    Rectangle {
                        visible: mw.brutal || mw.retro
                        anchors.left: parent.left
                        anchors.top: parent.top
                        width: mw.artSize
                        height: mw.artSize
                        color: "transparent"
                        border.width: mw.brutal ? Math.max(1.5, 2 * mw.s) : 1
                        border.color: mw.brutal ? pal.cardBot : pal.vermLit
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: mw.textW
                    spacing: 4 * mw.s

                    Item {
                        width: parent.width
                        height: Math.max(titleText.implicitHeight, 14 * mw.s)

                        Text {
                            id: titleText

                            anchors.left: parent.left
                            anchors.right: indicator.left
                            anchors.rightMargin: 6 * mw.s
                            anchors.verticalCenter: parent.verticalCenter
                            text: Players.has ? Players.title : "Nothing playing"
                            elide: Text.ElideRight
                            color: Players.has ? mw.ink : mw.sub
                            font.family: mw.family
                            font.pixelSize: (mw.retro || mw.minimal ? 12.5 : (mw.brutal || mw.paper ? 13.5 : 13)) * mw.s
                            font.weight: mw.minimal ? Font.DemiBold : Font.Bold
                        }

                        Item {
                            id: indicator

                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: 14 * mw.s
                            height: 14 * mw.s
                            visible: Players.has

                            GlyphIcon {
                                anchors.centerIn: parent
                                width: 11 * mw.s
                                height: 11 * mw.s
                                name: Players.playing ? "pause" : "play"
                                color: mw.mark
                                stroke: 1.8
                            }

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -5 * mw.s
                                enabled: Players.has && Players.active !== null && Players.active.canTogglePlaying
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: if (Players.active && Players.active.canTogglePlaying) Players.active.togglePlaying()
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        text: Players.has
                            ? (Players.artist.length > 0 ? Players.artist : Players.serviceLabel)
                            : "No media source"
                        elide: Text.ElideRight
                        color: mw.sub
                        font.family: mw.family
                        font.pixelSize: (mw.retro ? 10 : 10.5) * mw.s
                        font.weight: Font.Medium
                    }

                    Item {
                        visible: !mw.retro
                        width: parent.width
                        height: mw.brutal ? 7 * mw.s : 3 * mw.s

                        Rectangle {
                            anchors.fill: parent
                            radius: mw.brutal ? 0 : height / 2
                            color: mw.track
                            border.width: mw.brutal ? 1 : 0
                            border.color: mw.ink
                        }

                        Rectangle {
                            width: parent.width * mw.frac
                            height: parent.height
                            radius: mw.brutal ? 0 : height / 2
                            color: mw.mark
                        }
                    }

                    Item {
                        visible: mw.retro
                        width: parent.width
                        height: 5 * mw.s

                        Rectangle {
                            anchors.fill: parent
                            radius: 1 * mw.s
                            color: mw.track
                        }

                        Rectangle {
                            width: parent.width * mw.frac
                            height: parent.height
                            radius: 1 * mw.s
                            color: mw.mark
                        }
                    }

                    Item {
                        visible: mw.retro
                        width: parent.width
                        height: 12 * mw.s

                        Text {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: mw.fmtTime(mw.positionSec)
                            color: mw.faint
                            font.family: Theme.fontMono
                            font.pixelSize: 8.5 * mw.s
                            font.features: { "tnum": 1 }
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: mw.lengthSec > 0 ? mw.fmtTime(mw.lengthSec) : "--:--"
                            color: mw.faint
                            font.family: Theme.fontMono
                            font.pixelSize: 8.5 * mw.s
                            font.features: { "tnum": 1 }
                        }
                    }
                }
            }
        }
    }

    component BatteryWidget: Item {
        id: bw

        property real s: 1
        property var pal: root.paletteFor("")
        property string design: "minimal"

        readonly property string d: root.normDesign(design)
        readonly property bool glass: d === "glass"
        readonly property bool material: d === "material"
        readonly property bool paper: d === "paper"
        readonly property bool minimal: d === "minimal"
        readonly property bool retro: d === "retro"
        readonly property bool brutal: d === "brutal"
        readonly property bool minimalLight: minimal && !pal.dark
        readonly property color ink: brutal ? pal.cardBot : pal.cream
        readonly property color sub: brutal ? root.alphaColor(pal.cardBot, 0.88) : pal.subtle
        readonly property color faint: brutal ? root.alphaColor(pal.cardBot, 0.72) : pal.faint
        readonly property color track: brutal ? root.alphaColor(pal.cardBot, 0.20) : pal.hair
        readonly property color mark: pal.vermLit
        readonly property color markText: pal.vermLit
        readonly property color strong: pal.vermLit
        readonly property color onStrong: (brutal || paper) ? root.inkOn(pal.vermLit) : pal.cardBot
        readonly property string family: retro ? Theme.fontMono : Theme.font
        readonly property real pad: glass ? 22 * s : material ? 20 * s : paper ? 20 * s : minimal ? (minimalLight ? 16 * s : 0) : retro ? 14 * s : 16 * s
        readonly property real rightInset: pad + (minimal ? (minimalLight ? 4 * s : 20 * s) : 0) + (brutal ? 5 * s : 0)
        readonly property real bottomInset: pad + (brutal ? 5 * s : 0)
        readonly property string pctText: Battery.pct + "%"
        readonly property string stateText: (Battery.charging ? "Charging" : Battery.stateLabel).toUpperCase()
        readonly property string timeText: Battery.hasTime ? Battery.timeStr : ""
        readonly property real frac: Math.max(0, Math.min(1, Battery.frac))
        readonly property real contentW: bw.minimal ? mainRow.implicitWidth : (glass ? 196 : material ? 178 : paper ? 182 : retro ? 196 : 184) * s

        implicitWidth: pad + contentW + rightInset
        implicitHeight: pad + body.implicitHeight + bottomInset

        WidgetBackdrop {
            anchors.fill: parent
            s: bw.s
            design: bw.design
            pal: bw.pal
        }

        Column {
            id: body

            x: bw.pad
            y: bw.pad
            width: bw.contentW
            spacing: (bw.minimal ? 6 : 7) * bw.s

            Row {
                id: headRow

                visible: !bw.minimal
                spacing: 7 * bw.s

                Rectangle {
                    visible: bw.glass || bw.minimal
                    anchors.verticalCenter: parent.verticalCenter
                    width: 5 * bw.s
                    height: 5 * bw.s
                    radius: width / 2
                    color: bw.mark
                }

                Rectangle {
                    visible: bw.retro
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6 * bw.s
                    height: 6 * bw.s
                    radius: 1 * bw.s
                    color: bw.mark
                }

                Rectangle {
                    visible: bw.material || bw.brutal || bw.paper
                    width: headBadge.implicitWidth + 14 * bw.s
                    height: 18 * bw.s
                    radius: bw.brutal ? 1 * bw.s : bw.paper ? 3 * bw.s : height / 2
                    color: bw.strong

                    Text {
                        id: headBadge
                        anchors.centerIn: parent
                        text: "POWER"
                        color: bw.onStrong
                        font.family: Theme.font
                        font.pixelSize: 8 * bw.s
                        font.weight: Font.Bold
                        font.letterSpacing: 1.0 * bw.s
                    }
                }

                Text {
                    visible: bw.glass || bw.minimal || bw.retro
                    anchors.verticalCenter: parent.verticalCenter
                    text: "POWER"
                    color: bw.sub
                    font.family: bw.retro ? Theme.fontMono : Theme.font
                    font.pixelSize: 9 * bw.s
                    font.weight: Font.DemiBold
                    font.letterSpacing: (bw.retro ? 1.1 : 1.5) * bw.s
                }
            }

            Row {
                id: mainRow

                spacing: (bw.minimal ? 11 : 10) * bw.s

                Item {
                    visible: bw.glass || bw.minimal
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44 * bw.s
                    height: 20 * bw.s

                    Rectangle {
                        x: 0
                        y: 0
                        width: 40 * bw.s
                        height: 19 * bw.s
                        radius: 5 * bw.s
                        color: "transparent"
                        border.width: Math.max(1, 1.5 * bw.s)
                        border.color: root.alphaColor(pal.cream, 0.8)
                    }

                    Rectangle {
                        x: 3 * bw.s
                        y: 3 * bw.s
                        width: 34 * bw.s * bw.frac
                        height: 13 * bw.s
                        radius: 2.5 * bw.s
                        color: bw.mark
                    }

                    Rectangle {
                        x: 41 * bw.s
                        y: 6 * bw.s
                        width: 3 * bw.s
                        height: 7 * bw.s
                        radius: 1.5 * bw.s
                        color: root.alphaColor(pal.cream, 0.8)
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: bw.pctText
                    color: bw.ink
                    font.family: bw.family
                    font.pixelSize: (bw.glass ? 34 : bw.material ? 40 : bw.paper ? 38 : bw.minimal ? 34 : bw.retro ? 36 : 42) * bw.s
                    font.weight: bw.glass || bw.paper ? Font.DemiBold : bw.material ? Font.Bold : bw.minimal ? Font.DemiBold : bw.retro ? Font.Medium : Font.Black
                    font.letterSpacing: bw.retro ? 0 : -1 * bw.s
                    font.features: { "tnum": 1 }
                }

                Column {
                    visible: bw.minimal
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2 * bw.s

                    Row {
                        spacing: 5 * bw.s

                        GlyphIcon {
                            visible: Battery.charging
                            anchors.verticalCenter: parent.verticalCenter
                            width: 10 * bw.s
                            height: 10 * bw.s
                            name: "bolt"
                            color: pal.vermLit
                            stroke: 1.7
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: bw.stateText
                            color: Battery.charging || Battery.low ? pal.vermLit : pal.subtle
                            font.family: Theme.font
                            font.pixelSize: 10 * bw.s
                            font.weight: Font.DemiBold
                            font.letterSpacing: 1.1 * bw.s
                        }
                    }

                    Text {
                        visible: bw.timeText.length > 0
                        text: bw.timeText
                        color: pal.faint
                        font.family: Theme.font
                        font.pixelSize: 10.5 * bw.s
                        font.weight: Font.Medium
                        font.features: { "tnum": 1 }
                    }
                }
            }

            Rectangle {
                visible: bw.material || bw.paper
                width: parent.width
                height: 6 * bw.s
                radius: height / 2
                color: bw.track

                Rectangle {
                    width: parent.width * bw.frac
                    height: parent.height
                    radius: height / 2
                    color: bw.mark
                }
            }

            Item {
                visible: bw.brutal
                width: parent.width
                height: 11 * bw.s

                Rectangle {
                    anchors.fill: parent
                    color: bw.track
                    border.width: Math.max(1, 1.5 * bw.s)
                    border.color: bw.ink
                }

                Rectangle {
                    x: 2 * bw.s
                    y: 2 * bw.s
                    width: Math.max(0, (parent.width - 4 * bw.s) * bw.frac)
                    height: parent.height - 4 * bw.s
                    color: bw.mark
                }
            }

            Item {
                visible: bw.retro
                width: parent.width
                height: 6 * bw.s

                Rectangle {
                    anchors.fill: parent
                    radius: 1 * bw.s
                    color: bw.track
                }

                Rectangle {
                    width: parent.width * bw.frac
                    height: parent.height
                    radius: 1 * bw.s
                    color: bw.mark
                }
            }

            Row {
                id: footRow

                visible: !bw.minimal
                spacing: 6 * bw.s

                GlyphIcon {
                    visible: Battery.charging && !bw.retro && !bw.brutal
                    anchors.verticalCenter: parent.verticalCenter
                    width: 10 * bw.s
                    height: 10 * bw.s
                    name: "bolt"
                    color: bw.markText
                    stroke: 1.8
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: bw.stateText
                    color: (Battery.charging || Battery.low) ? bw.markText : (bw.brutal ? bw.ink : bw.sub)
                    font.family: bw.family
                    font.pixelSize: (bw.retro ? 9 : 9.5) * bw.s
                    font.weight: Font.DemiBold
                    font.letterSpacing: (bw.retro ? 0.3 : 1.1) * bw.s
                }

                Text {
                    visible: bw.timeText.length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: bw.timeText.length > 0 ? (bw.retro ? "  //  " + bw.timeText : "· " + bw.timeText) : ""
                    color: bw.faint
                    font.family: bw.family
                    font.pixelSize: (bw.retro ? 9 : 10) * bw.s
                    font.weight: Font.Medium
                    font.features: { "tnum": 1 }
                }
            }
        }
    }

    component SystemWidget: Item {
        id: sy

        property real s: 1
        property var pal: root.paletteFor("")
        property string design: "minimal"

        readonly property string d: root.normDesign(design)
        readonly property bool glass: d === "glass"
        readonly property bool material: d === "material"
        readonly property bool paper: d === "paper"
        readonly property bool minimal: d === "minimal"
        readonly property bool retro: d === "retro"
        readonly property bool brutal: d === "brutal"
        readonly property bool minimalLight: minimal && !pal.dark
        readonly property color ink: brutal ? pal.cardBot : pal.cream
        readonly property color sub: brutal ? root.alphaColor(pal.cardBot, 0.88) : pal.subtle
        readonly property color faint: brutal ? root.alphaColor(pal.cardBot, 0.72) : pal.faint
        readonly property color track: brutal ? root.alphaColor(pal.cardBot, 0.20) : pal.hair
        readonly property color mark: pal.vermLit
        readonly property color strong: pal.vermLit
        readonly property color onStrong: (brutal || paper) ? root.inkOn(pal.vermLit) : pal.cardBot
        readonly property string family: retro ? Theme.fontMono : Theme.font
        readonly property real pad: glass ? 22 * s : material ? 20 * s : paper ? 20 * s : minimal ? (minimalLight ? 16 * s : 0) : retro ? 14 * s : 16 * s
        readonly property real rightInset: pad + (minimal ? (minimalLight ? 4 * s : 20 * s) : 0) + (brutal ? 5 * s : 0)
        readonly property real bottomInset: pad + (brutal ? 5 * s : 0)
        readonly property real netRate: Sysmon.netDown + Sysmon.netUp
        readonly property string netValue: (netRate >= 100 ? netRate.toFixed(0) : netRate.toFixed(1)) + " MB/s"
        readonly property real contentW: (material ? 188 : retro ? 196 : brutal ? 208 : paper ? 210 : glass ? 212 : minimal ? 220 : 204) * s
        readonly property real statLabelW: (sy.minimal ? 30 : 32) * s
        readonly property real statGap: 8 * s
        readonly property real statValueW: 62 * s
        readonly property real statBarW: Math.max(20 * s, contentW - statLabelW - 2 * statGap - statValueW)
        readonly property var metrics: [
            { key: "cpu", label: "CPU" },
            { key: "mem", label: "MEM" },
            { key: "gpu", label: "GPU" },
            { key: "net", label: "NET" }
        ]

        implicitWidth: pad + contentW + rightInset
        implicitHeight: pad + body.implicitHeight + bottomInset

        WidgetBackdrop {
            anchors.fill: parent
            s: sy.s
            design: sy.design
            pal: sy.pal
        }

        Column {
            id: body

            x: sy.pad
            y: sy.pad
            width: sy.contentW
            spacing: sy.material ? 9 * sy.s : (sy.brutal || sy.minimal) ? 6 * sy.s : 5 * sy.s

            Row {
                id: headRow

                visible: !sy.minimal
                spacing: 7 * sy.s

                Rectangle {
                    visible: sy.glass
                    anchors.verticalCenter: parent.verticalCenter
                    width: 5 * sy.s
                    height: 5 * sy.s
                    radius: width / 2
                    color: sy.mark
                }

                GlyphIcon {
                    visible: sy.minimal
                    anchors.verticalCenter: parent.verticalCenter
                    width: 13 * sy.s
                    height: 13 * sy.s
                    name: "monitor"
                    color: sy.mark
                    stroke: 1.7
                }

                Rectangle {
                    visible: sy.retro
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6 * sy.s
                    height: 6 * sy.s
                    radius: 1 * sy.s
                    color: sy.mark
                }

                Rectangle {
                    visible: sy.material || sy.brutal || sy.paper
                    width: headBadge.implicitWidth + 14 * sy.s
                    height: 18 * sy.s
                    radius: sy.brutal ? 1 * sy.s : sy.paper ? 3 * sy.s : height / 2
                    color: sy.strong

                    Text {
                        id: headBadge
                        anchors.centerIn: parent
                        text: "SYSTEM"
                        color: sy.onStrong
                        font.family: Theme.font
                        font.pixelSize: 8 * sy.s
                        font.weight: Font.Bold
                        font.letterSpacing: 1.0 * sy.s
                    }
                }

                Text {
                    visible: sy.glass || sy.minimal || sy.retro
                    anchors.verticalCenter: parent.verticalCenter
                    text: "SYSTEM"
                    color: sy.sub
                    font.family: sy.retro ? Theme.fontMono : Theme.font
                    font.pixelSize: 9 * sy.s
                    font.weight: Font.DemiBold
                    font.letterSpacing: (sy.retro ? 1.1 : 1.5) * sy.s
                }
            }

            Item {
                width: parent.width
                height: metricsCol.implicitHeight

                Column {
                    id: metricsCol

                    width: parent.width
                    spacing: sy.material ? 8 * sy.s : sy.brutal ? 5 * sy.s : sy.minimal ? 6 * sy.s : 4 * sy.s

                    Repeater {
                        model: sy.metrics

                        Item {
                            id: stat

                            required property var modelData

                            readonly property string key: modelData.key
                            readonly property bool gpu: key === "gpu"
                            readonly property real frac: key === "cpu" ? Sysmon.cpu / 100
                                : key === "mem" ? Sysmon.memPct / 100
                                : key === "gpu" ? Sysmon.gpu / 100
                                : Math.min(1, sy.netRate / 100)
                            readonly property string value: key === "cpu" ? Sysmon.cpu + "%"
                                : key === "mem" ? Sysmon.memPct + "%"
                                : key === "gpu" ? Sysmon.gpu + "%"
                                : sy.netValue

                            visible: !gpu || Sysmon.hasGpu
                            width: metricsCol.width
                            height: sy.material ? 27 * sy.s
                                : sy.brutal ? 20 * sy.s
                                : sy.retro ? 16 * sy.s : sy.minimal ? 15 * sy.s : 17 * sy.s

                            Item {
                                visible: sy.material
                                anchors.fill: parent

                                Text {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    text: stat.modelData.label
                                    color: sy.sub
                                    font.family: Theme.font
                                    font.pixelSize: 9 * sy.s
                                    font.weight: Font.Bold
                                    font.letterSpacing: 1.2 * sy.s
                                }

                                Text {
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    text: stat.value
                                    color: sy.ink
                                    font.family: Theme.font
                                    font.pixelSize: 10.5 * sy.s
                                    font.weight: Font.Bold
                                    font.features: { "tnum": 1 }
                                }

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    height: 5 * sy.s
                                    radius: height / 2
                                    color: sy.track

                                    Rectangle {
                                        width: parent.width * Math.max(0, Math.min(1, stat.frac))
                                        height: parent.height
                                        radius: height / 2
                                        color: sy.mark
                                    }
                                }
                            }

                            Item {
                                visible: !sy.material
                                anchors.fill: parent

                                Text {
                                    x: 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: stat.modelData.label
                                    color: sy.minimal ? sy.faint : sy.brutal ? sy.ink : sy.sub
                                    font.family: sy.retro ? Theme.fontMono : Theme.font
                                    font.pixelSize: 9.5 * sy.s
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: 1.0 * sy.s
                                }

                                Item {
                                    x: sy.statLabelW + sy.statGap
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: sy.statBarW
                                    height: sy.brutal ? 9 * sy.s : sy.retro ? 5 * sy.s : 4 * sy.s

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: (sy.brutal || sy.retro) ? (sy.retro ? 1 * sy.s : 0) : height / 2
                                        color: sy.track
                                        border.width: sy.brutal ? Math.max(1, 1.2 * sy.s) : 0
                                        border.color: sy.brutal ? sy.ink : "transparent"
                                    }

                                    Rectangle {
                                        x: sy.brutal ? 1.2 * sy.s : 0
                                        y: sy.brutal ? 1.2 * sy.s : 0
                                        width: sy.brutal
                                            ? Math.max(0, (parent.width - 2.4 * sy.s) * Math.max(0, Math.min(1, stat.frac)))
                                            : parent.width * Math.max(0, Math.min(1, stat.frac))
                                        height: sy.brutal ? parent.height - 2.4 * sy.s : parent.height
                                        radius: sy.brutal ? 0 : (sy.retro ? 1 * sy.s : height / 2)
                                        color: sy.mark
                                    }
                                }

                                Text {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: sy.statValueW
                                    horizontalAlignment: Text.AlignRight
                                    text: stat.value
                                    elide: Text.ElideRight
                                    color: sy.ink
                                    font.family: sy.retro ? Theme.fontMono : Theme.font
                                    font.pixelSize: (sy.brutal ? 11 : sy.retro ? 9.5 : 10) * sy.s
                                    font.weight: sy.brutal ? Font.Bold : Font.DemiBold
                                    font.features: { "tnum": 1 }
                                }
                            }
                        }
                    }
                }
            }
        }
    }


    FloatingWidget {
        id: clockSlot

        visible: Flags.widgetsEnabled && Flags.widgetClock
        viewS: root.s
        viewW: root.width
        viewH: root.height
        posXf: Flags.widgetClockX
        posYf: Flags.widgetClockY
        scaleFlag: Flags.widgetClockScale
        content: clockPart
        host: root

        onMoved: (nx, ny) => {
            Flags.widgetClockX = nx;
            Flags.widgetClockY = ny;
        }

        onScaled: (sc) => Flags.widgetClockScale = sc
        onCycled: Flags.styleWidgetClock = root.cycleDesign(Flags.styleWidgetClock)
        onClicked: Flags.widgetClockMode = root.toggleWidgetMode(Flags.widgetClockMode)

        ClockWidget {
            id: clockPart

            s: root.s
            scale: clockSlot.zoom
            transformOrigin: Item.TopLeft
            design: Flags.styleWidgetClock || "minimal"
            pal: root.paletteFor(Flags.widgetClockMode)
            now: root.now
            timeText: root.timeText
            dayName: root.dayName
            dateText: root.dateText
            monoDate: root.monoDate
        }
    }

    FloatingWidget {
        id: calendarSlot

        visible: Flags.widgetsEnabled && Flags.widgetCalendar
        viewS: root.s
        viewW: root.width
        viewH: root.height
        posXf: Flags.widgetCalendarX
        posYf: Flags.widgetCalendarY
        scaleFlag: Flags.widgetCalendarScale
        content: calendarPart
        host: root

        onMoved: (nx, ny) => {
            Flags.widgetCalendarX = nx;
            Flags.widgetCalendarY = ny;
        }

        onScaled: (sc) => Flags.widgetCalendarScale = sc
        onCycled: Flags.styleWidgetCalendar = root.cycleDesign(Flags.styleWidgetCalendar)
        onClicked: Flags.widgetCalendarMode = root.toggleWidgetMode(Flags.widgetCalendarMode)

        CalendarWidget {
            id: calendarPart

            s: root.s
            scale: calendarSlot.zoom
            transformOrigin: Item.TopLeft
            design: Flags.styleWidgetCalendar || "minimal"
            pal: root.paletteFor(Flags.widgetCalendarMode)
            now: root.now
        }
    }

    FloatingWidget {
        id: weatherSlot

        visible: Flags.widgetsEnabled && Flags.widgetWeather
        viewS: root.s
        viewW: root.width
        viewH: root.height
        posXf: Flags.widgetWeatherX
        posYf: Flags.widgetWeatherY
        scaleFlag: Flags.widgetWeatherScale
        content: weatherPart
        host: root

        onMoved: (nx, ny) => {
            Flags.widgetWeatherX = nx;
            Flags.widgetWeatherY = ny;
        }

        onScaled: (sc) => Flags.widgetWeatherScale = sc
        onCycled: Flags.styleWidgetWeather = root.cycleDesign(Flags.styleWidgetWeather)
        onClicked: Flags.widgetWeatherMode = root.toggleWidgetMode(Flags.widgetWeatherMode)

        WeatherWidget {
            id: weatherPart

            s: root.s
            scale: weatherSlot.zoom
            transformOrigin: Item.TopLeft
            design: Flags.styleWidgetWeather || "minimal"
            pal: root.paletteFor(Flags.widgetWeatherMode)
        }
    }

    FloatingWidget {
        id: mediaSlot

        visible: Flags.widgetsEnabled && Flags.widgetMedia
        viewS: root.s
        viewW: root.width
        viewH: root.height
        posXf: Flags.widgetMediaX
        posYf: Flags.widgetMediaY
        scaleFlag: Flags.widgetMediaScale
        content: mediaPart
        host: root

        onMoved: (nx, ny) => {
            Flags.widgetMediaX = nx;
            Flags.widgetMediaY = ny;
        }

        onScaled: (sc) => Flags.widgetMediaScale = sc
        onCycled: Flags.styleWidgetMedia = root.cycleDesign(Flags.styleWidgetMedia)
        onClicked: Flags.widgetMediaMode = root.toggleWidgetMode(Flags.widgetMediaMode)

        MediaWidget {
            id: mediaPart

            s: root.s
            scale: mediaSlot.zoom
            transformOrigin: Item.TopLeft
            design: Flags.styleWidgetMedia || "minimal"
            pal: root.paletteFor(Flags.widgetMediaMode)
            active: Flags.widgetsEnabled && Flags.widgetMedia && !Flags.gameMode
        }
    }

    FloatingWidget {
        id: batterySlot

        visible: Flags.widgetsEnabled && Flags.widgetBattery && Battery.present
        viewS: root.s
        viewW: root.width
        viewH: root.height
        posXf: Flags.widgetBatteryX
        posYf: Flags.widgetBatteryY
        scaleFlag: Flags.widgetBatteryScale
        content: batteryPart
        host: root

        onMoved: (nx, ny) => {
            Flags.widgetBatteryX = nx;
            Flags.widgetBatteryY = ny;
        }

        onScaled: (sc) => Flags.widgetBatteryScale = sc
        onCycled: Flags.styleWidgetBattery = root.cycleDesign(Flags.styleWidgetBattery)
        onClicked: Flags.widgetBatteryMode = root.toggleWidgetMode(Flags.widgetBatteryMode)

        BatteryWidget {
            id: batteryPart

            s: root.s
            scale: batterySlot.zoom
            transformOrigin: Item.TopLeft
            design: Flags.styleWidgetBattery || "minimal"
            pal: root.paletteFor(Flags.widgetBatteryMode)
        }
    }

    FloatingWidget {
        id: systemSlot

        visible: Flags.widgetsEnabled && Flags.widgetSystem
        viewS: root.s
        viewW: root.width
        viewH: root.height
        posXf: Flags.widgetSystemX
        posYf: Flags.widgetSystemY
        scaleFlag: Flags.widgetSystemScale
        content: systemPart
        host: root

        onMoved: (nx, ny) => {
            Flags.widgetSystemX = nx;
            Flags.widgetSystemY = ny;
        }

        onScaled: (sc) => Flags.widgetSystemScale = sc
        onCycled: Flags.styleWidgetSystem = root.cycleDesign(Flags.styleWidgetSystem)
        onClicked: Flags.widgetSystemMode = root.toggleWidgetMode(Flags.widgetSystemMode)

        SystemWidget {
            id: systemPart

            s: root.s
            scale: systemSlot.zoom
            transformOrigin: Item.TopLeft
            design: Flags.styleWidgetSystem || "minimal"
            pal: root.paletteFor(Flags.widgetSystemMode)
        }
    }

    FloatingWidget {
        id: forecastSlot

        visible: Flags.widgetsEnabled && Flags.widgetForecast
        viewS: root.s
        viewW: root.width
        viewH: root.height
        posXf: Flags.widgetForecastX
        posYf: Flags.widgetForecastY
        scaleFlag: Flags.widgetForecastScale
        content: forecastPart
        host: root

        onMoved: (nx, ny) => {
            Flags.widgetForecastX = nx;
            Flags.widgetForecastY = ny;
        }

        onScaled: (sc) => Flags.widgetForecastScale = sc
        onCycled: Flags.styleWidgetForecast = root.cycleDesign(Flags.styleWidgetForecast)
        onClicked: Flags.widgetForecastMode = root.toggleWidgetMode(Flags.widgetForecastMode)

        ForecastWidget {
            id: forecastPart

            s: root.s
            scale: forecastSlot.zoom
            transformOrigin: Item.TopLeft
            design: Flags.styleWidgetForecast || "minimal"
            pal: root.paletteFor(Flags.widgetForecastMode)
        }
    }

    FloatingWidget {
        id: uptimeSlot

        visible: Flags.widgetsEnabled && Flags.widgetUptime
        viewS: root.s
        viewW: root.width
        viewH: root.height
        posXf: Flags.widgetUptimeX
        posYf: Flags.widgetUptimeY
        scaleFlag: Flags.widgetUptimeScale
        content: uptimePart
        host: root

        onMoved: (nx, ny) => {
            Flags.widgetUptimeX = nx;
            Flags.widgetUptimeY = ny;
        }

        onScaled: (sc) => Flags.widgetUptimeScale = sc
        onCycled: Flags.styleWidgetUptime = root.cycleDesign(Flags.styleWidgetUptime)
        onClicked: Flags.widgetUptimeMode = root.toggleWidgetMode(Flags.widgetUptimeMode)

        UptimeWidget {
            id: uptimePart

            s: root.s
            scale: uptimeSlot.zoom
            transformOrigin: Item.TopLeft
            design: Flags.styleWidgetUptime || "minimal"
            pal: root.paletteFor(Flags.widgetUptimeMode)
            active: Flags.widgetsEnabled && Flags.widgetUptime && !Flags.gameMode
        }
    }

    FloatingWidget {
        id: agendaSlot

        visible: Flags.widgetsEnabled && Flags.widgetAgenda
        viewS: root.s
        viewW: root.width
        viewH: root.height
        posXf: Flags.widgetAgendaX
        posYf: Flags.widgetAgendaY
        scaleFlag: Flags.widgetAgendaScale
        content: agendaPart
        host: root

        onMoved: (nx, ny) => {
            Flags.widgetAgendaX = nx;
            Flags.widgetAgendaY = ny;
        }

        onScaled: (sc) => Flags.widgetAgendaScale = sc
        onCycled: Flags.styleWidgetAgenda = root.cycleDesign(Flags.styleWidgetAgenda)
        onClicked: Flags.widgetAgendaMode = root.toggleWidgetMode(Flags.widgetAgendaMode)

        AgendaWidget {
            id: agendaPart

            s: root.s
            scale: agendaSlot.zoom
            transformOrigin: Item.TopLeft
            design: Flags.styleWidgetAgenda || "minimal"
            pal: root.paletteFor(Flags.widgetAgendaMode)
            active: Flags.widgetsEnabled && Flags.widgetAgenda && !Flags.gameMode
        }
    }

    FloatingWidget {
        id: notesSlot

        visible: Flags.widgetsEnabled && Flags.widgetNotes
        viewS: root.s
        viewW: root.width
        viewH: root.height
        posXf: Flags.widgetNotesX
        posYf: Flags.widgetNotesY
        scaleFlag: Flags.widgetNotesScale
        content: notesPart
        host: root

        onMoved: (nx, ny) => {
            Flags.widgetNotesX = nx;
            Flags.widgetNotesY = ny;
        }

        onScaled: (sc) => Flags.widgetNotesScale = sc
        onCycled: Flags.styleWidgetNotes = root.cycleDesign(Flags.styleWidgetNotes)
        onClicked: Flags.widgetNotesMode = root.toggleWidgetMode(Flags.widgetNotesMode)

        NotesWidget {
            id: notesPart

            s: root.s
            scale: notesSlot.zoom
            transformOrigin: Item.TopLeft
            design: Flags.styleWidgetNotes || "minimal"
            pal: root.paletteFor(Flags.widgetNotesMode)
            active: Flags.widgetsEnabled && Flags.widgetNotes && !Flags.gameMode
        }
    }

    FloatingWidget {
        id: thermalsSlot

        visible: Flags.widgetsEnabled && Flags.widgetThermals
        viewS: root.s
        viewW: root.width
        viewH: root.height
        posXf: Flags.widgetThermalsX
        posYf: Flags.widgetThermalsY
        scaleFlag: Flags.widgetThermalsScale
        content: thermalsPart
        host: root

        onMoved: (nx, ny) => {
            Flags.widgetThermalsX = nx;
            Flags.widgetThermalsY = ny;
        }

        onScaled: (sc) => Flags.widgetThermalsScale = sc
        onCycled: Flags.styleWidgetThermals = root.cycleDesign(Flags.styleWidgetThermals)
        onClicked: Flags.widgetThermalsMode = root.toggleWidgetMode(Flags.widgetThermalsMode)

        ThermalsWidget {
            id: thermalsPart

            s: root.s
            scale: thermalsSlot.zoom
            transformOrigin: Item.TopLeft
            design: Flags.styleWidgetThermals || "minimal"
            pal: root.paletteFor(Flags.widgetThermalsMode)
        }
    }

    FloatingWidget {
        id: storageSlot

        visible: Flags.widgetsEnabled && Flags.widgetStorage
        viewS: root.s
        viewW: root.width
        viewH: root.height
        posXf: Flags.widgetStorageX
        posYf: Flags.widgetStorageY
        scaleFlag: Flags.widgetStorageScale
        content: storagePart
        host: root

        onMoved: (nx, ny) => {
            Flags.widgetStorageX = nx;
            Flags.widgetStorageY = ny;
        }

        onScaled: (sc) => Flags.widgetStorageScale = sc
        onCycled: Flags.styleWidgetStorage = root.cycleDesign(Flags.styleWidgetStorage)
        onClicked: Flags.widgetStorageMode = root.toggleWidgetMode(Flags.widgetStorageMode)

        StorageWidget {
            id: storagePart

            s: root.s
            scale: storageSlot.zoom
            transformOrigin: Item.TopLeft
            design: Flags.styleWidgetStorage || "minimal"
            pal: root.paletteFor(Flags.widgetStorageMode)
        }
    }

    FloatingWidget {
        id: hackerNewsSlot

        visible: Flags.widgetsEnabled && Flags.widgetHackerNews
        viewS: root.s
        viewW: root.width
        viewH: root.height
        posXf: Flags.widgetHackerNewsX
        posYf: Flags.widgetHackerNewsY
        scaleFlag: Flags.widgetHackerNewsScale
        content: hackerNewsPart
        host: root

        onMoved: (nx, ny) => {
            Flags.widgetHackerNewsX = nx;
            Flags.widgetHackerNewsY = ny;
        }

        onScaled: (sc) => Flags.widgetHackerNewsScale = sc
        onCycled: Flags.styleWidgetHackerNews = root.cycleDesign(Flags.styleWidgetHackerNews)
        onClicked: Flags.widgetHackerNewsMode = root.toggleWidgetMode(Flags.widgetHackerNewsMode)

        HackerNewsWidget {
            id: hackerNewsPart

            s: root.s
            scale: hackerNewsSlot.zoom
            transformOrigin: Item.TopLeft
            design: Flags.styleWidgetHackerNews || "minimal"
            pal: root.paletteFor(Flags.widgetHackerNewsMode)
            active: Flags.widgetsEnabled && Flags.widgetHackerNews && !Flags.gameMode
        }
    }
}
