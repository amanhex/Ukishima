pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../Singletons"
import "../components"

SettingsSurface {
    id: root

    backSurface: ""

    rows: []

    readonly property string facePath: {
        if (!Flags.lockShowAvatar)
            return "";
        const t = String(Flags.lockAvatarPath || "").trim();
        if (t === "")
            return "";
        if (t === "~")
            return Quickshell.env("HOME");
        if (t.indexOf("~/") === 0)
            return (Quickshell.env("HOME") || "") + t.slice(1);
        return t;
    }


    property string distro: ""
    property string distroId: ""
    FileView {
        id: osRelease
        path: "file:///etc/os-release"
        printErrors: false
        onLoaded: {
            const t = osRelease.text();
            let name = "", id = "";
            const lines = t.split("\n");
            for (const line of lines) {
                if (line.indexOf("PRETTY_NAME=") === 0)
                    name = line.slice(12).replace(/^"|"$/g, "");
                else if (line.indexOf("NAME=") === 0 && name === "")
                    id = line.slice(5).replace(/^"|"$/g, "");
                else if (line.indexOf("ID=") === 0)
                    root.distroId = line.slice(3).replace(/^"|"$/g, "").toLowerCase();
            }
            root.distro = name !== "" ? name : id;
        }
    }

    readonly property var distroGlyphs: ({
        "cachyos": 0xf385, "arch": 0xf303, "ubuntu": 0xf31b, "debian": 0xf306,
        "fedora": 0xf30a, "nixos": 0xf313, "manjaro": 0xf312, "garuda": 0xf337,
        "void": 0xf32e, "kali": 0xf327, "linuxmint": 0xf30e, "elementary": 0xf309,
        "solus": 0xf32d, "parrot": 0xf329, "slackware": 0xf318, "gentoo": 0xf30d,
        "centos": 0xf304, "alpine": 0xf300, "mx": 0xf33f, "pop": 0xf32a,
        "zorin": 0xf32f, "opensuse-tumbleweed": 0xf37d, "tumbleweed": 0xf37d,
        "opensuse-leap": 0xf37e, "leap": 0xf37e, "opensuse": 0xf314
    })
    readonly property string distroGlyph: String.fromCodePoint(
        root.distroGlyphs[root.distroId] !== undefined ? root.distroGlyphs[root.distroId] : 0xf31a)

    property string hostName: ""
    FileView {
        id: etcHostname
        path: "file:///etc/hostname"
        printErrors: false
        onLoaded: root.hostName = etcHostname.text().trim()
    }

    property string kernel: ""
    Process {
        running: true
        command: ["uname", "-r"]
        stdout: SplitParser { onRead: (line) => root.kernel = line.trim() }
    }

    readonly property string shellName: {
        const sh = Quickshell.env("SHELL") || "";
        const i = sh.lastIndexOf("/");
        return i >= 0 ? sh.slice(i + 1) : sh;
    }
    readonly property string userName: Quickshell.env("USER") || Quickshell.env("LOGNAME") || ""
    readonly property string wmName: Quickshell.env("XDG_CURRENT_DESKTOP") || (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ? "Hyprland" : "")

    property string gpuRaw: ""
    Process {
        running: true
        command: ["sh", "-c", "lspci 2>/dev/null | grep -iE 'VGA|3D controller|Display controller' | head -n 1"]
        stdout: SplitParser { onRead: (line) => root.gpuRaw = line.trim() }
    }
    readonly property string gpu: {
        let t = root.gpuRaw.replace(/^[0-9a-fA-F:.]+\s+.*?:\s*/, "");
        t = t.replace(/^(Advanced Micro Devices,?\s*Inc\.?(\s*\[AMD\/ATI\])?|NVIDIA Corporation|Intel Corporation)\s*/i, "");
        t = t.replace(/\s*\(rev\s+[^)]*\)\s*$/i, "");
        return t.trim();
    }

    property real uptimeSec: 0
    FileView {
        id: procUptime
        path: "file:///proc/uptime"
        printErrors: false
        onLoaded: {
            const v = parseFloat(procUptime.text().split(" ")[0]);
            if (!isNaN(v))
                root.uptimeSec = v;
        }
    }
    readonly property string uptime: {
        let s = Math.floor(root.uptimeSec);
        const d = Math.floor(s / 86400); s -= d * 86400;
        const h = Math.floor(s / 3600);  s -= h * 3600;
        const m = Math.floor(s / 60);
        if (d > 0) return d + "d " + h + "h";
        if (h > 0) return h + "h " + m + "m";
        return m + "m";
    }

    property string pkgCount: ""
    Process {
        running: true
        command: ["sh", "-c", "if command -v pacman >/dev/null; then pacman -Q | wc -l; elif command -v dpkg-query >/dev/null; then dpkg-query -f '${binary:Package}\\n' -W | wc -l; elif command -v rpm >/dev/null; then rpm -qa | wc -l; fi"]
        stdout: SplitParser { onRead: (line) => root.pkgCount = line.trim() }
    }

    property string cpu: ""
    FileView {
        id: procCpuinfo
        path: "file:///proc/cpuinfo"
        printErrors: false
        onLoaded: {
            const m = procCpuinfo.text().match(/model name\s*:\s*(.+)/);
            if (!m)
                return;
            let name = m[1].trim();
            name = name.replace(/^(AMD|Intel|Apple|AuthenticAMD)\s+/i, "");
            name = name.replace(/\s+with\s+.*(Graphics|graphics)$/i, "");
            root.cpu = name;
        }
    }

    property string memUsed: ""
    FileView {
        id: procMeminfo
        path: "file:///proc/meminfo"
        printErrors: false
        onLoaded: {
            const t = procMeminfo.text();
            const m1 = t.match(/MemTotal:\s+(\d+)/);
            const m2 = t.match(/MemAvailable:\s+(\d+)/);
            if (m1 && m2) {
                const total = parseInt(m1[1], 10) / 1048576;
                const used = (parseInt(m1[1], 10) - parseInt(m2[1], 10)) / 1048576;
                root.memUsed = used.toFixed(1) + " / " + total.toFixed(1) + " GiB";
            }
        }
    }

    property string diskUsed: ""
    Process {
        running: true
        command: ["sh", "-c", "df -B1 / | awk 'NR==2 {printf \"%.1f / %.1f GiB\", $3/1073741824, $2/1073741824}'"]
        stdout: SplitParser { onRead: (line) => root.diskUsed = line.trim() }
    }

    glyph: "我"
    title: "PROFILE"
    showBack: true
    headerGap: 8 * root.s

    Item {
        anchors.left: parent.left
        anchors.leftMargin: 18 * root.s
        anchors.right: parent.right
        anchors.rightMargin: 18 * root.s
        implicitHeight: Math.max(avatarCol.implicitHeight, factsCol.implicitHeight)

        Column {
            id: avatarCol
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8 * root.s
            width: 84 * root.s

            ClippingRectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 72 * root.s
                height: 72 * root.s
                radius: 36 * root.s
                color: Theme.frameBg

                Image {
                    id: faceImg
                    anchors.fill: parent
                    source: root.facePath !== "" ? "file://" + root.facePath : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                    sourceSize: Qt.size(144 * root.s, 144 * root.s)
                }

                Text {
                    anchors.centerIn: parent
                    visible: !faceImg.visible
                    text: "\uf007"
                    color: Theme.iconDim
                    font.family: "JetBrainsMono NFM"
                    font.pixelSize: 22 * root.s
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.userName
                color: Theme.cream
                font.family: Theme.font
                font.pixelSize: 13 * root.s
                font.weight: Font.Medium
                elide: Text.ElideRight
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
            }
        }

        Column {
            id: factsCol
            anchors.left: avatarCol.right
            anchors.leftMargin: 20 * root.s
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10 * root.s

            component Fact: Item {
                required property var modelData
                width: parent.width
                implicitHeight: valueText.implicitHeight

                Text {
                    id: labelText
                    text: modelData.label
                    color: Theme.faint
                    font.family: Theme.font
                    font.pixelSize: 10.5 * root.s
                    font.letterSpacing: 1 * root.s
                    width: 64 * root.s
                    anchors.left: parent.left
                    anchors.baseline: valueText.baseline
                }
                Text {
                    id: valueText
                    anchors.left: parent.left
                    anchors.leftMargin: 64 * root.s + 8 * root.s
                    anchors.right: parent.right
                    anchors.top: parent.top
                    text: modelData.value !== "" ? modelData.value : "—"
                    color: Theme.subtle
                    font.family: Theme.font
                    font.pixelSize: 12.5 * root.s
                    elide: Text.ElideRight
                }
            }

            Row {
                spacing: 8 * root.s
                Text {
                    text: root.distroGlyph
                    color: Theme.cream
                    font.family: "JetBrainsMono NFM"
                    font.pixelSize: 26 * root.s
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: root.distro !== "" ? root.distro : "—"
                    color: Theme.cream
                    font.family: Theme.font
                    font.pixelSize: 15 * root.s
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    width: parent.width - 26 * root.s - 8 * root.s
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Row {
                spacing: 20 * root.s
                width: parent.width

                Column {
                    spacing: 7 * root.s
                    width: (parent.width - 20 * root.s) / 2
                    Repeater {
                        model: [
                            { label: "HOSTNAME", value: root.hostName },
                            { label: "KERNEL",   value: root.kernel },
                            { label: "WM",       value: root.wmName },
                            { label: "SHELL",    value: root.shellName },
                            { label: "UPTIME",   value: root.uptime }
                        ]
                        delegate: Fact {}
                    }
                }

                Column {
                    spacing: 7 * root.s
                    width: (parent.width - 20 * root.s) / 2
                    Repeater {
                        model: [
                            { label: "CPU",      value: root.cpu },
                            { label: "GPU",      value: root.gpu },
                            { label: "PACKAGES", value: root.pkgCount },
                            { label: "MEMORY",   value: root.memUsed },
                            { label: "DISK",     value: root.diskUsed }
                        ]
                        delegate: Fact {}
                    }
                }
            }
        }
    }

}
