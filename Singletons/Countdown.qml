import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/pomodoro.js" as Pomodoro
pragma Singleton

Singleton {
    id: root

    property int presetSec: 5 * 60

    property int armedSec: presetSec

    property int remaining: presetSec

    property bool running: false

    property bool cycle: false
    property bool onBreak: false

    function choose(sec) {
        root.presetSec = sec;
        if (!root.running) {
            root.remaining = sec;
            root.armedSec = sec;
            root.onBreak = false;
        }
    }

    function start() {
        if (root.remaining <= 0) {
            root.remaining = root.presetSec;
            root.armedSec = root.presetSec;
            root.onBreak = false;
        }
        root.running = root.remaining > 0;
    }

    function pause() {
        root.running = false;
    }

    function reset() {
        root.running = false;
        root.remaining = root.presetSec;
        root.armedSec = root.presetSec;
        root.onBreak = false;
    }

    function toggle() {
        if (root.running)
            root.pause();
        else
            root.start();
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.running
        onTriggered: {
            root.remaining = Math.max(0, root.remaining - 1);
            if (root.remaining <= 0) {
                root.running = false;
                var message = "Time's up";
                if (root.cycle) {
                    var phase = Pomodoro.nextPhase(root.presetSec, root.onBreak);
                    root.onBreak = phase.onBreak;
                    root.remaining = phase.sec;
                    root.armedSec = phase.sec;
                    root.running = true;
                    message = phase.onBreak
                        ? "Focus done — take a " + Math.round(phase.sec / 60) + " min break"
                        : "Break over — back to focus";
                }
                notifyProc.command = ["notify-send", "-a", "Ukishima", "Timer", message];
                notifyProc.running = true;
            }
        }
    }

    Process {
        id: notifyProc
    }
}
