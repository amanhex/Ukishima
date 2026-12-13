
function locate(notes, slug, current) {
    for (var i = 0; i < notes.length; i++)
        if (notes[i].slug === slug) return i;
    return current >= notes.length ? Math.max(0, notes.length - 1) : current;
}

function noteAt(notes, index) {
    return notes[index] || null;
}

function open(host, notes, index) {
    var note = noteAt(notes, index);
    if (note) host.openNote(note.slug);
    else host.openCreate();
}

function remove(scratch, notes, index) {
    var note = noteAt(notes, index);
    if (note) scratch.remove(note.slug);
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = { locate, noteAt, open, remove };
}
