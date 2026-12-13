import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: root

    readonly property int lockOutMs: 260

    LockContext {
        id: lockContext

        onUnlocked: {
            lockContext.closing = true;
            quitTimer.start();
        }
    }

    Timer {
        id: quitTimer

        interval: root.lockOutMs
        repeat: false
        onTriggered: {
            lock.locked = false;
            Qt.quit();
        }
    }

    WlSessionLock {
        id: lock

        locked: true

        WlSessionLockSurface {
            id: surf

            color: "#0b0d0c"

            LockSurface {
                anchors.fill: parent
                context: lockContext
                lockSurface: surf
            }

        }

    }

}
