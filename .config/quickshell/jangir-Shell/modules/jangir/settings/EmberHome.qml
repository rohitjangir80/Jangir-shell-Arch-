pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.common.models.quickToggles as Toggles
import qs.modules.jangir.sidebarRight as Controls
import qs.modules.island as Island

ColumnLayout {
    id: home
    required property Item dashboard
    readonly property var tones: ["#efa89f","#7ce0cc","#e9ca92","#efad8f"]
    readonly property string title: DateTime.hour24 < 12 ? "Good morning" : DateTime.hour24 < 18 ? "Good afternoon" : "Good evening"
    readonly property bool small: height < 640
    spacing: 12
    component Tile: Rectangle {
        Layout.fillWidth: true; Layout.fillHeight: true
        color: "#b62c2224"; border.color: "#20ffe1c7"; radius: 18
    }
    component Label: Text { color: "#ffefe5"; font.pixelSize: 14; textFormat: Text.PlainText; elide: Text.ElideRight }
    Toggles.NetworkToggle { id: wifi }
    Toggles.BluetoothToggle { id: bt }
    Toggles.CloudflareWarpToggle { id: warp }
    Timer {
        running: home.visible && !GlobalStates.sidebarRightOpen
        triggeredOnStart: true; repeat: true; interval: 3000
        onTriggered: WarpState.refresh()
    }
    Toggles.NotificationToggle { id: notices }
    Toggles.IdleInhibitorToggle { id: idle }
    Toggles.MicToggle { id: mic }
    Toggles.PowerProfilesToggle { id: power }
    Toggles.GameModeToggle { id: game }
    Toggles.NightLightToggle { id: warmth }
    Toggles.DarkModeToggle { id: dark }
    Toggles.AudioToggle { id: sound }
    Toggles.ScreenSnipToggle { id: snip }
    ClippingRectangle {
        Layout.fillWidth: true; Layout.preferredHeight: home.small ? 102 : 140
        radius: 20; color: "#21181d"
        Image { anchors.fill: parent; source: Config.options.background.wallpaperPath; sourceSize.width: 1240; fillMode: Image.PreserveAspectCrop; asynchronous: true }
        Rectangle { anchors.fill: parent; color: "#96170f16" }
        RowLayout {
            anchors.fill: parent; anchors.margins: 20; spacing: 22
            UserAvatar {
                implicitWidth: home.small ? 62 : 88; implicitHeight: implicitWidth; radius: width/2; border.color: "#ffa995"; border.width: 3
                TapHandler { onTapped: home.dashboard.pager.profile = true }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 5
                Label { Layout.fillWidth: true; text: home.title + ", " + (Config.options.profile.displayName || SystemInfo.username); font.bold: true; font.pixelSize: home.small ? 21 : 27 }
                Label { text: DateTime.longDate; color: "#ffdfcf" }
                Row {
                    spacing: 6
                    Repeater {
                        model: [Battery.available ? Math.round(Battery.percentage*100)+"%" : "AC", Network.networkName || "Offline", power.statusText, Notifications.unread + " alerts"]
                        Rectangle {
                            required property string modelData
                            width: badge.width+18; height: 22; radius: 11; color: "#ab20191f"
                            Label { id: badge; anchors.centerIn: parent; width: Math.min(96,implicitWidth); text: parent.modelData; font.pixelSize: 11 }
                        }
                    }
                }
            }
            Column {
                Label { text: DateTime.time; font.pixelSize: home.small ? 36 : 52; font.weight: Font.Light }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.data.temp + "  " + (Weather.data.description || ""); font.pixelSize: 13 }
            }
        }
        Rectangle {
            anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 6
            width: 26; height: 26; radius: 13; color: "#a3221921"
            MaterialSymbol { anchors.centerIn: parent; text: "wallpaper"; iconSize: 16; color: "#ffdacf" }
            TapHandler { onTapped: home.dashboard.pager.navigate(home.dashboard.pager.wallpapersPage) }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
    }
    RowLayout {
        spacing: 12; Layout.fillWidth: true; Layout.fillHeight: true
        ColumnLayout {
            Layout.preferredWidth: 344; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 12
            Tile {
                GridLayout {
                    anchors.fill: parent; anchors.margins: 11; columns: 3; columnSpacing: 7; rowSpacing: home.small ? 5 : 12
                    Repeater {
                        model: [wifi,bt,warp,idle,notices,mic,power,game,warmth,dark,sound,snip]
                        Rectangle {
                            id: key
                            required property int index
                            required property var modelData
                            readonly property color tint: home.tones[index%4]
                            readonly property color ink: modelData.toggled ? "#21181d" : "#fff0e8"
                            Layout.fillWidth: true; Layout.fillHeight: true
                            Layout.preferredWidth: 90; Layout.minimumWidth: 0; Layout.preferredHeight: 60
                            radius: modelData.toggled ? 22 : 13
                            color: modelData.toggled ? tint : hover.hovered ? "#35ffffff" : "#12ffffff"
                            border.color: "#18ffffff"; opacity: modelData.available ? 1 : 0.48
                            Behavior on color { ColorAnimation { duration: 170 } }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter; x: 10; width: parent.width-20
                                MaterialSymbol { text: key.modelData.icon; color: key.modelData.toggled ? key.ink : key.tint; iconSize: home.small ? 16 : 21 }
                                Label { width: parent.width; text: ["Wi-Fi","Bluetooth","WARP","Stay awake","Alerts","Microphone","Power","Game mode","Warm light","Dark mode","Sound","Screenshot"][key.index]; color: key.ink; font.bold: true; font.pixelSize: home.small ? 11 : 13 }
                                Label { width: parent.width; text: key.modelData.statusText || (key.modelData.hasStatusText ? (key.modelData.toggled ? "On" : "Off") : "Capture"); color: key.ink; opacity: 0.8; font.pixelSize: 11 }
                            }
                            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                            TapHandler { enabled: key.modelData.available; onTapped: key.modelData.mainAction() }
                            TapHandler { acceptedButtons: Qt.RightButton; onTapped: home.dashboard.go(key.index<3 ? 4 : 5) }
                        }
                    }
                }
            }
            Controls.QuickSliders { Layout.fillWidth: true; arrangement: "bento" }
        }
        ColumnLayout {
            Layout.preferredWidth: 380; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 12
            EmberPlayer { mini: true; Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 225 }
            Tile {
                Layout.preferredHeight: 255
                Island.ScreenTimePage { id: usage; visible: false; Component.onCompleted: refresh() }
                Timer { running: home.visible; interval: 10000; repeat: true; onTriggered: usage.refresh() }
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 15; spacing: 10
                    RowLayout {
                        Label { Layout.fillWidth: true; text: "Screen time today"; font.bold: true }
                        Label { text: usage.duration(usage.total); font.pixelSize: 19; font.bold: true; color: "#f6ad98" }
                    }
                    Repeater {
                        model: usage.apps.slice(0,home.small ? 3 : 5)
                        Column {
                            id: app
                            required property string modelData
                            required property int index
                            Layout.fillWidth: true; spacing: 5
                            RowLayout {
                                width: parent.width
                                Label { Layout.fillWidth: true; text: app.modelData; font.pixelSize: 12 }
                                Label { text: usage.duration(usage.usage[app.modelData]); font.pixelSize: 12; color: "#dec2b9" }
                            }
                            Rectangle {
                                width: parent.width; height: 5; radius: 2; color: "#23ffffff"
                                Rectangle { width: parent.width * usage.usage[app.modelData] / Math.max(1,usage.usage[usage.apps[0]]); height: 5; radius: 2; color: home.tones[app.index%4] }
                            }
                        }
                    }
                    Item { Layout.fillHeight: true }
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: home.dashboard.go(3) }
            }
        }
        ColumnLayout {
            Layout.preferredWidth: 302; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 12
            Tile {
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 16; spacing: 6
                    RowLayout {
                        MaterialSymbol { text: Icons.getWeatherIcon(Weather.data.wCode) || "cloud"; iconSize: 42; color: "#ffd18a" }
                        Label { text: Weather.data.temp || "—"; font.pixelSize: 35; font.bold: true }
                    }
                    Label { Layout.fillWidth: true; text: Weather.data.city || "Weather"; font.bold: true; font.pixelSize: 17 }
                    Label { Layout.fillWidth: true; text: Weather.data.description || "No weather data"; color: "#eeccbd" }
                    Item { Layout.fillHeight: true }
                    Repeater {
                        model: [["Feels like",Weather.data.tempFeelsLike],["Humidity",Weather.data.humidity],["Wind",Weather.data.wind],["Sunrise",Weather.data.sunrise],["Sunset",Weather.data.sunset]]
                        RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Label { Layout.fillWidth: true; text: parent.modelData[0]; color: "#e6c4b7"; font.pixelSize: 12 }
                            Label { text: parent.modelData[1] || "—"; font.pixelSize: 12 }
                        }
                    }
                }
            }
            Tile {
                Layout.fillHeight: false; Layout.preferredHeight: home.small ? 65 : 94
                RowLayout {
                    anchors.fill: parent; anchors.margins: 14; spacing: 14
                    MaterialSymbol { text: "devices"; iconSize: 30; color: "#7ce0cc" }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Label { Layout.fillWidth: true; text: BluetoothStatus.firstActiveDevice?.name || "Devices"; font.bold: true }
                        Label { Layout.fillWidth: true; text: BluetoothStatus.activeDeviceCount+" connected  ·  Bluetooth"; font.pixelSize: 12; color: "#eec5bc" }
                    }
                    MaterialSymbol { text: "chevron_right"; color: "#f1c59d" }
                }
                TapHandler { onTapped: home.dashboard.go(4) }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
            Tile {
                Layout.fillHeight: false; Layout.preferredHeight: 91
                RowLayout {
                    anchors.fill: parent; anchors.margins: 8; spacing: 2
                    Repeater {
                        model: [ResourceUsage.cpuUsage,ResourceUsage.memoryUsedPercentage,ResourceUsage.cpuTemp/100,ResourceUsage.diskUsedPercentage]
                        Column {
                            id: meter
                            required property int index
                            required property real modelData
                            Layout.fillWidth: true; Layout.preferredWidth: 54; spacing: 6
                            Canvas {
                                anchors.horizontalCenter: parent.horizontalCenter; width: 46; height: 46
                                property real value: meter.modelData
                                onValueChanged: requestPaint()
                                onPaint: {
                                    const ctx=getContext("2d");ctx.reset();ctx.lineWidth=4
                                    ctx.beginPath();ctx.arc(23,23,20,0,Math.PI*2);ctx.strokeStyle="#25ffffff";ctx.stroke()
                                    ctx.beginPath();ctx.arc(23,23,20,-Math.PI/2,Math.PI*(2*value-0.5));ctx.strokeStyle=home.tones[meter.index];ctx.stroke()
                                }
                                Label { anchors.centerIn: parent; font.pixelSize: 11; text: Math.round(meter.modelData*100)+(meter.index===2 ? "°" : "%") }
                            }
                            Label { anchors.horizontalCenter: parent.horizontalCenter; text: ["CPU","RAM","TEMP","DISK"][meter.index]; font.pixelSize: 10 }
                        }
                    }
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: home.dashboard.go(2) }
            }
        }
    }
}
