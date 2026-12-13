pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../Singletons"
import "../components"

PillSurface {
    id: root

    property int focusIndex: 0

    property bool initialSyncDone: false

    property bool searching: false
    property string query: ""

    property bool whSource: false
    readonly property bool whTyping: searchField.input.activeFocus
    property var wallResults: []
    property bool whBlocked: false
    property var thumbLocal: ({})
    property var thumbQueue: []
    property int thumbTick: 0
    property bool thumbBusy: false
    property int whPage: 1
    property var whPending: null
    property int whGen: 0
    property string whSort: "hot"
    readonly property var whSortBase: [
        { label: "Favourites", value: "favorites" },
        { label: "Top", value: "top" },
        { label: "Latest", value: "latest" },
        { label: "Random", value: "random" }
    ]
    readonly property string whSortLabel: {
        var m = { hot: "Hot", favorites: "Favourites", top: "Top", latest: "Latest", random: "Random" };
        return m[root.whSort] || "Hot";
    }
    property bool whTagSearch: false
    readonly property Item whSlot: root.whSource ? whSortRow : filterRow

    readonly property bool fpsVisible: {
        if (root.focusIndex < 0 || root.focusIndex >= root.localItems.length)
            return false;
        return root.isMotion(root.localItems[root.focusIndex].path);
    }

    property bool editingDir: false

    property string kindFilter: "all"

    readonly property var fitOptions: [
        { label: "Cover", value: "crop", desc: "Fill the screen, cropping overflow" },
        { label: "Contain", value: "fit", desc: "Fit the whole image" },
        { label: "Stretch", value: "stretch", desc: "Stretch to fill" },
        { label: "Center", value: "no", desc: "Native size, centered" }
    ]

    readonly property string fitLabel: {
        for (var i = 0; i < fitOptions.length; i++)
            if (String(fitOptions[i].value) === String(Flags.wallpaperFit))
                return fitOptions[i].label;
        return "Cover";
    }

    readonly property string fitDesc: {
        for (var i = 0; i < fitOptions.length; i++)
            if (String(fitOptions[i].value) === String(Flags.wallpaperFit))
                return fitOptions[i].desc;
        return "";
    }

    readonly property var transitionOptions: [
        { label: "Wave", value: "wave", desc: "Wavy sweep across the screen" },
        { label: "Fade", value: "fade", desc: "Smooth crossfade" },
        { label: "Wipe", value: "wipe", desc: "Straight sweep at an angle" },
        { label: "Grow", value: "grow", desc: "Circle expanding from the centre" },
        { label: "Slide", value: "left", desc: "New wallpaper slides in" },
        { label: "Random", value: "random", desc: "Pick a different effect each time" },
        { label: "Off", value: "none", desc: "Instant, no animation" }
    ]

    readonly property string transitionLabel: {
        for (var i = 0; i < transitionOptions.length; i++)
            if (String(transitionOptions[i].value) === String(Flags.wallpaperTransition))
                return transitionOptions[i].label;
        return "Wave";
    }

    readonly property string transitionDesc: {
        for (var i = 0; i < transitionOptions.length; i++)
            if (String(transitionOptions[i].value) === String(Flags.wallpaperTransition))
                return transitionOptions[i].desc;
        return "";
    }

    readonly property bool menuOpen: filterRow.open || whSortRow.open || dFps.open || dFit.open || dTransition.open

    function toggleMenu(m) {
        var was = m.open;
        filterRow.open = false;
        whSortRow.open = false;
        dFps.open = false;
        dFit.open = false;
        dTransition.open = false;
        m.open = !was;
    }

    function menuMove(dir) {
        if (dTransition.open)
            dTransition.moveSel(dir);
        else if (dFit.open)
            dFit.moveSel(dir);
        else if (dFps.open)
            dFps.moveSel(dir);
        else if (whSortRow.open)
            whSortRow.moveSel(dir);
        else if (filterRow.open)
            filterRow.moveSel(dir);
    }

    function menuPick() {
        if (dTransition.open)
            dTransition.pickSel();
        else if (dFit.open)
            dFit.pickSel();
        else if (dFps.open)
            dFps.pickSel();
        else if (whSortRow.open)
            whSortRow.pickSel();
        else if (filterRow.open)
            filterRow.pickSel();
    }

    function menuClose() {
        filterRow.open = false;
        whSortRow.open = false;
        dFps.open = false;
        dFit.open = false;
        dTransition.open = false;
    }

    function isVideo(path) {
        return /\.(mp4|webm|mkv|mov)$/i.test(path);
    }

    function isMotion(path) {
        return /\.gif(\?|$)/i.test(path) || isVideo(path);
    }

    function resetStrip() {
        root.wallResults = [];
        root.focusIndex = 0;
        root.pos = 0;
    }

    readonly property var monMap: {
        var scr = Quickshell.screens;
        if (scr.length < 2)
            return { w: 0, h: 0, tiles: [] };
        var minX = Infinity, minY = Infinity, maxX = -Infinity, maxY = -Infinity;
        for (var i = 0; i < scr.length; i++) {
            minX = Math.min(minX, scr[i].x);
            minY = Math.min(minY, scr[i].y);
            maxX = Math.max(maxX, scr[i].x + scr[i].width);
            maxY = Math.max(maxY, scr[i].y + scr[i].height);
        }
        var k = Math.min(Math.min(26 * scr.length, 120) * s / (maxX - minX), (22 * s) / (maxY - minY));
        var tiles = [];
        for (i = 0; i < scr.length; i++)
            tiles.push({
                name: scr[i].name,
                x: (scr[i].x - minX) * k,
                y: (scr[i].y - minY) * k,
                w: scr[i].width * k,
                h: scr[i].height * k
            });
        return { w: (maxX - minX) * k, h: (maxY - minY) * k, tiles: tiles };
    }

    readonly property var localItems: {
        if (kindFilter === "all")
            return Walls.entries;
        var wantMotion = kindFilter === "motion";
        var out = [];
        for (var i = 0; i < Walls.entries.length; i++)
            if (isMotion(Walls.entries[i].path) === wantMotion)
                out.push(Walls.entries[i]);
        return out;
    }

    readonly property var localFilter: {
        var q = root.query.trim().toLowerCase();
        var out = [];
        if (q.length === 0)
            return out;
        for (var i = 0; i < root.localItems.length; i++) {
            if (root.localItems[i].name.toLowerCase().indexOf(q) >= 0)
                out.push(root.localItems[i]);
        }
        return out;
    }

    onKindFilterChanged: Qt.callLater(centerOnCurrent)

    readonly property var items: root.whSource
        ? root.wallResults
        : ((searching && query.length > 0) ? root.localFilter : localItems)
    readonly property int itemCount: items.length

    property bool hintShown: false

    property string monHover: ""

    property bool previewArmed: true

    onFocusIndexChanged: {
        hintShown = false;
        hintDwell.restart();
        previewArmed = false;
        previewArm.restart();
        root.setWindow(root.focusWindow());
    }

    Timer {
        id: previewArm
        interval: 300
        onTriggered: root.previewArmed = true
    }

    onItemsChanged: if (focusIndex >= itemCount) focusIndex = Math.max(0, itemCount - 1);

    Timer {
        id: hintDwell
        interval: 600
        onTriggered: root.hintShown = true
    }

    property real pos: 0

    clip: true

    readonly property var slotW:      [196, 126, 104, 88, 74]
    readonly property var slotH:      [110, 71, 59, 50, 42]
    readonly property var slotCX:     [0, 143, 244, 326, 393]
    readonly property var slotBright: [1, 0.56, 0.42, 0.30, 0.22]
    readonly property var slotSat:    [1, 0.65, 0.55, 0.45, 0.40]

    function slotLerp(arr, ao) {
        if (ao >= 4)
            return arr[4];
        var i = Math.floor(ao);
        var f = ao - i;
        return arr[i] + (arr[i + 1] - arr[i]) * f;
    }

    function offsetX(off) {
        var ao = Math.abs(off);
        var cx = ao <= 4 ? slotLerp(slotCX, ao) : slotCX[4] + (ao - 4) * 60;
        return (off < 0 ? -cx : cx) * s;
    }

    function move(delta) {
        if (itemCount === 0)
            return;
        focusIndex = Math.max(0, Math.min(itemCount - 1, focusIndex + delta));
    }

    FrameAnimation {
        running: root.active && root.pos !== root.focusIndex
        onTriggered: {
            var k = 1 - Math.exp(-frameTime / 0.14);
            var next = root.pos + (root.focusIndex - root.pos) * k;
            root.pos = Math.abs(next - root.focusIndex) < 0.005 ? root.focusIndex : next;
        }
    }

    readonly property int tileSlots: 17
    property int poolStart: 0
    readonly property int tileCount: Math.min(tileSlots, Math.max(0, itemCount))

    function focusWindow() {
        if (itemCount <= tileSlots)
            return 0;
        var keep = 5;
        var lo = Math.max(0, Math.min(itemCount - tileSlots, root.poolStart));
        if (root.focusIndex < lo + keep)
            return Math.max(0, Math.min(itemCount - tileSlots, root.focusIndex - keep));
        if (root.focusIndex > lo + tileSlots - 1 - keep)
            return Math.max(0, Math.min(itemCount - tileSlots, root.focusIndex - (tileSlots - 1 - keep)));
        return lo;
    }

    function setWindow(start) {
        if (tilePool === undefined)
            return;
        var ts = root.tileSlots;
        var total = root.itemCount;
        var lo = Math.max(0, Math.min(Math.max(0, total - ts), start));
        var pool = tilePool;
        var freed = [];
        var reused = {};
        var i, d, gi;
        for (i = 0; i < pool.count; i++) {
            d = pool.itemAt(i);
            if (d == null)
                continue;
            gi = d.gridIndex;
            if (gi >= lo && gi < lo + ts)
                reused[gi] = true;
            else
                freed.push(d);
        }
        var fi = 0;
        for (gi = lo; gi < lo + ts && gi < total; gi++) {
            if (reused[gi])
                continue;
            if (fi >= freed.length)
                break;
            freed[fi++].gridIndex = gi;
        }
        while (fi < freed.length)
            freed[fi++].gridIndex = -1;
        root.poolStart = lo;
    }

    onItemCountChanged: Qt.callLater(function () {
        if (root.focusIndex >= root.itemCount)
            root.focusIndex = Math.max(0, root.itemCount - 1);
        root.setWindow(root.focusWindow());
    })

    Component.onCompleted: root.setWindow(root.focusWindow())

    function activate() {
        if (focusIndex < 0 || focusIndex >= itemCount)
            return;
        var entry = items[focusIndex];
        if (entry.image !== undefined) {
            if (dlProc.running)
                return;
            dlProc.target = entry.image;
            dlProc.command = ["bash", root.searchScript, "download", entry.image];
            dlProc.running = true;
        } else {
            Walls.apply(entry.path);
        }
    }

    function centerOnCurrent() {
        var idx = 0;
        for (var i = 0; i < localItems.length; i++)
            if (localItems[i].path === Walls.current) {
                idx = i;
                break;
            }
        focusIndex = idx;
        pos = idx;
    }

    function exitSearch() {
        searching = false;
        query = "";
        searchField.text = "";
        if (root.whSource) {
            root.wallResults = [];
            root.whTagSearch = false;
            root.refreshWallhaven();
        } else {
            centerOnCurrent();
        }
    }

    function refreshWallhaven(page) {
        const gen = ++root.whGen;
        const cmd = ["bash", root.searchScript, "whsearch", root.query,
            page !== undefined ? page : root.whPage, root.whSort];
        if (searchProc.running) {
            root.whPending = { cmd: cmd, gen: gen };
            return;
        }
        root.whPending = null;
        searchProc.command = cmd;
        searchProc.gen = gen;
        searchProc.running = true;
    }

    function whPageMove(dir) {
        if (!root.whSource || dlProc.running)
            return;
        var next = root.whPage + dir;
        if (next < 1)
            return;
        root.whPage = next;
        root.resetStrip();
        root.refreshWallhaven(next);
    }

    function searchWallhavenNow() {
        if (!root.whSource)
            return;
        root.whPage = 1;
        root.resetStrip();
        root.whTagSearch = root.query.trim().length > 0;
        if (root.whTagSearch && root.whSort === "hot")
            root.whSort = "favorites";
        root.refreshWallhaven(1);
        searchField.input.focus = false;
    }

    function toggleWallhaven() {
        root.menuClose();
        if (root.whSource) {
            root.whSource = false;
            root.whTagSearch = false;
            root.wallResults = [];
            if (root.searching)
                root.exitSearch();
            else
                root.centerOnCurrent();
        } else {
            if (root.searching) {
                root.searching = false;
                root.query = "";
                searchField.text = "";
            }
            root.whSource = true;
            root.resetStrip();
            root.refreshWallhaven();
        }
    }

    function startSearch(ch) {
        searching = true;
        focusIndex = 0;
        pos = 0;
        searchField.text = ch;
        Qt.callLater(searchField.input.forceActiveFocus);
    }

    function whTypeChar(ch) {
        const inp = searchField.input;
        const pos = Math.min(inp.cursorPosition, inp.text.length);
        if (!inp.activeFocus)
            inp.forceActiveFocus();
        inp.text = inp.text.slice(0, pos) + ch + inp.text.slice(pos);
        inp.cursorPosition = pos + ch.length;
    }

    function whBackspace() {
        const inp = searchField.input;
        const pos = Math.min(inp.cursorPosition, inp.text.length);
        if (!inp.activeFocus)
            inp.forceActiveFocus();
        if (pos > 0) {
            inp.text = inp.text.slice(0, pos - 1) + inp.text.slice(pos);
            inp.cursorPosition = pos - 1;
        } else {
            inp.cursorPosition = 0;
        }
    }

    onActiveChanged: if (active) {
        Walls.warm();
        searching = false;
        editingDir = false;
        query = "";
        searchField.text = "";
        root.initialSyncDone = false;
        if (root.whSource) {
            focusIndex = 0;
            pos = 0;
            whTagSearch = false;
            refreshWallhaven();
        } else if (localItems.length > 0) {
            Walls.syncCurrent();
        } else {
        }
        hintShown = false;
        hintDwell.restart();
    } else if (!root.active) {
        filterRow.open = false;
        whSortRow.open = false;
        dFit.open = false;
        searching = false;
        query = "";
        searchField.text = "";
        wallResults = [];
        whSource = false;
        whTagSearch = false;
        whPending = null;
        whGen++;
        thumbQueue = [];
        thumbLocal = {};
        thumbBusy = false;
        thumbProc.running = false;
        thumbProc.thumbUrl = "";
        dimsCache = {};
    }

    Connections {
        target: Walls
        function onEntriesChanged() {
            if (!root.whSource && !root.searching && root.focusIndex >= Walls.count)
                root.focusIndex = Math.max(0, Walls.count - 1);
        }

        function onRefreshDone() {
            if (root.active && !root.whSource && !(root.searching && root.query.length > 0)) {
                if (!root.initialSyncDone) {
                    root.initialSyncDone = true;
                    root.centerOnCurrent();
                }
            }
        }
    }

    readonly property string searchScript: Config.hyprPath("scripts", "wallpaper-search.sh")

    property var dimsCache: ({})

    readonly property string focusedLocalPath: {
        if (focusIndex < 0 || focusIndex >= itemCount)
            return "";
        var e = items[focusIndex];
        return (e && e.path !== undefined) ? e.path : "";
    }

    onFocusedLocalPathChanged: dimsDebounce.restart()

    Timer {
        id: dimsDebounce
        interval: 320
        onTriggered: {
            if (!root.active)
                return;
            var p = root.focusedLocalPath;
            if (p === "" || root.dimsCache[p] !== undefined)
                return;
            dimsProc.running = false;
            dimsProc.path = p;
            dimsProc.command = ["sh", "-c",
                "ffprobe -v quiet -select_streams v:0 -show_entries stream=width,height -of csv=s=x:p=0 \"$1\" | head -1",
                "_", p];
            dimsProc.running = true;
        }
    }

    Process {
        id: dimsProc
        property string path: ""
        stdout: StdioCollector {
            onStreamFinished: {
                var t = this.text.trim();
                if (t.length && dimsProc.path.length) {
                    var c = Object.keys(root.dimsCache).length > 400
                        ? {} : Object.assign({}, root.dimsCache);
                    c[dimsProc.path] = t;
                    root.dimsCache = c;
                }
            }
        }
    }

    Process {
        id: searchProc
        property int gen: 0

        onExited: function (exitCode) {
            if (!root.whPending)
                return;
            const next = root.whPending;
            root.whPending = null;
            if (!root.whSource)
                return;
            searchProc.command = next.cmd;
            searchProc.gen = next.gen;
            searchProc.running = true;
        }

        stdout: StdioCollector {
            onStreamFinished: {
                var out = [];
                var parsed = null;
                try {
                    parsed = JSON.parse(this.text);
                } catch (e) {
                    parsed = null;
                }
                if (parsed && !Array.isArray(parsed) && parsed.wallhaven === "blocked") {
                    root.whBlocked = true;
                    root.wallResults = [];
                    root.thumbQueue = [];
                    root.searching = false;
                    return;
                }
                if (searchProc.gen < root.whGen)
                    return;
                if (Array.isArray(parsed))
                    out = parsed;
                if (root.whSource) {
                    root.whBlocked = false;
                    root.wallResults = out;
                    root.thumbLocal = {};
                    root.enqueueThumbs();
                    root.focusIndex = 0;
                    root.pos = 0;
                }
            }
        }
    }

    function enqueueThumbs() {
        root.thumbQueue = [];
        var seen = {};
        for (var i = 0; i < root.wallResults.length; i++) {
            var t = root.wallResults[i].thumb;
            if (t && typeof t === "string" && !(t in seen)) {
                seen[t] = true;
                if (!root.thumbLocal[t])
                    root.thumbQueue.push(t);
            }
        }
        root.pumpThumb();
    }

    function pumpThumb() {
        if (root.thumbBusy)
            return;
        while (root.thumbQueue.length > 0) {
            var u = root.thumbQueue.shift();
            if (root.thumbLocal[u])
                continue;
            thumbProc.thumbUrl = u;
            thumbProc.command = ["bash", root.searchScript, "thumbget", u];
            root.thumbBusy = true;
            thumbProc.running = true;
            return;
        }
    }

    Process {
        id: thumbProc
        property string thumbUrl: ""
        stdout: StdioCollector {
            onStreamFinished: {
                var p = this.text.trim();
                if (p.length) {
                    root.thumbLocal[thumbProc.thumbUrl] = p;
                    root.thumbTick++;
                } else {
                    root.thumbQueue = [];
                }
                root.thumbBusy = false;
                thumbProc.thumbUrl = "";
                root.pumpThumb();
            }
        }
    }

    Timer {
        id: thumbPump
        interval: 200
        repeat: true
        running: root.whSource
        onTriggered: root.pumpThumb()
    }

    Timer {
        id: whRetry
        interval: 60000
        repeat: true
        running: root.whBlocked && root.whSource
        onTriggered: if (root.whSource) root.refreshWallhaven()
    }

    Process {
        id: dlProc
        property string target: ""
        property string failed: ""
        property string savedPath: ""
        stdout: StdioCollector {
            onStreamFinished: dlProc.savedPath = this.text.trim()
        }
        onExited: function(exitCode) {
            if (exitCode === 0 && savedPath.length) {
                failed = "";
                Walls.refresh();
                Walls.apply(savedPath);
                if (root.whSource) {
                    searchField.input.focus = false;
                } else {
                    root.exitSearch();
                }
            } else {
                failed = target;
            }
            savedPath = "";
        }
    }

    SearchField {
        id: searchField
        anchors.top: parent.top
        anchors.topMargin: 8 * root.s
        anchors.left: parent.left
        anchors.leftMargin: 20 * root.s
        anchors.right: whChip.left
        anchors.rightMargin: 6 * root.s
        s: root.s
        kanji: "探"
        placeholder: root.whSource ? "Search wallhaven tags" : "Filter wallpapers"
        visible: root.searching || root.whSource
        enabled: root.searching || root.whSource
        horizontalNav: true
        z: 30
        onTextChanged: root.query = text
        onMoved: (d) => root.move(d)
        onAccepted: root.whSource ? root.searchWallhavenNow() : root.activate()
        onDismissed: root.exitSearch()
        onKeyPressed: (e) => {
            if (!root.whSource
                && e.key === Qt.Key_Backspace && root.query.length <= 1
                && searchField.input.selectedText.length === 0) {
                root.exitSearch();
                e.accepted = true;
            }
        }
    }

    Dropdown {
        id: filterRow
        anchors.top: parent.top
        anchors.topMargin: 9 * root.s
        anchors.right: dTransition.left
        anchors.rightMargin: 8 * root.s
        z: 55
        s: root.s
        visible: !root.whSource
        options: [{ label: "all", value: "all" }, { label: "still", value: "still" }, { label: "live", value: "motion" }]
        value: root.kindFilter
        title: "Filter"
        desc: "Show every, still-only or live-only wallpaper"
        onChipClicked: root.toggleMenu(filterRow)
        onPicked: (v) => root.kindFilter = v
    }

    Dropdown {
        id: whSortRow
        anchors.top: parent.top
        anchors.topMargin: 9 * root.s
        anchors.right: dTransition.left
        anchors.rightMargin: 8 * root.s
        z: 55
        s: root.s
        visible: root.whSource
        options: root.whTagSearch ? root.whSortBase
            : [{ label: "Hot", value: "hot" }].concat(root.whSortBase)
        value: root.whSort
        title: "Sort: " + root.whSortLabel
        desc: root.whSort === "top"
            ? "Most loved recently — this month, or this year when a tag has nothing that recent"
            : root.whTagSearch
                ? "How wallhaven orders the results for “" + root.query + "”"
                : "How wallhaven orders the browse feed"
        onChipClicked: root.toggleMenu(whSortRow)
        onPicked: (v) => {
            root.whSort = v;
            root.whPage = 1;
            root.resetStrip();
            root.refreshWallhaven(1);
        }
    }

    IconChip {
        id: whChip
        anchors.top: parent.top
        anchors.topMargin: 9 * root.s
        anchors.right: root.whSlot.left
        anchors.rightMargin: 8 * root.s
        z: 55
        s: root.s
        glyph: "wallpaper"
        glyphColor: root.whSource ? Theme.vermLit : Theme.iconDim
        hoverFill: false
        tooltipTitle: "Wallhaven"
        tooltipDesc: root.whSource
            ? "Browsing wallhaven — click to return to local"
            : "Click to browse wallhaven wallpapers"
        onClicked: root.toggleWallhaven()
    }

    Dropdown {
        id: dTransition
        anchors.top: parent.top
        anchors.topMargin: 9 * root.s
        anchors.right: dFit.left
        anchors.rightMargin: 8 * root.s
        z: 55
        s: root.s
        glyph: "transition"
        options: root.transitionOptions
        value: Flags.wallpaperTransition
        title: "Transition: " + root.transitionLabel
        desc: "Wallpaper change animation — " + root.transitionDesc
        onChipClicked: root.toggleMenu(dTransition)
        onPicked: (v) => {
            Flags.wallpaperTransition = v;
            Walls.applyTransition(v);
        }
    }

    Dropdown {
        id: dFps
        anchors.top: parent.top
        anchors.topMargin: 9 * root.s
        anchors.right: refreshBtn.left
        anchors.rightMargin: 8 * root.s
        z: 55
        s: root.s
        glyph: "waves"
        visible: root.fpsVisible
        options: [
            { label: "15 fps", value: 15 },
            { label: "24 fps", value: 24 },
            { label: "30 fps", value: 30 },
            { label: "60 fps", value: 60 }
        ]
        value: Flags.wallpaperFps
        title: "FPS: " + Flags.wallpaperFps
        desc: "Playback cap for the live wallpaper — lower runs cooler"
        onChipClicked: root.toggleMenu(dFps)
        onPicked: (v) => {
            Flags.wallpaperFps = v;
            Walls.applyFps(v);
        }
    }

    Dropdown {
        id: dFit
        anchors.top: parent.top
        anchors.topMargin: 9 * root.s
        anchors.right: dFps.visible ? dFps.left : refreshBtn.left
        anchors.rightMargin: 8 * root.s
        z: 55
        s: root.s
        glyph: "scaling"
        options: root.fitOptions
        value: Flags.wallpaperFit
        title: "Fit: " + root.fitLabel
        desc: "How the wallpaper fills the screen — " + root.fitDesc
        onChipClicked: root.toggleMenu(dFit)
        onPicked: (v) => {
            Flags.wallpaperFit = v;
            Walls.applyFit(v);
        }
    }

    Rectangle {
        id: menuScrim
        anchors.fill: parent
        z: 50
        visible: root.menuOpen && root.active
        enabled: root.menuOpen && root.active
        color: "transparent"

        MouseArea {
            anchors.fill: parent
            onClicked: root.menuClose()
        }
    }

    IconChip {
        id: refreshBtn
        anchors.top: parent.top
        anchors.topMargin: 9 * root.s
        anchors.right: parent.right
        anchors.rightMargin: 14 * root.s
        z: 40
        s: root.s
        glyph: "refresh"
        hoverBorder: true
        spinning: Walls.refreshing
        tooltipTitle: "Refresh thumbnails"
        tooltipDesc: "Regenerate missing previews"
        onClicked: Walls.refresh()
    }

    Item {
        id: folderRow
        anchors.top: parent.top
        anchors.topMargin: 6 * root.s
        anchors.left: parent.left
        anchors.leftMargin: 20 * root.s
        anchors.right: filterRow.left
        anchors.rightMargin: 12 * root.s
        height: 30 * root.s
        visible: !root.searching && !root.whSource
        z: 30

        Text {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            visible: !root.editingDir
            text: Walls.wpDir
            elide: Text.ElideMiddle
            color: folderHover.hovered ? Theme.subtle : Theme.faint
            font.family: Theme.font
            font.pixelSize: 9.5 * root.s
            Behavior on color { ColorAnimation { duration: Motion.fast } }
        }

        TextInput {
            id: dirField
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            visible: root.editingDir
            enabled: root.editingDir
            clip: true
            color: Theme.cream
            font.family: Theme.font
            font.pixelSize: 11 * root.s
            selectByMouse: true
            selectionColor: Theme.verm
            Keys.onPressed: (e) => {
                if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                    Flags.wallpaperDir = dirField.text.trim();
                    Walls.refresh();
                    root.editingDir = false;
                    e.accepted = true;
                } else if (e.key === Qt.Key_Escape) {
                    root.editingDir = false;
                    e.accepted = true;
                }
            }

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: dirField.text.length === 0
                text: Walls.wpDir
                elide: Text.ElideMiddle
                color: Theme.faint
                font.family: Theme.font
                font.pixelSize: 11 * root.s
            }
        }

        HoverHandler {
            id: folderHover
        }

        MouseArea {
            anchors.fill: parent
            enabled: !root.editingDir
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.editingDir = true;
                dirField.text = Flags.wallpaperDir;
                Qt.callLater(dirField.forceActiveFocus);
            }
        }
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 20 * root.s
        anchors.verticalCenter: parent.verticalCenter
        z: 0
        visible: Flags.showGlyphs && !root.searching && !root.whSource
        text: "壁"
        color: Theme.ghost
        opacity: 0.55
        font.family: Theme.fontJp
        font.weight: Theme.fontJpWeight
        font.pixelSize: 30 * root.s
    }

    Repeater {
        id: tilePool
        model: root.tileCount

        delegate: Item {
            id: tile

            required property int index

            property int gridIndex: -1

            Component.onCompleted: if (tile.gridIndex < 0) root.setWindow(root.focusWindow())
            readonly property var modelData: gridIndex >= 0 && gridIndex < root.itemCount ? root.items[gridIndex] : undefined
            readonly property bool dead: modelData === undefined

            readonly property string thumb: !dead && modelData.thumb !== undefined ? modelData.thumb : ""
            readonly property bool remote: !dead && modelData.image !== undefined

            readonly property string thumbSource: dead ? "" : (remote
                ? (root.thumbTick >= 0 && root.thumbLocal[modelData.thumb] !== undefined ? "file://" + root.thumbLocal[modelData.thumb] : "")
                : ("file://" + thumb + "?v=" + (modelData.mtime !== undefined ? Math.round(modelData.mtime) : 0)))

            readonly property bool isGif: dead ? false : /\.gif(\?|$)/i.test(remote ? (modelData.image || "") : modelData.path)
            readonly property bool showPreview: !dead && focused && root.previewArmed && ao < 0.5
            readonly property string resLabel: dead
                ? ""
                : (remote ? (modelData.w > 0 ? modelData.w + "x" + modelData.h : "")
                  : (root.dimsCache[modelData.path] !== undefined ? root.dimsCache[modelData.path] : ""))
            readonly property bool motion: dead
                ? false
                : (remote ? (modelData.preview !== undefined || isGif)
                  : root.isMotion(modelData.path))

            readonly property real off: gridIndex - root.pos
            readonly property real ao: Math.abs(off)
            readonly property bool focused: !dead && gridIndex === root.focusIndex

            readonly property bool isCurrent: !dead && modelData.path !== undefined
                && modelData.path !== "" && modelData.path === Walls.current
            readonly property real bright: root.slotLerp(root.slotBright, ao)
            readonly property real sat: root.slotLerp(root.slotSat, ao)
            readonly property real corner: (8 + 2 * Math.max(0, 1 - ao)) * root.s

            readonly property real hold: trashHeat.hold
            readonly property bool committing: trashHeat.hold >= trashHeat.tapThreshold
            readonly property real commitProgress: Math.max(0, (trashHeat.hold - trashHeat.tapThreshold) / (1 - trashHeat.tapThreshold))

            readonly property real edgeFade: {
                var soft = 70 * root.s;
                var gap = Math.min(x, root.width - (x + width));
                return Math.max(0, Math.min(1, gap / soft));
            }

            width: root.slotLerp(root.slotW, ao) * root.s
            height: root.slotLerp(root.slotH, ao) * root.s
            x: root.width / 2 + root.offsetX(off) - width / 2
            y: (root.height - height) / 2
            z: 10 - ao
            visible: !dead && ao <= 5
            opacity: edgeFade * (ao <= 4 ? 1 : Math.max(0, 5 - ao))

            onFocusedChanged: if (!focused) trashHeat.cancel()

            ClippingRectangle {
                id: card
                anchors.fill: parent
                radius: tile.corner
                color: Theme.tileBg

                layer.enabled: !tile.dead && tile.ao <= 5
                layer.effect: MultiEffect {
                    saturation: tile.sat - 1
                    shadowEnabled: tile.focused
                    shadowColor: Qt.rgba(0, 0, 0, Theme.shadowOpacity)
                    shadowBlur: 0.7
                    shadowVerticalOffset: 4 * root.s
                }


                Image {
                    id: thumbImage
                    anchors.fill: parent
                    source: tile.ao <= 6 ? tile.thumbSource : ""
                    sourceSize.width: 512
                    sourceSize.height: 220
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    cache: false
                }

                Rectangle {
                    anchors.fill: parent
                    color: Theme.tileBg
                    visible: thumbImage.status === Image.Error
                }

                AnimatedImage {
                    anchors.fill: parent
                    source: tile.showPreview && tile.isGif ? (tile.remote ? tile.modelData.image : "file://" + tile.modelData.path) : ""
                    playing: source != ""
                    visible: status === AnimatedImage.Ready
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                }

                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 6 * root.s
                    width: 4 * root.s
                    height: width
                    radius: width / 2
                    color: Theme.verm
                    visible: tile.isCurrent
                    opacity: tile.ao <= 4 ? 1 : Math.max(0, 4 - tile.ao)
                }

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0, 0, 0, 1)
                    opacity: 1 - tile.bright
                }

                Rectangle {
                    id: consume
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: card.height * tile.commitProgress
                    visible: tile.committing
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.vermBurn, 0.66) }
                        GradientStop { position: 0.74; color: Qt.alpha(Theme.vermLit, 0.30) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.flameGlow, 0.0) }
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        height: 2 * root.s
                        opacity: Math.min(1, tile.commitProgress * 3)
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.alpha(Theme.flameGlow, 0.0) }
                            GradientStop { position: 0.5; color: Theme.flameGlow }
                            GradientStop { position: 1.0; color: Qt.alpha(Theme.flameGlow, 0.0) }
                        }
                    }
                }

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.margins: 5 * root.s
                    visible: tile.motion
                    width: motionText.implicitWidth + 9 * root.s
                    height: motionText.implicitHeight + 4 * root.s
                    radius: height / 2
                    color: Qt.rgba(0, 0, 0, 0.55)

                    Text {
                        id: motionText
                        anchors.centerIn: parent
                        text: "▶"
                        color: Theme.cream
                        font.family: Theme.font
                        font.pixelSize: 7.5 * root.s
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: tile.focused && tile.remote && dlProc.running && dlProc.target === tile.modelData.image
                    text: "saving…"
                    color: Theme.cream
                    font.family: Theme.font
                    font.pixelSize: 11 * root.s
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottomMargin: 6 * root.s
                    visible: tile.focused && tile.resLabel.length > 0 && !(tile.remote && dlProc.running && dlProc.target === tile.modelData.image)
                    width: resText.implicitWidth + 12 * root.s
                    height: resText.implicitHeight + 5 * root.s
                    radius: height / 2
                    color: Qt.rgba(0, 0, 0, 0.55)
                    Text {
                        id: resText
                        anchors.centerIn: parent
                        text: tile.resLabel.replace("x", "×")
                        color: Theme.bright
                        font.family: Theme.font
                        font.pixelSize: 9.5 * root.s
                        font.features: { "tnum": 1 }
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: tile.corner
                color: "transparent"
                border.width: 1
                border.color: {
                    if (tile.remote && dlProc.failed.length && dlProc.failed === tile.modelData.image)
                        return Theme.vermLit;
                    return tile.committing ? Theme.vermLit : Theme.border;
                }
                Behavior on border.color { ColorAnimation { duration: Motion.fast } }
            }

            HeatHold {
                id: trashHeat
                tapThreshold: 0.25
                enabled: !tile.remote && !tile.dead
                onConfirmed: if (!tile.remote && !tile.dead) Walls.trash(tile.modelData.path)
                onTapped: root.activate()
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: {
                    if (!tile.focused)
                        return;
                    if (tile.remote)
                        root.activate();
                    else
                        trashHeat.press();
                }
                onReleased: if (tile.focused && !tile.remote) trashHeat.release()
                onExited: trashHeat.cancel()
                onClicked: if (!tile.focused) root.focusIndex = tile.gridIndex
            }

            Rectangle {
                id: monPick

                property string hoverOut: ""

                onHoverOutChanged: if (tile.focused) root.monHover = hoverOut

                visible: tile.focused && !tile.remote && root.monMap.tiles.length > 0
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 5 * root.s
                width: hoverLabel.width + screenRects.width + 12 * root.s
                height: screenRects.height + 8 * root.s
                radius: 6 * root.s
                color: Qt.rgba(0, 0, 0, 0.62)

                Behavior on width { NumberAnimation { duration: Motion.fast } }

                Text {
                    id: hoverLabel
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: screenRects.left
                    anchors.rightMargin: monPick.hoverOut.length > 0 ? 6 * root.s : 0
                    width: monPick.hoverOut.length > 0 ? implicitWidth : 0
                    clip: true
                    text: monPick.hoverOut
                    color: Theme.cream
                    font.family: Theme.font
                    font.pixelSize: 9 * root.s
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.3 * root.s
                }

                Item {
                    id: screenRects
                    anchors.right: parent.right
                    anchors.rightMargin: 5 * root.s
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.monMap.w
                    height: root.monMap.h

                    Repeater {
                        model: root.monMap.tiles

                        delegate: Rectangle {
                            id: mrect
                            required property var modelData

                            x: mrect.modelData.x + 0.75 * root.s
                            y: mrect.modelData.y + 0.75 * root.s
                            width: Math.max(2, mrect.modelData.w - 1.5 * root.s)
                            height: Math.max(2, mrect.modelData.h - 1.5 * root.s)
                            radius: 3 * root.s
                            color: monHover.hovered ? Qt.alpha(Theme.vermLit, 0.45) : Qt.rgba(1, 1, 1, 0.10)
                            border.width: 1
                            border.color: monHover.hovered ? Theme.vermLit : Qt.rgba(1, 1, 1, 0.35)

                            Behavior on color { ColorAnimation { duration: Motion.fast } }
                            Behavior on border.color { ColorAnimation { duration: Motion.fast } }

                            HoverHandler {
                                id: monHover
                                onHoveredChanged: monPick.hoverOut = hovered ? mrect.modelData.name : (monPick.hoverOut === mrect.modelData.name ? "" : monPick.hoverOut)
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Walls.apply(tile.modelData.path, mrect.modelData.name)
                            }
                        }
                    }
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: root.itemCount === 0 && !searchProc.running && !root.whBlocked
        text: {
            if (root.whSource)
                return root.query.length ? "no wallhaven results" : "no wallhaven wallpapers";
            if (root.searching && root.query.length)
                return "no wallpapers match";
            if (root.kindFilter === "motion")
                return "no live wallpapers yet";
            if (root.kindFilter === "still")
                return "no still wallpapers";
            return "No wallpapers in " + Walls.wpDir;
        }
        color: Theme.faint
        font.family: Theme.font
        font.pixelSize: 10.5 * root.s
    }

    IconChip {
        id: whPrev
        anchors.left: parent.left
        anchors.leftMargin: 8 * root.s
        anchors.verticalCenter: parent.verticalCenter
        visible: root.whSource && root.whPage > 1
        z: 40
        s: root.s
        glyph: "chevron-left"
        glyphSize: 12 * root.s
        stroke: 2
        onClicked: root.whPageMove(-1)
    }

    IconChip {
        id: whNext
        anchors.right: parent.right
        anchors.rightMargin: 8 * root.s
        anchors.verticalCenter: parent.verticalCenter
        visible: root.whSource
        z: 40
        s: root.s
        glyph: "chevron-right"
        glyphSize: 12 * root.s
        stroke: 2
        onClicked: root.whPageMove(1)
    }

    Text {
        anchors.centerIn: parent
        visible: searchProc.running && !root.whBlocked
        text: "searching…"
        color: Theme.faint
        font.family: Theme.font
        font.pixelSize: 10.5 * root.s
    }

    Text {
        anchors.centerIn: parent
        visible: root.whSource && root.whBlocked
        text: "wallhaven blocked · retrying in a minute"
        color: Theme.vermLit
        font.family: Theme.font
        font.pixelSize: 10.5 * root.s
        opacity: 0.9
    }

    component HintKey: Row {
        id: hk

        property string key: ""
        property string caption: ""

        spacing: 5 * root.s

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: keyText.implicitWidth + 11 * root.s
            height: keyText.implicitHeight + 6 * root.s
            radius: 5 * root.s
            color: Theme.frameBg
            border.width: 1
            border.color: Theme.hairSoft

            Text {
                id: keyText
                anchors.centerIn: parent
                text: hk.key
                color: Theme.cream
                font.family: Theme.font
                font.pixelSize: 8.5 * root.s
                font.weight: Font.DemiBold
                font.letterSpacing: 0.5 * root.s
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: hk.caption
            color: Theme.faint
            font.family: Theme.font
            font.pixelSize: 9.5 * root.s
            font.weight: Font.Medium
            font.letterSpacing: 0.3 * root.s
        }
    }

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 9 * root.s
        width: hintLegend.width
        height: hintLegend.height
        visible: root.itemCount > 0 && !root.searching && !root.whSource
        opacity: (root.hintShown || root.monHover.length > 0) ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.standard } }

        Row {
            id: hintLegend
            spacing: 14 * root.s
            visible: root.monHover.length === 0

            HintKey { key: "tap"; caption: root.monMap.tiles.length > 0 ? "set all" : "set" }
            HintKey { visible: root.monMap.tiles.length > 0; key: "corner"; caption: "one screen" }
            HintKey { key: "hold"; caption: "delete" }
        }

        Text {
            anchors.centerIn: parent
            visible: root.monHover.length > 0
            text: "set on " + root.monHover + " only"
            color: Theme.cream
            font.family: Theme.font
            font.pixelSize: 10 * root.s
            font.weight: Font.DemiBold
            font.letterSpacing: 0.4 * root.s
        }
    }

    MouseArea {
        id: wheelArea
        anchors.fill: parent
        z: 20
        acceptedButtons: Qt.NoButton
        property real acc: 0
        onWheel: (event) => {
            acc += event.angleDelta.y / 120;
            const notches = Math.trunc(acc);
            if (notches !== 0) {
                root.move(-notches);
                acc -= notches;
            }
            event.accepted = true;
        }
    }
}
