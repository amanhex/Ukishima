pragma ComponentBehavior: Bound

import QtQuick
import "../Singletons"
import "../components"
import "../lib/util.js" as Util

PillSurface {
    id: root

    mTop: 14
    mLeft: 16
    mRight: 16
    mBottom: 12

    property string notice: ""
    property bool searchOpen: false

    readonly property real rowH: 26 * root.s
    readonly property real tileW: 132 * root.s

    readonly property string hint: FileTray.count === 0 ? ""
        : (FileTray.view.length === FileTray.count
            ? (FileTray.count === 1 ? "1 entry" : FileTray.count + " entries")
            : FileTray.view.length + " of " + FileTray.count)
          + " · drag out · click copies"

    readonly property string sortLabel: FileTray.sort === "name" ? "A-Z"
        : (FileTray.sort === "type" ? "Type" : "Recent")

    function notify(msg) {
        root.notice = msg;
        noticeTimer.restart();
    }

    property int focusIndex: 0

    function move(delta) {
        var n = FileTray.view.length;
        if (n === 0)
            return;
        root.focusIndex = Util.stepIndex(n, root.focusIndex, delta);
        view.positionViewAtIndex(root.focusIndex, ListView.Contain);
    }

    function page(delta) {
        var perPage = Math.max(1, Math.floor((view.width - 24 * root.s) / (root.tileW + view.spacing)));
        root.move(delta * perPage);
    }

    function activate() {
        if (root.focusIndex >= 0 && root.focusIndex < FileTray.view.length)
            FileTray.open(FileTray.view[root.focusIndex]);
    }

    function cycleSort() {
        FileTray.sort = FileTray.sort === "name" ? "recent" : (FileTray.sort === "recent" ? "type" : "name");
    }

    Timer {
        id: noticeTimer
        interval: 1400
        onTriggered: root.notice = ""
    }

    onActiveChanged: if (active) {
        root.notice = "";
        root.focusIndex = 0;
        root.searchOpen = false;
        search.text = "";
        FileTray.filter = "";
        FileTray.query = "";
        FileTray.sort = "recent";
    }

    Connections {
        target: FileTray
        function onAdded(count) {
            root.notify(count === 0 ? "Nothing new added"
                : (count === 1 ? "File added" : count + " files added"));
        }
        function onCopied(ok) {
            root.notify(ok ? "Copied to clipboard" : "Clipboard copy failed");
        }
    }

    onSearchOpenChanged: if (!root.searchOpen) search.input.focus = false

    component FilterChip: Rectangle {
        id: chip

        property real s: 1
        property string label: ""
        property string glyph: ""
        property color dot: Theme.vermLit
        property bool active: false
        property string tip: chip.label.length > 0
            ? (chip.active ? "Showing " + chip.label.toLowerCase() : "Show " + chip.label.toLowerCase())
            : ""
        signal clicked()

        readonly property color ink: chip.active ? Theme.cardTop : Theme.subtle

        height: 26 * chip.s
        width: chip.label.length > 0 ? body.implicitWidth + 24 * chip.s : height
        radius: height / 2
        color: chip.active ? Theme.cream : Qt.alpha(Theme.cream, 0.05)
        border.width: 1
        border.color: chip.active ? Theme.cream : Theme.hairSoft

        Row {
            id: body
            anchors.centerIn: parent
            spacing: 7 * chip.s

            GlyphIcon {
                anchors.verticalCenter: parent.verticalCenter
                visible: chip.glyph.length > 0
                width: 12 * chip.s
                height: 12 * chip.s
                name: chip.glyph
                color: chip.ink
                stroke: 2
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: chip.label.length > 0
                width: 8 * chip.s
                height: 8 * chip.s
                radius: width / 2
                color: chip.dot
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: chip.label.length > 0
                text: chip.label
                color: chip.ink
                font.family: Theme.font
                font.pixelSize: 11 * chip.s
                font.weight: Font.DemiBold
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }

        Tooltip {
            s: chip.s
            placement: "below"
            show: chipArea.hovered && chip.tip.length > 0
            title: chip.tip
        }

        HoverHandler {
            id: chipArea
        }
    }

    Item {
        id: topRow
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.rowH

        Row {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            spacing: 7 * root.s
            visible: !root.searchOpen

            FilterChip {
                s: root.s
                visible: FileTray.fileCount > 0
                label: "Files"
                dot: Theme.vermLit
                active: FileTray.filter === "files"
                onClicked: FileTray.filter = active ? "" : "files"
            }

            FilterChip {
                s: root.s
                visible: FileTray.linkCount > 0
                label: "Links"
                dot: Theme.verm
                active: FileTray.filter === "links"
                onClicked: FileTray.filter = active ? "" : "links"
            }

            FilterChip {
                s: root.s
                glyph: "plus"
                tip: "Browse for files"
                onClicked: FileTray.browse()
            }
        }

        SearchField {
            id: search
            visible: root.searchOpen
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            s: root.s
            kanji: "棚"
            placeholder: "Search the tray"
            counterText: FileTray.view.length + " / " + FileTray.count
            onVisibleChanged: if (visible) Qt.callLater(search.input.forceActiveFocus)
            onTextChanged: FileTray.query = text
            onMoved: (d) => root.page(d)
            onAccepted: root.searchOpen = false
            onDismissed: root.searchOpen = false
        }
    }

    ListView {
        id: view
        anchors.top: topRow.bottom
        anchors.topMargin: 9 * root.s
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: bar.top
        anchors.bottomMargin: 7 * root.s
        orientation: ListView.Horizontal
        spacing: 6 * root.s
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: FileTray.view

        Behavior on contentX {
            NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
        }

        delegate: TrayTile {
            required property string modelData
            required property int index
            s: root.s
            ready: root.settled
            focused: index === root.focusIndex
            path: modelData
            width: root.tileW
            height: view.height
            onFocusRequested: root.focusIndex = index
        }

        onCountChanged: root.focusIndex = Math.max(0, Math.min(root.focusIndex, count - 1))
    }

    MouseArea {
        id: wheelArea
        anchors.top: view.top
        anchors.bottom: view.bottom
        anchors.left: view.left
        anchors.right: view.right
        z: 20
        acceptedButtons: Qt.NoButton
        property real acc: 0
        onWheel: (event) => {
            wheelArea.acc += (event.angleDelta.y + event.angleDelta.x) / 120;
            const notches = Math.trunc(wheelArea.acc);
            if (notches !== 0) {
                root.move(-notches);
                wheelArea.acc -= notches;
            }
            event.accepted = true;
        }
    }

    Text {
        anchors.top: view.top
        anchors.bottom: view.bottom
        anchors.left: view.left
        anchors.right: view.right
        visible: FileTray.view.length === 0
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: FileTray.empty ? "Drop files or links here\nor press + to browse" : "Nothing matches"
        color: Theme.faint
        font.family: Theme.font
        font.pixelSize: 10.5 * root.s
        lineHeight: 1.45
    }

    Item {
        id: bar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: root.rowH

        Row {
            id: nav
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4 * root.s

            IconChip {
                s: root.s * 1.3
                glyph: "chevron-left"
                tooltipTitle: "Previous"
                onClicked: root.page(-1)
            }

            IconChip {
                s: root.s * 1.3
                glyph: "chevron-right"
                tooltipTitle: "Next"
                onClicked: root.page(1)
            }
        }

        Row {
            id: tools
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4 * root.s

            IconChip {
                s: root.s * 1.3
                glyph: "search"
                tooltipTitle: root.searchOpen ? "Close search" : "Search"
                onClicked: {
                    root.searchOpen = !root.searchOpen;
                    if (!root.searchOpen)
                        FileTray.query = "";
                }
            }

            IconChip {
                s: root.s * 1.3
                glyph: "sort"
                tooltipTitle: "Sort: " + root.sortLabel
                onClicked: root.cycleSort()
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.sortLabel
                color: Theme.faint
                font.family: Theme.font
                font.pixelSize: 10 * root.s
                font.features: { "tnum": 1 }
            }
        }

        Text {
            anchors.left: nav.right
            anchors.leftMargin: 10 * root.s
            anchors.right: tools.left
            anchors.rightMargin: 10 * root.s
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: root.notice.length > 0 ? root.notice : root.hint
            color: root.notice.length > 0 ? Theme.vermLit : Theme.faint
            font.family: Theme.font
            font.pixelSize: 10 * root.s
        }
    }

    DropArea {
        id: dropArea
        anchors.fill: parent
        keys: ["text/uri-list"]
        onEntered: (drag) => drag.acceptProposedAction()
        onDropped: (drop) => {
            drop.acceptProposedAction();
            FileTray.addDropped(drop.urls);
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: dropArea.containsDrag
        radius: 12 * root.s
        color: Qt.alpha(Theme.vermLit, 0.06)

        Behavior on opacity { NumberAnimation { duration: Motion.fast } }
    }
}
