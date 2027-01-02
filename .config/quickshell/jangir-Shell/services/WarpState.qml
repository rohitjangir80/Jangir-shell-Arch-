pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: warp
    property string report: ""
    property string failure: ""
    readonly property bool terms: /terms of service/i.test(report)
    readonly property bool registerDevice: /registration missing|missing registration|not registered|registration required/i.test(report)
    readonly property bool online: /status update:\s*connected\b/i.test(report)
    readonly property bool offline: /status update:\s*disconnected\b/i.test(report)
    readonly property bool moving: /status update:\s*(connecting|disconnecting)/i.test(report)
    readonly property bool busy: action.running || moving || pending
    property bool pending: false
    readonly property string label: busy ? "Switching…" : failure ? "Failed" : terms ? "Review terms" : registerDevice ? "Set up WARP" : online ? "Connected" : offline ? "Disconnected" : report ? "Unavailable" : "Checking…"

    function refresh() {
        if (!check.running && !action.running) check.running = true
    }
    Timer {
        interval: 2500
        repeat: true
        triggeredOnStart: true
        running: GlobalStates.sidebarRightOpen
        onTriggered: warp.refresh()
    }
    Process {
        id: check
        command: ["sh", "-c", "LC_ALL=C timeout 5 warp-cli status 2>&1"]
        stdout: StdioCollector {
            onStreamFinished: {
                warp.report = text.trim() || "No response"
                warp.pending = false
            }
        }
    }
    Process {
        id: action
        stdout: StdioCollector { id: output }
        stderr: StdioCollector { id: errors }
        onExited: code => {
            if (code !== 0) warp.failure = errors.text.trim() || output.text.trim() || "Command failed"
            warp.pending = true
            Qt.callLater(warp.refresh)
        }
    }
    function activate(setup) {
        if (busy) return
        failure = ""
        if (!setup && !online && !offline) {
            GlobalStates.openIsland("warp")
        } else if (terms) {
            Quickshell.execDetached(["kitty", "--hold", "warp-cli", "status"])
            GlobalStates.sidebarRightOpen = false
        } else if (registerDevice || online || offline) {
            action.command = registerDevice ? ["warp-cli", "registration", "new"] : ["warp-cli", online ? "disconnect" : "connect"]
            action.running = true
        } else refresh()
    }
}
