import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "designs"

Rectangle {
    id: root

    required property LockContext context
    required property var lockSurface
    readonly property string home: Quickshell.env("HOME")
    readonly property string userName: context.userName
    property string avatarPath: ""
    readonly property string facePath: {
        const t = avatarPath.trim();
        if (t === "")
            return "";
        if (t === "~")
            return home;
        if (t.indexOf("~/") === 0)
            return home + t.slice(1);
        return t;
    }
    readonly property bool avatarWanted: facePath.length > 0
    readonly property string lockShot: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/ukishima/lock-shot.jpg"
    readonly property string stateWallpaper: (Quickshell.env("XDG_STATE_HOME") || (home + "/.local/state")) + "/ukishima/wallpaper"
    readonly property string wallpaperFallback: home + "/Pictures/Wallpapers/current_wallpaper.jpg"
    property string currentWallpaper: ""
    property string customWallpaperPath: ""
    readonly property string customWallpaper: {
        let t = customWallpaperPath.trim();
        if (t.indexOf("file://") === 0)
            t = t.slice(7);
        if (t === "")
            return "";
        if (t === "~")
            return home;
        if (t.indexOf("~/") === 0)
            return home + t.slice(1);
        return t;
    }
    readonly property string desktopWallpaper: currentWallpaper.length > 0 ? currentWallpaper : wallpaperFallback
    readonly property bool customWallpaperMode: background === "custom" && customWallpaper.length > 0
    readonly property string wallpaperSource: customWallpaperMode ? customWallpaper : desktopWallpaper
    readonly property bool wallpaperIsVideo: /\.(mp4|webm|mkv|mov)$/i.test(wallpaperSource)
    readonly property bool wallpaperIsGif: /\.gif$/i.test(wallpaperSource)

    readonly property string wallpaperCache: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/ukishima/wallpapers"
    readonly property string screenName: lockSurface && lockSurface.screen ? lockSurface.screen.name : ""
    readonly property string customWallpaperStill: wallpaperCache + "/lock-wallpaper-still.png"
    readonly property var desktopBackdropCandidates: {
        if (!/\.(mp4|webm|mkv|mov)$/i.test(desktopWallpaper))
            return ["file://" + desktopWallpaper];
        var base = wallpaperCache + "/wallpaper-still";
        var list = ["file://" + base + ".png"];
        if (screenName.length > 0)
            list.push("file://" + base + "-" + screenName + ".png");
        list.push("file://" + lockShot);
        return list;
    }
    readonly property var videoBackdropCandidates: {
        if (!customWallpaperMode)
            return desktopBackdropCandidates;
        if (!wallpaperIsVideo)
            return ["file://" + customWallpaper].concat(desktopBackdropCandidates);
        var list = ["file://" + customWallpaperStill, "file://" + lockShot];
        return list.concat(desktopBackdropCandidates);
    }

    function reportWallpaper(how) {
        console.log("[lock] wallpaper " + how + ": mode=" + background
            + " state=" + stateWallpaper
            + " current=" + (currentWallpaper || "<empty>")
            + " using=" + (wallpaperIsVideo ? root.videoBackdropCandidates[0] + " (video still)" : wallpaperSource)
            + " fallbackUsed=" + (currentWallpaper.length === 0));
        root.reportCapture(how);
    }

    function reportCapture(why) {
        if (background !== "capture")
            return;
        let layer;
        if (grimShot.status === Image.Ready)
            layer = "grim screenshot " + lockShot + " (loaded, blur=" + blurMax + ")";
        else if (bgShot.hasContent)
            layer = "live screencopy blur=" + blurMax;
        else if (grimSource === "")
            layer = "no capture file — showing wallpaper " + wallpaperSource;
        else
            layer = "NO CAPTURE (" + lockShot + " status=" + grimShot.status + ") — showing wallpaper " + wallpaperSource;
        if (root.captureLogged)
            return;
        root.captureLogged = true;
        console.log("[lock] capture " + why + ": " + layer);
    }

    property bool captureLogged: false

    readonly property var theme: lockTheme
    readonly property bool fieldInError: context.showFailure
    property bool use12h: false
    property bool batteryShimmerOn: true
    property bool reduceMotion: false
    property int wallpaperFps: 60
    property bool showAvatar: true
    property bool showWifi: true
    property bool showBattery: true
    property bool showMedia: true
    property int blurMax: 64
    property string background: "capture"
    property string styleLock: "default"
    readonly property bool wallpaperMode: background === "wallpaper" || background === "custom"

    readonly property real designVeil: {
        if (styleLock === "default" || background !== "capture")
            return 0;
        return 0.34 * Math.max(0, Math.min(1, (48 - blurMax) / 48));
    }

    readonly property string grimSource: "file://" + lockShot

    onBackgroundChanged: {
        root.captureLogged = false;
        root.reportCapture("mode=" + background);
        root.evaluateBackdrop();
        root.maybeCompose();
    }

    onStyleLockChanged: {
        root.evaluateDesign();
        root.maybeCompose();
    }

    function syncWallpaperState() {
        try {
            const p = wallpaperState.text().trim();
            if (p.length > 0) {
                root.currentWallpaper = p;
                root.wallpaperReady = true;
            }
        } catch (e) {
        }
    }

    function syncSharedFlags() {
        try {
            var shared = JSON.parse(sharedFlags.text());
            if (shared && typeof shared.time12h === "boolean")
                root.use12h = shared.time12h;

            root.batteryShimmerOn = (!shared || shared.batteryShimmer !== false) && (!shared || shared.reduceMotion !== true);

            if (shared && typeof shared.reduceMotion === "boolean")
                root.reduceMotion = shared.reduceMotion;

            if (shared && typeof shared.wallpaperFps === "number" && shared.wallpaperFps > 0)
                root.wallpaperFps = Math.max(1, Math.min(120, Math.round(shared.wallpaperFps)));

            if (shared && typeof shared.lockShowAvatar === "boolean")
                root.showAvatar = shared.lockShowAvatar;

            if (shared && typeof shared.lockShowWifi === "boolean")
                root.showWifi = shared.lockShowWifi;

            if (shared && typeof shared.lockShowBattery === "boolean")
                root.showBattery = shared.lockShowBattery;

            if (shared && typeof shared.lockShowMedia === "boolean")
                root.showMedia = shared.lockShowMedia;

            if (shared && typeof shared.lockBlur === "number")
                root.blurMax = shared.lockBlur;

            if (shared && typeof shared.lockAvatarPath === "string")
                root.avatarPath = shared.lockAvatarPath;

            if (shared && typeof shared.lockWallpaperPath === "string")
                root.customWallpaperPath = shared.lockWallpaperPath;

            if (shared && ["capture", "wallpaper", "custom", "solid"].indexOf(shared.lockBackground) >= 0)
                root.background = shared.lockBackground;

            if (shared && ["default", "relay", "folio", "editorial", "phase", "spine", "reactive"].indexOf(shared.styleLock) >= 0)
                root.styleLock = shared.styleLock;
            return true;
        } catch (e) {
            return false;
        }
    }

    LockTheme {
        id: lockTheme
        active: context.faceScanning || context.faceVerified
            || context.fingerScanning || context.fingerVerified
    }

    FileView {
        id: sharedFlags

        path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/ukishima/flags.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onLoaded: {
            root.flagsReady = true;
            root.syncSharedFlags();
            root.evaluateDesign();
            root.evaluateBackdrop();
            root.maybeCompose();
        }
        onFileChanged: reload()
        onLoadFailed: {
            root.flagsReady = true;
            root.use12h = false;
            root.batteryShimmerOn = true;
            root.wallpaperFps = 60;
            root.showAvatar = true;
            root.showWifi = true;
            root.showBattery = true;
            root.showMedia = true;
            root.blurMax = 64;
            root.background = "capture";
            root.avatarPath = "";
            root.customWallpaperPath = "";
            root.styleLock = "default";
            root.evaluateDesign();
            root.evaluateBackdrop();
            root.maybeCompose();
        }
    }

    FileView {
        id: wallpaperState

        path: root.stateWallpaper
        blockLoading: true
        watchChanges: true
        printErrors: false
        onLoaded: {
            root.currentWallpaper = text().trim();
            if (wallpaperShot)
                wallpaperShot.candidate = 0;
            root.wallpaperReady = true;
            root.reportWallpaper("loaded");
            root.evaluateBackdrop();
            root.maybeCompose();
        }
        onFileChanged: reload()
        onLoadFailed: {
            root.currentWallpaper = "";
            if (wallpaperShot)
                wallpaperShot.candidate = 0;
            root.wallpaperReady = true;
            root.reportWallpaper("load-failed");
            root.evaluateBackdrop();
            root.maybeCompose();
        }
    }

    color: "#0b0d0c"
    focus: true
    Keys.onPressed: (event) => {
        if (context.unlockInProgress)
            return ;
        if (event.key === Qt.Key_Escape) {
            context.currentText = "";
            event.accepted = true;
            return ;
        }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            context.tryUnlock();
            event.accepted = true;
            return ;
        }
        if (event.key === Qt.Key_Backspace) {
            context.currentText = context.currentText.slice(0, -1);
            event.accepted = true;
            return ;
        }
        if (event.key === Qt.Key_Space) {
            context.currentText += " ";
            event.accepted = true;
            return ;
        }
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return ;
        const t = event.text;
        if (t && t.length > 0) {
            let clean = true;
            for (let i = 0; i < t.length; i++) {
                const c = t.charCodeAt(i);
                if ((c < 0x20 && c !== 0x09) || (c >= 0x7f && c <= 0x9f)) {
                    clean = false;
                    break;
                }
            }
            if (clean) {
                context.currentText += t;
                event.accepted = true;
            }
        }
    }
    readonly property bool closing: context.closing
    readonly property real s: Math.max(0.55, Math.min(1.35, Math.min(width / 1920, height / 1200)))
    property real release: 0
    readonly property int releaseMs: 420
    readonly property real releaseEase: {
        const t = Math.max(0, Math.min(1, root.release));
        return 1 - Math.pow(1 - t, 3);
    }

    onClosingChanged: {
        if (closing)
            releaseAnim.start();
    }

    NumberAnimation {
        id: releaseAnim

        target: root
        property: "release"
        from: 0
        to: 1
        duration: root.reduceMotion ? 0 : root.releaseMs
        easing.type: Easing.Linear
    }

    property bool composed: false
    property bool flagsReady: false
    property bool wallpaperReady: false
    property bool backdropReady: false
    property bool designReady: false

    function evaluateBackdrop() {
        if (root.background === "solid") {
            root.backdropReady = true;
            return;
        }
        if (root.wallpaperMode) {
            root.backdropReady = wallpaperShot.status === Image.Ready
                || wallpaperShot.status === Image.Error;
            return;
        }
        root.backdropReady = grimShot.status === Image.Ready
            || grimShot.status === Image.Error
            || bgShot.hasContent;
    }

    function evaluateDesign() {
        if (root.styleLock === "default") {
            root.designReady = true;
            return;
        }
        root.designReady = designLoader.status === Loader.Ready
            || designLoader.status === Loader.Error;
    }

    function maybeCompose() {
        if (root.composed)
            return;
        if (root.flagsReady && root.wallpaperReady
            && root.backdropReady && root.designReady)
            settleTimer.start();
    }

    Timer {
        id: settleTimer

        interval: 32
        repeat: false
        onTriggered: root.composed = true
    }

    Timer {
        running: true
        interval: 1200
        repeat: false
        onTriggered: root.composed = true
    }

    property real entrance: 0
    readonly property int entranceMs: 380

    function stage(from, to, peak) {
        const u = Math.max(0, Math.min(1, (root.entrance - from) / (to - from)));
        return (1 - Math.pow(1 - u, 3)) * peak;
    }

    onComposedChanged: {
        if (composed)
            startEntrance();
    }

    property bool entranceStarted: false

    function startEntrance() {
        if (entranceStarted)
            return;
        entranceStarted = true;
        if (reduceMotion) {
            entrance = 1;
            return;
        }
        showAnim.start();
    }

    NumberAnimation {
        id: showAnim

        target: root
        property: "entrance"
        from: 0
        to: 1
        duration: root.entranceMs
        easing.type: Easing.Linear
    }

    readonly property real held: {
        const t = Math.max(0, Math.min(1, root.release));
        return 1 - Math.pow(t, 1.5);
    }

    readonly property real backdropHeld: root.composed ? root.held : 0

    function blurAt(p) {
        const t = Math.max(0, Math.min(1, p));
        const b = root.blurMax;
        const steps = [ [0.0, 1.0], [0.04, 0.75], [0.14, 0.50], [0.22, 0.375],
            [0.38, 0.25], [0.47, 0.1875], [0.59, 0.125], [0.75, 0.0625],
            [0.84, 0.03125], [1.0, 0.0] ];
        if (t <= steps[0][0])
            return b * steps[0][1];
        for (let i = 1; i < steps.length; ++i) {
            if (t <= steps[i][0]) {
                const lo = steps[i - 1];
                const hi = steps[i];
                const f = (t - lo[0]) / (hi[0] - lo[0]);
                return b * (lo[1] + f * (hi[1] - lo[1]));
            }
        }
        return 0;
    }

    Component.onCompleted: {
        root.flagsReady = root.syncSharedFlags();
        root.syncWallpaperState();
        root.evaluateBackdrop();
        root.evaluateDesign();
        if (root.flagsReady && root.wallpaperReady
            && root.backdropReady && root.designReady)
            root.composed = true;
        else
            root.maybeCompose();
        console.log("[lock] compose " + (root.composed ? "first-frame" : "deferred")
            + ": style=" + root.styleLock + " background=" + root.background
            + " design=" + designLoader.status + " wallpaper=" + wallpaperShot.status
            + " flags=" + root.flagsReady + " backdrop=" + root.backdropReady);
        Qt.callLater(() => reportWallpaper("startup"));
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        hoverEnabled: true
        onEntered: {
            if (!root.activeFocus && !context.unlockInProgress)
                root.forceActiveFocus();
        }
    }

    Item {
        id: bgLayer

        anchors.fill: parent
        opacity: 1

        Image {
            id: grimShot

            anchors.fill: parent
            source: root.grimSource
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
            cache: false
            visible: root.background === "capture" || root.wallpaperMode
                || (root.background === "solid" && root.release > 0)
            opacity: root.background === "solid" ? root.release : 1

            onStatusChanged: {
                root.reportCapture("grimShot status=" + status);
                root.evaluateBackdrop();
                root.maybeCompose();
            }
        }


        ScreencopyView {
            id: bgShot

            anchors.fill: parent
            captureSource: root.lockSurface ? root.lockSurface.screen : null
            live: false
            visible: root.background === "capture" && grimShot.status !== Image.Ready && hasContent
            onHasContentChanged: {
                root.evaluateBackdrop();
                root.maybeCompose();
            }
        }

        MultiEffect {
            id: bgBlur

            anchors.fill: parent
            source: grimShot.status === Image.Ready ? grimShot : bgShot
            visible: root.background === "capture" && (grimShot.status === Image.Ready || bgShot.hasContent)
            autoPaddingEnabled: false
            blurEnabled: root.composed && root.blurAt(root.release) > 0
            blur: 1
            blurMax: root.blurAt(root.release)
            blurMultiplier: 1
            saturation: -0.08 * root.backdropHeld
            brightness: -0.06 * root.backdropHeld
        }

        AnimatedImage {
            id: wallpaperShot

            anchors.fill: parent
            visible: root.wallpaperMode
                || (root.background === "capture" && grimShot.status !== Image.Ready && !bgShot.hasContent)
            opacity: root.wallpaperMode && grimShot.status === Image.Ready
                ? root.stage(0, 0.45, 1) * (1 - root.release)
                : 1
            playing: root.wallpaperIsGif && root.wallpaperMode && !root.reduceMotion
            property int candidate: 0
            source: root.videoBackdropCandidates[Math.min(wallpaperShot.candidate, root.videoBackdropCandidates.length - 1)]
            onStatusChanged: {
                if (status === Image.Error && candidate < root.videoBackdropCandidates.length - 1)
                    candidate++;
                root.evaluateBackdrop();
                root.maybeCompose();
            }
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: root.lockSurface && root.lockSurface.screen
                ? root.lockSurface.screen.width : 1920
            sourceSize.height: root.lockSurface && root.lockSurface.screen
                ? root.lockSurface.screen.height : 1080
            asynchronous: false
            cache: true
            smooth: true
        }

        Loader {
            id: videoBackdrop

            anchors.fill: parent
            active: root.composed && root.wallpaperMode
                && root.wallpaperIsVideo && !root.reduceMotion
            source: "LockVideo.qml"
            opacity: wallpaperShot.opacity
            onLoaded: {
                item.source = Qt.binding(() => "file://" + root.wallpaperSource)
                item.fps = Qt.binding(() => root.wallpaperFps)
            }
        }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: 0.3 * root.backdropHeld
        }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: root.designVeil * root.backdropHeld
            visible: opacity > 0
        }

        Rectangle {
            anchors.fill: parent
            opacity: root.backdropHeld

            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Qt.rgba(0, 0, 0, 0.18)
                }

                GradientStop {
                    position: 0.3
                    color: Qt.rgba(0, 0, 0, 0)
                }

                GradientStop {
                    position: 0.72
                    color: Qt.rgba(0, 0, 0, 0)
                }

                GradientStop {
                    position: 1
                    color: Qt.rgba(0, 0, 0, 0.3)
                }

            }

        }

    }

    ColumnLayout {
        id: clockCol

        visible: root.styleLock === "default"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: parent.height * 0.13
        spacing: 4
        opacity: root.stage(40 / root.entranceMs, 240 / root.entranceMs, 1) * root.held

        transform: Translate {
            y: -22 * (1 - root.stage(40 / root.entranceMs, 320 / root.entranceMs, 1)) - 72 * root.releaseEase
        }

        Label {
            id: dateLabel

            property var now: new Date()

            Layout.alignment: Qt.AlignHCenter
            text: now.toLocaleDateString(Qt.locale(), "dddd, MMMM d")
            color: "#ffffff"
            opacity: 0.88
            font.family: "Adwaita Sans"
            font.pointSize: 12
            font.weight: Font.Medium
            renderType: Text.NativeRendering

            Timer {
                running: true
                interval: 15000
                repeat: true
                onTriggered: dateLabel.now = new Date()
            }

        }

        Label {
            id: timeLabel

            property var now: new Date()

            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatTime(timeLabel.now, root.use12h ? "h:mm AP" : "HH:mm")
            color: "#f2f2f2"
            opacity: 0.96
            font.family: "Adwaita Sans"
            font.pointSize: 92
            font.weight: Font.Bold
            font.letterSpacing: -4
            lineHeight: 0.95
            scale: 1
            renderType: Text.NativeRendering

            Timer {
                running: true
                interval: 1000
                repeat: true
                onTriggered: timeLabel.now = new Date()
            }

        }

    }

    LockBattery {
        id: lockBattery

        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 26
        anchors.rightMargin: 28
        opacity: root.stage(120 / root.entranceMs, 320 / root.entranceMs, 1) * root.held
        transform: Translate {
            y: -72 * root.releaseEase
        }
        visible: root.styleLock === "default" && root.showBattery && present
        shimmerOn: root.batteryShimmerOn
    }

    LockWifi {
        id: lockWifi

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 26
        anchors.leftMargin: 28
        opacity: root.stage(120 / root.entranceMs, 320 / root.entranceMs, 0.9) * root.held
        transform: Translate {
            y: -72 * root.releaseEase
        }
        visible: root.styleLock === "default" && root.showWifi
    }

    component DotItem: Item {
        id: dot

        required property int index

        implicitWidth: dotList.implicitHeight
        implicitHeight: dotList.implicitHeight

        Rectangle {
            id: dotRect

            anchors.centerIn: parent
            width: dotList.implicitHeight * 0.8
            height: dotList.implicitHeight * 0.8
            radius: width / 2
            color: "#ffffff"
            opacity: 0
            scale: 0.6

            ParallelAnimation {
                id: initAnim

                running: true

                NumberAnimation {
                    target: dotRect
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 130
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: dotRect
                    property: "scale"
                    from: 0.6
                    to: 1
                    duration: 130
                    easing.type: Easing.OutCubic
                }
            }

            SequentialAnimation {
                id: removeAnim

                PropertyAction {
                    target: dot
                    property: "ListView.delayRemove"
                    value: true
                }
                ParallelAnimation {
                    NumberAnimation {
                        target: dotRect
                        property: "opacity"
                        to: 0
                        duration: 130
                        easing.type: Easing.InCubic
                    }
                    NumberAnimation {
                        target: dotRect
                        property: "scale"
                        to: 0.5
                        duration: 130
                    }
                }
                PropertyAction {
                    target: dot
                    property: "ListView.delayRemove"
                    value: false
                }
            }
        }
    }

    ColumnLayout {
        id: authCol

        visible: root.styleLock === "default"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 72
        spacing: 9
        opacity: root.stage(80 / root.entranceMs, 280 / root.entranceMs, 1) * root.held

        transform: Translate {
            y: 26 * (1 - root.stage(80 / root.entranceMs, 360 / root.entranceMs, 1)) - 72 * root.releaseEase
        }

        Item {
            id: avatarBox

            Layout.alignment: Qt.AlignHCenter
            width: 64
            height: 64
            visible: root.showAvatar

            ClippingRectangle {
                anchors.fill: parent
                radius: 32
                color: "#232323"

                Image {
                    id: faceImg

                    anchors.fill: parent
                    source: root.avatarWanted ? "file://" + root.facePath : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                }

                Label {
                    id: fallback

                    anchors.centerIn: parent
                    visible: !root.avatarWanted || faceImg.status === Image.Error
                    text: ""
                    color: "#d8d8d8"
                    font.family: "JetBrainsMono NFM"
                    font.pointSize: 20
                }

            }

            Rectangle {
                anchors.fill: parent
                radius: 32
                color: "transparent"
                border.color: Qt.rgba(1, 1, 1, 0.35)
                border.width: 1
            }

        }

        Label {
            Layout.alignment: Qt.AlignHCenter
            text: root.userName
            color: "#ffffff"
            opacity: 0.9
            font.family: "Adwaita Sans"
            font.pointSize: 10
            font.weight: Font.Medium
        }

        Rectangle {
            id: pillBg

            Layout.alignment: Qt.AlignHCenter
            implicitWidth: context.currentText.length > 0 ? 268 : 208
            implicitHeight: 40
            Behavior on implicitWidth {
                NumberAnimation {
                    duration: 450
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [0.05, 0.7, 0.1, 1]
                }
            }
            Behavior on implicitHeight {
                NumberAnimation {
                    duration: 300
                    easing.type: Easing.OutCubic
                }
            }
            radius: 19
            color: context.showFailure ? Qt.rgba(1, 0.42, 0.42, 0.16) : Qt.rgba(1, 1, 1, 0.14)
            border.color: context.showFailure ? "#ff7a7a" : (root.activeFocus ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(1, 1, 1, 0.18))
            border.width: 1

            SequentialAnimation {
                id: shake

                NumberAnimation {
                    target: pillBg
                    property: "x"
                    to: -12
                    duration: 60
                    easing.type: Easing.OutQuad
                }

                NumberAnimation {
                    target: pillBg
                    property: "x"
                    to: 10
                    duration: 80
                    easing.type: Easing.InOutQuad
                }

                NumberAnimation {
                    target: pillBg
                    property: "x"
                    to: -6
                    duration: 80
                    easing.type: Easing.InOutQuad
                }

                NumberAnimation {
                    target: pillBg
                    property: "x"
                    to: 0
                    duration: 80
                    easing.type: Easing.OutQuad
                }

            }

            Connections {
                function onShowFailureChanged() {
                    if (root.context.showFailure)
                        shake.start();

                }

                target: root.context
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 4

                Item {
                    Layout.preferredWidth: 26
                    Layout.preferredHeight: 26
                    Layout.alignment: Qt.AlignVCenter

                    Label {
                        anchors.centerIn: parent
                        visible: !context.unlockInProgress
                        text: "\uf023"
                        color: root.fieldInError ? "#ff7a7a" : Qt.rgba(1, 1, 1, 0.6)
                        font.family: "JetBrainsMono NFM"
                        font.pointSize: 11

                        Behavior on color {
                            ColorAnimation {
                                duration: 180
                            }

                        }

                    }

                    BusyIndicator {
                        anchors.centerIn: parent
                        visible: context.unlockInProgress
                        running: visible
                        implicitWidth: 15
                        implicitHeight: 15
                    }

                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    Label {
                        id: pillPlaceholder

                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: 1
                        text: root.fieldInError ? "Incorrect password" : "Enter password"
                        color: root.fieldInError ? "#ff7a7a" : Qt.rgba(1, 1, 1, 0.5)
                        font.family: "Adwaita Sans"
                        font.pointSize: 9
                        opacity: context.currentText.length > 0 || context.unlockInProgress ? 0 : 1

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 160
                                easing.type: Easing.OutCubic
                            }

                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: 180
                            }

                        }

                    }

                    ListView {
                        id: dotList
                        readonly property int fullWidth: count * (implicitHeight + spacing)

                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: implicitWidth > parent.width ? -(implicitWidth - parent.width) / 2 : 0
                        implicitWidth: fullWidth
                        implicitHeight: 12
                        orientation: Qt.Horizontal
                        spacing: 6
                        interactive: false
                        visible: !context.unlockInProgress

                        model: ScriptModel {
                            values: context.currentText.split("")
                        }

                        delegate: DotItem {
                        }

                    }

                }

                LockFaceButton {
                    Layout.preferredWidth: visible ? 26 : 0
                    Layout.preferredHeight: 26
                    Layout.alignment: Qt.AlignVCenter
                    visible: context.faceAvailable
                    active: context.faceScanning
                    ink: "#ffffff"
                    muted: Qt.rgba(1, 1, 1, 0.6)
                    accent: root.theme.accent
                    line: Qt.rgba(1, 1, 1, 0.24)
                    onActivated: context.engage()
                }

                Item {
                    id: enterButton

                    Layout.preferredWidth: 26
                    Layout.preferredHeight: 26
                    Layout.alignment: Qt.AlignVCenter
                    visible: !context.unlockInProgress

                    Rectangle {
                        id: enterCircle

                        anchors.fill: parent
                        radius: width / 2
                        color: context.currentText.length > 0 ? Qt.rgba(1, 1, 1, 0.92) : Qt.rgba(1, 1, 1, 0.22)
                        scale: context.currentText.length === 0 ? 0.62 : enterMouse.pressed ? 0.6 : enterMouse.containsMouse ? 0.8 : 0.7

                        Behavior on color {
                            ColorAnimation {
                                duration: 200
                            }

                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: 160
                                easing.type: Easing.OutCubic
                            }

                        }

                        Label {
                            anchors.centerIn: parent
                            text: "\ue862"
                            font.family: "JetBrainsMono NFM"
                            font.pointSize: 10
                            color: context.currentText.length > 0 ? "#14181a" : Qt.rgba(1, 1, 1, 0.75)

                            Behavior on color {
                                ColorAnimation {
                                    duration: 200
                                }

                            }

                        }

                        MouseArea {
                            id: enterMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: context.currentText.length > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                if (context.currentText.length > 0)
                                    context.tryUnlock();

                            }

                        }

                    }

                }

            }

            Item {
                id: authShimmer

                anchors.centerIn: parent
                width: authBase.implicitWidth
                height: authBase.implicitHeight
                opacity: context.unlockInProgress ? 1 : 0
                visible: opacity > 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 160
                        easing.type: Easing.OutCubic
                    }

                }

                Label {
                    id: authBase

                    anchors.centerIn: parent
                    text: "Authenticating"
                    color: Qt.rgba(1, 1, 1, 0.45)
                    font.family: "Adwaita Sans"
                    font.pointSize: 9
                    renderType: Text.NativeRendering
                }

                Item {
                    id: sheenMover

                    width: Math.max(60, authShimmer.width * 0.5)
                    height: authShimmer.height

                    readonly property real coreWidth: Math.max(24, authShimmer.width * 0.22)

                    Item {
                        anchors.fill: parent
                        clip: true

                        Label {
                            y: (authShimmer.height - implicitHeight) / 2
                            x: (authShimmer.width - implicitWidth) / 2 - sheenMover.x
                            width: implicitWidth
                            height: implicitHeight
                            text: "Authenticating"
                            color: "#ffffff"
                            opacity: 0.45
                            font.family: "Adwaita Sans"
                            font.pointSize: 9
                            renderType: Text.NativeRendering
                        }

                    }

                    Item {
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: sheenMover.coreWidth
                        clip: true

                        Label {
                            y: (authShimmer.height - implicitHeight) / 2
                            x: (authShimmer.width - implicitWidth) / 2 - sheenMover.x - (sheenMover.width - sheenMover.coreWidth) / 2
                            width: implicitWidth
                            height: implicitHeight
                            text: "Authenticating"
                            color: "#ffffff"
                            font.family: "Adwaita Sans"
                            font.pointSize: 9
                            renderType: Text.NativeRendering
                        }

                    }

                    SequentialAnimation on x {
                        loops: Animation.Infinite
                        running: authShimmer.visible
                        PauseAnimation {
                            duration: 250
                        }

                        NumberAnimation {
                            from: -sheenMover.width
                            to: authShimmer.width
                            duration: 2000
                            easing.type: Easing.Linear
                        }

                    }

                }

            }

            Behavior on border.color {
                ColorAnimation {
                    duration: 180
                }

            }

            Behavior on color {
                ColorAnimation {
                    duration: 180
                }

            }

        }

    }

    LockMedia {
        id: lockMedia

        host: root
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: clockCol.bottom
        anchors.topMargin: 28
        opacity: root.stage(120 / root.entranceMs, 320 / root.entranceMs, 1) * root.held
        transform: Translate {
            y: -72 * root.releaseEase
        }
        visible: root.styleLock === "default"
    }

    LockFaceSurface {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 14 * root.s
        z: 40
        s: root.s
        theme: root.theme
        available: context.faceAvailable
        scanning: context.faceScanning
        verified: context.faceVerified
        failures: context.faceFailures
        reduceMotion: root.reduceMotion
    }

    LockFaceSurface {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 14 * root.s
        z: 40
        s: root.s
        theme: root.theme
        fingerprint: true
        available: context.fingerAvailable && !context.faceScanning && !context.faceVerified
        scanning: context.fingerScanning
        verified: context.fingerVerified
        failures: context.fingerFailures
        reduceMotion: root.reduceMotion
    }

    Loader {
        id: designLoader

        anchors.fill: parent
        transform: Translate {
            y: -72 * root.releaseEase
        }
        active: root.styleLock !== "default"
        sourceComponent: root.styleLock === "relay" ? relayLock
            : root.styleLock === "folio" ? folioLock
            : root.styleLock === "editorial" ? editorialLock
            : root.styleLock === "phase" ? phaseLock
            : root.styleLock === "spine" ? spineLock
            : root.styleLock === "reactive" ? reactiveLock
            : null
        onStatusChanged: {
            root.evaluateDesign();
            root.maybeCompose();
        }
    }

    Component { id: relayLock; LockRelay { host: root } }
    Component { id: folioLock; LockFolio { host: root } }
    Component { id: editorialLock; LockEditorial { host: root } }
    Component { id: phaseLock; LockPhase { host: root } }
    Component { id: spineLock; LockSpine { host: root } }
    Component { id: reactiveLock; LockReactive { host: root } }

    Timer {
        interval: 300
        running: true
        repeat: true
        onTriggered: {
            if (!root.activeFocus && !context.unlockInProgress)
                root.forceActiveFocus();

        }
    }

}
