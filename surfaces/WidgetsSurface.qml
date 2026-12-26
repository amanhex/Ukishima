pragma ComponentBehavior: Bound

import QtQuick
import "../Singletons"
import "../components"

SettingsSurface {
    id: root

    backSurface: "appcat"

    readonly property var designOptions: [
        { label: "Minimal", value: "minimal" },
        { label: "Glass", value: "glass" },
        { label: "Material", value: "material" },
        { label: "Paper", value: "paper" },
        { label: "Retro", value: "retro" },
        { label: "Brutal", value: "brutal" }
    ]
    readonly property var modeOptions: [
        { label: "Light", value: "light" },
        { label: "Dark", value: "dark" }
    ]

    function designValue(v) {
        if (v === "outline")
            return "minimal";
        if (v === "card")
            return "glass";
        if (v === "editorial")
            return "material";
        if (v === "aurora" || v === "gradient" || v === "neon")
            return "paper";
        if (v === "mono")
            return "retro";
        return v;
    }
    function cycleStyle(v) {
        var cur = root.designValue(v);
        var idx = -1;
        for (var i = 0; i < root.designOptions.length; i++)
            if (root.designOptions[i].value === cur)
                idx = i;
        return root.designOptions[(idx + 1) % root.designOptions.length].value;
    }
    function isWidgetDark(mode) {
        return mode !== "light";
    }

    readonly property var widgetDefs: [
        {
            key: "clock", name: "Clock", icon: "clock",
            get: function () { return Flags.widgetClock; },
            set: function (v) { Flags.widgetClock = v; },
            getMode: function () { return Flags.widgetClockMode; },
            setMode: function (v) { Flags.widgetClockMode = v; },
            getStyle: function () { return Flags.styleWidgetClock; },
            setStyle: function (v) { Flags.styleWidgetClock = v; }
        },
        {
            key: "calendar", name: "Calendar", icon: "grid",
            get: function () { return Flags.widgetCalendar; },
            set: function (v) { Flags.widgetCalendar = v; },
            getMode: function () { return Flags.widgetCalendarMode; },
            setMode: function (v) { Flags.widgetCalendarMode = v; },
            getStyle: function () { return Flags.styleWidgetCalendar; },
            setStyle: function (v) { Flags.styleWidgetCalendar = v; }
        },
        {
            key: "weather", name: "Weather", icon: "cloud",
            get: function () { return Flags.widgetWeather; },
            set: function (v) { Flags.widgetWeather = v; },
            getMode: function () { return Flags.widgetWeatherMode; },
            setMode: function (v) { Flags.widgetWeatherMode = v; },
            getStyle: function () { return Flags.styleWidgetWeather; },
            setStyle: function (v) { Flags.styleWidgetWeather = v; }
        },
        {
            key: "forecast", name: "Forecast", icon: "sun",
            get: function () { return Flags.widgetForecast; },
            set: function (v) { Flags.widgetForecast = v; },
            getMode: function () { return Flags.widgetForecastMode; },
            setMode: function (v) { Flags.widgetForecastMode = v; },
            getStyle: function () { return Flags.styleWidgetForecast; },
            setStyle: function (v) { Flags.styleWidgetForecast = v; }
        },
        {
            key: "media", name: "Now playing", icon: "music",
            get: function () { return Flags.widgetMedia; },
            set: function (v) { Flags.widgetMedia = v; },
            getMode: function () { return Flags.widgetMediaMode; },
            setMode: function (v) { Flags.widgetMediaMode = v; },
            getStyle: function () { return Flags.styleWidgetMedia; },
            setStyle: function (v) { Flags.styleWidgetMedia = v; }
        },
        {
            key: "battery", name: "Battery", icon: "bolt",
            get: function () { return Flags.widgetBattery; },
            set: function (v) { Flags.widgetBattery = v; },
            getMode: function () { return Flags.widgetBatteryMode; },
            setMode: function (v) { Flags.widgetBatteryMode = v; },
            getStyle: function () { return Flags.styleWidgetBattery; },
            setStyle: function (v) { Flags.styleWidgetBattery = v; }
        },
        {
            key: "system", name: "System monitor", icon: "monitor",
            get: function () { return Flags.widgetSystem; },
            set: function (v) { Flags.widgetSystem = v; },
            getMode: function () { return Flags.widgetSystemMode; },
            setMode: function (v) { Flags.widgetSystemMode = v; },
            getStyle: function () { return Flags.styleWidgetSystem; },
            setStyle: function (v) { Flags.styleWidgetSystem = v; }
        },
        {
            key: "uptime", name: "Uptime", icon: "computer",
            get: function () { return Flags.widgetUptime; },
            set: function (v) { Flags.widgetUptime = v; },
            getMode: function () { return Flags.widgetUptimeMode; },
            setMode: function (v) { Flags.widgetUptimeMode = v; },
            getStyle: function () { return Flags.styleWidgetUptime; },
            setStyle: function (v) { Flags.styleWidgetUptime = v; }
        },
        {
            key: "agenda", name: "Agenda", icon: "watch",
            get: function () { return Flags.widgetAgenda; },
            set: function (v) { Flags.widgetAgenda = v; },
            getMode: function () { return Flags.widgetAgendaMode; },
            setMode: function (v) { Flags.widgetAgendaMode = v; },
            getStyle: function () { return Flags.styleWidgetAgenda; },
            setStyle: function (v) { Flags.styleWidgetAgenda = v; }
        },
        {
            key: "notes", name: "Notes", icon: "clipboard",
            get: function () { return Flags.widgetNotes; },
            set: function (v) { Flags.widgetNotes = v; },
            getMode: function () { return Flags.widgetNotesMode; },
            setMode: function (v) { Flags.widgetNotesMode = v; },
            getStyle: function () { return Flags.styleWidgetNotes; },
            setStyle: function (v) { Flags.styleWidgetNotes = v; }
        },
        {
            key: "thermals", name: "Thermals", icon: "sparkles",
            get: function () { return Flags.widgetThermals; },
            set: function (v) { Flags.widgetThermals = v; },
            getMode: function () { return Flags.widgetThermalsMode; },
            setMode: function (v) { Flags.widgetThermalsMode = v; },
            getStyle: function () { return Flags.styleWidgetThermals; },
            setStyle: function (v) { Flags.styleWidgetThermals = v; }
        },
        {
            key: "storage", name: "Storage", icon: "folder",
            get: function () { return Flags.widgetStorage; },
            set: function (v) { Flags.widgetStorage = v; },
            getMode: function () { return Flags.widgetStorageMode; },
            setMode: function (v) { Flags.widgetStorageMode = v; },
            getStyle: function () { return Flags.styleWidgetStorage; },
            setStyle: function (v) { Flags.styleWidgetStorage = v; }
        },
        {
            key: "hackerNews", name: "Hacker News", icon: "link",
            get: function () { return Flags.widgetHackerNews; },
            set: function (v) { Flags.widgetHackerNews = v; },
            getMode: function () { return Flags.widgetHackerNewsMode; },
            setMode: function (v) { Flags.widgetHackerNewsMode = v; },
            getStyle: function () { return Flags.styleWidgetHackerNews; },
            setStyle: function (v) { Flags.styleWidgetHackerNews = v; }
        }
    ]
    readonly property var availableWidgets: root.widgetDefs.filter(function (d) {
        return d.key !== "battery" || Battery.present;
    })
    readonly property var widgetOptions: root.availableWidgets.map(function (d) {
        return { label: d.name, value: d.key, icon: d.icon };
    })
    property int selectedIndex: 0
    property bool expanded: true
    readonly property var current: root.availableWidgets.length > 0
        ? root.availableWidgets[((root.selectedIndex % root.availableWidgets.length) + root.availableWidgets.length) % root.availableWidgets.length]
        : null

    function stepWidget(dir) {
        if (root.availableWidgets.length < 2)
            return;
        root.selectedIndex = ((root.selectedIndex + dir) % root.availableWidgets.length + root.availableWidgets.length) % root.availableWidgets.length;
    }
    function selectWidget(key) {
        for (var i = 0; i < root.availableWidgets.length; i++)
            if (root.availableWidgets[i].key === key)
                root.selectedIndex = i;
    }
    function toggleExpanded() {
        root.expanded = !root.expanded;
    }
    function currentModeValue() {
        if (!root.current)
            return "dark";
        return root.isWidgetDark(root.current.getMode()) ? "dark" : "light";
    }
    function currentStyleValue() {
        if (!root.current)
            return "minimal";
        return root.designValue(root.current.getStyle());
    }

    readonly property var pageRows: {
        var list = [
            { item: masterRow, kind: "toggle", get: function () { return Flags.widgetsEnabled; }, set: function (v) { Flags.widgetsEnabled = v; } },
            { item: pickerRow, kind: "toggle", activate: function () { widgetDrop.open = true; } }
        ];
        if (root.expanded && root.current) {
            list.push({
                item: widgetRow, kind: "toggle",
                get: function () { return root.current.get(); },
                set: function (v) { root.current.set(v); }
            });
            list.push({
                item: modeRow, kind: "seg", vals: ["light", "dark"],
                get: function () { return root.currentModeValue(); },
                set: function (v) { if (root.current) root.current.setMode(v); }
            });
            list.push({
                item: styleRow, kind: "seg",
                activate: function () { if (root.current) root.current.setStyle(root.cycleStyle(root.current.getStyle())); }
            });
        }
        return list;
    }

    kbMoveHook: function (dir) {
        if (dir > 0 && !root.expanded && root.focusRowItem === pickerRow) {
            root.expanded = true;
            return true;
        }
        return false;
    }
    kbAdjustHook: function (dir) {
        root.stepWidget(dir);
        return true;
    }

    rows: root.pageRows

    glyph: "飾"
    title: "WIDGETS"
    showBack: true

    SettingsRow {
        id: masterRow
        surface: root
        name: "Show widgets"
        icon: "layers"
        sub: "Desktop overlay widgets"

        LinkToggle {
            s: root.s
            on: Flags.widgetsEnabled
            onToggled: Flags.widgetsEnabled = !Flags.widgetsEnabled
        }
    }

    SettingsRow {
        id: pickerRow
        surface: root
        name: "Widget"
        icon: "grid"
        last: !root.expanded

        Row {
            width: implicitWidth
            height: implicitHeight
            spacing: 4 * root.s

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 22 * root.s
                height: 22 * root.s
                radius: 7 * root.s
                color: prevHover.hovered ? Theme.frameBg : "transparent"

                GlyphIcon {
                    anchors.centerIn: parent
                    width: 13 * root.s
                    height: 13 * root.s
                    name: "chevron-left"
                    color: prevHover.hovered ? Theme.cream : Theme.iconDim
                    stroke: 2.0
                }
                HoverHandler { id: prevHover }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.stepWidget(-1)
                }
            }

            Dropdown {
                id: widgetDrop
                anchors.verticalCenter: parent.verticalCenter
                s: root.s
                options: root.widgetOptions
                value: root.current ? root.current.key : ""
                title: "Widget"
                desc: "Choose which widget to configure"
                onChipClicked: widgetDrop.open = !widgetDrop.open
                onPicked: (v) => root.selectWidget(v)
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 22 * root.s
                height: 22 * root.s
                radius: 7 * root.s
                color: nextHover.hovered ? Theme.frameBg : "transparent"

                GlyphIcon {
                    anchors.centerIn: parent
                    width: 13 * root.s
                    height: 13 * root.s
                    name: "chevron-right"
                    color: nextHover.hovered ? Theme.cream : Theme.iconDim
                    stroke: 2.0
                }
                HoverHandler { id: nextHover }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.stepWidget(1)
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 22 * root.s
                height: 22 * root.s
                radius: 7 * root.s
                color: expandHover.hovered ? Theme.frameBg : "transparent"

                GlyphIcon {
                    anchors.centerIn: parent
                    width: 12 * root.s
                    height: 12 * root.s
                    name: root.expanded ? "chevron-up" : "chevron-down"
                    color: expandHover.hovered ? Theme.cream : Theme.iconDim
                    stroke: 2.0
                }
                HoverHandler { id: expandHover }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleExpanded()
                }
            }
        }
    }

    SettingsRow {
        id: widgetRow
        surface: root
        visible: root.expanded && root.current !== null
        enabled: Flags.widgetsEnabled
        opacity: Flags.widgetsEnabled ? 1 : 0.35
        name: root.current ? root.current.name : ""
        icon: root.current ? root.current.icon : "layers"

        LinkToggle {
            s: root.s
            on: root.current ? root.current.get() : false
            onToggled: if (root.current) root.current.set(!root.current.get())
        }
    }

    SettingsRow {
        id: modeRow
        surface: root
        visible: root.expanded && root.current !== null
        enabled: Flags.widgetsEnabled
        opacity: Flags.widgetsEnabled ? 1 : 0.35
        name: "Mode"
        icon: "sun"

        Dropdown {
            id: modeDrop
            s: root.s
            options: root.modeOptions
            value: root.currentModeValue()
            title: "Mode"
            desc: "Appearance for this widget"
            onChipClicked: modeDrop.open = !modeDrop.open
            onPicked: (v) => { if (root.current) root.current.setMode(v); }
        }
    }

    SettingsRow {
        id: styleRow
        surface: root
        visible: root.expanded && root.current !== null
        enabled: Flags.widgetsEnabled
        opacity: Flags.widgetsEnabled ? 1 : 0.35
        name: "Style"
        icon: "palette"
        last: true

        Dropdown {
            id: styleDrop
            s: root.s
            options: root.designOptions
            value: root.currentStyleValue()
            title: "Style"
            desc: "Widget design"
            onChipClicked: styleDrop.open = !styleDrop.open
            onPicked: (v) => { if (root.current) root.current.setStyle(v); }
        }
    }
}
