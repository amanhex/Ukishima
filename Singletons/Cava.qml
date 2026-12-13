pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property int bars: 5
    property var levels: []
    property bool active: false

    property bool available: false
    readonly property bool wanted: Flags.musicViz && available

    readonly property string config: "[general]\n"
        + "bars = " + bars + "\nframerate = 30\nautosens = 0\nsensitivity = 5500\n"
        + "[input]\nmethod = pipewire\nsource = auto\n"
        + "[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\n"
        + "ascii_max_range = 1000\nbar_delimiter = 59\nframe_delimiter = 10\n"
        + "channels = mono\nmono_option = average\n"
        + "[smoothing]\nnoise_reduction = 0.77\n"

    onWantedChanged: cavaProc.running = wanted
    Component.onCompleted: cavaProc.running = wanted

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
                const flat = peak <= 0.001 && !root.active;
                let moved = flat;
                if (!moved) {
                    for (let i = 0; i < root.bars; i++) {
                        if (Math.abs(out[i] - (root.levels[i] || 0)) > 0.015) {
                            moved = true;
                            break;
                        }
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
        onExited: if (root.wanted) relaunch.restart()
    }

    Timer {
        id: relaunch
        interval: 1500
        onTriggered: if (root.wanted) cavaProc.running = true
    }

    Timer {
        id: idle
        interval: 450
        onTriggered: root.active = false
    }
}
