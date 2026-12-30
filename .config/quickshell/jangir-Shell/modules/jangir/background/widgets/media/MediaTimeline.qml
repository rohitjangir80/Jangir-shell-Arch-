import QtQuick
import Quickshell.Io

Item {
    id: timeline
    required property var player
    readonly property bool playing: timeline.player?.isPlaying ?? false
    function clock(seconds) {
        const n = Math.max(0, Math.floor(seconds || 0))
        return Math.floor(n / 60) + ":" + String(n % 60).padStart(2,"0")
    }
    readonly property string playerName: (timeline.player?.dbusName ?? "").replace(/^org\.mpris\.MediaPlayer2\./, "")
    readonly property string trackKey: JSON.stringify([playerName, timeline.player?.trackTitle,
        timeline.player?.trackArtists, timeline.player?.metadata?.["mpris:trackid"]])
    readonly property real durationSeconds: Math.max(0, timeline.player?.length ?? 0)
    property real sampledSeconds: -1
    readonly property real elapsed: {
        const seconds = sampledSeconds >= 0 ? sampledSeconds : (timeline.player?.position ?? 0)
        return Math.max(0, Math.min(seconds, durationSeconds || Infinity))
    }
    function refreshPosition() {
        if (!visible || !playerName || positionQuery.running) return
        positionQuery.key = trackKey
        positionQuery.command = ["playerctl", "--player", playerName, "position"]
        positionQuery.running = true
    }
    onTrackKeyChanged: {
        sampledSeconds = -1
        Qt.callLater(refreshPosition)
    }
    onPlayingChanged: Qt.callLater(refreshPosition)
    onVisibleChanged: if (visible) Qt.callLater(refreshPosition)
    Component.onCompleted: Qt.callLater(refreshPosition)
    // Query the player itself. Emitting positionChanged only rereads
    // Quickshell's extrapolated clock, which can drift across tracks.
    Process {
        id: positionQuery
        property string key
        stdout: StdioCollector {
            onStreamFinished: {
                if (positionQuery.key !== timeline.trackKey) {
                    Qt.callLater(timeline.refreshPosition)
                    return
                }
                const seconds = Number(text.trim())
                timeline.sampledSeconds = text.trim() && isFinite(seconds) ? seconds : -1
            }
        }
    }
    Timer {
        running: timeline.visible && timeline.playing && !!timeline.playerName
        interval: 1000
        repeat: true
        onTriggered: timeline.refreshPosition()
    }
}
