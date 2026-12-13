
function pad2(n) {
    return String(n).padStart(2, "0");
}

function fmtDuration(sec) {
    if (!(sec > 0))
        return "0:00";
    var t = Math.floor(sec);
    return Math.floor(t / 60) + ":" + pad2(t % 60);
}

function batteryPct(d) {
    if (!d || d.battery === undefined || d.battery === null || d.battery <= 0)
        return -1;
    var b = d.battery;
    if (b <= 1)
        b = b * 100;
    return Math.round(b);
}