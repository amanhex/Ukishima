pragma ComponentBehavior: Bound

import QtQuick
import "../Singletons"

Rectangle {
    id: glass

    property string style: "regular"
    property real materialOpacity: -1
    property real legacyOpacity: 1
    property real accent: 0.06
    property real sheenScale: 1
    property real veil: 0
    property color borderColor: Theme.border
    property bool hovered: false
    property bool pressed: false
    property bool active: false

    readonly property bool glassy: Flags.glass && !Theme.oled

    readonly property real veilAlpha: glass.glassy
        ? Math.min(0.3, glass.veil + 0.12 * (Flags.glassText || 0))
        : 0

    readonly property real styleTint: glass.materialOpacity >= 0 ? glass.materialOpacity
        : (glass.style === "clear" ? 0.62 : 0.78)

    readonly property real tintAlpha: {
        if (!glass.glassy)
            return glass.legacyOpacity;
        var a = glass.styleTint * Flags.pillOpacity;
        if (glass.hovered) a += 0.05;
        if (glass.pressed) a -= 0.06;
        if (glass.active)  a += 0.02;
        return Math.max(0.35, Math.min(0.95, a));
    }

    function blend(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a);
    }

    readonly property color accentColor: Theme.onGlow

    readonly property color tintTop: glass.glassy
        ? Qt.alpha(blend(Theme.cardTop, accentColor, accent * (glass.active ? 1.3 : 1)), tintAlpha)
        : Qt.alpha(Theme.cardTop, tintAlpha)
    readonly property color tintBot: glass.glassy
        ? Qt.alpha(blend(Theme.cardBot, accentColor, accent * 0.6), tintAlpha)
        : Qt.alpha(Theme.cardBot, tintAlpha)

    border.width: 1
    border.color: glass.borderColor

    gradient: Gradient {
        GradientStop { position: 0.0; color: glass.tintTop }
        GradientStop { position: 1.0; color: glass.tintBot }
    }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        topLeftRadius: parent.topLeftRadius
        topRightRadius: parent.topRightRadius
        bottomLeftRadius: parent.bottomLeftRadius
        bottomRightRadius: parent.bottomRightRadius
        visible: glass.glassy && glass.veilAlpha > 0
        color: Qt.rgba(0, 0, 0, glass.veilAlpha)
    }

    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 1
        anchors.leftMargin: parent.radius * 0.6
        anchors.rightMargin: parent.radius * 0.6
        height: 1
        color: glass.glassy ? "transparent" : Theme.sheen
    }
}