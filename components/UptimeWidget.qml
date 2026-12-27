pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

import "../Singletons"
Item {
    id: up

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
    property real uptimeSec: 0
    property string hostName: ""
    property string kernel: ""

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
    readonly property color line: brutal ? alphaColor(pal.cardBot, 0.40) : pal.hair
    readonly property color mark: pal.vermLit
    readonly property color strong: pal.vermLit
    readonly property color onStrong: (brutal || paper) ? inkOn(pal.vermLit) : pal.cardBot
    readonly property string family: retro ? Theme.fontMono : Theme.font
    readonly property real pad: glass ? 22 * s : material ? 20 * s : paper ? 20 * s : minimal ? (minimalLight ? 16 * s : 0) : retro ? 14 * s : 16 * s
    readonly property real rightInset: pad + (minimal ? (minimalLight ? 4 * s : 20 * s) : 0) + (brutal ? 5 * s : 0)
    readonly property real bottomInset: pad + (brutal ? 5 * s : 0)
    readonly property real contentW: (glass ? 190 : material ? 176 : paper ? 184 : minimal ? 190 : retro ? 196 : 180) * s
    readonly property string hostText: hostName.length > 0 ? hostName.toUpperCase() : "LOCALHOST"
    readonly property string uptimeText: {
        var t = Math.floor(up.uptimeSec);
        var d = Math.floor(t / 86400);
        t -= d * 86400;
        var h = Math.floor(t / 3600);
        t -= h * 3600;
        var m = Math.floor(t / 60);
        if (d > 0)
            return d + "d " + h + "h";
        if (h > 0)
            return h + "h " + m + "m";
        return m + "m";
    }
    readonly property string footLine: kernel.length > 0 ? up.hostText + "  ·  " + kernel : up.hostText

    implicitWidth: pad + contentW + rightInset
    implicitHeight: pad + body.implicitHeight + bottomInset

    FileView {
        id: uptimeFile
        path: "file:///proc/uptime"
        printErrors: false
        onLoaded: {
            var v = parseFloat(uptimeFile.text().split(" ")[0]);
            if (!isNaN(v))
                up.uptimeSec = v;
        }
    }

    FileView {
        id: hostFile
        path: "file:///etc/hostname"
        printErrors: false
        onLoaded: up.hostName = hostFile.text().trim()
    }

    FileView {
        id: kernelFile
        path: "file:///proc/sys/kernel/osrelease"
        printErrors: false
        onLoaded: up.kernel = kernelFile.text().trim()
    }

    onActiveChanged: if (active) uptimeFile.reload()

    Timer {
        interval: 30000
        repeat: true
        running: up.active
        onTriggered: uptimeFile.reload()
    }

    WidgetBackdrop {
        anchors.fill: parent
        s: up.s
        design: up.design
        pal: up.pal
    }

    Column {
        id: body

        x: up.pad
        y: up.pad
        width: up.contentW
        spacing: up.retro ? 6 * up.s : 7 * up.s

        Row {
            id: headRow

            visible: !up.minimal
            spacing: 7 * up.s

            Rectangle {
                visible: up.glass
                anchors.verticalCenter: parent.verticalCenter
                width: 5 * up.s
                height: 5 * up.s
                radius: width / 2
                color: up.mark
            }

            Rectangle {
                visible: up.material || up.paper || up.brutal
                width: headBadge.implicitWidth + 14 * up.s
                height: 18 * up.s
                radius: up.brutal ? 1 * up.s : up.paper ? 3 * up.s : height / 2
                color: up.strong

                Text {
                    id: headBadge
                    anchors.centerIn: parent
                    text: "UPTIME"
                    color: up.onStrong
                    font.family: Theme.font
                    font.pixelSize: 8 * up.s
                    font.weight: Font.Bold
                    font.letterSpacing: 1.0 * up.s
                }
            }

            Rectangle {
                visible: up.retro
                anchors.verticalCenter: parent.verticalCenter
                width: 6 * up.s
                height: 6 * up.s
                radius: 1 * up.s
                color: up.mark
            }

            Text {
                visible: up.glass || up.retro
                anchors.verticalCenter: parent.verticalCenter
                text: up.retro ? "UPTIME  //  " + up.hostText : "SYSTEM UPTIME"
                color: up.sub
                font.family: up.retro ? Theme.fontMono : Theme.font
                font.pixelSize: 9.5 * up.s
                font.weight: Font.DemiBold
                font.letterSpacing: (up.retro ? 0.6 : 1.5) * up.s
            }
        }

        Text {
            text: up.uptimeText
            color: up.ink
            font.family: up.family
            font.pixelSize: (up.retro ? 30 : up.minimal ? 46 : up.brutal ? 38 : 40) * up.s
            font.weight: up.retro ? Font.Medium : up.minimal || up.glass ? Font.Light : up.brutal ? Font.Black : Font.DemiBold
            font.letterSpacing: up.retro ? 0 : -1 * up.s
            font.features: { "tnum": 1 }
        }

        Rectangle {
            visible: up.material || up.paper
            width: 24 * up.s
            height: 2.5 * up.s
            radius: height / 2
            color: up.mark
        }

        Text {
            width: parent.width
            text: up.footLine
            elide: Text.ElideRight
            color: up.minimal ? up.sub : up.faint
            font.family: up.family
            font.pixelSize: (up.retro ? 9 : 10) * up.s
            font.weight: Font.Medium
            font.letterSpacing: (up.retro ? 0.3 : 0.5) * up.s
        }
    }
}
