pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/ukishima"
    readonly property string eventsFile: root.stateDir + "/events.json"
    readonly property string legacyEventsFile: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/pill/events.json"
    property bool migrationAttempted: false

    property var events: []
    property int nextId: 1

    readonly property var birthdayRe: /geburtstag|geb\.|birthday|b-?day|🎂|cumplea|anniversaire|compleanno|anivers|verjaardag|рожд|誕生|생일|urodziny|do[ğg]um/i

    function isBirthday(t) {
        return root.birthdayRe.test(t || "");
    }

    function reloadEvents() {
        var arr = [];
        try {
            var t = file.text();
            if (t && t.trim().length > 0) {
                var parsed = JSON.parse(t);
                if (Array.isArray(parsed))
                    arr = parsed;
            }
        } catch (e) {
            arr = [];
        }
        var maxId = 0;
        var healed = false;
        for (var i = 0; i < arr.length; i++) {
            var n = Number(arr[i].id);
            if (n > maxId)
                maxId = n;
            var e = arr[i];
            if (e.recur === undefined) {
                e.recur = e.yearly === true ? "year" : (root.isBirthday(e.text) ? "year" : "");
                delete e.yearly;
                healed = true;
            }
        }
        root.nextId = maxId + 1;
        root.events = arr;
        if (healed)
            root.persist();
    }

    function persist() {
        file.setText(JSON.stringify(root.events));
    }

    function lastDay(e) {
        return e.endDate && e.endDate.length > 0 ? e.endDate : e.date;
    }

    function covers(e, dateStr) {
        if (e.recur === "year")
            return dateStr.slice(5) === e.date.slice(5);
        if (e.recur === "month")
            return dateStr.slice(8) === e.date.slice(8);
        return dateStr >= e.date && dateStr <= root.lastDay(e);
    }

    function forDate(dateStr) {
        var out = root.events.filter(function (e) { return root.covers(e, dateStr); });
        out.sort(function (a, b) {
            var at = a.time || "";
            var bt = b.time || "";
            if (at === bt)
                return 0;
            if (at === "")
                return -1;
            if (bt === "")
                return 1;
            return at < bt ? -1 : 1;
        });
        return out;
    }

    function hasEvents(dateStr) {
        for (var i = 0; i < root.events.length; i++) {
            if (root.covers(root.events[i], dateStr))
                return true;
        }
        return false;
    }

    function add(dateStr, endDate, time, endTime, text, recur) {
        var next = root.events.slice();
        next.push({
            id: root.nextId,
            date: dateStr,
            endDate: endDate || "",
            time: time || "",
            endTime: endTime || "",
            text: text || "",
            recur: recur || ""
        });
        root.nextId += 1;
        root.events = next;
        root.persist();
        root.armReminder();
    }

    function remove(id) {
        root.events = root.events.filter(function (e) { return e.id !== id; });
        root.persist();
        root.armReminder();
    }


    property var armedFor: null
    readonly property int maxTimerMs: 2147483647

    readonly property string allDayReminderTime: "0:00"

    function stampAt(time, y, m, d) {
        var p = (time || "0:00").split(":");
        return new Date(y, m, d, Number(p[0]), Number(p[1]), 0, 0).getTime();
    }

    function dayParts(key) {
        return { y: Number(key.slice(0, 4)), m: Number(key.slice(5, 7)) - 1,
                 d: Number(key.slice(8, 10)) };
    }

    function dayKey(p) {
        var mm = p.m + 1;
        return p.y + "-" + (mm < 10 ? "0" + mm : "" + mm)
            + "-" + (p.d < 10 ? "0" + p.d : "" + p.d);
    }

    function nextDayKey(key) {
        var p = root.dayParts(key);
        var d = new Date(p.y, p.m, p.d + 1);
        return root.dayKey({ y: d.getFullYear(), m: d.getMonth(), d: d.getDate() });
    }

    function periodDay(e, refMs) {
        var p = root.dayParts(e.date);
        if (e.recur === "year") {
            var y = p.y;
            while (root.stampAt("0:00", y, p.m, p.d) <= refMs)
                y += 1;
            return { y: y, m: p.m, d: p.d };
        }
        var now = new Date(refMs);
        if (root.stampAt("0:00", now.getFullYear(), now.getMonth(), p.d) <= refMs)
            return { y: now.getFullYear(), m: now.getMonth() + 1, d: p.d };
        return { y: now.getFullYear(), m: now.getMonth(), d: p.d };
    }

    function nextInstants(e, refMs) {
        if (e.time && e.time.length > 0) {
            if (e.recur === "") {
                var start = root.dayParts(e.date);
                var last = e.endDate && e.endDate.length > 0
                    ? root.dayParts(e.endDate) : start;
                var inst = [];
                var ats = root.stampAt(e.time, start.y, start.m, start.d);
                if (ats > refMs)
                    inst.push({ kind: "start", at: ats });
                if (e.endTime && e.endTime.length > 0) {
                    var ate = root.stampAt(e.endTime, last.y, last.m, last.d);
                    if (ate > refMs)
                        inst.push({ kind: "end", at: ate });
                }
                return inst;
            }
            var day = root.containingDay(e, refMs);
            var out = [];
            var a = root.stampAt(e.time, day.y, day.m, day.d);
            if (a > refMs)
                out.push({ kind: "start", at: a });
            if (e.endTime && e.endTime.length > 0) {
                var b = root.stampAt(e.endTime, day.y, day.m, day.d);
                if (b > refMs)
                    out.push({ kind: "end", at: b });
            }
            if (out.length > 0)
                return out;
            var day2 = root.periodDay(e, refMs);
            var out2 = [];
            var a2 = root.stampAt(e.time, day2.y, day2.m, day2.d);
            if (a2 > refMs)
                out2.push({ kind: "start", at: a2 });
            if (e.endTime && e.endTime.length > 0) {
                var b2 = root.stampAt(e.endTime, day2.y, day2.m, day2.d);
                if (b2 > refMs)
                    out2.push({ kind: "end", at: b2 });
            }
            return out2;
        }

        if (e.recur !== "") {
            var d1 = root.periodDay(e, refMs);
            var at1 = root.stampAt(root.allDayReminderTime, d1.y, d1.m, d1.d);
            return at1 > refMs ? [{ kind: "allday", at: at1 }] : [];
        }
        var startKey = e.date;
        var endKey = root.lastDay(e);
        var now = new Date(refMs);
        var todayKey = root.dayKey({
            y: now.getFullYear(), m: now.getMonth(), d: now.getDate()
        });
        var cand, todayAt;
        if (todayKey < startKey) {
            cand = startKey;
        } else if (todayKey <= endKey) {
            todayAt = root.stampAt(root.allDayReminderTime,
                now.getFullYear(), now.getMonth(), now.getDate());
            cand = todayAt > refMs ? todayKey : root.nextDayKey(todayKey);
            if (cand > endKey)
                return [];
        } else {
            return [];
        }
        var p2 = root.dayParts(cand);
        var at2 = root.stampAt(root.allDayReminderTime, p2.y, p2.m, p2.d);
        return at2 > refMs ? [{ kind: "allday", at: at2 }] : [];
    }

    function containingDay(e, refMs) {
        var p = root.dayParts(e.date);
        if (e.recur === "year")
            return { y: new Date(refMs).getFullYear(), m: p.m, d: p.d };
        var now = new Date(refMs);
        return { y: now.getFullYear(), m: now.getMonth(), d: p.d };
    }

    function containingInstants(e, refMs) {
        if (e.time && e.time.length > 0) {
            if (e.recur === "") {
                var start = root.dayParts(e.date);
                var last = e.endDate && e.endDate.length > 0
                    ? root.dayParts(e.endDate) : start;
                var out = [{ kind: "start",
                             at: root.stampAt(e.time, start.y, start.m, start.d) }];
                if (e.endTime && e.endTime.length > 0)
                    out.push({ kind: "end",
                               at: root.stampAt(e.endTime, last.y, last.m, last.d) });
                return out;
            }
            var day = root.containingDay(e, refMs);
            var list = [];
            list.push({ kind: "start",
                        at: root.stampAt(e.time, day.y, day.m, day.d) });
            if (e.endTime && e.endTime.length > 0)
                list.push({ kind: "end",
                            at: root.stampAt(e.endTime, day.y, day.m, day.d) });
            return list;
        }
        if (e.recur !== "") {
            var d1 = root.containingDay(e, refMs);
            return [{ kind: "allday",
                      at: root.stampAt(root.allDayReminderTime, d1.y, d1.m, d1.d) }];
        }
        var now = new Date(refMs);
        var todayKey = root.dayKey({
            y: now.getFullYear(), m: now.getMonth(), d: now.getDate()
        });
        if (todayKey >= e.date && todayKey <= root.lastDay(e)) {
            var p = root.dayParts(todayKey);
            return [{ kind: "allday",
                      at: root.stampAt(root.allDayReminderTime, p.y, p.m, p.d) }];
        }
        return [];
    }

    function notify(e, kind) {
        var body = kind === "start" ? "Starts · " + (e.time || "")
            : kind === "end" ? "Ends · " + (e.endTime || "")
            : "All day";
        remProc.command = ["notify-send", "-a", "Ukishima",
                           e.text || "Event", body];
        remProc.running = true;
    }

    function armReminder() {
        var now = Date.now();
        var soon = null;
        for (var i = 0; i < root.events.length; i++) {
            var list = root.nextInstants(root.events[i], now);
            for (var j = 0; j < list.length; j++) {
                if (soon === null || list[j].at < soon.at)
                    soon = list[j];
            }
        }
        if (soon === null) {
            remTimer.stop();
            root.armedFor = null;
            return;
        }
        root.armedFor = soon;
        var delay = soon.at - now;
        remTimer.cappedWake = delay > root.maxTimerMs;
        remTimer.interval = remTimer.cappedWake ? root.maxTimerMs : delay;
        remTimer.start();
    }

    Timer {
        id: remTimer
        repeat: false
        property bool cappedWake: false

        onTriggered: {
            var t = root.armedFor;
            if (!remTimer.cappedWake && t) {
                for (var i = 0; i < root.events.length; i++) {
                    var e = root.events[i];
                    var list = root.containingInstants(e, t.at);
                    for (var j = 0; j < list.length; j++)
                        if (list[j].at === t.at)
                            root.notify(e, list[j].kind);
                }
            }
            root.armReminder();
        }
    }

    Process {
        id: remProc
    }

    FileView {
        id: file
        path: root.eventsFile
        blockLoading: true
        printErrors: false

        onLoaded: {
            root.reloadEvents();
            root.armReminder();
        }

        onLoadFailed: function (error) {
            if (error !== FileViewError.FileNotFound || root.migrationAttempted)
                return;
            root.migrationAttempted = true;
            migrateEvents.running = true;
        }
    }

    Process {
        id: migrateEvents
        command: ["sh", "-c",
            "dir=$1; target=$2; legacy=$3; mkdir -p -- \"$dir\" || exit 1; "
            + "if [ -e \"$target\" ]; then exit 0; "
            + "elif [ -f \"$legacy\" ]; then cp -n -- \"$legacy\" \"$target\"; "
            + "else (set -C; printf '[]' > \"$target\") 2>/dev/null || true; fi",
            "ukishima-events-migrate", root.stateDir, root.eventsFile, root.legacyEventsFile]
        onExited: function (exitCode) {
            if (exitCode === 0)
                file.reload();
        }
    }
}
