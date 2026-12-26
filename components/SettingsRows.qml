pragma ComponentBehavior: Bound

import QtQuick

QtObject {
    id: root

    property bool active: true

    property var rows: []

    property Item focusRowItem: null

    property int kbIndex: -1

    signal requestSurface(string name)

    onActiveChanged: if (!active) {
        root.closeMenus(null);
        root.clear();
    }

    onRowsChanged: {
        if (root.kbIndex >= root.rows.length
            || (root.focusRowItem !== null && root.rowIndexOf(root.focusRowItem) < 0))
            root.clear();
    }

    function clear() {
        root.focusRowItem = null;
        root.kbIndex = -1;
    }

    function rowIndexOf(item) {
        for (var i = 0; i < root.rows.length; i++)
            if (root.rows[i].item === item)
                return i;
        return -1;
    }

    function segCycle(r, dir) {
        var n = r.vals.length;
        var i = r.vals.indexOf(r.get());
        r.set(r.vals[(((i < 0 ? 0 : i) + dir) % n + n) % n]);
    }

    function kbMove(dir) {
        if (!root.rows.length)
            return;
        root.kbIndex = Math.max(0, Math.min(root.rows.length - 1, (root.kbIndex < 0 ? 0 : root.kbIndex + dir)));
        root.focusRowItem = root.rows[root.kbIndex].item;
    }

    function kbAdjust(dir) {
        if (!root.rows.length)
            return;
        if (root.kbIndex < 0) {
            root.kbIndex = 0;
            root.focusRowItem = root.rows[0].item;
        }
        var r = root.rows[root.kbIndex];
        if (r.kind === "seg")
            root.segCycle(r, dir);
        else if (r.kind === "toggle")
            r.set(dir > 0);
    }

    function kbActivate() {
        if (root.kbIndex < 0)
            return;
        var r = root.rows[root.kbIndex];
        if (r.activate)
            r.activate();
        else if (r.kind === "toggle")
            r.set(!r.get());
        else if (r.kind === "nav")
            root.requestSurface(r.surface);
        else if (r.kind === "seg")
            root.segCycle(r, 1);
    }

    function closeControl(item) {
        if (!item || !item.children)
            return;
        for (var i = 0; i < item.children.length; i++) {
            var c = item.children[i];
            if (c.open === true)
                c.open = false;
            root.closeControl(c);
        }
    }

    function closeMenus(except) {
        for (var i = 0; i < root.rows.length; i++) {
            var row = root.rows[i].item;
            if (row === undefined || row === except)
                continue;
            var ctl = row.control;
            if (ctl === undefined || ctl.length === undefined)
                continue;
            for (var j = 0; j < ctl.length; j++)
                root.closeControl(ctl[j]);
        }
    }

    function activateRow(item) {
        root.closeMenus(item);
        var idx = root.rowIndexOf(item);
        if (idx < 0)
            return;
        root.kbIndex = idx;
        root.focusRowItem = item;
        var r = root.rows[idx];
        if (r.activate)
            r.activate();
        else if (r.kind === "toggle")
            r.set(!r.get());
        else if (r.kind === "nav")
            root.requestSurface(r.surface);
        else if (r.kind === "seg")
            root.segCycle(r, 1);
    }

    function reportRowHover(item, hovered) {
        if (hovered) {
            root.focusRowItem = item;
            root.kbIndex = root.rowIndexOf(item);
        }
    }
}
