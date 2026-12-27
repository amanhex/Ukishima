pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../lib/apps.js" as Apps
import "../lib/util.js" as Util
import "../Singletons"

Item {
    id: root

    property real s: 1
    property string screenName: ""

    property bool hovered: false
    property bool revealSession: false

    property bool suppressed: false

    property bool settingsOpen: false

    property bool launcherOpen: false

    function toggleSettings() {
        if (root.settingsOpen)
            root.closeSettings();
        else
            root.openSettings();
    }

    function openSettings() {
        root.launcherOpen = false;
        root.settingsOpen = true;
    }

    function closeSettings() {
        root.settingsOpen = false;
    }

    readonly property bool hidden: Flags.dockAutoHide && !revealSession && !hovered && !settingsOpen

    readonly property bool down: hidden || suppressed

    property bool reclaimed: false

    readonly property string droppedSig: "\u0000"

    readonly property bool minimal: Flags.dockMinimal

    readonly property bool titled: !Flags.dockMinimal

    readonly property real dockH: (minimal ? 58 : 68) * s
    readonly property real chipW: (minimal ? 56 : 68) * s
    readonly property int chipSpacing: 2

    property int dragFrom: -1
    property int dragTo: -1
    property bool dragMoved: false
    readonly property bool dragActive: root.dragFrom >= 0 && root.dragMoved
    readonly property real dragThreshold: 8 * s
    property real dragPressX: 0

    function slotForX(xInChips, count) {
        if (count <= 0)
            return -1;
        var step = root.chipW + root.chipSpacing * root.s;
        if (step <= 0)
            return 0;
        return Math.max(0, Math.min(count - 1, Math.round(xInChips / step)));
    }

    function pinIndexOfSlot(slot) {
        if (slot < 0)
            return -1;
        var seen = 0;
        var list = root.items || [];
        for (var i = 0; i < list.length; i++) {
            var c = list[i];
            if (!c || c.divider || c.pinIndex === undefined)
                continue;
            if (seen === slot)
                return c.pinIndex;
            seen += 1;
        }
        return -1;
    }

    function beginDrag(slot, mouse) {
        if (slot < 0)
            return;
        root.dragFrom = slot;
        root.dragTo = slot;
        root.dragMoved = false;
        root.dragPressX = mouse.x;
    }

    function trackDrag(chipItem, mouse) {
        if (root.dragFrom < 0)
            return;
        if (!root.dragMoved && Math.abs(mouse.x - root.dragPressX) < root.dragThreshold)
            return;
        root.dragMoved = true;
        var p = chipItem.mapToItem(chips, mouse.x, 0);
        root.dragTo = root.slotForX(p.x, root.dragPinnedCount);
    }

    function endDrag() {
        if (root.dragFrom < 0)
            return;
        var fromSlot = root.dragFrom;
        var toSlot = root.dragTo;
        var moved = root.dragMoved;
        root.dragFrom = -1;
        root.dragTo = -1;
        if (moved && toSlot >= 0 && toSlot !== fromSlot) {
            var from = root.pinIndexOfSlot(fromSlot);
            var to = root.pinIndexOfSlot(toSlot);
            if (from >= 0 && to >= 0)
                DockPins.move(from, to);
        }
    }

    function abandonStaleDrag() {
        if (root.dragFrom >= 0 && root.dragFrom >= root.dragPinnedCount) {
            root.dragFrom = -1;
            root.dragTo = -1;
            root.dragMoved = false;
        }
    }

    readonly property int dragPinnedCount: {
        var n = 0;
        var list = root.items || [];
        for (var i = 0; i < list.length; i++) {
            var c = list[i];
            if (c && !c.divider && c.pinIndex !== undefined)
                n += 1;
        }
        return n;
    }

    readonly property string dockMode: (Flags.dockTheme === "auto"
        || Flags.dockTheme === "transparent") ? "dark" : Flags.dockTheme
    readonly property bool dockEffOled: Flags.dockOled && root.dockMode === "dark"
    readonly property bool dockEffDyn: root.dockMode === "dynamic"
    readonly property bool dockEffManual: root.dockMode === "manual"
    readonly property bool dockEffLight: root.dockMode === "light"
    readonly property var dockHue: PaletteHue.build(Flags.dockManualHue, Flags.dockManualSat, Flags.dockManualDark)
    readonly property real glassAlpha: Math.max(0.45, Math.min(0.95, 0.78 * (Flags.pillOpacity || 1)))
    readonly property bool dockGlass: Flags.dockStyle !== "solid" && !root.dockEffOled

    readonly property bool dockCustom: Flags.accentOverride.length > 0
    readonly property color dockAccent: root.dockCustom ? Flags.accentOverride : (root.dockEffManual ? root.dockHue.primary : (root.dockEffDyn ? Dyn.primary : "#ff9a64"))
    readonly property color dockActive: root.dockCustom ? Flags.accentOverride : (root.dockEffManual ? root.dockHue.primary : (root.dockEffDyn ? Dyn.primary : "#e0563b"))
    readonly property bool dockCustomText: Flags.textOverride.length > 0
    readonly property color dockCardTop: root.dockEffOled ? "#000000"
        : (root.dockEffManual ? root.dockHue.surface_container_high
        : (root.dockEffDyn ? Dyn.surfaceContainerHigh
        : (root.dockEffLight ? "#f6f2ec" : "#171717")))
    readonly property color dockCardBot: root.dockEffOled ? "#000000"
        : (root.dockEffManual ? root.dockHue.surface_container_low
        : (root.dockEffDyn ? Dyn.surfaceContainerLow
        : (root.dockEffLight ? "#ece6df" : "#0c0c0c")))
    readonly property color dockCream: root.dockCustomText ? Flags.textOverride
        : (root.dockEffManual ? root.dockHue.cream
        : (root.dockEffDyn ? Dyn.cream
        : (root.dockEffLight ? "#2a241f" : "#ececec")))
    readonly property real dockPaneTint: (root.dockEffManual || root.dockEffDyn) ? 1 : 0
    readonly property color dockPaneTop: root.dockGlass
        ? Qt.alpha(Util.lerpColor(root.dockCardTop, root.dockAccent, 0.05 * root.dockPaneTint), root.glassAlpha)
        : Util.lerpColor(root.dockCardTop, root.dockAccent, 0.05 * root.dockPaneTint)
    readonly property color dockPaneBot: root.dockGlass
        ? Qt.alpha(Util.lerpColor(root.dockCardBot, root.dockAccent, 0.03 * root.dockPaneTint), root.glassAlpha)
        : Util.lerpColor(root.dockCardBot, root.dockAccent, 0.03 * root.dockPaneTint)
    readonly property color dockBorder: root.dockEffLight
        ? Qt.alpha("#000000", 0.12) : Qt.alpha("#ffffff", 0.14)
    readonly property color dockSheen: root.dockEffLight
        ? Qt.alpha("#ffffff", 0.22) : Qt.alpha("#ffffff", 0.07)
    readonly property color dockHighlight: root.dockEffLight
        ? Qt.alpha("#1c1a17", 0.08) : Qt.alpha("#ffffff", 0.12)
    readonly property color dockDotIdle: root.dockEffLight
        ? Qt.alpha("#2c2926", 0.72) : Qt.alpha("#e4e2e8", 0.72)
    readonly property color dockCopy: root.dockCustomText ? Flags.textOverride
        : (root.dockEffLight ? "#3b3833" : "#cfcdd4")
    readonly property color dockFaint: root.dockCustomText ? Qt.alpha(Flags.textOverride, 0.6)
        : (root.dockEffLight
        ? Qt.alpha("#3b3833", 0.6) : Qt.alpha("#cfcdd4", 0.55))
    readonly property color dockHair: Qt.alpha(root.dockCream, 0.08)
    readonly property color dockDim: Qt.rgba(0, 0, 0, 0.45)

    readonly property SettingsPalette dockPal: SettingsPalette {
        ink: root.dockCream
        sub: root.dockCopy
        faint: root.dockFaint
        dim: Qt.alpha(root.dockCopy, 0.75)
        tile: root.dockHighlight
        hair: root.dockHair
        edge: root.dockBorder
        accentInk: root.dockCream
        accent: root.dockAccent
        paneTop: root.dockPaneTop
        paneBot: root.dockPaneBot
    }

    property var pins: DockPins.pins
    property var items: []

    readonly property bool empty: root.items.length === 0

    readonly property string usageFile: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/ukishima/launcher-usage.json"
    property var usage: ({})
    property string usageSig: ""

    FileView {
        id: usageStore
        path: root.usageFile
        blockLoading: true
        atomicWrites: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onTextChanged: root.refreshItems()
    }

    function usageSignature() {
        var raw = usageStore.text() || "";
        if (raw.length > 0 && raw !== root.usageSig) {
            root.usageSig = raw;
            try {
                root.usage = JSON.parse(raw);
            } catch (e) {
                root.usage = {};
            }
        }
        return root.usageSig;
    }

    function frequent() {
        var out = [];
        var keys = [];
        for (var fk in root.usage) {
            if (Object.prototype.hasOwnProperty.call(root.usage, fk)
                && root.usage[fk] > 0 && keys.indexOf(fk) < 0)
                keys.push(fk);
        }
        keys.sort(function(a, b) { return root.usage[b] - root.usage[a]; });
        for (var i = 0; i < keys.length && out.length < 5; i++) {
            var e = root.entryById(keys[i]);
            if (!e || e.noDisplay) continue;
            out.push({
                entry: e,
                cls: (e.id || "").toLowerCase(),
                name: e.name,
                pinned: false,
                suggested: true,
                windows: [],
                running: false,
                active: false
            });
        }
        return out;
    }

    property bool previewOpen: false

    width: slab.width
    height: dockH

    onHoveredChanged: {
        if (root.hovered) {
            revealTimer.stop();
            root.revealSession = true;
        } else {
            revealTimer.start();
        }
    }

    onSuppressedChanged: {
        if (root.suppressed) {
            root.hovered = false;
            root.revealSession = false;
        }
    }

    Timer {
        id: revealTimer
        interval: 350
        onTriggered: {
            if (!root.hovered)
                root.revealSession = false;
        }
    }

    Timer {
        id: itemsTimer
        interval: 2000
        repeat: true
        running: Flags.dockEnabled && !root.reclaimed
        onTriggered: root.refreshItems()
    }

    Connections {
        target: Wm
        function onWindowsChanged() { root.refreshItems(); }
    }

    Timer {
        id: reclaimTimer
        interval: Math.max(0, Flags.unloadSec) * 1000
        repeat: false
        onTriggered: root.dropContent()
    }

    Connections {
        target: DockPins
        function onPinsChanged() { root.refreshItems(); }
    }

    onDownChanged: root.updateReclaim()

    Connections {
        target: Flags
        function onMemorySaverChanged() { root.updateReclaim(); }
    }

    Component.onCompleted: {
        root.refreshItems();
        root.updateReclaim();
    }

    property string itemSig: ""
    property int modelRev: 0
    property var itemsModel: ListModel {}

    function updateReclaim() {
        if (Flags.memorySaver && root.down && !root.empty) {
            if (!root.reclaimed) reclaimTimer.start();
        } else {
            reclaimTimer.stop();
            if (root.reclaimed) root.restoreContent();
        }
    }

    onEmptyChanged: root.updateReclaim()

    function dropContent() {
        if (root.reclaimed || !root.down) return;
        root.reclaimed = true;
        root.itemSig = root.droppedSig;
        root.itemsModel.clear();
        root.abandonStaleDrag();
    }

    function restoreContent() {
        if (!root.reclaimed) return;
        root.reclaimed = false;
        root.refreshItems();
    }

    function refreshItems() {
        if (root.reclaimed) return;
        var sig = root.itemsSignature();
        if (sig === root.itemSig) return;
        root.itemSig = sig;
        root.modelRev += 1;
        var next = root.buildItems();
        if (root.sameChipSet(root.items, next)) {
            root.syncModelOrder(next);
            var prevByKey = {};
            for (var p = 0; p < root.items.length; p++)
                prevByKey[root.chipIdent(root.items[p])] = root.winHash(root.items[p]);
            for (var j = 0; j < next.length; j++) {
                var cur = root.itemsModel.count > j ? root.itemsModel.get(j) : null;
                var k = root.chipIdent(next[j]);
                if (cur && root.sameRow(cur, next[j])
                        && prevByKey[k] !== undefined
                        && prevByKey[k] === root.winHash(next[j]))
                    continue;
                root.itemsModel.set(j, root.chipRow(next[j]));
            }
        } else {
            root.itemsModel.clear();
            for (var i = 0; i < next.length; i++)
                root.itemsModel.append(root.chipRow(next[i]));
        }
        root.items = next;
        root.abandonStaleDrag();
        DockState.empty = root.items.length === 0;
    }

    function sameRow(m, o) {
        var e = o.entry;
        return m.divider === !!o.divider
            && m.entryId === (e && e.id ? e.id : "")
            && m.icon === (e && e.icon ? e.icon : "")
            && m.cls === (o.cls || "")
            && m.name === (o.name || "")
            && m.pinned === !!o.pinned
            && m.suggested === !!o.suggested
            && m.running === !!o.running
            && m.active === !!o.active
            && m.ordSort === (o.ordSort || 0)
            && m.pinIndex === (o.pinIndex === undefined ? -1 : o.pinIndex);
    }

    function winHash(o) {
        var s = "";
        var ws = (o && o.windows) ? o.windows : [];
        for (var i = 0; i < ws.length; i++) {
            var w = ws[i];
            if (!w) continue;
            s += String(w.address || w.handle || "") + ":"
                + (w.workspace ? String(w.workspace.name) : "") + ":"
                + (w.minimized ? "m" : "-") + ";";
        }
        return s;
    }

    function chipIdent(o) {
        if (!o) return "?";
        if (o.divider) return "|";
        var id = (o.entry && o.entry.id) ? o.entry.id : o.entryId;
        return (id ? "E:" + id : "C:" + (o.cls || "")) + (o.pinned ? ":P" : "");
    }

    function sameChipSet(a, b) {
        if (!a || !b || a.length !== b.length) return false;
        var ids = {};
        for (var i = 0; i < a.length; i++) {
            var k = root.chipIdent(a[i]);
            ids[k] = (ids[k] || 0) + 1;
        }
        for (var j = 0; j < b.length; j++) {
            var k2 = root.chipIdent(b[j]);
            if (!ids[k2] || ids[k2] <= 0) return false;
            ids[k2] -= 1;
        }
        return true;
    }

    function chipRow(o) {
        var e = o.entry;
        return {
            divider: !!o.divider,
            entryId: e && e.id ? e.id : "",
            icon: e && e.icon ? e.icon : "",
            cls: o.cls || "",
            name: o.name || "",
            pinned: !!o.pinned,
            suggested: !!o.suggested,
            running: !!o.running,
            active: !!o.active,
            ordSort: o.ordSort || 0,
            pinIndex: o.pinIndex === undefined ? -1 : o.pinIndex,
            rev: root.modelRev
        };
    }

    function syncModelOrder(next) {
        for (var i = 0; i < root.itemsModel.count && i < next.length; i++) {
            if (root.chipIdent(root.itemsModel.get(i)) === root.chipIdent(next[i]))
                continue;
            for (var j = i + 1; j < root.itemsModel.count; j++) {
                if (root.chipIdent(root.itemsModel.get(j)) === root.chipIdent(next[i])) {
                    root.itemsModel.move(j, i, 1);
                    break;
                }
            }
        }
    }

    function itemsSignature() {
        var s = "";
        var tls = Wm.windows;
        for (var i = 0; i < tls.length; i++) {
            var t = tls[i];
            if (t && t.workspace)
                s += root.classOf(t) + ":" + (t.address || t.handle)
                    + (t.activated ? ":1" : ":0") + ";";
        }
        for (var j = 0; j < root.pins.length; j++)
            s += "P:" + root.pins[j] + ";";
        s += "U:" + root.usageSignature() + ";";
        return s;
    }

    function appKey(s) {
        var q = String(s === undefined || s === null ? "" : s).toLowerCase();
        if (q.endsWith(".desktop"))
            q = q.slice(0, -8);
        var dot = q.lastIndexOf(".");
        var tail = dot >= 0 ? q.substring(dot + 1) : q;
        var dash = tail.lastIndexOf("-");
        if (dash > 0 && root.channelSuffixes.indexOf(tail.substring(dash + 1)) >= 0)
            tail = tail.substring(0, dash);
        return tail;
    }

    readonly property var channelSuffixes: [
        "stable", "alpha", "beta", "dev", "nightly", "git", "next"
    ]

    readonly property var pinnedAppKeys: {
        var out = [];
        for (var i = 0; i < root.pins.length; i++) {
            var e = root.entryById(root.pins[i]);
            if (e) out.push(root.appKey(e.id));
        }
        return out;
    }

    function isPinnedApp(id) {
        var k = root.appKey(id);
        if (!k) return false;
        return root.pinnedAppKeys.indexOf(k) >= 0;
    }

    function entryFor(cls) {
        if (!cls) return null;
        var apps = DesktopEntries.applications.values;
        var exact = Apps.byId(apps, cls);
        if (exact) return exact;
        var want = root.appKey(cls);
        if (!want) return null;
        for (var j = 0; j < apps.length; j++) {
            var e2 = apps[j];
            if (e2 && e2.id && root.appKey(e2.id) === want)
                return e2;
        }
        return null;
    }

    function entryById(id) {
        if (!id) return null;
        var apps = DesktopEntries.applications.values;
        var exact = Apps.byId(apps, id);
        if (exact) return exact;
        var q = id.toLowerCase();
        if (!q.endsWith(".desktop")) return null;
        return Apps.byId(apps, q.slice(0, -8));
    }

    function classOf(t) {
        return (t && t.lastIpcObject && t.lastIpcObject.class) ? t.lastIpcObject.class
            : (t && t.wayland && t.wayland.appId) ? t.wayland.appId : "";
    }

    function anyActive(ws) {
        for (var i = 0; i < ws.length; i++)
            if (ws[i] && ws[i].activated) return true;
        return false;
    }

    function iconForName(name) {
        if (!name || name.length === 0) return "";
        if (name.charAt(0) === "/") return "file://" + name;
        if (Quickshell.hasThemeIcon(name))
            return Quickshell.iconPath(name, "application-x-executable");
        return "";
    }

    function iconForWindow(appKey) {
        var e = root.entryFor(appKey);
        var name = e && e.icon && e.icon.length > 0 ? e.icon : appKey;
        return root.iconForName(name);
    }

    function buildItems() {
        var out = [];
        var byClass = {};
        var order = [];
        var tls = Wm.windows;
        for (var i = 0; i < tls.length; i++) {
            var t = tls[i];
            if (!t || !t.workspace) continue;
            var cls = root.classOf(t);
            if (!cls) continue;
            var key = cls.toLowerCase();
            if (!byClass[key]) { byClass[key] = []; order.push(key); }
            byClass[key].push(t);
        }

        var classEntry = {};
        var classesByApp = {};
        for (var o = 0; o < order.length; o++) {
            var k = order[o];
            var e = root.entryFor(k);
            classEntry[k] = e;
            var ak = root.appKey(e ? e.id : k);
            if (!ak) continue;
            if (!classesByApp[ak]) classesByApp[ak] = [];
            classesByApp[ak].push(k);
        }

        function windowsForApp(ak) {
            var keys = classesByApp[ak] || [];
            var acc = [];
            for (var n = 0; n < keys.length; n++)
                if (byClass[keys[n]]) acc = acc.concat(byClass[keys[n]]);
            return acc;
        }

        var pinnedKeys = [];
        for (var p = 0; p < root.pins.length; p++) {
            var pe = root.entryById(root.pins[p]);
            if (!pe) continue;
            var pk = (pe.id || "").toLowerCase();
            if (pinnedKeys.indexOf(pk) >= 0) continue;
            pinnedKeys.push(pk);
            var ws = windowsForApp(root.appKey(pe.id));
            out.push({
                entry: pe,
                cls: pk,
                name: pe.name,
                pinned: true,
                pinIndex: p,
                windows: ws,
                running: ws.length > 0,
                active: root.anyActive(ws)
            });
        }

        var running = [];
        for (var r = 0; r < order.length; r++) {
            var key = order[r];
            var e2 = classEntry[key];
            if (root.isPinnedApp(e2 ? e2.id : key)) continue;
            var w = byClass[key];
            if (e2) {
                running.push({
                    entry: e2,
                    cls: key,
                    name: e2.name,
                    pinned: false,
                    windows: w,
                    running: true,
                    active: root.anyActive(w),
                    ordSort: DockState.ordinalOf(key),
                    idx: r
                });
            } else {
                var first = w[0];
                running.push({
                    entry: null,
                    cls: key,
                    name: (first && first.title) ? first.title : key,
                    pinned: false,
                    windows: w,
                    running: true,
                    active: root.anyActive(w),
                    ordSort: DockState.ordinalOf(key),
                    idx: r
                });
            }
        }

        running.sort(function(a, b) {
            if (a.ordSort !== b.ordSort) return a.ordSort - b.ordSort;
            return a.idx - b.idx;
        });

        if (out.length > 0 && running.length > 0)
            out.push({ divider: true });

        if (out.length === 0 && running.length === 0)
            return root.frequent();
        return out.concat(running);
    }

    function activate(item) {
        if (!item || item.divider) return;
        if (item.windows.length > 0) {
            root.focusApp(item);
        } else if (item.entry) {
            item.entry.execute();
        }
    }

    function focusApp(item) {
        var wsName = root.activeWsName();
        var best = null;
        var fallback = null;
        for (var i = 0; i < item.windows.length; i++) {
            var w = item.windows[i];
            if (!w || !w.workspace || w.workspace.name === "special:minimized") continue;
            if (!fallback) fallback = w;
            if (wsName && w.workspace.name === wsName) { best = w; break; }
        }
        var t = best || fallback;
        if (!t) return;
        Wm.focusWindow(t);
    }

    function activeWsName() {
        return Wm.activeWorkspaceName(root.screenName);
    }

    function orderWindows(windows) {
        var wsName = root.activeWsName();
        var first = [];
        var second = [];
        for (var i = 0; i < windows.length; i++) {
            var w = windows[i];
            if (!w || !w.workspace || w.workspace.name === "special:minimized") continue;
            if (wsName && w.workspace.name === wsName) first.push(w); else second.push(w);
        }
        return first.concat(second);
    }

    function togglePin(item) {
        if (!item || item.divider || !item.entry) return;
        DockPins.toggle(item.entry.id);
    }


    Rectangle {
        id: slab
        radius: Math.min(20 * s, height / 2)
        width: chips.implicitWidth + launcherSlot.width + gearSlot.width + 20 * s
        height: root.dockH
        anchors.horizontalCenter: parent.horizontalCenter
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.dockPaneTop; Behavior on color { ColorAnimation { duration: Motion.dockFast } } }
            GradientStop { position: 1.0; color: root.dockPaneBot; Behavior on color { ColorAnimation { duration: Motion.dockFast } } }
        }
        border.width: 1
        border.color: root.dockBorder
        Behavior on border.color { ColorAnimation { duration: Motion.dockFast } }
        clip: true
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: root.dockDim
            shadowBlur: 1.0
            shadowVerticalOffset: 8 * root.s
        }

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: parent.height * 0.42
            radius: slab.radius - 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: root.dockSheen; Behavior on color { ColorAnimation { duration: Motion.dockFast } } }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
    }

    Item {
        id: chipsWrap
        anchors.left: parent.left
        anchors.right: launcherSlot.left
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height

    Row {
        id: chips
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.chipSpacing * root.s

        Repeater {
            model: root.itemsModel

            delegate: Item {
                id: chip
                required property var modelData
                required property int index
                readonly property bool divider: !!chip.modelData.divider
                readonly property bool hover: area.containsMouse || preview.panelHover
                readonly property bool draggable: !chip.divider && chip.modelData.pinIndex >= 0
                readonly property bool lifted: root.dragActive && chip.draggable && chip.index === root.dragFrom
                readonly property bool dropBefore: root.dragActive && chip.draggable
                    && chip.index === root.dragTo && root.dragTo > root.dragFrom
                readonly property bool dropAfter: root.dragActive && chip.draggable
                    && chip.index === root.dragTo && root.dragTo < root.dragFrom
                width: chip.divider ? 6 * s : root.chipW
                height: root.dockH

                Rectangle {
                    visible: chip.divider
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 22 * s
                    color: Qt.alpha(root.dockHair, 0.7)
                }

                Rectangle {
                    visible: chip.dropBefore || chip.dropAfter
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: chip.dropBefore ? parent.left : undefined
                    anchors.right: chip.dropAfter ? parent.right : undefined
                    width: 2 * s
                    height: parent.height - 22 * s
                    radius: width / 2
                    color: root.dockActive
                }

                Image {
                    id: chipIcon
                    visible: !chip.divider
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: (root.titled ? 9 : 12) * s
                    width: (root.titled ? 27 : 32) * s
                    height: (root.titled ? 27 : 32) * s
                    sourceSize.width: Math.round((root.titled ? 54 : 64) * s)
                    sourceSize.height: Math.round((root.titled ? 54 : 64) * s)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                    transformOrigin: Item.Bottom
                    source: !chip.divider ? root.iconForName(
                        chip.modelData.icon ? chip.modelData.icon : chip.modelData.cls) : ""
                    opacity: !chip.modelData.running
                        && (chip.modelData.pinned || chip.modelData.suggested)
                        ? 0.8 : (chip.hover || chip.modelData.active) ? 1 : 0.9
                    scale: chip.lifted ? (root.titled ? 1.16 : 1.2)
                        : chip.hover ? (root.titled ? 1.27 : 1.32) : 1
                    Behavior on scale { NumberAnimation { duration: Motion.dockFast } }
                    Behavior on opacity { NumberAnimation { duration: Motion.dockFast } }
                }

                Text {
                    visible: !chip.divider && root.titled
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: chipIcon.bottom
                    anchors.topMargin: 4 * s
                    width: parent.width - 6 * s
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    font.pixelSize: 10 * s
                    font.weight: Font.DemiBold
                    color: root.dockCopy
                    opacity: chip.hover ? 1 : 0.85
                    Behavior on color { ColorAnimation { duration: Motion.dockFast } }
                    Behavior on opacity { NumberAnimation { duration: Motion.dockFast } }
                    text: root.titled && !chip.divider ? (chip.modelData.name || "") : ""
                }

                Rectangle {
                    visible: !chip.divider && chip.modelData.running
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 8 * s
                    width: 4 * s
                    height: 4 * s
                    radius: width / 2
                    color: chip.modelData.active ? root.dockActive : root.dockDotIdle
                    Behavior on color { ColorAnimation { duration: Motion.dockFast } }
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    visible: !chip.divider
                    hoverEnabled: true
                    onContainsMouseChanged: if (containsMouse) preview.dismissed = false
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: chip.lifted ? Qt.ClosedHandCursor
                        : chip.draggable ? Qt.OpenHandCursor : Qt.PointingHandCursor
                    onPressed: (mouse) => {
                        if (mouse.button === Qt.LeftButton)
                            root.beginDrag(chip.draggable ? chip.index : -1, mouse);
                    }
                    onPositionChanged: (mouse) => {
                        if (root.dragFrom === chip.index)
                            root.trackDrag(chip, mouse);
                    }
                    onReleased: (mouse) => {
                        if (root.dragFrom === chip.index)
                            root.endDrag();
                    }
                    onClicked: (mouse) => {
                        if (root.dragMoved) {
                            root.dragMoved = false;
                            return;
                        }
                        root.requestLauncherDismiss();
                        if (mouse.button === Qt.RightButton)
                            root.togglePin(root.items[index]);
                        else
                            root.activate(root.items[index]);
                    }
                }

                Tooltip {
                    show: chip.hover && !preview.shown && !chip.divider
                    s: root.s
                    placement: "above"
                    title: chip.divider ? "" : chip.modelData.name
                }

                Item {
                    id: preview
                    readonly property var wins: (chip.modelData.rev >= 0) && root.items[index]
                        && root.items[index].windows
                        ? root.orderWindows(root.items[index].windows) : []
                    readonly property bool shown: wins.length > 0 && !root.down && !root.dragActive
                        && !preview.dismissed && (area.containsMouse || preview.panelHover)
                    property bool dismissed: false
                    property bool panelHover: false
                    property int hoverIndex: -1
                    readonly property var shownWins: wins.slice(0, 6)
                    readonly property int cols: shownWins.length > 1 ? 2 : 1
                    readonly property int rows: Math.max(1, Math.ceil(shownWins.length / cols))
                    readonly property real cardW: (cols === 1 ? 252 : 196) * s
                    readonly property real thumbH: cardW * 0.625
                    readonly property real cardH: thumbH + 30 * s
                    readonly property real pad: 10 * s
                    readonly property real gap: 10 * s
                    readonly property real gridGap: 8 * s
                    readonly property real naturalW: cols * cardW + (cols - 1) * gridGap + 2 * pad
                    readonly property real naturalH: rows * cardH + (rows - 1) * gridGap + 2 * pad + gap
                    width: naturalW
                    height: naturalH
                    opacity: shown ? 1 : 0
                    visible: opacity > 0.01
                    scale: shown ? 1 : 0.96
                    transformOrigin: Item.Bottom
                    anchors.bottom: parent.top
                    anchors.bottomMargin: 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    z: 100
                    transform: Translate {
                        id: previewLift
                        y: preview.shown ? 0 : 12 * s
                        Behavior on y {
                            NumberAnimation {
                                duration: Motion.dockMorph
                                easing.type: Motion.dockEase
                                easing.bezierCurve: Motion.morphCurve
                            }
                        }
                    }
                    Behavior on opacity {
                        NumberAnimation {
                            duration: Motion.dockMorph
                            easing.type: Motion.dockEase
                            easing.bezierCurve: Motion.morphCurve
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: Motion.dockMorph
                            easing.type: Motion.dockEase
                            easing.bezierCurve: Motion.morphCurve
                        }
                    }

                    onVisibleChanged: {
                        root.previewOpen = visible;
                        if (!visible)
                            hoverIndex = -1;
                    }

                    Rectangle {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: preview.gap
                        radius: 14 * s
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: root.dockPaneTop; Behavior on color { ColorAnimation { duration: Motion.dockFast } } }
                            GradientStop { position: 1.0; color: root.dockPaneBot; Behavior on color { ColorAnimation { duration: Motion.dockFast } } }
                        }
                        border.width: 1
                        border.color: root.dockBorder
                        Behavior on border.color { ColorAnimation { duration: Motion.dockFast } }
                        clip: true
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            shadowEnabled: true
                            shadowColor: root.dockDim
                            shadowBlur: 1.0
                            shadowVerticalOffset: 8 * root.s
                        }

                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: parent.height * 0.35
                            radius: parent.radius - 2
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: root.dockSheen; Behavior on color { ColorAnimation { duration: Motion.dockFast } } }
                                GradientStop { position: 1.0; color: "transparent" }
                            }
                        }
                    }

                    Grid {
                        anchors.top: parent.top
                        anchors.topMargin: preview.pad
                        anchors.horizontalCenter: parent.horizontalCenter
                        columns: preview.cols
                        columnSpacing: preview.gridGap
                        rowSpacing: preview.gridGap

                        Repeater {
                            model: preview.visible ? preview.shownWins : []

                            delegate: Rectangle {
                                id: thumbCard
                                required property var modelData
                                required property int index

                                readonly property string appKey: modelData.appId
                                    ? modelData.appId : (modelData.raw && modelData.raw.class ? modelData.raw.class : "")
                                readonly property string iconSrc: root.iconForWindow(appKey)
                                readonly property string appLabel: appKey.length > 0 ? appKey.toUpperCase() : "WINDOW"
                                readonly property bool activeWin: modelData.activated
                                readonly property bool hot: preview.hoverIndex === index
                                readonly property bool canCapture: Wm.caps.windowCapture && modelData.capture !== null && modelData.capture !== undefined
                                readonly property real srcRatio: {
                                    if (modelData.size && modelData.size.length >= 2 && modelData.size[1] > 0)
                                        return modelData.size[0] / modelData.size[1];
                                    return 16 / 10;
                                }
                                readonly property real fitW: srcRatio >= 1.6
                                    ? preview.cardW : preview.thumbH * srcRatio
                                readonly property real fitH: srcRatio >= 1.6
                                    ? preview.cardW / srcRatio : preview.thumbH

                                width: preview.cardW
                                height: preview.cardH
                                radius: 10 * s
                                color: hot ? root.dockHighlight : Qt.alpha(root.dockCream, root.dockEffLight ? 0.045 : 0.06)
                                border.width: 1
                                border.color: root.dockBorder
                                clip: true

                                Behavior on color { ColorAnimation { duration: Motion.dockFast } }

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    height: preview.thumbH
                                    color: Qt.rgba(0, 0, 0, 0.28)
                                    clip: true

                                    DockPreviewCapture {
                                        id: shot
                                        anchors.fill: parent
                                        visible: thumbCard.canCapture
                                        source: thumbCard.canCapture ? modelData.capture : null
                                        fitW: thumbCard.fitW
                                        fitH: thumbCard.fitH
                                    }

                                    Column {
                                        anchors.centerIn: parent
                                        visible: !shot.hasContent
                                        width: parent.width - 16 * s
                                        spacing: 7 * s

                                        Rectangle {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: Math.min(48 * s, parent.width)
                                            height: width
                                            radius: 13 * s
                                            color: Qt.alpha(root.dockCream, root.dockEffLight ? 0.07 : 0.09)
                                            border.width: 1
                                            border.color: root.dockBorder

                                            Image {
                                                anchors.centerIn: parent
                                                width: Math.min(30 * s, parent.width * 0.64)
                                                height: width
                                                sourceSize.width: Math.round(60 * s)
                                                sourceSize.height: Math.round(60 * s)
                                                fillMode: Image.PreserveAspectFit
                                                source: thumbCard.iconSrc
                                            }
                                        }

                                        Text {
                                            width: parent.width
                                            horizontalAlignment: Text.AlignHCenter
                                            elide: Text.ElideRight
                                            maximumLineCount: 1
                                            text: thumbCard.appLabel
                                            color: root.dockFaint
                                            font.pixelSize: 8 * s
                                            font.weight: Font.DemiBold
                                            font.letterSpacing: 1.1 * s
                                        }
                                    }
                                }

                                Text {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    anchors.leftMargin: 8 * s
                                    anchors.rightMargin: 8 * s
                                    anchors.bottomMargin: 5 * s
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    text: modelData.title ? modelData.title : "(untitled)"
                                    color: root.dockCopy
                                    font.pixelSize: 10.5 * s
                                    font.weight: thumbCard.activeWin ? Font.DemiBold : Font.Medium
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: panel
                        anchors.fill: parent
                        enabled: preview.shown
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton
                        cursorShape: Qt.PointingHandCursor

                        function indexAt(x, y) {
                            const gx = x - preview.pad;
                            const gy = y - preview.pad;
                            if (gx < 0 || gy < 0 || gx >= preview.cols * preview.cardW + (preview.cols - 1) * preview.gridGap)
                                return -1;
                            const col = Math.floor(gx / (preview.cardW + preview.gridGap));
                            const row = Math.floor(gy / (preview.cardH + preview.gridGap));
                            if (col < 0 || col >= preview.cols || row < 0)
                                return -1;
                            const cx = gx - col * (preview.cardW + preview.gridGap);
                            const cy = gy - row * (preview.cardH + preview.gridGap);
                            if (cx > preview.cardW || cy > preview.cardH)
                                return -1;
                            const idx = row * preview.cols + col;
                            return idx < preview.shownWins.length ? idx : -1;
                        }

                        onEntered: preview.panelHover = true
                        onExited: {
                            preview.panelHover = false;
                            preview.hoverIndex = -1;
                        }
                        onPositionChanged: preview.hoverIndex = indexAt(mouseX, mouseY)
                        onClicked: {
                            const i = indexAt(mouseX, mouseY);
                            if (i < 0)
                                return;
                            const win = preview.shownWins[i];
                            preview.dismissed = true;
                            preview.panelHover = false;
                            root.previewOpen = false;
                            root.requestLauncherDismiss();
                            Wm.focusWindow(win);
                        }
                    }
                }
            }
        }
    }
    }

    Item {
        id: launcherSlot
        anchors.right: gearSlot.left
        anchors.rightMargin: 6 * s
        anchors.verticalCenter: parent.verticalCenter
        width: root.dockH
        height: root.dockH
        readonly property bool hover: launcherArea.containsMouse

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.left
            anchors.rightMargin: 5 * s
            width: 1
            height: 24 * s
            color: root.dockBorder
        }

        GlyphIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: root.titled ? 13 * s : (parent.height - 19 * s) / 2
            width: 19 * s
            height: 19 * s
            name: "grid"
            stroke: 1.8
            color: launcherSlot.hover ? root.dockCream : root.dockCopy
            Behavior on color { ColorAnimation { duration: Motion.dockFast } }
        }

        Text {
            visible: root.titled
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 40 * s
            width: parent.width - 6 * s
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            maximumLineCount: 1
            font.pixelSize: 10 * s
            font.weight: Font.DemiBold
            color: root.dockCopy
            opacity: launcherSlot.hover ? 1 : 0.85
            Behavior on opacity { ColorAnimation { duration: Motion.dockFast } }
            text: "Apps"
        }

        MouseArea {
            id: launcherArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                var dw = null
                if (typeof dockWin !== "undefined") {
                    if (dockWin.dockPanelAlive && dockWin.dockSurface === "dockLauncher") {
                        root.closeSettings()
                        dockWin.dockPanelAlive = false
                        root.settingsOpen = false
                        dockWin.dockSurface = "dockSettings"
                    } else {
                        root.settingsOpen = false
                        dockWin.dockSurface = "dockLauncher"
                        dockWin.dockPanelAlive = true
                    }
                    return
                }
                if (root.requestDockLauncher) root.requestDockLauncher()
            }
        }

        Tooltip {
            show: launcherSlot.hover
            s: root.s
            placement: "above"
            title: "App launcher"
        }
    }

    Item {
        id: gearSlot
        anchors.right: parent.right
        anchors.rightMargin: 10 * s
        anchors.verticalCenter: parent.verticalCenter
        width: root.dockH
        height: root.dockH
        readonly property bool hover: gearArea.containsMouse

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.left
            anchors.rightMargin: 5 * s
            width: 1
            height: 24 * s
            color: root.dockBorder
        }

        GlyphIcon {
            id: gearIcon
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: root.titled
                ? 13 * s
                : (parent.height - 19 * s) / 2
            width: 19 * s
            height: 19 * s
            name: "cog"
            stroke: 1.8
            color: root.settingsOpen ? root.dockAccent
                : (gearSlot.hover ? root.dockCream : root.dockCopy)
            Behavior on color { ColorAnimation { duration: Motion.dockFast } }
        }

        Text {
            visible: root.titled
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 40 * s
            width: parent.width - 6 * s
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            maximumLineCount: 1
            font.pixelSize: 10 * s
            font.weight: Font.DemiBold
            color: root.settingsOpen ? root.dockAccent : root.dockCopy
            opacity: gearSlot.hover ? 1 : 0.85
            Behavior on opacity { ColorAnimation { duration: Motion.dockFast } }
            text: "Settings"
        }

        MouseArea {
            id: gearArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleSettings()
        }

        Tooltip {
            show: gearSlot.hover
            s: root.s
            placement: "above"
            title: "Dock settings"
        }
    }

    readonly property real panelGap: 10 * s

    signal requestDockLauncher()

    signal requestLauncherDismiss()
}
