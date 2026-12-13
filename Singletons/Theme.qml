pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property string mode: Flags.paletteMode === "static" ? "dark" : Flags.paletteMode
    readonly property bool oled: Flags.oled && mode === "dark"
    readonly property bool dynamic: mode === "dynamic"
    readonly property bool manual: mode === "manual"
    readonly property bool dyn: mode === "dynamic" || mode === "manual"
    readonly property bool light: mode === "light"

    readonly property var manualPal: PaletteHue.build(Flags.manualHue, Flags.manualSat, Flags.manualDark)

    readonly property string customHex: Flags.accentOverride
    readonly property bool customAccent: customHex.length > 0
    readonly property color accent: customAccent ? customHex : (manual ? manualPal.primary : (dynamic ? Dyn.primary : (light ? "#b0491f" : "#ff9a64")))
    readonly property color accentDeep: customAccent ? Qt.darker(accent, 1.45) : (manual ? manualPal.primary_container : (dynamic ? Dyn.primaryContainer : (light ? "#8f3a17" : "#a3371f")))

    readonly property string customTextHex: Flags.textOverride
    readonly property bool customText: customTextHex.length > 0

    function hexOf(c) {
        function h(x) { return ("0" + Math.round(x * 255).toString(16)).slice(-2); }
        return "#" + h(c.r) + h(c.g) + h(c.b);
    }

    function rgba(c, a) {
        function ch(x) { return Math.round(Math.max(0, Math.min(1, x)) * 255); }
        return "rgba(" + ch(c.r) + "," + ch(c.g) + "," + ch(c.b) + "," + a + ")";
    }

    function hexUpper(c) {
        return hexOf(c).toUpperCase();
    }

    function parseHex(text) {
        var s = String(text).trim();
        if (s.charAt(0) === "#") s = s.slice(1);
        return /^[0-9a-fA-F]{6}$/.test(s) ? Qt.color("#" + s) : null;
    }

    readonly property color onGlow: customAccent ? accent : (manual ? manualPal.primary : (dynamic ? Dyn.primary : (light ? "#b0491f" : "#ff9a64")))

    readonly property color verm:     customAccent ? Qt.darker(accent, 1.18) : (manual ? Qt.darker(manualPal.primary, 1.18) : (dynamic ? Qt.darker(Dyn.primary, 1.18) : (light ? "#a8431f" : "#c0442b")))
    readonly property color vermLit:  customAccent ? accent : (manual ? manualPal.primary : (dynamic ? Dyn.primary : (light ? "#c25028" : "#e0563b")))
    readonly property color vermDeep: customAccent ? accentDeep : (manual ? manualPal.primary_container : (dynamic ? Dyn.primaryContainer : (light ? "#8f3a17" : "#a3371f")))
    readonly property color cream:    customText ? customTextHex : (manual ? manualPal.cream : (dynamic ? Dyn.cream : (light ? "#2a241f" : "#ececec")))
    readonly property color bright:   customText ? customTextHex : (manual ? manualPal.bright : (dynamic ? Dyn.bright : (light ? "#1d1814" : "#ffffff")))
    readonly property color dim:      manual ? manualPal.dim : (dynamic ? Dyn.dim : (light ? "#6b635c" : "#8c8c8c"))
    readonly property color cardTop:  oled ? "#000000" : (manual ? manualPal.surface_container_high : (dynamic ? Dyn.surfaceContainerHigh : (light ? "#f6f2ec" : "#171717")))
    readonly property color cardBot:  oled ? "#000000" : (manual ? manualPal.surface_container_low : (dynamic ? Dyn.surfaceContainerLow : (light ? "#ece6df" : "#0c0c0c")))
    readonly property color border:   oled ? "#2a2a2a" : (manual ? manualPal.outline_variant : (dynamic ? Dyn.outlineVariant : (light ? "#c9bfb3" : "#2b2b2b")))
    readonly property color shadow:     light ? Qt.rgba(0, 0, 0, 0.22) : Qt.rgba(0, 0, 0, 0.55)
    readonly property color tileBg:   oled ? "#000000" : (manual ? manualPal.surface : (dynamic ? Dyn.surface : (light ? "#e9e3dc" : "#141414")))
    readonly property color subtle:   manual ? manualPal.subtle : (dynamic ? Dyn.subtle : (light ? "#5f574f" : "#a8a8a8"))
    readonly property color faint:    manual ? manualPal.faint : (dynamic ? Dyn.faint : (light ? "#6f665e" : "#6a6a6a"))
    readonly property color iconDim:  customText ? Qt.alpha(cream, 0.6) : (manual ? manualPal.icon_dim : (dynamic ? Dyn.iconDim : (light ? "#5a524b" : "#bdbdbd")))
    readonly property color hair:     Qt.alpha(cream, 0.13)
    readonly property color hairSoft: Qt.alpha(cream, 0.08)
    readonly property color sheen:    Qt.alpha(cream, 0.07)
    readonly property color vermDim:   customAccent ? Qt.darker(accent, 1.5) : (manual ? Qt.darker(manualPal.primary, 1.5) : (dynamic ? Qt.darker(Dyn.primary, 1.5) : "#8a5440"))
    readonly property color vermDimDeep: customAccent ? Qt.darker(accent, 2.2) : (manual ? Qt.darker(manualPal.primary, 2.2) : (dynamic ? Qt.darker(Dyn.primary, 2.2) : "#5a3526"))
    readonly property color vermBurn:  customAccent ? Qt.darker(accentDeep, 1.1) : (manual ? Qt.darker(manualPal.primary_container, 1.1) : (dynamic ? Qt.darker(Dyn.primaryContainer, 1.1) : "#8a2c14"))
    readonly property color tickRest:  manual ? manualPal.tick_rest : (dynamic ? Dyn.tickRest : (light ? "#4a423c" : "#c2c2c2"))
    readonly property color threadBg:  Qt.alpha(cream, 0.13)
    readonly property color flameCore: customAccent ? Qt.lighter(accent, 1.03) : (dyn ? Qt.lighter(onGlow, 1.03) : (light ? "#d0603a" : "#ffd9c2"))
    readonly property color flameGlow: customAccent ? accent : (dyn ? onGlow : (light ? "#b0491f" : "#ff9a64"))

    readonly property string flameInk:   customAccent ? customHex : (manual ? manualPal.primary : (dynamic ? Dyn.primary : (light ? "#b0491f" : "#f0795a")))
    readonly property string flameEmber: customAccent ? hexOf(accentDeep) : (manual ? manualPal.primary_container : (dynamic ? Dyn.primaryContainer : "#7e2812"))
    readonly property string flameBurn:  customAccent ? hexOf(accentDeep) : (manual ? manualPal.primary_container : (dynamic ? Dyn.primaryContainer : "#8a2c14"))
    readonly property string flameTip:   customAccent ? hexOf(Qt.lighter(accent, 1.2)) : (manual ? manualPal.on_primary_container : (dynamic ? Dyn.onPrimaryContainer : (light ? "#b95a2c" : "#ffb38a")))
    readonly property color todayWarm: customAccent ? accent : (dyn ? onGlow : (light ? "#b0491f" : "#ffb38a"))
    readonly property color ghost:     oled ? "#000000" : (manual ? manualPal.surface_container_highest : (dynamic ? Dyn.surfaceContainerHighest : (light ? "#e3ddd5" : "#242424")))
    readonly property color frameBg:      Qt.alpha(cream, 0.055)
    readonly property color frameBorder:  Qt.alpha(cream, 0.10)
    readonly property color creamMenu:     Qt.alpha(cream, 0.82)
    readonly property real shadowOpacity: light ? 0.22 : 0.5
    property var fontFamilies: Qt.fontFamilies()
    function refreshFonts() { fontFamilies = Qt.fontFamilies(); }
    readonly property string font: (Flags.uiFont.length > 0 && fontFamilies.indexOf(Flags.uiFont) >= 0) ? Flags.uiFont : "Inter"

    readonly property var monoFamilies: ["JetBrains Mono", "JetBrainsMono NF", "JetBrainsMono Nerd Font", "Iosevka", "Berkeley Mono", "Fira Code", "Cascadia Code", "DejaVu Sans Mono"]
    readonly property string fontMono: {
        for (let i = 0; i < monoFamilies.length; i++) {
            if (fontFamilies.indexOf(monoFamilies[i]) >= 0)
                return monoFamilies[i];
        }
        return "monospace";
    }

    readonly property var jpFamilies: ["Zen Kaku Gothic New", "Noto Sans CJK JP", "Noto Sans JP", "Source Han Sans JP"]
    readonly property string fontJp: {
        for (let i = 0; i < jpFamilies.length; i++) {
            if (fontFamilies.indexOf(jpFamilies[i]) >= 0)
                return jpFamilies[i];
        }
        return "Noto Sans CJK JP";
    }

    readonly property int fontJpWeight: Font.Medium

    function joinArtists(artists, single) {
        if (artists && typeof artists.join === "function" && artists.length > 0)
            return artists.join(", ");
        if (artists && String(artists).length > 0)
            return String(artists);
        return single ? String(single) : "";
    }
}
