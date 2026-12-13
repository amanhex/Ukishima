pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "../Singletons"
import "../components"

SettingsSurface {
    id: root

    backSurface: "appearance"

    property string status: ""
    property bool busy: false
    property bool checked: false
    property int pending: 0
    readonly property bool updateAvailable: checked && !busy && pending > 0
    readonly property string releaseGuard:
        "repo=$1\n" +
        "branch=$(git -C \"$repo\" branch --show-current 2>/dev/null) || exit 21\n" +
        "remote=$(git -C \"$repo\" remote get-url origin 2>/dev/null) || exit 21\n" +
        "upstream=$(git -C \"$repo\" rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null) || exit 21\n" +
        "[ \"$branch\" = master ] && [ \"$upstream\" = origin/master ] || exit 21\n" +
        "case \"$remote\" in https://github.com/amanhex/Ukishima.git|https://github.com/amanhex/Ukishima|git@github.com:amanhex/Ukishima.git) ;; *) exit 21 ;; esac\n" +
        "changes=$(git -C \"$repo\" status --porcelain 2>/dev/null) || exit 21\n" +
        "[ -z \"$changes\" ] || exit 22\n"
    property string depStatus: ""
    property bool depBusy: false
    property bool depChecked: false
    property var depList: []
    property int depRequiredCount: 0
    property bool depVerdictSeen: false
    readonly property int depVisibleCap: 6
    readonly property var depVisible: depList.length > depVisibleCap
        ? depList.slice(0, depVisibleCap)
        : depList
    readonly property int depHiddenCount: depList.length - depVisible.length
    readonly property bool depCheckFailed: depStatus.startsWith("Could not")
    readonly property bool depReportUseful: depChecked && depList.length > 0 && !depCheckFailed
    rows: [
        { item: updateRow, kind: "activate", activate: function () { root.updateAvailable ? root.doUpdate() : root.checkUpdates(); } },
        { item: depsRow, kind: "activate", activate: function () { root.checkDeps(); } }
    ]

    function checkUpdates() {
        if (root.busy)
            return;
        root.busy = true;
        root.status = "Checking for updates...";
        checkProc.running = true;
    }

    function doUpdate() {
        if (root.busy || !root.updateAvailable)
            return;
        root.busy = true;
        root.status = "Updating Ukishima...";
        updateProc.running = true;
    }

    function setUpdateCount(text) {
        var value = String(text).trim();
        if (!/^(0|[1-9][0-9]*)$/.test(value)) {
            root.busy = false;
            root.checked = false;
            root.pending = 0;
            root.status = "Couldn't read update status. Try again.";
            return;
        }
        var n = parseInt(value, 10);
        root.pending = n;
        root.checked = true;
        root.status = n > 0 ? "Update available." : "Ukishima is up to date.";
        root.busy = false;
    }

    function checkDeps() {
        if (root.depBusy)
            return;
        root.depBusy = true;
        root.depVerdictSeen = false;
        depProc.running = true;
    }

    function applyDepVerdict(text) {
        root.depVerdictSeen = true;
        root.depChecked = true;
        var r = null;
        try {
            r = JSON.parse(String(text).trim());
        } catch (e) {
            r = null;
        }
        if (r === null || typeof r !== "object" || Array.isArray(r)) {
            root.depList = [];
            root.depRequiredCount = 0;
            root.depStatus = "Could not read the dependency report";
            return;
        }
        var core = r.missingCore || [];
        var opt = r.missingOptional || [];
        var all = [];
        core.forEach(function (d) { all.push({ id: d.id, pkg: d.pkg, required: true }); });
        opt.forEach(function (d) { all.push({ id: d.id, pkg: d.pkg, required: false }); });
        root.depList = all;
        root.depRequiredCount = core.length;
        if (core.length > 0) {
            root.depStatus = core.length + (core.length === 1 ? " required dependency missing" : " required dependencies missing");
        } else if (opt.length > 0) {
            root.depStatus = "All required present · " + opt.length + " optional not installed";
        } else {
            root.depStatus = "All dependencies satisfied";
        }
    }

    function openDepReport() {
        depPageProc.running = true;
    }

    glyph: "更"
    title: "UPDATE"
    showBack: true

    SettingsRow {
        id: updateRow
        surface: root
        name: root.busy ? root.status : (root.updateAvailable ? "Update Ukishima" : (root.checked ? root.status : "Check for Updates"))
        icon: "refresh"
        sub: {
            if (root.updateAvailable)
                return root.pending + (root.pending === 1 ? " update available — select to install" : " updates available — select to install");
            return "";
        }

        GlyphIcon {
            visible: root.busy
            width: 16 * root.s
            height: 16 * root.s
            name: "refresh"
            color: root.focusRowItem === updateRow ? Theme.cream : Theme.iconDim
            stroke: 1.9

            RotationAnimation on rotation {
                running: root.busy
                from: 0
                to: 360
                duration: 1000
                loops: Animation.Infinite
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 8 * root.s
            visible: root.updateAvailable
            width: 7 * root.s
            height: 7 * root.s
            radius: width / 2
            color: Theme.vermLit

            SequentialAnimation on opacity {
                running: root.updateAvailable
                loops: Animation.Infinite
                NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
            }
        }
    }


    SettingsRow {
        id: depsRow
        surface: root
        name: root.depBusy ? "Checking dependencies..." : (root.depChecked ? "Check again" : "Check dependencies")
        icon: "layers"
        sub: root.depChecked ? root.depStatus : "verify this system has what the current code needs"
        last: true

        GlyphIcon {
            visible: root.depBusy || root.depChecked
            width: 16 * root.s
            height: 16 * root.s
            name: root.depRequiredCount > 0 ? "close" : "check"
            color: root.depRequiredCount > 0
                   ? Theme.vermLit
                   : (root.focusRowItem === depsRow ? Theme.cream : Theme.iconDim)
            stroke: 1.9
            opacity: root.depBusy ? 0.45 : 1

            Behavior on opacity {
                NumberAnimation { duration: 120 }
            }
        }
    }

    Item {
        id: depBlock
        width: content.width
        height: depCol.implicitHeight

        Column {
            id: depCol
            anchors.left: parent.left
            anchors.leftMargin: 44 * root.s
            anchors.right: parent.right
            anchors.rightMargin: 30 * root.s
            spacing: 0

            Text {
                visible: root.depRequiredCount > 0
                width: parent.width
                text: "REQUIRED"
                color: Theme.vermDim
                font.family: Theme.font
                font.pixelSize: 9 * root.s
                font.weight: Font.DemiBold
                font.letterSpacing: 1.1
                topPadding: 14 * root.s
                bottomPadding: 2 * root.s
            }

            Text {
                visible: root.depRequiredCount === 0 && root.depList.length > 0
                width: parent.width
                text: "OPTIONAL"
                color: Theme.faint
                font.family: Theme.font
                font.pixelSize: 9 * root.s
                font.weight: Font.DemiBold
                font.letterSpacing: 1.1
                topPadding: 14 * root.s
                bottomPadding: 2 * root.s
            }

            Repeater {
                model: root.depVisible

                delegate: Column {
                    id: depItem
                    required property var modelData

                    width: depCol.width
                    spacing: 1 * root.s
                    topPadding: 4 * root.s
                    bottomPadding: 4 * root.s

                    readonly property var pkgOnly: {
                        var out = [];
                        var pk = modelData.pkg || [];
                        for (var i = 0; i < pk.length; i++) {
                            if (pk[i] !== modelData.id) out.push(pk[i]);
                        }
                        return out;
                    }
                    readonly property string pkgText: pkgOnly.join(", ")

                    Text {
                        width: parent.width
                        text: depItem.modelData.id
                        color: depItem.modelData.required ? Theme.vermLit : Theme.subtle
                        font.family: Theme.font
                        font.pixelSize: 11 * root.s
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        width: parent.width
                        visible: depItem.pkgText.length > 0
                        text: depItem.pkgText
                        color: Theme.dim
                        font.family: Theme.font
                        font.pixelSize: 10 * root.s
                        elide: Text.ElideRight
                    }
                }
            }

            Text {
                visible: root.depHiddenCount > 0
                width: parent.width
                text: "+" + root.depHiddenCount + " more — see the full report"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: 10 * root.s
                wrapMode: Text.WordWrap
                topPadding: 4 * root.s
            }

            Item {
                id: depLink
                visible: root.depReportUseful && !root.depBusy
                width: parent.width
                height: visible ? 26 * root.s : 0

                TapHandler {
                    onTapped: root.openDepReport()
                }

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Open full report with install commands"
                    color: depLinkHover.hovered ? Theme.cream : Theme.dim
                    font.family: Theme.font
                    font.pixelSize: 10 * root.s
                    font.underline: depLinkHover.hovered
                }

                HoverHandler { id: depLinkHover }
            }
        }
    }

    Process {
        id: checkProc
        command: ["sh", "-c",
            root.releaseGuard +
            "git -C \"$repo\" fetch --quiet origin 2>/dev/null || exit 23\n" +
            "count=$(git -C \"$repo\" rev-list --count HEAD..origin/master 2>/dev/null) || exit 21\n" +
            "printf '%s\\n' \"$count\"\n",
            "ukishima-check", Config.configDir]
        stdout: StdioCollector {
            id: checkOutput
        }
        onExited: function (exitCode) {
            if (exitCode === 0 && root.busy) {
                root.setUpdateCount(checkOutput.text);
            } else if (root.busy) {
                root.busy = false;
                root.checked = false;
                root.pending = 0;
                if (exitCode === 21)
                    root.status = "Updater supports clean official release installs only.";
                else if (exitCode === 22)
                    root.status = "Local changes found. Save them before updating.";
                else if (exitCode === 23)
                    root.status = "Couldn't reach updates. Check your connection.";
                else
                    root.status = "Couldn't check this installation.";
            }
        }
    }

    Process {
        id: updateProc
        command: ["sh", "-c",
            root.releaseGuard +
            "git -C \"$repo\" fetch --quiet origin 2>/dev/null || exit 23\n" +
            "changes=$(git -C \"$repo\" status --porcelain 2>/dev/null) || exit 21\n" +
            "[ -z \"$changes\" ] || exit 22\n" +
            "git -C \"$repo\" merge --ff-only --quiet origin/master 2>/dev/null || exit 24\n",
            "ukishima-update", Config.configDir]
        onExited: function (exitCode) {
            if (exitCode !== 0) {
                root.busy = false;
                if (exitCode === 21)
                    root.status = "Updater supports clean official release installs only.";
                else if (exitCode === 22)
                    root.status = "Local changes found. Save them before updating.";
                else if (exitCode === 23)
                    root.status = "Couldn't reach updates. Check your connection.";
                else
                    root.status = "Update couldn't be fast-forwarded. Review the release checkout.";
                return;
            }
            root.pending = 0;
            root.checked = true;
            root.status = "Successfully updated!";
            postUpdateProc.running = true;
        }
    }

    Process {
        id: postUpdateProc
        command: ["timeout", "10", Config.hyprPath("scripts", "check-deps.sh"), "--report"]
        onExited: reloadTimer.start()
    }

    Process {
        id: depProc
        running: false
        command: [Config.hyprPath("scripts", "check-deps.sh"), "--json"]
        stdout: StdioCollector {
            onStreamFinished: root.applyDepVerdict(this.text)
        }
        onExited: function (exitCode) {
            root.depBusy = false;
            root.depChecked = true;
            if (!root.depVerdictSeen) {
                root.depList = [];
                root.depRequiredCount = 0;
                root.depStatus = "Could not run the check — jq and the manifest are required";
            }
            root.depVerdictSeen = false;
        }
    }

    Process {
        id: depPageProc
        command: [Config.hyprPath("scripts", "check-deps.sh"), "--page"]
    }

    Timer {
        id: reloadTimer
        interval: 1000
        onTriggered: Quickshell.reload(true)
    }
}
