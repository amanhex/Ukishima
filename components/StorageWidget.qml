pragma ComponentBehavior: Bound

import QtQuick

import "../Singletons"

WidgetBase {
    id: st


    readonly property real contentW: (glass ? 188 : material ? 178 : paper ? 184 : minimal ? 184 : retro ? 190 : 180) * s
    readonly property real diskFrac: Math.max(0, Math.min(1, Sysmon.diskPct / 100))
    readonly property string footText: "MEM " + Sysmon.memUsedGb.toFixed(1) + "/" + Sysmon.memTotalGb.toFixed(0)
        + " GB  ·  SWAP " + Sysmon.swapUsedGb.toFixed(1) + " GB"

    implicitWidth: pad + contentW + rightInset
    implicitHeight: pad + body.implicitHeight + bottomInset

    WidgetBackdrop {
        anchors.fill: parent
        s: st.s
        design: st.design
        pal: st.pal
    }

    Column {
        id: body

        x: st.pad
        y: st.pad
        width: st.contentW
        spacing: st.retro ? 6 * st.s : 7 * st.s

        Row {
            id: headRow

            visible: !st.minimal
            spacing: 7 * st.s

            Rectangle {
                visible: st.glass
                anchors.verticalCenter: parent.verticalCenter
                width: 5 * st.s
                height: 5 * st.s
                radius: width / 2
                color: st.mark
            }

            Rectangle {
                visible: st.material || st.paper || st.brutal
                width: headBadge.implicitWidth + 14 * st.s
                height: 18 * st.s
                radius: st.brutal ? 1 * st.s : st.paper ? 3 * st.s : height / 2
                color: st.strong

                Text {
                    id: headBadge
                    anchors.centerIn: parent
                    text: "STORAGE"
                    color: st.onStrong
                    font.family: Theme.font
                    font.pixelSize: 8 * st.s
                    font.weight: Font.Bold
                    font.letterSpacing: 1.0 * st.s
                }
            }

            Rectangle {
                visible: st.retro
                anchors.verticalCenter: parent.verticalCenter
                width: 6 * st.s
                height: 6 * st.s
                radius: 1 * st.s
                color: st.mark
            }

            Text {
                visible: st.glass || st.retro
                anchors.verticalCenter: parent.verticalCenter
                text: st.retro ? "STORAGE  //  DISK" : "DISK USAGE"
                color: st.sub
                font.family: st.retro ? Theme.fontMono : Theme.font
                font.pixelSize: 9.5 * st.s
                font.weight: Font.DemiBold
                font.letterSpacing: (st.retro ? 0.6 : 1.5) * st.s
            }
        }

        Row {
            spacing: 10 * st.s

            Text {
                text: Sysmon.diskPct + "%"
                color: st.ink
                font.family: st.family
                font.pixelSize: (st.retro ? 34 : st.minimal ? 44 : st.brutal ? 40 : st.material ? 34 : 36) * st.s
                font.weight: st.retro ? Font.Medium : st.minimal || st.glass ? Font.Light : st.brutal ? Font.Black : st.material ? Font.Bold : Font.DemiBold
                font.letterSpacing: st.retro ? 0 : -1 * st.s
                font.features: { "tnum": 1 }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "USED"
                color: st.faint
                font.family: st.family
                font.pixelSize: 8.5 * st.s
                font.weight: Font.DemiBold
                font.letterSpacing: 1.0 * st.s
            }
        }

        Rectangle {
            width: parent.width
            height: st.brutal ? 8 * st.s : st.retro ? 5 * st.s : st.material ? 6 * st.s : st.paper ? 5 * st.s : st.minimal ? 3 * st.s : 4 * st.s
            radius: (st.brutal || st.retro) ? (st.retro ? 1 * st.s : 0) : height / 2
            color: st.track
            border.width: st.brutal ? Math.max(1, 1.2 * st.s) : 0
            border.color: st.ink

            Rectangle {
                x: st.brutal ? 1.5 * st.s : 0
                y: st.brutal ? 1.5 * st.s : 0
                width: st.brutal
                    ? Math.max(0, (parent.width - 3 * st.s) * st.diskFrac)
                    : parent.width * st.diskFrac
                height: st.brutal ? parent.height - 3 * st.s : parent.height
                radius: st.brutal ? 0 : (st.retro ? 1 * st.s : height / 2)
                color: st.mark
            }
        }

        Text {
            width: parent.width
            text: st.footText
            elide: Text.ElideRight
            color: st.minimal ? st.sub : st.faint
            font.family: st.family
            font.pixelSize: (st.retro ? 8.5 : 9.5) * st.s
            font.weight: Font.Medium
            font.features: { "tnum": 1 }
        }
    }
}
