pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import "../Singletons"
import "../components"
import "../lib/fuzzy.js" as Fuzzy
import "../lib/apps.js" as Apps

DockPanel {
    id: root

    backSurface: "dockSettings"
    implicitHeight: col.implicitHeight + (root.padTop + root.padBottom) * root.s

    property string query: ""
    property int focusIndex: 0

    Component.onCompleted: appSearch.forceActiveFocus()

    readonly property var allEntries: Apps.visibleApps(DesktopEntries.applications.values)

    readonly property var dockPins: Apps.resolvePins(root.allEntries, DockPins.pins)

    readonly property var appRows: {
        var hits = Fuzzy.rank(root.allEntries, root.query, {});
        var pinned = [];
        var rest = [];
        for (var i = 0; i < hits.length; i++) {
            var e = hits[i];
            var id = e && e.id ? e.id : "";
            if (id && root.dockPins.indexOf(id) >= 0)
                pinned.push(e);
            else
                rest.push(e);
        }
        pinned.sort(function (a, b) {
            return root.dockPins.indexOf(a.id) - root.dockPins.indexOf(b.id);
        });
        rest.sort(function (a, b) {
            return String(a.name || "").toLowerCase().localeCompare(String(b.name || "").toLowerCase());
        });
        return pinned.concat(rest);
    }

    readonly property int pinCount: root.dockPins.length

    readonly property string pinSummary: DockPins.pins.length === 0
        ? "Choose which apps to pin"
        : DockPins.pins.length + (DockPins.pins.length === 1 ? " app pinned" : " apps pinned") + " · drag to reorder"

    function isPinned(id) {
        return !!id && DockPins.pins.indexOf(id) >= 0;
    }

    function slotOf(id) {
        var i = root.dockPins.indexOf(id);
        return i >= 0 ? i + 1 : -1;
    }

    function togglePin(id) {
        if (id)
            DockPins.toggle(id);
    }

    function moveAppFocus(dir) {
        var n = root.appRows.length;
        if (!n)
            return;
        root.focusIndex = Math.max(0, Math.min(n - 1, root.focusIndex + dir));
    }

    function activateAppFocus() {
        if (root.focusIndex < 0 || root.focusIndex >= root.appRows.length)
            return;
        var e = root.appRows[root.focusIndex];
        if (e && e.id)
            root.togglePin(e.id);
    }


    property point lastPointer: Qt.point(-1, -1)

    rows: [
        { item: searchRow, kind: "raw" },
        { item: listFrame, kind: "raw" },
        { item: footerRow, kind: "raw" }
    ]

    Column {
        id: col
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 0

        SettingsHeader {
            s: root.s
            pal: root.pal
            glyph: "品"
            title: "APPS"
            showBack: true
        }

        Item { width: 1; height: 6 * root.s }

        Item {
            id: searchRow
            width: parent.width
            height: 28 * root.s

            Text {
                id: searchGlyph
                anchors.left: parent.left
                anchors.leftMargin: 4 * root.s
                anchors.verticalCenter: parent.verticalCenter
                visible: Flags.showGlyphs
                width: Flags.showGlyphs ? implicitWidth : 0
                text: "探"
                color: root.dim
                font.family: Theme.fontJp
                font.weight: Theme.fontJpWeight
                font.pixelSize: 15 * root.s
            }

            TextField {
                id: appSearch
                anchors.left: searchGlyph.right
                anchors.leftMargin: Flags.showGlyphs ? 9 * root.s : 4 * root.s
                anchors.right: parent.right
                anchors.rightMargin: 4 * root.s
                anchors.verticalCenter: parent.verticalCenter
                background: null
                padding: 0
                color: root.ink
                font.family: Theme.font
                font.pixelSize: 13 * root.s
                placeholderText: "search applications"
                placeholderTextColor: root.faint
                selectByMouse: true
                selectionColor: root.accent
                onTextChanged: {
                    root.query = text;
                    root.focusIndex = 0;
                }
                Keys.onPressed: (e) => {
                    if (e.key === Qt.Key_Down) {
                        root.moveAppFocus(1);
                        e.accepted = true;
                    } else if (e.key === Qt.Key_Up) {
                        root.moveAppFocus(-1);
                        e.accepted = true;
                    } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                        root.activateAppFocus();
                        e.accepted = true;
                    } else if (e.key === Qt.Key_Escape) {
                        root.surfaceBack();
                        e.accepted = true;
                    }
                }
            }

            Rectangle {
                anchors.left: appSearch.left
                anchors.right: appSearch.right
                anchors.top: appSearch.bottom
                anchors.topMargin: 3 * root.s
                height: 1
                color: root.faint
                opacity: appSearch.activeFocus ? 0.7 : 0.18
                Behavior on opacity { NumberAnimation { duration: Motion.standard; easing.type: Motion.easeStandard } }
            }
        }

        Item { width: 1; height: 8 * root.s }

        Item {
            id: listFrame
            width: parent.width
            height: Math.min(appList.contentHeight, 260 * root.s)

            ListView {
                id: appList
                anchors.fill: parent
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.appRows

                delegate: Item {
                    id: arow
                    required property int index
                    required property var modelData

                    readonly property string entryId: arow.modelData && arow.modelData.id ? arow.modelData.id : ""
                    readonly property bool pinned: root.isPinned(arow.entryId)
                    readonly property int slot: root.slotOf(arow.entryId)
                    readonly property bool focused: root.focusIndex === arow.index
                    readonly property string sub: {
                        var g = arow.modelData ? arow.modelData.genericName : "";
                        if (!g || g === arow.modelData.name)
                            return "";
                        return g;
                    }

                    width: ListView.view.width
                    height: arow.sub.length > 0 ? 44 * root.s : 36 * root.s

                    MouseArea {
                        id: rowArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: (m) => {
                            var g = rowArea.mapToItem(null, m.x, m.y);
                            if (g.x !== root.lastPointer.x || g.y !== root.lastPointer.y) {
                                root.lastPointer = Qt.point(g.x, g.y);
                                root.focusIndex = arow.index;
                            }
                        }
                        onClicked: root.togglePin(arow.entryId)
                    }

                    Rectangle {
                        anchors.fill: parent
                        anchors.topMargin: 2 * root.s
                        anchors.bottomMargin: 2 * root.s
                        radius: 9 * root.s
                        color: arow.pinned
                            ? Qt.alpha(root.accent, 0.14)
                            : (arow.focused ? root.tile : "transparent")
                        Behavior on color { ColorAnimation { duration: Motion.fast } }
                    }

                    Rectangle {
                        id: iconBg
                        anchors.left: parent.left
                        anchors.leftMargin: 11 * root.s
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22 * root.s
                        height: 22 * root.s
                        radius: 5 * root.s
                        color: Qt.rgba(1, 1, 1, 0.05)
                        visible: !(icon.status === Image.Ready && icon.source !== "")
                    }

                    Image {
                        id: icon
                        anchors.fill: iconBg
                        sourceSize.width: Math.round(40 * root.s)
                        sourceSize.height: Math.round(40 * root.s)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        smooth: true
                        visible: status === Image.Ready && source !== ""
                        source: {
                            if (!arow.modelData || !arow.modelData.icon)
                                return "";
                            var ic = arow.modelData.icon;
                            if (ic.indexOf("/") === 0)
                                return "file://" + ic;
                            return Quickshell.iconPath(ic, true);
                        }
                    }

                    Text {
                        anchors.left: iconBg.right
                        anchors.leftMargin: 10 * root.s
                        anchors.right: pinRing.left
                        anchors.rightMargin: 8 * root.s
                        y: arow.sub.length > 0
                            ? iconBg.y - 1 * root.s
                            : parent.height / 2 - implicitHeight / 2
                        text: arow.modelData ? (arow.modelData.name || arow.entryId) : ""
                        color: arow.pinned ? root.accent : root.ink
                        font.family: Theme.font
                        font.pixelSize: 14 * root.s
                        font.weight: arow.pinned ? Font.DemiBold : Font.Medium
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: arow.sub.length > 0
                        anchors.left: iconBg.right
                        anchors.leftMargin: 10 * root.s
                        anchors.right: pinRing.left
                        anchors.rightMargin: 8 * root.s
                        y: iconBg.y + 15 * root.s
                        text: arow.sub
                        color: root.faint
                        font.family: Theme.font
                        font.pixelSize: 10 * root.s
                        elide: Text.ElideRight
                    }

                    Text {
                        id: slotLabel
                        anchors.right: pinRing.left
                        anchors.rightMargin: 8 * root.s
                        anchors.verticalCenter: parent.verticalCenter
                        visible: arow.pinned
                        horizontalAlignment: Text.AlignRight
                        text: arow.slot > 0 ? String(arow.slot) : ""
                        color: root.accent
                        font.family: Theme.font
                        font.pixelSize: 12 * root.s
                        font.weight: Font.DemiBold
                    }

                    Rectangle {
                        id: pinRing
                        anchors.right: parent.right
                        anchors.rightMargin: 14 * root.s
                        anchors.verticalCenter: parent.verticalCenter
                        width: 13 * root.s
                        height: width
                        radius: width / 2
                        color: arow.pinned ? root.accent : "transparent"
                        border.width: arow.pinned ? 0 : 1.2 * root.s
                        border.color: arow.pinned ? root.accent
                            : (arow.focused ? root.dim : root.faint)
                        opacity: arow.pinned ? 1 : 0.75
                        Behavior on color { ColorAnimation { duration: Motion.fast } }
                        Behavior on opacity { NumberAnimation { duration: Motion.fast } }
                    }
                }
            }

            WheelScroller {
                anchors.fill: parent
                s: root.s
                flick: appList
            }
        }

        Item { width: 1; height: 6 * root.s }

        Item {
            id: footerRow
            width: parent.width
            height: 14 * root.s

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 6 * root.s
                anchors.right: parent.right
                anchors.rightMargin: 6 * root.s
                anchors.verticalCenter: parent.verticalCenter
                text: root.pinCount > 0
                    ? root.pinCount + (root.pinCount === 1 ? " app pinned · " : " apps pinned · ") + "drag the dock icons to reorder"
                    : "pin apps here · drag the dock icons to reorder"
                color: root.faint
                font.family: Theme.font
                font.pixelSize: 10 * root.s
                elide: Text.ElideRight
            }
        }

        Item { width: 1; height: 4 * root.s }
    }
}