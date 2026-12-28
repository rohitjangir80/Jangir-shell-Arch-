import QtQuick
import QtQuick.Controls
import QtCore
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root
    property bool opened: false
    property string app: ToplevelManager.activeToplevel?.appId ?? ""
    property string today: Qt.formatDate(new Date(), "yyyy-MM-dd")
    property int offset: 0
    property string day: {
        let date = new Date(today + "T12:00:00")
        date.setDate(date.getDate() - offset)
        return Qt.formatDate(date, "yyyy-MM-dd")
    }
    property var times: ({})
    Component.onCompleted: times = JSON.parse(db.value(today, "{}"))
    property var shown: {
        return offset ? JSON.parse(db.value(day, "{}")) : times
    }
    property string order: JSON.stringify(Object.keys(shown).sort((a,b)=>shown[b].wh-shown[a].wh))
    property var apps: JSON.parse(order)
    property real total: Object.values(shown).reduce((s,a)=>s+a.wh,0)
    property int charge: -1
    property string stateText: "Reading…"
    property real watts: 0
    property string live: "Reading battery…"
    property double last: 0
    FileView {
        id: battery
        path: "/sys/class/power_supply/BAT0/uevent"
        onLoaded: {
            let data = {}
            for (let line of text().split("\n")) {
                let pair = line.split("=")
                data[pair[0].slice(13)] = pair[1]
            }
            let now = Date.now()
            let dt = (now-root.last)/1000
            root.last = now
            root.charge = Number(data.CAPACITY)
            root.stateText = data.STATUS
            root.watts = Number(data.POWER_NOW)/1e6
            root.live = data.CAPACITY+"%   ·   "+data.STATUS+"   ·   "+root.watts.toFixed(1)+" W"
            let day = Qt.formatDate(new Date(), "yyyy-MM-dd")
            if (day !== root.today) {
                root.save()
                root.today = day
                root.times = JSON.parse(db.value(day, "{}"))
            }
            if (data.STATUS !== "Discharging" || !(dt>0 && dt<12 && root.watts>=0)) return
            let a = idle.isIdle ? "Idle" : root.app || "Desktop"
            let entry = root.times[a] || {wh:0, sec:0}
            entry.wh += root.watts*dt/3600
            entry.sec += dt
            root.times[a] = entry
            root.timesChanged()
            root.save()
        }
        onLoadFailed: { root.live = "Battery unavailable"; root.last = 0; root.charge = -1; root.stateText = "Unavailable" }
    }
    function duration(s) {
        if (s < 60) return s + "s"
        return (s >= 3600 ? Math.floor(s/3600)+"h " : "") + Math.floor(s/60)%60 + "m"
    }
    function save() {
        db.setValue(today, JSON.stringify(times))
        db.sync()
    }
    Settings {
        id: db
        location: "file://" + Quickshell.env("HOME") + "/.local/share/battery-work/usage.ini"
    }
    IdleMonitor { id: idle; timeout: 300 }
    Timer { interval: 5000; running: true; repeat: true; onTriggered: battery.reload() }
    IpcHandler {
        target: "panel"
        function toggle(): void {
            root.offset = 0
            root.opened = !root.opened
        }
        function status(): string { return JSON.stringify([root.opened,root.live,root.total,root.apps]) }
    }
    PanelWindow {
        visible: root.opened
        anchors { top: true; right: true }
        margins { top: 52; right: 18 }
        exclusiveZone: 0
        implicitWidth: 400
        implicitHeight: 322 + Math.min(5, Math.max(1,root.apps.length))*64
        color: "transparent"
        Rectangle {
            anchors.fill: parent
            radius: 24
            color: "#171922"
            border.color: "#373b49"
            component LabelText: Text {
                color: "#ececf6"
                font.family: "Outfit"
                font.pixelSize: 14
                textFormat: Text.PlainText
            }
            component Action: Rectangle {
                property string glyph
                signal clicked()
                width: 30; height: 30; radius: 15
                opacity: enabled ? 1 : 0.3
                color: mouse.containsMouse ? "#474b60" : "#292c39"
                LabelText { anchors.centerIn: parent; text: parent.glyph; font.pixelSize: 19 }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: parent.clicked()
                }
            }
            Column {
                anchors.fill: parent
                anchors.margins: 20
                Item {
                    width: parent.width; height: 46
                    Text { font.family: "Material Symbols Rounded"; y: 4; text: "bolt"; color: "#c5b4ff"; font.pixelSize: 25 }
                    LabelText { x: 30; y: 1; text: "Battery usage"; font.pixelSize: 21; font.weight: Font.DemiBold }
                    Action { anchors.right: parent.right; glyph: "×"; onClicked: root.opened = false }
                }
                Rectangle {
                    width: parent.width; height: 126; radius: 21
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "#37304f" }
                        GradientStop { position: 1; color: "#222b39" }
                    }
                    Canvas {
                        x: 16; y: 13; width: 100; height: 100
                        property int level: root.charge
                        onLevelChanged: requestPaint()
                        onPaint: {
                            const c = getContext("2d")
                            c.clearRect(0,0,100,100)
                            c.lineWidth = 8
                            c.lineCap = "round"
                            for (let i of [100,level]) {
                                if (i<=0) continue
                                c.beginPath()
                                c.strokeStyle = i===100 && level!==100 ? "#514966" : level<=20 ? "#ffb397" : "#c8b5ff"
                                c.arc(50,50,44,-Math.PI/2,Math.PI*(i/50-0.5))
                                c.stroke()
                            }
                        }
                        LabelText { anchors.centerIn: parent; text: root.charge<0 ? "–" : root.charge+"%"; font.pixelSize: 26; font.weight: Font.DemiBold }
                    }
                    Column {
                        x: 140; anchors.verticalCenter: parent.verticalCenter
                        Row {
                            spacing: 7
                            Rectangle { y: 6; width: 7; height: 7; radius: 4; color: "#85e3ce" }
                            LabelText { text: root.stateText; color: "#a1e6d8"; font.weight: Font.Medium }
                        }
                        LabelText { text: root.charge<0 ? "–" : root.watts.toFixed(1)+" W"; font.pixelSize: 32; font.weight: Font.DemiBold }
                        LabelText { text: root.stateText==="Charging" ? "Charging power" : "Live power"; color: "#bcbdd2"; font.pixelSize: 13 }
                    }
                }
                Item {
                    width: parent.width; height: 74
                    LabelText { y: 16; text: root.offset ? Qt.formatDate(new Date(root.day+"T12:00:00"), "ddd, d MMM yyyy") : "Today"; color: "#bcbdd2"; font.pixelSize: 13 }
                    LabelText { y: 33; text: root.total.toFixed(2)+" Wh used"; font.pixelSize: 20; font.weight: Font.DemiBold }
                    Row {
                        anchors.right: parent.right; y: 23; spacing: 6
                        Action { glyph: "‹"; onClicked: root.offset++ }
                        Action { glyph: "›"; enabled: root.offset > 0; onClicked: root.offset-- }
                    }
                }
                ListView {
                    width: parent.width; height: parent.height - 282
                    clip: true; model: root.apps
                    ScrollBar.vertical: ScrollBar {}
                    LabelText { anchors.centerIn: parent; visible: !root.apps.length; text: "No battery use recorded"; color: "#a0a5ba" }
                    delegate: Rectangle {
                        id: row
                        required property string modelData
                        required property int index
                        width: ListView.view.width - 6; height: 64; radius: 14
                        color: hover.hovered ? "#232631" : "transparent"
                        HoverHandler { id: hover }
                        property var entry: root.shown[modelData] || {wh:0,sec:0}
                        property real share: entry.wh/Math.max(0.00001,root.total)
                        property color tint: ["#c2afff","#82dfca","#ffbf90","#90caff","#f5a9ce"][index%5]
                        property string title: ({"kitty":"Kitty","download-panel":"Downloads","io.missioncenter.MissionCenter":"Mission Center"})[modelData] || modelData.split(".").pop()
                        Rectangle {
                            y: 10; width: 40; height: 40; radius: 13; color: Qt.alpha(row.tint,0.13)
                            Text { font.family: "Material Symbols Rounded"; font.pointSize: 16;
                                anchors.centerIn: parent; color: row.tint
                                text: ({"Kitty":"terminal","Downloads":"download","Mission Center":"monitoring","Idle":"bedtime","Desktop":"desktop_windows","Spotify":"headphones"})[row.title] || (/brave|firefox|zen|chrome/i.test(row.title) ? "language" : "apps")
                            }
                        }
                        LabelText { x: 52; y: 3; width: parent.width-145; elide: Text.ElideRight; text: row.title; font.weight: Font.Medium; font.pixelSize: 15 }
                        LabelText { anchors.right: parent.right; y: 3; text: row.entry.wh.toFixed(2)+" Wh"; color: row.tint }
                        Rectangle {
                            x: 52; y: 27; height: 5; radius: 3; width: parent.width-52; color: "#303342"
                            Rectangle {
                                height: 5; radius: 3; color: row.tint
                                width: Math.max(3,parent.width*row.share)
                                Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                            }
                        }
                        LabelText { x: 52; y: 35; text: root.duration(Math.round(row.entry.sec)); color: "#adb1c6"; font.pixelSize: 12 }
                        LabelText { anchors.right: parent.right; y: 35; text: Math.round(row.share*100)+"%"; color: "#adb1c6"; font.pixelSize: 12 }
                    }
                }
                Rectangle { width: parent.width; height: 1; color: "#323543" }
                LabelText { topPadding: 8; width: parent.width; font.pixelSize: 12; color: "#adb1c6"; text: "Estimates by focused app include background power use." }
            }
        }
    }
}
