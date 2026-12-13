pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    property var pills: []

    function register(p) {
        if (root.pills.indexOf(p) >= 0)
            return;
        root.pills = root.pills.concat([p]);
    }

    function unloadClosed() {
        var list = root.pills;
        for (var i = 0; i < list.length; i++)
            if (list[i] && list[i].unloadClosedSurfaces)
                list[i].unloadClosedSurfaces();
    }
}