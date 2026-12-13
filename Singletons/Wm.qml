pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property string requested: {
        const v = Quickshell.env("UKISHIMA_WM");
        return v && v.length > 0 ? v : "auto";
    }

    readonly property string provider: {
        const niri = Quickshell.env("NIRI_SOCKET");
        const sig = Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE");

        if (niri && niri.length > 0)
            return "generic";
        if (requested === "hypr" || requested === "hyprland")
            return sig && sig.length > 0 ? "hypr" : "generic";
        if (requested === "generic" || requested === "niri")
            return "generic";
        return sig && sig.length > 0 ? "hypr" : "generic";
    }

    readonly property var impl: provider === "hypr" ? WmHyprland : WmGeneric

    readonly property string compositor: impl.compositor
    readonly property string keyboardLayoutName: impl.keyboardLayoutName || ""
    readonly property var caps: impl.caps

    readonly property var windows: impl.windows
    function focusedScreenName() {
        return impl.focusedScreen() || "";
    }

    function screenFocused(name) {
        const focused = focusedScreenName();
        return focused.length === 0 || focused === name;
    }

    function workspacesFor(output) {
        return impl.workspacesFor(output);
    }

    function activateWorkspace(ws) {
        impl.activateWorkspace(ws);
    }

    function activeWorkspaceName(output) {
        return impl.activeWorkspaceName(output);
    }

    function specialWorkspaceName(output) {
        return impl.specialWorkspaceName(output);
    }

    function fullscreenOn(output) {
        return impl.fullscreenOn(output);
    }

    function focusWindow(win) {
        impl.focusWindow(win);
    }

    function minimizeWindow(addr) {
        impl.minimizeWindow(addr);
    }

    function restoreWindow(arg) {
        impl.restoreWindow(arg);
    }

    function logout() {
        impl.logout();
    }

    function refresh() {
        impl.refresh();
    }
}
