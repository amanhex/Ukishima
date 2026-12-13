import QtQuick
import Quickshell.Io
import "../Singletons"

Item {
    id: root

    property real s: 1
    signal activated()

    width: 14 * root.s
    height: 14 * root.s

    readonly property var distros: ({
        "arch": "arch",
        "debian": "debian",
        "fedora": "fedora",
        "ubuntu": "ubuntu",
        "nixos": "nixos",
        "gentoo": "gentoo"
    })

    readonly property string glyph: {
        var release = releaseFile.text() || "";
        var id = "", like = "";
        var line;
        for (var i = 0; i < release.length; ) {
            var eol = release.indexOf("\n", i);
            if (eol < 0) eol = release.length;
            line = release.substring(i, eol);
            if (line.indexOf("ID=") === 0) id = line.substring(3).replace(/["']/g, "");
            else if (line.indexOf("ID_LIKE=") === 0) like = line.substring(8).replace(/["']/g, "");
            i = eol + 1;
        }
        if (root.distros[id] !== undefined)
            return root.distros[id];
        var likes = like.split(/\s+/);
        for (var k = 0; k < likes.length; k++)
            if (root.distros[likes[k]] !== undefined)
                return root.distros[likes[k]];
        return "linux";
    }

    FileView {
        id: releaseFile
        path: "/etc/os-release"
        blockLoading: true
        watchChanges: false
        printErrors: false
    }

    GlyphIcon {
        anchors.fill: parent
        name: root.glyph
        color: area.containsMouse ? Theme.cream : Theme.dim
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -6 * root.s
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }

    Tooltip {
        s: root.s
        placement: "below"
        title: "Profile"
        show: area.containsMouse
    }
}