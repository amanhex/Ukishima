
function visibleApps(entries) {
    var out = [];
    for (var i = 0; i < entries.length; i++)
        if (entries[i] && !entries[i].noDisplay) out.push(entries[i]);
    return out;
}

function byId(entries, id, needIcon) {
    if (!id) return null;
    var q = String(id).toLowerCase();
    for (var i = 0; i < entries.length; i++) {
        var e = entries[i];
        if (e && e.id && e.id.toLowerCase() === q && (!needIcon || e.icon))
            return e;
    }
    return null;
}

function byIdLoose(entries, id) {
    var e = byId(entries, id);
    if (e || !id) return e;
    var q = String(id).toLowerCase();
    return q.endsWith(".desktop") ? byId(entries, q.slice(0, -8)) : null;
}

function resolvePins(entries, pins) {
    var out = [];
    for (var i = 0; i < pins.length; i++) {
        var e = byIdLoose(entries, pins[i]);
        if (e) out.push(e.id);
    }
    return out;
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = { visibleApps, byId, byIdLoose, resolvePins };
}
