import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

/**
 * Shared session flags persisted to a small JSON file and watched for external
 * change, so every Pill daemon (pill, lock) reads and writes the same
 * Do-Not-Disturb and Keep-Awake state live without a second notification server
 * or idle inhibitor. Toggling in one surface updates the others on the next file
 * event, and the state survives a daemon restart.
 */
Singleton {
    id: root

    property alias dnd: adapter.dnd
    property alias keepAwake: adapter.keepAwake
    property alias time12h: adapter.time12h
    property alias clockSeconds: adapter.clockSeconds
    property alias mainDisplay: adapter.mainDisplay
    property alias expandTo: adapter.expandTo
    property alias showGlyphs: adapter.showGlyphs
    //* Resting pill's clock icon, left of the time. Only drawn when showGlyphs is off — the two are alternatives in the same slot, \u6642 or a clock face.
    property alias clockIcon: adapter.clockIcon
    property alias paletteMode: adapter.paletteMode
    property alias wallpaperDir: adapter.wallpaperDir
    property alias wallpaperFit: adapter.wallpaperFit
    property alias wallpaperFps: adapter.wallpaperFps
    property alias wallpaperTransition: adapter.wallpaperTransition
    property alias uiScale: adapter.uiScale
    //* The dock's own UI scale, independent of the pill's `uiScale`.
    property alias dockUiScale: adapter.dockUiScale
    property alias reduceMotion: adapter.reduceMotion
    property alias manualHue: adapter.manualHue
    property alias manualDark: adapter.manualDark
    property alias manualSat: adapter.manualSat
    //* The dock's own manual hue — fully independent of the pill's manual flags.
    property alias dockManualHue: adapter.dockManualHue
    property alias dockManualSat: adapter.dockManualSat
    property alias dockManualDark: adapter.dockManualDark
    //* Accent override: a "#rrggbb" hex that wins over the Light/Dark default, the
    //* wallpaper accent and the manual hue for every warm token. Empty follows the scheme.
    property alias accentOverride: adapter.accentOverride
    //* Text override: a "#rrggbb" hex that recolours the primary text family (cream/bright
    //* on the pill, the dock's title copy) across the shell and the dock. Empty follows the scheme.
    property alias textOverride: adapter.textOverride
    property alias uiFont: adapter.uiFont
    property alias pillOpacity: adapter.pillOpacity
    property alias glass: adapter.glass
    //* Text-visibility boost when transparency mode is on: 0 (off) to 1 (strong) — lifts the readability veil behind copy so pale text keeps contrast on bright wallpapers.
    property alias glassText: adapter.glassText
    //* Pill animation feel: "standard"/"snap"/"float"/"bounce" — rescales the pill's own motion tokens.
    property alias motionStyle: adapter.motionStyle
    property alias autoHide: adapter.autoHide
    //* Bottom dock: macOS-style pinned + running app bar on every monitor.
    property alias dockEnabled: adapter.dockEnabled
    //* Dock hides below the screen edge and slides back up on bottom-edge hover; off keeps it reserved and always visible.
    property alias dockAutoHide: adapter.dockAutoHide
    //* Dock palette theme, mirroring the pill's: "light"/"dark"/"dynamic"/"manual" — the dock resolves its own palette, independent of the pill's.
    property alias dockTheme: adapter.dockTheme
    //* Dock pane depth: "transparent" lets the desktop glow through, "solid" paints the pane opaque.
    property alias dockStyle: adapter.dockStyle
    //* Dock animation feel: "standard"/"snap"/"float"/"bounce" — independent of the pill's.
    property alias dockMotionStyle: adapter.dockMotionStyle
    //* Minimal dock: icon-only chips with the small active dot, no inline title label.
    property alias dockMinimal: adapter.dockMinimal
    property alias topGap: adapter.topGap
    property alias appGap: adapter.appGap
    //* Dock-to-window air as a fraction of the shipped 12px. 0 tucks the windows flush under the dock.
    property alias dockGap: adapter.dockGap
    //* Pure-black pill surfaces: an override layered over whichever theme is active.
    property alias oled: adapter.oled
    //* Pure-black dock surfaces: the dock's own OLED toggle, independent of the pill's.
    property alias dockOled: adapter.dockOled
    property alias recordCountdown: adapter.recordCountdown
    property alias recordDir: adapter.recordDir
    //* Screenshot folder. Empty follows xdg-user-dir PICTURES/Screenshots.
    property alias shotDir: adapter.shotDir
    property alias recordFps: adapter.recordFps
    property alias recordQuality: adapter.recordQuality
    property alias recordCursor: adapter.recordCursor
    property alias recordMic: adapter.recordMic
    property alias recordDesktop: adapter.recordDesktop
    property alias recordClearedBefore: adapter.recordClearedBefore
    property alias weatherCity: adapter.weatherCity
    property alias musicViz: adapter.musicViz
    property alias gameMode: adapter.gameMode
    //* Game mode's snapshot slot per flag it disturbs. The first three are
    //* load-bearing: GameMode.enter() writes them and leave() reads them back, so
    //* dropping one does not throw -- the desktop just stays quiet after a game
    //* because the pre-game value was never restored. They look identical to
    //* gamePrevProfile below, which a pass that prunes "unused flags" could take
    //* for dead, so it is one line away from taking the block with it. Prune per
    //* flag, never as a group. gamePrevProfile holds the power profile (as a
    //* string-encoded PowerProfile value) that game mode replaced with
    //* Performance; "" means game mode did not change it.
    property alias gamePrevDnd: adapter.gamePrevDnd
    property alias gamePrevViz: adapter.gamePrevViz
    property alias gamePrevAwake: adapter.gamePrevAwake
    property alias gamePrevProfile: adapter.gamePrevProfile
    property alias nightLightMode: adapter.nightLightMode
    property alias nightLightTemp: adapter.nightLightTemp
    property alias nightLightOnMin: adapter.nightLightOnMin
    property alias nightLightOffMin: adapter.nightLightOffMin
    property alias memorySaver: adapter.memorySaver
    property alias unloadSec: adapter.unloadSec
    property alias styleMedia: adapter.styleMedia
    property alias styleMixer: adapter.styleMixer
    property alias styleSysmon: adapter.styleSysmon
    property alias styleScratch: adapter.styleScratch
    property alias styleLock: adapter.styleLock
    //* Chrome variant for the "waybar" display: "flat" (edge-to-edge slab),
    //* "rail" (two edge notches with the clock floating between), "islands" (no
    //* slab, three floating group islands), "capsule" (one content-hugging centred
    //* island) or "minimal" (modules over the wallpaper, no chrome). Only shown
    //* while
    //* waybar is selected.
    property alias styleWaybar: adapter.styleWaybar

    //* Right-click walk: the bar opens the collapsed pill, the media surface
    //* and the timer as its three fixed stops, then these two, wrapping back to
    //* the pill. An empty slot drops its stop from the walk instead of stalling
    //* it, so both blank leaves right-click as pill <-> media <-> timer.
    property alias cycleSlot4: adapter.cycleSlot4
    property alias cycleSlot5: adapter.cycleSlot5

    //* Expanded-pill modules: each hides one optional item from the hover row.
    //* Everything core — workspaces, the wifi/bluetooth/battery cluster, the
    //* clock, weather, notifications, mixer and clipboard — always draws. The
    //* Appearance cog is deliberately not here: it is the only way into
    //* settings, so a switch that hides it would hide the switch itself.
    property alias pillShowSysmon: adapter.pillShowSysmon
    property alias pillShowRecorder: adapter.pillShowRecorder
    property alias pillShowWallpaper: adapter.pillShowWallpaper
    property alias pillShowScratch: adapter.pillShowScratch
    property alias pillShowLauncher: adapter.pillShowLauncher
    property alias pillShowEmoji: adapter.pillShowEmoji
    property alias pillShowPower: adapter.pillShowPower
    property alias pillShowTimer: adapter.pillShowTimer
    property alias pillShowUtilities: adapter.pillShowUtilities
    //* File tray icon in the hover row: files kept by reference, dragged out into apps.
    property alias pillShowFileTray: adapter.pillShowFileTray

        //* Session lock: show the avatar above the username on lockscreen/LockSurface.qml.
        property alias lockShowAvatar: adapter.lockShowAvatar
        //* Session lock: show the wifi indicator on lockscreen/LockSurface.qml.
        property alias lockShowWifi: adapter.lockShowWifi
        //* Session lock: show the battery indicator on lockscreen/LockSurface.qml.
        property alias lockShowBattery: adapter.lockShowBattery

        //* Session lock: how hard the captured desktop is blurred behind the lock.
        property alias lockBlur: adapter.lockBlur
        //* Session lock: "capture" grim-captures the desktop at lock time and blurs it, "wallpaper" uses the live wallpaper, "solid" paints an opaque backdrop.
        property alias lockBackground: adapter.lockBackground
        //* Which lock to take: "hyprlock" on Hyprland, "swaylock" on niri, or "quickshell" for the built-in lockscreen. scripts/lock.sh applies the compositor-supported choice.
        property alias lockMethod: adapter.lockMethod
        //* Path to the avatar image shown on the lockscreen. Empty = none, and the lock draws a person glyph.
        property alias lockAvatarPath: adapter.lockAvatarPath
        property alias lockShowMedia: adapter.lockShowMedia

    FileView {
        id: file

        path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/ukishima/flags.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound)
                writeAdapter();

        }

        JsonAdapter {
            id: adapter

            property bool dnd: false
            property bool keepAwake: false
            property bool time12h: false
            property bool clockSeconds: false
            //* Collapsed-pill face: "minimal" (glyph + time), "classic" (date + time), "system" (weekday, time, workspace, layout, battery), "status" (workspace bars, time, wifi bars, battery icon), "strip" (compact top-centre notch) or "waybar" (edge-to-edge top bar: workspaces + load left, clock centre, audio/radios/battery/inbox right, chevron to expand).
            property string mainDisplay: "minimal"
            //* What the media card's Expand control opens: "media" keeps the surface as the main screen, "pill" swaps to the expanded pill. With auto-hide off, "media" also makes hovering the resting pill grow into the player.
            property string expandTo: "pill"
            property bool showGlyphs: true
            //* Resting pill's clock icon, left of the time. Only drawn when showGlyphs is off — the two are alternatives in the same slot, \u6642 or a clock face.
            property bool clockIcon: true
            property string paletteMode: "static"
            //* Explicit wallpaper folder override. Empty means autodetect: the dir wallpaper.sh last resolved (ukishima/wallpaper-dir state file), then ~/Pictures/Wallpapers. Lives in user state so an in-app update never clobbers a custom folder.
            property string wallpaperDir: ""
            //* Still/video wallpaper scaling: awww --resize "no" (center), "crop" (cover), "fit" (contain) or "stretch", driving the strip's Cover/Contain/Stretch/Center control.
            property string wallpaperFit: "crop"
            //* Live wallpaper playback FPS: 15/24/30/60 fps for mpvpaper video wallpapers.
            property int wallpaperFps: 60
            //* awww transition used when a wallpaper is applied: none/simple/fade/
            // left/right/top/bottom/wipe/wave/grow/center/outer/random. Defaults
            // to wave at awww's normal speed.
            property string wallpaperTransition: "wave"
            property real uiScale: 1
            property real dockUiScale: 1
            property bool reduceMotion: false
            property int manualHue: 30
            property bool manualDark: true
            property real manualSat: 0.5
            property int dockManualHue: 30
            property bool dockManualDark: true
            property real dockManualSat: 0.5
            //* Accent override: a "#rrggbb" hex that wins over the Light/Dark default, the
            //* wallpaper accent and the manual hue for every warm token. Empty follows the scheme.
            property string accentOverride: ""
            //* Text override: a "#rrggbb" hex that recolours the primary text family
            //* (cream/bright on the pill, the dock's title copy). Empty follows the scheme.
            property string textOverride: ""
            property string uiFont: ""
            property real pillOpacity: 1
            //* Transparency mode: translucent tinted slab over the desktop. Off restores the exact legacy flat gradient.
            property bool glass: true
            //* Text-visibility boost when glass is on (0..1): lifts the readability veil behind copy so text keeps contrast on bright wallpapers. Persisted in the settings file like every other flag.
            property real glassText: 0
            //* Pill animation feel: "standard"/"snap"/"float"/"bounce".
            property string motionStyle: "standard"
            property bool autoHide: true
            //* Bottom dock: macOS-style pinned + running app bar on every monitor.
            property bool dockEnabled: true
            //* Dock hides below the screen edge and slides back up on bottom-edge hover; off keeps it reserved and always visible.
            property bool dockAutoHide: true
            //* Dock palette theme, mirroring the pill's: "light"/"dark"/"dynamic"/"manual".
            property string dockTheme: "dark"
            //* Dock pane depth: "transparent" lets the desktop glow through, "solid" paints the pane opaque.
            property string dockStyle: "transparent"
            //* Dock animation feel: "standard"/"snap"/"float"/"bounce".
            property string dockMotionStyle: "standard"
            //* Minimal dock: icon-only chips with the small active dot, no inline title label.
            property bool dockMinimal: false
            //* Top margin as a fraction of the shipped 8px. 0 sits the pill flush to the screen edge.
            property real topGap: 1
            //* Pill-to-window band as a fraction of the shipped 12px. 0 tucks the windows flush under the pill.
            property real appGap: 1
            //* Dock-to-window air as a fraction of the shipped 12px. 0 tucks the windows flush under the dock.
            property real dockGap: 1
            //* Pure-black pill surfaces: an override layered over whichever theme is active.
            property bool oled: false
            //* Pure-black dock surfaces: the dock's own OLED toggle, independent of the pill's.
            property bool dockOled: false
            property int recordCountdown: 5
            property string recordDir: ""
            //* Screenshot folder override; empty means the XDG pictures dir plus /Screenshots.
            property string shotDir: ""
            property int recordFps: 60
            property string recordQuality: "high"
            property bool recordCursor: true
            property bool recordMic: true
            property bool recordDesktop: true
            property real recordClearedBefore: 0
            property string weatherCity: ""
            property bool musicViz: true
            property bool gameMode: false
            property bool gamePrevDnd: false
            property bool gamePrevViz: true
            property bool gamePrevAwake: false
            property string gamePrevProfile: ""
            property string nightLightMode: "off"
            property int nightLightTemp: 4000
            property int nightLightOnMin: 1260
            property int nightLightOffMin: 450
            property string styleMedia: "default"
            property string styleMixer: "default"
            property string styleSysmon: "default"
            property string styleScratch: "default"
            property string styleLock: "default"
            property string styleWaybar: "flat"
            //* Drop closed surfaces after their own idle tier instead of holding them in RAM all session.
            property bool memorySaver: true
            //* Wallpaper-tier idle in seconds when memorySaver is on; the other tiers scale off it.
            property real unloadSec: 30
            //* Right-click stops 4 and 5, by surface name; "" drops the stop.
            property string cycleSlot4: ""
            property string cycleSlot5: ""
            //* Expanded-pill modules (see Flags above). All true on a fresh install,
            //* so nothing leaves the bar until asked.
            property bool pillShowSysmon: true
            property bool pillShowRecorder: true
            property bool pillShowWallpaper: true
            property bool pillShowScratch: true
            property bool pillShowLauncher: true
            property bool pillShowEmoji: true
            property bool pillShowPower: true
            property bool pillShowTimer: true
            property bool pillShowUtilities: true
            property bool pillShowFileTray: true
            //* Session lock: show the avatar above the username on lockscreen/LockSurface.qml.
            property bool lockShowAvatar: true
            //* Session lock: show the wifi indicator on lockscreen/LockSurface.qml.
            property bool lockShowWifi: true
            //* Session lock: show the battery indicator on lockscreen/LockSurface.qml.
            property bool lockShowBattery: true
            //* Session lock: show the media player card under the clock on lockscreen/LockSurface.qml.
            property bool lockShowMedia: true
            //* Session lock: how hard the captured desktop is blurred behind the lock.
            property int lockBlur: 64
            //* Session lock: "capture" grim-captures the desktop at lock time and blurs it, "wallpaper" uses the live wallpaper, "solid" paints an opaque backdrop.
            property string lockBackground: "capture"
            //* Which lock to take: "hyprlock" on Hyprland, "swaylock" on niri, or "quickshell" for the built-in lockscreen. scripts/lock.sh applies the compositor-supported choice.
            property string lockMethod: "hyprlock"
            //* Path to the avatar image shown on the lockscreen. Empty = none, and the lock draws a person glyph.
            property string lockAvatarPath: ""

        }
    }

}
