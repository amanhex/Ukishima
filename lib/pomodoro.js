
function nextPhase(workSec, onBreak) {
    if (onBreak)
        return { onBreak: false, sec: workSec };
    return { onBreak: true, sec: Math.max(60, Math.round(workSec / 5)) };
}

if (typeof module !== "undefined" && module.exports)
    module.exports = { nextPhase: nextPhase };
