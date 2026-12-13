pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/utilities.js" as Tools

Singleton {
    id: root

    property string lastHex: ""
    property bool shotBusy: false
    property bool colorBusy: false
    readonly property bool busy: shotBusy || colorBusy

    property string picturesDir: Quickshell.env("XDG_PICTURES_DIR") || (Quickshell.env("HOME") + "/Pictures")
    readonly property string defaultDir: picturesDir.replace(/\/+$/, "") + "/Screenshots"
    readonly property string dir: Flags.shotDir.length > 0 ? Flags.shotDir : defaultDir

    Process {
        id: picturesProc
        command: ["xdg-user-dir", "PICTURES"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var d = this.text.trim().replace(/\/+$/, "");
                if (d.charAt(0) === "/")
                    root.picturesDir = d;
            }
        }
    }

    function notify(title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Ukishima", title, body]);
    }

    function startShot(kind, output) {
        if (busy)
            return;
        shotBusy = true;
        shotProc.kind = kind;
        shotProc.output = output;
        shotProc.running = true;
    }

    function region() {
        startShot("region", "");
    }

    function screen(output) {
        if (busy)
            return;
        pendingOutput = output;
        screenWait.restart();
    }

    property string pendingOutput: ""

    Timer {
        id: screenWait
        interval: Motion.pillMorph + 60
        repeat: false
        onTriggered: root.startShot("screen", root.pendingOutput)
    }

    function color() {
        if (busy)
            return;
        colorBusy = true;
        colorProc.running = true;
    }

    function pickFolder() {
        pickProc.command = ["sh", "-c",
            "d=\"$1\"; if command -v kdialog >/dev/null 2>&1; then kdialog --getexistingdirectory \"$d\"; else zenity --file-selection --directory --filename=\"$d/\"; fi",
            "_", root.dir];
        pickProc.running = true;
    }

    Process {
        id: pickProc
        stdout: StdioCollector {
            onStreamFinished: {
                var d = this.text.trim();
                if (d.length > 0)
                    Flags.shotDir = d;
            }
        }
    }

    Process {
        id: shotProc
        property string kind: "region"
        property string output: ""
        command: ["sh", "-c", Tools.shotScript(), "ukishima-shot", kind, Flags.shotDir, output]

        stdout: StdioCollector {
            onStreamFinished: {
                var path = this.text.trim();
                if (path.length > 0)
                    root.notify("Screenshot saved", path);
            }
        }

        onExited: function(code) {
            root.shotBusy = false;
            if (code !== 0 && code !== 130)
                root.notify("Screenshot failed", "grim, slurp or the output name is missing");
        }
    }

    Process {
        id: colorProc
        command: ["sh", "-c", Tools.colorScript()]

        stdout: StdioCollector {
            onStreamFinished: {
                var hex = Tools.normalizeHex(this.text);
                if (hex.length > 0) {
                    root.lastHex = hex;
                    root.notify("Colour copied", hex);
                }
            }
        }

        onExited: function(code) {
            root.colorBusy = false;
            if (code !== 0)
                root.notify("Colour pick failed", "grim, slurp or magick is missing");
        }
    }
}
