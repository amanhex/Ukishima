pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property string configDir: {
        var p = root._localPath(Qt.resolvedUrl("../"));
        return p.length > 1 && p.slice(-1) === "/" ? p.slice(0, -1) : p;
    }

    readonly property string _hypr: configDir

    function _localPath(url) {
        var s = String(url);
        if (s.indexOf("file://") === 0) {
            s = s.substring(7);
            try { s = decodeURIComponent(s); } catch (e) {}
        }
        return s;
    }

    function hyprPath() {
        var parts = Array.prototype.slice.call(arguments);
        return root.join(root._hypr, parts);
    }

    function join(base, parts) {
        var out = String(base || "");
        for (var i = 0; i < parts.length; i++) {
            var next = String(parts[i] || "");
            if (!next)
                continue;
            if (out.length === 0)
                out = next;
            else if (out.slice(-1) === "/")
                out += next.replace(/^\//, "");
            else
                out += "/" + next.replace(/^\//, "");
        }
        return out;
    }
}
