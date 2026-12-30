pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Rectangle {
    id: face
    required property var widget
    readonly property string design: widget.contentStyle
    readonly property bool small: width < 190
    readonly property bool tall: height > 180
    readonly property color accent: widget.wallPalette?.primary ?? "#a2e5d6"
    readonly property color second: widget.wallPalette?.secondary ?? "#e2b7ff"
    radius: 24
    color: Qt.alpha(widget.wallPalette?.base ?? "#161926",widget.surfaceOpacity)
    Loader {
        anchors.fill: parent
        sourceComponent: face.widget.configEntryName === "calendar" ? calendar : profile
    }
    Component {
        id: calendar
        Item {
            id: dates
            readonly property date today: DateTime.clock.date
            readonly property bool flip: face.design === "Flip"
            readonly property date shown: new Date(today.getFullYear(),today.getMonth(),today.getDate()+shift)
            property int shift: 0
            Column {
                visible: dates.flip
                anchors.centerIn: parent
                spacing: face.tall ? 12 : 5
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDate(dates.shown, "ddd, MMM").toUpperCase()
                    font { pixelSize: face.tall ? 16 : 12; letterSpacing: 2 }
                    color: face.accent
                }
                Row {
                    spacing: 5
                    Repeater {
                        model: 2
                        Rectangle {
                            required property int index
                            width: face.tall ? 90 : face.small ? 46 : 65
                            height: face.tall ? 112 : 65
                            radius: width*0.16
                            color: "#262531"
                            Text {
                                anchors.centerIn: parent
                                font { pixelSize: parent.height*0.8; weight: Font.Bold }
                                color: "#f9f2e5"
                                text: Qt.formatDate(dates.shown,"dd").charAt(parent.index)
                            }
                            Rectangle { anchors.centerIn: parent; width: parent.width; height: 2; color: "#15141b" }
                        }
                    }
                }
                Text {
                    visible: face.tall
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDate(dates.shown,"yyyy"); color: face.second; font.letterSpacing: 4
                }
            }
            Column {
                visible: !dates.flip
                anchors.centerIn: parent
                spacing: face.tall ? 7 : 3
                Repeater {
                    model: face.tall ? 5 : 3
                    Rectangle {
                        id: line
                        required property int index
                        readonly property int delta: index - (face.tall ? 2 : 1)
                        readonly property date day: new Date(dates.shown.getFullYear(),dates.shown.getMonth(),dates.shown.getDate()+delta)
                        width: face.width-26; height: face.tall ? 36 : 28
                        radius: height/2; color: !delta ? face.accent : "transparent"
                        opacity: Math.abs(delta) === 2 ? 0.55 : 1
                        Text {
                            x: 10; anchors.verticalCenter: parent.verticalCenter
                            text: Qt.formatDate(line.day,face.small ? "ddd" : "dddd")
                            color: line.delta ? "white" : "#142223"
                            font.pixelSize: face.tall ? 16 : 13
                        }
                        Text {
                            anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                            text: Qt.formatDate(line.day,face.small ? "dd" : "MMM dd")
                            color: line.delta ? face.second : "#142223"
                            font.weight: Font.Bold; font.pixelSize: 13
                        }
                    }
                }
            }
            WheelHandler { onWheel: event => dates.shift += event.angleDelta.y < 0 ? 1 : -1 }
            TapHandler { onDoubleTapped: dates.shift = 0 }
        }
    }
    Component {
        id: profile
        Item {
            readonly property bool cover: face.design === "Cover"
            readonly property bool stacked: cover || face.small
            Image {
                visible: parent.cover
                anchors.fill: parent
                source: visible ? DesktopWidgets.artwork : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 480
                opacity: 0.57 * face.widget.surfaceOpacity
                layer.enabled: visible
                layer.effect: OpacityMask {
                    maskSource: Rectangle { width: face.width; height: face.height; radius: face.radius }
                }
            }
            UserAvatar {
                id: avatar
                width: face.tall ? 102 : parent.stacked ? 48 : 78; height: width
                radius: parent.stacked ? width/2 : 14
                x: parent.stacked ? (parent.width-width)/2 : 16
                y: parent.stacked ? (face.tall ? 35 : 9) : (parent.height-height)/2
            }
            Column {
                x: parent.stacked ? 8 : avatar.width+29
                width: parent.width-x-8
                y: parent.stacked ? avatar.y+avatar.height+7 : (parent.height-height)/2
                spacing: 3
                Text {
                    width: parent.width; horizontalAlignment: Text.AlignHCenter
                    font.family: face.design === "Console" ? "monospace" : "sans-serif"
                    text: face.design === "Console" ? "> " + SystemInfo.username : Config.options.profile.displayName || SystemInfo.username
                    font.pixelSize: face.small ? 14 : 19; font.bold: true; color: "white"; elide: Text.ElideRight
                }
                Text {
                    width: parent.width; horizontalAlignment: Text.AlignHCenter
                    text: face.design === "Cover" ? SystemInfo.distroName : "$ up " + DateTime.uptime
                    color: face.accent; font.pixelSize: 12; elide: Text.ElideRight
                }
            }
        }
    }
}
