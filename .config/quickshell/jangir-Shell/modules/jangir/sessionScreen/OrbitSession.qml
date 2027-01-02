pragma ComponentBehavior: Bound
import QtQuick
import Qt5Compat.GraphicalEffects
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: orbit
    required property var actions
    signal dismissed()
    property int selected: 0
    readonly property real orbitRadius: Math.min(228, width * 0.36, height * 0.35)
    readonly property var tones: ["#f2c67d","#6ad9c6","#efa29a","#efd58d","#e59c87","#ffc18a"]
    focus: true
    Component.onCompleted: forceActiveFocus()
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Escape) dismissed()
        else if ([Qt.Key_Right,Qt.Key_Down,Qt.Key_Tab].includes(e.key)) selected = (selected + 1) % 6
        else if ([Qt.Key_Left,Qt.Key_Up,Qt.Key_Backtab].includes(e.key)) selected = (selected + 5) % 6
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
            if (!e.isAutoRepeat) actions[selected].clicked()
        } else return
        e.accepted = true
    }
    Image {
        id: art
        anchors.fill: parent
        source: Config.options.background.wallpaperPath
        sourceSize.width: 1100
        fillMode: Image.PreserveAspectCrop
        visible: false
    }
    FastBlur { anchors.fill: parent; source: art; radius: 56 }
    Rectangle { anchors.fill: parent; color: "#8a161217" }
    MouseArea { anchors.fill: parent; onClicked: orbit.dismissed() }
    Rectangle {
        anchors.centerIn: parent
        width: orbit.orbitRadius * 2; height: width; radius: width/2
        color: "#15121219"; border.color: "#64ffdcc0"
    }
    Column {
        anchors.centerIn: parent; spacing: 10
        UserAvatar {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 116; height: 116; radius: 58
            border.width: 4; border.color: orbit.tones[orbit.selected]
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "See you soon, " + (Config.options.profile.displayName || SystemInfo.username)
            textFormat: Text.PlainText
            width: orbit.orbitRadius * 1.42
            horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
            font.pixelSize: 21; font.bold: true; color: "#fff1e7"
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: DateTime.time + (Battery.available ? "   ·   " + Math.round(Battery.percentage*100) + "% battery" : "")
            font.pixelSize: 14; color: "#f8ded4"
        }
    }
    Repeater {
        model: 6
        Rectangle {
            id: key
            required property int index
            readonly property var action: orbit.actions[index]
            readonly property bool lit: orbit.selected === index
            readonly property color tone: orbit.tones[index]
            width: Math.min(94, orbit.orbitRadius*0.48); height: width
            x: (orbit.width-width)/2 + orbit.orbitRadius*Math.sin(index*Math.PI/3)
            y: (orbit.height-height)/2 - orbit.orbitRadius*Math.cos(index*Math.PI/3)
            radius: lit ? 24 : width/2
            scale: tap.pressed ? 0.94 : lit ? 1.09 : 1
            color: lit ? tone : "#ec211c22"
            border.color: tone
            Behavior on radius { NumberAnimation { duration: 160 } }
            Behavior on scale { NumberAnimation { duration: 160 } }
            Behavior on color { ColorAnimation { duration: 140 } }
            HoverHandler { cursorShape: Qt.PointingHandCursor; onHoveredChanged: if (hovered) orbit.selected = key.index }
            TapHandler { id: tap; onTapped: key.action.clicked() }
            Column {
                anchors.centerIn: parent; spacing: 5
                MaterialSymbol { anchors.horizontalCenter: parent.horizontalCenter; text: key.action.buttonIcon; iconSize: 28; color: key.lit ? "#211c22" : key.tone }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: key.action.buttonText; color: key.lit ? "#211c22" : "#fff5ed"; font.pixelSize: 12; font.bold: true }
            }
        }
    }
}
