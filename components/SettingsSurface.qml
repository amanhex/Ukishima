pragma ComponentBehavior: Bound

import QtQuick
import "../Singletons"

PillSurface {
    id: root

    mTop: 15
    mLeft: 19
    mRight: 19
    mBottom: 14

    property string backSurface: ""
    signal requestSurface(string name)

    property string glyph: ""
    property string title: ""
    property bool showBack: true
    property real headerGap: 10 * root.s

    readonly property alias content: contentCol
    default property alias contentData: contentCol.data

    property var rows: []
    property var kbMoveHook: null
    property var kbAdjustHook: null
    property var kbActivateHook: null

    readonly property SettingsPalette pal: SettingsPalette {
        ink: Theme.cream
        sub: Theme.subtle
        faint: Theme.faint
        dim: Theme.dim
        tile: Theme.frameBg
        hair: Theme.hairSoft
        edge: Theme.border
        accentInk: Theme.cream
        accent: Theme.verm
    }

    readonly property SettingsRows nav: SettingsRows {
        active: root.active
        rows: root.rows
        onRequestSurface: (name) => root.requestSurface(name)
    }

    readonly property Item focusRowItem: nav.focusRowItem
    readonly property int kbIndex: nav.kbIndex

    function reportRowHover(item, hovered) { nav.reportRowHover(item, hovered); }
    function activateRow(item) { nav.activateRow(item); }
    function kbMove(dir) {
        if (root.kbMoveHook && root.kbMoveHook(dir))
            return;
        nav.kbMove(dir);
    }
    function kbAdjust(dir) {
        if (root.kbAdjustHook && root.kbAdjustHook(dir))
            return;
        nav.kbAdjust(dir);
    }
    function kbActivate() {
        if (root.kbActivateHook && root.kbActivateHook())
            return;
        nav.kbActivate();
    }

    readonly property bool rowFocused: nav.focusRowItem !== null && active

    readonly property point rowPoint: {
        void root.width;
        void root.height;
        void nav.focusRowItem;
        if (!nav.focusRowItem)
            return Qt.point(4 * root.s, root.height / 2);
        return nav.focusRowItem.mapToItem(root, 4 * root.s, nav.focusRowItem.height / 2);
    }

    ameForm: rowFocused ? "rowseam" : "off"
    amePoint: rowPoint

    implicitHeight: contentCol.implicitHeight

    Column {
        id: contentCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 0

        SettingsHeader {
            s: root.s
            glyph: root.glyph
            title: root.title
            showBack: root.showBack
        }

        Item { width: 1; height: root.headerGap }
    }
}
