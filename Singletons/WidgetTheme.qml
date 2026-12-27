pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var designs: ["minimal", "glass", "material", "paper", "retro", "brutal"]

    function alphaColor(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
    function inkOn(c) {
        return (0.299 * c.r + 0.587 * c.g + 0.114 * c.b) > 0.56 ? "#111111" : "#ffffff";
    }
    function normDesign(v) {
        if (v === "glass" || v === "card")
            return "glass";
        if (v === "material" || v === "editorial")
            return "material";
        if (v === "paper" || v === "neon" || v === "gradient" || v === "aurora")
            return "paper";
        if (v === "retro" || v === "mono")
            return "retro";
        if (v === "brutal")
            return "brutal";
        return "minimal";
    }
    function cycleDesign(v) {
        var list = root.designs;
        return list[(list.indexOf(root.normDesign(v)) + 1) % list.length];
    }
    function isWidgetDark(mode) {
        return mode !== "light";
    }
    function toggleWidgetMode(mode) {
        return root.isWidgetDark(mode) ? "light" : "dark";
    }

    function makePalette(dark) {
        var cream = Qt.color(dark ? "#ececec" : "#111111");
        return {
            dark: dark,
            cream: cream,
            bright: Qt.color(dark ? "#ffffff" : "#000000"),
            subtle: Qt.color(dark ? "#a8a8a8" : "#4a4a4a"),
            faint: Qt.color(dark ? "#6a6a6a" : "#6e6e6e"),
            dim: Qt.color(dark ? "#8c8c8c" : "#5a5a5a"),
            cardTop: Qt.color(dark ? "#171717" : "#f6f2ec"),
            cardBot: Qt.color(dark ? "#0c0c0c" : "#ece6df"),
            tileBg: Qt.color(dark ? "#141414" : "#e9e3dc"),
            border: Qt.color(dark ? "#2b2b2b" : "#c9bfb3"),
            ghost: Qt.color(dark ? "#242424" : "#e3ddd5"),
            hair: Qt.alpha(cream, 0.13),
            iconDim: Qt.color(dark ? "#bdbdbd" : "#444444"),
            vermLit: Qt.color(dark ? "#e0563b" : "#c25028"),
            todayWarm: Qt.color(dark ? "#ffb38a" : "#b0491f")
        };
    }

    readonly property var darkPalette: root.makePalette(true)
    readonly property var lightPalette: root.makePalette(false)

    function paletteFor(mode) {
        return mode === "light" ? root.lightPalette : root.darkPalette;
    }
}
