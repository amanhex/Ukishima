pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property int bars: 5
    property var levels: []
    property bool active: false

    property bool available: false
    readonly property bool wanted: Flags.musicViz && available
        && (Flags.mainDisplay === "strip" || Flags.mainDisplay === "minimal")
    readonly property bool hot: root.active || Players.playing

    function syncRun() {
        if (!root.wanted) {
            stopLinger.stop();
            cavaProc.running = false;
            return;
        }
        if (root.hot) {
            stopLinger.stop();
            if (!cavaProc.running)
                cavaProc.running = true;
        } else if (cavaProc.running && !stopLinger.running) {
            stopLinger.restart();
        }
    }

    function wake() {
        root.active = true;
        idle.restart();
        root.syncRun();
    }

    readonly property string config: "[general]\n"
        + "bars = " + bars + "\nframerate = 30\nautosens = 0\nsensitivity = 5500\n"
        + "[input]\nmethod = pipewire\nsource = auto\n"
        + "[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\n"
        + "ascii_max_range = 1000\nbar_delimiter = 59\nframe_delimiter = 10\n"
        + "channels = mono\nmono_option = average\n"
        + "[smoothing]\nnoise_reduction = 0.77\n"

    onWantedChanged: root.syncRun()
    onHotChanged: root.syncRun()
    Component.onCompleted: root.syncRun()

    PwObjectTracker {
        objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : []
    }

    PwNodePeakMonitor {
        id: peaks
        node: Pipewire.defaultAudioSink
        enabled: root.wanted && !root.hot && !cavaProc.running
    }

    Timer {
        id: probe
        interval: 250
        repeat: true
        running: peaks.enabled
        onTriggered: if (peaks.peak > 0.005) root.wake()
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v cava >/dev/null 2>&1"]
        onExited: (code) => root.available = (code === 0)
    }

    Process {
        id: cavaProc
        command: ["sh", "-c", "printf '%s' \"$1\" | cava -p /dev/stdin", "_", root.config]
        stdout: SplitParser {
            onRead: (line) => {
                if (!line)
                    return;
                const parts = line.split(";");
                const out = [];
                let peak = 0;
                for (let i = 0; i < root.bars; i++) {
                    const v = (parseInt(parts[i]) || 0) / 1000;
                    out.push(v);
                    if (v > peak)
                        peak = v;
                }
                let moved = false;
                for (let i = 0; i < root.bars; i++) {
                    if (Math.abs(out[i] - (root.levels[i] || 0)) > 0.015) {
                        moved = true;
                        break;
                    }
                }
                if (moved)
                    root.levels = out;
                if (peak > 0.02) {
                    root.active = true;
                    idle.restart();
                }
            }
        }
        onExited: if (root.wanted && root.hot) relaunch.restart()
    }

    Timer {
        id: relaunch
        interval: 1500
        onTriggered: if (root.wanted && root.hot) cavaProc.running = true
    }

    Timer {
        id: stopLinger
        interval: 1500
        onTriggered: if (!root.wanted || !root.hot) cavaProc.running = false
    }

    Timer {
        id: idle
        interval: 450
        onTriggered: root.active = false
    }
}
