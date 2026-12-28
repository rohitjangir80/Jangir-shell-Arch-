pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import Qt5Compat.GraphicalEffects
import Quickshell.Services.Mpris
import qs.modules.common.widgets
import qs.modules.common.functions

Item {
    id: vinyl
    required property MprisPlayer player
    required property string artwork
    required property var placement
    required property Item deck

    property bool lyricsOpen: false
    readonly property bool current: player === LyricsService.activePlayer
    implicitHeight: lyricsOpen ? 324 : 112

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 29
        color: "#e0181727"
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: Rectangle { width: vinyl.width - 4; height: vinyl.height - 4; radius: 29 }
        }
        Image {
            anchors.fill: parent
            source: vinyl.artwork
            sourceSize: Qt.size(64,64)
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            opacity: 0.36
            scale: 1.25
            layer.enabled: true
            layer.effect: FastBlur { radius: 60 }
        }
        Rectangle {
            anchors.fill: parent
            radius: 29
            border.color: "#49e4ddff"
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#553a3058" }
                GradientStop { position: 0.65; color: "#99161425" }
                GradientStop { position: 1; color: "#76502e48" }
            }
        }
    }
    Item {
        width: parent.width
        height: 112
        Item {
            id: disc
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 92
            height: width
            Rectangle {
                anchors.fill: parent
                anchors.topMargin: 3
                anchors.bottomMargin: -3
                radius: width / 2
                color: "#45000000"
                layer.enabled: true
                layer.effect: FastBlur { radius: 10; transparentBorder: true }
            }
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "#101014"
                border.color: "#55ffffff"
                Repeater {
                    model: 11
                    Rectangle {
                        required property int index
                        anchors.centerIn: parent
                        width: 86 - index * 3.5
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.color: index % 3 === 0 ? "#19ffffff" : "#0effffff"
                    }
                }
                ConicalGradient {
                    anchors.fill: parent
                    angle: 33
                    source: Rectangle { width: 92; height: 92; radius: 46 }
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#00ffffff" }
                        GradientStop { position: 0.13; color: "#31decfff" }
                        GradientStop { position: 0.24; color: "#00ffffff" }
                        GradientStop { position: 0.5; color: "#00ffffff" }
                        GradientStop { position: 0.63; color: "#26fff1d9" }
                        GradientStop { position: 0.74; color: "#00ffffff" }
                        GradientStop { position: 1; color: "#00ffffff" }
                    }
                }
            }
            Rectangle {
                id: label
                anchors.centerIn: parent
                width: 44
                height: width
                radius: 22
                color: "#a78fa9"
                layer.enabled: true
                layer.effect: OpacityMask { maskSource: Rectangle { width: 44; height: 44; radius: 22 } }
                Image {
                    anchors.fill: parent
                    source: vinyl.artwork
                    sourceSize: Qt.size(128,128)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                RotationAnimator on rotation {
                    from: 0; to: 360; duration: 16000
                    loops: Animation.Infinite
                    running: true
                    paused: !vinyl.player?.isPlaying
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: 7; height: 7; radius: 4
                color: "#191720"
                border.color: "#99ffffff"
            }
            Repeater {
                model: 3
                MouseArea {
                    id: control
                    required property int index
                    x: index === 0 ? 0 : index === 1 ? 25 : 67
                    width: index === 1 ? 42 : 25
                    height: 46
                    anchors.verticalCenter: parent.verticalCenter
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    onClicked: {
                        if (index === 0) vinyl.player.previous()
                        else if (index === 1) vinyl.player.togglePlaying()
                        else vinyl.player.next()
                    }
                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: control.index === 0 ? "skip_previous" : control.index === 2 ? "skip_next" : vinyl.player?.isPlaying ? "pause" : "play_arrow"
                        fill: 1
                        iconSize: control.index === 1 ? 24 : 17
                        color: "white"
                        style: Text.Raised
                        styleColor: "#99000000"
                        opacity: control.containsMouse ? 1 : control.index === 1 ? 0 : 0.72
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                    }
                }
            }
        }

        Column {
            x: 116
            width: parent.width - x - 58
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Repeater {
                model: 2
                Text {
                    required property int index
                    width: parent.width
                    text: index === 0 ? (StringUtils.cleanMusicTitle(vinyl.player?.trackTitle ?? "") || "Untitled") : (vinyl.player?.trackArtist || vinyl.player?.identity || "")
                    elide: Text.ElideRight
                    color: index === 0 ? "#ffffff" : "#dedce7"
                    font.pixelSize: index === 0 ? 14 : 11
                    font.weight: index === 0 ? Font.DemiBold : Font.Medium
                    font.capitalization: Font.AllUppercase
                    font.letterSpacing: index === 0 ? 0.55 : 1.3
                    style: Text.Raised
                    styleColor: "#ba101018"
                    layer.enabled: true
                    layer.effect: DropShadow { radius: 5; samples: 11; color: "#da101018"; verticalOffset: 1 }
                }
            }
        }
        MediaGrip {
            placement: vinyl.placement
            deck: vinyl.deck
            compact: true
            onSwitchMode: vinyl.placement.compact = false
        }
        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 15
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            height: 34
            radius: 17
            z: 12
            color: vinyl.lyricsOpen ? "#dac6ff" : lyricsButton.containsMouse ? "#44ffffff" : "#1fffffff"
            border.color: "#34ffffff"
            MaterialSymbol {
                anchors.centerIn: parent
                text: "lyrics"
                iconSize: 19
                fill: vinyl.lyricsOpen ? 1 : 0
                color: vinyl.lyricsOpen ? "#271a38" : "#f3eaff"
            }
            MouseArea {
                id: lyricsButton
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                Accessible.name: "Toggle lyrics"
                onClicked: vinyl.lyricsOpen = !vinyl.lyricsOpen
            }
        }
    }
    Rectangle {
        visible: vinyl.lyricsOpen
        anchors.fill: parent
        anchors.margins: 12
        anchors.topMargin: 112
        radius: 20
        color: "#590c0918"
        border.color: "#16ffffff"
        Loader {
            anchors.fill: parent
            anchors.margins: 12
            clip: true
            active: vinyl.lyricsOpen && vinyl.current && LyricsService.status === "ok"
            sourceComponent: Lyrics {
                textAlignment: Text.AlignHCenter
                activeColor: "#ead6ff"
                dimColor: "#d8cde8"
                textColor: "#fffaff"
                animateTransitions: true
                lineSpacing: 4
            }
        }
        Text {
            anchors.centerIn: parent
            visible: !vinyl.current || LyricsService.status !== "ok"
            color: "#eadff9"
            font.pixelSize: 13
            text: !vinyl.current ? "Play this track to see lyrics"
                : LyricsService.status === "loading" ? "Finding lyrics…"
                : "Lyrics unavailable · Tap to retry"
            MouseArea {
                anchors.fill: parent
                enabled: vinyl.current && LyricsService.status !== "loading"
                cursorShape: Qt.PointingHandCursor
                onClicked: LyricsService.restartLyrics()
            }
        }
    }
}
