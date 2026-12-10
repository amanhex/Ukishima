/**
 * Clipboard pinned snippets. A text pin is the text itself, not a cliphist id:
 * ids die with a wipe, and the whole point of a pin is to survive one. An image
 * pin is a decoded copy on disk plus the little metadata the row needs, with
 * `srcId` keeping it tied to the history entry it came from. The list is
 * ordered newest first and capped by `limit`.
 *
 * `merge()` builds the rows the surface shows: pins first (tagged `pinned`),
 * then history entries, with a history row skipped when the same text is
 * already pinned (or when an image pin already covers that entry) so nothing
 * appears twice. Filtering is a plain case-insensitive substring match.
 */

function normalize(list) {
    var out = [];
    var seenText = {};
    var seenImage = {};
    if (!Array.isArray(list))
        return out;
    for (var i = 0; i < list.length; i++) {
        var item = list[i];
        if (typeof item === "string") {
            if (item.length === 0 || seenText[item])
                continue;
            seenText[item] = true;
            out.push(item);
            continue;
        }
        if (!item || item.kind !== "image" || typeof item.file !== "string" || item.file.length === 0)
            continue;
        var src = item.srcId === undefined || item.srcId === null ? "" : String(item.srcId);
        var key = src + "|" + item.file;
        if (seenImage[key])
            continue;
        seenImage[key] = true;
        out.push({
            kind: "image",
            srcId: src,
            file: item.file,
            label: typeof item.label === "string" ? item.label : "",
            sizeLabel: typeof item.sizeLabel === "string" ? item.sizeLabel : "",
            mime: typeof item.mime === "string" ? item.mime : ""
        });
    }
    return out;
}

function isPinned(list, text) {
    for (var i = 0; i < list.length; i++)
        if (list[i] === text)
            return true;
    return false;
}

/** Add the text to the front, or drop it when it is already pinned. */
function toggle(list, text, limit) {
    var cur = normalize(list);
    text = typeof text === "string" ? text : "";
    if (text.length === 0)
        return cur;
    for (var i = 0; i < cur.length; i++) {
        if (cur[i] === text) {
            cur.splice(i, 1);
            return cur;
        }
    }
    cur.unshift(text);
    return cur.slice(0, limit || 20);
}

function imageFor(list, id) {
    var src = String(id);
    for (var i = 0; i < list.length; i++) {
        var p = list[i];
        if (p && p.kind === "image" && p.srcId === src)
            return p;
    }
    return null;
}

/** Replace a pin for the same source entry (the decoded file is fresh). */
function addImage(list, pin, limit) {
    var clean = normalize([pin]);
    if (clean.length === 0)
        return normalize(list);
    var cur = normalize(list).filter(function(p) {
        return !(p && p.kind === "image" && p.srcId === clean[0].srcId);
    });
    cur.unshift(clean[0]);
    return cur.slice(0, limit || 20);
}

function removeImage(list, id) {
    var src = String(id);
    return normalize(list).filter(function(p) {
        return !(p && p.kind === "image" && p.srcId === src);
    });
}

/** Pins first, then history; a row already represented by a pin is skipped. */
function merge(history, pins, query) {
    var q = (query || "").trim().toLowerCase();
    var clean = normalize(pins);
    var pinnedText = {};
    var pinnedImage = {};
    var out = [];
    for (var i = 0; i < clean.length; i++) {
        var pin = clean[i];
        var hay;
        if (typeof pin === "string") {
            pinnedText[pin] = true;
            hay = pin;
            if (q.length === 0 || hay.toLowerCase().indexOf(q) !== -1)
                out.push({
                    id: "pin:" + i,
                    pinned: true,
                    isImage: false,
                    preview: pin,
                    label: "",
                    sizeLabel: "",
                    thumb: "",
                    pinText: pin
                });
        } else {
            pinnedImage[pin.srcId] = pin;
            hay = pin.label + " " + pin.sizeLabel;
            if (q.length === 0 || hay.toLowerCase().indexOf(q) !== -1)
                out.push({
                    id: "pin:" + i,
                    pinned: true,
                    isImage: true,
                    preview: "",
                    label: pin.label,
                    sizeLabel: pin.sizeLabel,
                    thumb: pin.file,
                    srcId: pin.srcId,
                    mime: pin.mime
                });
        }
    }
    for (var j = 0; j < history.length; j++) {
        var e = history[j];
        if (!e)
            continue;
        if (e.isImage) {
            var p = pinnedImage[String(e.id)];
            if (p && p.label === e.label && p.sizeLabel === e.sizeLabel)
                continue;
        } else if (pinnedText[e.preview]) {
            continue;
        }
        var entryHay = (e.isImage ? e.label + " " + e.sizeLabel : e.preview).toLowerCase();
        if (q.length > 0 && entryHay.indexOf(q) === -1)
            continue;
        out.push(e);
    }
    return out;
}

if (typeof module !== "undefined" && module.exports)
    module.exports = {
        normalize: normalize,
        isPinned: isPinned,
        toggle: toggle,
        imageFor: imageFor,
        addImage: addImage,
        removeImage: removeImage,
        merge: merge
    };
