import QtQuick
import "../Singletons"

Item {
    id: base

    property real s: 1
    property var pal: WidgetTheme.darkPalette
    property string design: "minimal"

    readonly property string d: WidgetTheme.normDesign(design)
    readonly property bool glass: d === "glass"
    readonly property bool material: d === "material"
    readonly property bool paper: d === "paper"
    readonly property bool minimal: d === "minimal"
    readonly property bool retro: d === "retro"
    readonly property bool brutal: d === "brutal"
    readonly property color ink: brutal ? pal.cardBot : pal.cream
    readonly property color sub: brutal ? WidgetTheme.alphaColor(pal.cardBot, 0.88) : pal.subtle
    readonly property color faint: brutal ? WidgetTheme.alphaColor(pal.cardBot, 0.72) : pal.faint
    readonly property color line: brutal ? WidgetTheme.alphaColor(pal.cardBot, 0.40) : pal.hair
    readonly property color track: brutal ? WidgetTheme.alphaColor(pal.cardBot, 0.20) : pal.hair
    readonly property color mark: pal.vermLit
    readonly property color markText: pal.vermLit
    readonly property color strong: pal.vermLit
    readonly property color onStrong: (brutal || paper) ? WidgetTheme.inkOn(pal.vermLit) : pal.cardBot
    readonly property string family: retro ? Theme.fontMono : Theme.font
    property real pad: glass ? 22 * s : material ? 20 * s : paper ? 20 * s : minimal ? 0 : retro ? 14 * s : 16 * s
    readonly property real rightInset: pad + (minimal ? 20 * s : 0) + (brutal ? 5 * s : 0)
    readonly property real bottomInset: pad + (brutal ? 5 * s : 0)
}
