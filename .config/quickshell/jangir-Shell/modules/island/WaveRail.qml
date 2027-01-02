import QtQuick
import "."

Item {
    required property var bar
    id: rail
    property bool reverse: false
    width: 72
    height: 22
    property real phase: 0
    readonly property bool scanner: bar.railMotion === "scanner"
    readonly property bool helix: bar.railMotion === "helix"
    readonly property bool stream: bar.railMotion === "stream"
    readonly property bool showAudio: rail.bar.sonar && rail.bar.visualizerEnabled && rail.bar.isAudioPlaying
    NumberAnimation on phase {
        from: 0
        to: 1
        duration: 2200
        loops: Animation.Infinite
        running: rail.visible && rail.bar.matrixStreamEnabled && !rail.showAudio
    }
    AudioVisualizer {
        anchors.centerIn: parent
        visible: rail.showAudio
        active: visible
        barCount: 8
        barColor: Theme.edge
        tipColor: Theme.tail
        cavaValues: rail.bar.cavaBars
        mirror: rail.reverse
    }
    Repeater {
        model: rail.showAudio ? 0 : rail.helix ? 24 : rail.stream ? 4 : 12
        Rectangle {
            required property int index
            readonly property real t: (rail.reverse ? 11 - index % 12 : index % 12) / 11
            readonly property real travel: (rail.phase + index / 4) % 1
            readonly property real angle: (t - rail.phase) * 2 * Math.PI + (index >= 12 ? Math.PI : 0)
            readonly property real wave: Math.sin(angle)
            readonly property real depth: (1 + Math.cos(angle)) / 2
            readonly property real beam: Math.exp(-65 * Math.pow(t - 0.5 + 0.5*Math.cos(rail.phase * 2*Math.PI), 2))
            readonly property bool dots: rail.helix || rail.bar.railMotion === "ripples"
            x: rail.stream ? (rail.reverse ? 1 - travel : travel) * (rail.width - width) : index % 12 * 6 + 3 - width / 2
            y: (rail.height - height) / 2 + (dots ? 6 * wave : 0)
            width: rail.helix ? 2 + 3 * depth : 3
            height: rail.scanner ? 3 + 15*beam : dots || rail.stream ? width : 3 + 14 * Math.pow((wave + 1) / 2, 2)
            radius: width / 2
            opacity: rail.scanner ? 0.24 + 0.76*beam : rail.helix ? 0.3 + 0.7 * depth : rail.stream ? Math.sin(travel * Math.PI) : 0.42 + 0.58 * (wave + 1) / 2
            color: rail.helix ? (index < 12 ? Theme.edge : Theme.tail) : Theme.mix(Theme.edge, Theme.tail, t)
        }
    }
}
