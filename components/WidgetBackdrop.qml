pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import "../Singletons"

Item {
    id: bg

    function alphaColor(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
    function normDesign(v) {
        if (v === "glass" || v === "card")
            return "glass";
        if (v === "material" || v === "editorial")
            return "material";
        if (v === "paper" || v === "neon" || v === "gradient" || v === "aurora")
            return "paper";
        if (v === "retro" || v === "mono")
            return "retro";
        if (v === "brutal")
            return "brutal";
        return "minimal";
    }

    property real s: 1
    property var pal
    property string design: "minimal"
    readonly property string d: normDesign(design)
    readonly property bool glass: d === "glass"
    readonly property bool material: d === "material"
    readonly property bool paper: d === "paper"
    readonly property bool minimal: d === "minimal"
    readonly property bool retro: d === "retro"
    readonly property bool brutal: d === "brutal"
    readonly property bool minimalLight: bg.minimal && !bg.pal.dark

    Item {
        anchors.fill: parent
        visible: bg.minimalLight
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.16)
            shadowBlur: 0.45
            shadowVerticalOffset: 3 * bg.s
            shadowHorizontalOffset: 0
        }

        Rectangle {
            anchors.fill: parent
            radius: 16 * bg.s
            color: Qt.alpha(bg.pal.cardTop, 0.88)
            border.width: Math.max(1, 1 * bg.s)
            border.color: Qt.alpha(bg.pal.border, 0.7)
        }
    }

    Item {
        anchors.fill: parent
        visible: bg.glass
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.4)
            shadowBlur: 0.55
            shadowVerticalOffset: 5 * bg.s
            shadowHorizontalOffset: 0
        }

        LiquidGlass {
            anchors.fill: parent
            radius: 24 * bg.s
            style: "regular"
            materialOpacity: 0.64
            veil: 0.16
            borderColor: Qt.alpha(pal.cream, 0.16)
            topColor: pal.cardTop
            bottomColor: pal.cardBot
            accentColor: pal.vermLit
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 20 * bg.s
            anchors.rightMargin: 20 * bg.s
            anchors.topMargin: 1
            height: 1
            color: Qt.alpha(pal.cream, 0.22)
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: bg.material
        radius: 26 * bg.s
        border.width: 1
        border.color: Qt.alpha(pal.border, 0.9)
        gradient: Gradient {
            GradientStop { position: 0.0; color: pal.cardTop }
            GradientStop { position: 1.0; color: pal.cardBot }
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: parent.height * 0.45
            radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.alpha(pal.vermLit, 0.14) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
    }

    Item {
        anchors.fill: parent
        visible: bg.paper

        ClippingRectangle {
            anchors.fill: parent
            radius: 7 * bg.s
            contentInsideBorder: false
            color: pal.cardTop
            border.width: Math.max(1, 1.1 * bg.s)
            border.color: Qt.alpha(pal.border, 0.95)

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: Math.max(2, 2.6 * bg.s)
                color: pal.vermLit
                opacity: 0.92
            }
        }
    }

    ClippingRectangle {
        anchors.fill: parent
        visible: bg.retro
        radius: 10 * bg.s
        contentInsideBorder: false
        color: alphaColor(pal.cardBot, 0.94)
        border.width: Math.max(1, 1.2 * bg.s)
        border.color: alphaColor(pal.cream, 0.42)

        Canvas {
            id: dots
            anchors.fill: parent
            property color dot: pal.cream
            property real unit: bg.s
            onDotChanged: requestPaint()
            onUnitChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            Component.onCompleted: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const step = 10 * dots.unit;
                ctx.fillStyle = Theme.rgba(dots.dot, 0.13);
                for (let y = step / 2; y < height; y += step) {
                    for (let x = step / 2; x < width; x += step) {
                        ctx.beginPath();
                        ctx.arc(x, y, 1.05 * dots.unit, 0, Math.PI * 2);
                        ctx.fill();
                    }
                }
            }
        }
    }

    Item {
        anchors.fill: parent
        visible: bg.brutal

        Rectangle {
            x: 5 * bg.s
            y: 5 * bg.s
            width: bg.width - 5 * bg.s
            height: bg.height - 5 * bg.s
            radius: 2 * bg.s
            color: pal.vermLit
        }
        Rectangle {
            x: 0
            y: 0
            width: bg.width - 5 * bg.s
            height: bg.height - 5 * bg.s
            radius: 2 * bg.s
            color: pal.cream
            border.width: Math.max(1.5, 2.2 * bg.s)
            border.color: pal.cardBot
        }
    }
}
