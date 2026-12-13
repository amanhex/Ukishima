pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (root.home + "/.local/state")) + "/ukishima"
    readonly property string storeFile: root.stateDir + "/file-tray.json"
    readonly property string fetchDir: (Quickshell.env("XDG_CACHE_HOME") || (root.home + "/.cache")) + "/ukishima/tray"

    property var files: []
    readonly property int count: files.length
    readonly property bool empty: files.length === 0

    property bool dragging: false

    property string filter: ""
    property string query: ""
    property string sort: "recent"

    readonly property int fileCount: root.countKind(false)
    readonly property int linkCount: root.countKind(true)

    function countKind(remote) {
        var n = 0;
        for (var i = 0; i < root.files.length; i++) {
            if (root.isRemote(root.files[i]) === remote)
                n++;
        }
        return n;
    }

    readonly property var view: {
        var q = root.query.toLowerCase();
        var out = [];
        for (var i = 0; i < root.files.length; i++) {
            var p = root.files[i];
            var remote = root.isRemote(p);
            if (root.filter === "files" && remote)
                continue;
            if (root.filter === "links" && !remote)
                continue;
            if (q.length > 0 && root.nameOf(p).toLowerCase().indexOf(q) < 0)
                continue;
            out.push(p);
        }
        if (root.sort === "recent")
            out.reverse();
        else if (root.sort === "type")
            out.sort((a, b) => root.extOf(a).localeCompare(root.extOf(b))
                || root.nameOf(a).localeCompare(root.nameOf(b)));
        else
            out.sort((a, b) => root.nameOf(a).localeCompare(root.nameOf(b)));
        return out;
    }

    signal copied(bool ok)

    FileView {
        id: store
        path: root.storeFile
        blockLoading: true
        atomicWrites: true
        printErrors: false
    }

    Process {
        id: mkdirProc
        command: ["mkdir", "-p", root.stateDir]
        running: true
    }

    Component.onCompleted: root.load()

    function load() {
        var out = [];
        var changed = false;
        try {
            var v = store.text();
            var parsed = v && v.length > 0 ? JSON.parse(v) : [];
            if (Array.isArray(parsed)) {
                for (var i = 0; i < parsed.length; i++) {
                    var p = typeof parsed[i] === "string" ? parsed[i]
                        : (parsed[i] && parsed[i].path ? parsed[i].path : "");
                    if ((p.charAt(0) === "/" || root.isRemote(p)) && out.indexOf(p) < 0)
                        out.push(p);
                    else
                        changed = true;
                }
            }
        } catch (e) {
            out = [];
        }
        root.files = out;
        if (changed)
            root.save();
    }

    function save() {
        store.setText(JSON.stringify(root.files));
    }

    function pathOf(value) {
        if (value === undefined || value === null)
            return "";
        var s = String(value);
        if (s.indexOf("file://") === 0) {
            s = s.substring(7);
            try { s = decodeURIComponent(s); } catch (e) {}
        }
        return s;
    }

    function isRemote(value) {
        return /^https?:\/\//i.test(String(value || ""));
    }

    function add(paths) {
        if (!paths)
            return 0;
        var arr = Array.isArray(paths) ? paths : [paths];
        var next = root.files.slice();
        var added = 0;
        for (var i = 0; i < arr.length; i++) {
            var p = root.pathOf(arr[i]);
            if (!p || (!root.isRemote(p) && p.charAt(0) !== "/") || next.indexOf(p) >= 0)
                continue;
            next.push(p);
            added++;
        }
        if (added > 0) {
            root.files = next;
            root.save();
        }
        return added;
    }

    signal added(int count)

    function addDropped(paths) {
        if (!paths || paths.length === 0)
            return;
        var links = [];
        var images = [];
        var local = [];
        for (var i = 0; i < paths.length; i++) {
            var s = String(paths[i]);
            if (root.isRemote(s)) {
                if (root.isImage(s))
                    images.push(s);
                else
                    links.push(s);
                continue;
            }
            var p = root.pathOf(s);
            if (p && p.charAt(0) === "/")
                local.push(p);
        }
        if (links.length > 0)
            root.added(root.add(links));
        if (images.length > 0) {
            root.fetchQueue = root.fetchQueue.concat(images);
            root.pumpFetch();
        }
        if (local.length > 0)
            root.verifyLocals(local);
    }

    property var fetchQueue: []

    function pumpFetch() {
        if (fetchProc.running || root.fetchQueue.length === 0)
            return;
        var u = root.fetchQueue.shift();
        fetchProc.source = u;
        fetchProc.command = ["sh", "-c",
            "d=\"$1\"; u=\"$2\"; e=\"$3\"; " +
            "id=$(printf %s \"$u\" | sha1sum | cut -c1-8); " +
            "base=$(printf %s \"$u\" | sed 's/[?#].*$//' | sed 's|.*/||' | sed 's/[^A-Za-z0-9._-]/_/g' | cut -c1-40); " +
            "[ -n \"$base\" ] || base=image; " +
            "case \"$base\" in *.*) ;; *) base=\"$base.$e\" ;; esac; " +
            "mkdir -p \"$d\"; f=\"$d/$id-$base\"; " +
            "if [ ! -s \"$f\" ]; then " +
            "  curl -fsSL --max-time 20 -A \"Mozilla/5.0\" -o \"$f.part\" \"$u\" || { rm -f \"$f.part\"; exit 1; }; " +
            "  case \"$(file -b --mime-type \"$f.part\")\" in image/*) mv -f \"$f.part\" \"$f\" ;; *) rm -f \"$f.part\"; exit 1 ;; esac; " +
            "fi; printf %s \"$f\"", "_", root.fetchDir, u, root.extOf(u) || "jpg"];
        fetchProc.running = true;
    }

    Process {
        id: fetchProc
        property string source: ""
        stdout: StdioCollector {
            onStreamFinished: {
                var f = this.text.trim();
                root.added(root.add([f.length > 0 ? f : fetchProc.source]));
                fetchProc.source = "";
                root.pumpFetch();
            }
        }
    }

    property var verifyQueue: []

    function verifyLocals(local) {
        if (verifyProc.running) {
            root.verifyQueue.push(local);
            return;
        }
        verifyProc.command = ["sh", "-c",
            "for p in \"$@\"; do [ -f \"$p\" ] && printf '%s\\n' \"$p\"; done", "_"].concat(local);
        verifyProc.running = true;
    }

    Process {
        id: verifyProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.added(root.add(this.text.split("\n")));
                if (root.verifyQueue.length > 0)
                    root.verifyLocals(root.verifyQueue.shift());
            }
        }
    }

    function remove(path) {
        var i = root.files.indexOf(path);
        if (i < 0)
            return;
        var next = root.files.slice();
        next.splice(i, 1);
        root.files = next;
        root.save();
    }

    function clear() {
        if (root.files.length === 0)
            return;
        root.files = [];
        root.save();
    }

    function has(path) {
        return root.files.indexOf(path) >= 0;
    }

    function nameOf(path) {
        var s = String(path || "");
        if (root.isRemote(s)) {
            var noQuery = s.replace(/[?#].*$/, "").replace(/\/+$/, "");
            var seg = noQuery.substring(noQuery.lastIndexOf("/") + 1);
            if (seg && seg.indexOf(".") > 0)
                return seg;
            return noQuery.replace(/^https?:\/\//i, "").split("/")[0];
        }
        return s.substring(s.lastIndexOf("/") + 1);
    }

    function extOf(path) {
        var s = String(path || "");
        if (root.isRemote(s)) {
            var noQuery = s.replace(/[?#].*$/, "");
            var seg = noQuery.substring(noQuery.lastIndexOf("/") + 1);
            var dot = seg.lastIndexOf(".");
            if (dot >= 0)
                return seg.substring(dot + 1).toLowerCase();
            var m = /[?&](?:format|fm)=([a-z0-9]+)/i.exec(s);
            return m ? m[1].toLowerCase() : "";
        }
        var name = root.nameOf(s);
        var dot = name.lastIndexOf(".");
        return dot >= 0 ? name.substring(dot + 1).toLowerCase() : "";
    }

    function isImage(path) {
        return /^(png|jpe?g|gif|webp|avif|bmp|svg|heic|heif|tiff?)$/.test(root.extOf(path));
    }

    function isVideo(path) {
        return /^(mp4|mkv|mov|webm|avi|m4v)$/.test(root.extOf(path));
    }

    function isAudio(path) {
        return /^(mp3|flac|wav|ogg|opus|m4a|aac)$/.test(root.extOf(path));
    }

    function isText(path) {
        return /^(txt|md|markdown|rst|log|conf|cfg|ini|toml|yaml|yml|json|csv|tsv|sh|bash|zsh|py|js|ts|jsx|tsx|css|html|xml|qml|rs|c|h|cpp|hpp|go|java|lua|nix)$/.test(root.extOf(path));
    }

    function glyphFor(path) {
        if (root.isImage(path)) return "wallpaper";
        if (root.isVideo(path)) return "video";
        if (root.isAudio(path)) return "music";
        if (root.isRemote(path)) return "link";
        if (/^(pdf|docx?|odt|txt|md|rtf|epub)$/.test(root.extOf(path))) return "type";
        return "folder";
    }

    function uriFor(path) {
        var s = String(path || "");
        if (root.isRemote(s))
            return s;
        var parts = s.split("/");
        for (var i = 0; i < parts.length; i++)
            parts[i] = encodeURIComponent(parts[i]);
        return "file://" + parts.join("/");
    }

    function uriList(paths) {
        var out = "";
        for (var i = 0; i < paths.length; i++)
            out += root.uriFor(paths[i]) + "\r\n";
        return out;
    }

    function plainFor(path) {
        var s = String(path || "");
        return root.isRemote(s) ? s : root.pathOf(s);
    }

    Process {
        id: copyProc
        property string pendingPath: ""
        command: ["sh", "-c",
            "printf '%s\\r\\n' \"$1\" | wl-copy --type text/uri-list", "_", ""]
        onExited: (code) => {
            root.copied(code === 0);
            if (copyProc.pendingPath.length > 0) {
                var next = copyProc.pendingPath;
                copyProc.pendingPath = "";
                Qt.callLater(() => root.copy(next));
            }
        }
    }

    function copy(path) {
        if (!path)
            return;
        if (copyProc.running) {
            copyProc.pendingPath = path;
            return;
        }
        copyProc.command = ["sh", "-c",
            "printf '%s\\r\\n' \"$1\" | wl-copy --type text/uri-list", "_", root.uriFor(path)];
        copyProc.running = true;
    }

    function open(path) {
        if (path)
            Quickshell.execDetached(["xdg-open", path]);
    }

    property var previews: ({})
    property var previewQueue: []

    function ensurePreview(path) {
        if (!path || root.isImage(path) || root.isRemote(path)
            || !(root.isVideo(path) || root.isText(path)) || root.previews[path] !== undefined)
            return;
        var next = {};
        for (var k in root.previews)
            next[k] = root.previews[k];
        next[path] = null;
        root.previews = next;
        root.previewQueue = root.previewQueue.concat([path]);
        root.pumpPreview();
    }

    function pumpPreview() {
        if (previewProc.running || root.previewQueue.length === 0)
            return;
        var p = root.previewQueue[0];
        previewProc.target = p;
        previewProc.command = root.isText(p)
            ? ["head", "-c", "500", "--", p]
            : ["bash", Config.hyprPath("scripts", "tray-thumbs.sh"), p];
        previewProc.running = true;
    }

    Process {
        id: previewProc
        property string target: ""
        stdout: StdioCollector {
            id: previewOut
            property string collected: ""
            onStreamFinished: collected = text
        }
        onExited: {
            var p = previewProc.target;
            var out = previewOut.collected.trim();
            var next = {};
            for (var k in root.previews)
                next[k] = root.previews[k];
            next[p] = out.length === 0 ? null
                : (root.isText(p) ? { text: out } : { image: "file://" + out });
            root.previews = next;
            root.previewQueue = root.previewQueue.slice(1);
            previewProc.target = "";
            root.pumpPreview();
        }
    }

    Process {
        id: browseProc
        command: ["sh", "-c",
            "command -v zenity >/dev/null 2>&1 && zenity --file-selection --multiple --separator=$'\\n' 2>/dev/null || kdialog --getopenfilename \"$HOME\" 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.add(this.text.split("\n"))
        }
    }

    function browse() {
        browseProc.running = true;
    }
}
