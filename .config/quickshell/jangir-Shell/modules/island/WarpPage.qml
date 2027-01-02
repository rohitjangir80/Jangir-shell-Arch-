import QtQuick
import qs.services
import qs.modules.common.widgets as Widgets
import "."

Item {
    id: panel
    readonly property color accent: WarpState.online ? Theme.controlAccent(2) : Theme.panelAccent
    component Label: Text {
        font.family: "Google Sans Flex"
        color: Theme.foreground
        textFormat: Text.PlainText
        anchors.horizontalCenter: parent.horizontalCenter
    }
    Rectangle {
        anchors.fill: parent
        radius: 28
        color: Theme.tile
        border.color: Theme.alpha(panel.accent, 0.24)
        Label { y: 22; text: "CLOUDFLARE   WARP"; font.pixelSize: 12; font.letterSpacing: 2; font.bold: true }
        Rectangle {
            y: 55; anchors.horizontalCenter: parent.horizontalCenter
            width: 98; height: width; radius: 49
            color: Qt.alpha(panel.accent, 0.08)
            border.color: Qt.alpha(panel.accent, 0.32)
            Rectangle {
                anchors.centerIn: parent
                width: 78; height: width; radius: 39; color: panel.accent
                Widgets.MaterialSymbol { anchors.centerIn: parent; text: WarpState.online ? "verified_user" : "power_settings_new"; iconSize: 38; color: Theme.panelInk }
            }
            MouseArea { anchors.fill: parent; enabled: button.enabled; cursorShape: Qt.PointingHandCursor; onClicked: WarpState.activate(true) }
        }
        Label {
            y: 164; font.pixelSize: 24; font.bold: true
            text: WarpState.label
        }
        Label {
            y: 200; width: Math.min(340, parent.width - 32); horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 13; color: WarpState.failure ? "#ffb4ab" : Theme.muted
            maximumLineCount: 2; wrapMode: Text.Wrap; elide: Text.ElideRight
            text: WarpState.failure || (WarpState.terms ? "Open Cloudflare’s terms in your terminal.\nReturn to the island when finished." : WarpState.registerDevice ? "Register this device with Cloudflare." : WarpState.online ? "WARP is active on this device." : WarpState.offline ? "WARP is off." : WarpState.report)
        }
        Rectangle {
            id: button
            y: 250; width: Math.min(340, parent.width - 32); height: 46; radius: 23
            anchors.horizontalCenter: parent.horizontalCenter
            enabled: !WarpState.busy && !WarpState.moving && WarpState.report !== ""
            color: mouse.containsMouse ? Qt.lighter(panel.accent,1.1) : panel.accent
            opacity: enabled ? 1 : 0.6
            Label {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.panelInk; font.bold: true; font.pixelSize: 15
                text: !button.enabled ? "Please wait…" : WarpState.terms ? "Review in terminal" : WarpState.registerDevice ? "Register device" : WarpState.online ? "Disconnect" : WarpState.offline ? "Connect" : "Retry"
            }
            MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: WarpState.activate(true) }
        }
    }
}
