import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets

Rectangle {
    id: root

    property string variant: "default"
    property var host: null
    readonly property bool isSharpCapture: root.host ? (root.host.background === "capture" && root.host.blurMax <= 16) : false

    readonly property bool styled: root.variant !== "default"
    readonly property color ink: root.styled ? "#e4e2dc" : "#ffffff"
    readonly property color softInk: root.styled ? Qt.rgba(0.894, 0.886, 0.863, 0.55) : Qt.rgba(1, 1, 1, 0.7)
    readonly property color dimInk: root.styled ? Qt.rgba(0.894, 0.886, 0.863, 0.55) : Qt.rgba(1, 1, 1, 0.55)
    readonly property color accent: root.styled ? "#d1161c" : "#ffffff"
    readonly property color glyphGround: root.styled ? "#090909" : "#14181a"
    readonly property color artGround: root.styled ? Qt.rgba(0.894, 0.886, 0.863, 0.06) : Qt.rgba(1, 1, 1, 0.10)
    readonly property color hoverGround: root.styled ? Qt.rgba(0.894, 0.886, 0.863, 0.10) : Qt.rgba(1, 1, 1, 0.16)
    readonly property color cardFill: root.styled
        ? Qt.rgba(9 / 255, 9 / 255, 9 / 255, 0.66)
        : Qt.rgba(1, 1, 1, 0.14)
    readonly property int cardRadius: root.styled ? 0 : 19
    readonly property color cardBorder: root.isSharpCapture ? "transparent"
        : (root.styled ? Qt.rgba(0.894, 0.886, 0.863, 0.18) : Qt.rgba(1, 1, 1, 0.18))
    readonly property string cardFont: root.styled && root.variant !== "folio" ? "JetBrainsMono NF" : "Adwaita Sans"
    readonly property string titleFont: root.variant === "folio" ? "Noto Serif" : root.cardFont
    readonly property bool technicalRule: root.variant === "editorial" || root.variant === "spine" || root.variant === "folio"
    readonly property bool uppercase: root.styled && root.variant !== "folio"

    Rectangle {
        anchors.fill: parent
        visible: root.isSharpCapture
        color: Qt.rgba(0, 0, 0, 0.4)
        z: -1
    }

    readonly property var player: {
        const l = Mpris.players.values;
        var titled = null;
        for (var i = 0; i < l.length; i++) {
            var p = l[i];
            if (!p || !p.trackTitle || p.trackTitle.length === 0)
                continue;
            if (p.isPlaying)
                return p;
            if (titled === null)
                titled = p;
        }
        return titled;
    }
    readonly property bool hasPlayer: player !== null
    readonly property bool playing: hasPlayer && player.isPlaying
    readonly property bool canPrev: hasPlayer && player.canGoPrevious
    readonly property bool canNext: hasPlayer && player.canGoNext
    readonly property bool canToggle: hasPlayer && player.canTogglePlaying

    visible: root.host ? (root.host.showMedia && root.hasPlayer) : false

    readonly property string coverSource: {
        if (!hasPlayer)
            return "";
        if (player.trackArtUrl)
            return player.trackArtUrl;
        return appIconFor(player);
    }

    function appIconFor(p) {
        if (!p)
            return "";
        var id = (p.desktopEntry && p.desktopEntry.length > 0) ? p.desktopEntry : (p.identity || "");
        if (id.length === 0)
            return "";
        var apps = DesktopEntries.applications.values;
        var q = id.toLowerCase();
        for (var i = 0; i < apps.length; i++) {
            var e = apps[i];
            if (e && e.id && e.id.toLowerCase() === q && e.icon)
                return iconSourceFor(e.icon);
        }
        if (p.identity && p.identity.length > 0) {
            var identityWords = p.identity.toLowerCase().split(/[^a-z0-9]+/);
            for (var w = 0; w < identityWords.length; w++) {
                var word = identityWords[w];
                if (word.length < 3)
                    continue;
                for (var j = 0; j < apps.length; j++) {
                    var je = apps[j];
                    if (!je || !je.icon || !je.id)
                        continue;
                    var entryWords = je.id.toLowerCase().replace(/\.desktop$/, "").split(/[^a-z0-9]+/);
                    var nameWords = String(je.name || "").toLowerCase().split(/[^a-z0-9]+/);
                    var hit = false;
                    for (var k = 0; k < entryWords.length; k++)
                        if (entryWords[k] === word) { hit = true; break; }
                    if (!hit)
                        for (var m = 0; m < nameWords.length; m++)
                            if (nameWords[m] === word) { hit = true; break; }
                    if (hit)
                        return iconSourceFor(je.icon);
                }
            }
        }
        if (apps.length === 0)
            return "";
        return iconSourceFor(id.toLowerCase());
    }

    function iconSourceFor(name) {
        if (!name || name.length === 0)
            return "";
        if (Quickshell.hasThemeIcon(name))
            return Quickshell.iconPath(name, "application-x-executable");
        return "";
    }

    implicitWidth: 382
    implicitHeight: 64
    radius: root.cardRadius
    color: root.cardFill
    border.width: 1
    border.color: root.cardBorder

    component Glyph: Item {
        id: glyph

        property string d: ""
        property color tint: "#ffffff"
        property bool filled: true

        readonly property real u: Math.min(width, height) / 24

        Shape {
            anchors.centerIn: parent
            width: 24
            height: 24
            scale: glyph.u
            transformOrigin: Item.Center

            ShapePath {
                strokeWidth: glyph.filled ? 0 : 1.7
                strokeColor: glyph.filled ? "transparent" : glyph.tint
                fillColor: glyph.filled ? glyph.tint : "transparent"

                PathSvg {
                    path: glyph.d
                }
            }
        }
    }

    component Btn: Item {
        id: btn

        property string d: ""
        property string label: ""
        property bool allowed: true
        property bool seal: false

        signal clicked

        opacity: allowed ? 1 : 0.3

        Rectangle {
            anchors.fill: parent
            radius: root.styled ? 0 : width / 2
            visible: btn.seal || mouse.containsMouse
            color: btn.seal
                ? (root.styled
                    ? (mouse.containsMouse ? "#e23a3f" : root.accent)
                    : (mouse.containsMouse ? "#ffffff" : Qt.rgba(1, 1, 1, 0.92)))
                : (mouse.containsMouse ? root.hoverGround : "transparent")

            Behavior on color {
                ColorAnimation {
                    duration: 160
                }
            }
        }

        Glyph {
            anchors.centerIn: parent
            width: 24
            height: 24
            d: btn.d
            tint: btn.seal ? root.glyphGround : root.ink
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: btn.allowed ? Qt.PointingHandCursor : Qt.ArrowCursor
            enabled: btn.allowed
            onClicked: btn.clicked()
        }

        Accessible.role: Accessible.Button
        Accessible.name: btn.label
        Accessible.pressed: mouse.pressed
    }

    Rectangle {
        visible: root.styled
        width: root.technicalRule ? parent.width : 2
        height: root.technicalRule ? 1 : parent.height
        x: 0
        y: root.variant === "folio" ? parent.height - height : 0
        color: root.accent
        opacity: 0.9
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        Item {
            id: art

            width: 40
            height: 40

            ClippingRectangle {
                anchors.fill: parent
                radius: root.styled ? (root.variant === "folio" ? 2 : 0) : 10
                color: root.artGround

                Image {
                    id: cover

                    anchors.fill: parent
                    source: root.coverSource
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: status === Image.Ready ? 1 : 0
                }
            }

            Glyph {
                anchors.centerIn: parent
                width: 20
                height: 20
                d: "M9 18V5l12-2v13 M9 18a3 3 0 1 1-6 0 3 3 0 0 1 6 0z M21 16a3 3 0 1 1-6 0 3 3 0 0 1 6 0z"
                tint: root.dimInk
                filled: false
                visible: cover.status !== Image.Ready
            }
        }

        Item {
            width: 170
            height: 40

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                    width: 170
                    text: root.hasPlayer
                        ? (root.uppercase ? String(root.player.trackTitle).toUpperCase() : root.player.trackTitle)
                        : ""
                    color: root.ink
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    font.family: root.titleFont
                    font.pointSize: 11
                    font.weight: Font.Medium
                    font.letterSpacing: root.styled ? 0.6 : 0
                }

                Text {
                    width: 170
                    text: {
                        if (!root.hasPlayer)
                            return "";
                        const artist = root.player.trackArtists || root.player.trackArtist || "";
                        return root.uppercase ? String(artist).toUpperCase() : artist;
                    }
                    color: root.softInk
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    font.family: root.cardFont
                    font.pointSize: 9
                    font.letterSpacing: root.styled ? 0.5 : 0
                }
            }
        }

        Item {
            width: 120
            height: 40

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Btn {
                    width: 36
                    height: 36
                    d: "M18 5l-9 7 9 7z M6 5h2v14H6z"
                    label: "Previous track"
                    allowed: root.canPrev
                    onClicked: if (root.player) root.player.previous()
                }

                Btn {
                    width: 36
                    height: 36
                    d: root.playing ? "M8 5h3v14H8z M13 5h3v14h-3z" : "M7 5l12 7-12 7z"
                    label: root.playing ? "Pause" : "Play"
                    allowed: root.canToggle
                    seal: true
                    onClicked: if (root.player) root.player.togglePlaying()
                }

                Btn {
                    width: 36
                    height: 36
                    d: "M6 5l9 7-9 7z M16 5h2v14h-2z"
                    label: "Next track"
                    allowed: root.canNext
                    onClicked: if (root.player) root.player.next()
                }
            }
        }
    }
}
