import { createRequire } from "node:module";
const require = createRequire(import.meta.url);
const { nextPhase } = require("./pomodoro.js");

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

eq(nextPhase(25 * 60, false), { onBreak: true, sec: 5 * 60 }, "25 min work hands off a 5 min break");
eq(nextPhase(15 * 60, false), { onBreak: true, sec: 3 * 60 }, "break is a fifth of the work length");
eq(nextPhase(60, false), { onBreak: true, sec: 60 }, "a 1 min focus still gets a 1 min break");
eq(nextPhase(25 * 60, true), { onBreak: false, sec: 25 * 60 }, "break hands back to the work length");

if (failed) {
    console.log(`${failed} failed`);
    process.exit(1);
}
