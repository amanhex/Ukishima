pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Wallpaper bridge: keeps a warm in-memory snapshot of the wallpaper folder so
 * the wallpaper strip opens instantly without shelling out on demand. A
 * refresh first runs the thumbnail script (generating missing 512px previews
 * and pruning ones whose source is gone), then re-lists the directory
 * newest-first and finally re-reads the state file wallpaper.sh maintains, so
 * `current` always names the wallpaper on screen. Thumbnails land before the
 * list so strip delegates never bind to a not-yet-existing file; a refresh
 * arriving while the pipeline runs sets `pending` and replays once the state
 * lands. Applying routes through wallpaper.sh so the picker shares the exact
 * transition, palette and state path with the random keybind.
 *
 * The folder resolves through one chain, first hit wins: an explicit
 * `wallpaperDir` in flags.json, then the dir wallpaper.sh resolved and wrote
 * to the `ukishima/wallpaper-dir` state file on its last run, then
 * ~/Pictures/Wallpapers for a first boot before wallpaper.sh init has run.
 *
 * The pipeline is triggered by the wallpaper strip's refresh button, an
 * explicit folder change, or the strip's own warm-up on open: an empty
 * snapshot refreshes fully, otherwise a single `[ -s ]` probe on the newest
 * entry's thumb decides whether any previews are missing and only then
 * rebuilds. A warm snapshot (list + thumbs intact) costs one ~10ms stat on
 * open instead of a full rebuild on every visit.
 *
 * Thumbs live in per-folder subdirectories of the `ukishima/wp-thumbs` cache,
 * each keyed by the md5 of its wallpaper folder's path. Files sharing a basename
 * across folders therefore never clobber each other, and switching folders
 * can't surface a stale thumb from the previous one; each folder's cache is
 * pruned and regenerated independently.
 *
 * Entries are plain objects: { path, name, mtime, thumb } where path is the
 * absolute source file, mtime its modification time in epoch seconds and
 * thumb the absolute path of the cached preview png.
 */
Singleton {
    id: root

    property var entries: []
    readonly property int count: entries.length
    property string current: ""

    property bool pending: false

    /**
     * True while a refresh pipeline is in flight (thumbs → listing → state).
     * The wallpaper strip's refresh control spins while it is set, then snaps
     * back once the state read lands and `refreshDone` fires.
     */
    property bool refreshing: false

    /**
     * Fired once a full refresh pipeline has landed: thumbnails regenerated and
     * pruned, the listing re-read and `current` re-read from the state file.
     * Subscribers (the wallpaper strip) use it to re-centre on the wallpaper on
     * screen, which may have changed while they were closed.
     */
    signal refreshDone()

    /**
     * Synchronize current wallpaper from state file. Safe to call repeatedly;
     * will not start duplicate state reads if one is already in progress.
     */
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
        /**
         * Re-resolve the folder first when autodetect is in play: it only runs
         * inside wallpaper.sh, so a shell restart used to leave the strip on
         * the stale state file. An explicit folder skips that hop entirely and
         * swaps straight away.
         */
        if (Flags.wallpaperDir.length > 0) {
            thumbProc.running = true;
            return;
        }
        resolveProc.command = ["bash", root.setScript, "resolve"];
        resolveProc.running = true;
    }

    /**
     * Strip-opening warm-up. On a fresh shell the snapshot is empty and the
     * refresh button was the only way to fill it, so the first open showed
     * nothing until a manual refresh. Opening the strip now runs the pipeline
     * on its own just when it is actually needed: an empty snapshot refreshes
     * fully, otherwise one cheap `[ -s ]` probe on the newest entry's thumb
     * decides whether any previews are missing (e.g. the cache was cleared)
     * and only then rebuilds. A warm snapshot costs a single ~10ms stat.
     *
     * `warmRequested` latches the request so a rapid double activation (surface
     * rewiring during the open morph) cannot stack a second pipeline on the
     * first; it only clears once the listing actually lands or the probe finds
     * the previews intact.
     */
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

    /**
     * wallpaper.sh blocks through the whole transition (awww wave, matugen,
     * reload), easily 1-2s; a pick landing in that window used to be silently
     * swallowed. Now the newest request is queued and replayed once the
     * running transition exits, so rapid iteration converges on the last pick.
     */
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

    /**
     * The strip's current marker reads `current`, but the state file
     * wallpaper.sh maintains only knows picks applied through the script
     * itself. A wallpaper set by the daemon directly (an `awww restore` at
     * login, an external `awww img`, another tool) never lands there, leaving
     * `current` empty. When the state file comes up empty we ask the daemon —
     * the source of truth for what is on screen — and adopt the first still it
     * reports, so the strip marker agrees with reality even for external picks.
     * The probe is bounded and retires early: it stops as soon as a wallpaper
     * is known or the daemon stays unreachable, so it never idles behind the
     * shell.
     */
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

    /**
     * Initial state read: reads the current wallpaper from the state file
     * at startup. Runs independently of the refresh pipeline (stateProc) so
     * warm() is not blocked from triggering when the wallpaper surface opens.
     */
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

    /**
     * Fit-mode change: wallpaper.sh "fit <mode>" (no transition, no palette
     * run) re-images the current stills through aww with the new --resize and
     * respawns videos with matching mpv scaling. Fast enough that rapid clicks
     * are rare, but the same one-slot latch as apply() keeps the last pick from
     * being dropped while an earlier one still runs.
     */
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

    /** Transition choice is persisted only; wallpaper.sh reads it on the next apply. */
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
