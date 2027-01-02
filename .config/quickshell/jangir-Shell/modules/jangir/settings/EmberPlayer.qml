pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

ClippingRectangle {
    id: deck
    property bool mini: false
    readonly property var player: MprisController.activePlayer
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string art: player?.trackArtUrl || Config.options.background.wallpaperPath
    readonly property real duration: player?.length ?? 0
    property var bands: []
    function stamp(seconds) {
        const n = Math.floor(Math.max(0, seconds || 0))
        return Math.floor(n/60) + ":" + String(n%60).padStart(2,"0")
    }
    radius: 20
    color: "#201c24"
    Image { id: cover; anchors.fill: parent; visible: false; fillMode: Image.PreserveAspectCrop; source: deck.art; sourceSize.width: 640; asynchronous: true }
    FastBlur { anchors.fill: parent; source: cover; radius: 60 }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: "#921a1927" }
            GradientStop { position: 1; color: "#ed201518" }
        }
    }
    Timer { running: deck.visible && deck.playing; interval: 1000; repeat: true; onTriggered: deck.player?.positionChanged() }
    Process {
        running: deck.visible && deck.playing
        command: ["cava","-p",FileUtils.trimFileProtocol(Directories.scriptPath)+"/cava/raw_output_config.txt"]
        stdout: SplitParser {
            onRead: data => deck.bands = data.split(";").filter(x => x.length).map(Number)
        }
    }
    RowLayout {
        anchors.fill: parent
        anchors.margins: deck.mini ? 14 : 40
        anchors.bottomMargin: deck.mini ? 26 : 125
        spacing: deck.mini ? 12 : 42
        Rectangle {
            id: vinyl
            Layout.preferredWidth: Math.min(deck.width * 0.32, parent.height * 0.91)
            Layout.preferredHeight: Layout.preferredWidth
            radius: deck.mini ? 18 : width/2
            color: "#141418"; border.width: 2; border.color: "#90f6c6ae"
            Repeater {
                model: deck.mini ? 0 : 12
                Rectangle {
                    required property int index
                    anchors.centerIn: parent; width: vinyl.width*(0.54 + index*0.037); height: width; radius: width/2
                    color: "transparent"; border.color: "#15ffffff"
                }
            }
            ClippingRectangle {
                anchors.centerIn: parent
                width: deck.mini ? parent.width-6 : parent.width*0.53
                height: width; radius: deck.mini ? 16 : width/2
                color: "#322b33"
                Image {
                    anchors.fill: parent; source: deck.art; sourceSize.width: 440; asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    RotationAnimator on rotation { from: 0; to: 360; duration: 24000; loops: Animation.Infinite; running: !deck.mini && deck.playing && deck.visible }
                }
                Rectangle { visible: !deck.mini; anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: "#17151a"; border.color: "#eeae9a" }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true; Layout.minimumWidth: 0
            spacing: deck.mini ? 4 : 13
            Text { Layout.fillWidth: true; text: deck.player?.identity || "MEDIA"; font.bold: true; font.letterSpacing: 1; color: "#f2ca94"; elide: Text.ElideRight }
            Text {
                Layout.fillWidth: true; text: deck.player?.trackTitle || "Nothing playing"
                textFormat: Text.PlainText; color: "#fff3ee"; font.pixelSize: deck.mini ? 16 : 36
                font.bold: true; maximumLineCount: deck.mini ? 1 : 2; wrapMode: Text.Wrap; elide: Text.ElideRight
            }
            Text { Layout.fillWidth: true; text: deck.player?.trackArtist || ""; color: "#ffb5a3"; font.pixelSize: deck.mini ? 12 : 20; elide: Text.ElideRight; textFormat: Text.PlainText }
            Text { visible: !deck.mini; Layout.fillWidth: true; text: deck.player?.trackAlbum || ""; color: "#dfcaca"; elide: Text.ElideRight; textFormat: Text.PlainText }
            Slider {
                id: seek
                Layout.fillWidth: true
                Layout.preferredHeight: 18
                enabled: !!deck.player?.canSeek && deck.duration > 0
                value: deck.duration ? deck.player.position / deck.duration : 0
                onMoved: if (deck.player) deck.player.position = value * deck.duration
                padding: 0
                background: Item {
                    width: seek.width; height: 18
                    Rectangle {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width*(1-seek.position); height: 3; radius: 2; color: "#46ffffff"
                    }
                    WavyLine {
                        id: progress
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width*seek.position; height: 18
                        fullLength: Math.max(1,seek.width)
                        frequency: fullLength / 32
                        lineWidth: 3; amplitudeMultiplier: 1.45; color: "#f4ab9d"
                        onWidthChanged: requestPaint()
                        Timer { running: progress.visible && deck.playing; interval: 45; repeat: true; onTriggered: progress.requestPaint() }
                    }
                }
                handle: Rectangle { x: (seek.width-width)*seek.position; y: 1; width: 4; height: 16; radius: 2; color: "#ffccae" }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: deck.stamp(deck.player?.position); color: "#f1d8cb"; font.pixelSize: 11 }
                Item { Layout.fillWidth: true }
                Repeater {
                    model: ["skip_previous",deck.playing ? "pause" : "play_arrow","skip_next"]
                    Rectangle {
                        required property string modelData
                        required property int index
                        implicitWidth: deck.mini ? 30 : 60; implicitHeight: implicitWidth
                        radius: width*0.32; color: index===1 ? "#eda59a" : hover.hovered ? "#28ffffff" : "transparent"
                        enabled: !!deck.player; opacity: enabled ? 1 : 0.5
                        MaterialSymbol { anchors.centerIn: parent; text: parent.modelData; color: parent.index===1 ? "#25191b" : "#ffcfbd"; iconSize: deck.mini ? 19 : 30 }
                        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: parent.index===0 ? deck.player.previous() : parent.index===1 ? deck.player.togglePlaying() : deck.player.next() }
                    }
                }
                Item { Layout.fillWidth: true }
                Text { text: deck.stamp(deck.duration); color: "#f1d8cb"; font.pixelSize: 11 }
            }
        }
    }
    Row {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottomMargin: deck.mini ? 4 : 16
        spacing: 3
        Repeater {
            model: deck.mini ? 34 : 50
            Rectangle {
                required property int index
                anchors.bottom: parent.bottom
                width: Math.max(1,(deck.width-28)/parent.children.length-3)
                height: 3 + (deck.mini ? 18 : 80)*Math.min(1,(deck.playing ? deck.bands[index % Math.max(1,deck.bands.length)] || 0 : 0)/1000)
                radius: 3; opacity: 0.63
                color: index%17 < 6 ? "#eeaa98" : index%17 < 11 ? "#69c6b8" : "#f0cc8e"
                Behavior on height { NumberAnimation { duration: 75 } }
            }
        }
    }
}
