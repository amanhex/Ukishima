pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import "Singletons"
import "components"
import "surfaces"
import "lib/cycle.js" as Cycle

/**
 * The pill body. One element carries every state. Width/height driven by `state`
 * (rest, hover/pinned, mixer, calendar) with a no-overshoot easing so surfaces
 * grow out of the pill in place. Surfaces are stacked absolutely and cross-fade.
 *
 * Hover comes from a passive HoverHandler, pin from a passive TapHandler, so
 * neither swallows pointer events from the surfaces stacked above: workspace
 * dots, the clock target, tray icons and the mixer faders get their own clicks
 * and drags.
 */
Item {
    id: pill

    property real s: 1
    property string screenName: ""
    property var barWindow
    property string surface: ""

    /**
     * Names this window to the centred picker. Every `Dropdown` under the pill
     * reports this so the picker is drawn by the pill's own overlay window and
     * not the dock's, and only on this monitor.
     */
    readonly property string pickerKey: "pill:" + screenName

    /**
     * Tail retention: a closed surface keeps its object tree alive until its
     * own countdown elapses so a quick return is still instant. Every closed
     * surface is tracked by name in `closedAt` and swept independently, so
     * closing one never extends another's tail. When memory saver is on each
     * surface gets a tiered cooldown (heavy/thirsty surfaces evict sooner);
     * when off, closed surfaces stay resident for the whole session and only
     * the explicit `unloadAll` IPC drops them.
     */
    property string prevSurface: ""

    /**
     * Idle (ms) before a closed surface is unloaded, keyed by surface name,
     * scaled from the Flags.unloadSec base (`unloadS` here). The two heaviest
     * surfaces (wallpaper, mixer) keep the shortest tail, the four thirstiest
     * frequent fliers get one generous reset, and everything else — which is
     * every settings sub-surface — drops at the base rather than double it, so
     * walking the whole settings tree costs one tier instead of two.
     */
    readonly property real unloadS: (Flags.memorySaver ? Math.max(10, Flags.unloadSec) : 1e12)
    readonly property var unloadIdleMs: ({
        // heaviest, evict first
        wallpaper:   unloadS * 1000,
        mixer:       unloadS * 1000,
        sound:       unloadS * 1000,
        // thirsty frequent fliers: one generous reset, then reclaim
        clipboard:   unloadS * 2 * 1000,
        media:       unloadS * 2 * 1000,
        recorder:    unloadS * 2 * 1000,
        calendar:    unloadS * 2 * 1000,
        // everything else: the base tier, so a settings sweep releases as it goes
        default:     unloadS * 1000
    })

    /**
     * Ceiling on how many closed surfaces may stay resident at once. Every tier
     * countdown is independent, so sweeping the whole settings tree in a few
     * seconds used to leave every page it touched alive until its own tail ran
     * out — the burst outruns the countdown it is racing. Past this many, the
     * longest-waiting surface is reclaimed on the next sweep whatever tier it is
     * on. Four covers the re-toggle burst the tail exists for (close a page, hop
     * to another, hop back) without letting a full sweep accumulate.
     *
     * This is a bound, not a large saving. A settings page measures around
     * 0.4 MiB each once its fonts are mapped, so the cap trims a few MiB off a
     * fast sweep; the memory a surface sweep used to appear to cost was almost
     * entirely the one-time font mapping behind it (see Theme.fontJpWeight).
     */
    readonly property int unloadKeepMax: 4

    /**
     * Every surface that has stopped being open, keyed by surface name, with
     * the epoch ms it closed. `surfaceItem` drops the entry when the surface
     * reopens (that *is* the "reset the clock and wait again" of the tail);
     * the sweep timer unloads each entry once its own tier has elapsed.
     */
    property var closedAt: ({})

    onSurfaceChanged: {
        if (pill.prevSurface.length > 0 && pill.prevSurface !== pill.surface)
            pill.scheduleUnload(pill.prevSurface);
        pill.prevSurface = pill.surface;
        /* Build the loader before waybarPopupSize runs. If the size binding were the
           thing that activated it, the new item's anchors would read the host width
           that binding is still sizing, and QML reports that as a binding loop.
           Activating here is a plain handler write, so nothing re-enters. */
        if (pill.waybar && pill.surface.length > 0) {
            /* A module declares its anchor before opening (requestWaybarSurface).
               An open that did not — an IPC keybind, a settings sub-page — must not
               inherit the last module's anchor, or it slides off to that side. */
            if (!pill.waybarAnchorPending) {
                pill.waybarPopupAnchor = null;
                pill.waybarPopupAlign = "center";
            }
            pill.surfaceItem(pill.surface);
            /* The surface takes over from the drawer it was opened from. Drop the
               drawer holds now, or closing the surface re-expands the drawer. */
            pill.hoverLatch = false;
            pill.expandLatch = false;
        }
        pill.waybarAnchorPending = false;
        /* Latch the presented name so a closing waybar card keeps its geometry while it fades. */
        if (pill.surface.length > 0)
            pill.waybarPopupName = pill.surface;
    }

    Component.onCompleted: Surfaces.register(pill)

    property bool hovered: false
    /**
     * True while a reveal interaction is in flight: the pointer touched the
     * reveal strip and is still over it or the collapsed pill it pulled in.
     * The strip sits in the input mask even when the pill is hidden, so this
     * persists across the strip -> pill transition until the pointer leaves,
     * keeping the mask covering both and the pill collapsed until it is
     * clicked.
     */
    property bool revealSession: false
    property bool pinned: false
    property bool forcePinned: false
    /** Latch held by an explicit Expand click in the media card. Unlike hoverLatch it survives cursor exit, so the expanded pill stays up until the user dismisses it (tap the pill, open a surface, or focus loss). */
    property bool expandLatch: false

    readonly property bool held: pinned || forcePinned
    readonly property bool mixerOpen: surface === "mixer"
    readonly property bool soundOpen: surface === "sound"
    readonly property bool calendarOpen: surface === "calendar"
    readonly property bool launcherOpen: surface === "launcher"
    readonly property bool clipboardOpen: surface === "clipboard"
    readonly property bool fileTrayOpen: surface === "filetray"
    readonly property bool emojiOpen: surface === "emoji"
    readonly property bool scratchOpen: surface === "scratch"
    readonly property bool wallpaperOpen: surface === "wallpaper"
    readonly property bool powerOpen: surface === "power"
    readonly property bool mediaOpen: surface === "media"
    readonly property bool timerOpen: surface === "timer"
    readonly property bool utilitiesOpen: surface === "utilities"
    readonly property bool linkOpen: surface === "link"
    readonly property bool weatherOpen: surface === "weather"
    readonly property bool wifiOpen: surface === "wifi"
    readonly property bool btOpen: surface === "bt"
    readonly property bool batteryOpen: surface === "battery"
    readonly property bool recorderOpen: surface === "recorder"
    readonly property bool sysmonOpen: surface === "sysmon"
    readonly property bool appearanceOpen: surface === "appearance"
    readonly property bool appcatOpen: surface === "appcat"
    readonly property bool displayOpen: surface === "display"
    readonly property bool modulesOpen: surface === "modules"
    readonly property bool themeOpen: surface === "theme"
    readonly property bool accentOpen: surface === "accent"
    readonly property bool glassOpen: surface === "glass"
    readonly property bool fontColorOpen: surface === "fontcolor"
    readonly property bool interfaceOpen: surface === "interface"
    readonly property bool rightClickOpen: surface === "rightclick"
    readonly property bool fontpickerOpen: surface === "fontpicker"
    readonly property bool lockSettingsOpen: surface === "locksettings"
    readonly property bool updateOpen: surface === "update"
    readonly property bool profileOpen: surface === "profile"
    readonly property bool surfacestylesOpen: surface === "surfacestyles"
    /** The settings page and every sub-page it can navigate to, by name. */
    readonly property var settingsSurfaces: [
        "appearance", "appcat", "surfacestyles", "display", "modules", "theme",
        "accent", "glass", "fontcolor", "interface", "rightclick", "fontpicker",
        "locksettings", "update", "profile"
    ]
    readonly property bool settingsLike: settingsSurfaces.indexOf(surface) >= 0
    function isSettingsSurface(name) {
        return !!name && settingsSurfaces.indexOf(name) >= 0;
    }
    readonly property bool hasMedia: Players.list.length > 0

    readonly property var netDevices: (typeof Networking !== "undefined" && Networking && Networking.devices) ? Networking.devices.values : []
    readonly property var wifiDev: netDevices.find(function(d) { return d && d.type === DeviceType.Wifi }) || null
    readonly property bool wifiOn: (typeof Networking !== "undefined" && Networking) ? Networking.wifiEnabled : false
    readonly property var wifiNets: (wifiDev && wifiDev.networks) ? wifiDev.networks.values : []
    readonly property var wifiActive: wifiNets.find(function(n) { return n && n.connected }) || null
    readonly property real wifiLevel: (wifiActive && wifiActive.signalStrength) || 0
    readonly property var btAdapter: (typeof Bluetooth !== "undefined" && Bluetooth) ? Bluetooth.defaultAdapter : null
    readonly property bool btOn: btAdapter ? btAdapter.enabled === true : false
    readonly property bool surfaceOpen: surface.length > 0
    property bool hoverLatch: false

    /** Clear every hold the waybar drawer can have: chevron, empty-bar tap, pin. */
    function closeWaybarDrawer() {
        hoverLatch = false;
        expandLatch = false;
        pinned = false;
    }

    /**
     * False for the first seconds after the shell maps. Hyprland hands pointer
     * focus to a freshly mapped layer surface at the cursor's position, which
     * the window-level HoverHandler reads as a pill hover and latches the pill
     * open (issue #20). Latching only after boot settles filters that spurious
     * enter; a real hover during the window just expands late, harmlessly.
     */
    property bool bootSettled: false

    Timer {
        interval: 3000
        running: true
        onTriggered: pill.bootSettled = true
    }

    readonly property bool expanded: surfaceOpen || held || hoverLatch || expandLatch

    /**
     * First expansion (hover, latch, held, or any surface) marks weather as
     * actually wanted, so its refresh/fetch network work starts only then. The
     * chip itself is always built and renders the cached forecast instantly.
     */
    onExpandedChanged: {
        if (pill.expanded)
            Weather.needed = true;
    }

    /**
     * The collapsed pill becomes a compact top-centre capsule when the "strip"
     * main display is picked: it docks flush against the top screen edge, so
     * its top corners square off while the bottom corners stay rounded — the
     * Dynamic Glacier silhouette. Window reservation and auto-hide behave
     * exactly like the other faces.
     */
    readonly property bool stripBar: Flags.mainDisplay === "strip"

    /**
     * The "waybar" main display: an edge-to-edge top bar instead of a centred
     * capsule. Rest holds the classic waybar modules (workspaces and load on
     * the left, clock centred, audio/radios/battery/inbox on the right); the
     * chevron at the far right drops a detached right-edge drawer with the
     * rest of the surfaces, so the bar itself never grows. Auto-hide keeps
     * working: the top edge reveals the bar, a click latches it open.
     */
    readonly property bool waybar: Flags.mainDisplay === "waybar"

    /**
     * Waybar chrome variant (see `Flags.styleWaybar`). Only read while `waybar`
     * is on; the settings surface hides the picker otherwise.
     *
     *  flat     edge-to-edge slab, plain modules
     *  rail     slab, plain modules, a centred clock tag and a hairline rail
     *  islands  no slab; three floating rounded groups
     *  capsule  one content-hugging island centred on the screen
     *  minimal  no chrome at all, modules over the wallpaper
     */
    readonly property string waybarStyle: Flags.styleWaybar || "flat"
    readonly property bool waybarRail: waybarStyle === "rail"
    readonly property bool waybarIslands: waybarStyle === "islands"
    readonly property bool waybarCapsule: waybarStyle === "capsule"
    readonly property bool waybarBare: waybarStyle === "minimal"

    /**
     * Capsule geometry, hoisted to the root so a surface card opened while the
     * capsule is up can hang off the capsule's own end instead of the reserved
     * bar height — the capsule floats short of the screen edges, so a card at
     * `restH` reads as detached from it.
     */
    readonly property real waybarCapsuleH: 34 * s
    readonly property real waybarCapsuleTop: (restH - waybarCapsuleH) / 2
    /** Share of the bar the capsule fills at minimum, so it reads as a floating bar. */
    readonly property real waybarCapsuleMinShare: 0.62

    /**
     * The expanded waybar face is a detached right-edge drawer, not a grown
     * bar: `mode` still reads "hover" while it is open (the latches drive it),
     * but the bar keeps its resting size and every non-surface expansion shows
     * the drawer below the bar's right end instead.
     */
    readonly property bool waybarDrawer: waybar && mode === "hover"

    /**
     * Module a waybar surface popup is anchored to, and how its card aligns to
     * that module. Set by the bar's click handlers through
     * `requestWaybarSurface`; anything opened without an anchor — an IPC keybind,
     * a settings sub-page — is centred under the bar rather than inheriting the
     * previous module's side. Settings surfaces keep their own right-end
     * placement (see `waybarPopupX`).
     */
    property Item waybarPopupAnchor: null
    property string waybarPopupAlign: "right"
    /** True only for the open that `requestWaybarSurface` just declared an anchor for. */
    property bool waybarAnchorPending: false
    /**
     * The last surface presented in waybar. Latched, not `surface`, so the card
     * keeps its geometry while it fades out on close instead of collapsing to the
     * bar. Set in `onSurfaceChanged`.
     */
    property string waybarPopupName: ""

    /** Open a surface from a bar module so its card hangs under that module. */
    function requestWaybarSurface(name, anchor, align) {
        waybarPopupAnchor = anchor || null;
        waybarPopupAlign = align || "right";
        waybarAnchorPending = true;
        requestSurface(name);
    }

    /**
     * True while a surface's loader is actually built. `waybarPopupName` is
     * latched so a closing card keeps its geometry while it fades, but once the
     * loader is reclaimed the size binding must stop measuring it: re-entering
     * `surfaceItem` to rebuild a reclaimed loader is a write back into the
     * binding's own dependency chain, which QML reports as a waybarPopupSize
     * binding loop.
     */
    function surfaceLoaderActive(name) {
        const ld = name && pill.loaders[name] ? pill.loaders[name]() : null;
        return !!ld && ld.active === true;
    }

    /**
     * The surface card's size in waybar mode. Normal modes still morph the pill
     * to this size; waybar keeps the bar at rest and draws the card in a
     * detached host under the module instead.
     */
    readonly property var waybarPopupSize: (waybar && waybarPopupName && surfaces[waybarPopupName]
            && surfaceLoaderActive(waybarPopupName))
        ? surfaces[waybarPopupName].size()
        : Qt.size(0, 0)
    readonly property real waybarPopupW: Math.min(waybarPopupSize.width, barWidth - 16 * s)
    readonly property real waybarPopupH: waybarPopupSize.height
    readonly property real waybarPopupY: {
        /* Capsule mode: the capsule floats short of the bar's reserved height, so
           a card with no module to anchor to (Settings, a drawer tile, an IPC
           open) hangs off the capsule's own bottom edge instead of `restH`, which
           would leave it visibly detached from the capsule. */
        if (waybar && waybarCapsule && !waybarPopupAnchor)
            return capsulePanel.mapToItem(pill, 0, capsulePanel.height).y + 6 * s;
        return restH + 8 * s;
    }
    readonly property real waybarPopupX: {
        if (!waybar || !waybarPopupName)
            return 0;
        const w = waybarPopupW;
        let x = pill.width - w - 10 * s;
        const a = pill.waybarPopupAnchor;
        if (a) {
            void a.x;
            void a.width;
            const p = a.mapToItem(pill, 0, 0);
            if (pill.waybarPopupAlign === "center")
                x = p.x + (a.width - w) / 2;
            else if (pill.waybarPopupAlign === "left")
                x = p.x;
            else
                x = p.x + a.width - w;
        } else if (isSettingsSurface(pill.waybarPopupName)) {
            /* Settings and its sub-pages never centre: they stay hung on the
               capsule's right end (or the screen's right edge in the other
               styles), so the whole settings stack shares one edge however it
               was reached. */
            x = pill.waybarCapsule
                ? capsulePanel.mapToItem(pill, capsulePanel.width, 0).x - w
                : pill.width - w - 10 * s;
        } else if (pill.waybarCapsule && pill.waybarPopupAlign !== "center") {
            /* Capsule mode, no module to hang from: align the card's right edge to
               the capsule's own right end, read from the laid-out panel so it
               tracks the capsule's width instead of a hardcoded offset. */
            x = capsulePanel.mapToItem(pill, capsulePanel.width, 0).x - w;
        } else if (pill.waybarPopupAlign === "center") {
            /* No module to hang from: centre the card like a modal. Drawer tiles
               and the right-click walk (media, timer) open this way. */
            x = (pill.width - w) / 2;
        }
        return Math.max(8 * s, Math.min(x, pill.width - w - 8 * s));
    }

    /** The bar's slab fill, shared by the slab, the islands and the chips' host. */
    readonly property color waybarPanel: Qt.alpha(Theme.tileBg,
        Flags.glass ? Math.min(0.95, 0.8 * Flags.pillOpacity) : Flags.pillOpacity)

    /** Chip / island tint, an overlay that reads on light and dark walls. */
    readonly property color waybarChipBg: Qt.alpha(Theme.cream, 0.08)

    /**
     * True when this pill sits on the monitor Hyprland currently has focused.
     * Only used to drop the cursor latch on focus loss: `hidden` itself is
     * central and does not key off monitor focus, so transient (OSD/toast)
     * appearances retract on their own even on the focused monitor.
     */
    readonly property bool monFocused: Wm.screenFocused(pill.screenName)

    /**
     * Auto-hide mode retracts as soon as this monitor loses focus, even if the
     * cursor is still over the strip or pill: a click only expands the pill
     * temporarily, so focus loss (or cursor exit, via graceTimer) is what
     * releases the latch. Outside auto-hide the pill's pin still holds.
     */
    onMonFocusedChanged: if (!monFocused && (Flags.autoHide || waybarDrawer)) {
        revealSession = false;
        hoverLatch = false;
        expandLatch = false;
    }

    /**
     * True when a transient overlay owns the pill: an OSD flash (workspace,
     * volume, track, brightness, battery, record), a notification toast, or a
     * quick-record overlay. These pop the pill open without the cursor ever
     * getting involved, so the pill must let them finish and then retract on
     * its own — transients hold the pill up, but they leave no latch behind.
     * Waybar toasts are exempt: the bar stays at rest and the card stands alone.
     */
    readonly property bool transientLive: (toastActive && !waybar) || quickChoosing || quickCounting

    /**
     * True when the pill should retract off the top edge: auto-hide is on and
     * nothing is holding the pill open — no reveal session under the cursor, no
     * expansion (pin, latch or open surface), no in-flight file drop, no game
     * bar, and no live transient overlay. This is the single central gate for
     * auto-hide: it deliberately does not key off monitor focus, so any
     * cursor-less appearance (a workspace switch, an OSD flash, a toast, a
     * quick-record overlay) retracts by itself once it is done. The reveal
     * strip above it still catches the pointer, so a hidden pill slides back in
     * on reach. Deliberately ignores raw `hovered`: the reveal session flag
     * (with its 350ms grace) is what keeps the pill up while the cursor is near
     * it, so a cursor sitting on the strip's edge cannot bounce it.
     */
    readonly property bool hidden: Flags.autoHide && !revealSession && !expanded && !dragActive
        && !transientLive && mode !== "game"

    /**
     * The special workspace shown on this pill's monitor, surfaced as a plain word
     * in place of the clock so it is obvious you are looking at the minimized stash
     * or the private space rather than your real desktop. Empty in the normal case.
     */
    readonly property string specialView: {
        var sw = Wm.specialWorkspaceName(pill.screenName);
        if (sw && sw.indexOf("special:") === 0) {
            var id = sw.slice("special:".length);
            var sl = Spaces.list;
            for (var j = 0; j < sl.length; j++)
                if (sl[j] && sl[j].id === id)
                    return sl[j].name;
            if (id === "minimized") return "Minimized";
            if (id === "private") return "Private";
            if (id === "stash") return "Stash";
            return id.charAt(0).toUpperCase() + id.slice(1);
        }
        return "";
    }
    readonly property bool toastActive: Notifs.popups.length > 0
    /**
     * Whether the toast card is mounted. Waybar floats it as a detached overlay
     * that never claims the bar's mode — so the bar stays at rest (and the
     * chevron can still open the drawer) while it shows. Other modes route
     * through the "toast" morph mode unchanged.
     */
    readonly property bool toastShown: waybar ? toastActive : mode === "toast"
    readonly property bool osdActive: osd.flashing

    /**
     * A transient OSD (workspace switch, volume, brightness) that starts while
     * a non-critical toast is showing retires that toast permanently instead of
     * covering it and letting it reappear — a covered-and-returned toast reads
     * as a second notification. Critical toasts are never covered or retired:
     * the mode ladder gives them priority over the OSD.
     */
    onOsdActiveChanged: if (osdActive && toastActive && !Notifs.toastCritical) Notifs.clearPopups()

    /**
     * Quick-record overlays belong only to the focused monitor the keybind
     * targeted, so a single chooser and a single countdown toast appear. The
     * standalone chooser is suppressed while the morphing recorder surface owns the
     * pill; the countdown toast yields to the surface too (the surface shows its
     * own in-bar countdown there).
     */
    readonly property bool quickHere: ScreenRec.quickMon === screenName
    readonly property bool quickChoosing: quickHere && ScreenRec.quickChoosing && !surfaceOpen
    readonly property bool quickCounting: quickHere && ScreenRec.counting && !recorderOpen

    /**
     * The resting face's base grid: a fixed 160x38, scaled by the monitor
     * factor alone. "UI scale" is the one size control — it moves `s`, so it
     * moves this face and every other surface together. A second pair of
     * width/height multipliers used to sit beside it, which could only ever
     * disagree with the scale they were measured against, and is gone.
     */
    readonly property real restW: 160 * s
    readonly property real restH: 38 * s

    /**
     * Strip-face geometry: a compact top-centre notch pill. Its width is
     * computed explicitly (not from the row's implicit width) so the media
     * title can be elided to exactly what the budget allows; on a 1920px
     * screen the content lands around 500-600px wide. Lower-priority sections
     * (visualizer, then media) fold away first when the budget tightens.
     */
    readonly property real stripPad: 20 * s
    readonly property real stripGap: 16 * s
    readonly property real stripCap: Math.max(320 * s, Math.min(600 * s, (barWindow ? barWindow.width : 1920 * s) - 60 * s))

    // No strip-face zoom property lives here any more. The width slider used to
    // scale the whole notch (content and box) through a transform, with the
    // layout width multiplied to match, and both halves are gone: the notch now
    // draws at the size `stripFaceW` already measured, and the row is its own
    // size again. Keeping a scale of 1 would have left a transform that cannot
    // do anything but still has to agree with the width it was computed from.
    readonly property real stripArtW: 22 * s
    readonly property real stripMinTitle: 55 * s
    readonly property real stripMaxTitle: 220 * s

    readonly property real stripVizW: (Cava.bars * 1.8 + (Cava.bars - 1) * 1.2) * s
    readonly property real stripRecW: 9 * s + 6 * s + stripRecTime.implicitWidth

    /** Media-side gaps depend only on the visualizer and recorder states. */
    readonly property int stripMediaGaps: 1 + (Cava.active ? 1 : 0) + (ScreenRec.recording ? 1 : 0) + (Cava.active && ScreenRec.recording ? 1 : 0)

    readonly property bool stripMedia: Players.has && stripRoomForTitle >= stripMinTitle
    readonly property real stripRoomForTitle: stripCap - 2 * stripPad - stripArtW - stripFixedW
        - 4 * stripGap - stripMediaGaps * stripGap
        - (Cava.active ? stripVizW : 0) - (ScreenRec.recording ? stripRecW : 0)
    readonly property real stripTitleW: stripMedia ? Math.min(stripMaxTitle, stripRoomForTitle, Math.max(stripMinTitle, stripTitleMetrics.advanceWidth)) : 0
    readonly property real stripFixedW: stripDay.implicitWidth + stripTime.implicitWidth
        + stripWs.implicitWidth + stripLay.implicitWidth + stripBat.implicitWidth

    readonly property real stripFaceW: {
        let w = 2 * stripPad + stripFixedW + 4 * stripGap;
        if (stripMedia) {
            w += stripArtW + stripGap + stripTitleW;
            if (Cava.active) w += stripVizW + stripGap;
            if (ScreenRec.recording) w += stripRecW + stripGap;
            w += stripGap;
        } else if (ScreenRec.recording) {
            w += stripRecW + stripGap;
        }
        return w;
    }
    readonly property real hoverPad: 20 * s
    readonly property real hoverW: hoverRow.implicitWidth + 2 * hoverPad
    readonly property real hoverH: 58 * s
    /** Chaldea mixer layouts carry a flat 16*s inset, so their card gets 8*s more height at the foot. */
    readonly property real mixerH: (["comb", "slats", "stipple", "weave"].indexOf(Flags.styleMixer) >= 0 ? 222 : 214) * s
    readonly property real soundW: 460 * s
    readonly property real launcherW: 360 * s
    readonly property real launcherH: 332 * s
    readonly property real clipboardW: 360 * s
    readonly property real clipboardH: 332 * s
    readonly property real fileTrayW: 640 * s
    readonly property real fileTrayH: 224 * s
    //* Three card columns on the deck, and a full-surface line length once a note is open.
    readonly property real scratchW: 556 * s
    readonly property real scratchH: 348 * s
    readonly property real wallpaperW: 720 * s
    readonly property real wallpaperH: 172 * s
    readonly property real powerW: 330 * s
    readonly property real powerH: 150 * s
    readonly property bool chaldeaMedia: ["rail", "sleeve", "ledger", "matrix", "title"].indexOf(Flags.styleMedia) >= 0
    readonly property real mediaW: (pill.chaldeaMedia ? 520 : 470) * s
    readonly property real mediaH: (pill.chaldeaMedia ? 168 : 132) * s
    readonly property real batteryW: 316 * s
    readonly property real wifiW: 272 * s
    readonly property real btW: 286 * s
    readonly property real recorderW: 384 * s
    readonly property real sysmonW: 392 * s
    readonly property real utilitiesW: 340 * s
    readonly property real settingsScale: 0.9
    readonly property real settingsW: 392 * s * settingsScale
    readonly property real profileW: 620 * s * settingsScale
    readonly property real fontpickerW: 360 * s * settingsScale
    readonly property real toastW: 342 * s
    /**
     * Detached waybar toast card geometry; the overlay input mask reuses it.
     * Centred like a banner, not hung off a module. With auto-hide the whole
     * pill slides off the top, so add its hidden offset back to keep the card
     * on screen while the bar itself stays at rest.
     */
    readonly property real hiddenOffset: height + (barWindow ? barWindow.topGap : 0)
    readonly property real toastX: waybar ? Math.max(8 * s, (width - toastW) / 2) : 0
    /** Card position in overlay space, for the input mask (the pill itself slides). */
    readonly property real toastScreenY: waybar ? (hidden ? 12 * s : restH + 8 * s) : 0
    /** Card position in pill space, for the host (the pill's own slide is added back). */
    readonly property real toastY: waybar ? toastScreenY + (hidden ? hiddenOffset : 0) : 0
    readonly property real toastCardW: waybar ? toastW : width
    readonly property real toastCardH: waybar
        ? (toastLoader.item ? toastLoader.item.implicitHeight + 24 * s : restH)
        : height
    readonly property real quickChooseW: 344 * s
    readonly property real quickChooseH: 76 * s
    readonly property real quickCountW: 150 * s
    readonly property real quickCountH: 64 * s
    readonly property real dragOverW: 300 * s
    readonly property real dragOverH: 126 * s
    readonly property real gameH: 34 * s
    readonly property real gameW: barWindow ? barWindow.width : 1920
    readonly property real restCorner: 18 * s
    readonly property real openCorner: 22 * s

    /**
     * Latch-once lazy load. Every surface sleeps in an inactive Loader until its
     * first open; the size and ame thunks below resolve items through here by
     * surface name. The ordering is the trick: flip `active` before any read of
     * the loader, so the calling binding never has the loader registered as a
     * dep when the flip fires mid-evaluation (that read-then-write would be a
     * binding loop). The write is idempotent and the Loader loads synchronously,
     * so a first open reads the real implicitHeight in the same evaluation and
     * the morph target is exact. When a surface leaves, scheduleUnload starts
     * its own tail; opening it again before the tail fires cancels the drop, so
     * only surfaces that stay closed actually unload.
     */
    function surfaceItem(name) {
        if (!pill.loaders[name])
            return null;
        const ld = pill.loaders[name]();
        if (!ld)
            return null;
        ld.active = true;
        pill.cancelUnload(name);
        return ld.item;
    }

    /**
     * Single source of truth for every morphing surface, keyed by its `surface`
     * string. Each entry owns the surface's target size (a thunk so the geometry
     * it reads registers as a live dep of targetSize) and a thunk resolving the
     * surface item Ame anchors to while it is open (null = Ame falls back to the
     * pill's own hover or wake anchor). `mode`, `targetSize` and `ameSurface` all
     * derive from this, so adding a surface is one entry here plus its Loader —
     * no parallel ternary chains to keep in lockstep.
     */
    readonly property var surfaces: ({
        calendar:  { size: () => { const it = surfaceItem("calendar"); return Qt.size((it.implicitWidth > 0 ? it.implicitWidth : 282 * s) + 36 * s, it.implicitHeight + 32 * s); }, ame: () => surfaceItem("calendar") },
        weather:   { size: () => { const it = surfaceItem("weather"); return Qt.size((it.implicitWidth > 0 ? it.implicitWidth : 282 * s) + 36 * s, it.implicitHeight + 32 * s); }, ame: () => surfaceItem("weather") },
        launcher:  { size: () => { surfaceItem("launcher"); return Qt.size(launcherW, launcherH); }, ame: () => surfaceItem("launcher") },
        clipboard: { size: () => { surfaceItem("clipboard"); return Qt.size(clipboardW, clipboardH); }, ame: () => surfaceItem("clipboard") },
        filetray:  { size: () => { surfaceItem("filetray"); return Qt.size(fileTrayW, fileTrayH); }, ame: () => surfaceItem("filetray") },
        emoji:     { size: () => { surfaceItem("emoji"); return Qt.size(clipboardW, clipboardH); }, ame: () => surfaceItem("emoji") },
        scratch:   { size: () => { surfaceItem("scratch"); return Qt.size(scratchW, scratchH); }, ame: () => surfaceItem("scratch") },
        wallpaper: { size: () => { surfaceItem("wallpaper"); return Qt.size(wallpaperW, wallpaperH); }, ame: () => null },
        power:     { size: () => { surfaceItem("power"); return Qt.size(powerW, powerH); }, ame: () => surfaceItem("power") },
        media:     { size: () => { surfaceItem("media"); return Qt.size(mediaW, mediaH); }, ame: () => surfaceItem("media") },
        timer:     { size: () => { const it = surfaceItem("timer"); return Qt.size((it.implicitWidth > 0 ? it.implicitWidth : 282 * s) + 36 * s, it.implicitHeight + 32 * s); }, ame: () => surfaceItem("timer") },
        mixer:     { size: () => Qt.size(93 * Math.max(4, surfaceItem("mixer").faderCount) * s, mixerH), ame: () => surfaceItem("mixer") },
        sound:     { size: () => Qt.size(soundW, surfaceItem("sound").implicitHeight + 28 * s), ame: () => surfaceItem("sound") },
        link:      { size: () => { const it = surfaceItem("link"); return Qt.size(it.desiredW, it.implicitHeight + 26 * s); }, ame: () => surfaceItem("link") },
        wifi:      { size: () => Qt.size(wifiW, surfaceItem("wifi").implicitHeight + 26 * s), ame: () => surfaceItem("wifi") },
        bt:        { size: () => Qt.size(btW, surfaceItem("bt").implicitHeight + 26 * s), ame: () => surfaceItem("bt") },
        battery:   { size: () => Qt.size(batteryW, surfaceItem("battery").implicitHeight + 26 * s), ame: () => surfaceItem("battery") },
        recorder:  { size: () => Qt.size(recorderW, surfaceItem("recorder").implicitHeight + 33 * s), ame: () => surfaceItem("recorder") },
        sysmon:    { size: () => Qt.size(sysmonW, surfaceItem("sysmon").implicitHeight + 33 * s), ame: () => surfaceItem("sysmon") },
        utilities: { size: () => Qt.size(utilitiesW, surfaceItem("utilities").implicitHeight + 28 * s), ame: () => surfaceItem("utilities") },
        appearance: { size: () => Qt.size(settingsW, surfaceItem("appearance").implicitHeight + 29 * s), ame: () => surfaceItem("appearance") },
        appcat:     { size: () => Qt.size(settingsW, surfaceItem("appcat").implicitHeight + 29 * s), ame: () => surfaceItem("appcat") },
        surfacestyles: { size: () => Qt.size(settingsW, surfaceItem("surfacestyles").implicitHeight + 29 * s), ame: () => surfaceItem("surfacestyles") },
        display:    { size: () => Qt.size(settingsW, surfaceItem("display").implicitHeight + 29 * s), ame: () => surfaceItem("display") },
        modules:    { size: () => Qt.size(settingsW, surfaceItem("modules").implicitHeight + 29 * s), ame: () => surfaceItem("modules") },
        theme:      { size: () => Qt.size(settingsW, surfaceItem("theme").implicitHeight + 29 * s), ame: () => surfaceItem("theme") },
        accent:     { size: () => Qt.size(settingsW, surfaceItem("accent").implicitHeight + 29 * s), ame: () => surfaceItem("accent") },
        glass:      { size: () => Qt.size(settingsW, surfaceItem("glass").implicitHeight + 29 * s), ame: () => surfaceItem("glass") },
        fontcolor:  { size: () => Qt.size(settingsW, surfaceItem("fontcolor").implicitHeight + 29 * s), ame: () => surfaceItem("fontcolor") },
        interface:  { size: () => Qt.size(settingsW, surfaceItem("interface").implicitHeight + 29 * s), ame: () => surfaceItem("interface") },
        rightclick: { size: () => Qt.size(settingsW, surfaceItem("rightclick").implicitHeight + 29 * s), ame: () => surfaceItem("rightclick") },
        fontpicker: { size: () => Qt.size(fontpickerW, surfaceItem("fontpicker").implicitHeight + 29 * s), ame: () => surfaceItem("fontpicker") },
        update:     { size: () => Qt.size(settingsW, surfaceItem("update").implicitHeight + 29 * s), ame: () => surfaceItem("update") },
        profile:   { size: () => Qt.size(profileW, surfaceItem("profile").implicitHeight + 29 * s), ame: () => surfaceItem("profile") },
        locksettings: { size: () => Qt.size(settingsW, surfaceItem("locksettings").implicitHeight + 29 * s), ame: () => surfaceItem("locksettings") }
    })

    /**
     * Loader lookup by surface name, as thunks so the map never pins a loader
     * before it is built. The unload machinery keeps every closed surface
     * resident for its own tiered countdown, then drops it — so opening a
     * surface pays its build cost once, and re-opening within the tail is
     * instant.
     */
    readonly property var loaders: ({
        calendar:   () => ldCalendar,
        weather:    () => ldWeather,
        launcher:   () => ldLauncher,
        clipboard:  () => ldClip,
        filetray:   () => ldFileTray,
        emoji:      () => ldEmoji,
        scratch:    () => ldScratch,
        wallpaper:  () => ldWall,
        power:      () => ldPower,
        media:      () => ldMedia,
        timer:      () => ldTimer,
        mixer:      () => ldMixer,
        sound:      () => ldSound,
        link:       () => ldLink,
        wifi:       () => ldWifi,
        bt:         () => ldBt,
        battery:    () => ldBattery,
        recorder:   () => ldRecorder,
        sysmon:     () => ldSysmon,
        utilities:  () => ldUtilities,
        appearance: () => ldAppearance,
        appcat:     () => ldAppcat,
        display:    () => ldDisplay,
        modules:    () => ldModules,
        theme:      () => ldTheme,
        accent:     () => ldAccent,
        glass:      () => ldGlass,
        fontcolor:  () => ldFontcolor,
        interface:  () => ldInterface,
        rightclick: () => ldRightClick,
        fontpicker: () => ldFontpicker,
        update:     () => ldUpdate,
        profile:   () => ldProfile,
        locksettings: () => ldLock,
        surfacestyles: () => ldStyles
    })

    /**
     * Arm a closed surface's own tail. Only surfaces that are actually loaded
     * are tracked, so a name can never sit in the map pointing at an inactive
     * loader. Reopening the surface before the tail elapses has already called
     * cancelUnload by the time this could re-fire, so the countdown restarts
     * on the next close — "open again before its tier elapses, stay alive".
     */
    function scheduleUnload(name) {
        if (!name || !pill.loaders[name])
            return;
        const ld = pill.loaders[name]();
        if (!ld || !ld.active)
            return;
        pill.closedAt[name] = Date.now();
        sweepTimer.start();
    }

    function cancelUnload(name) {
        if (!name)
            return;
        delete pill.closedAt[name];
        if (Object.keys(pill.closedAt).length === 0)
            sweepTimer.stop();
    }

    /**
     * This surface's own idle window, from the tier map by surface name.
     * Loaders not actually defined (typo'd or removed names) fall through to
     * the full default so they never evict accidentally early.
     */
    function idleFor(name) {
        var v = pill.unloadIdleMs[name];
        if (v === undefined)
            v = pill.unloadIdleMs.default;
        return v;
    }

    /**
     * Reclaim one closed surface: tear its loader down and forget the countdown.
     * Returns whether a live loader was actually dropped, so callers can tell a
     * real teardown (worth a GC) from a name that was already inert.
     */
    function dropClosed(name) {
        const fn = pill.loaders[name];
        const ld = fn ? fn() : null;
        const wasLive = !!(ld && ld.active);
        if (wasLive)
            ld.active = false;
        delete pill.closedAt[name];
        return wasLive;
    }

    /**
     * Periodic sweep. Each closed surface carries its own timestamp, so every
     * one is dropped independently once its own tier has elapsed; unloading one
     * never shortens or lengthens another's countdown. The list is walked
     * oldest-first so `unloadKeepMax` evicts the surface that has waited longest,
     * which is the one whose remaining tail buys the least.
     */
    Timer {
        id: sweepTimer
        interval: 5000
        repeat: true
        running: false
        onTriggered: {
            var now = Date.now();
            var names = Object.keys(pill.closedAt);
            names.sort(function (a, b) { return pill.closedAt[a] - pill.closedAt[b]; });
            var keeps = false;
            var dropped = false;
            for (var i = 0; i < names.length; i++) {
                const name = names[i];
                // over the cap, or past its own tier: reclaim
                if (i >= pill.unloadKeepMax || now - pill.closedAt[name] >= pill.idleFor(name)) {
                    if (pill.dropClosed(name))
                        dropped = true;
                } else {
                    keeps = true;
                }
            }
            if (dropped)
                Qt.callLater(pill.reapJs);
            if (!keeps)
                sweepTimer.stop();
        }
    }

    /**
     * Detached JS models/closures outlive a Loader teardown until the engine's
     * next major collection. A GC right after an eviction reclaims those
     * wrappers up-front instead of piling into a later spike. Guarded because
     * the `gc` global is not available in every JS environment.
     */
    function reapJs() {
        if (typeof gc === "function")
            gc();
    }

    /**
     * Drop every closed surface now, regardless of how much of its tail is
     * left. The open surface is never in `closedAt`, so it is untouched. This
     * is what the unloadAll IPC routes to every pill.
     */
    function unloadClosedSurfaces() {
        var names = Object.keys(pill.closedAt);
        var dropped = false;
        for (var i = 0; i < names.length; i++) {
            if (pill.dropClosed(names[i]))
                dropped = true;
        }
        sweepTimer.stop();
        if (dropped)
            Qt.callLater(pill.reapJs);
    }

    readonly property string mode: (surfaceOpen && surfaces[surface] !== undefined ? surface
        : (dragActive ? "dragOver"
        : (Flags.gameMode ? "game"
        : (quickChoosing ? "quickChoose"
        : (quickCounting ? "quickCount"
        : (toastActive && Notifs.toastCritical && !held && !waybar ? "toast"
        : (toastActive && !held && !waybar ? "toast"
        : (expanded ? "hover" : "rest"))))))))

    /**
     * AppImage drag-install state, live only while a file hovers the resting pill.
     * `dragStage` walks hover -> installing -> done, or bad for a non-AppImage drop.
     */
    property bool dragActive: false
    property string dragName: ""
    property string dragStage: ""
    /** The hover face is a tray drop, not an install drop (strip reveals only). */
    property bool dragKeep: false

    signal requestSurface(string name)
    signal requestClose()

    /**
     * Call `method` on the item of the surface named `name`, if that surface is
     * the one open, passing `arg` when given. One guard for the keyboard
     * wrappers below so each surface does not grow its own copied open-check.
     * Never activates a loader: a surface that was never opened has no item, so
     * the call is a no-op. Returns the method's result, or false when the
     * surface is not open.
     */
    function surfaceCall(name, method, arg) {
        if (pill.surface !== name || !pill.loaders[name])
            return false;
        const ld = pill.loaders[name]();
        if (!ld || !ld.item)
            return false;
        return ld.item[method](arg);
    }

    /**
     * Forward an arrow-key nudge to the open mixer's targeted fader. Returns true
     * when the mixer is open and a fader consumed the step.
     */
    function mixerStep(deltaPct) {
        return pill.surfaceCall("mixer", "stepFocused", deltaPct);
    }

    /**
     * Move the open mixer's keyboard focus across the fader row; `dir` is +1
     * (right) or -1 (left). No-op unless the mixer is open.
     */
    function mixerFocusMove(dir) {
        pill.surfaceCall("mixer", "moveFocus", dir);
    }

    /**
     * Forward an arrow-key nudge to the open recorder's focused audio fader.
     * Returns true when the recorder is open and a revealed fader consumed it.
     */
    function recorderStep(deltaPct) {
        return pill.surfaceCall("recorder", "stepFocused", deltaPct);
    }

    /**
     * Resolve which settings-family surface owns keyboard row navigation right
     * now: the category index or one of its morphing sub-surfaces. Returns null
     * when none of them is open.
     */
    function rowNavSurface() {
        if (pill.appearanceOpen)
            return ldAppearance.item;
        if (pill.appcatOpen)
            return ldAppcat.item;
        if (pill.displayOpen)
            return ldDisplay.item;
        if (pill.themeOpen)
            return ldTheme.item;
        if (pill.accentOpen)
            return ldAccent.item;
        if (pill.glassOpen)
            return ldGlass.item;
        if (pill.fontColorOpen)
            return ldFontcolor.item;
        if (pill.interfaceOpen)
            return ldInterface.item;
        if (pill.rightClickOpen)
            return ldRightClick.item;
        if (pill.fontpickerOpen)
            return ldFontpicker.item;
        if (pill.profileOpen)
            return ldProfile.item;
        if (pill.surfacestylesOpen)
            return ldStyles.item;
        return null;
    }

    /**
     * Move the focused settings row by `dir` (+1 down, -1 up), carrying the soul
     * seam. Returns true when a settings-family surface is open and consumed it.
     */
    function settingsMove(dir) {
        var nav = pill.rowNavSurface();
        if (!nav)
            return false;
        nav.kbMove(dir);
        return true;
    }

    /**
     * Step the focused settings row's control: a segmented choice cycles by
     * `dir`, a toggle is set on (dir > 0) or off. Returns true when consumed.
     */
    function settingsAdjust(dir) {
        var nav = pill.rowNavSurface();
        if (!nav)
            return false;
        nav.kbAdjust(dir);
        return true;
    }

    /**
     * Activate the focused settings row: a toggle flips, a nav row opens its
     * sub-surface. Returns true when a settings-family surface is open.
     */
    function settingsActivate() {
        var nav = pill.rowNavSurface();
        if (!nav)
            return false;
        nav.kbActivate();
        return true;
    }

    /**
     * A tile was picked in the standalone quick-record chooser. Screen with several
     * monitors flips to the inline sub-choice; otherwise each source kicks off its
     * resolver (which counts down once the target is ready) and the chooser closes.
     */
    function quickChooseSource(kind) {
        if (kind === "screen") {
            if (ScreenRec.monitors.length > 1) {
                ScreenRec.quickScreenChoosing = true;
                return;
            }
            ScreenRec.prepareScreen(pill.screenName);
        } else if (kind === "window") {
            ScreenRec.prepareWindow();
        }
        ScreenRec.quickChoosing = false;
        ScreenRec.quickScreenChoosing = false;
    }

    function quickPickMonitor(name) {
        ScreenRec.quickChoosing = false;
        ScreenRec.quickScreenChoosing = false;
        ScreenRec.prepareScreen(name);
    }

    /**
     * Step the open surface back one level when its header bar is clicked: a
     * settings sub-surface returns to its declared `backSurface` (THEME, ACCENT
     * and GLASS fold back into the APPEARANCE sub-index, which and the other
     * categories fold back into the SETTINGS index), and the index or any other
     * surface dismisses to the hover pill. Empty space in the body never
     * triggers this.
     */
    function surfaceBack() {
        const nav = pill.rowNavSurface();
        if (nav && nav.backSurface && nav.backSurface.length > 0) {
            pill.requestSurface(nav.backSurface);
            return;
        }
        pill.requestClose();
    }

    /**
     * Slide the open wallpaper strip's focus by `dir` thumbs; +1 is right (older)
     * and -1 is left (newer). No-op unless the wallpaper surface is open.
     */
    function wallpaperMove(dir) {
        pill.surfaceCall("wallpaper", "move", dir);
    }

    /**
     * Slide the open file tray's strip by `dir` tiles; the shell's arrow keys
     * land here, as they do for the wallpaper strip. No-op unless the tray is
     * open.
     */
    function fileTrayMove(dir) {
        pill.surfaceCall("filetray", "move", dir);
    }

    /** Open the file tray's focused entry; Enter lands here. */
    function fileTrayActivate() {
        pill.surfaceCall("filetray", "activate");
    }

    /**
     * Apply the wallpaper strip's focused thumb through wallpaper.sh. The
     * surface stays open so the pick can be iterated. No-op unless the
     * wallpaper surface is open.
     */
    function wallpaperActivate() {
        pill.surfaceCall("wallpaper", "activate");
    }

    readonly property bool wallpaperSearching: pill.wallpaperOpen && ldWall.item !== null && ldWall.item.searching

    /** True while the strip is browsing wallhaven; bare keys go into its search. */
    readonly property bool wallpaperWh: pill.wallpaperOpen && ldWall.item !== null && ldWall.item.whSource

    /** True while the wallhaven search field holds keyboard focus, so keys type straight into it. */
    readonly property bool wallpaperWhTyping: pill.wallpaperOpen && ldWall.item !== null && ldWall.item.whTyping

    /**
     * Route a printable keystroke into the wallhaven search field, mirroring
     * the local name filter: focus the field and insert the character. No-op
     * unless the wallpaper surface is open and browsing wallhaven.
     */
    function wallpaperWhType(ch) {
        pill.surfaceCall("wallpaper", "whTypeChar", ch);
    }

    /**
     * Route a Backspace into the wallhaven field the same way, so a search can
     * be re-edited right after Enter applied a wallpaper. No-op unless the
     * wallpaper surface is open and browsing wallhaven.
     */
    function wallpaperWhBackspace() {
        pill.surfaceCall("wallpaper", "whBackspace");
    }

    /**
     * Route the first printable keystroke over the open wallpaper strip into
     * the name filter seeded with that character. No-op unless the wallpaper
     * surface is open and not browsing wallhaven.
     */
    function wallpaperType(ch) {
        pill.surfaceCall("wallpaper", "startSearch", ch);
    }

    readonly property bool wallpaperMenuOpen: pill.wallpaperOpen && ldWall.item !== null && ldWall.item.menuOpen

    /**
     * Move the open wallpaper dropdown's cursor by `dir` rows. No-op unless a
     * dropdown (filter or fit) is open.
     */
    function wallpaperMenuMove(dir) {
        if (pill.wallpaperMenuOpen)
            ldWall.item.menuMove(dir);
    }

    /**
     * Pick the open wallpaper dropdown's currently keyed row. No-op unless a
     * dropdown is open.
     */
    function wallpaperMenuPick() {
        if (pill.wallpaperMenuOpen)
            ldWall.item.menuPick();
    }

    /**
     * Close any open wallpaper dropdown without picking, so Escape backs out
     * of just the menu rather than the whole strip.
     */
    function wallpaperMenuClose() {
        if (pill.wallpaperMenuOpen)
            ldWall.item.menuClose();
    }

    /**
     * Slide the open power surface's keyboard focus by `dir` tiles; +1 is right
     * and -1 is left. No-op unless the power surface is open.
     */
    function powerMove(dir) {
        pill.surfaceCall("power", "move", dir);
    }

    /**
     * Enter pressed on the open power surface's focused tile: fires a safe tile
     * at once, latches a destructive tile's heat hold. Returns true when a tile
     * consumed the key. No-op (false) unless the power surface is open.
     */
    function powerPress() {
        return pill.surfaceCall("power", "pressFocused");
    }

    /**
     * Enter released on the open power surface: drains an unfinished destructive
     * hold so a key let go before the fill completes never confirms.
     */
    function powerRelease() {
        pill.surfaceCall("power", "releaseFocused");
    }

    onSurfaceOpenChanged: if (surfaceOpen) {
        pinned = false;
        revealSession = false;
        hoverLatch = false;
        expandLatch = false;
        revealTimer.stop();
        if (quickHere && ScreenRec.quickChoosing) {
            ScreenRec.quickChoosing = false;
            ScreenRec.quickScreenChoosing = false;
        }
    }

    QtObject {
        id: clock
        readonly property var loc: Qt.locale("en_US")
        readonly property var now: sysClock.date
        readonly property string timeFormat: (Flags.time12h ? "h:mm" : "HH:mm")
            + (Flags.clockSeconds ? ":ss" : "")
            + (Flags.time12h ? " AP" : "")
        readonly property string hhmm: Qt.formatTime(now, timeFormat)
        readonly property string date: loc.toString(now, "ddd d MMM")
        readonly property string weekday: loc.toString(now, "ddd")
    }

    SystemClock {
        id: sysClock
        precision: Flags.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    /**
     * Re-sync the clock when the machine wakes from sleep or lid close.
     * SystemClock's internal timer is monotonic, so it does not advance while
     * suspended and the displayed time stays frozen at the pre-sleep minute
     * until that timer drains. systemd-logind broadcasts PrepareForSleep(true)
     * before suspending and PrepareForSleep(false) on wake; on the wake signal
     * we re-enable the clock to force it to re-read the wall clock immediately.
     */
    Process {
        id: sleepWatcher
        running: true
        command: ["dbus-monitor", "--system",
            "type='signal',sender='org.freedesktop.login1',member='PrepareForSleep'"]
        stdout: SplitParser {
            onRead: (line) => {
                if (line.indexOf("boolean false") >= 0) {
                    sysClock.enabled = false;
                    sysClock.enabled = true;
                }
            }
        }
        onExited: () => sleepWatcher.running = true
    }

    property real morphRadius: (mode === "rest" || mode === "hover" || mode === "game") ? restCorner : openCorner

    /**
     * Target geometry for the non-surface morph modes. Surface sizes come from
     * the `surfaces` descriptor; these are the pill's own modes that have no
     * surface item. Thunks so the properties they read register as live deps of
     * targetSize. osd uses its own content-driven size — the workspace flash
     * fits its dot row (so it stays short even on the wide strip notch) while
     * volume/brightness/record keep their fixed widths. The toast keeps its
     * fixed width and sizes its height to the notification.
     */
    readonly property var modeSize: ({
        toast: () => Qt.size(toastW, toastLoader.item ? toastLoader.item.implicitHeight + 24 * s : restH),
        /** The waybar drawer hangs outside the pill, so the bar itself never grows. */
        hover: () => pill.waybar
            ? Qt.size(pill.barWidth, restH)
            : Qt.size(hoverW, hoverH),
        quickChoose: () => Qt.size(quickChooseW, quickChooseH),
        quickCount:  () => Qt.size(quickCountW, quickCountH),
        dragOver:    () => Qt.size(dragOverW, dragOverH),
        game:        () => Qt.size(gameW, gameH)
    })

    /**
     * The pill's resting size for the current display mode.
     */
    readonly property real barWidth: Math.max(restW, barWindow ? barWindow.width : 0)
    readonly property size restSize: waybar
        ? Qt.size(barWidth, restH)
        : (stripBar
            ? Qt.size(Math.max(restW, stripFaceW), restH)
            : Qt.size(Math.max(restW, restRow.implicitWidth + 36 * s), restH))

    readonly property size targetSize: {
        /* Waybar never morphs for a surface or a toast: the bar stays at rest and they hang below it. */
        if (pill.waybar && (pill.surfaceOpen && surfaces[mode] || pill.mode === "toast"))
            return restSize;
        const sf = surfaces[mode];
        if (sf)
            return sf.size();
        const f = modeSize[mode];
        if (f)
            return f();
        return restSize;
    }
    readonly property real targetW: targetSize.width
    readonly property real targetH: targetSize.height

    width: targetW
    height: targetH

    /**
     * How settled the pill is into its target geometry: 0 while the morph is far
     * away, 1 once it arrives. Content opacities key off this, not their own
     * timers, so a surface fades in as the pill reaches full size, never over a
     * half-grown pill.
     */
    readonly property real morphCloseness: {
        const d = Math.max(Math.abs(width - targetW), Math.abs(height - targetH));
        return 1 - Math.min(1, d / (110 * s));
    }

    /**
     * Gate the soul bead until the hover morph has arrived and its icons exist.
     * Fire it earlier and the bead aims at anchors that aren't laid out yet.
     * Latched so small width changes inside hover (workspace dot growing, tray
     * icons appearing) don't flicker the bead off.
     */
    property bool hoverSoulGate: false
    readonly property bool hoverArrived: mode === "hover" && morphCloseness > 0.55
    onHoverArrivedChanged: if (hoverArrived) hoverSoulGate = true

    /**
     * Rest and hover sit a few dozen pixels apart, so the 420ms morph is nearly
     * all settle tail on that hop and reads sluggish. Both endpoints in the
     * rest/hover pair get the shorter glide; every real surface morph keeps the
     * full duration.
     */
    property string lastMode: "rest"
    property bool hoverHop: false

    onModeChanged: {
        hoverHop = (mode === "hover" || mode === "rest") && (lastMode === "hover" || lastMode === "rest");
        lastMode = mode;
        if (mode !== "hover") {
            hoverSoulGate = false;
            soulTarget = "";
            soulWsIndex = -1;
        }
    }
    onHoverSoulGateChanged: if (hoverSoulGate) kanjiFlashAnim.restart()

    property string soulTarget: ""
    property int soulWsIndex: -1

    property real kanjiFlash: 0

    SequentialAnimation {
        id: kanjiFlashAnim
        NumberAnimation { target: pill; property: "kanjiFlash"; to: 1; duration: 90; easing.type: Easing.OutCubic }
        NumberAnimation { target: pill; property: "kanjiFlash"; to: 0; duration: 320; easing.type: Easing.OutCubic }
    }

    Behavior on width { NumberAnimation { id: morphAnimW; duration: pill.hoverHop ? Motion.pillGlide : Motion.pillMorph; easing.type: Motion.pillEase; easing.bezierCurve: Motion.morphCurve } }
    Behavior on height { NumberAnimation { id: morphAnimH; duration: pill.hoverHop ? Motion.pillGlide : Motion.pillMorph; easing.type: Motion.pillEase; easing.bezierCurve: Motion.morphCurve } }
    Behavior on morphRadius { NumberAnimation { id: morphAnimR; duration: pill.hoverHop ? Motion.pillGlide : Motion.pillMorph; easing.type: Motion.pillEase; easing.bezierCurve: Motion.morphCurve } }

    /**
     * True while any morph axis animates. The body's effect layer (live drop
     * shadow) re-renders its offscreen buffer at every size step, on every
     * monitor, so it is the top per-frame cost of a morph; dropping the shadow
     * mid-flight and restoring it on settle keeps the morph cheap (issue #20).
     */
    readonly property bool morphing: morphAnimW.running || morphAnimH.running || morphAnimR.running

    LiquidGlass {
        id: bud
        readonly property bool shown: pill.mode === "hover" && pill.hasMedia && !pill.waybar
        property real budR: (budArea.containsMouse ? 15 : 12) * pill.s
        width: budR * 2
        height: budR * 2
        radius: budR
        x: pill.width - budR
        anchors.verticalCenter: parent.verticalCenter
        visible: opacity > 0.01
        opacity: shown ? 1 : 0
        style: "regular"
        legacyOpacity: Flags.pillOpacity
        accent: 0.05
        sheenScale: (budArea.containsMouse ? 1.3 : 1)
        hovered: budArea.containsMouse
        Behavior on budR { NumberAnimation { duration: Motion.pillFast; easing.type: Motion.easeStandard } }
        Behavior on opacity { NumberAnimation { duration: Motion.pillStandard } }

        Canvas {
            id: budBead
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: 3 * pill.s
            width: 18 * pill.s
            height: 18 * pill.s
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const c = width / 2;
                const R = (budArea.containsMouse ? 5.2 : 4) * pill.s;
                const hg = ctx.createRadialGradient(c - R * 0.32, c - R * 0.38, 0, c, c, R);
                hg.addColorStop(0, Theme.flameInk);
                hg.addColorStop(0.55, Theme.vermLit);
                hg.addColorStop(0.92, Theme.verm);
                hg.addColorStop(1, Theme.flameEmber);
                ctx.beginPath();
                ctx.arc(c, c, R, 0, 7);
                ctx.fillStyle = hg;
                ctx.fill();
                ctx.beginPath();
                ctx.ellipse(c - R * 0.62, c - R * 0.66, R * 0.6, R * 0.36);
                ctx.fillStyle = "rgba(255,246,240,0.6)";
                ctx.fill();
            }
        }

        MouseArea {
            id: budArea
            anchors.fill: parent
            enabled: bud.shown
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.requestSurface("media")
            onContainsMouseChanged: budBead.requestPaint()
        }
    }

    /**
     * The waybar face's slab: a flat bar fill, not the glass pill. It honours
     * the same Transparency-mode switch the glass does — opaque while
     * transparency is off, translucent (scaled by the pill-opacity setting)
     * while it is on — so a waybar bar never stays see-through against the
     * setting, and never turns glassy when the user asked for a flat bar.
     *
     * Only the flat/pills styles use it: "capsule" and "islands" draw their own
     * detached panels in `waybarFace`, and "minimal" has no chrome at all.
     */
    Rectangle {
        id: waybarBg
        visible: pill.waybar && pill.mode !== "game"
            && !pill.waybarBare && !pill.waybarIslands && !pill.waybarCapsule
            && !pill.waybarRail
        anchors.fill: parent
        color: pill.waybarPanel
    }

    /**
     * The flagship slab: translucent regular glass — a palette-tinted slab
     * over the transparent window, the exact legacy flat gradient (scaled by
     * the user's own translucency) when glass is off. Hover lifts sheen, an
     * open surface adds a touch more accent to the fill.
     */
    LiquidGlass {
        id: body
        anchors.fill: parent

        /**
         * The waybar display paints its own flat slab (waybarFace) and detached
         * surface cards, so the glass pill is always faded out there.
         */
        readonly property bool waybarFlat: pill.waybar
        opacity: waybarFlat ? 0 : 1
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Motion.pillFast } }

        /**
         * Corner flatness rides the morph curve so docking into the game bar
         * squares the corners as one continuous shape change instead of a snap.
         * The strip docks flush to the screen edge, so its top corners square
         * off against the edge while the bottom corners stay rounded.
         */
        property real gameFlat: pill.mode === "game" ? 1 : 0
        Behavior on gameFlat { NumberAnimation { duration: Motion.pillMorph; easing.type: Motion.pillEase; easing.bezierCurve: Motion.morphCurve } }
        property real topFlat: (pill.mode === "game" || pill.stripBar || pill.waybar) ? 1 : 0
        Behavior on topFlat { NumberAnimation { duration: Motion.pillMorph; easing.type: Motion.pillEase; easing.bezierCurve: Motion.morphCurve } }

        radius: pill.morphRadius
        topLeftRadius: pill.morphRadius * (1 - topFlat)
        topRightRadius: pill.morphRadius * (1 - topFlat)
        bottomLeftRadius: pill.morphRadius * (1 - gameFlat)
        bottomRightRadius: pill.morphRadius * (1 - gameFlat)

        style: "regular"
        legacyOpacity: Flags.pillOpacity
        accent: 0.05
        veil: 0.06
        sheenScale: pill.mode === "hover" ? 1.35 : 1
        hovered: pill.mode === "hover"
        pressed: pill.dragActive
        active: pill.surfaceOpen

        /**
         * The live drop shadow keeps an offscreen render of the whole body on
         * every monitor. Drag it off entirely while the pill is auto-hidden
         * off-screen (nobody sees the shadow there) — the layer's FBO and the
         * per-frame update only exist while the pill is actually visible.
         */
        layer.enabled: !pill.morphing && !pill.hidden && !body.waybarFlat
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, Theme.shadowOpacity)
            shadowBlur: 0.7
            shadowVerticalOffset: 3 * pill.s
        }
    }

    /**
     * Rest anchor for Ame: the 時 kanji centre. The idle outline condenses into
     * the bead here before it moves.
     */
    readonly property point wakePoint: {
        void pill.width;
        void pill.height;
        return restKanji.mapToItem(pill, restKanji.width / 2, restKanji.height / 2);
    }

    /**
     * Bead target while hovered. soulTarget is a sticky key written by the hover
     * sources: the bead parks on the last focused dot or icon and glides to the
     * next, so crossing a gap between targets doesn't snap it back to the active
     * workspace. Pill geometry is voided so the anchor follows the hover morph,
     * the point stays live.
     */
    readonly property point soulPoint: {
        void pill.width;
        void pill.height;
        const drop = 12 * pill.s;
        if (soulTarget === "wifi")
            return wifiIcon.mapToItem(pill, wifiIcon.width / 2, wifiIcon.height + drop * 0.55);
        if (soulTarget === "bt")
            return btIcon.mapToItem(pill, btIcon.width / 2, btIcon.height + drop * 0.55);
        if (soulTarget === "battery")
            return batteryIcon.mapToItem(pill, batteryIcon.width / 2, batteryIcon.height + drop * 0.55);
        if (soulTarget === "inbox")
            return inboxIcon.mapToItem(pill, inboxIcon.width / 2, inboxIcon.height + drop * 0.55);
        if (soulTarget === "mixer")
            return mixerIcon.mapToItem(pill, mixerIcon.width / 2, mixerIcon.height + drop * 0.55);
        if (soulTarget === "power")
            return powerIcon.mapToItem(pill, powerIcon.width / 2, powerIcon.height + drop * 0.55);
        if (soulTarget === "recorder")
            return recorderIcon.mapToItem(pill, recorderIcon.width / 2, recorderIcon.height + drop * 0.55);
        if (soulTarget === "sysmon")
            return sysmonIcon.mapToItem(pill, sysmonIcon.width / 2, sysmonIcon.height + drop * 0.55);
        if (soulTarget === "utilities")
            return utilitiesIcon.mapToItem(pill, utilitiesIcon.width / 2, utilitiesIcon.height + drop * 0.55);
        if (soulTarget === "wallpaper")
            return wallpaperIcon.mapToItem(pill, wallpaperIcon.width / 2, wallpaperIcon.height + drop * 0.55);
        if (soulTarget === "clipboard")
            return clipboardIcon.mapToItem(pill, clipboardIcon.width / 2, clipboardIcon.height + drop * 0.55);
        if (soulTarget === "emoji")
            return emojiIcon.mapToItem(pill, emojiIcon.width / 2, emojiIcon.height + drop * 0.55);
        if (soulTarget === "scratch")
            return scratchIcon.mapToItem(pill, scratchIcon.width / 2, scratchIcon.height + drop * 0.55);
        if (soulTarget === "launcher")
            return launcherIcon.mapToItem(pill, launcherIcon.width / 2, launcherIcon.height + drop * 0.55);
        if (soulTarget === "appearance")
            return appearanceIcon.mapToItem(pill, appearanceIcon.width / 2, appearanceIcon.height + drop * 0.55);
        if (soulTarget === "profile")
            return profileIcon.mapToItem(pill, profileIcon.width / 2, profileIcon.height + drop * 0.55);
        if (soulTarget === "ws" && soulWsIndex >= 0) {
            void ws.activeName;
            void ws.width;
            const p = ws.mapToItem(pill, ws.slotCenterX(soulWsIndex), ws.height / 2);
            return Qt.point(p.x, p.y + drop);
        }
        return ws.mapToItem(pill, ws.activeDotPoint.x, ws.activeDotPoint.y + drop);
    }

    /**
     * Which open surface owns Ame's anchor. Each surface exports its own
     * `ameForm`/`amePoint`; the pill picks the open surface's `ame` from the
     * descriptor and maps it. Null = nothing open (or a surface with no anchor,
     * e.g. wallpaper), so Ame falls back to the pill's own hover/wake anchor.
     */
    readonly property var ameSurface: (surfaceOpen && surfaces[surface] !== undefined)
        ? surfaces[surface].ame() : null

    Ame {
        id: ame
        anchors.fill: parent
        /** The flat waybar has no room for the flame; its surfaces carry their own cues. */
        visible: !pill.waybar
        s: pill.s
        heat: (pill.powerOpen && ldPower.item) ? ldPower.item.holdProgress : 0
        wake: pill.wakePoint
        wickDir: pill.powerOpen ? 1 : -1
        form: pill.ameSurface ? pill.ameSurface.ameForm
            : (pill.mode === "hover" && pill.hoverSoulGate ? "soul" : "off")
        point: pill.ameSurface
            ? Qt.point(pill.ameSurface.x + pill.ameSurface.amePoint.x,
                       pill.ameSurface.y + pill.ameSurface.amePoint.y)
            : (pill.mode === "hover" ? pill.soulPoint : pill.wakePoint)
    }

    /**
     * Extra input width past the pill's right edge while the media bud sticks
     * out there, so the window mask covers the bud's outer half. pill.hovered is
     * fed by a window-level HoverHandler in shell.qml: pointer events only exist
     * inside the input mask, so "window hovered" means "pointer over the pill (or
     * bud)". That sidesteps the per-item hover flicker the child MouseAreas and
     * the centred width morph would otherwise cause.
     */
    readonly property real inputPadRight: bud.shown ? bud.budR + 2 * s : 0

    onHoveredChanged: {
        if (hovered && pill.mode !== "game") {
            if (!Flags.autoHide && Flags.expandTo === "media" && pill.hasMedia
                && !pill.surfaceOpen && !pill.dragActive && !pill.waybar
                && !quickChoosing && !quickCounting
                && bootSettled && !toastActive) {
                /* expandTo "media" with auto-hide off: a hover grows the pill
                 * into the player itself instead of the icon face. Auto-hide
                 * still reveals the normal pill; a click opens the player
                 * (TapHandler below). Game mode never hands the bar to the
                 * player, or the exit chip would be buried under it. */
                pill.requestSurface("media");
            } else if (Flags.autoHide && !revealSession && !expanded && !surfaceOpen
                && !quickChoosing && !quickCounting) {
                revealSession = true;
                revealTimer.stop();
            } else if (bootSettled && !revealSession && !toastActive && !pill.waybar) {
                /* A toast owns the pill; hovering it must not latch an expansion
                 * underneath, or the pill stays open once the toast is dismissed. */
                hoverLatch = true;
                graceTimer.stop();
            }
        } else {
            if (!pinned && !surfaceOpen && !revealSession)
                hoverLatch = false;
            graceTimer.restart();
            revealTimer.start();
        }
    }

    Timer {
        id: graceTimer
        interval: 300
        onTriggered: {
            if (pill.morphCloseness < 0.95) {
                graceTimer.restart();
                return;
            }
            pill.hoverLatch = false;
        }
    }

    /**
     * Ends a reveal session once the pointer has left the reveal strip and the
     * collapsed pill (and nothing else holds the pill open). The interval is a
     * grace window so the strip -> pill handoff never drops the session mid-move.
     */
    Timer {
        id: revealTimer
        interval: 350
        onTriggered: {
            if (!pill.hovered && !pill.pinned && !pill.surfaceOpen)
                pill.revealSession = false;
        }
    }

    TapHandler {
        /** With auto-hide off the waybar's chevron is the expand control, so an empty-bar tap must not pin the drawer. */
        enabled: !pill.surfaceOpen && pill.mode !== "game" && (!pill.waybar || Flags.autoHide)
        gesturePolicy: TapHandler.WithinBounds
        onTapped: {
            if (pill.expandLatch) {
                pill.expandLatch = false;
                pill.hoverLatch = false;
                return;
            }
            if (pill.waybar) {
                /* The bar's own tap opens the right-edge drawer, not a media morph. */
                pill.hoverLatch = true;
                pill.expandLatch = true;
                return;
            }
            if (Flags.expandTo === "media" && pill.hasMedia) {
                pill.requestSurface("media");
            } else if (Flags.autoHide) {
                pill.hoverLatch = !pill.hoverLatch;
            } else {
                pill.pinned = !pill.pinned;
            }
        }
    }

    /**
     * The bar's right-click walk, as surface names: the two fixed stops after
     * the resting pill — the media surface and the timer — then whatever the
     * user put in stops 4 and 5, blanks dropped and repeats ignored
     * (lib/cycle.js). Stop 1, the collapsed pill, is the wrap-around close
     * rather than a name here. With both slots Off it is ["media", "timer"].
     */
    readonly property var cycleSurfaces: Cycle.surfaces([Flags.cycleSlot4, Flags.cycleSlot5])

    /**
     * The walk's next stop, or "" for the resting pill. The step is read from
     * the surface that is actually open rather than a stored index, so a stop
     * reached any other way (a chip, a keybind) continues from where the user's
     * eyes are and nothing can drift out of sync.
     */
    function cycleNext() {
        return Cycle.next(pill.cycleSurfaces, pill.surface);
    }

    /**
     * Right-click walks the bar: the collapsed pill pops the media surface,
     * then the timer, then each configured stop, wrapping back to the clock. It
     * stays out of every surface that is not part of the walk — those keep
     * their own clicks and the modal backdrop.
     */
    TapHandler {
        acceptedButtons: Qt.RightButton
        enabled: (!pill.surfaceOpen || pill.cycleSurfaces.indexOf(pill.surface) >= 0) && pill.mode !== "game"
        gesturePolicy: TapHandler.WithinBounds
        onTapped: {
            const next = pill.cycleNext();
            if (next.length === 0)
                pill.requestClose();
            else if (pill.waybar)
                pill.requestWaybarSurface(next, null, "center");
            else
                pill.requestSurface(next);
        }
    }

    property var installQueue: []

    function localPath(url) {
        var s = String(url);
        if (s.indexOf("file://") === 0)
            s = s.substring(7);
        return decodeURIComponent(s);
    }

    /**
     * Installable types the drag face owns: packages, AppImages, fonts, and the
     * archives app-install.sh unpacks. Every other file a drag carries is a
     * tray file, so images and documents keep by reference instead of falling
     * through to the old "can't install this" flash.
     */
    readonly property var installExt: /\.(appimage|deb|rpm|flatpakref|zip|tgz|txz|tbz2|ttf|otf)$|\.(pkg\.)?tar\.(gz|xz|bz2|zst)$/i

    function droppablePaths(urls) {
        var out = [];
        for (var i = 0; i < urls.length; i++)
            if (pill.installExt.test(String(urls[i])))
                out.push(pill.localPath(urls[i]));
        return out;
    }

    /**
     * Everything the installer does not claim belongs in the file tray, so a
     * drop needs no type menu: package-ish files install, the rest are kept.
     */
    function trayPaths(urls) {
        var out = [];
        for (var i = 0; i < urls.length; i++) {
            var u = String(urls[i]);
            /* A browser drag is a remote reference: keep it as-is, no stat and
             * no decode (that would turn %23 into a fragment). */
            if (FileTray.isRemote(u)) {
                out.push(u);
                continue;
            }
            /* A trailing slash is a directory URL from the file manager. The
             * real `-f` check is in FileTray.addDropped; this just keeps the
             * tray from morphing open for an obviously-folder drag. */
            if (pill.installExt.test(u) || u.charAt(u.length - 1) === "/"
                || (u.indexOf("file://") !== 0 && u.charAt(0) !== "/"))
                continue;
            out.push(pill.localPath(u));
        }
        return out;
    }

    function dropLabel(urls) {
        var p = pill.localPath(urls.length ? urls[0] : "");
        return p.substring(p.lastIndexOf("/") + 1).replace(pill.installExt, "");
    }

    property bool installedAny: false
    property bool installedApp: false
    property bool installFailed: false
    property string installKind: "app"
    property string installAction: "new"
    property string installLine: ""
    property string installProto: ""
    property string installPct: ""
    property int installSeconds: 0

    function runNextInstall() {
        if (pill.installQueue.length === 0) {
            pill.dragStage = pill.installedAny ? "done" : "fail";
            (pill.installedAny ? dropDoneTimer : dropBadTimer).restart();
            return;
        }
        var next = pill.installQueue.shift();
        pill.dragName = next.substring(next.lastIndexOf("/") + 1).replace(pill.installExt, "");
        pill.installLine = "";
        pill.installProto = "";
        pill.installPct = "";
        installProc.command = ["bash", Config.hyprPath("scripts", "app-install.sh"), "install", next];
        installProc.running = true;
    }

    /**
     * Streams installer stdout instead of collecting it: slow backends (flatpak
     * runtime pulls, pacman) narrate their steps, and the drop face mirrors the
     * newest line live. The machine-readable result is the one tab-separated
     * kind-prefixed line, fished out of the stream as it passes.
     */
    Process {
        id: installProc
        stdout: SplitParser {
            onRead: (data) => {
                var seg = data.split("\r").pop().replace(/\x1b\[[0-9;]*[a-zA-Z]/g, "").trim();
                if (seg.length === 0)
                    return;
                if (/^(app|native|font|wallpaper)\t/.test(seg)) {
                    pill.installProto = seg;
                } else {
                    pill.installLine = seg;
                    var pct = seg.match(/(\d{1,3})\s*%/);
                    if (pct && Number(pct[1]) <= 100)
                        pill.installPct = pct[1] + "%";
                }
            }
        }
        onExited: (exitCode) => {
            if (exitCode === 0 && pill.installProto.length > 0) {
                pill.installedAny = true;
                var parts = pill.installProto.split("\t");
                pill.installKind = parts[0];
                pill.installAction = parts[2];
                if (parts[0] === "app" || parts[0] === "native")
                    pill.installedApp = true;
                if (parts[0] === "font" && parts.length >= 4)
                    droppedFont.source = "file://" + parts[3];
            } else {
                pill.installFailed = true;
            }
            pill.runNextInstall();
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: pill.dragStage === "installing"
        onTriggered: pill.installSeconds++
    }

    /**
     * Registers a just-dropped font in this running process; the fontconfig
     * cache alone only reaches apps started later. Ready -> the font picker's
     * family list refreshes and the new face shows up without a restart.
     */
    FontLoader {
        id: droppedFont
        onStatusChanged: if (status === FontLoader.Ready) Theme.refreshFonts()
    }

    Timer {
        id: dropDoneTimer
        interval: 1100
        onTriggered: {
            pill.dragActive = false;
            pill.dragStage = "";
            if (pill.installedApp)
                pill.requestSurface("launcher");
        }
    }

    Timer {
        id: dropBadTimer
        interval: 1300
        onTriggered: {
            pill.dragActive = false;
            pill.dragStage = "";
        }
    }

    /**
     * Shared drop lifecycle. Entered during a drag (either over the pill itself
     * or over the auto-hide reveal strip in shell.qml), dropped at release.
     * Extracted so the hidden pill's reveal strip can hand drops straight into
     * the same install flow the resting pill uses.
     *
     * Tray files morph the file tray open on enter, so a drop needs no manual
     * surface switch: the tray is already up under the cursor, and the drop
     * lands there. The strip passes `autoOpen` false because its own DropArea
     * must survive the drag; the pill is reached by moving down onto it.
     */
    function dropEntered(urls, autoOpen) {
        if (pill.trayPaths(urls).length > 0) {
            pill.dragActive = true;
            pill.dragStage = "hover";
            pill.dragKeep = true;
            pill.dragName = urls.length === 1 ? FileTray.nameOf(FileTray.pathOf(String(urls[0]))) : urls.length + " files";
            if (autoOpen && !pill.surfaceOpen && pill.surface !== "filetray")
                pill.requestSurface("filetray");
            return;
        }
        pill.dragActive = true;
        pill.dragKeep = false;
        pill.dragStage = pill.droppablePaths(urls).length > 0 ? "hover" : "bad";
        pill.dragName = pill.dropLabel(urls);
    }

    function dropExited() {
        if (pill.dragStage === "hover" || pill.dragStage === "bad") {
            pill.dragActive = false;
            pill.dragStage = "";
        }
    }

    function dropDropped(urls) {
        var tray = pill.trayPaths(urls);
        if (tray.length > 0) {
            FileTray.addDropped(tray);
            /* The tray keeps the drop face from ever showing, so clear the drag
             * state here instead of leaving the pill stuck in "dragOver". */
            pill.dragActive = false;
            pill.dragStage = "";
            pill.dragKeep = false;
            if (pill.surface !== "filetray")
                pill.requestSurface("filetray");
            return;
        }
        var files = pill.droppablePaths(urls);
        if (files.length === 0) {
            pill.dragActive = true;
            pill.dragStage = "bad";
            pill.dragName = pill.dropLabel(urls);
            dropBadTimer.restart();
            return;
        }
        pill.dragActive = true;
        pill.dragStage = "installing";
        pill.installedAny = false;
        pill.installedApp = false;
        pill.installFailed = false;
        pill.installKind = "app";
        pill.installAction = "new";
        pill.installSeconds = 0;
        pill.installQueue = files;
        pill.runNextInstall();
    }

    /**
     * Drops land on the resting pill, and on any open surface that has no drop
     * area of its own, so keeping a file needs no surface switch first. The
     * tray stays a target while it is open so a drag that began before the tray
     * morphed up can still land on this area (the surface's own DropArea
     * handles later drags). Everything else flashes the install face.
     */
    DropArea {
        anchors.fill: parent
        enabled: pill.dragStage !== "installing" && pill.dragStage !== "done"
        keys: ["text/uri-list"]
        onEntered: (drag) => {
            drag.acceptProposedAction();
            pill.dropEntered(drag.urls, true);
        }
        onExited: pill.dropExited()
        onDropped: (drop) => {
            drop.acceptProposedAction();
            pill.dropDropped(drop.urls);
        }
    }

    /**
     * Drop-zone face: corner brackets frame a stage glyph and label that walk
     * from "drop to install" through the spinner to a checkmark. Shares the morph
     * fade of the other pill faces, so it grows in as the pill reaches its size.
     */
    Item {
        id: dragOverView
        anchors.fill: parent
        anchors.margins: 11 * pill.s
        enabled: pill.mode === "dragOver"
        opacity: pill.mode === "dragOver" ? Math.pow(pill.morphCloseness, 1.2) : 0
        visible: opacity > 0.01

        Behavior on opacity { NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.easeStandard } }

        readonly property color accent: (pill.dragStage === "bad" || pill.dragStage === "fail") ? "#e0533f" : Theme.vermLit
        readonly property real brLen: 15 * pill.s
        readonly property real brThick: 2 * pill.s

        Repeater {
            model: [[0, 0], [1, 0], [0, 1], [1, 1]]
            delegate: Item {
                id: corner
                required property var modelData
                readonly property bool rightSide: modelData[0] === 1
                readonly property bool bottomSide: modelData[1] === 1
                x: rightSide ? dragOverView.width - dragOverView.brLen : 0
                y: bottomSide ? dragOverView.height - dragOverView.brLen : 0
                width: dragOverView.brLen
                height: dragOverView.brLen

                Rectangle {
                    width: dragOverView.brLen
                    height: dragOverView.brThick
                    radius: dragOverView.brThick / 2
                    color: dragOverView.accent
                    anchors.top: corner.bottomSide ? undefined : parent.top
                    anchors.bottom: corner.bottomSide ? parent.bottom : undefined
                    anchors.left: corner.rightSide ? undefined : parent.left
                    anchors.right: corner.rightSide ? parent.right : undefined
                }
                Rectangle {
                    width: dragOverView.brThick
                    height: dragOverView.brLen
                    radius: dragOverView.brThick / 2
                    color: dragOverView.accent
                    anchors.top: corner.bottomSide ? undefined : parent.top
                    anchors.bottom: corner.bottomSide ? parent.bottom : undefined
                    anchors.left: corner.rightSide ? undefined : parent.left
                    anchors.right: corner.rightSide ? parent.right : undefined
                }
            }
        }

        Column {
            anchors.centerIn: parent
            width: parent.width - 44 * pill.s
            spacing: 7 * pill.s

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 26 * pill.s
                height: 26 * pill.s

                GlyphIcon {
                    id: dragGlyph
                    anchors.fill: parent
                    stroke: 2
                    color: dragOverView.accent
                    name: (pill.dragStage === "bad" || pill.dragStage === "fail") ? "close"
                        : (pill.dragStage === "installing" ? "reboot"
                        : (pill.dragStage === "done" ? "check"
                        : (pill.dragKeep ? "folder" : "download")))

                    RotationAnimation on rotation {
                        running: pill.dragStage === "installing"
                        loops: Animation.Infinite
                        from: 0
                        to: 360
                        duration: 900
                    }
                    onNameChanged: if (pill.dragStage !== "installing") rotation = 0
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: pill.dragStage === "bad" ? "Can't install this"
                    : (pill.dragStage === "fail" ? "Install failed"
                    : (pill.dragStage === "installing" ? ("Installing"
                        + (pill.installPct.length > 0 ? " " + pill.installPct : "")
                        + (pill.installSeconds >= 3 ? "  " + Math.floor(pill.installSeconds / 60) + ":" + String(pill.installSeconds % 60).padStart(2, "0") : ""))
                    : (pill.dragStage === "done" ? (pill.installFailed ? "Installed, some failed"
                        : (!pill.installedApp && pill.installKind === "wallpaper" ? "Wallpaper set"
                        : (!pill.installedApp && pill.installKind === "font" ? "Font installed"
                        : (pill.installAction === "updated" ? "Updated"
                        : (pill.installAction === "reinstalled" ? "Reinstalled" : "Installed")))))
                    : (pill.dragKeep ? "Drop to keep" : "Drop to install"))))
                color: Theme.cream
                font.family: Theme.font
                font.pixelSize: 13 * pill.s
                font.weight: Font.Medium
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: pill.dragStage === "installing" && pill.installLine.length > 0 ? pill.installLine : pill.dragName
                color: Theme.subtle
                font.family: Theme.font
                font.pixelSize: 11 * pill.s
                elide: Text.ElideMiddle
                maximumLineCount: 1
            }
        }
    }

    /**
     * Game-mode face: the pill docks into a flush top bar carrying only the clock
     * and, when something plays, the current track. Everything else the desktop
     * usually shows is deliberately gone.
     */
    Item {
        id: gameBar
        anchors.fill: parent
        enabled: pill.mode === "game"
        opacity: pill.mode === "game" ? Math.pow(pill.morphCloseness, 1.2) : 0
        visible: opacity > 0.01

        Behavior on opacity { NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.easeStandard } }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 18 * pill.s
            anchors.verticalCenter: parent.verticalCenter
            spacing: 9 * pill.s
            opacity: Players.has ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.easeStandard } }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 26 * pill.s
                height: 26 * pill.s
                radius: 7 * pill.s
                color: Theme.tileBg
                clip: true
                Image {
                    id: artImg
                    anchors.fill: parent
                    source: Players.artUrl
                    sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                }
                /** No art from the player: the source's own app icon stands in. */
                Image {
                    anchors.centerIn: parent
                    width: parent.width - 8 * pill.s
                    height: parent.height - 8 * pill.s
                    source: Players.appIconFor(Players.active)
                    sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                    visible: artImg.status !== Image.Ready && status === Image.Ready
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    text: Players.title
                    color: Theme.cream
                    font.family: Theme.font
                    font.pixelSize: 12.5 * pill.s
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, 220 * pill.s)
                }
                Text {
                    text: Players.artist
                    color: Theme.dim
                    font.family: Theme.font
                    font.pixelSize: 10.5 * pill.s
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, 220 * pill.s)
                    visible: text.length > 0
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: clock.hhmm
            color: Theme.cream
            font.family: Theme.font
            font.pixelSize: 16 * pill.s
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
        }

        /**
         * Volume/brightness/mic feedback stays visible while gaming as a compact
         * chip on the bar's right, since the full OSD face is parked behind
         * game mode in the mode ladder. Notifications stay suppressed.
         */
        Rectangle {
            id: exitChip
            anchors.right: parent.right
            anchors.rightMargin: 14 * pill.s
            anchors.verticalCenter: parent.verticalCenter
            width: 26 * pill.s
            height: 26 * pill.s
            radius: 8 * pill.s
            color: exitHover.hovered ? Theme.frameBg : Qt.alpha(Theme.tileBg, 0.45)
            border.width: 1
            border.color: exitHover.hovered ? Qt.alpha(Theme.onGlow, 0.5) : Theme.border
            Behavior on color { ColorAnimation { duration: Motion.pillFast } }

            GlyphIcon {
                anchors.centerIn: parent
                width: 15 * pill.s
                height: 15 * pill.s
                name: "gamepad"
                color: exitHover.hovered ? Theme.vermLit : Theme.iconDim
                stroke: 1.7
            }
            HoverHandler {
                id: exitHover
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Flags.gameMode = false
            }
            Tooltip {
                s: pill.s
                placement: "below"
                align: "right"
                title: "Exit game mode"
                desc: "Restore the desktop"
                show: exitHover.hovered
            }
        }

        Row {
            anchors.right: exitChip.left
            anchors.rightMargin: 9 * pill.s
            anchors.verticalCenter: parent.verticalCenter
            spacing: 9 * pill.s
            opacity: osd.flashing && (osd.kind === "volume" || osd.kind === "brightness" || osd.kind === "mic") ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Motion.pillFast } }

            GlyphIcon {
                anchors.verticalCenter: parent.verticalCenter
                width: 14 * pill.s
                height: 14 * pill.s
                name: osd.kind === "brightness" ? "sun"
                    : (osd.kind === "mic" ? (osd.micMuted ? "mic-off" : "mic")
                    : (osd.muted ? "speaker-off" : "speaker"))
                color: (osd.kind === "volume" && osd.muted) || (osd.kind === "mic" && osd.micMuted) ? Theme.dim : Theme.iconDim
                stroke: 1.7
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 64 * pill.s
                height: 3 * pill.s
                radius: 1.5 * pill.s
                color: Theme.threadBg

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width * (osd.kind === "brightness" ? osd.brightness
                        : (osd.kind === "mic" ? osd.micVolume : osd.volume))
                    radius: parent.radius
                    color: (osd.kind === "volume" && osd.muted) || (osd.kind === "mic" && osd.micMuted) ? Theme.vermDim : Theme.vermLit
                    Behavior on width { NumberAnimation { duration: Motion.pillFast } }
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: osd.kind === "mic"
                    ? (osd.micMuted ? "off" : Math.round(osd.micVolume * 100) + "%")
                    : Math.round((osd.kind === "brightness" ? osd.brightness : osd.volume) * 100) + "%"
                color: (osd.kind === "volume" && osd.muted) || (osd.kind === "mic" && osd.micMuted) ? Theme.dim : Theme.cream
                font.family: Theme.font
                font.pixelSize: 10.5 * pill.s
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
            }
        }
    }

    Item {
        id: rest
        anchors.fill: parent
        opacity: ((pill.expanded && !pill.waybar) || pill.dragActive || pill.mode === "game" || (pill.mode === "toast" && !pill.waybar) || pill.mode === "quickChoose" || pill.mode === "quickCount") ? 0 : 1
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: pill.mode === "rest" ? Motion.pillFast : Math.round(260 * Motion.mult) } }

        /**
         * Strip face: one compact pill of media + status hanging from the top
         * edge. Media art and title lead, then a live cava spark, the red
         * recording chip, and finally weekday, time, workspace, layout and
         * battery. Sections fold (visualizer, then media) as the width budget
         * tightens; the row is centred so the pill hugs the screen top like a
         * notch. Width is pill.stripFaceW, not the row's implicit width, so the
         * elided title never inflates the pill.
         *
         * The active-workspace number is served by the hover `ws` instance
         * (Phase 4 dedupe): it is always alive, so the number is current the
         * moment this mode is shown, and its `enabled: hover.live` only gates
         * the dot MouseAreas, never its hyprctl watcher.
         */
        Row {
            id: stripFace
            visible: pill.specialView === "" && pill.stripBar
            anchors.centerIn: parent
            spacing: pill.stripGap

            /** Recording duration in seconds; reset on each start. */
            property int recSecs: 0
            readonly property string recTime: {
                const m = Math.floor(recSecs / 60);
                const s = recSecs % 60;
                return String(m).padStart(2, "0") + ":" + String(s).padStart(2, "0");
            }
            Timer {
                interval: 1000
                repeat: true
                running: ScreenRec.recording
                onTriggered: stripFace.recSecs += 1
            }
            Connections {
                target: ScreenRec
                function onRecordingChanged() { if (ScreenRec.recording) stripFace.recSecs = 0 }
            }

            Rectangle {
                id: stripArt
                anchors.verticalCenter: parent.verticalCenter
                visible: pill.stripMedia
                width: pill.stripArtW
                height: pill.stripArtW
                radius: 5 * pill.s
                color: Theme.tileBg
                clip: true
                Image {
                    id: stripArtImg
                    anchors.fill: parent
                    source: Players.artUrl
                    sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                }
                /** No art from the player: the source's own app icon stands in. */
                Image {
                    id: stripArtIcon
                    anchors.centerIn: parent
                    width: parent.width - 8 * pill.s
                    height: parent.height - 8 * pill.s
                    source: Players.appIconFor(Players.active)
                    sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                    visible: stripArtImg.status !== Image.Ready && status === Image.Ready
                }
            }

            Text {
                id: stripTitle
                anchors.verticalCenter: parent.verticalCenter
                visible: pill.stripMedia
                text: Players.title
                width: pill.stripTitleW
                elide: Text.ElideRight
                color: Theme.cream
                font.family: Theme.font
                font.pixelSize: 12.5 * pill.s
                font.weight: Font.Medium
            }

            MusicBars {
                id: stripViz
                anchors.verticalCenter: parent.verticalCenter
                visible: pill.stripMedia && Cava.active
                s: pill.s
                span: 14
            }

            Row {
                id: stripRec
                anchors.verticalCenter: parent.verticalCenter
                visible: ScreenRec.recording
                spacing: 6 * pill.s

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 9 * pill.s
                    height: 9 * pill.s
                    radius: width / 2
                    color: Theme.verm
                }

                Text {
                    id: stripRecTime
                    anchors.verticalCenter: parent.verticalCenter
                    text: stripFace.recTime
                    color: Theme.cream
                    font.family: Theme.font
                    font.pixelSize: 11.5 * pill.s
                    font.weight: Font.DemiBold
                    font.features: ({ "tnum": 1 })
                }
            }

            Text {
                id: stripDay
                anchors.verticalCenter: parent.verticalCenter
                text: clock.weekday
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: 12 * pill.s
                font.weight: Font.DemiBold
            }
            Text {
                id: stripTime
                anchors.verticalCenter: parent.verticalCenter
                text: clock.hhmm
                color: Theme.cream
                font.family: Theme.font
                font.pixelSize: 17 * pill.s
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
            }
            Text {
                id: stripWs
                anchors.verticalCenter: parent.verticalCenter
                text: ws.activeName
                color: Theme.vermLit
                font.family: Theme.font
                font.pixelSize: 12 * pill.s
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
            }
            Text {
                id: stripLay
                anchors.verticalCenter: parent.verticalCenter
                text: kbLayout.code
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: 12 * pill.s
                font.weight: Font.DemiBold
            }
            Row {
                id: stripBat
                anchors.verticalCenter: parent.verticalCenter
                visible: Battery.present
                spacing: 4 * pill.s
                GlyphIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Battery.charging
                    width: 11 * pill.s
                    height: 11 * pill.s
                    name: "bolt"
                    color: Battery.low ? Theme.vermLit : Theme.dim
                    stroke: 1.6
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Battery.pct + "%"
                    color: Battery.low ? Theme.vermLit : Theme.dim
                    font.family: Theme.font
                    font.pixelSize: 12 * pill.s
                    font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                }
            }
        }

        /**
         * Waybar face: the resting row of the "waybar" display. It is a flat,
         * edge-to-edge bar — a near-opaque slab with plain text modules and no
         * rounded pill chrome — mirroring the layout of the user's own waybar
         * config: workspace numbers, cpu/memory/temperature on the left, the
         * clock centred, and volume, battery, idle-inhibitor, network,
         * bluetooth and notifications on the right.
         *
         * The module row is the whole bar. Expanding (the chevron, or a tap on
         * empty bar with auto-hide on) leaves this row in place and opens the
         * detached right-edge drawer (`waybarDrawer`), which carries the extra
         * surfaces without growing or replacing the bar.
         */
        Item {
            id: waybarFace
            visible: pill.specialView === "" && pill.waybar
            anchors.fill: parent

            /** The bar stays interactive while any waybar popup is open, like a real waybar. */
            readonly property bool live: pill.waybar ? pill.mode !== "game"
                : (pill.mode === "rest" || pill.mode === "hover")
            readonly property bool open: pill.mode === "hover"
            readonly property var sink: Pipewire.defaultAudioSink
            readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
            readonly property int vol: sink && sink.audio
                ? Math.round(Math.max(0, Math.min(1, sink.audio.volume)) * 100) : 0

            /** Compress a workspace id to a waybar-style label: "5", or "WO" for specials. */
            function wsLabel(name) {
                const t = String(name);
                return t.indexOf("special:") === 0 ? t.slice(8, 10).toUpperCase() : t;
            }

            /**
             * Kanji numeral for a workspace id, used by the "rail" chrome. The
             * formal set (壱弐参…) is deliberate: 一二三 read as bare dashes at
             * bar size, while these keep their shape. Handles 1..99; special
             * workspaces collapse to 特 (special).
             */
            function wsKanji(name) {
                const t = String(name);
                if (t.indexOf("special:") === 0)
                    return "特";
                const n = parseInt(t, 10);
                if (!isFinite(n) || n <= 0 || n > 99)
                    return t;
                const d = ["", "壱", "弐", "参", "肆", "伍", "陸", "柒", "捌", "玖"];
                if (n < 10)
                    return d[n];
                const tens = Math.floor(n / 10);
                const ones = n % 10;
                return (tens === 1 ? "拾" : d[tens] + "拾") + (ones ? d[ones] : "");
            }

            /** Fixed-height top band: the modules sit in a single row, like the bar. */
            Item {
                id: barBand
                anchors.top: parent.top
                width: parent.width
                height: pill.restH

                /**
                 * "islands" chrome: the three groups float as separate rounded
                 * slabs. Drawn before the rows below so they paint behind them.
                 */
                Rectangle {
                    visible: pill.waybarIslands
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: barLeft.left
                    anchors.leftMargin: -8 * pill.s
                    width: barLeft.width + 16 * pill.s
                    height: 28 * pill.s
                    radius: 9 * pill.s
                    color: pill.waybarPanel
                    border.width: 1
                    border.color: Theme.hairSoft
                }

                Rectangle {
                    visible: pill.waybarIslands
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: clockItem.width + 24 * pill.s
                    height: 28 * pill.s
                    radius: 9 * pill.s
                    color: pill.waybarPanel
                    border.width: 1
                    border.color: Theme.hairSoft
                }

                Rectangle {
                    visible: pill.waybarIslands
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: barRight.right
                    anchors.rightMargin: -8 * pill.s
                    width: barRight.width + 16 * pill.s
                    height: 28 * pill.s
                    radius: 9 * pill.s
                    color: pill.waybarPanel
                    border.width: 1
                    border.color: Theme.hairSoft
                }

                /**
                 * "rail" chrome: two separate notches (§ SeamlessBar), each
                 * flush to the top edge and its own screen edge, their inner
                 * ends swooshing up into the top. No connector between them —
                 * the clock floats in the open centre as a pill island.
                 */
                SeamlessBar {
                    visible: pill.waybarRail
                    anchors.fill: parent
                    leftWidth: barLeft.width + 30 * pill.s
                    rightWidth: barRight.width + 30 * pill.s
                    radius: 14 * pill.s
                    swoosh: 28 * pill.s
                    color: pill.waybarPanel
                }

                /** The clock island: a floating pill in the centre gap. */
                Rectangle {
                    id: clockPlate
                    visible: pill.waybarRail
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 8 * pill.s
                    width: clockItem.width + 34 * pill.s
                    height: pill.restH - 8 * pill.s
                    radius: height / 2
                    color: pill.waybarPanel
                }

                /**
                 * "capsule" chrome: a centred, content-hugging floating island
                 * detached from the screen edge — the short-bar look of the
                 * HANCORE themes, not a stretched full-width capsule.
                 */
                Rectangle {
                    id: capsulePanel
                    visible: pill.waybarCapsule
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: pill.waybarCapsuleTop
                    width: Math.min(parent.width - 24 * pill.s,
                        Math.max(pill.waybarCapsuleMinShare * parent.width,
                            barLeft.implicitWidth + clockItem.width
                            + barRight.implicitWidth + 80 * pill.s))
                    height: pill.waybarCapsuleH
                    radius: height / 2
                    color: pill.waybarPanel
                    border.width: 1
                    border.color: Theme.hairSoft
                }

                Row {
                    id: barLeft
                    anchors.left: pill.waybarCapsule ? capsulePanel.left : parent.left
                    anchors.leftMargin: (pill.waybarCapsule ? 22 : (pill.waybarIslands ? 16 : 10)) * pill.s
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: (pill.waybarCapsule ? 16 : 13) * pill.s

                    /** Workspace numbers with the active one brightened, waybar's left module. */
                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: wsRow.implicitWidth
                        height: wsRow.implicitHeight

                        Row {
                            id: wsRow
                            anchors.centerIn: parent
                            spacing: (pill.waybarRail ? 4 : 1) * pill.s

                            Repeater {
                                model: Wm.workspacesFor(pill.screenName)

                                delegate: Item {
                                    id: wsBtn
                                    required property var modelData

                                    readonly property bool isActive: String(modelData.name) === Wm.activeWorkspaceName(pill.screenName)
                                    readonly property bool occupied: {
                                        const wins = Wm.windows;
                                        for (let i = 0; i < wins.length; i++) {
                                            const w = wins[i];
                                            if (w && w.workspace && String(w.workspace.name) === String(modelData.name))
                                                return true;
                                        }
                                        return false;
                                    }

                                    width: pill.waybarRail
                                        ? 25 * pill.s
                                        : Math.max(19 * pill.s, wsNum.implicitWidth + 12 * pill.s)
                                    height: 22 * pill.s

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 5 * pill.s
                                        color: (wsBtn.isActive && pill.waybarRail) ? Theme.cream
                                            : (wsArea.containsMouse ? Qt.alpha(Theme.cream, 0.1) : "transparent")
                                    }
                                    Text {
                                        id: wsNum
                                        anchors.centerIn: parent
                                        text: pill.waybarRail
                                            ? waybarFace.wsKanji(modelData.name)
                                            : waybarFace.wsLabel(modelData.name)
                                        color: (wsBtn.isActive && pill.waybarRail) ? Theme.tileBg
                                            : (wsBtn.isActive ? Theme.accent
                                                : Qt.alpha(Theme.accent, wsBtn.occupied ? 0.65 : 0.4))
                                        font.family: pill.waybarRail ? Theme.font : Theme.fontMono
                                        font.pixelSize: (pill.waybarRail ? 13 : 12.5) * pill.s
                                        font.weight: wsBtn.isActive ? Font.Bold : Font.Medium
                                    }
                                    MouseArea {
                                        id: wsArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: waybarFace.live
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Wm.activateWorkspace(modelData)
                                    }
                                }
                            }
                        }
                    }

                    /** Load cluster: cpu / memory / temperature, the waybar's left modules. */
                    Item {
                        id: loadModule
                        anchors.verticalCenter: parent.verticalCenter
                        width: loadRow.implicitWidth
                        height: loadRow.implicitHeight

                        Row {
                            id: loadRow
                            spacing: 11 * pill.s

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "CPU " + Sysmon.cpu + "%"
                                color: loadArea.containsMouse ? Theme.cream : Theme.iconDim
                                font.family: Theme.fontMono
                                font.pixelSize: 12 * pill.s
                                font.weight: Font.Medium
                                font.features: { "tnum": 1 }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "RAM " + Sysmon.memUsedGb.toFixed(1) + "G"
                                color: loadArea.containsMouse ? Theme.cream : Theme.iconDim
                                font.family: Theme.fontMono
                                font.pixelSize: 12 * pill.s
                                font.weight: Font.Medium
                                font.features: { "tnum": 1 }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: Sysmon.cpuTemp >= 0
                                text: Sysmon.cpuTemp + "°C"
                                color: loadArea.containsMouse ? Theme.cream
                                    : (Sysmon.cpuTemp >= 85 ? Theme.vermLit : Theme.iconDim)
                                font.family: Theme.fontMono
                                font.pixelSize: 12 * pill.s
                                font.weight: Font.Medium
                                font.features: { "tnum": 1 }
                            }
                        }

                        MouseArea {
                            id: loadArea
                            anchors.fill: parent
                            anchors.margins: -5 * pill.s
                            hoverEnabled: true
                            enabled: waybarFace.live
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pill.requestWaybarSurface("sysmon", loadModule, "left")
                        }
                    }
                }

                /** Centre module: the clock. */
                Item {
                    id: clockItem
                    anchors.horizontalCenter: pill.waybarCapsule
                        ? capsulePanel.horizontalCenter : parent.horizontalCenter
                    anchors.verticalCenter: pill.waybarRail
                        ? clockPlate.verticalCenter : parent.verticalCenter
                    width: barClock.implicitWidth
                    height: barClock.implicitHeight

                    Text {
                        id: barClock
                        anchors.centerIn: parent
                        text: clock.hhmm
                        color: Theme.cream
                        font.family: Theme.fontMono
                        font.pixelSize: 13.5 * pill.s
                        font.weight: Font.Medium
                        font.features: { "tnum": 1 }
                    }

                    MouseArea {
                        anchors.centerIn: parent
                        width: barClock.implicitWidth + 16 * pill.s
                        height: 22 * pill.s
                        hoverEnabled: true
                        enabled: waybarFace.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestWaybarSurface("calendar", clockItem, "center")
                    }
                }

                Row {
                    id: barRight
                    anchors.right: pill.waybarCapsule ? capsulePanel.right : parent.right
                    anchors.rightMargin: (pill.waybarCapsule ? 22 : (pill.waybarIslands ? 16 : 10)) * pill.s
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: (pill.waybarCapsule ? 16 : 13) * pill.s

                    /** Volume: click opens the sound surface, right-click mutes, wheel steps. */
                    Item {
                        id: audioModule
                        anchors.verticalCenter: parent.verticalCenter
                        width: barAudioRow.implicitWidth
                        height: 16 * pill.s

                        Row {
                            id: barAudioRow
                            anchors.centerIn: parent
                            spacing: 3 * pill.s

                            GlyphIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 14 * pill.s
                                height: 14 * pill.s
                                name: waybarFace.muted ? "speaker-off" : "speaker"
                                color: (waybarFace.muted || barAudioArea.containsMouse) ? Theme.vermLit : Theme.iconDim
                                stroke: 1.7
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: waybarFace.vol + "%"
                                color: barAudioArea.containsMouse ? Theme.cream : (waybarFace.muted ? Theme.vermLit : Theme.iconDim)
                                font.family: Theme.fontMono
                                font.pixelSize: 12 * pill.s
                                font.weight: Font.Medium
                                font.features: { "tnum": 1 }
                            }
                        }

                        MouseArea {
                            id: barAudioArea
                            anchors.fill: parent
                            anchors.margins: -5 * pill.s
                            hoverEnabled: true
                            enabled: waybarFace.live
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (e) => {
                                if (e.button === Qt.RightButton) {
                                    if (waybarFace.sink && waybarFace.sink.audio)
                                        waybarFace.sink.audio.muted = !waybarFace.sink.audio.muted;
                                    return;
                                }
                                pill.requestWaybarSurface("sound", audioModule, "right");
                            }
                            onWheel: (e) => {
                                if (waybarFace.sink && waybarFace.sink.audio) {
                                    const step = e.angleDelta.y > 0 ? 0.05 : -0.05;
                                    waybarFace.sink.audio.volume = Math.max(0, Math.min(1, waybarFace.sink.audio.volume + step));
                                }
                            }
                        }
                    }

                    /** Battery. */
                    Item {
                        id: battModule
                        anchors.verticalCenter: parent.verticalCenter
                        visible: Battery.present
                        width: barBattRow.implicitWidth
                        height: 16 * pill.s

                        Row {
                            id: barBattRow
                            anchors.centerIn: parent
                            spacing: 3 * pill.s

                            BatteryGlyph {
                                anchors.verticalCenter: parent.verticalCenter
                                s: pill.s
                                frac: Battery.frac
                                charging: Battery.charging
                                low: Battery.low
                                color: Battery.low ? Theme.vermLit
                                    : (Battery.charging ? Theme.flameGlow : Theme.iconDim)
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Battery.pct + "%"
                                color: Battery.low ? Theme.vermLit
                                    : (Battery.charging ? Theme.flameGlow : (battArea.containsMouse ? Theme.cream : Theme.iconDim))
                                font.family: Theme.fontMono
                                font.pixelSize: 12 * pill.s
                                font.weight: Battery.charging ? Font.DemiBold : Font.Medium
                                font.features: { "tnum": 1 }
                            }
                        }

                        MouseArea {
                            id: battArea
                            anchors.fill: parent
                            anchors.margins: -5 * pill.s
                            hoverEnabled: true
                            enabled: waybarFace.live
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pill.requestWaybarSurface("battery", battModule, "right")
                        }
                    }

                    /** Idle inhibitor: lit while keep-awake holds, click toggles. */
                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 15 * pill.s
                        height: 15 * pill.s

                        GlyphIcon {
                            anchors.fill: parent
                            name: "eye-off"
                            color: Flags.keepAwake ? Theme.vermLit
                                : (awakeArea.containsMouse ? Theme.cream : Qt.alpha(Theme.iconDim, 0.75))
                            stroke: 1.7
                        }

                        MouseArea {
                            id: awakeArea
                            anchors.fill: parent
                            anchors.margins: -5 * pill.s
                            hoverEnabled: true
                            enabled: waybarFace.live
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Flags.keepAwake = !Flags.keepAwake
                        }
                    }

                    /** Network. */
                    Item {
                        id: wifiModule
                        anchors.verticalCenter: parent.verticalCenter
                        visible: pill.wifiDev !== null
                        width: 15 * pill.s
                        height: 15 * pill.s

                        WifiGlyph {
                            anchors.centerIn: parent
                            s: pill.s
                            level: pill.wifiLevel
                            on: pill.wifiOn
                            stroke: 1.7
                        }

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -5 * pill.s
                            hoverEnabled: true
                            enabled: waybarFace.live
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (e) => {
                                if (e.button === Qt.RightButton) {
                                    if (typeof Networking !== "undefined" && Networking)
                                        Networking.wifiEnabled = !Networking.wifiEnabled;
                                    return;
                                }
                                pill.requestWaybarSurface("wifi", wifiModule, "right");
                            }
                        }
                    }

                    /** Bluetooth. */
                    Item {
                        id: btModule
                        anchors.verticalCenter: parent.verticalCenter
                        visible: pill.btAdapter !== null
                        width: 15 * pill.s
                        height: 15 * pill.s

                        GlyphIcon {
                            anchors.fill: parent
                            name: "bluetooth"
                            color: barBtArea.containsMouse ? Theme.cream
                                : (pill.btOn ? Theme.iconDim : Qt.alpha(Theme.iconDim, 0.4))
                            stroke: 1.7
                        }

                        MouseArea {
                            id: barBtArea
                            anchors.fill: parent
                            anchors.margins: -5 * pill.s
                            hoverEnabled: true
                            enabled: waybarFace.live
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (e) => {
                                if (e.button === Qt.RightButton) {
                                    if (pill.btAdapter)
                                        pill.btAdapter.enabled = !pill.btAdapter.enabled;
                                    return;
                                }
                                pill.requestWaybarSurface("bt", btModule, "right");
                            }
                        }
                    }

                    /** Notifications, with the unread pip. */
                    Item {
                        id: inboxModule
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16 * pill.s
                        height: 16 * pill.s

                        GlyphIcon {
                            anchors.fill: parent
                            name: "inbox"
                            color: Flags.dnd ? Theme.vermLit
                                : (barInboxArea.containsMouse ? Theme.cream : Theme.iconDim)
                            stroke: 1.7
                        }
                        Rectangle {
                            visible: Notifs.unread > 0
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: -2 * pill.s
                            anchors.rightMargin: -2 * pill.s
                            width: 5 * pill.s
                            height: 5 * pill.s
                            radius: width / 2
                            color: Theme.flameGlow
                        }

                        MouseArea {
                            id: barInboxArea
                            anchors.fill: parent
                            anchors.margins: -5 * pill.s
                            hoverEnabled: true
                            enabled: waybarFace.live
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (e) => {
                                if (e.button === Qt.RightButton) {
                                    Flags.dnd = !Flags.dnd;
                                    return;
                                }
                                pill.requestWaybarSurface("link", inboxModule, "right");
                            }
                        }
                    }

                    /** Media player: opens the player when something is playing. */
                    Item {
                        id: mediaModule
                        anchors.verticalCenter: parent.verticalCenter
                        visible: pill.hasMedia
                        width: 16 * pill.s
                        height: 16 * pill.s

                        GlyphIcon {
                            anchors.fill: parent
                            name: "play"
                            color: barMediaArea.containsMouse ? Theme.cream : Theme.iconDim
                            stroke: 1.7
                        }

                        MouseArea {
                            id: barMediaArea
                            anchors.fill: parent
                            anchors.margins: -5 * pill.s
                            hoverEnabled: true
                            enabled: waybarFace.live
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pill.requestWaybarSurface("media", mediaModule, "right")
                        }
                    }

                    /** Expand toggle: opens/closes the drawer below the bar. */
                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16 * pill.s
                        height: 16 * pill.s

                        GlyphIcon {
                            anchors.fill: parent
                            name: waybarFace.open ? "chevron-up" : "chevron-down"
                            color: chevronArea.containsMouse ? Theme.cream : Theme.iconDim
                            stroke: 1.7
                        }

                        MouseArea {
                            id: chevronArea
                            anchors.fill: parent
                            anchors.margins: -5 * pill.s
                            hoverEnabled: true
                            enabled: waybarFace.live
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (pill.surfaceOpen) {
                                    /* A card opened from the drawer replaces it, so
                                       the chevron must dismiss that card too. */
                                    pill.closeWaybarDrawer();
                                    pill.requestClose();
                                } else if (waybarFace.open) {
                                    pill.closeWaybarDrawer();
                                } else {
                                    pill.hoverLatch = true;
                                    pill.expandLatch = true;
                                }
                            }
                        }
                    }
                }
            }
        }

        TextMetrics {
            id: stripTitleMetrics
            text: Players.title
            font.family: Theme.font
            font.pixelSize: 12.5 * pill.s
            font.weight: Font.Medium
        }

        Row {
            id: restRow
            visible: !pill.stripBar && !pill.waybar
            anchors.centerIn: parent
            spacing: 9 * pill.s
            Item {
                id: restKanji
                /**
                 * This slot is shared by the 時 glyph, the clock icon and the
                 * music waveform — exactly one is drawn at a time. When none of
                 * them is (glyphs off, clockIcon off, visualiser idle) the item
                 * is hidden outright, so the Row drops it *and* its spacing.
                 * Only zeroing the width would leave the Row's 9px gap behind
                 * and leave the time sitting a few pixels right of centre.
                 */
                readonly property bool slotUsed: barsOn || (Flags.showGlyphs ? true : Flags.clockIcon)
                visible: pill.specialView === "" && Flags.mainDisplay === "minimal" && slotUsed
                anchors.verticalCenter: parent.verticalCenter
                width: kanjiFill.implicitWidth
                height: kanjiFill.implicitHeight

                /** Audio leaving the speakers flips the clock glyph over to the live waveform. */
                readonly property bool barsOn: Flags.musicViz && Cava.active

                Text {
                    anchors.fill: parent
                    opacity: (Flags.showGlyphs && !restKanji.barsOn) ? 1 : 0
                    text: kanjiFill.text
                    color: "transparent"
                    font: kanjiFill.font
                    style: Text.Outline
                    styleColor: Qt.alpha(Theme.vermLit,
                        Math.min(1, (pill.mode === "rest" || !pill.hoverSoulGate ? 0.5 : 0) + pill.kanjiFlash))
                    Behavior on opacity { NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.easeStandard } }
                }

                Text {
                    id: kanjiFill
                    opacity: (Flags.showGlyphs && !restKanji.barsOn) ? 1 : 0
                    text: "時"
                    color: Theme.cream
                    font.family: Theme.fontJp
                    font.weight: Theme.fontJpWeight
                    font.pixelSize: 15 * pill.s
                    Behavior on opacity { NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.easeStandard } }
                }

                GlyphIcon {
                    anchors.centerIn: parent
                    // 時 and the clock face are alternatives in this slot: the
                    // glyph when showGlyphs is on, the icon when it is off and
                    // clockIcon allows it, neither when both are off.
                    opacity: (!Flags.showGlyphs && Flags.clockIcon && !restKanji.barsOn) ? 1 : 0
                    visible: opacity > 0
                    width: 17 * pill.s
                    height: 17 * pill.s
                    name: "clock"
                    color: Theme.cream
                    stroke: 1.7
                    Behavior on opacity { NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.easeStandard } }
                }

                MusicBars {
                    id: musicBars
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: kanjiFill.baseline
                    s: pill.s
                    /** Culled (not just faded) while the waveform is off, so the
                     *  per-bar easing anims don't keep ticking at 60fps invisibly. */
                    visible: restKanji.barsOn
                    opacity: restKanji.barsOn ? 1 : 0
                    scale: restKanji.barsOn ? 1 : 0.7
                    Behavior on opacity { NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.easeStandard } }
                    Behavior on scale { NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.easeStandard } }
                }
            }
            Text {
                visible: pill.specialView === "" && Flags.mainDisplay === "minimal"
                anchors.verticalCenter: parent.verticalCenter
                text: clock.hhmm
                color: Theme.cream
                font.family: Theme.font
                font.pixelSize: 16 * pill.s
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
            }
            Text {
                visible: pill.specialView === "" && Flags.mainDisplay === "classic"
                anchors.verticalCenter: parent.verticalCenter
                text: clock.date
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: 11 * pill.s
                font.weight: Font.DemiBold
            }
            Text {
                visible: pill.specialView === "" && Flags.mainDisplay === "classic"
                anchors.verticalCenter: parent.verticalCenter
                text: clock.hhmm
                color: Theme.cream
                font.family: Theme.font
                font.pixelSize: 16 * pill.s
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
            }
            Text {
                visible: pill.specialView === "" && Flags.mainDisplay === "system"
                anchors.verticalCenter: parent.verticalCenter
                text: clock.weekday
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: 11 * pill.s
                font.weight: Font.DemiBold
            }
            Text {
                visible: pill.specialView === "" && Flags.mainDisplay === "system"
                anchors.verticalCenter: parent.verticalCenter
                text: clock.hhmm
                color: Theme.cream
                font.family: Theme.font
                font.pixelSize: 15 * pill.s
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
            }
            Text {
                visible: pill.specialView === "" && Flags.mainDisplay === "system"
                    && ws.activeName !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: ws.activeName
                color: Theme.vermLit
                font.family: Theme.font
                font.pixelSize: 11 * pill.s
                font.weight: Font.Bold
                font.features: { "tnum": 1 }
            }
            Text {
                visible: pill.specialView === "" && Flags.mainDisplay === "system"
                anchors.verticalCenter: parent.verticalCenter
                text: kbLayout.code
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: 11 * pill.s
                font.weight: Font.DemiBold
            }
            Row {
                visible: pill.specialView === "" && Flags.mainDisplay === "system"
                    && Battery.present
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3 * pill.s
                GlyphIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Battery.charging
                    width: 10 * pill.s
                    height: 10 * pill.s
                    name: "bolt"
                    color: Battery.low ? Theme.vermLit : Theme.dim
                    stroke: 1.6
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Battery.pct + "%"
                    color: Battery.low ? Theme.vermLit : Theme.dim
                    font.family: Theme.font
                    font.pixelSize: 11 * pill.s
                    font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                }
            }
            Text {
                visible: pill.specialView !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: pill.specialView
                color: Theme.cream
                font.family: Theme.font
                font.pixelSize: 16 * pill.s
                font.weight: Font.DemiBold
            }

            /*
             * Status face: the workspace strip is anchored left, the wifi
             * strength + battery pair is anchored right, and the clock sits
             * centred between them with the same gap on both sides, so the
             * clock never drifts right as the strip grows. The wifi glyph then
             * takes one small extra nudge toward the clock (wifiNudge).
             *
             * The active workspace is a tall bar; occupied ones sit mid-height
             * and the rest are short.
             */
            Item {
                id: statusFace
                visible: pill.specialView === "" && Flags.mainDisplay === "status"
                anchors.verticalCenter: parent.verticalCenter

                /** Equal breathing room either side of the clock. */
                readonly property real gap: 20 * pill.s
                /** Wi-Fi to battery; the pair reads as one unit, with a little air between them. */
                readonly property real clusterGap: 10 * pill.s
                /** Nudges only the wifi glyph toward the clock; the pill and battery stay put. */
                readonly property real wifiNudge: 4 * pill.s
                /** Content width plus the two equal clock gaps; no reserved sides. */
                implicitWidth: statusWss.implicitWidth + 2 * gap + statusTime.implicitWidth + statusPair.implicitWidth
                implicitHeight: Math.max(16 * pill.s, statusTime.implicitHeight, statusPair.implicitHeight)
                width: implicitWidth
                height: implicitHeight

                Workspaces {
                    id: statusWss
                    variant: "bars"
                    visible: range.length > 0
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: implicitWidth
                    screenName: pill.screenName
                    s: pill.s
                    gap: 5 * pill.s
                    enabled: false
                }
                Text {
                    id: statusTime
                    x: statusWss.implicitWidth + statusFace.gap
                    anchors.verticalCenter: parent.verticalCenter
                    text: clock.hhmm
                    color: Theme.cream
                    font.family: Theme.font
                    font.pixelSize: 15 * pill.s
                    font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                }
                Item {
                    id: statusPair
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter

                    readonly property real wifiW: statusWifi.visible ? statusWifi.implicitWidth : 0
                    readonly property real battW: Battery.present ? statusBatt.width : 0
                    readonly property real gapW: (wifiW > 0 && battW > 0) ? statusFace.clusterGap : 0
                    implicitWidth: wifiW + gapW + battW
                    implicitHeight: Math.max(statusWifi.implicitHeight, battW > 0 ? statusBatt.height : 0)

                    Row {
                        id: statusWifi
                        visible: pill.wifiDev !== null
                        anchors.left: parent.left
                        anchors.leftMargin: -statusFace.wifiNudge
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2 * pill.s

                        /** signalStrength is 0..1 (matches WifiGlyph), not 0..100. */
                        readonly property int lit: !pill.wifiOn ? 0
                            : (pill.wifiLevel > 0.66 ? 3 : (pill.wifiLevel > 0.33 ? 2 : (pill.wifiLevel > 0 ? 1 : 0)))

                        Repeater {
                            model: 3

                            delegate: Item {
                                required property int index

                                width: 2.4 * pill.s
                                height: 10 * pill.s

                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: [4, 7, 10][index] * pill.s
                                    radius: width / 2
                                    color: index < statusWifi.lit ? Theme.cream : Theme.hair
                                }
                            }
                        }
                    }

                    Item {
                        id: statusBatt
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        visible: Battery.present
                        width: 23 * pill.s
                        height: 12 * pill.s

                        BatteryGlyph {
                            anchors.centerIn: parent
                            s: pill.s
                            frac: Battery.frac
                            charging: Battery.charging
                            low: Battery.low
                        }
                    }
                }
            }
        }
    }

    KbLayout {
        id: kbLayout
        active: Wm.caps.keyboardLayout
        visible: Wm.caps.keyboardLayout
    }

    Item {
        id: hover
        anchors.fill: parent
        opacity: pill.mode === "hover" && !pill.waybar ? Math.pow(pill.morphCloseness, 1.2) : 0
        visible: !pill.waybar
        Behavior on opacity { NumberAnimation { duration: pill.mode === "hover" ? Motion.pillFast : 40 } }

        readonly property bool live: pill.mode === "hover"

        Row {
            id: hoverRow
            anchors.centerIn: parent
            spacing: 20 * pill.s

            /**
             * The OS brand mark leads the expanded bar (see OsMark). It is
             * mounted here — where the pointer actually lands — and on the
             * resting strip face, so it never vanishes between the two.
             */
            OsMark {
                id: osMark
                anchors.verticalCenter: parent.verticalCenter
                s: pill.s
                enabled: hover.live
                onActivated: pill.requestSurface("profile")
            }

            Workspaces {
                id: ws
                anchors.verticalCenter: parent.verticalCenter
                width: implicitWidth
                screenName: pill.screenName
                s: pill.s
                gap: 8 * pill.s
                enabled: hover.live
                onHoverIndexChanged: if (hoverIndex >= 0) {
                    pill.soulTarget = "ws";
                    pill.soulWsIndex = hoverIndex;
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 22 * pill.s
                color: Theme.hair
            }

            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: hoverClock.implicitWidth
                height: hoverClock.implicitHeight

                Column {
                    id: hoverClock
                    anchors.centerIn: parent
                    spacing: 2 * pill.s
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: clock.hhmm
                        color: Theme.cream
                        font.family: Theme.font
                        font.pixelSize: 18 * pill.s
                        font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: clock.date
                        color: Theme.dim
                        font.family: Theme.font
                        font.pixelSize: 8.5 * pill.s
                        font.weight: Font.Medium
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 1.6 * pill.s
                    }
                }

                MouseArea {
                    anchors.centerIn: parent
                    width: hoverClock.implicitWidth + 22 * pill.s
                    height: hoverClock.implicitHeight + 10 * pill.s
                    enabled: hover.live
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pill.requestSurface("calendar")
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 22 * pill.s
                color: Theme.hair
            }

            Row {
                id: statusRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12 * pill.s

                Item {
                    id: weatherGlance
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Weather.ready
                    width: weatherRow.implicitWidth
                    height: weatherRow.implicitHeight

                    Row {
                        id: weatherRow
                        anchors.centerIn: parent
                        spacing: 5 * pill.s

                        GlyphIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16 * pill.s
                            height: 16 * pill.s
                            name: Weather.glyphFor(Weather.codeNow, Weather.isDay)
                            color: Theme.iconDim
                            stroke: 1.8
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Weather.tempNow + "°"
                            color: Theme.iconDim
                            font.family: Theme.font
                            font.pixelSize: 12.5 * pill.s
                            font.weight: Font.Medium
                            font.features: { "tnum": 1 }
                        }
                    }

                    MouseArea {
                        id: weatherArea
                        anchors.centerIn: parent
                        width: weatherRow.implicitWidth + 12 * pill.s
                        height: weatherRow.implicitHeight + 8 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("weather")
                    }
                }

                Loader {
                    id: minimized
                    active: Wm.caps.minimizable
                    source: active ? Qt.resolvedUrl("surfaces/MinimizedTray.qml") : ""
                    anchors.verticalCenter: parent.verticalCenter
                    visible: item && item.count > 0
                    onLoaded: {
                        item.s = Qt.binding(function() { return pill.s; });
                        item.screenName = Qt.binding(function() { return pill.screenName; });
                        item.enabled = Qt.binding(function() { return hover.live; });
                    }
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Wm.caps.minimizable && minimized.item && minimized.item.count > 0
                    width: 1
                    height: 14 * pill.s
                    color: Theme.hair
                    opacity: 0.7
                }

                Tray {
                    anchors.verticalCenter: parent.verticalCenter
                    s: pill.s
                    barWindow: pill.barWindow
                    enabled: hover.live
                }

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: pill.wifiDev !== null || pill.btAdapter !== null || Battery.present
                    spacing: 12 * pill.s

                    Item {
                        id: wifiIcon
                        anchors.verticalCenter: parent.verticalCenter
                        visible: pill.wifiDev !== null
                        width: 15 * pill.s
                        height: 15 * pill.s

                        WifiGlyph {
                            anchors.centerIn: parent
                            s: pill.s
                            level: pill.wifiLevel
                            on: pill.wifiOn
                            stroke: 1.7
                        }

                        MouseArea {
                            id: wifiArea
                            anchors.fill: parent
                            anchors.margins: -6 * pill.s
                            hoverEnabled: true
                            enabled: hover.live
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (e) => {
                                if (e.button === Qt.RightButton) {
                                    if (typeof Networking !== "undefined" && Networking)
                                        Networking.wifiEnabled = !Networking.wifiEnabled;
                                    return;
                                }
                                pill.requestSurface("wifi");
                            }
                            onContainsMouseChanged: if (containsMouse) pill.soulTarget = "wifi"
                        }
                    }

                    Item {
                        id: btIcon
                        anchors.verticalCenter: parent.verticalCenter
                        visible: pill.btAdapter !== null
                        width: 15 * pill.s
                        height: 15 * pill.s

                        GlyphIcon {
                            anchors.fill: parent
                            name: "bluetooth"
                            color: btArea.containsMouse ? Theme.cream
                                : (pill.btOn ? Theme.iconDim : Qt.alpha(Theme.iconDim, 0.4))
                            stroke: 1.7
                        }

                        MouseArea {
                            id: btArea
                            anchors.fill: parent
                            anchors.margins: -6 * pill.s
                            hoverEnabled: true
                            enabled: hover.live
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (e) => {
                                if (e.button === Qt.RightButton) {
                                    if (pill.btAdapter)
                                        pill.btAdapter.enabled = !pill.btAdapter.enabled;
                                    return;
                                }
                                pill.requestSurface("bt");
                            }
                            onContainsMouseChanged: if (containsMouse) pill.soulTarget = "bt"
                        }
                    }

                    Item {
                        id: batteryIcon
                        anchors.verticalCenter: parent.verticalCenter
                        visible: Battery.present
                        width: battPct.implicitWidth
                        height: 17 * pill.s

                        Text {
                            id: battPct
                            anchors.centerIn: parent
                            text: Battery.pct + "%"
                            color: Battery.low ? Theme.vermLit : (Battery.charging ? Theme.flameGlow : Theme.iconDim)
                            font.family: Theme.font
                            font.pixelSize: 13 * pill.s
                            font.weight: Battery.charging ? Font.DemiBold : Font.Medium
                            font.features: { "tnum": 1 }
                        }

                        MouseArea {
                            id: batteryArea
                            anchors.fill: parent
                            anchors.margins: -6 * pill.s
                            hoverEnabled: true
                            enabled: hover.live
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pill.requestSurface("battery")
                            onContainsMouseChanged: if (containsMouse) pill.soulTarget = "battery"
                        }
                    }
                }

                Item {
                    id: inboxIcon
                    anchors.verticalCenter: parent.verticalCenter
                    width: 17 * pill.s
                    height: 17 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        //* DND turns the inbox bell into its slashed twin in
                        //* place, so arming it no longer adds a second icon to
                        //* the bar; clicking still opens the inbox, which is
                        //* where the toggle now sits.
                        name: Flags.dnd ? "dnd" : "inbox"
                        color: inboxArea.containsMouse ? Theme.cream
                            : (Flags.dnd ? Theme.vermLit : Theme.iconDim)
                        stroke: 1.7
                    }

                    Rectangle {
                        visible: Notifs.unread > 0
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.topMargin: -2 * pill.s
                        anchors.rightMargin: -2 * pill.s
                        width: 5 * pill.s
                        height: 5 * pill.s
                        radius: width / 2
                        color: Theme.flameGlow
                    }

                    MouseArea {
                        id: inboxArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("link")
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "inbox"
                    }
                }

                Item {
                    id: mixerIcon
                    anchors.verticalCenter: parent.verticalCenter
                    width: 17 * pill.s
                    height: 17 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        name: "mixer"
                        color: mixerArea.containsMouse ? Theme.cream : Theme.iconDim
                        stroke: 1.7
                    }

                    MouseArea {
                        id: mixerArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("mixer")
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "mixer"
                    }
                }

                Item {
                    id: sysmonIcon
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Flags.pillShowSysmon
                    width: 17 * pill.s
                    height: 17 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        name: "monitor"
                        color: sysmonArea.containsMouse ? Theme.cream : Theme.iconDim
                        stroke: 1.7
                    }

                    MouseArea {
                        id: sysmonArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("sysmon")
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "sysmon"
                    }
                }

                Item {
                    id: recorderIcon
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Flags.pillShowRecorder
                    width: 17 * pill.s
                    height: 17 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        visible: !ScreenRec.recording
                        name: "video"
                        color: recorderArea.containsMouse ? Theme.cream : Theme.iconDim
                        stroke: 1.7
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        visible: ScreenRec.recording
                        width: 12 * pill.s
                        height: 12 * pill.s
                        radius: width / 2
                        color: Theme.verm
                        SequentialAnimation on opacity {
                            running: ScreenRec.recording
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.4; duration: 500; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1; duration: 500; easing.type: Easing.InOutSine }
                        }
                    }

                    MouseArea {
                        id: recorderArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (e) => {
                            if (e.button === Qt.RightButton) {
                                if (ScreenRec.recording)
                                    ScreenRec.stop();
                                return;
                            }
                            pill.requestSurface("recorder");
                        }
                        onDoubleClicked: (e) => {
                            if (e.button === Qt.LeftButton && ScreenRec.recording)
                                ScreenRec.stop();
                        }
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "recorder"
                    }
                }

                Item {
                    id: timerIcon
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Flags.pillShowTimer
                    width: 17 * pill.s
                    height: 17 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        name: "stopwatch"
                        color: timerArea.containsMouse ? Theme.cream : Theme.iconDim
                        stroke: 1.7
                    }

                    MouseArea {
                        id: timerArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("timer")
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "timer"
                    }
                }

                Item {
                    id: utilitiesIcon
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Flags.pillShowUtilities
                    width: 17 * pill.s
                    height: 17 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        name: "grid"
                        color: utilitiesArea.containsMouse ? Theme.cream : Theme.iconDim
                        stroke: 1.7
                    }

                    MouseArea {
                        id: utilitiesArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("utilities")
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "utilities"
                    }
                }

                Item {
                    id: wallpaperIcon
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Flags.pillShowWallpaper
                    width: 17 * pill.s
                    height: 17 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        name: "wallpaper"
                        color: wallpaperArea.containsMouse ? Theme.cream : Theme.iconDim
                        stroke: 1.7
                    }

                    MouseArea {
                        id: wallpaperArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("wallpaper")
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "wallpaper"
                    }
                }

                Item {
                    id: fileTrayIcon
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Flags.pillShowFileTray
                    width: 17 * pill.s
                    height: 17 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        name: "folder"
                        color: fileTrayArea.containsMouse ? Theme.cream : Theme.iconDim
                        stroke: 1.7
                    }

                    MouseArea {
                        id: fileTrayArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("filetray")
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "filetray"
                    }
                }

                Item {
                    id: clipboardIcon
                    anchors.verticalCenter: parent.verticalCenter
                    width: 17 * pill.s
                    height: 17 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        name: "clipboard"
                        color: clipboardArea.containsMouse ? Theme.cream : Theme.iconDim
                        stroke: 1.7
                    }

                    MouseArea {
                        id: clipboardArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("clipboard")
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "clipboard"
                    }
                }

                Item {
                    id: emojiIcon
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Flags.pillShowEmoji
                    width: 17 * pill.s
                    height: 17 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        name: "emoji"
                        color: emojiArea.containsMouse ? Theme.cream : Theme.iconDim
                        stroke: 1.7
                    }

                    MouseArea {
                        id: emojiArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("emoji")
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "emoji"
                    }
                }

                Item {
                    id: scratchIcon
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Flags.pillShowScratch
                    width: 17 * pill.s
                    height: 17 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        name: "type"
                        color: scratchArea.containsMouse ? Theme.cream : Theme.iconDim
                        stroke: 1.7
                    }

                    MouseArea {
                        id: scratchArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("scratch")
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "scratch"
                    }
                }

                Item {
                    id: launcherIcon
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Flags.pillShowLauncher
                    width: 17 * pill.s
                    height: 17 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        name: "app-window"
                        color: launcherArea.containsMouse ? Theme.cream : Theme.iconDim
                        stroke: 1.7
                    }

                    MouseArea {
                        id: launcherArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("launcher")
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "launcher"
                    }
                }

                Item {
                    id: appearanceIcon
                    anchors.verticalCenter: parent.verticalCenter
                    width: 17 * pill.s
                    height: 17 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        name: "cog"
                        scale: 0.86
                        transformOrigin: Item.Center
                        color: appearanceArea.containsMouse ? Theme.cream : Theme.iconDim
                        stroke: 1.6
                    }

                    MouseArea {
                        id: appearanceArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("appearance")
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "appearance"
                    }
                }

                Item {
                    id: powerIcon
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Flags.pillShowPower
                    width: 17 * pill.s
                    height: 17 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        name: "shutdown"
                        color: powerArea.containsMouse ? Theme.cream : Theme.iconDim
                        stroke: 1.7
                    }

                    MouseArea {
                        id: powerArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("power")
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "power"
                    }
                }
            }
        }
    }

    /**
     * Waybar drawer: expansion is a detached card hanging from the bar's right
     * end, not a grown bar. The bar keeps its resting row and height; the card
     * lives outside the pill's own bounds (the full-screen overlay paints it and
     * its modal mask covers it), so this reads as a control panel rather than a
     * second bar. EQ and mixer are deliberately absent: the bar's volume module
     * and the Sound surface own those.
     */
    Item {
        id: waybarDrawer
        readonly property bool open: pill.waybarDrawer
        readonly property var shortcuts: [
            { name: "calendar", glyph: "clock", label: "Calendar", on: true },
            { name: "weather", glyph: Weather.ready ? Weather.glyphFor(Weather.codeNow, Weather.isDay) : "sun", label: "Weather", on: Weather.ready },
            { name: "link", glyph: "inbox", label: "Inbox", on: true },
            { name: "launcher", glyph: "app-window", label: "Apps", on: Flags.pillShowLauncher },
            { name: "clipboard", glyph: "clipboard", label: "Clip", on: true },
            { name: "mixer", glyph: "mixer", label: "Mixer", on: true },
            { name: "filetray", glyph: "folder", label: "Files", on: Flags.pillShowFileTray },
            { name: "emoji", glyph: "emoji", label: "Emoji", on: Flags.pillShowEmoji },
            { name: "scratch", glyph: "type", label: "Scratch", on: Flags.pillShowScratch },
            { name: "wallpaper", glyph: "wallpaper", label: "Wall", on: Flags.pillShowWallpaper },
            { name: "sysmon", glyph: "monitor", label: "System", on: Flags.pillShowSysmon },
            { name: "recorder", glyph: "video", label: "Record", on: Flags.pillShowRecorder },
            { name: "timer", glyph: "stopwatch", label: "Timer", on: Flags.pillShowTimer },
            { name: "utilities", glyph: "grid", label: "Tools", on: Flags.pillShowUtilities },
            { name: "appearance", glyph: "cog", label: "Settings", on: true },
            { name: "power", glyph: "shutdown", label: "Power", on: Flags.pillShowPower }
        ]

        /* Capsule mode floats short of the screen edges, so the drawer hangs off
           the capsule's own right end (read from the laid-out panel) instead of
           the screen's; every other style keeps it flush to the right margin. */
        x: pill.waybarCapsule
            ? capsulePanel.mapToItem(pill, capsulePanel.width, 0).x - width
            : pill.width - width - 10 * pill.s
        y: pill.restH + 8 * pill.s
        width: 296 * pill.s
        height: drawerBody.implicitHeight + 28 * pill.s
        visible: opacity > 0.01
        opacity: open ? 1 : 0
        enabled: open
        transform: Translate {
            x: waybarDrawer.open ? 0 : 18 * pill.s
            Behavior on x { NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.cardEase } }
        }
        Behavior on opacity { NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.cardEase } }

        Rectangle {
            anchors.fill: parent
            radius: 16 * pill.s
            color: pill.waybarPanel
            border.width: 1
            border.color: Theme.hairSoft
        }

        /** Swallow presses on the card's dead space so the overlay's outside-click does not close it. */
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Column {
            id: drawerBody
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14 * pill.s
            spacing: 10 * pill.s

            /** Header: time, date, and the drawer's own close control. */
            Item {
                width: parent.width
                height: 40 * pill.s

                Column {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2 * pill.s
                    Text {
                        text: clock.hhmm
                        color: Theme.cream
                        font.family: Theme.font
                        font.pixelSize: 22 * pill.s
                        font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
                    }
                    Text {
                        text: clock.date
                        color: Theme.dim
                        font.family: Theme.font
                        font.pixelSize: 9 * pill.s
                        font.weight: Font.Medium
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 1.4 * pill.s
                    }
                }

                Item {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    width: 18 * pill.s
                    height: 18 * pill.s

                    GlyphIcon {
                        anchors.fill: parent
                        name: "close"
                        color: drawerCloseArea.containsMouse ? Theme.cream : Theme.iconDim
                        stroke: 1.7
                    }
                    MouseArea {
                        id: drawerCloseArea
                        anchors.fill: parent
                        anchors.margins: -5 * pill.s
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.closeWaybarDrawer()
                    }
                }
            }

            Text {
                text: "WORKSPACES"
                color: Theme.dim
                font.family: Theme.fontMono
                font.pixelSize: 8 * pill.s
                font.letterSpacing: 1.3 * pill.s
            }
            Workspaces {
                s: pill.s
                screenName: pill.screenName
                gap: 6 * pill.s
                enabled: waybarDrawer.open
            }

            /** Load cluster, the same numbers the bar reads. */
            Item {
                width: parent.width
                height: drawerLoad.implicitHeight

                Row {
                    id: drawerLoad
                    spacing: 10 * pill.s
                    Text {
                        text: "CPU " + Sysmon.cpu + "%"
                        color: Theme.iconDim
                        font.family: Theme.fontMono
                        font.pixelSize: 10.5 * pill.s
                        font.features: { "tnum": 1 }
                    }
                    Text {
                        text: "RAM " + Sysmon.memUsedGb.toFixed(1) + "G"
                        color: Theme.iconDim
                        font.family: Theme.fontMono
                        font.pixelSize: 10.5 * pill.s
                        font.features: { "tnum": 1 }
                    }
                    Text {
                        visible: Sysmon.cpuTemp >= 0
                        text: Sysmon.cpuTemp + "°C"
                        color: Sysmon.cpuTemp >= 85 ? Theme.vermLit : Theme.iconDim
                        font.family: Theme.fontMono
                        font.pixelSize: 10.5 * pill.s
                        font.features: { "tnum": 1 }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pill.requestWaybarSurface("sysmon", null, "center")
                }
            }

            Text {
                text: "TOGGLES"
                color: Theme.dim
                font.family: Theme.fontMono
                font.pixelSize: 8 * pill.s
                font.letterSpacing: 1.3 * pill.s
            }
            Flow {
                width: parent.width
                spacing: 6 * pill.s

                Repeater {
                    model: [
                        { key: "wifi", glyph: "wifi", label: "Wi-Fi", on: pill.wifiOn },
                        { key: "bt", glyph: "bluetooth", label: "Bluetooth", on: pill.btOn },
                        { key: "dnd", glyph: "dnd", label: "DND", on: Flags.dnd },
                        { key: "awake", glyph: "awake", label: "Awake", on: Flags.keepAwake }
                    ]

                    delegate: Rectangle {
                        required property var modelData

                        width: (parent.width - 6 * pill.s) / 2
                        height: 30 * pill.s
                        radius: 9 * pill.s
                        color: modelData.on
                            ? Qt.alpha(Theme.vermLit, toggleArea.containsMouse ? 0.26 : 0.16)
                            : (toggleArea.containsMouse ? Qt.alpha(Theme.cream, 0.12) : pill.waybarChipBg)

                        Row {
                            anchors.centerIn: parent
                            spacing: 6 * pill.s
                            GlyphIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 13 * pill.s
                                height: 13 * pill.s
                                name: modelData.glyph
                                color: modelData.on ? Theme.vermLit : Theme.iconDim
                                stroke: 1.7
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.label
                                color: modelData.on ? Theme.cream : Theme.iconDim
                                font.family: Theme.font
                                font.pixelSize: 10 * pill.s
                            }
                        }

                        MouseArea {
                            id: toggleArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.key === "wifi")
                                    pill.requestWaybarSurface("wifi", null, "center");
                                else if (modelData.key === "bt")
                                    pill.requestWaybarSurface("bt", null, "center");
                                else if (modelData.key === "dnd")
                                    Flags.dnd = !Flags.dnd;
                                else if (modelData.key === "awake")
                                    Flags.keepAwake = !Flags.keepAwake;
                            }
                        }
                    }
                }
            }

            Text {
                text: "SURFACES"
                color: Theme.dim
                font.family: Theme.fontMono
                font.pixelSize: 8 * pill.s
                font.letterSpacing: 1.3 * pill.s
            }
            Flow {
                width: parent.width
                spacing: 6 * pill.s

                Repeater {
                    model: waybarDrawer.shortcuts

                    delegate: Rectangle {
                        required property var modelData

                        visible: modelData.on
                        width: (parent.width - 18 * pill.s) / 4
                        height: 50 * pill.s
                        radius: 10 * pill.s
                        color: tileArea.containsMouse ? Qt.alpha(Theme.cream, 0.12) : "transparent"

                        Column {
                            anchors.centerIn: parent
                            spacing: 4 * pill.s
                            GlyphIcon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 17 * pill.s
                                height: 17 * pill.s
                                name: modelData.glyph
                                color: tileArea.containsMouse ? Theme.cream : Theme.iconDim
                                stroke: 1.7
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.label
                                color: tileArea.containsMouse ? Theme.cream : Theme.dim
                                font.family: Theme.font
                                font.pixelSize: 8.5 * pill.s
                            }
                        }

                        MouseArea {
                            id: tileArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pill.requestWaybarSurface(modelData.name, null, "center")
                        }
                    }
                }
            }
        }
    }

    /**
     * Morphing surfaces, one tail-unloaded Loader each (see surfaceItem). Eager,
     * they dominated startup and per-monitor RAM; now a surface is built
     * synchronously on its first open, kept for one private tiered countdown
     * after it stops being open, then dropped — so nothing is retained for surfaces
     * the user never opens, and closed ones don't linger past their own tail. Each
     * loader fills the host so the PillSurface inside anchors exactly as it did as a
     * direct child.
     *
     * In normal modes the host fills the pill, so the behaviour is unchanged. In
     * waybar mode the bar stays at rest and the host becomes the detached card
     * under the module that opened the surface, with its own flat backdrop.
     *
     * Waybar has no pill morph to hide a surface handoff, so each loader hides
     * itself the moment another surface is opening: otherwise the outgoing
     * surface stays anchored at the incoming card's geometry and cross-fades
     * over it. The opacity is instant (no Behavior), and a close (surface "")
     * leaves it, so the whole card can still fade out.
     */
    Item {
        id: surfaceHost
        x: pill.waybar && pill.waybarPopupName ? pill.waybarPopupX : 0
        y: pill.waybar && pill.waybarPopupName ? pill.waybarPopupY : 0
        width: pill.waybar && pill.waybarPopupName ? pill.waybarPopupW : pill.width
        height: pill.waybar && pill.waybarPopupName ? pill.waybarPopupH : pill.height

        /**
         * Waybar's card has no pill morph to ride, so it earns its own entrance:
         * a fade and a short drop-in. The geometry is latched (see
         * `waybarPopupName`) so a closing card fades where it stands. Normal
         * modes stay at rest here and let the pill body morph do the work.
         */
        opacity: pill.waybar ? (pill.surfaceOpen ? 1 : 0) : 1
        Behavior on opacity { NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.cardEase } }
        transformOrigin: Item.Top
        scale: pill.waybar ? (pill.surfaceOpen ? 1 : 0.97) : 1
        Behavior on scale { NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.cardEase } }
        /** The drop-in itself: sink from just under the bar. Bounce overshoots, Float eases in-out, Snap lands hard. */
        transform: Translate {
            y: pill.waybar ? (pill.surfaceOpen ? 0 : -10 * pill.s) : 0
            Behavior on y { NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.cardEase } }
        }

        Rectangle {
            anchors.fill: parent
            visible: pill.waybar
            radius: 16 * pill.s
            color: pill.waybarPanel
            border.width: 1
            border.color: Theme.hairSoft
        }
    }

    Loader {
        id: ldMixer
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: Mixer {
            s: pill.s
            open: pill.mixerOpen
            morphCloseness: pill.morphCloseness
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldSound
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: SoundSurface {
            s: pill.s
            open: pill.soundOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldCalendar
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: Calendar {
            s: pill.s
            open: pill.calendarOpen
            morphCloseness: pill.morphCloseness
        }
    }

    Loader {
        id: ldWeather
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: WeatherSurface {
            s: pill.s
            open: pill.weatherOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldLauncher
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: Launcher {
            s: pill.s
            open: pill.launcherOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldClip
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: Clipboard {
            s: pill.s
            open: pill.clipboardOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldFileTray
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: FileTraySurface {
            s: pill.s
            open: pill.fileTrayOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldEmoji
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: Emoji {
            s: pill.s
            open: pill.emojiOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldScratch
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: Scratchpad {
            s: pill.s
            open: pill.scratchOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldWall
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: Wallpaper {
            s: pill.s
            open: pill.wallpaperOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldPower
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: Power {
            s: pill.s
            open: pill.powerOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldMedia
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
sourceComponent: Media {
            s: pill.s
            open: pill.mediaOpen
            morphCloseness: pill.morphCloseness
            topFlat: (pill.mode === "game" || pill.stripBar || pill.waybar) ? 1 : 0
            pinned: pill.pinned
            onRequestClose: pill.requestClose()
            onRequestExpand: {
                pill.requestClose();
                pill.hoverLatch = true;
                pill.expandLatch = true;
            }
        }
    }

    Loader {
        id: ldTimer
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: TimerSurface {
            s: pill.s
            open: pill.timerOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldUtilities
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: Utilities {
            s: pill.s
            screenName: pill.screenName
            open: pill.utilitiesOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldLink
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: Link {
            s: pill.s
            open: pill.linkOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldWifi
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: WifiSurface {
            s: pill.s
            screenName: pill.screenName
            open: pill.wifiOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldBt
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: BtSurface {
            s: pill.s
            open: pill.btOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldBattery
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: BatterySurface {
            s: pill.s
            open: pill.batteryOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldRecorder
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: Recorder {
            s: pill.s
            screenName: pill.screenName
            open: pill.recorderOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldSysmon
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: SysmonSurface {
            s: pill.s
            open: pill.sysmonOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
        }
    }

    Loader {
        id: ldAppearance
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: Appearance {
            s: pill.s * pill.settingsScale
            open: pill.appearanceOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldAppcat
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: AppearanceSub {
            s: pill.s * pill.settingsScale
            open: pill.appcatOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldDisplay
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: DisplaySurface {
            s: pill.s * pill.settingsScale
            open: pill.displayOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldModules
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: ModulesSurface {
            s: pill.s * pill.settingsScale
            open: pill.modulesOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldTheme
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: ThemeSurface {
            s: pill.s * pill.settingsScale
            open: pill.themeOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldAccent
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: AccentSurface {
            s: pill.s * pill.settingsScale
            open: pill.accentOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldGlass
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: GlassSurface {
            s: pill.s * pill.settingsScale
            open: pill.glassOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldFontcolor
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: FontColorSurface {
            s: pill.s * pill.settingsScale
            open: pill.fontColorOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldInterface
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: InterfaceSurface {
            s: pill.s * pill.settingsScale
            open: pill.interfaceOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldRightClick
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: RightClickSurface {
            s: pill.s * pill.settingsScale
            open: pill.rightClickOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldFontpicker
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: FontPicker {
            s: pill.s * pill.settingsScale
            open: pill.fontpickerOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldStyles
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: SurfaceStyles {
            s: pill.s * pill.settingsScale
            open: pill.surfacestylesOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldProfile
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: Profile {
            s: pill.s * pill.settingsScale
            open: pill.profileOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldUpdate
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: UpdateSurface {
            s: pill.s * pill.settingsScale
            open: pill.updateOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    Loader {
        id: ldLock
        parent: surfaceHost
        active: false
        anchors.fill: parent
        /* Hide the outgoing surface on a waybar handoff (see surfaceHost). */
        opacity: (pill.waybar && pill.surface.length > 0 && item && !item.open) ? 0 : 1
        sourceComponent: LockSettings {
            s: pill.s * pill.settingsScale
            open: pill.lockSettingsOpen
            morphCloseness: pill.morphCloseness
            onRequestClose: pill.requestClose()
            onRequestSurface: (name) => pill.requestSurface(name)
        }
    }

    /**
     * OSD state controller only. The visible OSD now lives in its own
     * decoupled popup (surfaces/OsdPopup.qml); this instance stays hidden and
     * just feeds the game-mode volume chip and toast-retire logic.
     */
    Osd {
        id: osd
        s: pill.s
        screenName: pill.screenName
        suppressed: pill.surfaceOpen || pill.held
        expanded: pill.expanded
        workspaceFlash: !pill.waybar
        visible: false
        enabled: false
    }

    /**
     * Toasts keep the bar at rest in waybar mode and become a centred card below
     * it, mako/swaync style. Normal modes still fill the morphed pill, exactly as
     * before.
     */
    Item {
        id: toastHost
        readonly property bool shown: pill.toastShown

        /** Waybar fades the whole card; normal modes let the loader fade and the pill morph. */
        visible: pill.waybar ? opacity > 0.01 : shown
        opacity: pill.waybar ? (shown ? 1 : 0) : 1
        x: pill.toastX
        y: pill.toastY
        width: pill.toastCardW
        height: pill.toastCardH

        Behavior on opacity { NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.cardEase } }

        /** Follow the bar's own slide when auto-hide pulls it off the top. */
        Behavior on y {
            NumberAnimation {
                duration: Motion.pillMorph
                easing.type: Motion.pillEase
                easing.bezierCurve: Motion.morphCurve
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: pill.waybar
            radius: 16 * pill.s
            color: pill.waybarPanel
            border.width: 1
            border.color: Theme.hairSoft
        }
    }

    Loader {
        id: toastLoader
        parent: toastHost
        active: pill.toastActive
        anchors.fill: parent
        anchors.topMargin: 12 * pill.s
        anchors.leftMargin: 16 * pill.s
        anchors.rightMargin: 16 * pill.s
        anchors.bottomMargin: 12 * pill.s
        enabled: pill.toastShown
        opacity: pill.toastShown ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity {
            NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.cardEase }
        }

        sourceComponent: Item {
            implicitHeight: toastContent.implicitHeight

            Toast {
                id: toastContent
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                s: pill.s
                live: pill.toastShown
                notif: Notifs.popups.length > 0 ? Notifs.popups[Notifs.popups.length - 1] : null
            }

            Text {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                visible: Notifs.popups.length > 1
                text: "+" + (Notifs.popups.length - 1)
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: 9 * pill.s
                font.weight: Font.DemiBold
            }
        }
    }

    /**
     * Standalone quick-record source chooser. Driven by the SUPER+D keybind with
     * no recorder surface open: it grows the pill on the focused monitor only
     * (mode "quickChoose") and offers the same Screen and Window / Region picks as
     * the surface. Screen with one monitor resolves at once; several monitors flip
     * to the inline sub-choice. A pick fires ScreenRec.prepareScreen / prepareWindow
     * → targetReady → the central countdown, then closes.
     */
    Item {
        id: quickChooser
        anchors.fill: parent
        anchors.margins: 6 * pill.s
        enabled: pill.mode === "quickChoose"
        opacity: pill.mode === "quickChoose" ? Math.pow(pill.morphCloseness, 1.3) : 0
        visible: opacity > 0.01
        Behavior on opacity {
            NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.easeStandard }
        }

        Row {
            id: quickSources
            anchors.fill: parent
            visible: !ScreenRec.quickScreenChoosing
            spacing: 6 * pill.s

            Repeater {
                model: [
                    { kind: "screen", label: "Screen", glyph: "monitor" },
                    { kind: "window", label: "Window / Region", glyph: "video" }
                ]

                Rectangle {
                    id: qSrcTile
                    required property var modelData
                    width: (quickSources.width - 6 * pill.s) / 2
                    height: parent.height
                    radius: 11 * pill.s
                    color: qSrcArea.containsMouse ? Qt.alpha(Theme.vermLit, 0.16) : Theme.tileBg
                    border.width: 1
                    border.color: qSrcArea.containsMouse ? Qt.alpha(Theme.vermLit, 0.5) : Theme.border
                    Behavior on color { ColorAnimation { duration: Motion.pillFast } }

                    Row {
                        anchors.centerIn: parent
                        spacing: 8 * pill.s

                        GlyphIcon {
                            width: 16 * pill.s
                            height: 16 * pill.s
                            name: qSrcTile.modelData.glyph
                            color: qSrcArea.containsMouse ? Theme.vermLit : Theme.iconDim
                            stroke: 1.7
                        }
                        Text {
                            height: 16 * pill.s
                            verticalAlignment: Text.AlignVCenter
                            text: qSrcTile.modelData.label
                            color: qSrcArea.containsMouse ? Theme.cream : Theme.subtle
                            font.family: Theme.font
                            font.pixelSize: 11 * pill.s
                            font.weight: Font.Bold
                        }
                    }

                    MouseArea {
                        id: qSrcArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.quickChooseSource(qSrcTile.modelData.kind)
                    }
                }
            }
        }

        ListView {
            id: quickScreens
            anchors.fill: parent
            anchors.rightMargin: 22 * pill.s
            visible: ScreenRec.quickScreenChoosing
            orientation: ListView.Horizontal
            spacing: 6 * pill.s
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: ScreenRec.monitors

            delegate: Rectangle {
                id: qMonTile
                required property var modelData
                width: 152 * pill.s
                height: quickScreens.height
                radius: 11 * pill.s
                color: qMonArea.containsMouse ? Qt.alpha(Theme.vermLit, 0.16) : Theme.tileBg
                border.width: 1
                border.color: qMonArea.containsMouse ? Qt.alpha(Theme.vermLit, 0.5) : Theme.border
                Behavior on color { ColorAnimation { duration: Motion.pillFast } }

                Column {
                    anchors.centerIn: parent
                    spacing: 2 * pill.s

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: qMonTile.modelData.name
                        color: Theme.cream
                        font.family: Theme.font
                        font.pixelSize: 11.5 * pill.s
                        font.weight: Font.Bold
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: qMonTile.modelData.w + " × " + qMonTile.modelData.h
                        color: Theme.subtle
                        font.family: Theme.font
                        font.pixelSize: 9.5 * pill.s
                        font.features: { "tnum": 1 }
                    }
                }

                MouseArea {
                    id: qMonArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pill.quickPickMonitor(qMonTile.modelData.name)
                }
            }
        }

        WheelScroller {
            flick: quickScreens
            s: pill.s
            anchors.fill: quickScreens
            visible: ScreenRec.quickScreenChoosing
        }

        GlyphIcon {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 5 * pill.s
            visible: ScreenRec.quickScreenChoosing
            width: 12 * pill.s
            height: 12 * pill.s
            name: "chevron-left"
            color: qBackArea.containsMouse ? Theme.cream : Theme.faint
            stroke: 2

            MouseArea {
                id: qBackArea
                anchors.fill: parent
                anchors.margins: -7 * pill.s
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ScreenRec.quickScreenChoosing = false
            }
        }
    }

    /**
     * Standalone pre-roll countdown toast. Shown at the pill top on the focused
     * monitor when the central countdown runs and the recorder surface is closed
     * (mode "quickCount"): a big flame-glow numeral over a small "GET READY" label.
     * Tapping cancels. The surface's own in-bar countdown covers the surface case.
     */
    Item {
        id: quickCount
        anchors.fill: parent
        enabled: pill.mode === "quickCount"
        opacity: pill.mode === "quickCount" ? Math.pow(pill.morphCloseness, 1.3) : 0
        visible: opacity > 0.01
        Behavior on opacity {
            NumberAnimation { duration: Motion.pillStandard; easing.type: Motion.easeStandard }
        }

        Column {
            anchors.centerIn: parent
            spacing: 1 * pill.s

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: ScreenRec.countdown
                color: Theme.flameGlow
                font.family: Theme.font
                font.pixelSize: 28 * pill.s
                font.weight: Font.ExtraBold
                font.features: { "tnum": 1 }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "GET READY"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: 8.5 * pill.s
                font.weight: Font.Bold
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 1.6 * pill.s
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: ScreenRec.cancel()
        }
    }

}
