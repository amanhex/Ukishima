import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property bool active: false

    readonly property string mode: flags.paletteMode === "static" ? "dark" : flags.paletteMode
    readonly property bool oled: flags.oled && mode === "dark"
    readonly property bool dynamic: mode === "dynamic"
    readonly property bool manual: mode === "manual"
    readonly property bool light: mode === "light"

    readonly property var manualPal: buildPalette(flags.manualHue, flags.manualSat, flags.manualDark)
    readonly property string customHex: flags.accentOverride
    readonly property string customTextHex: flags.textOverride
    readonly property bool customAccent: customHex.length > 0
    readonly property bool customText: customTextHex.length > 0

    readonly property color accent: customAccent ? customHex
        : (manual ? manualPal.primary
        : (dynamic ? colors.primary
        : (light ? "#b0491f" : "#ff9a64")))
    readonly property color accentBright: customAccent ? Qt.lighter(accent, 1.2)
        : (manual ? manualPal.on_primary_container
        : (dynamic ? colors.on_primary_container
        : (light ? "#b95a2c" : "#ffb38a")))
    readonly property color onGlow: customAccent ? accent
        : (manual ? manualPal.primary
        : (dynamic ? colors.primary
        : (light ? "#b0491f" : "#ff9a64")))
    readonly property color cream: customText ? customTextHex
        : (manual ? manualPal.cream
        : (dynamic ? colors.cream
        : (light ? "#2a241f" : "#ececec")))
    readonly property color cardTop: oled ? "#000000"
        : (manual ? manualPal.surface_container_high
        : (dynamic ? colors.surface_container_high
        : (light ? "#f6f2ec" : "#171717")))
    readonly property color cardBot: oled ? "#000000"
        : (manual ? manualPal.surface_container_low
        : (dynamic ? colors.surface_container_low
        : (light ? "#ece6df" : "#0c0c0c")))
    readonly property color sheen: Qt.alpha(cream, 0.07)
    readonly property color danger: "#e0533f"
    readonly property real shadowOpacity: light ? 0.22 : 0.5

    readonly property bool glassy: flags.glass && !oled
    readonly property real tintAlpha: {
        if (!root.glassy)
            return flags.pillOpacity;
        var a = 0.78 * flags.pillOpacity;
        if (root.active)
            a += 0.02;
        return Math.max(0.35, Math.min(0.95, a));
    }
    readonly property color tintTop: glassy
        ? Qt.alpha(blend(cardTop, onGlow, 0.05 * (root.active ? 1.3 : 1)), tintAlpha)
        : Qt.alpha(cardTop, tintAlpha)
    readonly property color tintBot: glassy
        ? Qt.alpha(blend(cardBot, onGlow, 0.05 * 0.6), tintAlpha)
        : Qt.alpha(cardBot, tintAlpha)
    readonly property real veilAlpha: glassy
        ? Math.min(0.3, 0.06 + 0.12 * flags.glassText)
        : 0

    function blend(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t,
            a.g + (b.g - a.g) * t,
            a.b + (b.b - a.b) * t,
            a.a + (b.a - a.a) * t);
    }

    function tintHex(h, s, l) {
        var c = Qt.hsla(h, s, l, 1);
        function hx(x) { return ("0" + Math.round(x * 255).toString(16)).slice(-2); }
        return "#" + hx(c.r) + hx(c.g) + hx(c.b);
    }

    function lerp(x, x0, x1, y0, y1) {
        var t = Math.max(0, Math.min(1, (x - x0) / (x1 - x0)));
        return y0 + t * (y1 - y0);
    }

    function buildPalette(hueDeg, sat, dark) {
        var hue = (((Math.round(hueDeg) % 360) + 360) % 360) / 360;
        sat = Math.max(0, Math.min(1, sat));
        var light = !dark;
        var ch = sat > 0.02;
        var ml = light ? 0.85 : 0.12;
        var ss = light ? Math.min(sat, 0.26)
            : Math.min(Math.max(sat, ch ? 0.30 : 0.0), 0.45);
        var as = ch ? (light ? Math.min(sat + 0.18, 0.85)
            : Math.min(Math.max(sat, 0.30) + 0.12, 0.82)) : 0.05;
        var base = light ? lerp(ml, 0.40, 0.66, 0.80, 0.93)
            : lerp(ml, 0.0, 0.40, 0.045, 0.20);
        var st = light ? [-0.045, -0.115]
            : [0.022, 0.065];
        function T(s2, l2) { return root.tintHex(hue, s2, l2); }
        return {
            surface_container_low: T(ss, base + st[0]),
            surface_container_high: T(ss, base + st[1]),
            primary: T(as, light ? 0.42 : 0.70),
            on_primary_container: T(Math.min(as, 0.45), light ? 0.55 : 0.86),
            cream: T(light ? 0.18 : 0.05, light ? 0.20 : 0.90)
        };
    }

    FileView {
        id: flagsFile

        path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/ukishima/flags.json"
        blockLoading: true
        watchChanges: true
        printErrors: false

        onFileChanged: reload()

        JsonAdapter {
            id: flags

            property string paletteMode: "static"
            property bool oled: false
            property int manualHue: 30
            property real manualSat: 0.5
            property bool manualDark: true
            property string accentOverride: ""
            property string textOverride: ""
            property bool glass: true
            property real glassText: 0
            property real pillOpacity: 1
        }
    }

    FileView {
        id: colorsFile

        path: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/ukishima/colors.json"
        blockLoading: true
        watchChanges: true
        printErrors: false

        onFileChanged: reload()

        JsonAdapter {
            id: colors

            property string surface_container_low: "#211b13"
            property string surface_container_high: "#302921"
            property string primary: "#f5bd6f"
            property string on_primary_container: "#ffddb3"
            property string cream: "#e6d6cb"
        }
    }
}
