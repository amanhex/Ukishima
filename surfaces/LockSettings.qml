pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "../Singletons"
import "../components"

SettingsSurface {
    id: root

    backSurface: "appearance"

    property bool hyprlockAvailable: false
    property bool swaylockAvailable: false
    property bool fingerprintAvailable: false
    property bool faceAvailable: false

    Process {
        id: fingerprintProbe

        running: root.open && root.quickshellLock
        command: ["sh", "-c",
            "command -v fprintd-list >/dev/null 2>&1 || exit 1; "
            + "m=0; for d in /usr/lib/security /usr/lib64/security /lib/security /lib64/security /usr/lib/*/security /lib/*/security; do [ -f \"$d/pam_fprintd.so\" ] && m=1 && break; done; [ \"$m\" = 1 ] || exit 1; "
            + "fprintd-list \"$(id -un)\" 2>/dev/null | grep -qE 'Fingerprints for user|^ - #'"]
        onExited: (code) => root.fingerprintAvailable = (code === 0)
    }

    Process {
        id: faceProbe

        running: root.open && root.quickshellLock
        command: ["sh", "-c",
            "command -v gaze >/dev/null 2>&1 || exit 1; "
            + "m=0; for d in /usr/lib/security /usr/lib64/security /lib/security /lib64/security /usr/lib/*/security /lib/*/security; do [ -f \"$d/pam_gaze.so\" ] && m=1 && break; done; [ \"$m\" = 1 ] || exit 1; "
            + "u=$(id -un); "
            + "gaze list-faces --json --user \"$u\" 2>/dev/null | jq -e '.faces | length > 0' >/dev/null"]
        onExited: (code) => root.faceAvailable = (code === 0)
    }

    Process {
        id: hyprlockProbe
        running: Wm.compositor === "hyprland"
        command: ["sh", "-c", "command -v hyprlock >/dev/null 2>&1"]
        onExited: (code) => root.hyprlockAvailable = (code === 0)
    }

    Process {
        running: Wm.compositor === "niri"
        command: ["sh", "-c", "command -v swaylock >/dev/null 2>&1"]
        onExited: (code) => root.swaylockAvailable = (code === 0)
    }

    readonly property var methodValues: {
        const supported = Wm.caps.lock || ["quickshell"];
        if (Wm.compositor !== "hyprland" || hyprlockAvailable)
            return supported;
        return supported.filter((method) => method !== "hyprlock");
    }

    readonly property var methodValue:
        (methodValues.indexOf(Flags.lockMethod) >= 0) ? Flags.lockMethod : methodValues[0]

    readonly property bool quickshellLock: methodValue === "quickshell"
        || (methodValue === "swaylock" && !swaylockAvailable)

    readonly property string methodSub: {
        if (methodValue === "swaylock")
            return swaylockAvailable
                ? "Uses swaylock"
                : "swaylock is not installed — using Quickshell lockscreen";
        if (Wm.compositor === "hyprland" && !hyprlockAvailable)
            return "Quickshell lockscreen — hyprlock is not installed";
        if (methodValue === "hyprlock")
            return "Uses your hyprlock.conf";
        return "Uses the Quickshell lockscreen";
    }


    readonly property string homeDir: Quickshell.env("HOME") || ""
    function expandPath(p) {
        const t = (p === undefined || p === null) ? "" : String(p).trim();
        if (t === "")
            return "";
        if (t === "~")
            return homeDir;
        if (t.indexOf("~/") === 0)
            return homeDir + t.slice(1);
        return t;
    }

    readonly property string avatarPlaceholder: "no image"
    readonly property string avatarStored: expandPath(Flags.lockAvatarPath)
    readonly property bool avatarValid: avatarProbe.loaded
    readonly property string avatarSub: {
        if (Flags.lockAvatarPath.trim() === "")
            return "unset, so the lock shows a person glyph";
        if (!avatarValid)
            return "no such file";
        return "";
    }

    FileView {
        id: avatarProbe
        path: root.avatarStored !== "" ? "file://" + root.avatarStored : ""
        printErrors: false
    }

    function commitAvatar(raw) {
        Flags.lockAvatarPath = expandPath(raw);
    }

    function toggleAvatarEdit() {
        if (avatarPathRow.editing) {
            endAvatarEdit(false, "");
            return;
        }
        avatarPathRow.editing = true;
        avatarInput.text = Flags.lockAvatarPath;
        Qt.callLater(avatarInput.forceActiveFocus);
    }

    function endAvatarEdit(commit, typed) {
        if (commit)
            commitAvatar(typed);
        avatarPathRow.editing = false;
        if (avatarInput.focus)
            avatarInput.focus = false;
    }

    Connections {
        target: Flags
        function onLockShowAvatarChanged() {
            if (!Flags.lockShowAvatar && avatarPathRow.editing)
                root.endAvatarEdit(false, "");
        }
        function onLockMethodChanged() {
            if (!root.quickshellLock && avatarPathRow.editing)
                root.endAvatarEdit(false, "");
        }
    }

    readonly property var allRows: [
        { item: methodRow, kind: "seg", vals: root.methodValues, get: function () { return Flags.lockMethod; }, set: function (v) { Flags.lockMethod = v; } },
        { item: fingerRow, kind: "toggle", get: function () { return Flags.lockFingerprint; }, set: function (v) { Flags.lockFingerprint = v; } },
        { item: faceRow, kind: "toggle", get: function () { return Flags.lockFace; }, set: function (v) { Flags.lockFace = v; } },
        { item: bgRow, kind: "seg", vals: ["capture", "wallpaper", "solid"], get: function () { return Flags.lockBackground; }, set: function (v) { Flags.lockBackground = v; } },
        { item: blurRow, kind: "seg", vals: [0, 32, 64, 96], get: function () { return Flags.lockBlur; }, set: function (v) { Flags.lockBlur = v; } },
        { item: avatarRow, kind: "toggle", get: function () { return Flags.lockShowAvatar; }, set: function (v) { Flags.lockShowAvatar = v; } },
        { item: avatarPathRow, kind: "text", activate: function () { root.toggleAvatarEdit(); } },
        { item: wifiRow, kind: "toggle", get: function () { return Flags.lockShowWifi; }, set: function (v) { Flags.lockShowWifi = v; } },
        { item: batteryRow, kind: "toggle", get: function () { return Flags.lockShowBattery; }, set: function (v) { Flags.lockShowBattery = v; } },
        { item: mediaRow, kind: "toggle", get: function () { return Flags.lockShowMedia; }, set: function (v) { Flags.lockShowMedia = v; } }
    ]

    readonly property var visibleRows: {
        void Flags.lockShowAvatar;
        void root.quickshellLock;
        const out = [];
        for (const r of root.allRows) {
            if (r.item && r.item.visible !== false)
                out.push(r);
        }
        return out;
    }

    rows: root.visibleRows

    glyph: "錠"
    title: "LOCK"
    showBack: true

    SettingsRow {
        id: methodRow
        surface: root
        name: "Method"
        icon: "lock"
        sub: root.methodSub

        Dropdown {
            id: methodDrop
            s: root.s
            options: {
                const out = [];
                for (const v of root.methodValues) {
                    const label = v === "hyprlock" ? "Hyprlock"
                        : (v === "swaylock" ? "swaylock" : "Quickshell");
                    out.push({ label: label, value: v });
                }
                return out;
            }
            value: root.methodValue
            onChipClicked: methodDrop.open = !methodDrop.open
            onPicked: (v) => Flags.lockMethod = v
        }
    }

    SettingsRow {
        id: fingerRow
        surface: root
        name: "Fingerprint unlock"
        icon: "lock"
        sub: "Enrolled with fprintd"
        visible: root.quickshellLock && root.fingerprintAvailable

        LinkToggle {
            s: root.s
            on: Flags.lockFingerprint
            onToggled: Flags.lockFingerprint = !Flags.lockFingerprint
        }
    }

    SettingsRow {
        id: faceRow
        surface: root
        name: "Face unlock"
        icon: "camera"
        sub: "Enrolled with Gaze"
        visible: root.quickshellLock && root.faceAvailable

        LinkToggle {
            s: root.s
            on: Flags.lockFace
            onToggled: Flags.lockFace = !Flags.lockFace
        }
    }

    SettingsRow {
        id: bgRow
        surface: root
        name: "Backdrop"
        icon: "wallpaper"
        visible: root.quickshellLock

        Dropdown {
            id: bgDrop
            s: root.s
            options: [
                { label: "Capture", value: "capture" },
                { label: "Wallpaper", value: "wallpaper" },
                { label: "Solid", value: "solid" }
            ]
            value: Flags.lockBackground
            onChipClicked: bgDrop.open = !bgDrop.open
            onPicked: (v) => Flags.lockBackground = v
        }
    }

    SettingsRow {
        id: blurRow
        surface: root
        name: "Blur"
        icon: "droplet"
        sub: "Background blur strength"
        visible: root.quickshellLock && Flags.lockBackground === "capture"

        Dropdown {
            id: blurDrop
            s: root.s
            options: [
                { label: "Off", value: 0 },
                { label: "Low", value: 32 },
                { label: "Med", value: 64 },
                { label: "High", value: 96 }
            ]
            value: Flags.lockBlur
            onChipClicked: blurDrop.open = !blurDrop.open
            onPicked: (v) => Flags.lockBlur = v
        }
    }

    SettingsRow {
        id: avatarRow
        surface: root
        name: "Avatar"
        icon: "dot"
        visible: root.quickshellLock

        LinkToggle {
            s: root.s
            on: Flags.lockShowAvatar
            onToggled: Flags.lockShowAvatar = !Flags.lockShowAvatar
        }
    }

    SettingsRow {
        id: avatarPathRow
        surface: root
        name: "Avatar image"
        icon: "wallpaper"
        visible: root.quickshellLock && Flags.lockShowAvatar
        sub: avatarPathRow.editing ? "" : root.avatarSub
        captionOnFocus: true

        property bool editing: false

        Item {
            width: avatarPathRow.editing ? avatarPathRow.width - 58 * root.s : 26 * root.s
            height: 26 * root.s

            TextInput {
                id: avatarInput
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.rightMargin: 12 * root.s
                anchors.verticalCenter: parent.verticalCenter
                visible: avatarPathRow.editing
                enabled: avatarPathRow.editing
                clip: true
                color: Theme.cream
                font.family: Theme.font
                font.pixelSize: 11 * root.s
                selectByMouse: true
                selectionColor: Theme.verm

                Keys.onPressed: (e) => {
                    if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                        root.endAvatarEdit(true, text);
                        e.accepted = true;
                    } else if (e.key === Qt.Key_Escape) {
                        root.endAvatarEdit(false, "");
                        e.accepted = true;
                    }
                }

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: avatarInput.text.length === 0
                    text: root.avatarStored !== "" ? root.avatarStored : root.avatarPlaceholder
                    elide: Text.ElideMiddle
                    color: Theme.faint
                    font.family: Theme.font
                    font.pixelSize: 11 * root.s
                }
            }

            GlyphIcon {
                anchors.centerIn: parent
                visible: !avatarPathRow.editing
                width: 15 * root.s
                height: 15 * root.s
                name: "wallpaper"
                color: avatarPathRow.focused ? Theme.cream : Theme.iconDim
                stroke: 1.7
            }
        }
    }

    SettingsRow {
        id: wifiRow
        surface: root
        name: "Wifi indicator"
        icon: "wifi"
        visible: root.quickshellLock

        LinkToggle {
            s: root.s
            on: Flags.lockShowWifi
            onToggled: Flags.lockShowWifi = !Flags.lockShowWifi
        }
    }

    SettingsRow {
        id: batteryRow
        surface: root
        name: "Battery indicator"
        icon: "bolt"
        visible: root.quickshellLock

        LinkToggle {
            s: root.s
            on: Flags.lockShowBattery
            onToggled: Flags.lockShowBattery = !Flags.lockShowBattery
        }
    }

    SettingsRow {
        id: mediaRow
        surface: root
        name: "Media player"
        icon: "music"
        visible: root.quickshellLock

        LinkToggle {
            s: root.s
            on: Flags.lockShowMedia
            onToggled: Flags.lockShowMedia = !Flags.lockShowMedia
        }
    }

}
