import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    property alias dnd: adapter.dnd
    property alias keepAwake: adapter.keepAwake
    property alias time12h: adapter.time12h
    property alias clockSeconds: adapter.clockSeconds
    property alias mainDisplay: adapter.mainDisplay
    property alias expandTo: adapter.expandTo
    property alias showGlyphs: adapter.showGlyphs
    property alias clockIcon: adapter.clockIcon
    property alias paletteMode: adapter.paletteMode
    property alias wallpaperDir: adapter.wallpaperDir
    property alias wallpaperFit: adapter.wallpaperFit
    property alias wallpaperFps: adapter.wallpaperFps
    property alias wallpaperTransition: adapter.wallpaperTransition
    property alias uiScale: adapter.uiScale
    property alias dockUiScale: adapter.dockUiScale
    property alias reduceMotion: adapter.reduceMotion
    property alias manualHue: adapter.manualHue
    property alias manualDark: adapter.manualDark
    property alias manualSat: adapter.manualSat
    property alias dockManualHue: adapter.dockManualHue
    property alias dockManualSat: adapter.dockManualSat
    property alias dockManualDark: adapter.dockManualDark
    property alias accentOverride: adapter.accentOverride
    property alias textOverride: adapter.textOverride
    property alias uiFont: adapter.uiFont
    property alias pillOpacity: adapter.pillOpacity
    property alias glass: adapter.glass
    property alias glassText: adapter.glassText
    property alias motionStyle: adapter.motionStyle
    property alias autoHide: adapter.autoHide
    property alias dockEnabled: adapter.dockEnabled
    property alias dockAutoHide: adapter.dockAutoHide
    property alias dockTheme: adapter.dockTheme
    property alias dockStyle: adapter.dockStyle
    property alias dockMotionStyle: adapter.dockMotionStyle
    property alias dockMinimal: adapter.dockMinimal
    property alias topGap: adapter.topGap
    property alias appGap: adapter.appGap
    property alias dockGap: adapter.dockGap
    property alias oled: adapter.oled
    property alias dockOled: adapter.dockOled
    property alias recordCountdown: adapter.recordCountdown
    property alias recordDir: adapter.recordDir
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
    property alias styleWaybar: adapter.styleWaybar

    property alias cycleSlot4: adapter.cycleSlot4
    property alias cycleSlot5: adapter.cycleSlot5

    property alias pillShowSysmon: adapter.pillShowSysmon
    property alias pillShowRecorder: adapter.pillShowRecorder
    property alias pillShowWallpaper: adapter.pillShowWallpaper
    property alias pillShowScratch: adapter.pillShowScratch
    property alias pillShowLauncher: adapter.pillShowLauncher
    property alias pillShowEmoji: adapter.pillShowEmoji
    property alias pillShowPower: adapter.pillShowPower
    property alias pillShowTimer: adapter.pillShowTimer
    property alias pillShowFileTray: adapter.pillShowFileTray

        property alias lockShowAvatar: adapter.lockShowAvatar
        property alias lockShowWifi: adapter.lockShowWifi
        property alias lockShowBattery: adapter.lockShowBattery

        property alias lockBlur: adapter.lockBlur
        property alias lockBackground: adapter.lockBackground
        property alias lockMethod: adapter.lockMethod
        property alias lockAvatarPath: adapter.lockAvatarPath
        property alias lockWallpaperPath: adapter.lockWallpaperPath
        property alias lockShowMedia: adapter.lockShowMedia
        property alias lockFingerprint: adapter.lockFingerprint
        property alias lockFace: adapter.lockFace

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
            property string mainDisplay: "minimal"
            property string expandTo: "pill"
            property bool showGlyphs: true
            property bool clockIcon: true
            property string paletteMode: "static"
            property string wallpaperDir: ""
            property string wallpaperFit: "crop"
            property int wallpaperFps: 60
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
            property string accentOverride: ""
            property string textOverride: ""
            property string uiFont: ""
            property real pillOpacity: 1
            property bool glass: true
            property real glassText: 0
            property string motionStyle: "standard"
            property bool autoHide: true
            property bool dockEnabled: true
            property bool dockAutoHide: true
            property string dockTheme: "dark"
            property string dockStyle: "transparent"
            property string dockMotionStyle: "standard"
            property bool dockMinimal: false
            property real topGap: 1
            property real appGap: 1
            property real dockGap: 1
            property bool oled: false
            property bool dockOled: false
            property int recordCountdown: 5
            property string recordDir: ""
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
            property bool memorySaver: true
            property real unloadSec: 30
            property string cycleSlot4: ""
            property string cycleSlot5: ""
            property bool pillShowSysmon: true
            property bool pillShowRecorder: true
            property bool pillShowWallpaper: true
            property bool pillShowScratch: true
            property bool pillShowLauncher: true
            property bool pillShowEmoji: true
            property bool pillShowPower: true
            property bool pillShowTimer: true
            property bool pillShowFileTray: true
            property bool lockShowAvatar: true
            property bool lockShowWifi: true
            property bool lockShowBattery: true
            property bool lockShowMedia: true
            property bool lockFingerprint: true
            property bool lockFace: true
            property int lockBlur: 64
            property string lockBackground: "capture"
            property string lockMethod: "hyprlock"
            property string lockAvatarPath: ""
            property string lockWallpaperPath: ""

        }
    }

}
