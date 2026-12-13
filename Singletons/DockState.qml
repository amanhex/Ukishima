pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    property bool empty: true

    property var sessionOrder: ({})
    property int sessionCounter: 0

    function ordinalOf(key) {
        if (!key)
            return 2147483647;
        var o = root.sessionOrder[key];
        if (o === undefined) {
            root.sessionCounter += 1;
            o = root.sessionCounter;
            root.sessionOrder[key] = o;
        }
        return o;
    }
}