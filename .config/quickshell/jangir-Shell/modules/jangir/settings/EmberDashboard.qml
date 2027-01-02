pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.island as Island
import qs.modules.jangir.sidebarRight.wifiNetworks as Wifi
import qs.modules.jangir.sidebarRight.bluetoothDevices as BT
import qs.modules.jangir.sidebarRight.volumeMixer as Mixer

Rectangle {
    id: shell
    required property Item pager
    readonly property bool typing: false
    property int tab: 0
    readonly property var tabs: [["Home","dashboard"],["Media","music_note"],["System","monitoring"],["Screen","timer"],["Network","wifi"],["Audio","tune"],["Settings","settings"]]
    color: "#251c20"; radius: 24
    function go(i) {
        if (i===6) pager.navigate(pager.settingsPage)
        else tab=i
    }
    function cycle(back) { go((tab+(back ? 5 : 1))%6) }
    Component.onCompleted: { ResourceUsage.consumers++; SystemInfo.refresh() }
    Component.onDestruction: ResourceUsage.consumers--
    Image { id: wall; visible: false; anchors.fill: parent; source: Config.options.background.wallpaperPath; sourceSize.width: 900; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    FastBlur { anchors.fill: parent; anchors.margins: 16; radius: 60; source: wall; opacity: 0.16 }
    Rectangle {
        id: rail
        anchors { top: parent.top; bottom: parent.bottom; left: parent.left; margins: 12 }
        width: 82; radius: 19; color: "#d51e171c"
        Column {
            anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 10 }
            spacing: 7
            Repeater {
                model: shell.tabs
                Rectangle {
                    id: nav
                    required property int index
                    required property var modelData
                    readonly property bool current: shell.tab === index
                    width: 68; height: Math.min(70,(rail.height-96)/7); radius: 17
                    gradient: Gradient {
                        GradientStop { position: 0; color: nav.current ? "#f1ab9c" : hover.hovered ? "#25ffffff" : "transparent" }
                        GradientStop { position: 1; color: nav.current ? "#71d7c5" : hover.hovered ? "#12ffffff" : "transparent" }
                    }
                    Column {
                        anchors.centerIn: parent; spacing: 3
                        MaterialSymbol { anchors.horizontalCenter: parent.horizontalCenter; text: nav.modelData[1]; iconSize: 23; color: caption.color }
                        Text { id: caption; anchors.horizontalCenter: parent.horizontalCenter; text: nav.modelData[0]; font.pixelSize: 12; font.bold: true; color: nav.current ? "#211a20" : "#edd4cb" }
                    }
                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: shell.go(nav.index) }
                }
            }
        }
        Text { anchors.bottom: parent.bottom; anchors.bottomMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; color: "#cfafa6"; text: "Ctrl+Tab"; font.pixelSize: 11 }
    }
    Loader {
        anchors { left: rail.right; top: parent.top; bottom: parent.bottom; right: parent.right; margins: 12 }
        sourceComponent: [home,media,system,time,network,audio][shell.tab]
        Component { id: home; EmberHome { dashboard: shell } }
        Component { id: media; EmberPlayer {} }
        Component { id: system; EmberSystem {} }
        Component { id: time; Rectangle { color: Appearance.colors.colLayer0; radius: 18; Island.ScreenTimePage { anchors.fill: parent; anchors.margins: 20; Component.onCompleted: refresh() } } }
        Component {
            id: network
            RowLayout {
                spacing: 14
                Pane {
                    heading: "Wi-Fi"
                    Component.onCompleted: if (Network.wifiStatus !== "disabled") Network.rescanWifi()
                    ListView {
                        anchors.fill: parent; clip: true; spacing: 6
                        model: ScriptModel { values: Network.friendlyWifiNetworks }
                        delegate: Wifi.WifiNetworkItem { required property var modelData; wifiNetwork: modelData; width: ListView.view.width }
                        Text { anchors.centerIn: parent; visible: parent.count===0; text: "No networks found"; color: Appearance.colors.colSubtext }
                    }
                }
                Pane {
                    heading: "Bluetooth"
                    ListView {
                        anchors.fill: parent; clip: true; spacing: 6
                        model: ScriptModel { values: BluetoothStatus.friendlyDeviceList }
                        delegate: BT.BluetoothDeviceItem { required property var modelData; device: modelData; width: ListView.view.width }
                        Text { anchors.centerIn: parent; visible: parent.count===0; text: "No devices found"; color: Appearance.colors.colSubtext }
                    }
                }
            }
        }
        Component {
            id: audio
            RowLayout {
                spacing: 14
                Pane { heading: "Audio output"; Mixer.VolumeDialogContent { anchors.fill: parent; isSink: true; islandDialog: true } }
                Pane { heading: "Microphone"; Mixer.VolumeDialogContent { anchors.fill: parent; isSink: false; islandDialog: true } }
            }
        }
    }
    component Pane: Rectangle {
        id: pane
        required property string heading
        default property alias contents: inset.data
        Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 400
        radius: 18; color: Appearance.colors.colLayer0
        children: [
            Text { x: 18; y: 18; text: pane.heading; font.pixelSize: 21; font.bold: true; color: Appearance.colors.colOnLayer0 },
            Item { id: inset; anchors.fill: parent; anchors.margins: 20; anchors.topMargin: 72 }
        ]
    }
}
