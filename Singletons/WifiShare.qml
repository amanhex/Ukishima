pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool open: false
    property string monitor: ""
    property string iface: ""
    property bool available: false

    Process {
        command: ["sh", "-c", "command -v qrencode >/dev/null 2>&1"]
        running: true
        onExited: function(code) { root.available = (code === 0); }
    }

    function show(mon, iface) {
        root.monitor = String(mon || "");
        root.iface = String(iface || "");
        root.open = true;
    }

    function hide() {
        root.open = false;
    }

    function toggle(mon, iface) {
        var m = String(mon || "");
        var i = String(iface || "");
        if (root.open && root.monitor === m && (i.length === 0 || root.iface === i)) {
            root.hide();
            return;
        }
        root.show(m, i);
    }
}
