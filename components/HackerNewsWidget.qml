pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

import "../Singletons"

Item {
    id: hn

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
    property var stories: []
    property bool loading: false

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
    readonly property real contentW: (glass ? 232 : material ? 228 : paper ? 232 : minimal ? 228 : retro ? 224 : 226) * s
    readonly property int maxItems: 4

    implicitWidth: pad + contentW + rightInset
    implicitHeight: pad + body.implicitHeight + bottomInset

    function refresh() {
        if (!hn.active || topProc.running || itemsProc.running)
            return;
        hn.loading = true;
        topProc.running = true;
    }

    onActiveChanged: {
        if (active) {
            refresh();
        } else {
            topProc.running = false;
            itemsProc.running = false;
            loading = false;
        }
    }
    Component.onCompleted: if (active) refresh()

    Timer {
        interval: 300000
        repeat: true
        running: hn.active
        onTriggered: hn.refresh()
    }

    Process {
        id: topProc
        command: ["curl", "-s", "--max-time", "8", "https://hacker-news.firebaseio.com/v0/topstories.json"]
        stdout: StdioCollector {
            onStreamFinished: {
                var ids = [];
                try {
                    var arr = JSON.parse(this.text);
                    if (Array.isArray(arr))
                        ids = arr.slice(0, hn.maxItems);
                } catch (e) {}
                if (ids.length === 0) {
                    hn.loading = false;
                    return;
                }
                var cmd = ["sh", "-c",
                    "for id in \"$@\"; do curl -s --max-time 6 \"https://hacker-news.firebaseio.com/v0/item/$id.json\"; printf \"\\n\"; done",
                    "_"];
                for (var i = 0; i < ids.length; i++)
                    cmd.push(String(ids[i]));
                itemsProc.command = cmd;
                itemsProc.running = true;
            }
        }
    }

    Process {
        id: itemsProc
        stdout: StdioCollector {
            onStreamFinished: {
                var out = [];
                var lines = this.text.split("\n");
                for (var i = 0; i < lines.length; i++) {
                    if (!lines[i].trim())
                        continue;
                    try {
                        var o = JSON.parse(lines[i]);
                        if (o && o.title)
                            out.push({
                                title: o.title,
                                score: o.score || 0,
                                url: o.url ? o.url : "https://news.ycombinator.com/item?id=" + (o.id || "")
                            });
                    } catch (e) {}
                }
                if (out.length > 0)
                    hn.stories = out;
                hn.loading = false;
            }
        }
    }

    WidgetBackdrop {
        anchors.fill: parent
        s: hn.s
        design: hn.design
        pal: hn.pal
    }

    Column {
        id: body

        x: hn.pad
        y: hn.pad
        width: hn.contentW
        spacing: hn.retro ? 6 * hn.s : 7 * hn.s

        Row {
            id: headRow

            visible: !hn.minimal
            spacing: 7 * hn.s

            Rectangle {
                visible: hn.glass
                anchors.verticalCenter: parent.verticalCenter
                width: 5 * hn.s
                height: 5 * hn.s
                radius: width / 2
                color: hn.mark
            }

            Rectangle {
                visible: hn.material || hn.paper || hn.brutal
                width: headBadge.implicitWidth + 14 * hn.s
                height: 18 * hn.s
                radius: hn.brutal ? 1 * hn.s : hn.paper ? 3 * hn.s : height / 2
                color: hn.strong

                Text {
                    id: headBadge
                    anchors.centerIn: parent
                    text: "HACKER NEWS"
                    color: hn.onStrong
                    font.family: Theme.font
                    font.pixelSize: 8 * hn.s
                    font.weight: Font.Bold
                    font.letterSpacing: 1.0 * hn.s
                }
            }

            Rectangle {
                visible: hn.retro
                anchors.verticalCenter: parent.verticalCenter
                width: 6 * hn.s
                height: 6 * hn.s
                radius: 1 * hn.s
                color: hn.mark
            }

            Text {
                visible: hn.glass || hn.retro
                anchors.verticalCenter: parent.verticalCenter
                text: hn.retro ? "HN  //  TOP STORIES" : "TOP STORIES"
                color: hn.sub
                font.family: hn.retro ? Theme.fontMono : Theme.font
                font.pixelSize: 9.5 * hn.s
                font.weight: Font.DemiBold
                font.letterSpacing: (hn.retro ? 0.6 : 1.5) * hn.s
            }
        }

        Column {
            width: parent.width
            spacing: hn.retro ? 2 * hn.s : hn.brutal ? 4 * hn.s : 3 * hn.s

            Repeater {
                model: hn.stories

                Item {
                    id: hrow

                    required property var modelData
                    required property int index

                    property bool hovered: false

                    width: parent.width
                    height: hn.retro ? 18 * hn.s : 21 * hn.s

                    Rectangle {
                        anchors.fill: parent
                        anchors.leftMargin: -4 * hn.s
                        anchors.rightMargin: -4 * hn.s
                        radius: 5 * hn.s
                        color: Qt.alpha(hn.mark, 0.1)
                        visible: hrow.hovered
                    }

                    Row {
                        anchors.fill: parent
                        spacing: 6 * hn.s

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16 * hn.s
                            text: (hrow.index + 1) + "."
                            color: hn.mark
                            font.family: hn.family
                            font.pixelSize: 9.5 * hn.s
                            font.weight: Font.DemiBold
                            font.features: { "tnum": 1 }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 16 * hn.s - 38 * hn.s - 12 * hn.s
                            text: hrow.modelData.title
                            elide: Text.ElideRight
                            color: hn.ink
                            font.family: hn.family
                            font.pixelSize: (hn.retro ? 9.5 : 10.5) * hn.s
                            font.weight: hn.brutal ? Font.Bold : Font.Medium
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 38 * hn.s
                            horizontalAlignment: Text.AlignRight
                            text: hrow.modelData.score + " pts"
                            color: hn.faint
                            font.family: hn.family
                            font.pixelSize: 8.5 * hn.s
                            font.weight: Font.Medium
                            font.features: { "tnum": 1 }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: hrow.hovered = true
                        onExited: hrow.hovered = false
                        onClicked: if (hrow.modelData.url) Quickshell.execDetached(["xdg-open", hrow.modelData.url])
                    }
                }
            }

            Text {
                visible: hn.stories.length === 0
                text: hn.loading ? "Loading stories..." : "No stories"
                color: hn.sub
                font.family: hn.family
                font.pixelSize: 10.5 * hn.s
                font.weight: Font.Medium
            }
        }
    }
}
