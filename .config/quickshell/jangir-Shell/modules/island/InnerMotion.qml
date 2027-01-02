pragma ComponentBehavior: Bound
import QtQuick
import "."

Item {
    id: rail
    required property string design
    required property real phase
    property bool reverse: false
    readonly property bool braid: design === "braid"
    readonly property bool stars: design === "starfall"
    width: braid ? 92 : stars ? 82 : 70
    height: 26
    transform: Scale { origin.x: rail.width / 2; xScale: rail.reverse ? -1 : 1 }

    Repeater {
        model: !rail.visible || rail.stars ? 0 : rail.braid ? 40 : 14
        delegate: Rectangle {
            required property int index
            readonly property real t: rail.braid ? (index % 20) / 19 : index / 13
            readonly property real angle: 2 * Math.PI * (1.5 * t - rail.phase) + (index >= 20 ? Math.PI : 0)
            readonly property real depth: (1 + Math.cos(angle)) / 2
            readonly property real pulse: Math.pow(0.5 + 0.5 * Math.cos(2 * Math.PI * (t + rail.phase)), 4)
            x: 3 + t * (rail.width - 6) - width / 2
            y: (rail.height - height) / 2 + (rail.braid ? 8 * Math.sin(angle) * Math.sin(Math.PI*t) : 0)
            width: rail.braid ? 2 + 3 * depth : 3
            height: rail.braid ? width : 4 + 17 * pulse
            radius: width / 2
            z: depth
            opacity: rail.braid ? 0.36 + 0.64 * depth : 0.45 + 0.55 * pulse
            color: rail.braid ? (index >= 20 ? Theme.tail : Theme.edge) : Theme.mix(Theme.edge, Theme.tail, t)
        }
    }
    Repeater {
        model: rail.visible && rail.stars ? 4 : 0
        delegate: Item {
            id: comet
            required property int index
            readonly property real progress: (rail.phase + index * 0.25) % 1
            readonly property color tint: index % 2 ? Theme.tail : Theme.edge
            width: 20; height: 8
            x: progress * (rail.width - width)
            y: 1 + (index * 7 % 4) * 5
            opacity: Math.sin(Math.PI * progress)
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 16; height: 2; radius: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 1; color: comet.tint }
                }
            }
            Rectangle {
                x: 15; width: 2; height: 8; radius: 1
                color: comet.tint
            }
            Rectangle {
                x: 12; y: 3; width: 8; height: 2; radius: 1
                color: comet.tint
            }
        }
    }
}
