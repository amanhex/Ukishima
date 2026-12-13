pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import "../Singletons"
import "../components"
import "../components/scratch"

PillSurface {
    id: root

    mTop: 15
    mLeft: 15
    mRight: 15
    mBottom: 14

    readonly property string style: {
        var v = Flags.styleScratch;
        return ["cassette", "index", "console", "ash"].indexOf(v) >= 0 ? v : "default";
    }
    readonly property bool chaldeaStyle: root.style !== "default"

    property string page: "deck"

    property bool naming: false

    readonly property int saveMs: 500

    readonly property color lit: Theme.subtle

    readonly property bool hasNote: Scratch.current !== null
    readonly property bool onNote: root.page === "note"

    readonly property point caretPoint: {
        void root.width;
        void root.height;
        void bodyInput.width;
        return bodyInput.mapToItem(root,
            bodyInput.cursorRectangle.x + bodyInput.cursorRectangle.width / 2,
            bodyInput.cursorRectangle.y + bodyInput.cursorRectangle.height / 2);
    }
    ameForm: root.onNote && root.hasNote && !root.naming ? "caret" : "off"
    amePoint: caretPoint

    readonly property bool sheetVisible: root.hasNote || root.naming

    property string bornSlug: ""

    property string titleDraft: ""

    readonly property string body: Scratch.draft
    onBodyChanged: if (root.hasNote) saveTimer.restart()

    Timer {
        id: saveTimer
        interval: root.saveMs
        onTriggered: Scratch.save()
    }

    function flush() {
        saveTimer.stop();
        Scratch.save();
    }

    onActiveChanged: {
        Scratch.surfaceOpen = root.active;
        if (!root.active) {
            root.leave();
            return;
        }
        Scratch.scan();
        root.showDeck();
    }

    function showDeck() {
        root.commitTitle();
        root.leave();
        root.page = "deck";
        root.focusDeck();
    }

    function leave() {
        root.flush();
        if (!root.bornSlug)
            return;
        var stale = root.bornSlug;
        root.bornSlug = "";
        if (Scratch.currentSlug !== stale || !Scratch.isEmpty(stale))
            return;
        Scratch.remove(stale);
    }

    Connections {
        target: Scratch
        function onCurrentSlugChanged() { root.seedTitle(); }
        function onNotesChanged() {
            if (!root.chaldeaStyle)
                deckGrid.locateCurrent();
        }
    }


    FocusScope {
        id: deck
        anchors.fill: parent
        focus: root.page === "deck" && !root.chaldeaStyle
        visible: root.page === "deck" && !root.chaldeaStyle
        enabled: root.page === "deck" && !root.chaldeaStyle

        Keys.onEscapePressed: root.requestClose()

        readonly property real gap: 10 * root.s

        readonly property int cols: Math.max(1, Math.floor((deck.width + deck.gap) / (160 * root.s + deck.gap)))

        readonly property real pitch: deck.width / deck.cols
        readonly property real cardW: deck.pitch - deck.gap
        readonly property real cardH: Math.max(0, Math.min(104 * root.s, (deckGrid.height - deck.gap) / 2))

        readonly property var cards: [{ fresh: true }].concat(Scratch.notes)

        Component.onCompleted: if (!root.chaldeaStyle) deckGrid.forceActiveFocus()

        Item {
            id: deckHead
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 26 * root.s

            Text {
                id: deckGlyph
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                visible: Flags.showGlyphs
                width: Flags.showGlyphs ? implicitWidth : 0
                text: "記"
                color: Theme.dim
                font.family: Theme.fontJp
                font.weight: Theme.fontJpWeight
                font.pixelSize: 13 * root.s
            }

            Text {
                anchors.left: deckGlyph.right
                anchors.leftMargin: Flags.showGlyphs ? 9 * root.s : 0
                anchors.verticalCenter: parent.verticalCenter
                text: "Scratchpad"
                color: Theme.cream
                font.family: Theme.font
                font.pixelSize: 12.5 * root.s
                font.weight: Font.Medium
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                text: foot.summary
                color: Theme.faint
                font.family: Theme.font
                font.pixelSize: 10.5 * root.s
                font.features: { "tnum": 1 }
            }
        }

        Rectangle {
            id: deckDivider
            anchors.top: deckHead.bottom
            anchors.topMargin: 7 * root.s
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: Theme.hair
        }

        GridView {
            id: deckGrid
            objectName: "deckGrid"

            anchors.top: deckDivider.bottom
            anchors.topMargin: 10 * root.s
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: foot.height + 30 * root.s
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            cellWidth: deck.pitch
            cellHeight: deck.cardH + deck.gap
            model: deck.cards
            focus: true
            currentIndex: 0

            function locateCurrent() {
                if (!Scratch.currentSlug)
                    return;
                for (var i = 0; i < deck.cards.length; i++) {
                    var c = deck.cards[i];
                    if (!c.fresh && c.slug === Scratch.currentSlug) {
                        currentIndex = i;
                        return;
                    }
                }
            }

            readonly property var ringed: {
                var c = deck.cards[currentIndex];
                return c && c.fresh !== true ? c : null;
            }

            Keys.onLeftPressed: moveCurrentIndexLeft()
            Keys.onRightPressed: moveCurrentIndexRight()
            Keys.onDownPressed: moveCurrentIndexDown()
            Keys.onUpPressed: moveCurrentIndexUp()
            Keys.onReturnPressed: deck.openRinged()
            Keys.onEnterPressed: deck.openRinged()
            Keys.onSpacePressed: deck.openRinged()
            Keys.onDeletePressed: deck.deleteRinged()

            delegate: Item {
                id: slot

                required property int index
                required property var modelData

                readonly property var card: slot.modelData
                readonly property bool fresh: slot.card.fresh === true
                readonly property bool ringed: deckGrid.activeFocus && deckGrid.currentIndex === slot.index
                readonly property bool hovering: slotHover.hovered

                width: deck.cardW
                height: deck.cardH

                HoverHandler { id: slotHover }

                MouseArea {
                    id: tap
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton
                    onPressed: deckGrid.currentIndex = slot.index
                    onClicked: deck.openRinged()
                }

                Rectangle {
                    anchors.fill: parent
                    visible: slot.fresh
                    radius: 9 * root.s
                    color: tap.containsMouse ? Theme.frameBg : "transparent"
                    border.width: 1
                    border.color: slot.ringed ? root.lit : (tap.containsMouse ? Theme.frameBorder : Theme.hairSoft)

                    Behavior on color { ColorAnimation { duration: Motion.fast } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 5 * root.s

                        GlyphIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 13 * root.s
                            height: 13 * root.s
                            name: "plus"
                            stroke: 1.8
                            color: slot.ringed || tap.containsMouse ? root.lit : Theme.faint
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "New note"
                            color: slot.ringed ? Theme.cream : Theme.subtle
                            font.family: Theme.font
                            font.pixelSize: 11 * root.s
                            font.weight: Font.Medium
                        }
                    }
                }

                Rectangle {
                    id: tile
                    anchors.fill: parent
                    visible: !slot.fresh
                    radius: 9 * root.s
                    color: slot.hovering || slot.ringed ? Theme.frameBg : Qt.rgba(0.94, 0.88, 0.84, 0.035)
                    border.width: 1
                    border.color: slot.ringed ? root.lit : Theme.hairSoft

                    Behavior on color { ColorAnimation { duration: Motion.fast } }

                    readonly property real contentLeft: pinMark.visible ? pinMark.right + 5 * root.s : 9 * root.s

                    GlyphIcon {
                        id: pinMark
                        anchors.top: parent.top
                        anchors.topMargin: 8 * root.s
                        anchors.left: parent.left
                        anchors.leftMargin: 9 * root.s
                        width: 8 * root.s
                        height: 8 * root.s
                        name: "pin"
                        stroke: 1.8
                        visible: slot.card.pinned === true
                        color: root.lit
                    }

                    Text {
                        id: cardTitle
                        anchors.top: parent.top
                        anchors.topMargin: 7 * root.s
                        anchors.left: parent.left
                        anchors.leftMargin: tile.contentLeft
                        anchors.right: ageTag.left
                        anchors.rightMargin: 5 * root.s
                        text: slot.card.title ?? ""
                        color: Theme.accent
                        font.family: Theme.font
                        font.pixelSize: 12 * root.s
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        textFormat: Text.PlainText
                    }

                    Text {
                        id: ageTag
                        anchors.top: parent.top
                        anchors.topMargin: 8 * root.s
                        anchors.right: parent.right
                        anchors.rightMargin: 9 * root.s
                        text: slot.card.age ?? ""
                        color: Theme.faint
                        font.family: Theme.font
                        font.pixelSize: 9 * root.s
                        font.features: { "tnum": 1 }
                    }

                    Text {
                        id: cardHeading
                        anchors.top: cardTitle.bottom
                        anchors.topMargin: 5 * root.s
                        anchors.left: parent.left
                        anchors.leftMargin: tile.contentLeft
                        anchors.right: parent.right
                        anchors.rightMargin: 9 * root.s
                        visible: slot.card.heading !== undefined && slot.card.heading !== ""
                        text: slot.card.heading ?? ""
                        color: Theme.cream
                        font.family: Theme.font
                        font.pixelSize: 11 * root.s
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        textFormat: Text.PlainText
                    }

                    Text {
                        id: cardBody
                        anchors.top: cardHeading.visible ? cardHeading.bottom : cardTitle.bottom
                        anchors.topMargin: 7 * root.s
                        anchors.left: parent.left
                        anchors.leftMargin: tile.contentLeft
                        anchors.right: parent.right
                        anchors.rightMargin: 9 * root.s
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 8 * root.s
                        text: slot.card.preview !== undefined && slot.card.preview !== ""
                            ? slot.card.preview
                            : "empty"
                        color: slot.card.preview ? Theme.subtle : Theme.faint
                        font.family: Theme.fontMono
                        font.pixelSize: 11 * root.s
                        wrapMode: Text.WordWrap
                        elide: Text.ElideRight
                        maximumLineCount: cardHeading.visible ? 3 : 4
                        lineHeight: 1.3
                    }
                }
            }
        }

        WheelScroller {
            anchors.fill: deckGrid
            s: root.s
            flick: deckGrid
        }

        Item {
            id: foot
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 14 * root.s

            readonly property int n: Scratch.notes.length
            readonly property int pinned: {
                var c = 0;
                for (var i = 0; i < Scratch.notes.length; i++)
                    if (Scratch.notes[i].pinned === true)
                        c++;
                return c;
            }

            readonly property string summary: n === 0 ? "nothing written down yet"
                : n + (n === 1 ? " note" : " notes") + (pinned > 0 ? " · " + pinned + " pinned" : "")

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                text: "enter opens · del removes · esc closes"
                color: Qt.alpha(Theme.faint, 0.7)
                font.family: Theme.font
                font.pixelSize: 9.5 * root.s
            }
        }

        function openRinged() {
            var note = deckGrid.ringed;
            if (!note) {
                root.openCreate();
                return;
            }
            Scratch.select(note.slug);
            root.page = "note";
            deckGrid.locateCurrent();
            root.focusBody();
        }

        function deleteRinged() {
            var note = deckGrid.ringed;
            if (note)
                Scratch.remove(note.slug);
        }
    }

    Loader {
        id: designLoader
        anchors.fill: parent
        active: root.chaldeaStyle
        visible: root.page === "deck"
        enabled: visible
        sourceComponent: root.style === "cassette" ? cassetteDeck
            : root.style === "index" ? indexDeck
            : root.style === "console" ? consoleDeck
            : root.style === "ash" ? ashDeck
            : null
    }

    Component { id: cassetteDeck; ScratchCassette { host: root } }
    Component { id: indexDeck; ScratchIndex { host: root } }
    Component { id: consoleDeck; ScratchConsole { host: root } }
    Component { id: ashDeck; ScratchAsh { host: root } }


    FocusScope {
        id: note
        anchors.fill: parent
        focus: root.onNote
        visible: root.onNote
        enabled: root.onNote

        Keys.onEscapePressed: root.leaveNote()

        Text {
            id: noNote
            anchors.centerIn: parent
            visible: !root.sheetVisible
            text: "That note is gone"
            color: Theme.faint
            font.family: Theme.font
            font.pixelSize: 11 * root.s
        }

        Item {
            id: head
            z: 10
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 26 * root.s
            visible: root.sheetVisible

            Item {
                id: backBtn
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 15 * root.s
                height: 15 * root.s
                visible: !root.naming

                Tooltip {
                    s: root.s
                    placement: "below"
                    title: "back to notes"
                    show: backArea.containsMouse
                }

                GlyphIcon {
                    anchors.fill: parent
                    name: "chevron-left"
                    stroke: 2
                    color: backArea.containsMouse ? Theme.cream : Theme.faint
                }

                MouseArea {
                    id: backArea
                    anchors.fill: parent
                    anchors.margins: -4 * root.s
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.showDeck()
                }
            }

            TextEdit {
                id: titleInput
                anchors.left: backBtn.visible ? backBtn.right : parent.left
                anchors.leftMargin: backBtn.visible ? 7 * root.s : 0
                anchors.right: actions.left
                anchors.rightMargin: 10 * root.s
                anchors.verticalCenter: parent.verticalCenter
                height: 24 * root.s
                padding: 3 * root.s
                readOnly: !root.sheetVisible
                color: Theme.cream
                font.family: Theme.font
                font.pixelSize: 13.5 * root.s
                font.weight: Font.DemiBold
                selectionColor: Theme.verm
                selectedTextColor: Theme.cream
                clip: true

                text: root.titleDraft
                onTextEdited: root.titleDraft = text

                function accept() {
                    if (root.naming)
                        root.confirmName();
                    else {
                        root.commitTitle();
                        root.focusBody();
                    }
                }

                function intoBody() {
                    if (!root.naming)
                        root.focusBody();
                }

                Keys.onReturnPressed: accept()
                Keys.onEnterPressed: accept()
                Keys.onTabPressed: intoBody()
                Keys.onBacktabPressed: intoBody()
                Keys.onDownPressed: intoBody()

                onActiveFocusChanged: {
                    if (!activeFocus && !root.naming)
                        root.commitTitle();
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 3 * root.s
                    visible: titleInput.text === ""
                    text: root.naming ? "name this note…" : "Untitled"
                    font: titleInput.font
                    color: Theme.faint
                }
            }

            Item {
                id: actions
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: row3.width + clearBtn.width + delBtn.width + 16 * root.s
                height: 22 * root.s
                visible: !root.naming

                Item {
                    id: row3
                    anchors.right: clearBtn.left
                    anchors.rightMargin: 8 * root.s
                    anchors.verticalCenter: parent.verticalCenter
                    width: pinHead.width
                    height: 22 * root.s

                    Rectangle {
                        id: saveDot
                        anchors.right: pinHead.left
                        anchors.rightMargin: 6 * root.s
                        anchors.verticalCenter: parent.verticalCenter
                        width: 5 * root.s
                        height: 5 * root.s
                        radius: width / 2
                        visible: Scratch.dirty || saveTimer.running
                        color: root.lit
                    }

                    Item {
                        id: pinHead
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 14 * root.s
                        height: 14 * root.s

                        Tooltip {
                            s: root.s
                            placement: "below"
                            title: Scratch.current && Scratch.current.pinned ? "unpin" : "pin"
                            show: pinHeadArea.containsMouse
                        }

                        GlyphIcon {
                            anchors.fill: parent
                            name: "pin"
                            stroke: 1.8
                            color: Scratch.current && Scratch.current.pinned ? root.lit
                                : (pinHeadArea.containsMouse ? Theme.cream : Theme.faint)
                        }

                        MouseArea {
                            id: pinHeadArea
                            anchors.fill: parent
                            anchors.margins: -4 * root.s
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Scratch.togglePin(Scratch.currentSlug)
                        }
                    }
                }

                Item {
                    id: clearBtn
                    anchors.right: delBtn.left
                    anchors.rightMargin: 8 * root.s
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16 * root.s
                    height: 16 * root.s
                    visible: root.body !== ""

                    Tooltip {
                        s: root.s
                        placement: "below"
                        title: "clear body"
                        show: clearArea.containsMouse
                    }

                    GlyphIcon {
                        anchors.fill: parent
                        name: "close"
                        stroke: 1.7
                        color: clearArea.containsMouse ? Theme.cream : Theme.faint
                    }

                    MouseArea {
                        id: clearArea
                        anchors.fill: parent
                        anchors.margins: -4 * root.s
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Scratch.clearBody()
                    }
                }

                Item {
                    id: delBtn
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16 * root.s
                    height: 16 * root.s

                    readonly property real hold: delHeat.hold
                    readonly property bool holding: delHeat.holding
                    readonly property color tone: holding ? Theme.vermLit
                        : (delArea.containsMouse ? Theme.verm : Theme.faint)

                    Tooltip {
                        s: root.s
                        placement: "below"
                        title: delBtn.holding ? "keep holding" : "hold to delete"
                        show: delArea.containsMouse || delBtn.holding
                    }

                    GlyphIcon {
                        anchors.fill: parent
                        name: "trash"
                        stroke: 1.7
                        color: delBtn.tone
                        Behavior on color { ColorAnimation { duration: Motion.fast } }
                    }

                    HeatHold {
                        id: delHeat
                        onConfirmed: root.deleteCurrent()
                    }

                    MouseArea {
                        id: delArea
                        anchors.fill: parent
                        anchors.margins: -4 * root.s
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: delHeat.press()
                        onReleased: delHeat.release()
                        onExited: delHeat.cancel()
                    }
                }
            }
        }

        Rectangle {
            id: headDivider
            anchors.top: head.bottom
            anchors.topMargin: 9 * root.s
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: Theme.hair
            visible: root.sheetVisible

            Rectangle {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                width: parent.width * delBtn.hold
                visible: delBtn.holding
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Qt.alpha(Theme.vermLit, 0.15) }
                    GradientStop { position: 1.0; color: Theme.vermLit }
                }
            }
        }

        Text {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: headDivider.bottom
            anchors.topMargin: 13 * root.s
            horizontalAlignment: Text.AlignHCenter
            visible: root.naming
            text: "the note's name is its filename"
            color: Theme.faint
            font.family: Theme.font
            font.pixelSize: 10 * root.s
        }

        ScrollView {
            id: bodyScroll
            anchors.top: headDivider.bottom
            anchors.topMargin: 11 * root.s
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: statBar.top
            anchors.bottomMargin: 9 * root.s
            visible: root.hasNote && !root.naming
            clip: true
            ScrollBar.vertical.policy: ScrollBar.AlwaysOff

            TextArea {
                id: bodyInput
                objectName: "bodyInput"

                wrapMode: TextEdit.Wrap
                selectByMouse: true
                color: Theme.cream
                font.family: Theme.fontMono
                font.pixelSize: 13.5 * root.s
                selectionColor: Theme.verm
                selectedTextColor: Theme.cream
                background: null

                leftPadding: 4 * root.s
                rightPadding: 4 * root.s
                topPadding: 2 * root.s
                bottomPadding: 2 * root.s

                onActiveFocusChanged: {
                    if (activeFocus && root.onNote)
                        cursorPosition = 0;
                }

                onTextChanged: if (root.hasNote && text !== Scratch.draft) Scratch.type(text)

                Connections {
                    target: Scratch
                    function onBodyLoaded(slug, body) {
                        if (slug === Scratch.currentSlug)
                            bodyInput.text = body;
                    }
                }

                Keys.onEscapePressed: root.leaveNote()
                Keys.onTabPressed: root.focusTitle()
                Keys.onBacktabPressed: root.focusTitle()

                Keys.onUpPressed: function (event) {
                    if (bodyInput.cursorRectangle.y < bodyInput.cursorRectangle.height)
                        root.focusTitle();
                    else
                        event.accepted = false;
                }
            }
        }

        WheelScroller {
            anchors.fill: bodyScroll
            s: root.s
            flick: bodyScroll.contentItem
            visible: bodyScroll.visible
        }

        Text {
            anchors.left: bodyScroll.left
            anchors.top: bodyScroll.top
            anchors.leftMargin: bodyInput.leftPadding
            anchors.topMargin: bodyInput.topPadding
            visible: root.hasNote && !root.naming && bodyInput.text === ""
            text: "start writing…"
            color: Theme.faint
            font: bodyInput.font
        }

        Item {
            id: statBar
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 12 * root.s
            visible: root.sheetVisible && !root.naming

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: bodyInput.text.length + " chars"
                color: Theme.faint
                font.family: Theme.font
                font.pixelSize: 9.5 * root.s
                font.features: { "tnum": 1 }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: pathTag.left
                text: Scratch.current
                    ? Scratch.notesDir.replace(Scratch.home, "~") + "/" + Scratch.current.title
                    : ""
                color: Theme.faint
                font.family: Theme.font
                font.pixelSize: 9.5 * root.s
                elide: Text.ElideLeft
                width: Math.min(implicitWidth, statBar.width * 0.6)
                horizontalAlignment: Text.AlignRight
            }

            Text {
                id: pathTag
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                text: Scratch.current ? Scratch.ext : ""
                color: Theme.faint
                font.family: Theme.font
                font.pixelSize: 9.5 * root.s
            }
        }
    }


    function focusDeck() {
        if (root.chaldeaStyle) {
            if (designLoader.item) {
                if (designLoader.item.locateCurrent)
                    designLoader.item.locateCurrent();
                if (designLoader.item.focusList)
                    designLoader.item.focusList();
            }
            return;
        }
        deckGrid.forceActiveFocus();
    }

    function openNote(slug) {
        root.commitTitle();
        if (!slug) {
            root.openCreate();
            return;
        }
        Scratch.select(slug);
        root.page = "note";
        root.focusBody();
    }

    function leaveNote() {
        if (root.naming) {
            root.abandonName();
            return;
        }
        root.commitTitle();
        root.leave();
        root.page = "deck";
        root.focusDeck();
    }

    function deleteCurrent() {
        var slug = Scratch.currentSlug;
        if (!slug)
            return;
        Scratch.remove(slug);
        if (root.bornSlug === slug)
            root.bornSlug = "";
        root.titleDraft = "";
        root.page = "deck";
        root.focusDeck();
    }

    function commitTitle() {
        var slug = Scratch.currentSlug;
        if (!slug || root.naming || root.titleDraft === slug)
            return;
        Scratch.rename(slug, root.titleDraft);
        root.revertTitle();
    }

    function revertTitle() {
        root.titleDraft = Scratch.currentSlug;
    }

    function seedTitle() {
        root.titleDraft = Scratch.currentSlug;
    }

    function focusBody() {
        if (root.naming || !root.hasNote)
            return;
        bodyInput.forceActiveFocus();
    }

    function focusTitle() {
        if (root.naming || !root.hasNote)
            return;
        titleInput.forceActiveFocus();
        titleInput.cursorPosition = titleInput.length;
    }

    function openCreate() {
        root.flush();
        root.bornSlug = "";
        Scratch.select("");
        root.page = "note";
        root.naming = true;
        root.titleDraft = "";
        titleInput.forceActiveFocus();
    }

    function confirmName() {
        var slug = Scratch.create(root.titleDraft);
        if (!slug)
            return;
        root.naming = false;
        root.bornSlug = slug;
        root.titleDraft = slug;
        root.focusBody();
    }

    function abandonName() {
        root.naming = false;
        root.titleDraft = "";
        root.page = "deck";
        root.focusDeck();
    }

    Shortcut {
        sequence: "Ctrl+N"
        onActivated: if (root.active && !root.onNote) root.openCreate()
    }
}
