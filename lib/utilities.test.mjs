import { createRequire } from "node:module";
const require = createRequire(import.meta.url);
const { normalizeHex, shotScript, colorScript } = require("./utilities.js");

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

eq(normalizeHex("ff0000"), "#FF0000", "normalizeHex accepts bare hex");
eq(normalizeHex("#3366cc"), "#3366CC", "normalizeHex accepts a leading hash");
eq(normalizeHex("  00ff00\n"), "#00FF00", "normalizeHex trims whitespace");
eq(normalizeHex("A1B2C3FF"), "#A1B2C3", "normalizeHex drops an alpha pair");
eq(normalizeHex("#abc"), "", "normalizeHex rejects short hex");
eq(normalizeHex("gggggg"), "", "normalizeHex rejects non-hex");
eq(normalizeHex(null), "", "normalizeHex tolerates null");

eq(shotScript().includes('slurp -f "%x,%y %wx%h" </dev/null'), true, "shotScript gives slurp a closed stdin");
eq(shotScript().includes('grim -o "$out"'), true, "shotScript captures one output");
eq(shotScript().includes('dir="$base/Screenshots"'), true, "shotScript resolves an empty dir from XDG");
eq(/hypr|niri|sway/i.test(shotScript() + colorScript()), false, "capture scripts stay compositor-agnostic");
eq(colorScript().includes('slurp -p -f "%x,%y 1x1" </dev/null'), true, "colorScript gives slurp a closed stdin");
eq(colorScript().includes("magick ppm:-"), true, "colorScript reads the pixel through magick");

if (failed) {
    console.log(`${failed} failed`);
    process.exit(1);
}
