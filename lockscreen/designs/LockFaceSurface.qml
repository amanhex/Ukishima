import QtQuick
import QtQuick.Effects

Item {
    id: root

    property real s: 1
    property bool available: false
    property bool scanning: false
    property bool verified: false
    property int failures: 0
    property bool reduceMotion: false
    property bool fingerprint: false
    property var theme: null

    readonly property color accent: theme ? theme.accent : "#ff9a64"
    readonly property color accentBright: theme ? theme.accentBright : "#ffb38a"
    readonly property color danger: theme ? theme.danger : "#e0533f"
    readonly property color cream: theme ? theme.cream : "#ececec"
    readonly property color tintTop: theme ? theme.tintTop : "#171717"
    readonly property color tintBot: theme ? theme.tintBot : "#0c0c0e"
    readonly property real shadowOpacity: theme ? theme.shadowOpacity : 0.5
    readonly property bool glassy: theme ? theme.glassy : false
    readonly property real veilAlpha: theme ? theme.veilAlpha : 0
    readonly property color sheen: theme ? theme.sheen : Qt.rgba(0.925, 0.925, 0.925, 0.07)

    property bool open: false
    property bool error: false
    property real expand: 0
    property real check: 0
    property real shakeX: 0
    property bool successStarted: false

    readonly property real compactW: 140 * root.s
    readonly property real compactH: 36 * root.s
    readonly property real expandedW: 212 * root.s
    readonly property real expandedH: 104 * root.s
    readonly property real compactR: 18 * root.s
    readonly property real expandedR: 30 * root.s
    readonly property real content: Math.max(0, Math.min(1, (root.expand - 0.68) / 0.32))

    visible: root.available && (root.open || root.expand > 0.01)
    width: compactW + (expandedW - compactW) * expand
    height: compactH + (expandedH - compactH) * expand

    transform: Translate {
        x: root.shakeX * root.s
    }

    states: State {
        name: "open"
        when: root.open
        PropertyChanges {
            target: root
            expand: 1
        }
    }

    transitions: [
        Transition {
            from: ""
            to: "open"
            NumberAnimation {
                property: "expand"
                duration: root.reduceMotion ? 0 : 520
                easing.type: Easing.OutBack
                easing.overshoot: 1.12
            }
        },
        Transition {
            from: "open"
            to: ""
            NumberAnimation {
                property: "expand"
                duration: root.reduceMotion ? 0 : 190
                easing.type: Easing.InOutCubic
            }
        }
    ]

    function syncState() {
        if (!root.available) {
            root.open = false;
            root.error = false;
            root.successStarted = false;
            errorTimer.stop();
            successTimer.stop();
            checkAnim.stop();
            return ;
        }
        if (root.verified) {
            if (root.successStarted)
                return ;
            root.successStarted = true;
            root.open = true;
            root.error = false;
            errorTimer.stop();
            root.check = 0;
            checkAnim.restart();
            successTimer.restart();
            return ;
        }
        root.successStarted = false;
        root.open = root.scanning;
        if (!root.scanning) {
            root.error = false;
            errorTimer.stop();
        }
    }

    onAvailableChanged: syncState()
    onVerifiedChanged: syncState()
    onScanningChanged: syncState()
    onFailuresChanged: {
        if (root.failures > 0 && root.scanning && !root.verified && root.available) {
            root.open = true;
            root.error = true;
            errorTimer.restart();
            root.shakeX = 0;
            if (!root.reduceMotion)
                shakeAnim.restart();
        }
    }

    Timer {
        id: errorTimer

        interval: 520
        repeat: false
        onTriggered: root.error = false
    }

    Timer {
        id: successTimer

        interval: root.reduceMotion ? 120 : 240
        repeat: false
        onTriggered: root.open = false
    }

    NumberAnimation {
        id: checkAnim

        target: root
        property: "check"
        from: 0
        to: 1
        duration: root.reduceMotion ? 0 : 180
        easing.type: Easing.OutCubic
    }

    SequentialAnimation {
        id: shakeAnim

        NumberAnimation {
            target: root
            property: "shakeX"
            from: 0
            to: -5
            duration: 50
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: root
            property: "shakeX"
            from: -5
            to: 4.2
            duration: 55
            easing.type: Easing.InOutQuad
        }
        NumberAnimation {
            target: root
            property: "shakeX"
            from: 4.2
            to: -2.6
            duration: 55
            easing.type: Easing.InOutQuad
        }
        NumberAnimation {
            target: root
            property: "shakeX"
            from: -2.6
            to: 1.5
            duration: 50
            easing.type: Easing.InOutQuad
        }
        NumberAnimation {
            target: root
            property: "shakeX"
            from: 1.5
            to: 0
            duration: 50
            easing.type: Easing.OutQuad
        }
    }

    Rectangle {
        id: body

        anchors.fill: parent
        radius: root.compactR + (root.expandedR - root.compactR) * Math.max(0, Math.min(1.1, root.expand))

        gradient: Gradient {
            GradientStop {
                position: 0
                color: root.tintTop
            }

            GradientStop {
                position: 1
                color: root.tintBot
            }
        }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, root.shadowOpacity)
            shadowBlur: 0.7
            shadowVerticalOffset: 3 * root.s
        }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            visible: root.glassy && root.veilAlpha > 0
            color: Qt.rgba(0, 0, 0, root.veilAlpha)
        }

        Rectangle {
            x: parent.radius * 0.6
            y: 1
            width: Math.max(0, parent.width - parent.radius * 1.2)
            height: 1
            color: root.glassy ? "transparent" : root.sheen
        }
    }

    LockFaceGlyph {
        id: glyph

        anchors.centerIn: parent
        width: 88 * root.s
        height: width
        accent: root.accent
        accentBright: root.accentBright
        danger: root.danger
        cream: root.cream
        fingerprint: root.fingerprint
        active: root.open && !root.verified
        success: root.verified
        error: root.error
        check: root.check
        opacity: root.content
        scale: 0.8 + 0.2 * root.content
    }
}
