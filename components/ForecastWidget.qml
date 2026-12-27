pragma ComponentBehavior: Bound

import QtQuick

import "../Singletons"
WidgetBase {
    id: fc


    readonly property real contentW: (glass ? 212 : material ? 204 : paper ? 210 : minimal ? 208 : retro ? 198 : 206) * s
    readonly property string cityText: Weather.city.length > 0 ? Weather.city.toUpperCase() : "LOCAL"
    readonly property var days: Weather.daily.slice(0, 5)

    implicitWidth: pad + contentW + rightInset
    implicitHeight: pad + body.implicitHeight + bottomInset

    WidgetBackdrop {
        anchors.fill: parent
        s: fc.s
        design: fc.design
        pal: fc.pal
    }

    Column {
        id: body

        x: fc.pad
        y: fc.pad
        width: fc.contentW
        spacing: fc.retro ? 6 * fc.s : 7 * fc.s

        Row {
            id: headRow

            visible: !fc.minimal
            spacing: 7 * fc.s

            Rectangle {
                visible: fc.glass
                anchors.verticalCenter: parent.verticalCenter
                width: 5 * fc.s
                height: 5 * fc.s
                radius: width / 2
                color: fc.mark
            }

            Rectangle {
                visible: fc.material || fc.paper || fc.brutal
                width: headBadge.implicitWidth + 14 * fc.s
                height: 18 * fc.s
                radius: fc.brutal ? 1 * fc.s : fc.paper ? 3 * fc.s : height / 2
                color: fc.strong

                Text {
                    id: headBadge
                    anchors.centerIn: parent
                    text: "FORECAST"
                    color: fc.onStrong
                    font.family: Theme.font
                    font.pixelSize: 8 * fc.s
                    font.weight: Font.Bold
                    font.letterSpacing: 1.0 * fc.s
                }
            }

            Rectangle {
                visible: fc.retro
                anchors.verticalCenter: parent.verticalCenter
                width: 6 * fc.s
                height: 6 * fc.s
                radius: 1 * fc.s
                color: fc.mark
            }

            Text {
                visible: fc.glass || fc.retro
                anchors.verticalCenter: parent.verticalCenter
                text: fc.retro ? "FORECAST  //  " + fc.cityText : "5-DAY FORECAST"
                color: fc.sub
                font.family: fc.retro ? Theme.fontMono : Theme.font
                font.pixelSize: 9.5 * fc.s
                font.weight: Font.DemiBold
                font.letterSpacing: (fc.retro ? 0.6 : 1.5) * fc.s
            }
        }

        Column {
            width: parent.width
            spacing: fc.retro ? 2 * fc.s : fc.brutal ? 4 * fc.s : 3 * fc.s

            Repeater {
                model: fc.days

                Row {
                    id: frow

                    required property var modelData

                    width: parent.width
                    height: fc.retro ? 18 * fc.s : 21 * fc.s
                    spacing: 7 * fc.s

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30 * fc.s
                        text: String(frow.modelData.day).toUpperCase()
                        color: fc.sub
                        font.family: fc.family
                        font.pixelSize: 9 * fc.s
                        font.weight: Font.DemiBold
                        font.letterSpacing: (fc.retro ? 0.4 : 0.9) * fc.s
                    }

                    GlyphIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16 * fc.s
                        height: 16 * fc.s
                        name: Weather.glyphFor(frow.modelData.code, true)
                        color: fc.mark
                        stroke: 1.7
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 30 * fc.s - 16 * fc.s - 36 * fc.s - 21 * fc.s
                        text: Weather.labelFor(frow.modelData.code)
                        elide: Text.ElideRight
                        color: fc.ink
                        font.family: fc.family
                        font.pixelSize: (fc.retro ? 9.5 : 10.5) * fc.s
                        font.weight: fc.brutal ? Font.Bold : Font.Medium
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignRight
                        width: 36 * fc.s
                        text: frow.modelData.temp + "°"
                        color: fc.ink
                        font.family: fc.family
                        font.pixelSize: (fc.retro ? 10 : 11) * fc.s
                        font.weight: fc.brutal ? Font.Bold : Font.DemiBold
                        font.features: { "tnum": 1 }
                    }
                }
            }

            Text {
                visible: fc.days.length === 0
                text: Weather.ready ? "Loading forecast..." : "No weather data"
                color: fc.sub
                font.family: fc.family
                font.pixelSize: 10.5 * fc.s
                font.weight: Font.Medium
            }
        }
    }
}

