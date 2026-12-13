
function lerpColor(a, b, t) {
    return Qt.rgba(a.r + (b.r - a.r) * t,
                   a.g + (b.g - a.g) * t,
                   a.b + (b.b - a.b) * t, 1);
}

function stepPercent(value, deltaPct) {
    return Math.max(0, Math.min(1, value + deltaPct / 100));
}

function stepIndex(count, index, delta) {
    return Math.max(0, Math.min(count - 1, index + delta));
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = { lerpColor, stepPercent, stepIndex };
}
