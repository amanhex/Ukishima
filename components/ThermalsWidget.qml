pragma ComponentBehavior: Bound

import QtQuick

import "../Singletons"

WidgetBase {
    id: th


    readonly property real contentW: (glass ? 186 : material ? 176 : paper ? 182 : minimal ? 182 : retro ? 184 : 178) * s
    readonly property real colW: (contentW - 14 * s) / 2
    readonly property string cpuText: Sysmon.cpuTemp >= 0 ? Sysmon.cpuTemp + "°" : "--°"
    readonly property string gpuText: !Sysmon.hasGpu ? "--°"
        : Sysmon.gpuTemp >= 0 ? Sysmon.gpuTemp + "°"
        : Sysmon.gpuVendor === "intel" ? "INTEL" : "--°"
    readonly property real cpuFrac: Sysmon.cpuTemp > 0 ? Math.max(0, Math.min(1, Sysmon.cpuTemp / 100)) : 0
    readonly property real gpuFrac: Sysmon.hasGpu && Sysmon.gpuTemp > 0 ? Math.max(0, Math.min(1, Sysmon.gpuTemp / 100)) : 0

    implicitWidth: pad + contentW + rightInset
    implicitHeight: pad + body.implicitHeight + bottomInset

    WidgetBackdrop {
        anchors.fill: parent
        s: th.s
        design: th.design
        pal: th.pal
    }

    Column {
        id: body

        x: th.pad
        y: th.pad
        width: th.contentW
        spacing: th.retro ? 6 * th.s : 7 * th.s

        Row {
            id: headRow

            visible: !th.minimal
            spacing: 7 * th.s

            Rectangle {
                visible: th.glass
                anchors.verticalCenter: parent.verticalCenter
                width: 5 * th.s
                height: 5 * th.s
                radius: width / 2
                color: th.mark
            }

            Rectangle {
                visible: th.material || th.paper || th.brutal
                width: headBadge.implicitWidth + 14 * th.s
                height: 18 * th.s
                radius: th.brutal ? 1 * th.s : th.paper ? 3 * th.s : height / 2
                color: th.strong

                Text {
                    id: headBadge
                    anchors.centerIn: parent
                    text: "THERMALS"
                    color: th.onStrong
                    font.family: Theme.font
                    font.pixelSize: 8 * th.s
                    font.weight: Font.Bold
                    font.letterSpacing: 1.0 * th.s
                }
            }

            Rectangle {
                visible: th.retro
                anchors.verticalCenter: parent.verticalCenter
                width: 6 * th.s
                height: 6 * th.s
                radius: 1 * th.s
                color: th.mark
            }

            Text {
                visible: th.glass || th.retro
                anchors.verticalCenter: parent.verticalCenter
                text: th.retro ? "THERMALS  //  SENSORS" : "TEMPERATURES"
                color: th.sub
                font.family: th.retro ? Theme.fontMono : Theme.font
                font.pixelSize: 9.5 * th.s
                font.weight: Font.DemiBold
                font.letterSpacing: (th.retro ? 0.6 : 1.5) * th.s
            }
        }

        Row {
            id: tempsRow

            width: parent.width
            spacing: 14 * th.s

            Column {
                width: th.colW
                spacing: 4 * th.s

                Text {
                    text: "CPU"
                    color: th.sub
                    font.family: th.family
                    font.pixelSize: 9 * th.s
                    font.weight: Font.DemiBold
                    font.letterSpacing: (th.retro ? 0.3 : 1.0) * th.s
                }

                Text {
                    text: th.cpuText
                    color: th.ink
                    font.family: th.family
                    font.pixelSize: (th.retro ? 24 : th.minimal ? 32 : th.brutal ? 26 : th.material ? 25 : 28) * th.s
                    font.weight: th.retro ? Font.Medium : th.minimal || th.glass ? Font.Light : th.brutal ? Font.Black : Font.DemiBold
                    font.letterSpacing: th.retro ? 0 : -1 * th.s
                    font.features: { "tnum": 1 }
                }

                Rectangle {
                    width: parent.width
                    height: th.brutal ? 8 * th.s : th.material ? 5 * th.s : th.retro ? 4 * th.s : 3 * th.s
                    radius: (th.brutal || th.retro) ? (th.retro ? 1 * th.s : 0) : height / 2
                    color: th.track
                    border.width: th.brutal ? Math.max(1, 1.1 * th.s) : 0
                    border.color: th.ink

                    Rectangle {
                        x: th.brutal ? 1.4 * th.s : 0
                        y: th.brutal ? 1.4 * th.s : 0
                        width: th.brutal
                            ? Math.max(0, (parent.width - 2.8 * th.s) * th.cpuFrac)
                            : parent.width * th.cpuFrac
                        height: th.brutal ? parent.height - 2.8 * th.s : parent.height
                        radius: th.brutal ? 0 : (th.retro ? 1 * th.s : height / 2)
                        color: th.mark
                    }
                }
            }

            Column {
                width: th.colW
                spacing: 4 * th.s

                Text {
                    text: Sysmon.hasGpu ? "GPU" : "GPU · N/A"
                    color: th.sub
                    font.family: th.family
                    font.pixelSize: 9 * th.s
                    font.weight: Font.DemiBold
                    font.letterSpacing: (th.retro ? 0.3 : 1.0) * th.s
                }

                Text {
                    text: th.gpuText
                    color: Sysmon.hasGpu ? th.ink : th.faint
                    font.family: th.family
                    font.pixelSize: (th.retro ? 24 : th.minimal ? 32 : th.brutal ? 26 : th.material ? 25 : 28) * th.s
                    font.weight: th.retro ? Font.Medium : th.minimal || th.glass ? Font.Light : th.brutal ? Font.Black : Font.DemiBold
                    font.letterSpacing: th.retro ? 0 : -1 * th.s
                    font.features: { "tnum": 1 }
                }

                Rectangle {
                    width: parent.width
                    height: th.brutal ? 8 * th.s : th.material ? 5 * th.s : th.retro ? 4 * th.s : 3 * th.s
                    radius: (th.brutal || th.retro) ? (th.retro ? 1 * th.s : 0) : height / 2
                    color: th.track
                    border.width: th.brutal ? Math.max(1, 1.1 * th.s) : 0
                    border.color: th.ink

                    Rectangle {
                        x: th.brutal ? 1.4 * th.s : 0
                        y: th.brutal ? 1.4 * th.s : 0
                        width: th.brutal
                            ? Math.max(0, (parent.width - 2.8 * th.s) * th.gpuFrac)
                            : parent.width * th.gpuFrac
                        height: th.brutal ? parent.height - 2.8 * th.s : parent.height
                        radius: th.brutal ? 0 : (th.retro ? 1 * th.s : height / 2)
                        color: th.mark
                    }
                }
            }
        }
    }
}
