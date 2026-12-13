pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import "../Singletons"
import "../components"

SettingsSurface {
    id: root

    backSurface: "appcat"

    readonly property bool accentCustom: Flags.accentOverride.length > 0

    readonly property color accentColorValue: root.accentCustom ? Flags.accentOverride : Theme.accent
    readonly property real accentHue01: accentColorValue.hslHue >= 0 ? Math.min(1, accentColorValue.hslHue) : 0
    readonly property real accentSat01: accentColorValue.hslSaturation >= 0 ? Math.max(0.3, Math.min(1, accentColorValue.hslSaturation)) : 0.3
    readonly property real accentLight01: accentColorValue.hslLightness >= 0 ? Math.max(0.35, Math.min(1, accentColorValue.hslLightness)) : 0.35
    readonly property color sliderKnob: "#e6e6e6"
    readonly property color sliderKnobRing: Qt.rgba(0, 0, 0, 0.45)

    function rgbHex(c) {
        return Theme.hexUpper(c);
    }

    readonly property string accentSub: root.accentCustom
        ? "Custom · " + Flags.accentOverride.toUpperCase()
        : ("Follows theme · " + root.rgbHex(Theme.accent))

    function setAccentCustom(on) {
        if (on) {
            if (Flags.accentOverride.length === 0)
                Flags.accentOverride = root.rgbHex(Theme.accent);
            accentHueSlider.value = root.accentHue01;
            accentSatSlider.value = root.accentSat01;
        } else {
            Flags.accentOverride = "";
        }
    }

    function setAccentHsl(hDeg, s01, l01) {
        var hue01 = Math.max(0, Math.min(1, hDeg / 360));
        var col = Qt.hsla(hue01, Math.max(0.05, Math.min(1, s01)), Math.max(0.05, Math.min(1, l01)), 1);
        Flags.accentOverride = root.rgbHex(col);
    }

    rows: [
        { item: accentRow, kind: "toggle", get: function () { return root.accentCustom; }, set: function (v) { root.setAccentCustom(v); } }
    ]

    glyph: "彩"
    title: "ACCENT"
    showBack: true

    SettingsRow {
        id: accentRow
        surface: root
        name: "Accent color"
        icon: "sparkles"
        sub: root.accentSub

        Item {
            width: accentChip.width + 10 * root.s + accentToggle.width
            height: 26 * root.s

            Rectangle {
                id: accentChip
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 20 * root.s
                height: 20 * root.s
                radius: 6 * root.s
                color: root.accentColorValue
                border.width: 1
                border.color: Theme.hairSoft
                Behavior on color { ColorAnimation { duration: Motion.fast } }
            }

            LinkToggle {
                id: accentToggle
                anchors.left: accentChip.right
                anchors.leftMargin: 10 * root.s
                anchors.verticalCenter: parent.verticalCenter
                s: root.s
                on: root.accentCustom
                onToggled: root.setAccentCustom(!root.accentCustom)
            }
        }
    }

    Item {
        id: accentSection
        width: parent.width
        height: root.accentCustom ? accentPanel.implicitHeight : 0
        clip: true
        Behavior on height { NumberAnimation { duration: Motion.standard; easing.type: Motion.easeStandard } }

        Column {
            id: accentPanel
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12 * root.s
            anchors.rightMargin: 12 * root.s
            topPadding: 4 * root.s
            bottomPadding: 16 * root.s
            spacing: 14 * root.s

            Item {
                width: parent.width
                height: 26 * root.s

                Slider {
                    id: accentHueSlider
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: 26 * root.s
                    from: 0
                    to: 1
                    stepSize: 0.005
                    onValueChanged: if (pressed) root.setAccentHsl(Math.round(accentHueSlider.value * 359), root.accentSat01, root.accentLight01)
                    onMoved: root.setAccentHsl(Math.round(accentHueSlider.value * 359), root.accentSat01, root.accentLight01)
                    Component.onCompleted: accentHueSlider.value = root.accentHue01

                    background: Rectangle {
                        y: accentHueSlider.availableHeight / 2 - 7 * root.s
                        width: accentHueSlider.availableWidth
                        height: 14 * root.s
                        radius: 7 * root.s
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.hsla(0.0, 0.7, 0.5, 1) }
                            GradientStop { position: 1 / 6; color: Qt.hsla(1 / 6, 0.7, 0.5, 1) }
                            GradientStop { position: 2 / 6; color: Qt.hsla(2 / 6, 0.7, 0.5, 1) }
                            GradientStop { position: 3 / 6; color: Qt.hsla(3 / 6, 0.7, 0.5, 1) }
                            GradientStop { position: 4 / 6; color: Qt.hsla(4 / 6, 0.7, 0.5, 1) }
                            GradientStop { position: 5 / 6; color: Qt.hsla(5 / 6, 0.7, 0.5, 1) }
                            GradientStop { position: 1.0; color: Qt.hsla(1.0, 0.7, 0.5, 1) }
                        }
                    }
                    handle: Rectangle {
                        x: accentHueSlider.leftPadding + accentHueSlider.visualPosition * (accentHueSlider.availableWidth - width)
                        y: accentHueSlider.availableHeight / 2 - height / 2
                        width: 16 * root.s
                        height: 16 * root.s
                        radius: width / 2
                        color: root.sliderKnob
                        border.width: 2.5 * root.s
                        border.color: root.sliderKnobRing
                    }
                }
            }

            Item {
                width: parent.width
                height: 26 * root.s

                Slider {
                    id: accentSatSlider
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: 26 * root.s
                    from: 0
                    to: 1
                    stepSize: 0.005
                    onValueChanged: if (pressed) root.setAccentHsl(root.accentHue01 * 359, accentSatSlider.value, root.accentLight01)
                    onMoved: root.setAccentHsl(root.accentHue01 * 359, accentSatSlider.value, root.accentLight01)
                    Component.onCompleted: accentSatSlider.value = root.accentSat01

                    background: Rectangle {
                        y: accentSatSlider.availableHeight / 2 - 7 * root.s
                        width: accentSatSlider.availableWidth
                        height: 14 * root.s
                        radius: 7 * root.s
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.hsla(root.accentHue01, 0.0, 0.5, 1) }
                            GradientStop { position: 0.5; color: Qt.hsla(root.accentHue01, 0.5, 0.5, 1) }
                            GradientStop { position: 1.0; color: Qt.hsla(root.accentHue01, 1.0, 0.5, 1) }
                        }
                    }
                    handle: Rectangle {
                        x: accentSatSlider.leftPadding + accentSatSlider.visualPosition * (accentSatSlider.availableWidth - width)
                        y: accentSatSlider.availableHeight / 2 - height / 2
                        width: 16 * root.s
                        height: 16 * root.s
                        radius: width / 2
                        color: root.sliderKnob
                        border.width: 2.5 * root.s
                        border.color: root.sliderKnobRing
                    }
                }
            }

            Item {
                width: parent.width
                height: Math.max(34 * root.s, accentHexField.implicitHeight)

                Rectangle {
                    id: accentPickSwatch
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34 * root.s
                    height: 34 * root.s
                    radius: 9 * root.s
                    color: root.accentColorValue
                    border.width: 1
                    border.color: Theme.border
                    Behavior on color { ColorAnimation { duration: Motion.fast } }
                }

                Text {
                    id: accentHexHint
                    anchors.left: accentPickSwatch.right
                    anchors.leftMargin: 12 * root.s
                    anchors.verticalCenter: parent.verticalCenter
                    text: "#"
                    color: Theme.faint
                    font.family: Theme.font
                    font.pixelSize: 14 * root.s
                    font.weight: Font.DemiBold
                }

                TextField {
                    id: accentHexField
                    anchors.left: accentHexHint.right
                    anchors.leftMargin: 6 * root.s
                    anchors.right: parent.right
                    anchors.rightMargin: 12 * root.s
                    anchors.verticalCenter: parent.verticalCenter
                    background: null
                    padding: 0
                    color: Theme.cream
                    font.family: Theme.font
                    font.pixelSize: 13 * root.s
                    font.features: { "tnum": 1 }
                    selectByMouse: true
                    selectionColor: Theme.verm
                    maximumLength: 6

                    onActiveFocusChanged: if (!activeFocus) text = "";

                    function commit() {
                        var c = Theme.parseHex(text);
                        if (c) {
                            Flags.accentOverride = Theme.hexUpper(c);
                            accentHueSlider.value = root.accentHue01;
                            accentSatSlider.value = root.accentSat01;
                        }
                        text = "";
                        focus = false;
                    }

                    onAccepted: commit()
                    onEditingFinished: commit()

                    Keys.onPressed: (e) => {
                        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                            commit();
                            e.accepted = true;
                        } else if (e.key === Qt.Key_Space) {
                            e.accepted = true;
                        }
                    }
                }

                Rectangle {
                    anchors.left: accentHexField.left
                    anchors.right: accentHexField.right
                    anchors.top: accentHexField.bottom
                    anchors.topMargin: 3 * root.s
                    height: 1
                    color: Theme.faint
                    opacity: accentHexField.activeFocus ? 0.7 : 0.18
                    Behavior on opacity { NumberAnimation { duration: Motion.standard; easing.type: Motion.easeStandard } }
                }
            }
        }
    }

}