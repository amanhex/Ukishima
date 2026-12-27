pragma ComponentBehavior: Bound

import QtQuick

import "../Singletons"

Item {
    id: ag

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
    property date nowDate: new Date()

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
    readonly property real contentW: (glass ? 208 : material ? 200 : paper ? 206 : minimal ? 204 : retro ? 196 : 202) * s
    readonly property var items: {
        if (!ag.active)
            return [];
        void Events.events;
        var out = [];
        var now = ag.nowDate;
        var nowMs = now.getTime();
        var y = now.getFullYear(), m = now.getMonth(), day = now.getDate();
        for (var off = 0; off < 14 && out.length < 4; off++) {
            var d = new Date(y, m, day + off);
            var evs = Events.forDate(ag.dayKeyOf(d));
            for (var i = 0; i < evs.length && out.length < 4; i++) {
                var e = evs[i];
                var label = ag.dayLabel(d, off);
                if (e.time && e.time.length > 0) {
                    var parts = String(e.time).split(":");
                    var at = new Date(d.getFullYear(), d.getMonth(), d.getDate(),
                        Number(parts[0]) || 0, Number(parts[1]) || 0).getTime();
                    if (at <= nowMs)
                        continue;
                    out.push({ day: label, time: String(e.time), text: e.text || "Event" });
                } else {
                    out.push({ day: label, time: "ALL DAY", text: e.text || "Event" });
                }
            }
        }
        return out;
    }

    implicitWidth: pad + contentW + rightInset
    implicitHeight: pad + body.implicitHeight + bottomInset

    function pad2(n) {
        return n < 10 ? "0" + n : "" + n;
    }
    function dayKeyOf(d) {
        return d.getFullYear() + "-" + ag.pad2(d.getMonth() + 1) + "-" + ag.pad2(d.getDate());
    }
    function dayLabel(d, offset) {
        if (offset === 0)
            return "TODAY";
        if (offset === 1)
            return "TOMORROW";
        var dn = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
        return dn[d.getDay()];
    }

    onActiveChanged: if (active) nowDate = new Date()

    Timer {
        interval: 30000
        repeat: true
        running: ag.active
        onTriggered: ag.nowDate = new Date()
    }

    WidgetBackdrop {
        anchors.fill: parent
        s: ag.s
        design: ag.design
        pal: ag.pal
    }

    Column {
        id: body

        x: ag.pad
        y: ag.pad
        width: ag.contentW
        spacing: ag.retro ? 6 * ag.s : 7 * ag.s

        Row {
            id: headRow

            visible: !ag.minimal
            spacing: 7 * ag.s

            Rectangle {
                visible: ag.glass
                anchors.verticalCenter: parent.verticalCenter
                width: 5 * ag.s
                height: 5 * ag.s
                radius: width / 2
                color: ag.mark
            }

            Rectangle {
                visible: ag.material || ag.paper || ag.brutal
                width: headBadge.implicitWidth + 14 * ag.s
                height: 18 * ag.s
                radius: ag.brutal ? 1 * ag.s : ag.paper ? 3 * ag.s : height / 2
                color: ag.strong

                Text {
                    id: headBadge
                    anchors.centerIn: parent
                    text: "AGENDA"
                    color: ag.onStrong
                    font.family: Theme.font
                    font.pixelSize: 8 * ag.s
                    font.weight: Font.Bold
                    font.letterSpacing: 1.0 * ag.s
                }
            }

            Rectangle {
                visible: ag.retro
                anchors.verticalCenter: parent.verticalCenter
                width: 6 * ag.s
                height: 6 * ag.s
                radius: 1 * ag.s
                color: ag.mark
            }

            Text {
                visible: ag.glass || ag.retro
                anchors.verticalCenter: parent.verticalCenter
                text: ag.retro ? "AGENDA  //  NEXT" : "UPCOMING"
                color: ag.sub
                font.family: ag.retro ? Theme.fontMono : Theme.font
                font.pixelSize: 9.5 * ag.s
                font.weight: Font.DemiBold
                font.letterSpacing: (ag.retro ? 0.6 : 1.5) * ag.s
            }
        }

        Column {
            width: parent.width
            spacing: ag.retro ? 2 * ag.s : ag.brutal ? 4 * ag.s : 3 * ag.s

            Repeater {
                model: ag.items

                Row {
                    id: arow

                    required property var modelData

                    width: parent.width
                    height: ag.retro ? 18 * ag.s : 21 * ag.s
                    spacing: 7 * ag.s

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 54 * ag.s
                        text: arow.modelData.day
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        color: ag.sub
                        font.family: ag.family
                        font.pixelSize: ag.retro ? 8 * ag.s : 8.5 * ag.s
                        font.weight: Font.DemiBold
                        font.letterSpacing: (ag.retro ? 0.3 : 0.8) * ag.s
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 50 * ag.s
                        text: arow.modelData.time
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        color: ag.faint
                        font.family: ag.family
                        font.pixelSize: 9.5 * ag.s
                        font.weight: Font.Medium
                        font.features: { "tnum": 1 }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 54 * ag.s - 50 * ag.s - 14 * ag.s
                        text: arow.modelData.text
                        elide: Text.ElideRight
                        color: ag.ink
                        font.family: ag.family
                        font.pixelSize: (ag.retro ? 9.5 : 10.5) * ag.s
                        font.weight: ag.brutal ? Font.Bold : Font.Medium
                    }
                }
            }

            Text {
                visible: ag.items.length === 0
                text: "No upcoming events"
                color: ag.sub
                font.family: ag.family
                font.pixelSize: 10.5 * ag.s
                font.weight: Font.Medium
            }
        }
    }
}
