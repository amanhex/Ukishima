pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string pinsFile: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/ukishima/dock-pins.json"

    property var pins: []

    FileView {
        id: store
        path: root.pinsFile
        blockLoading: true
        atomicWrites: true
        printErrors: false
    }

    Component.onCompleted: root.load()

    function load() {
        var raw = store.text();
        try {
            var v = raw && raw.length > 0 ? JSON.parse(raw) : [];
            root.pins = Array.isArray(v) ? v : [];
        } catch (e) {
            root.pins = [];
        }
    }

    function save() {
        store.setText(JSON.stringify(root.pins));
    }

    function has(id) {
        return root.pins.indexOf(id) >= 0;
    }

    function move(from, to) {
        var n = root.pins.length;
        if (n < 2)
            return;
        from = Math.max(0, Math.min(n - 1, Math.trunc(from)));
        to = Math.max(0, Math.min(n - 1, Math.trunc(to)));
        if (from === to)
            return;
        var next = root.pins.slice();
        next.splice(to, 0, next.splice(from, 1)[0]);
        root.pins = next;
        root.save();
    }

    function toggle(id) {
        if (!id) return;
        var next = root.pins.slice();
        var i = next.indexOf(id);
        if (i >= 0) next.splice(i, 1); else next.push(id);
        root.pins = next;
        root.save();
    }
}