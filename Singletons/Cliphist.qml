pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/pins.js" as Pins

Singleton {
    id: root

    property var entries: []
    readonly property int count: entries.length
    property bool pending: false

    property bool surfaceOpen: false

    property bool dirty: true

    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/ukishima"
    readonly property string pinsFile: root.stateDir + "/clipboard-pins.json"
    readonly property string pinsDir: root.stateDir + "/clipboard-pins"

    property var pins: []

    function reloadPins() {
        var parsed = [];
        try {
            var t = pinFile.text();
            if (t && t.trim().length > 0)
                parsed = JSON.parse(t);
        } catch (e) {
            parsed = [];
        }
        root.pins = Pins.normalize(parsed);
    }

    function persistPins() {
        pinFile.setText(JSON.stringify(root.pins));
    }

    function togglePin(entry) {
        if (!entry)
            return;
        if (entry.isImage) {
            if (entry.pinned) {
                var pin = Pins.imageFor(root.pins, entry.srcId);
                root.pins = Pins.removeImage(root.pins, entry.srcId);
                root.persistPins();
                if (pin) {
                    rmPin.command = ["rm", "-f", "--", pin.file];
                    rmPin.running = true;
                }
            } else {
                root.pinImage(entry);
            }
            return;
        }
        var text = entry.pinned ? entry.pinText : entry.preview;
        root.pins = Pins.toggle(root.pins, text, 20);
        root.persistPins();
    }

    function pinImage(entry) {
        if (pinProc.running)
            return;
        pinProc.entry = entry;
        pinProc.command = ["sh", "-c",
            "dir=$1; id=$2; mkdir -p -- \"$dir\" || exit 1; "
            + "f=$(mktemp -- \"$dir/pin-$id-XXXXXX\") || exit 1; "
            + "if printf '%s' \"$id\" | cliphist decode > \"$f\"; then printf '%s' \"$f\"; "
            + "else rm -f -- \"$f\"; exit 1; fi",
            "ukishima-pin-image", root.pinsDir, String(entry.id)];
        pinProc.running = true;
    }

    function imageMime(label) {
        var ext = String(label || "").split(" ")[0].toLowerCase();
        if (ext === "jpg" || ext === "jpeg")
            return "image/jpeg";
        if (ext === "svg")
            return "image/svg+xml";
        return ext.length > 0 ? "image/" + ext : "";
    }

    function copyPin(entry) {
        if (entry && entry.isImage) {
            var mime = entry.mime || "";
            if (mime.length > 0)
                Quickshell.execDetached(["sh", "-c", "wl-copy -t \"$1\" < \"$2\"", "_", mime, entry.thumb]);
            else
                Quickshell.execDetached(["sh", "-c", "wl-copy < \"$1\"", "_", entry.thumb]);
            return;
        }
        var text = entry && entry.pinText !== undefined ? entry.pinText : entry;
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "_", String(text)]);
    }

    readonly property string thumbDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/ukishima/cliphist-thumbs/"
    readonly property string thumbScript: Config.hyprPath("scripts", "cliphist-thumbs.sh")

    function refresh() {
        dirty = false;
        if (thumbProc.running || listProc.running || delProc.running || delQueue.length) {
            pending = true;
            return;
        }
        thumbProc.running = true;
    }

    function copy(entry) {
        if (!/^\d+$/.test(String(entry.id)))
            return;
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "_", String(entry.id)]);
    }

    function wipe() {
        entries = [];
        wipeProc.running = true;
    }

    property var delQueue: []

    function remove(entry) {
        var id = String(entry.id);
        if (!/^\d+$/.test(id))
            return;
        var kept = [];
        for (var i = 0; i < entries.length; i++)
            if (entries[i].id !== id)
                kept.push(entries[i]);
        entries = kept;
        delQueue.push(id);
        pumpDeletes();
    }

    function pumpDeletes() {
        if (delProc.running || !delQueue.length)
            return;
        var id = delQueue.shift();
        delProc.command = ["sh", "-c", "printf '%s' \"$1\" | cliphist delete", "_", id];
        delProc.running = true;
    }

    Process {
        id: delProc
        onExited: {
            if (root.delQueue.length)
                root.pumpDeletes();
            else if (root.surfaceOpen)
                root.refresh();
            else
                root.dirty = true;
        }
    }

    Process {
        id: watchProc
        command: ["wl-paste", "--watch", "echo", "x"]
        running: true
        stdout: SplitParser {
            onRead: {
                if (root.surfaceOpen)
                    debounce.restart();
                else
                    root.dirty = true;
            }
        }
        onExited: respawn.restart()
    }

    Timer {
        id: respawn
        interval: 2000
        onTriggered: watchProc.running = true
    }

    Timer {
        id: debounce
        interval: 300
        onTriggered: if (root.surfaceOpen) root.refresh()
    }

    Process {
        id: wipeProc
        command: ["cliphist", "wipe"]
        onExited: {
            if (root.surfaceOpen)
                root.refresh();
            else
                root.dirty = true;
        }
    }

    Process {
        id: thumbProc
        command: ["sh", root.thumbScript]
        onExited: listProc.running = true
    }

    Process {
        id: listProc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.split("\n");
                var out = [];
                var metaRe = /^\[\[ binary data (.*) \]\]$/;
                var imgRe = /\b(png|jpg|jpeg|gif|bmp|webp)\b/;
                var splitRe = /^(\S+ \S+) (\w+) (\d+)x(\d+)$/;
                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i];
                    var tab = line.indexOf("\t");
                    if (tab < 1)
                        continue;
                    var id = line.substring(0, tab);
                    if (!/^\d+$/.test(id))
                        continue;
                    var preview = line.substring(tab + 1);
                    var m = metaRe.exec(preview);
                    var isImage = m !== null && imgRe.test(m[1]);
                    var label = "";
                    var sizeLabel = "";
                    if (isImage) {
                        var p = splitRe.exec(m[1]);
                        label = p ? p[2] + " " + p[3] + "×" + p[4] : m[1];
                        sizeLabel = p ? p[1] : "";
                    }
                    out.push({
                        id: id,
                        preview: preview,
                        isImage: isImage,
                        label: label,
                        sizeLabel: sizeLabel,
                        thumb: isImage ? root.thumbDir + id + ".png" : ""
                    });
                }
                root.entries = out;
                if (root.pending) {
                    root.pending = false;
                    if (root.surfaceOpen)
                        Qt.callLater(root.refresh);
                    else
                        root.dirty = true;
                }
            }
        }
    }

    FileView {
        id: pinFile
        path: root.pinsFile
        blockLoading: true
        printErrors: false
        onLoaded: root.reloadPins()
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound)
                createPins.running = true;
        }
    }

    Process {
        id: createPins
        command: ["sh", "-c",
            "dir=$1; target=$2; mkdir -p -- \"$dir\"; [ -e \"$target\" ] || printf '[]' > \"$target\"",
            "ukishima-pins", root.stateDir, root.pinsFile]
        onExited: function(exitCode) {
            if (exitCode === 0)
                pinFile.reload();
        }
    }

    Process {
        id: pinProc
        property var entry: null

        stdout: StdioCollector {
            onStreamFinished: {
                var path = this.text.trim();
                var e = pinProc.entry;
                pinProc.entry = null;
                if (!e || path.length === 0)
                    return;
                root.pins = Pins.addImage(root.pins, {
                    kind: "image",
                    srcId: String(e.id),
                    file: path,
                    label: e.label,
                    sizeLabel: e.sizeLabel,
                    mime: root.imageMime(e.label)
                }, 20);
                root.persistPins();
            }
        }
    }

    Process {
        id: rmPin
    }

    Component.onCompleted: refresh()
}
