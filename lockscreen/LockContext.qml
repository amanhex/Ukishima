import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

Scope {
    id: root

    property string currentText: ""
    property bool unlockInProgress: false
    property bool showFailure: false
    property bool closing: false
    property bool engaged: false
    property string pamMessage: ""
    property bool pamIsError: false
    readonly property string userName: pam.user || Quickshell.env("USER") || Quickshell.env("LOGNAME") || ""
    readonly property int maxBioFailures: 3
    readonly property int bioFailures: faceFailures + fingerFailures
    readonly property bool bioStopped: bioExhausted || bioFailures >= maxBioFailures
    property bool bioExhausted: false
    property bool fingerReady: false
    property bool fingerVerified: false
    property int fingerFailures: 0
    property bool faceReady: false
    property bool faceVerified: false
    property int faceFailures: 0
    readonly property bool fingerAvailable: flags.lockFingerprint && fingerReady && !bioExhausted
    readonly property bool fingerScanning: flags.lockFingerprint && fingerReady && !closing && !bioExhausted
        && (fingerAttempt.attempting || fingerCooldown.running)
    readonly property bool faceAvailable: flags.lockFace && faceReady && !bioExhausted
    readonly property bool faceScanning: flags.lockFace && faceReady && engaged && !closing && !bioExhausted

    signal unlocked()
    signal failed()

    readonly property int authTimeoutMs: 15000

    function engage() {
        if (engaged || bioStopped)
            return ;
        faceCooldown.stop();
        faceVerified = false;
        engaged = true;
    }

    function tryUnlock() {
        if (currentText === "" || unlockInProgress || closing)
            return ;
        unlockInProgress = true;
        showFailure = false;
        pamMessage = "";
        authTimer.restart();
        var ok = pam.start();
        if (!ok) {
            unlockInProgress = false;
            authTimer.stop();
            showFailure = true;
            pamMessage = "Could not start PAM";
        }
    }

    function finishAuth() {
        authTimer.stop();
        unlockInProgress = false;
    }

    FileView {
        id: flagsFile

        path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/ukishima/flags.json"
        blockLoading: true
        printErrors: false

        JsonAdapter {
            id: flags

            property bool lockFingerprint: true
            property bool lockFace: true
        }
    }

    Component.onCompleted: {
        if (flags.lockFingerprint)
            fingerProbe.running = true;
        if (flags.lockFace)
            faceProbe.running = true;
    }

    onClosingChanged: {
        if (!closing)
            return ;
        faceCooldown.stop();
        fingerCooldown.stop();
        if (pam.active)
            pam.abort();
    }

    Timer {
        id: faceCooldown

        interval: 560
        repeat: false
        onTriggered: {
            root.engaged = false;
            if (root.bioFailures >= root.maxBioFailures)
                root.bioExhausted = true;
        }
    }

    Timer {
        id: fingerCooldown

        interval: 560
        repeat: false
        onTriggered: {
            if (root.bioFailures >= root.maxBioFailures)
                root.bioExhausted = true;
            else if (!root.closing)
                fingerAttempt.rearm();
        }
    }

    component BioAttempt: Scope {
        id: bio

        property string config: ""
        property bool active: false
        property bool busy: false
        property bool stopped: false
        property bool attempting: false
        property bool settled: false

        signal succeeded()
        signal failed()

        function start() {
            if (!active || busy || stopped || bioPam.active)
                return ;
            busy = true;
            attempting = true;
            settled = false;
            if (!bioPam.start()) {
                busy = false;
                stopped = true;
                settled = true;
                failed();
                attempting = false;
            }
        }

        function cancel() {
            busy = false;
            attempting = false;
            if (bioPam.active)
                bioPam.abort();
        }

        function rearm() {
            if (!active || busy || bioPam.active)
                return ;
            stopped = false;
            start();
        }

        onActiveChanged: {
            if (active) {
                stopped = false;
                start();
            } else {
                cancel();
            }
        }

        PamContext {
            id: bioPam

            configDirectory: "pam"
            config: bio.config
            onResponseRequiredChanged: {
                if (responseRequired && bio.active)
                    respond("");
            }
            onCompleted: (result) => {
                if (bio.settled)
                    return ;
                bio.settled = true;
                bio.busy = false;
                if (!bio.active) {
                    bio.attempting = false;
                    return ;
                }
                if (result === PamResult.Success) {
                    bio.stopped = true;
                    bio.succeeded();
                    bio.attempting = false;
                } else {
                    bio.stopped = true;
                    bio.failed();
                    bio.attempting = false;
                }
            }
            onError: (error) => {
                if (bio.settled)
                    return ;
                bio.settled = true;
                bio.busy = false;
                if (!bio.active) {
                    bio.attempting = false;
                    return ;
                }
                bio.stopped = true;
                bio.failed();
                bio.attempting = false;
            }
        }
    }

    Timer {
        id: authTimer

        interval: root.authTimeoutMs
        repeat: false
        onTriggered: {
            if (pam.active)
                pam.abort();
            root.pamMessage = "Timed out, try again";
            root.currentText = "";
            root.showFailure = true;
            root.finishAuth();
            root.failed();
        }
    }

    Process {
        id: fingerProbe

        command: ["sh", "-c",
            "command -v fprintd-list >/dev/null 2>&1 || exit 1; "
            + "m=0; for d in /usr/lib/security /usr/lib64/security /lib/security /lib64/security /usr/lib/*/security /lib/*/security; do [ -f \"$d/pam_fprintd.so\" ] && m=1 && break; done; [ \"$m\" = 1 ] || exit 1; "
            + "fprintd-list \"$(id -un)\" 2>/dev/null | grep -qE 'Fingerprints for user|^ - #'"]
        onExited: (code) => root.fingerReady = (code === 0)
    }

    Process {
        id: faceProbe

        command: ["sh", "-c",
            "command -v gaze >/dev/null 2>&1 || exit 1; "
            + "m=0; for d in /usr/lib/security /usr/lib64/security /lib/security /lib64/security /usr/lib/*/security /lib/*/security; do [ -f \"$d/pam_gaze.so\" ] && m=1 && break; done; [ \"$m\" = 1 ] || exit 1; "
            + "u=$(id -un); "
            + "gaze list-faces --json --user \"$u\" 2>/dev/null | jq -e '.faces | length > 0' >/dev/null"]
        onExited: (code) => root.faceReady = (code === 0)
    }

    BioAttempt {
        id: fingerAttempt

        config: "fingerprint.conf"
        active: !root.closing && flags.lockFingerprint && root.fingerReady && !root.bioStopped
        onSucceeded: {
            root.fingerVerified = true;
            root.unlocked();
        }
        onFailed: {
            if (!root.closing) {
                root.fingerFailures += 1;
                fingerCooldown.restart();
            }
        }
    }

    BioAttempt {
        config: "face.conf"
        active: !root.closing && root.engaged && flags.lockFace && root.faceReady && !root.bioStopped
        onSucceeded: {
            root.faceVerified = true;
            root.unlocked();
        }
        onFailed: {
            if (!root.closing) {
                root.faceFailures += 1;
                faceCooldown.restart();
            }
        }
    }

    onCurrentTextChanged: {
        if (!unlockInProgress)
            showFailure = false;
    }

    PamContext {
        id: pam

        configDirectory: "pam"
        config: "password.conf"
        onMessageChanged: {
            root.pamMessage = message;
            root.pamIsError = messageIsError;
        }
        onResponseRequiredChanged: {
            if (!responseRequired || root.closing)
                return ;
            respond(root.currentText);
        }
        onCompleted: (result) => {
            if (root.closing)
                return ;
            if (result === PamResult.Success) {
                root.unlocked();
            } else {
                if (result === PamResult.MaxTries)
                    root.pamMessage = "Too many tries";
                else if (result === PamResult.Error)
                    root.pamMessage = (root.pamMessage.length > 0 ? root.pamMessage : "PAM error");
                else if (result === PamResult.Failed)
                    root.pamMessage = (root.pamMessage.indexOf("locked") >= 0 ? root.pamMessage : "Incorrect password");
                root.currentText = "";
                root.showFailure = true;
                root.failed();
            }
            root.finishAuth();
        }
        onError: (error) => {
            if (root.closing)
                return ;
            root.pamMessage = "Auth error " + error;
            root.currentText = "";
            root.showFailure = true;
            root.finishAuth();
        }
    }

}
