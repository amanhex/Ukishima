pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property bool active: Flags.gameMode
    readonly property string script: Config.hyprPath("scripts", "gamemode.sh")
    property string pending: ""

    onActiveChanged: active ? root.enter() : root.leave()

    function enter() {
        Flags.gamePrevDnd = Flags.dnd;
        Flags.gamePrevViz = Flags.musicViz;
        Flags.gamePrevAwake = Flags.keepAwake;
        if (Battery.daemonReady && Battery.hasPerformance) {
            Flags.gamePrevProfile = String(Battery.profile);
            Battery.setProfile(PowerProfile.Performance);
        } else {
            Flags.gamePrevProfile = "";
        }
        Flags.dnd = true;
        Flags.musicViz = false;
        Flags.keepAwake = true;
        root.run("on");
    }

    function leave() {
        root.run("off");
        Flags.dnd = Flags.gamePrevDnd;
        Flags.musicViz = Flags.gamePrevViz;
        Flags.keepAwake = Flags.gamePrevAwake;
        if (Flags.gamePrevProfile !== "") {
            var prev = parseInt(Flags.gamePrevProfile, 10);
            if (!isNaN(prev))
                Battery.setProfile(prev);
            Flags.gamePrevProfile = "";
        }
    }

    function run(arg) {
        if (!Wm.caps.gameModeStrip)
            return;
        if (proc.running) {
            root.pending = arg;
            return;
        }
        proc.command = ["bash", root.script, arg];
        proc.running = true;
    }

    Process {
        id: proc
        onExited: {
            if (root.pending.length === 0)
                return;
            var a = root.pending;
            root.pending = "";
            proc.command = ["bash", root.script, a];
            proc.running = true;
        }
    }
}
