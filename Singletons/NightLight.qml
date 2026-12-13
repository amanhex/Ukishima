pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/ukishima"
    readonly property string confPath: root.stateDir + "/hyprsunset.conf"
    readonly property string legacyConfPath: Config.hyprPath("hyprsunset.conf")
    readonly property bool supported: Wm.caps.nightLight
    property bool available: false
    property string pendingMode: ""

    function clampTemp(t) {
        return Math.max(2200, Math.min(6000, Math.round(t)));
    }

    function nowMin() {
        var d = clock.date;
        return d.getHours() * 60 + d.getMinutes();
    }

    function windowOpen() {
        var on = Flags.nightLightOnMin;
        var off = Flags.nightLightOffMin;
        var n = root.nowMin();
        return on <= off ? (n >= on && n < off) : (n >= on || n < off);
    }

    function hhmm(min) {
        var h = Math.floor(min / 60);
        var m = min % 60;
        return h + ":" + (m < 10 ? "0" + m : m);
    }

    function buildConf() {
        var out = "max-gamma = 150\n\n";
        if (Flags.nightLightMode === "scheduled") {
            out += "profile {\n    time = " + root.hhmm(Flags.nightLightOnMin)
                + "\n    temperature = " + root.clampTemp(Flags.nightLightTemp) + "\n}\n\n"
                + "profile {\n    time = " + root.hhmm(Flags.nightLightOffMin)
                + "\n    identity = true\n}\n";
        } else if (Flags.nightLightMode === "on") {
            out += "profile {\n    time = 0:00\n    temperature = "
                + root.clampTemp(Flags.nightLightTemp) + "\n}\n";
        } else {
            out += "profile {\n    time = 0:00\n    identity = true\n}\n";
        }
        return out;
    }

    function desiredCmd() {
        var warm = Flags.nightLightMode === "on"
            || (Flags.nightLightMode === "scheduled" && root.windowOpen());
        return warm
            ? ["hyprctl", "hyprsunset", "temperature", String(root.clampTemp(Flags.nightLightTemp))]
            : ["hyprctl", "hyprsunset", "identity"];
    }

    function pushLive() {
        if (ipc.running)
            return;
        if (!root.available) {
            ipc.command = root.desiredCmd();
            return;
        }
        ipc.command = root.desiredCmd();
        ipc.running = true;
    }

    property bool pendingRestart: false

    function commit(restart) {
        if (restart)
            root.pendingRestart = true;
        confTimer.restart();
        root.pushLive();
    }

    function notify(summary, body) {
        notifyProc.command = ["notify-send", "-a", "Ukishima", summary, body];
        notifyProc.running = true;
    }

    readonly property var checkCmd: ["sh", "-c", "which hyprsunset >/dev/null 2>&1 && pgrep -x hyprsunset >/dev/null"]

    readonly property var startCmd: ["sh", "-c", "which hyprsunset >/dev/null 2>&1 || exit 1\npgrep -x hyprsunset >/dev/null && exit 0\nsystemctl --user enable --now hyprsunset 2>/dev/null || systemctl --user start hyprsunset 2>/dev/null\nsleep 0.5\npgrep -x hyprsunset >/dev/null"]

    function setMode(m) {
        if (!root.supported)
            return;
        if (m !== "off") {
            root.pendingMode = m;
            availProc.command = root.startCmd;
            availProc.running = true;
            return;
        }
        root.pendingMode = "";
        var was = Flags.nightLightMode;
        Flags.nightLightMode = m;
        root.commit(was === "scheduled" || m === "scheduled");
    }

    function applyMode(m) {
        var was = Flags.nightLightMode;
        Flags.nightLightMode = m;
        root.commit(was === "scheduled" || m === "scheduled");
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    FileView {
        id: writer
        path: root.confPath
        atomicWrites: true
        printErrors: false
    }

    Process {
        id: migrateConf
        command: ["sh", "-c",
            "mkdir -p -- \"$1\" && { [ -e \"$2\" ] || [ ! -f \"$3\" ] || cp -n -- \"$3\" \"$2\"; }",
            "ukishima-nightlight-migrate", root.stateDir, root.confPath, root.legacyConfPath]
        running: true
    }

    Process {
        id: ipc
        command: []
        onExited: {
            var want = root.desiredCmd();
            if (want.join(" ") !== ipc.command.join(" ")) {
                ipc.command = want;
                ipc.running = true;
            }
        }
    }

    Timer {
        id: confTimer
        interval: 250
        onTriggered: {
            writer.setText(root.buildConf());
            if (root.pendingRestart) {
                root.pendingRestart = false;
                restartProc.running = true;
            }
        }
    }

    Process {
        id: restartProc
        command: ["systemctl", "--user", "restart", "hyprsunset"]
    }

    Process {
        id: availProc
        command: []
        onExited: function(exitCode) {
            root.available = (exitCode === 0);
            if (root.available && root.pendingMode !== "") {
                var m = root.pendingMode;
                root.pendingMode = "";
                root.applyMode(m);
            } else if (!root.available && root.pendingMode !== "") {
                root.pendingMode = "";
                root.notify("Night light unavailable", "hyprsunset is not installed or the service is not running.");
            }
        }
    }

    Process {
        id: notifyProc
        command: []
    }

    Component.onCompleted: {
        if (!root.supported)
            return;
        availProc.command = root.checkCmd;
        availProc.running = true;
    }
}
