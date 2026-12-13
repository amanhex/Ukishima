
function surfaces(slots) {
    var out = ["media", "timer"];
    for (var i = 0; i < slots.length; i++) {
        var name = slots[i];
        if (name && out.indexOf(name) < 0)
            out.push(name);
    }
    return out;
}

function next(list, cur) {
    var i = list.indexOf(cur);
    if (i < 0)
        return list[0];
    return i + 1 < list.length ? list[i + 1] : "";
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = { surfaces: surfaces, next: next };
}
