import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: panel
    implicitWidth: 350
    implicitHeight: 318
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    IpcHandler {
        target: "panel"
        function close(): void { Qt.quit() }
    }
    property string report: ""
    property string failure: ""
    readonly property bool terms: /terms of service/i.test(report)
    readonly property bool registerDevice: /registration missing|missing registration|not registered|registration required/i.test(report)
    readonly property bool online: /status update:\s*connected\b/i.test(report)
    readonly property bool offline: /status update:\s*disconnected\b/i.test(report)
    readonly property bool moving: /status update:\s*(connecting|disconnecting)/i.test(report)
    readonly property color accent: online ? "#89e1c2" : "#bec2ff"
    Process {
        id: check
        command: ["sh","-c","LC_ALL=C warp-cli status 2>&1"]
        running: true
        stdout: StdioCollector { onStreamFinished: panel.report = text.trim() || "No response" }
    }
    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: if (!action.running && !check.running) check.running = true
    }
    Process {
        id: action
        stdout: StdioCollector { id: output }
        stderr: StdioCollector { id: errors }
        onExited: code => {
            if (code !== 0) panel.failure = errors.text.trim() || output.text.trim() || "Command failed"
            check.running = true
        }
    }
    function activate() {
        failure = ""
        if (terms) {
            Quickshell.execDetached(["kitty","--hold","warp-cli","status"])
            Qt.quit()
        } else if (registerDevice || online || offline) {
            action.command = registerDevice ? ["warp-cli","registration","new"] : ["warp-cli", online ? "disconnect" : "connect"]
            action.running = true
        } else check.running = true
    }
    component Label: Text {
        font.family: "Google Sans Flex"
        color: "#efedf6"
        textFormat: Text.PlainText
        anchors.horizontalCenter: parent.horizontalCenter
    }
    Rectangle {
        anchors.fill: parent
        radius: 28
        color: "#19191f"
        border.color: "#46464f"
        focus: true
        Keys.onEscapePressed: Qt.quit()
        Label { y: 22; text: "CLOUDFLARE   WARP"; font.pixelSize: 12; font.letterSpacing: 2; font.bold: true }
        Label {
            anchors.horizontalCenterOffset: 143
            y: 13; text: "×"; font.pixelSize: 24; color: "#c7c5d0"
            MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: Qt.quit() }
        }
        Rectangle {
            y: 55; anchors.horizontalCenter: parent.horizontalCenter
            width: 98; height: width; radius: 49
            color: Qt.alpha(panel.accent, 0.08)
            border.color: Qt.alpha(panel.accent, 0.32)
            Rectangle {
                anchors.centerIn: parent
                width: 78; height: width; radius: 39; color: panel.accent
                Label { anchors.verticalCenter: parent.verticalCenter; text: "⏻"; font.pixelSize: 37; color: "#20203a" }
            }
            MouseArea { anchors.fill: parent; enabled: button.enabled; cursorShape: Qt.PointingHandCursor; onClicked: panel.activate() }
        }
        Label {
            y: 164; font.pixelSize: 24; font.bold: true
            text: action.running ? "Working…" : terms ? "Review terms" : registerDevice ? "Set up WARP" : online ? "Connected" : offline ? "Disconnected" : moving ? "Switching…" : report ? "Unavailable" : "Checking…"
        }
        Label {
            y: 200; width: 302; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 13; color: failure ? "#ffb4ab" : "#c7c5d0"
            maximumLineCount: 2; wrapMode: Text.Wrap; elide: Text.ElideRight
            text: failure || (terms ? "Open Cloudflare’s terms in your terminal.\nReturn with Super + O when finished." : registerDevice ? "Register this device with Cloudflare." : online ? "WARP is active on this device." : offline ? "WARP is off." : report)
        }
        Rectangle {
            id: button
            y: 250; width: 302; height: 46; radius: 23
            anchors.horizontalCenter: parent.horizontalCenter
            enabled: !action.running && !moving && report !== ""
            color: mouse.containsMouse ? Qt.lighter(panel.accent,1.1) : panel.accent
            opacity: enabled ? 1 : 0.6
            Label {
                anchors.verticalCenter: parent.verticalCenter
                color: "#20203a"; font.bold: true; font.pixelSize: 15
                text: !button.enabled ? "Please wait…" : terms ? "Review in terminal" : registerDevice ? "Register device" : online ? "Disconnect" : offline ? "Connect" : "Retry"
            }
            MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: panel.activate() }
        }
    }
}
