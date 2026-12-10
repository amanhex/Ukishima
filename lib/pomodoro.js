/**
 * Pomodoro phase handoff. Work uses whatever length the timer is armed with;
 * a break is a fifth of it, floored at one minute so a 1-minute focus does not
 * produce a 12-second pause. `onBreak` is the phase that just finished: it
 * flips to the next one and hands back its length in seconds.
 */

function nextPhase(workSec, onBreak) {
    if (onBreak)
        return { onBreak: false, sec: workSec };
    return { onBreak: true, sec: Math.max(60, Math.round(workSec / 5)) };
}

if (typeof module !== "undefined" && module.exports)
    module.exports = { nextPhase: nextPhase };
