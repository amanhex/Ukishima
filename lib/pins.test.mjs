import { createRequire } from "node:module";
const require = createRequire(import.meta.url);
const { normalize, isPinned, toggle, imageFor, addImage, removeImage, merge } = require("./pins.js");

let failed = 0;
function eq(actual, expected, msg) {
    const a = JSON.stringify(actual);
    const e = JSON.stringify(expected);
    if (a === e) {
        console.log(`PASS ${msg}`);
    } else {
        console.log(`FAIL ${msg}: got ${a}, want ${e}`);
        failed++;
    }
}

const imagePin = {
    kind: "image",
    srcId: "3",
    file: "/state/clipboard-pins/pin-3-abc",
    label: "png 10×10",
    sizeLabel: "1 KiB",
    mime: "image/png"
};

eq(normalize(["a", "a", "", 3, null, "b"]), ["a", "b"], "normalize keeps unique non-empty strings");
eq(normalize("nope"), [], "normalize tolerates a non-array");
eq(normalize([imagePin]), [imagePin], "normalize keeps a well-formed image pin");
eq(normalize([{ kind: "image" }, { kind: "image", file: "" }, 7]), [], "normalize drops malformed image pins");
eq(normalize([imagePin, imagePin]), [imagePin], "normalize dedupes an identical image pin");

eq(toggle([], "alpha"), ["alpha"], "toggle pins a new snippet");
eq(toggle(["alpha"], "alpha"), [], "toggle unpins an existing snippet");
eq(toggle(["a", "b"], "c"), ["c", "a", "b"], "toggle puts the newest pin first");
eq(toggle(["a", "b", "c"], "d", 2), ["d", "a"], "toggle honours the cap");
eq(toggle([imagePin], "x"), ["x", imagePin], "toggle leaves image pins in place");

eq(isPinned(["a"], "a"), true, "isPinned finds a pin");
eq(isPinned(["a"], "b"), false, "isPinned misses another");

eq(imageFor([imagePin], 3), imagePin, "imageFor matches the source id as a number");
eq(imageFor([imagePin], "9"), null, "imageFor misses another id");

eq(addImage([], imagePin)[0], imagePin, "addImage pins a fresh image");
eq(addImage([imagePin], { ...imagePin, file: "/state/new" })[0].file, "/state/new",
   "addImage replaces the pin for the same source");
eq(addImage([imagePin], { ...imagePin, file: "/state/new" }).length, 1,
   "addImage does not stack a duplicate source");
eq(removeImage([imagePin], 3), [], "removeImage drops the pin by source id");

const history = [
    { id: "1", preview: "pinned text", isImage: false, label: "", sizeLabel: "" },
    { id: "2", preview: "other text", isImage: false, label: "", sizeLabel: "" },
    { id: "3", preview: "[[ binary data 1 KiB png 10x10 ]]", isImage: true, label: "png 10×10", sizeLabel: "1 KiB" }
];
const rows = merge(history, ["pinned text"], "");
eq(rows.length, 3, "merge dedupes the history copy of a text pin");
eq(rows[0].pinned, true, "merge puts pins first");
eq(rows[0].pinText, "pinned text", "merge keeps the pin text");
eq(rows[1].id, "2", "merge keeps history order");

const imageRows = merge(history, [imagePin], "");
eq(imageRows.length, 3, "merge dedupes the history copy of an image pin");
eq(imageRows.filter(function(r) { return r.id === "3"; }).length, 0,
   "merge drops the history image already covered by a pin");
eq(imageRows[0].isImage, true, "merge renders the image pin as an image row");
eq(imageRows[0].thumb, imagePin.file, "merge points the row at the pinned file");
eq(imageRows[0].srcId, "3", "merge carries the source id");

const filtered = merge(history, ["pinned text"], "PNG");
eq(filtered.length, 1, "merge filters images by label");
eq(filtered[0].id, "3", "merge keeps the matching image");

const imageHit = merge(history, [imagePin], "10×10");
eq(imageHit.length, 1, "merge filters image pins by label");
eq(imageHit[0].pinned, true, "merge keeps the image pin match tagged");

if (failed) {
    console.log(`${failed} failed`);
    process.exit(1);
}
