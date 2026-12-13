import QtQuick
import Quickshell
import Quickshell.Services.Pam

Scope {
    id: root

    property string currentText: ""
    property bool unlockInProgress: false
    property bool showFailure: false
    property bool closing: false
    property string pamMessage: ""
    property bool pamIsError: false
    readonly property string userName: pam.user || Quickshell.env("USER") || Quickshell.env("LOGNAME") || ""

    signal unlocked()
    signal failed()

    readonly property int authTimeoutMs: 15000

    function tryUnlock() {
        if (currentText === "" || unlockInProgress) {
            console.log("[lock] tryUnlock ignored empty/active");
            return ;
        }
        console.log("[lock] tryUnlock len=" + currentText.length);
        unlockInProgress = true;
        showFailure = false;
        pamMessage = "";
        authTimer.restart();
        var ok = pam.start();
        console.log("[lock] pam.start()=" + ok + " active=" + pam.active);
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

    Timer {
        id: authTimer

        interval: root.authTimeoutMs
        repeat: false
        onTriggered: {
            console.log("[lock] PAM timed out after " + root.authTimeoutMs + "ms, aborting");
            if (pam.active)
                pam.abort();
            root.pamMessage = "Timed out, try again";
            root.currentText = "";
            root.showFailure = true;
            root.finishAuth();
            root.failed();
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
            if (message && message.length > 0)
                console.log("[lock] pam msg: [" + message + "] err=" + messageIsError);

        }
        onResponseRequiredChanged: {
            if (!responseRequired)
                return ;
            console.log("[lock] responding len=" + root.currentText.length);
            respond(root.currentText);
        }
        onCompleted: (result) => {
            console.log("[lock] completed=" + result + " (0=Success 1=Failed 2=Error 3=MaxTries)");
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
            console.log("[lock] pam error=" + error);
            root.pamMessage = "Auth error " + error;
            root.currentText = "";
            root.showFailure = true;
            root.finishAuth();
        }
    }

}
