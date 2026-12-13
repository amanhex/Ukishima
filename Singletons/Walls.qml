pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var entries: []
    readonly property int count: entries.length
    property string current: ""

    property bool pending: false

    property bool refreshing: false

    signal refreshDone()

    function syncCurrent() {
        if (!stateProc.running) {
            stateProc.running = true;
        }
    }

    property string resolvedDir: ""
    readonly property string wpDir: Flags.wallpaperDir.length > 0 ? Flags.wallpaperDir
        : (resolvedDir.length > 0 ? resolvedDir : Quickshell.env("HOME") + "/Pictures/Wallpapers")
    readonly property string thumbDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/ukishima/wp-thumbs/"
    readonly property string thumbScript: Config.hyprPath("scripts", "wallpaper-thumbs.sh")
    readonly property string setScript: Config.hyprPath("scripts", "wallpaper.sh")
    readonly property string stateFile: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/ukishima/wallpaper"
    readonly property string dirStateFile: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/ukishima/wallpaper-dir"

    FileView {
        id: dirFile
        path: root.dirStateFile
        blockLoading: true
        watchChanges: true
        printErrors: false
        onLoaded: root.resolvedDir = dirFile.text().trim()
        onFileChanged: reload()
        onLoadFailed: root.resolvedDir = ""
    }

    function refresh() {
        if (resolveProc.running || thumbProc.running || listProc.running || stateProc.running) {
            pending = true;
            return;
        }
        refreshing = true;
        if (Flags.wallpaperDir.length > 0) {
            thumbProc.running = true;
            return;
        }
        resolveProc.command = ["bash", root.setScript, "resolve"];
        resolveProc.running = true;
    }

    property bool warmRequested: false

    function warm() {
        if (warmRequested)
            return;
        if (resolveProc.running || thumbProc.running || listProc.running || stateProc.running)
            return;
        if (entries.length === 0) {
            warmRequested = true;
            refresh();
            return;
        }
        if (probeProc.running)
            return;
        warmRequested = true;
        probeProc.command = ["sh", "-c", "[ -s \"$1\" ]", "_", entries[0].thumb];
        probeProc.running = true;
    }

    Process {
        id: probeProc
        onExited: function(exitCode) {
            if (exitCode !== 0) {
                root.refresh();
            } else {
                root.warmRequested = false;
            }
        }
    }

    Process {
        id: resolveProc
        onExited: thumbProc.running = true
    }

    property string queuedApply: ""
    property string queuedOutput: ""

    function apply(path, output) {
        var out = output === undefined ? "" : output;
        if (applyProc.running) {
            queuedApply = path;
            queuedOutput = out;
            return;
        }
        applyProc.command = out.length > 0
            ? ["bash", root.setScript, "set", path, out]
            : ["bash", root.setScript, "set", path];
        applyProc.running = true;
    }

    function trash(path) {
        trashProc.command = ["gio", "trash", path];
        trashProc.running = true;
        var kept = [];
        for (var i = 0; i < entries.length; i++)
            if (entries[i].path !== path)
                kept.push(entries[i]);
        entries = kept;
    }

    Process {
        id: trashProc
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.refresh();
        }
    }

    Process {
        id: thumbProc
        command: ["sh", root.thumbScript]
        onExited: listProc.running = true
    }

    Process {
        id: listProc
        command: ["sh", "-c",
            "key=$(printf %s \"${1%/}\" | md5sum | cut -d' ' -f1); "
            + "find \"$1\" -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.gif' -o -iname '*.webp' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' \\) -printf '%T@\\t%p\\n' | sort -rn "
            + "| awk -F'\\t' -v c=\"$2$key\" '{ n = split($2, p, \"/\"); printf \"%s\\t%s\\t%s\\n\", $1, $2, c \"/\" p[n] \".png\" }'",
            "_", root.wpDir, root.thumbDir]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.split("\n");
                var out = [];
                for (var i = 0; i < lines.length; i++) {
                    var t1 = lines[i].indexOf("\t");
                    if (t1 < 1)
                        continue;
                    var t2 = lines[i].indexOf("\t", t1 + 1);
                    if (t2 < 0)
                        continue;
                    var path = lines[i].substring(t1 + 1, t2);
                    var name = path.substring(path.lastIndexOf("/") + 1);
                    out.push({
                        path: path,
                        name: name,
                        mtime: parseFloat(lines[i].substring(0, t1)),
                        thumb: lines[i].substring(t2 + 1)
                    });
                }
                root.entries = out;
                stateProc.running = true;
            }
        }
    }

    property int liveTries: 0
    readonly property int liveTriesMax: 8

    function adoptLive() {
        if (liveProc.running)
            return;
        if (root.current.length > 0 || root.liveTries >= root.liveTriesMax)
            return;
        liveProc.command = ["awww", "query", "-j"];
        liveProc.running = true;
    }

    Timer {
        id: liveRetry
        interval: 1500
        repeat: false
        onTriggered: root.adoptLive()
    }

    Process {
        id: liveProc
        stdout: StdioCollector {
            onStreamFinished: {
                var picked = "";
                try {
                    var obj = JSON.parse(this.text);
                    var outs = (obj && Array.isArray(obj[""])) ? obj[""] : [];
                    for (var i = 0; i < outs.length; i++) {
                        var out = outs[i];
                        var disp = (out && typeof out === "object") ? out.displaying : null;
                        if (disp && typeof disp.image === "string" && disp.image.length > 0) {
                            picked = disp.image;
                            break;
                        }
                    }
                } catch (err) {
                    picked = "";
                }
                if (picked.length > 0) {
                    root.liveTries = root.liveTriesMax;
                    if (root.current.length === 0)
                        root.current = picked;
                } else if (root.current.length === 0 && root.liveTries < root.liveTriesMax) {
                    root.liveTries += 1;
                    liveRetry.start();
                }
            }
        }
    }

    Component.onCompleted: root.adoptLive()

    Process {
        id: initStateProc
        running: true
        command: ["sh", "-c", "cat \"$1\" 2>/dev/null || true", "_", root.stateFile]
        stdout: StdioCollector {
            onStreamFinished: {
                var path = this.text.trim();
                if (path.length > 0)
                    root.current = path;
            }
        }
    }

    Process {
        id: stateProc
        command: ["sh", "-c", "cat \"$1\" 2>/dev/null || true", "_", root.stateFile]
        stdout: StdioCollector {
            onStreamFinished: {
                var live = this.text.trim();
                if (live.length > 0)
                    root.current = live;
                else
                    root.adoptLive();
                root.warmRequested = false;
                if (root.pending) {
                    root.pending = false;
                    Qt.callLater(root.refresh);
                } else {
                    root.refreshing = false;
                    root.refreshDone();
                }
            }
        }
    }

    Process {
        id: applyProc
        onExited: {
            if (root.queuedApply.length) {
                var next = root.queuedApply;
                var nextOut = root.queuedOutput;
                root.queuedApply = "";
                root.queuedOutput = "";
                applyProc.command = nextOut.length > 0
                    ? ["bash", root.setScript, "set", next, nextOut]
                    : ["bash", root.setScript, "set", next];
                applyProc.running = true;
                return;
            }
            stateProc.running = true;
        }
    }

    property string queuedFit: ""

    function applyFit(mode) {
        if (fitProc.running) {
            queuedFit = mode;
            return;
        }
        fitProc.command = ["bash", root.setScript, "fit", mode];
        fitProc.running = true;
    }

    Process {
        id: fitProc
        onExited: {
            if (root.queuedFit.length) {
                var next = root.queuedFit;
                root.queuedFit = "";
                fitProc.command = ["bash", root.setScript, "fit", next];
                fitProc.running = true;
            }
        }
    }

    function applyFps(fps) {
        if (fpsProc.running) {
            queuedFps = fps;
            return;
        }
        fpsProc.command = ["bash", root.setScript, "fps", fps];
        fpsProc.running = true;
    }

    property int queuedFps: 0

    Process {
        id: fpsProc
        onExited: {
            if (root.queuedFps > 0) {
                var next = root.queuedFps;
                root.queuedFps = 0;
                fpsProc.command = ["bash", root.setScript, "fps", next];
                fpsProc.running = true;
            }
        }
    }

    function applyTransition(mode) {
        if (transitionProc.running) {
            queuedTransition = mode;
            return;
        }
        transitionProc.command = ["bash", root.setScript, "transition", mode];
        transitionProc.running = true;
    }

    property string queuedTransition: ""

    Process {
        id: transitionProc
        onExited: {
            if (root.queuedTransition.length) {
                var next = root.queuedTransition;
                root.queuedTransition = "";
                transitionProc.command = ["bash", root.setScript, "transition", next];
                transitionProc.running = true;
            }
        }
    }
}
