pragma ComponentBehavior: Bound
import QtQuick
import Qt5Compat.GraphicalEffects
import qs.modules.common.widgets
import qs.services
import Quickshell
import Quickshell.Io

Rectangle {
    id: deck
    required property var widget
    // The Electron tray knows the artwork even before MPRIS exposes a player.
    readonly property var bitWindow: HyprlandData.windowList.find(win =>
        win.mapped && [win.class, win.initialClass].some(name =>
            /^(?:@bitchord\/desktop|bitchord(?:-desktop)?)$/i.test(name ?? ""))) ?? null
    FileView {
        id: tray
        property var track: null
        path: deck.bitWindow ? Quickshell.env("XDG_RUNTIME_DIR") + "/bitchord-widget.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try { track = JSON.parse(text()) } catch (e) { track = null }
        }
        onLoadFailed: track = null
    }
    readonly property var bitTrack: bitWindow && tray.track?.pid === bitWindow.pid && tray.track.hasTrack ? tray.track : null
    readonly property bool sameTrack: !!bitTrack && widget.currentPlayer?.trackTitle === bitTrack.title
        && (!widget.currentPlayer?.trackArtist || widget.currentPlayer.trackArtist === bitTrack.artist)
    readonly property var player: bitTrack?.playing && !sameTrack && !widget.currentPlayer?.isPlaying
        ? null : widget.currentPlayer
    readonly property string idleBitChord: player ? "" : bitWindow?.address ?? ""
    Socket {
        id: controls
        property string action: ""
        path: deck.bitWindow ? Quickshell.env("XDG_RUNTIME_DIR") + "/bitchord-" + deck.bitWindow.pid + ".sock" : ""
        function send(index) {
            action = ["previous", "togglePlay", "next"][index]
            if (connected) deliver()
            else connected = true
        }
        function deliver() {
            write(action + "\n")
            flush()
            action = ""
        }
        onConnectionStateChanged: if (connected && action) deliver()
    }
    readonly property bool playing: player ? !!player.isPlaying : !!bitTrack?.playing
    readonly property string coverSource: {
        const cover = bitTrack?.artworkUrl ?? ""
        if ((!player || (sameTrack && !player.trackArtUrl)) && /^https?:\/\//i.test(cover))
            return cover
        return player ? widget.displayedArtFilePath : ""
    }
    readonly property bool prism: widget.contentStyle === "Prism CD"
    readonly property color glint: widget.wallPalette?.secondary ?? "#eab9ff"
    MediaTimeline { id: timeline; player: deck.player; visible: deck.prism }
    readonly property bool retro: widget.contentStyle === "Retro CD"
    readonly property bool tape: widget.contentStyle === "Cassette"
    readonly property bool cover: widget.contentStyle === "Cinema"
    readonly property bool mini: width < 190
    readonly property bool stacked: mini || (height > 180 && width < 350)
    readonly property color ink: retro ? "#382c24" : "#fbf8f6"
    readonly property color accent: retro ? "#c64520" : tape ? "#ffbb79" : widget.wallPalette?.primary ?? "#93f3e0"
    readonly property string title: player?.trackTitle || (idleBitChord ? bitTrack?.title || "BitChord" : "Nothing playing")
    readonly property string artist: player?.trackArtist || player?.identity || (idleBitChord ? bitTrack?.artist || "Choose a track" : "Media")
    radius: retro ? 17 : 24
    color: Qt.alpha(retro ? "#efe2c6" : tape ? "#221e2c" : "#141722",widget.surfaceOpacity)
    Image {
        visible: deck.cover
        anchors.fill: parent
        source: visible ? deck.coverSource : ""
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        layer.enabled: visible
        layer.effect: OpacityMask {
            maskSource: Rectangle { width: deck.width; height: deck.height; radius: deck.radius }
        }
    }
    Rectangle {
        visible: deck.cover
        anchors.fill: parent; radius: deck.radius
        gradient: Gradient {
            orientation: deck.stacked ? Gradient.Vertical : Gradient.Horizontal
            GradientStop { position: 0; color: "#18070c18" }
            GradientStop { position: 1; color: "#ef0c0c19" }
        }
    }
    Item {
        id: art
        visible: !deck.cover
        width: deck.mini ? (deck.prism ? 64 : 72) : deck.stacked ? (deck.prism ? 112 : 122) : Math.min(deck.height-18,deck.width*0.42)
        height: width
        x: deck.stacked ? (parent.width-width)/2 : 10
        y: deck.stacked ? 7 : (parent.height-height)/2
        Rectangle {
            anchors.fill: parent; radius: deck.retro ? 14 : width/2
            visible: deck.retro
            color: deck.retro ? "#483e32" : "#191c27"
            border.width: 2; border.color: deck.retro ? "#968671" : "#80ffffff"
        }
        Item {
            id: disc
            visible: !deck.tape
            anchors.fill: parent; anchors.margins: deck.retro ? 7 : 0
            RotationAnimation on rotation {
                from: 0; to: 360; duration: deck.retro ? 7800 : 12000
                loops: Animation.Infinite
                running: disc.visible
                paused: running && !deck.playing
            }
            Rectangle { id: mask; anchors.fill: parent; radius: width/2; visible: false }
            ConicalGradient {
                anchors.fill: parent
                source: mask
                visible: deck.retro
                gradient: Gradient {
                    GradientStop { position: 0; color: "#98a5ca" }
                    GradientStop { position: 0.13; color: "#fefee5" }
                    GradientStop { position: 0.20; color: "#76dfef" }
                    GradientStop { position: 0.31; color: "#616187" }
                    GradientStop { position: 0.44; color: "#ffbedb" }
                    GradientStop { position: 0.52; color: "#fff2d1" }
                    GradientStop { position: 0.65; color: "#8595ad" }
                    GradientStop { position: 0.82; color: "#dbfffe" }
                    GradientStop { position: 1; color: "#98a5ca" }
                }
            }
            Rectangle {
                anchors.centerIn: parent; width: parent.width*(deck.retro ? 0.56 : 1); height: width; radius: width/2
                color: deck.retro ? "#eb682d" : "#39335d"
                Image {
                    anchors.fill: parent
                    source: deck.coverSource
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    layer.enabled: true
                    layer.effect: OpacityMask { maskSource: mask }
                }
            }
            Item {
                anchors.fill: parent
                visible: deck.prism
                ConicalGradient {
                    anchors.fill: parent
                    source: mask
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#00141625" }
                        GradientStop { position: 0.12; color: "#09141b29" }
                        GradientStop { position: 0.18; color: Qt.alpha(deck.glint,0.28) }
                        GradientStop { position: 0.21; color: "#63ffffff" }
                        GradientStop { position: 0.26; color: Qt.alpha(deck.accent,0.31) }
                        GradientStop { position: 0.34; color: "#13111921" }
                        GradientStop { position: 0.56; color: "#13111921" }
                        GradientStop { position: 0.67; color: Qt.alpha(deck.accent,0.27) }
                        GradientStop { position: 0.71; color: "#70fffce5" }
                        GradientStop { position: 0.76; color: Qt.alpha(deck.glint,0.3) }
                        GradientStop { position: 0.86; color: "#11151828" }
                        GradientStop { position: 1; color: "#00141625" }
                    }
                }
                Repeater {
                    model: 8
                    Rectangle {
                        required property int index
                        anchors.centerIn: parent
                        width: parent.width*(0.62+index*0.047); height: width
                        radius: width/2; color: "transparent"
                        border.color: index%3 ? "#1cffffff" : "#25080c15"
                    }
                }
                Rectangle {
                    anchors.centerIn: parent; width: parent.width*0.36; height: width; radius: width/2
                    color: Qt.alpha(deck.accent,0.88)
                    border.color: "#96ffffff"
                    Rectangle {
                        width: parent.width*0.75; height: width; radius: width/2
                        anchors.centerIn: parent; color: "transparent"; border.color: "#66131c25"
                    }
                    Rectangle {
                        width: parent.width*0.34; height: width; radius: width/2
                        anchors.centerIn: parent; color: "#12141e"; border.color: "#ccffffff"
                    }
                }
                Text {
                    x: parent.width*0.66; y: parent.height*0.18
                    text: "✦"; font.pixelSize: Math.max(10,parent.width*0.125); color: "white"
                }
            }
            Rectangle { visible: deck.retro; anchors.centerIn: parent; width: parent.width*0.21; height: width; radius: width/2; border.width: 3; border.color: "#d9d9d9"; color: "#22212a" }
            Rectangle { visible: deck.retro; x: parent.width*0.48; y: 2; width: 3; height: parent.width*0.085; radius: 2; color: "white" }
        }
        Rectangle {
            visible: deck.tape
            width: parent.width; height: width*0.75
            anchors.centerIn: parent; radius: 9; color: "#eddfc0"
            Rectangle { y: parent.height*0.13; width: parent.width; height: parent.height*0.13; color: "#f16749" }
            Rectangle { y: parent.height*0.26; width: parent.width; height: parent.height*0.08; color: "#f7b763" }
            Rectangle { anchors.centerIn: parent; width: parent.width*0.85; height: parent.height*0.38; radius: height/2; color: "#191723" }
            Repeater {
                model: 2
                Rectangle {
                    required property int index
                    width: parent.width*0.21; height: width; radius: width/2
                    x: parent.width*(index ? 0.69 : 0.1); anchors.verticalCenter: parent.verticalCenter
                    color: "#d8c8a1"
                    Text { anchors.centerIn: parent; text: "✹"; color: "#282134"; font.pixelSize: parent.width*0.9 }
                    RotationAnimation on rotation { running: deck.tape && deck.playing && deck.visible; from: 0; to: 360; duration: 4200; loops: Animation.Infinite }
                }
            }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height*0.8; width: parent.width*0.6; height: 4; radius: 2; color: "#6b6258" }
        }
    }
    Column {
        id: info
        x: deck.stacked ? 10 : deck.cover ? deck.width*0.37 : art.width+22
        width: parent.width-x-12
        y: deck.stacked ? parent.height-height-7 : (parent.height-height)/2
        spacing: deck.height > 180 && !deck.stacked ? 12 : 4
        Rectangle {
            visible: !deck.mini || deck.cover
            width: parent.width
            height: lines.implicitHeight+(deck.prism ? 0 : 8)
            radius: 6
            color: deck.retro ? "#31372d" : "transparent"
            Column {
                id: lines
                anchors.centerIn: parent
                width: parent.width-(deck.retro ? 14 : 0)
                spacing: 2
                Text {
                    visible: !deck.mini && (deck.width > 330 || deck.height > 180)
                    width: parent.width; elide: Text.ElideRight
                    text: deck.idleBitChord && !deck.bitTrack ? "READY" : (deck.playing ? "▶  " : "Ⅱ  ") + (deck.retro ? "COMPACT DISC" : deck.tape ? "SIDE A   •   STEREO" : deck.playing ? "NOW PLAYING" : "PAUSED")
                    font { pixelSize: 10; letterSpacing: 1.5; weight: Font.Bold }
                    color: deck.retro ? "#c6eba8" : deck.accent
                    horizontalAlignment: deck.stacked ? Text.AlignHCenter : Text.AlignLeft
                }
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: deck.title
                    font { family: deck.retro ? "monospace" : deck.cover ? "serif" : "sans-serif"; pixelSize: deck.mini ? 14 : deck.retro ? 15 : 18; bold: true }
                    color: deck.retro ? "#e3ffbe" : "white"
                    horizontalAlignment: deck.stacked ? Text.AlignHCenter : Text.AlignLeft
                }
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: deck.artist; font.pixelSize: 12
                    color: deck.retro ? "#b9cc97" : "#dfededff"
                    horizontalAlignment: deck.stacked ? Text.AlignHCenter : Text.AlignLeft
                }
            }
        }
        Item {
            id: progress
            visible: deck.prism
            width: parent.width
            height: 10
            readonly property real fraction: timeline.durationSeconds > 0
                ? Math.min(1,Math.max(0,timeline.elapsed / timeline.durationSeconds)) : 0
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 4; radius: 2; color: "#3bffffff"
                Rectangle {
                    id: played
                    width: parent.width * progress.fraction; height: parent.height; radius: 2
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: deck.glint }
                        GradientStop { position: 1; color: deck.accent }
                    }
                    Behavior on width { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                }
                Rectangle {
                    visible: timeline.durationSeconds > 0
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.max(0,Math.min(parent.width-width,played.width-width/2))
                    width: 8; height: 8; radius: 4; color: deck.accent; border.color: "#caffffff"
                }
            }
            MouseArea {
                anchors.fill: parent
                anchors.topMargin: -3; anchors.bottomMargin: -3
                enabled: timeline.durationSeconds > 0 && !!deck.player?.canSeek
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    const seconds = Math.min(1,Math.max(0,mouse.x / width))*timeline.durationSeconds
                    deck.player.position = seconds
                    timeline.sampledSeconds = seconds
                }
            }
        }
        Item {
            width: parent.width
            height: deck.mini ? 30 : 34
            Text {
                visible: deck.prism && parent.width >= 211
                anchors.verticalCenter: parent.verticalCenter
                text: timeline.clock(timeline.elapsed); color: "#dfe7effa"; font.pixelSize: 11
            }
            Text {
                visible: deck.prism && parent.width >= 211
                anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right
                text: timeline.durationSeconds > 0 ? timeline.clock(timeline.durationSeconds) : "–:––"
                color: "#dfe7effa"; font.pixelSize: 11
            }
            Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: deck.mini ? 2 : 7
            Repeater {
                model: 3
                Rectangle {
                    id: key
                    required property int index
                    height: deck.mini ? 30 : 34
                    width: deck.mini ? 32 : deck.retro ? 39 : 34
                    radius: deck.retro || deck.tape ? 7 : 18
                    color: index === 1 ? deck.accent : deck.retro ? "#e5d8bc" : "#38ffffff"
                    border.color: deck.retro ? "#796954" : "#33ffffff"
                    enabled: !deck.idleBitChord || !!deck.bitTrack || index === 1
                    opacity: enabled ? 1 : 0.4
                    scale: tap.pressed ? 0.88 : hover.hovered ? 1.07 : 1
                    Behavior on scale { NumberAnimation { duration: 110 } }
                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: key.index === 0 ? "skip_previous" : key.index === 2 ? "skip_next" : deck.playing ? "pause" : "play_arrow"
                        iconSize: 21; fill: 1
                        color: key.index === 1 ? deck.retro ? "white" : "#142123" : deck.ink
                    }
                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        id: tap
                        onTapped: {
                            if (deck.idleBitChord)
                                controls.send(key.index)
                            else if (key.index === 0) deck.player?.previous()
                            else if (key.index === 1) deck.player?.togglePlaying()
                            else deck.player?.next()
                        }
                    }
                }
            }
        }
    }
    }
}
