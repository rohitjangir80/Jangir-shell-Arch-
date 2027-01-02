pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "."

Item {
    id: meter
    required property string design
    required property bool brightness
    required property bool muted
    required property real value
    readonly property bool dial: design === "dial"
    readonly property bool wave: design === "wave"
    readonly property color ink: muted ? Theme.error : brightness ? Theme.tail : Theme.edge
    readonly property string glyph: brightness ? "light_mode" : muted ? "volume_off" : value < 0.5 ? "volume_down" : "volume_up"
    readonly property string caption: muted ? "Muted" : Math.round(value * 100) + "%"
    property real level: muted ? 0 : Math.max(0, Math.min(1, value))
    Behavior on level { NumberAnimation { duration: 135; easing.type: Easing.OutCubic } }

    RowLayout {
        anchors.fill: parent
        spacing: 10
        Item {
            Layout.preferredWidth: meter.dial ? 36 : 24
            Layout.preferredHeight: width
            Repeater {
                model: meter.dial ? 28 : 0
                delegate: Item {
                    required property int index
                    anchors.fill: parent
                    rotation: -140 + index * 280 / 27
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 2; height: 4; radius: 1
                        color: index < meter.level * 28 ? meter.ink : Qt.alpha(Theme.foreground, 0.18)
                    }
                }
            }
            MaterialSymbol {
                anchors.centerIn: parent
                text: meter.glyph
                iconSize: meter.dial ? 17 : 21
                color: meter.ink
            }
        }
        Text {
            visible: meter.dial
            text: meter.brightness ? "Brightness" : "Volume"
            font.family: "Outfit"; font.pixelSize: 14; font.weight: Font.DemiBold
            color: Theme.foreground
        }
        Item {
            id: track
            Layout.fillWidth: true
            Layout.preferredHeight: 28
            Rectangle {
                visible: meter.dial
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 3; radius: 1.5
                color: Qt.alpha(Theme.foreground,0.16)
                Rectangle {
                    width: parent.width * meter.level; height: parent.height; radius: 1.5
                    color: meter.ink
                    Rectangle {
                        anchors.right: parent.right; anchors.rightMargin: -4
                        anchors.verticalCenter: parent.verticalCenter
                        width: 9; height: 9; radius: 5; color: meter.ink
                    }
                }
            }
            Repeater {
                model: meter.dial ? 0 : Math.max(1, Math.floor(track.width / (meter.wave ? 6 : 12)))
                delegate: Rectangle {
                    required property int index
                    readonly property real step: track.width / bars.count
                    readonly property real pos: (index + 0.5) / bars.count
                    x: index * step + 1.5
                    width: Math.max(1,step - 3)
                    anchors.verticalCenter: parent.verticalCenter
                    height: meter.wave ? 4 + 20 * Math.pow(Math.sin(index * 0.31 - meter.level * 5), 2)
                        * (pos <= meter.level ? 1 : 0.23) : index % 5 === 4 ? 21 : 14
                    radius: meter.wave ? width / 2 : 2
                    color: pos > meter.level ? Qt.alpha(Theme.foreground,0.17)
                        : Qt.tint(meter.ink, Qt.alpha(meter.brightness ? Theme.edge : Theme.tail, pos * 0.8))
                }
                id: bars
            }
        }
        Text {
            Layout.preferredWidth: 54
            horizontalAlignment: Text.AlignRight
            text: meter.caption
            font.family: "Outfit"; font.pixelSize: 15; font.weight: Font.DemiBold
            color: meter.muted ? Theme.error : Theme.foreground
        }
    }
}
