
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "Singletons"
import "components"
import "surfaces"

ShellRoot {
    id: root

    property string openMon: ""
    property string openSurface: ""
    property string peekMon: ""

    Binding {
        target: Sysmon
        property: "ambient"
        value: Flags.mainDisplay === "waybar"
            || (Flags.widgetsEnabled && (Flags.widgetSystem || Flags.widgetThermals || Flags.widgetStorage) && !Flags.gameMode)
    }

    Binding {
        target: Sysmon
        property: "ambientGpu"
        value: Flags.mainDisplay === "waybar"
            || (Flags.widgetsEnabled && (Flags.widgetSystem || Flags.widgetThermals) && !Flags.gameMode)
    }

    property bool weatherWidgetOn: Flags.widgetsEnabled && (Flags.widgetWeather || Flags.widgetForecast)
    onWeatherWidgetOnChanged: Weather.needed = weatherWidgetOn

    property int battNotifiedBelow: 100
    property bool fullBattNotified: false

    function battNote(urgency, summary, body) {
        battNoteProc.command = urgency.length > 0
            ? ["notify-send", "-a", "Ukishima", "-u", urgency, summary, body]
            : ["notify-send", "-a", "Ukishima", summary, body];
        battNoteProc.running = true;
    }

    function battCheck() {
        if (!Battery.present)
            return;
        if (!Battery.discharging || Battery.pct > 25) {
            root.battNotifiedBelow = 100;
            if (root.battRepeatTimer)
                root.battRepeatTimer.stop();
            return;
        }
        var levels = [[15, "critical"], [20, "normal"], [25, "normal"]];
        for (var i = 0; i < levels.length; i++) {
            if (Battery.pct <= levels[i][0] && levels[i][0] < root.battNotifiedBelow) {
                root.battNotifiedBelow = levels[i][0];
                var critical = levels[i][1] === "critical";
                root.battNote(critical ? "critical" : "normal",
                    critical ? "Battery critical" : "Low battery",
                    Battery.pct + "% remaining — plug in your charger"
                    + (critical ? " now." : " soon."));
                break;
            }
        }
        if (Battery.pct <= 15 && root.battRepeatTimer && !root.battRepeatTimer.running)
            root.battRepeatTimer.start();
    }

    function refresh() {
        Wm.refresh();
    }

    Component.onCompleted: {
        refresh();
        Devices.restore();
        void GameMode.active;
        root.battCheck();
        Weather.needed = root.weatherWidgetOn;
        wallpaperBootProc.running = true;
    }

    Process {
        id: wallpaperBootProc
        command: ["bash", Config.hyprPath("scripts", "wallpaper.sh"), "init"]
    }

    Process {
        id: battNoteProc
    }

    Timer {
        id: battRepeatTimer
        interval: 10 * 60 * 1000
        repeat: true
        onTriggered: {
            if (!Battery.present || !Battery.discharging || Battery.pct > 15) {
                stop();
                return;
            }
            root.battNote("critical", "Battery critical",
                Battery.pct + "% remaining — plug in your charger now.");
        }
    }

    Connections {
        target: Battery
        function onPctChanged() { root.battCheck(); }
        function onDischargingChanged() { root.battCheck(); }
        function onFullChanged() {
            if (!Battery.present)
                return;
            if (Battery.full && !root.fullBattNotified) {
                root.fullBattNotified = true;
                root.battNote("normal", "Battery full",
                    Battery.pct + "% — you can unplug.");
            } else if (!Battery.full) {
                root.fullBattNotified = false;
            }
        }
    }

    Timer {
        interval: 2500
        running: true
        onTriggered: updatedToast.running = true
    }
    Process {
        id: updatedToast
        command: ["sh", "-c",
            "m=\"${XDG_STATE_HOME:-$HOME/.local/state}/ukishima/updated\"; [ -f \"$m\" ] || exit 0; "
            + "b=$(cat \"$m\"); rm -f \"$m\"; "
            + "gdbus call --session --dest org.freedesktop.Notifications "
            + "--object-path /org/freedesktop/Notifications "
            + "--method org.freedesktop.Notifications.Notify "
            + "Pill 0 '' 'Pill updated' \"$b\" '[]' '{}' 5000 >/dev/null 2>&1"]
    }

    PanelWindow {
        id: inhibitWin
        visible: Flags.keepAwake
        implicitWidth: 1
        implicitHeight: 1
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "ukishima-inhibit"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        anchors { top: true; left: true }
        IdleInhibitor { window: inhibitWin; enabled: Flags.keepAwake }
    }

    Process {
        running: Flags.keepAwake
        command: ["systemd-inhibit", "--what=idle:sleep", "--who=Ukishima",
                  "--why=keep awake", "--mode=block", "sleep", "infinity"]
    }

    function toggleSurface(mon, surface) {
        if (!mon || mon.length === 0)
            mon = Wm.focusedScreenName();
        if (root.openMon === mon && root.openSurface === surface) {
            root.close();
            return;
        }
        root.openMon = mon;
        root.openSurface = surface;
    }

    function close() {
        root.openMon = "";
        root.openSurface = "";
    }

    function peek(mon) {
        root.peekMon = root.peekMon === mon ? "" : mon;
    }

    function fullscreenOn(name) {
        return Wm.fullscreenOn(name);
    }

    function dockBarShown(mon) {
        return Flags.dockEnabled && !root.fullscreenOn(mon) && !Flags.gameMode;
    }

    IpcHandler {
        target: "ukishima"
        function mixer(mon: string): void { root.toggleSurface(mon, "mixer"); }
        function sound(mon: string): void { root.toggleSurface(mon, "sound"); }
        function eq(): void { Sound.setEq(!Sound.eq); }
        function eqMode(name: string): void { Sound.pick(name); }
        function calendar(mon: string): void { root.toggleSurface(mon, "calendar"); }
        function launcher(mon: string): void {
            const m = (mon && mon.length > 0) ? mon : Wm.focusedScreenName();
            root.toggleSurface(m, "launcher");
        }
        function power(mon: string): void { root.toggleSurface(mon, "power"); }
        function notifications(mon: string): void { root.toggleSurface(mon, "link"); }
        function battery(mon: string): void { root.toggleSurface(mon, "battery"); }
        function recorder(mon: string): void { root.toggleSurface(mon, "recorder"); }
        function screenrec(mon: string): void { root.toggleSurface(mon, "recorder"); }
        function record(mon: string): void { root.toggleSurface(mon, "recorder"); }

        function quickRecord(mon: string): void {
            if (ScreenRec.recording) {
                ScreenRec.stop();
            } else if (ScreenRec.counting) {
                ScreenRec.cancel();
            } else if (ScreenRec.quickChoosing) {
                ScreenRec.quickChoosing = false;
                ScreenRec.quickScreenChoosing = false;
            } else {
                ScreenRec.quickMon = mon;
                ScreenRec.quickScreenChoosing = false;
                ScreenRec.quickChoosing = true;
            }
        }
        function gameMode(mon: string): void { Flags.gameMode = !Flags.gameMode; }
        function sysmon(mon: string): void { root.toggleSurface(mon, "sysmon"); }
        function system(mon: string): void { root.toggleSurface(mon, "sysmon"); }
        function clipboard(mon: string): void { root.toggleSurface(mon, "clipboard"); }
        function emoji(mon: string): void { root.toggleSurface(mon, "emoji"); }
        function scratch(mon: string): void { root.toggleSurface(mon, "scratch"); }
        function fileTray(mon: string): void { root.toggleSurface(mon, "filetray"); }
        function wallpaper(mon: string): void { root.toggleSurface(mon, "wallpaper"); }
        function utilities(mon: string): void { root.toggleSurface(mon, "utilities"); }
        function tools(mon: string): void { root.toggleSurface(mon, "utilities"); }

        function screenshot(mon: string): void {
            WifiShare.hide();
            root.close();
            Shot.region();
        }
        function screenshotScreen(mon: string): void {
            const m = (mon && mon.length > 0) ? mon : Wm.focusedScreenName();
            WifiShare.hide();
            root.close();
            Shot.screen(m);
        }
        function media(mon: string): void {
            if (Players.list.length > 0)
                root.toggleSurface(mon, "media");
        }
        function peek(mon: string): void { root.peek(mon); }
        function hide(): void {
            WifiShare.hide();
            root.close();
        }

        function wifiQr(mon: string): void {
            const m = (mon && mon.length > 0) ? mon : Wm.focusedScreenName();
            WifiShare.toggle(m, "");
        }

        function unloadAll(): void { Surfaces.unloadClosed(); }

        function page(mon: string, name: string): void { root.toggleSurface(mon, name); }

        function minimizeWindow(addr: string): void {
            Wm.minimizeWindow(addr);
        }
        function restoreWindow(arg: string): void {
            Wm.restoreWindow(arg);
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: reserve
            required property var modelData
            readonly property real s: modelData ? (modelData.height / 1080) * Flags.uiScale : 1
            readonly property real topGap: 8 * Flags.topGap * s
            readonly property real restFaceH: 44 * s

            readonly property real reservedH: (Flags.mainDisplay === "strip" || Flags.mainDisplay === "waybar")
                ? Math.max(0, restFaceH - 12 * (1 - Flags.appGap) * s)
                : Math.max(0, restFaceH + topGap - 12 * (1 - Flags.appGap) * s)

            readonly property real gameBarH: 34 * s

            readonly property bool monFullscreen: root.fullscreenOn(modelData.name)
            readonly property real bandH: monFullscreen ? 0 : (Flags.gameMode ? gameBarH : (Flags.autoHide ? 0 : reservedH))

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: bandH
            aboveWindows: true

            anchors { top: true; left: true; right: true }
            implicitHeight: bandH

            mask: emptyReserve
            Region { id: emptyReserve }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: dockReserve
            required property var modelData
            readonly property real s: modelData ? (modelData.height / 1080) * Flags.dockUiScale : 1
            readonly property real dockH: (Flags.dockMinimal ? 58 : 68) * s
            readonly property real dockLip: 4 * Flags.topGap * s
            readonly property real dockAir: 12 * Flags.dockGap * s
            readonly property real reservedH: dockH + dockLip + dockAir

            readonly property bool barShown: root.dockBarShown(modelData.name)

            readonly property real bandH: (barShown && !Flags.dockAutoHide && !DockState.empty) ? reservedH : 0

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: bandH
            aboveWindows: true

            anchors { bottom: true; left: true; right: true }
            implicitHeight: bandH

            mask: emptyDockReserve
            Region { id: emptyDockReserve }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: widgetWin
            required property var modelData

            readonly property real s: modelData ? (modelData.height / 1080) * Flags.uiScale : 1
            readonly property bool monFullscreen: root.fullscreenOn(modelData.name)
            readonly property bool shown: Flags.widgetsEnabled
                && (Flags.widgetClock || Flags.widgetCalendar || Flags.widgetWeather
                    || Flags.widgetForecast || Flags.widgetUptime
                    || Flags.widgetAgenda || Flags.widgetNotes || Flags.widgetHackerNews
                    || Flags.widgetThermals || Flags.widgetStorage
                    || Flags.widgetMedia || (Flags.widgetBattery && Battery.present)
                    || Flags.widgetSystem)
                && !Flags.gameMode && !monFullscreen

            screen: modelData
            visible: shown
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "ukishima-widgets"

            anchors { top: true; left: true; right: true; bottom: true }

            mask: widgetMask

            Region {
                id: widgetMask

                Region {
                    width: homeWidgets.manipulating ? widgetWin.width : 0
                    height: homeWidgets.manipulating ? widgetWin.height : 0
                }

                Region {
                    x: homeWidgets.clockHitX
                    y: homeWidgets.clockHitY
                    width: homeWidgets.clockHitW
                    height: homeWidgets.clockHitH
                }

                Region {
                    x: homeWidgets.calendarHitX
                    y: homeWidgets.calendarHitY
                    width: homeWidgets.calendarHitW
                    height: homeWidgets.calendarHitH
                }

                Region {
                    x: homeWidgets.weatherHitX
                    y: homeWidgets.weatherHitY
                    width: homeWidgets.weatherHitW
                    height: homeWidgets.weatherHitH
                }

                Region {
                    x: homeWidgets.mediaHitX
                    y: homeWidgets.mediaHitY
                    width: homeWidgets.mediaHitW
                    height: homeWidgets.mediaHitH
                }

                Region {
                    x: homeWidgets.batteryHitX
                    y: homeWidgets.batteryHitY
                    width: homeWidgets.batteryHitW
                    height: homeWidgets.batteryHitH
                }

                Region {
                    x: homeWidgets.systemHitX
                    y: homeWidgets.systemHitY
                    width: homeWidgets.systemHitW
                    height: homeWidgets.systemHitH
                }
                Region {
                    x: homeWidgets.forecastHitX
                    y: homeWidgets.forecastHitY
                    width: homeWidgets.forecastHitW
                    height: homeWidgets.forecastHitH
                }
                Region {
                    x: homeWidgets.uptimeHitX
                    y: homeWidgets.uptimeHitY
                    width: homeWidgets.uptimeHitW
                    height: homeWidgets.uptimeHitH
                }
                Region {
                    x: homeWidgets.agendaHitX
                    y: homeWidgets.agendaHitY
                    width: homeWidgets.agendaHitW
                    height: homeWidgets.agendaHitH
                }
                Region {
                    x: homeWidgets.notesHitX
                    y: homeWidgets.notesHitY
                    width: homeWidgets.notesHitW
                    height: homeWidgets.notesHitH
                }
                Region {
                    x: homeWidgets.thermalsHitX
                    y: homeWidgets.thermalsHitY
                    width: homeWidgets.thermalsHitW
                    height: homeWidgets.thermalsHitH
                }
                Region {
                    x: homeWidgets.storageHitX
                    y: homeWidgets.storageHitY
                    width: homeWidgets.storageHitW
                    height: homeWidgets.storageHitH
                }
                Region {
                    x: homeWidgets.hackerNewsHitX
                    y: homeWidgets.hackerNewsHitY
                    width: homeWidgets.hackerNewsHitW
                    height: homeWidgets.hackerNewsHitH
                }
            }

            HomeWidgets {
                id: homeWidgets
                anchors.fill: parent
                s: widgetWin.s
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: overlay
            required property var modelData
            readonly property real s: modelData ? (modelData.height / 1080) * Flags.uiScale : 1
            readonly property real topGap: 8 * Flags.topGap * s
            readonly property string surface: root.openMon === modelData.name ? root.openSurface : ""
            readonly property bool surfaceOpen: surface.length > 0
            readonly property bool qrHere: WifiShare.open && WifiShare.monitor === modelData.name
            readonly property bool modal: surfaceOpen || qrHere || pill.held || pill.quickChoosing || pill.expandLatch || pickerHere

            readonly property bool pickerHere: Selector.open && Selector.owner === ("pill:" + modelData.name)

            readonly property bool monFullscreen: root.fullscreenOn(modelData.name)

            onMonFullscreenChanged: if (monFullscreen) {
                if (root.openMon === modelData.name) root.close();
                if (root.peekMon === modelData.name) root.peekMon = "";
                pill.pinned = false;
                pill.expandLatch = false;
                Notifs.clearPopups();
            }

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: ((surfaceOpen || qrHere || pill.quickChoosing || pickerHere)) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.namespace: "ukishima"

            anchors { top: true; left: true; right: true; bottom: true }

            mask: qrHere ? fullRegion : (monFullscreen ? hiddenRegion : (modal && !FileTray.dragging ? fullRegion : (pill.mode === "game" ? pillRegion : (pill.waybar && pill.toastActive ? toastRegion : (Flags.autoHide ? (pill.revealSession || pill.transientLive ? revealPillRegion : (pill.expanded ? pillRegion : revealRegion)) : pillRegion)))))
            Region { id: hiddenRegion }

            Region {
                id: revealRegion
                readonly property real revealW: pill.waybar ? overlay.width
                    : (pill.stripBar ? Math.max(420 * pill.s, pill.stripFaceW) : 420 * pill.s)
                readonly property real revealH: 10 * pill.s
                x: Math.max(0, overlay.width / 2 - revealW / 2)
                y: 0
                width: revealW
                height: revealH
            }
            Region {
                id: pillRegion
                readonly property real baseW: Math.max(pill.width, pill.targetW)
                x: pill.x + (pill.width - baseW) / 2
                y: pill.y
                width: baseW + pill.inputPadRight
                height: Math.max(pill.height, pill.targetH)
            }

            Region {
                id: revealPillRegion
                x: revealRegion.x
                y: revealRegion.y
                width: revealRegion.width
                height: revealRegion.height

                Region {
                    x: pillRegion.x
                    y: pillRegion.y
                    width: pillRegion.width
                    height: pillRegion.height
                }
            }

            Region {
                id: toastRegion

                Region {
                    x: pillRegion.x
                    y: pillRegion.y
                    width: pill.hidden ? 0 : pillRegion.width
                    height: pill.hidden ? 0 : pillRegion.height
                }
                Region {
                    x: revealRegion.x
                    y: revealRegion.y
                    width: revealRegion.width
                    height: revealRegion.height
                }
                Region {
                    x: pill.x + pill.toastX
                    y: pill.y + pill.toastScreenY
                    width: pill.toastCardW
                    height: pill.toastCardH
                }
            }
            Region {
                id: fullRegion
                width: overlay.width
                height: overlay.height
            }

            MouseArea {
                anchors.fill: parent
                enabled: overlay.modal
                acceptedButtons: Qt.AllButtons
                onPressed: (mouse) => {
                    if (pill.quickChoosing) {
                        ScreenRec.quickChoosing = false;
                        ScreenRec.quickScreenChoosing = false;
                    } else if (overlay.surfaceOpen) {
                        const insideBar = mouse.x >= pillRegion.x && mouse.x <= pillRegion.x + pillRegion.width
                            && mouse.y >= pillRegion.y && mouse.y <= pillRegion.y + pillRegion.height;
                        const insidePopup = pill.waybar
                            && mouse.x >= pill.waybarPopupX && mouse.x <= pill.waybarPopupX + pill.waybarPopupW
                            && mouse.y >= pill.waybarPopupY && mouse.y <= pill.waybarPopupY + pill.waybarPopupH;
                        if (!insideBar && !insidePopup)
                            root.close();
                        else if (pill.waybar && insidePopup && mouse.y <= pill.waybarPopupY + 40 * pill.s)
                            pill.surfaceBack();
                        else if (!pill.waybar && insideBar && mouse.y <= pillRegion.y + 40 * pill.s)
                            pill.surfaceBack();
                        else if (pill.waybar && insideBar) {
                            pill.closeWaybarDrawer();
                            root.close();
                        }
                    } else {
                        if (pill.waybarDrawer) {
                            pill.closeWaybarDrawer();
                        } else {
                            pill.pinned = false;
                            pill.expandLatch = false;
                            root.peekMon = "";
                        }
                    }
                }
            }

            Connections {
                target: Flags
                function onAutoHideChanged() {
                    if (!Flags.autoHide) {
                        pill.revealSession = false;
                        pill.hovered = false;
                        pill.hoverLatch = false;
                    } else {
                        pill.pinned = false;
                    }
                }
            }

            FocusScope {
                id: focusScope
                anchors.fill: parent
                focus: overlay.surfaceOpen || pill.quickChoosing || overlay.pickerHere

                HoverHandler {
                    enabled: !overlay.surfaceOpen && !pill.pinned
                    onHoveredChanged: {
                        if (enabled) {
                            pill.hovered = hovered;
                        }
                    }
                }
                Keys.onEscapePressed: {
                    if (Selector.open) {
                        Selector.close();
                    } else if (pill.wallpaperMenuOpen) {
                        pill.wallpaperMenuClose();
                    } else if (pill.quickChoosing) {
                        ScreenRec.quickChoosing = false;
                        ScreenRec.quickScreenChoosing = false;
                    } else {
                        root.close();
                    }
                }
                Keys.onUpPressed: (e) => {
                    if (Selector.open) { Selector.move(-1); e.accepted = true; }
                    else if (pill.wallpaperMenuOpen) { pill.wallpaperMenuMove(-1); e.accepted = true; }
                    else if (pill.fileTrayOpen) { pill.fileTrayMove(-1); e.accepted = true; }
                    else e.accepted = pill.mixerStep(1) || pill.recorderStep(5) || pill.settingsMove(-1);
                }
                Keys.onDownPressed: (e) => {
                    if (Selector.open) { Selector.move(1); e.accepted = true; }
                    else if (pill.wallpaperMenuOpen) { pill.wallpaperMenuMove(1); e.accepted = true; }
                    else if (pill.fileTrayOpen) { pill.fileTrayMove(1); e.accepted = true; }
                    else e.accepted = pill.mixerStep(-1) || pill.recorderStep(-5) || pill.settingsMove(1);
                }
                Keys.onLeftPressed: (e) => {
                    if (Selector.open) { Selector.move(-1); e.accepted = true; }
                    else if (pill.wallpaperMenuOpen) { e.accepted = true; }
                    else if (pill.mixerOpen) { pill.mixerFocusMove(-1); e.accepted = true; }
                    else if (pill.wallpaperOpen) { pill.wallpaperMove(-1); e.accepted = true; }
                    else if (pill.fileTrayOpen) { pill.fileTrayMove(-1); e.accepted = true; }
                    else if (pill.powerOpen) { pill.powerMove(-1); e.accepted = true; }
                    else if (pill.recorderOpen) { e.accepted = pill.recorderStep(-5); }
                    else if (pill.settingsLike) { pill.settingsAdjust(-1); e.accepted = true; }
                }
                Keys.onRightPressed: (e) => {
                    if (Selector.open) { Selector.move(1); e.accepted = true; }
                    else if (pill.wallpaperMenuOpen) { e.accepted = true; }
                    else if (pill.mixerOpen) { pill.mixerFocusMove(1); e.accepted = true; }
                    else if (pill.wallpaperOpen) { pill.wallpaperMove(1); e.accepted = true; }
                    else if (pill.fileTrayOpen) { pill.fileTrayMove(1); e.accepted = true; }
                    else if (pill.powerOpen) { pill.powerMove(1); e.accepted = true; }
                    else if (pill.recorderOpen) { e.accepted = pill.recorderStep(5); }
                    else if (pill.settingsLike) { pill.settingsAdjust(1); e.accepted = true; }
                }

                Keys.onPressed: (e) => {
                    if (Selector.open) {
                        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
                            if (!e.isAutoRepeat) Selector.activate();
                            e.accepted = true;
                        }
                        return;
                    }
                    if (pill.wallpaperMenuOpen) {
                        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
                            if (!e.isAutoRepeat) pill.wallpaperMenuPick();
                            e.accepted = true;
                        } else if (e.text.length === 1) {
                            e.accepted = true;
                        }
                        return;
                    }
                    if (pill.wallpaperWh && !pill.wallpaperWhTyping) {
                        if (e.key === Qt.Key_Backspace) {
                            pill.wallpaperWhBackspace();
                            e.accepted = true;
                            return;
                        }
                        if (e.text.length === 1 && e.text > " ") {
                            pill.wallpaperWhType(e.text);
                            e.accepted = true;
                            return;
                        }
                    }
                    if (pill.wallpaperOpen && !pill.wallpaperSearching && !pill.wallpaperWh
                        && e.text.length === 1 && e.text > " ") {
                        pill.wallpaperType(e.text);
                        e.accepted = true;
                        return;
                    }
                    if (e.key !== Qt.Key_Return && e.key !== Qt.Key_Enter && e.key !== Qt.Key_Space)
                        return;
                    if (pill.wallpaperOpen) {
                        if (!e.isAutoRepeat) pill.wallpaperActivate();
                        e.accepted = true;
                    } else if (pill.fileTrayOpen) {
                        if (!e.isAutoRepeat) pill.fileTrayActivate();
                        e.accepted = true;
                    } else if (pill.powerOpen) {
                        if (!e.isAutoRepeat) pill.powerPress();
                        e.accepted = true;
                    } else if (pill.settingsLike) {
                        if (!e.isAutoRepeat) pill.settingsActivate();
                        e.accepted = true;
                    }
                }
                Keys.onReleased: (e) => {
                    if (e.isAutoRepeat)
                        return;
                    if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space)
                        && pill.powerOpen) {
                        pill.powerRelease();
                        e.accepted = true;
                    }
                }

                DropArea {
                    id: stripDrop
                    width: (pill.stripBar || pill.waybar) ? Math.max(420 * overlay.s, pill.width) : 420 * overlay.s
                    height: 8 * overlay.s
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    enabled: Flags.autoHide && !pill.surfaceOpen && !pill.quickChoosing
                        && !pill.quickCounting && !Flags.gameMode
                    visible: enabled
                    keys: ["text/uri-list"]
                    onEntered: (drag) => {
                        drag.acceptProposedAction();
                        pill.revealSession = true;
                        pill.dropEntered(drag.urls, false);
                    }
                    onExited: {
                        pill.dropExited();
                        pill.revealSession = false;
                    }
                    onDropped: (drop) => {
                        drop.acceptProposedAction();
                        pill.dropDropped(drop.urls);
                        pill.revealSession = false;
                    }
                }

                Pill {
                    id: pill
                    anchors.top: parent.top
                    anchors.topMargin: (pill.stripBar || pill.waybar || pill.mode === "game") ? 0 : overlay.topGap
                    anchors.horizontalCenter: parent.horizontalCenter

                    Behavior on anchors.topMargin {
                        NumberAnimation {
                            duration: Motion.pillMorph
                            easing.type: Motion.pillEase
                            easing.bezierCurve: Motion.morphCurve
                        }
                    }
                    s: overlay.s
                    screenName: overlay.modelData.name
                    barWindow: overlay
                    surface: overlay.surface
                    forcePinned: root.peekMon === overlay.modelData.name

                    opacity: (overlay.monFullscreen && !pill.transientLive) ? 0 : (osdPopup.active && !pill.waybar ? 0 : 1)
                    Behavior on opacity {
                        NumberAnimation {
                            duration: Motion.pillMorph
                            easing.type: Motion.pillEase
                            easing.bezierCurve: Motion.morphCurve
                        }
                    }
                    transform: Translate {
                        y: ((overlay.monFullscreen && !pill.transientLive) || pill.hidden) ? -(pill.height + overlay.topGap) : 0
                        Behavior on y {
                            NumberAnimation {
                                duration: Motion.pillMorph
                                easing.type: Motion.pillEase
                                easing.bezierCurve: Motion.morphCurve
                            }
                        }
                    }

                    onRequestSurface: (name) => root.toggleSurface(overlay.modelData.name, name)
                    onRequestClose: root.close()
                }

                OsdPopup {
                    id: osdPopup
                    anchors.top: parent.top
                    anchors.topMargin: (pill.stripBar || pill.mode === "game") ? 0
                        : (pill.waybar ? (pill.hidden ? 12 * overlay.s : pill.restH + 8 * overlay.s) : overlay.topGap)
                    Behavior on anchors.topMargin {
                        NumberAnimation {
                            duration: Motion.pillMorph
                            easing.type: Motion.pillEase
                            easing.bezierCurve: Motion.morphCurve
                        }
                    }
                    x: (parent.width - width) / 2
                    s: overlay.s
                    screenName: overlay.modelData.name
                    expanded: pill.expanded
                    workspaceFlash: !pill.waybar
                    suppressed: overlay.surfaceOpen || pill.held || pill.quickChoosing
                        || pill.quickCounting || pill.mode === "game" || (pill.toastActive && Notifs.toastCritical)
                }

                StopSelector {
                    anchors.fill: parent
                    s: overlay.s
                    active: overlay.pickerHere
                }
                WifiQrOverlay {
                    anchors.fill: parent
                    z: 6500
                    s: overlay.s
                    screenName: overlay.modelData.name
                    iface: WifiShare.iface
                    active: WifiShare.open && WifiShare.monitor === overlay.modelData.name
                }
            }

            Connections {
                target: WifiShare
                function onOpenChanged() {
                    if (!WifiShare.open && WifiShare.monitor === overlay.modelData.name)
                        focusScope.forceActiveFocus();
                }
            }

            onSurfaceOpenChanged: if (surfaceOpen) focusScope.forceActiveFocus()
            onPickerHereChanged: if (pickerHere) focusScope.forceActiveFocus()

            Connections {
                target: pill
                function onQuickChoosingChanged() {
                    if (pill.quickChoosing)
                        focusScope.forceActiveFocus();
                }
                function onWallpaperSearchingChanged() {
                    if (!pill.wallpaperSearching && overlay.surfaceOpen)
                        focusScope.forceActiveFocus();
                }
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: dockWin
            required property var modelData
            readonly property real s: modelData ? (modelData.height / 1080) * Flags.dockUiScale : 1
            readonly property real dockLip: 4 * Flags.topGap * s
            readonly property string surface: root.openMon === modelData.name ? root.openSurface : ""
            readonly property bool surfaceOpen: surface.length > 0
            property string dockSurface: "dockSettings"
            property bool dockPanelAlive: dock.settingsOpen

            readonly property bool pickerHere: Selector.open && Selector.owner === ("dock:" + modelData.name)

            readonly property bool suppressed: !root.dockBarShown(modelData.name)

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: (dock.settingsOpen || dockWin.pickerHere || (dockWin.dockPanelAlive && dockWin.dockSurface === "dockLauncher")) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.namespace: "ukishima-dock"

            anchors { top: true; left: true; right: true; bottom: true }

            mask: (dockWin.pickerHere || dockWin.dockPanelAlive)
                ? dockFullRegion
                : (suppressed || dock.empty ? dockHiddenRegion
                    : (Flags.dockAutoHide ? ((dock.revealSession || dock.hovered) ? dockRevealUnion : dockRevealRegion)
                        : (dock.hovered || dock.previewOpen ? dockPopBand : dockRegion)))

            Region { id: dockHiddenRegion }

            Region {
                id: dockFullRegion
                width: dockWin.width
                height: dockWin.height
            }

            Region {
                id: dockRevealRegion
                readonly property real revealW: dock.width + 12 * dock.s
                readonly property real revealH: 10 * dock.s
                x: Math.max(0, dockWin.width / 2 - revealW / 2)
                y: dockWin.height - revealH
                width: revealW
                height: dockWin.height - y
            }

            Region {
                id: dockRegion
                x: dock.x
                y: dock.y
                width: dock.width
                height: dock.height
            }

            Region {
                id: dockPopBand
                readonly property bool deep: dock.previewOpen
                readonly property real bandH: (deep ? 190 : 44) * dock.s
                readonly property real sideW: (deep ? 100 : 6) * dock.s
                x: Math.max(0, dock.x - sideW)
                y: Math.max(0, dock.y - bandH)
                width: dock.width + sideW * 2
                height: bandH + dock.height
            }

            Region {
                id: dockRevealUnion
                x: dockRevealRegion.x
                y: dockRevealRegion.y
                width: dockRevealRegion.width
                height: dockRevealRegion.height

                Region {
                    x: dockPopBand.x
                    y: dockPopBand.y
                    width: dockPopBand.width
                    height: dockPopBand.height
                }
            }

            DockBar {
                id: dock

                onRequestDockLauncher: {
                    if (dockWin.dockPanelAlive && dockWin.dockSurface === "dockLauncher") {
                        dock.closeSettings()
                        dockWin.dockPanelAlive = false
                        dock.settingsOpen = false
                        dockWin.dockSurface = "dockSettings"
                    } else {
                        dockWin.dockSurface = "dockLauncher"
                        dockWin.dockPanelAlive = true
                        dock.settingsOpen = false
                    }
                }

                onRequestLauncherDismiss: {
                    if (dockWin.dockPanelAlive && dockWin.dockSurface === "dockLauncher") {
                        dockWin.dockPanelAlive = false
                        dockWin.dockSurface = "dockSettings"
                    }
                }

                z: 250
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: dockWin.dockLip
                s: dockWin.s
                suppressed: suppressed
                screenName: dockWin.modelData.name

                transform: Translate {
                    y: dock.hidden || dock.empty || suppressed ? dock.height + dockWin.dockLip : 0
                    Behavior on y {
                        NumberAnimation {
                            duration: Motion.dockMorph
                            easing.type: Motion.dockEase
                            easing.bezierCurve: Motion.morphCurve
                        }
                    }
                }
            }

            Component {
                id: compDockSettings
                DockSettingsSub {
                    s: dock.s
                    pal: dock.dockPal
                    pickerKey: "dock:" + dockWin.modelData.name
                    open: dock.settingsOpen
                    onRequestClose: dock.closeSettings()
                    onRequestSurface: (name) => dockWin.dockSurface = name
                }
            }

            Component {
                id: compDockBehavior
                DockBehavior {
                    s: dock.s
                    pal: dock.dockPal
                    pickerKey: "dock:" + dockWin.modelData.name
                    open: dock.settingsOpen
                    onRequestClose: dock.closeSettings()
                    onRequestSurface: (name) => dockWin.dockSurface = name
                }
            }

            Component {
                id: compDockAppearance
                DockAppearance {
                    s: dock.s
                    pal: dock.dockPal
                    pickerKey: "dock:" + dockWin.modelData.name
                    open: dock.settingsOpen
                    onRequestClose: dock.closeSettings()
                    onRequestSurface: (name) => dockWin.dockSurface = name
                }
            }

            Component {
                id: compDockApps
                DockApps {
                    s: dock.s
                    pal: dock.dockPal
                    pickerKey: "dock:" + dockWin.modelData.name
                    open: dock.settingsOpen
                    onRequestClose: dock.closeSettings()
                    onRequestSurface: (name) => dockWin.dockSurface = name
                }
            }

            Component {
                id: compDockMotion
                DockMotion {
                    s: dock.s
                    pal: dock.dockPal
                    pickerKey: "dock:" + dockWin.modelData.name
                    open: dock.settingsOpen
                    onRequestClose: dock.closeSettings()
                    onRequestSurface: (name) => dockWin.dockSurface = name
                }
            }

            Component {
                id: compDockLauncher
                DockAppLauncher {
                    s: dock.s
                    pal: dock.dockPal
                    open: dockWin.dockPanelAlive && dockWin.dockSurface === "dockLauncher"
                    onRequestClose: {
                        dock.closeSettings()
                        dockWin.dockPanelAlive = false
                        dock.settingsOpen = false
                        dockWin.dockSurface = "dockSettings"
                    }
                }
            }


            Loader {
                id: dockPanel
                active: dockWin.dockPanelAlive && dockWin.dockSurface !== "dockLauncher"
                visible: active
                z: 200
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: dock.top
                anchors.bottomMargin: dock.panelGap

                sourceComponent: {
                    switch (dockWin.dockSurface) {
                    case "dockBehavior": return compDockBehavior;
                    case "dockAppearance": return compDockAppearance;
                    case "dockApps": return compDockApps;
                    case "dockMotion": return compDockMotion;
                    default: return compDockSettings;
                    }
                }
            }

            Loader {
                id: dockLauncherPanel
                active: dockWin.dockPanelAlive && dockWin.dockSurface === "dockLauncher"
                visible: active
                z: 250
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                sourceComponent: compDockLauncher
            }

            MouseArea {
                z: -1
                anchors.fill: parent
                visible: dockWin.dockPanelAlive
                onClicked: {
                    if (dockWin.dockSurface === "dockLauncher") {
                        dockWin.dockPanelAlive = false;
                        dockWin.dockSurface = "dockSettings";
                    } else {
                        dock.closeSettings();
                    }
                }
            }

            HoverHandler {
                enabled: !suppressed || dock.settingsOpen

                onHoveredChanged: {
                    if (enabled)
                        dock.hovered = hovered;
                }
            }

            Connections {
                target: Flags
                function onDockAutoHideChanged() {
                    if (!Flags.dockAutoHide) {
                        dock.revealSession = false;
                        dock.hovered = false;
                    }
                }
                function onDockEnabledChanged() {
                    if (!Flags.dockEnabled) {
                        dock.revealSession = false;
                        dock.hovered = false;
                    }
                }
            }

            Connections {
                target: dock
                function onSettingsOpenChanged() {
                    if (dock.settingsOpen) {
                        dockWin.dockSurface = "dockSettings";
                        dockWin.dockPanelAlive = true;
                        dockCloseTimer.stop();
                    } else if (dockWin.dockPanelAlive && dockWin.dockSurface !== "dockLauncher") {
                        dockCloseTimer.restart();
                    } else if (dockWin.dockPanelAlive && dockWin.dockSurface === "dockLauncher" && !dock.settingsOpen) {
                    }
                }
            }

            Timer {
                id: dockCloseTimer
                interval: Math.max(80, Motion.dockMorph + 40)
                onTriggered: {
                    dockWin.dockPanelAlive = false;
                    dockWin.dockSurface = "dockSettings";
                }
            }

            FocusScope {
                id: dockPicker

                z: 300
                anchors.fill: parent
                focus: dockWin.pickerHere

                Keys.onEscapePressed: Selector.close()
                Keys.onUpPressed: (e) => {
                    Selector.move(-1);
                    e.accepted = true;
                }
                Keys.onDownPressed: (e) => {
                    Selector.move(1);
                    e.accepted = true;
                }
                Keys.onLeftPressed: (e) => {
                    Selector.move(-1);
                    e.accepted = true;
                }
                Keys.onRightPressed: (e) => {
                    Selector.move(1);
                    e.accepted = true;
                }
                Keys.onPressed: (e) => {
                    if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
                        if (!e.isAutoRepeat)
                            Selector.activate();
                        e.accepted = true;
                    }
                }

                StopSelector {
                    anchors.fill: parent
                    s: dockWin.s
                    active: dockWin.pickerHere
                }
            }

            onPickerHereChanged: if (dockWin.pickerHere) dockPicker.forceActiveFocus()
        }
    }
}
