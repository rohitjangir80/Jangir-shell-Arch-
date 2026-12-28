pragma Singleton

import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string killDialogQmlPath: FileUtils.trimFileProtocol(Quickshell.shellPath("killDialog.qml"))

    function load() {
        // dummy to force init
    }

    Connections {
        target: Config
        function onReadyChanged() {
            if (Config.ready) checkConflictsProc.running = true
        }
    }

    Process {
        id: checkConflictsProc
        // KDE services can run alongside QuickShell when they do not own the tray.
        command: ["bash", "-c", `
            tray=$(busctl --user --no-pager --no-legend list |
                awk '$1 == "org.kde.StatusNotifierWatcher" && $3 == "kded6" {print $2}')
            echo "$tray;$(pidof mako dunst)"
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const output = this.text;
                const trayPid = output.split(";")[0].trim();
                const conflictingNotifications = output.split(";")[1].trim().length > 0;
                var openDialog = false;
                if (/^[1-9][0-9]*$/.test(trayPid)) {
                    if (!Config.options.conflictKiller.autoKillTrays) openDialog = true;
                    else Quickshell.execDetached(["kill", "-TERM", trayPid])
                }
                if (conflictingNotifications) {
                    if (!Config.options.conflictKiller.autoKillNotificationDaemons) openDialog = true;
                    else Quickshell.execDetached(["killall", "mako", "dunst"])
                }
                if (openDialog) {
                    Quickshell.execDetached(["qs", "-p", root.killDialogQmlPath])
                }
            }
        }
    }
}
