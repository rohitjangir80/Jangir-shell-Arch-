pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell.Widgets
import qs
import qs.modules.common.widgets

Item {
    id: deck
    required property var eq
    readonly property var player: eq.player
    readonly property color pink: "#f4bdd8"
    readonly property color ink: "#fff2f8"
    readonly property color muted: "#ceb9c8"
    signal advanced()
    readonly property bool spinning: visible && !!player?.isPlaying
    onVisibleChanged: if (visible) sweep.restart()
    Connections {
        target: deck.eq
        function onPresetNameChanged() {
            if (deck.visible && deck.eq.presetName !== "Custom") sweep.restart()
        }
        function onSpaceChanged() { if (deck.visible) sweep.restart() }
    }
    function stamp(n) {
        const t = Math.max(0, Math.floor(n || 0))
        return Math.floor(t / 60) + ":" + String(t % 60).padStart(2, "0")
    }
    component LabelLine: Text {
        color: deck.ink
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 13
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }
    component Key: Rectangle {
        id: key
        property string glyph: ""
        property string caption: ""
        property bool chosen: false
        required property string hint
        signal clicked()
        width: 36
        height: 32
        radius: 8
        color: chosen ? deck.pink : mouse.containsMouse ? "#39ffc5e3" : caption ? "#18ffffff" : "transparent"
        scale: mouse.pressed ? 0.92 : mouse.containsMouse ? 1.045 : 1
        Behavior on scale { NumberAnimation { duration: 170; easing.type: Easing.OutBack } }
        Behavior on color { ColorAnimation { duration: 120 } }
        MaterialSymbol {
            anchors.centerIn: parent
            visible: key.glyph !== ""
            text: key.glyph
            iconSize: key.height > 36 ? 34 : 21
            fill: 1
            color: key.chosen ? "#2a1825" : deck.pink
        }
        LabelLine {
            anchors.centerIn: parent
            text: key.caption
            font.pixelSize: 12
            color: key.chosen ? "#2a1825" : deck.ink
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: key.clicked()
        }
        ToolTip.visible: mouse.containsMouse && hint !== ""
        ToolTip.delay: 500
        ToolTip.text: hint
    }
    Rectangle {
        width: 164; height: width; radius: width/2
        anchors.verticalCenter: disc.verticalCenter
        anchors.horizontalCenter: disc.horizontalCenter
        color: "#19ffafd9"
        border.color: "#37ffb9df"
    }
    // Two opposing trails orbit the record independently of the sleeve.
    Item {
        anchors.centerIn: disc
        width: 170; height: width
        opacity: deck.spinning ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 380 } }
        RotationAnimator on rotation {
            from: 0; to: 360; duration: 6800
            loops: Animation.Infinite
            running: deck.spinning
        }
        Repeater {
            model: 40
            delegate: Rectangle {
                required property int index
                readonly property real t: (index % 20)/20
                readonly property real angle: (index < 20 ? 0 : Math.PI) - t*1.18
                x: 85 + 81*Math.cos(angle) - width/2
                y: 85 + 81*Math.sin(angle) - height/2
                width: index % 20 === 0 ? 6 : 3.8-2.5*t
                height: width; radius: width/2
                color: index < 20 ? "#89fff3" : "#ffb1d9"
                opacity: 1-t
                Rectangle {
                    visible: parent.index % 20 === 0
                    anchors.centerIn: parent
                    width: 14; height: 14; radius: 7
                    color: parent.color; opacity: 0.22
                }
            }
        }
    }
    ClippingRectangle {
        id: disc
        x: 6; y: 5; width: 150; height: width; radius: width/2
        color: "#403040"
        Image {
            anchors.fill: parent
            source: deck.player?.trackArtUrl ?? ""
            sourceSize.width: 384
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            RotationAnimator on rotation {
                from: 0; to: 360; duration: 20000
                loops: Animation.Infinite
                running: true
                paused: !deck.player?.isPlaying || !deck.visible
            }
            MaterialSymbol {
                anchors.centerIn: parent
                visible: parent.status !== Image.Ready
                text: "music_note"; iconSize: 70; color: deck.pink
            }
        }
        Rectangle {
            anchors.fill: parent; radius: width/2; color: "transparent"
            border.width: 3; border.color: deck.pink
        }
        Rectangle {
            anchors.centerIn: parent; width: 21; height: width; radius: 11
            color: "#211820"; border.color: "#71ffffff"
        }
    }
    Item {
        x: 178; width: parent.width-x; height: 164
        LabelLine {
            y: 9; width: parent.width-34
            text: deck.player?.trackTitle || "Nothing playing"
            font.pixelSize: 17; font.bold: true
        }
        Key { anchors.right: parent.right; width: 30; glyph: "close"; hint: "Close"; onClicked: GlobalStates.sidebarLeftOpen = false }
        LabelLine { y: 37; width: parent.width; text: deck.player?.trackArtist || "Start playback in a media app"; color: deck.muted }
        LabelLine { y: 59; width: parent.width; text: deck.player?.identity ?? ""; font.pixelSize: 11; color: deck.pink }
        Slider {
            id: seek
            y: 74; height: 20; width: parent.width; padding: 0
            enabled: !!deck.player?.canSeek && deck.player.length > 0
            value: deck.player?.length > 0 ? deck.player.position / deck.player.length : 0
            onMoved: if (deck.player) deck.player.position = value * deck.player.length
            background: Rectangle {
                y: 8; height: 4; width: seek.width; radius: 2; color: "#32ffffff"
                Rectangle { width: parent.width * seek.position; height: 4; radius: 2; color: deck.pink }
            }
            handle: Rectangle { x: seek.position * (seek.width-10); y: 5; implicitWidth: 10; implicitHeight: 10; radius: 5; color: deck.pink }
        }
        LabelLine { y: 94; text: deck.stamp(deck.player?.position); font.pixelSize: 11; color: deck.muted }
        LabelLine { y: 94; anchors.right: parent.right; text: deck.stamp(deck.player?.length); font.pixelSize: 11; color: deck.muted }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; y: 115; spacing: 14
            Key { y: 5; glyph: "skip_previous"; hint: "Previous"; onClicked: deck.player?.previous() }
            Key { width: 48; height: 42; glyph: deck.player?.isPlaying ? "pause" : "play_arrow"; hint: "Play / pause"; onClicked: deck.player?.togglePlaying() }
            Key { y: 5; glyph: "skip_next"; hint: "Next"; onClicked: deck.player?.next() }
        }
    }
    Rectangle { y: 178; width: parent.width; height: 1; color: "#24ffffff" }
    LabelLine { y: 200; text: "Equalizer"; font.pixelSize: 16; font.bold: true }
    LabelLine { x: 115; y: 204; text: "AUTO TRIM"; font.pixelSize: 10; color: "#92e2db" }
    Row {
        y: 194; anchors.right: parent.right; spacing: 8
        LabelLine { y: 8; width: Math.min(implicitWidth, 110); text: deck.eq.presetName; color: deck.pink }
        Key { width: 76; caption: deck.eq.pending ? "Save" : "Saved"; chosen: deck.eq.pending; hint: "Save adjustments"; onClicked: if (deck.eq.pending) deck.eq.saveChanges() }
        Key { glyph: "tune"; hint: "Advanced equalizer"; onClicked: deck.advanced() }
    }
    Item {
        id: graph
        y: 240; width: parent.width; height: 148
        readonly property real step: width / 10
        // Ten linked satellites orbit the actual fader positions.
        Canvas {
            id: constellation
            width: graph.width
            height: 116
            property real phase: 0
            Timer {
                interval: 33
                repeat: true
                running: deck.visible
                onTriggered: {
                    constellation.phase = (constellation.phase + 0.016) % (Math.PI*2)
                    constellation.requestPaint()
                }
            }
            onPaint: {
                const c = getContext("2d")
                c.clearRect(0,0,width,height)
                let lastX = 0, lastY = 0
                for (let i=0; i<10; ++i) {
                    const node = nodes.itemAt(i)
                    if (!node) continue
                    const cx = (i+.5)*graph.step, cy = node.center
                    const a = phase*2-i*.82
                    const tilt = .75*Math.sin(phase+i*.63)
                    const u = Math.cos(tilt), v = Math.sin(tilt)
                    const x = cx+20*Math.cos(a)*u-12*Math.sin(a)*v
                    const y = cy+20*Math.cos(a)*v+12*Math.sin(a)*u
                    c.strokeStyle = node.tone
                    c.lineWidth = 1
                    if (i) {
                        c.globalAlpha = .32
                        c.beginPath()
                        c.moveTo(lastX,lastY)
                        c.lineTo(x,y)
                        c.stroke()
                    }
                    lastX=x
                    lastY=y
                    c.save()
                    c.translate(cx,cy)
                    c.rotate(tilt)
                    c.scale(1,.6)
                    c.globalAlpha=.26
                    c.beginPath()
                    c.arc(0,0,20,0,Math.PI*2)
                    c.stroke()
                    c.restore()
                    c.save()
                    c.translate(x,y)
                    c.rotate(phase+i)
                    c.fillStyle=node.tone
                    c.globalAlpha=.18
                    c.beginPath()
                    c.arc(0,0,6,0,Math.PI*2)
                    c.fill()
                    c.globalAlpha=.8+.2*Math.sin(a)
                    const r=4+1.6*Math.sin(a)
                    c.beginPath()
                    c.moveTo(0,-r)
                    for (let k=1;k<=8;++k) {
                        const d=k%2 ? r*.33 : r
                        c.lineTo(d*Math.sin(k*Math.PI/4),-d*Math.cos(k*Math.PI/4))
                    }
                    c.fill()
                    c.restore()
                }
            }
        }
        property real front: -2
        NumberAnimation on front {
            id: sweep
            from: -2; to: 11
            duration: 850
            easing.type: Easing.InOutSine
        }
        Rectangle { y: 57; width: parent.width; height: 1; color: "#20ffffff" }
        Canvas {
            id: wave
            width: parent.width; height: 116
            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0,0,width,height)
                const line = ctx.createLinearGradient(0,0,width,0)
                line.addColorStop(0,"#83e6db")
                line.addColorStop(0.5,"#b8bfff")
                line.addColorStop(1,"#ffb9d5")
                ctx.beginPath()
                for (let i=0;i<10;i++) {
                    const x = (i+.5)*graph.step
                    const y = nodes.itemAt(i)?.center ?? 58
                    if (!i) ctx.moveTo(x,y)
                    else ctx.bezierCurveTo(x-graph.step/2,nodes.itemAt(i-1)?.center ?? 58,x-graph.step/2,y,x,y)
                }
                ctx.strokeStyle=line
                ctx.globalAlpha=.16
                ctx.lineWidth=9
                ctx.stroke()
                ctx.globalAlpha=1
                ctx.lineWidth=2
                ctx.stroke()
                ctx.lineTo(width-graph.step/2,height)
                ctx.lineTo(graph.step/2,height)
                ctx.closePath()
                const wash = ctx.createLinearGradient(0,0,0,height)
                wash.addColorStop(0,"#66baaaff")
                wash.addColorStop(1,"#00baaaff")
                ctx.fillStyle=wash
                ctx.fill()
            }


        }
        Repeater {
            id: nodes
            model: 10
            delegate: Item {
                id: band
                required property int index
                x: index * graph.step; width: graph.step; height: 146
                readonly property real gain: Number(deck.eq.bands[index] ?? 0)
                property real center: 58 - gain*4.25
                onCenterChanged: wave.requestPaint()
                Behavior on center {
                    enabled: !drag.pressed && deck.visible
                    NumberAnimation { duration: 310; easing.type: Easing.OutCubic }
                }
                readonly property real pulse: Math.max(0,1-Math.abs(graph.front-index)/1.5)
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: band.center-height/2
                    width: 18 + 26*band.pulse; height: width; radius: width/2
                    color: band.tone
                    opacity: band.pulse*0.28
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: band.center-height/2
                    width: 9*band.pulse; height: width; radius: width/2
                    color: "#fffaff"; z: 1
                }
                readonly property color tone: Qt.tint("#83e6db",Qt.rgba(1,.72,.87,index/9))
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 7; width: 2; height: 102; radius: 1; color: "#27ffffff" }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: band.center-height/2
                    width: drag.containsMouse ? 21 : 15
                    height: width
                    radius: width/2
                    color: "#241e32"
                    border.width: 3
                    border.color: band.tone
                    Behavior on width { NumberAnimation { duration: 100 } }
                }
                LabelLine {
                    y: 118; anchors.horizontalCenter: parent.horizontalCenter
                    text: drag.containsMouse ? (band.gain>0 ? "+" : "")+band.gain+"dB" : deck.eq.bandLabels[band.index]
                    font.pixelSize: 11; color: drag.containsMouse ? deck.pink : deck.muted
                }
                MouseArea {
                    id: drag
                    width: parent.width; height: 115; hoverEnabled: true; cursorShape: Qt.SizeVerCursor
                    onDoubleClicked: adjust(0)
                    function adjust(n) {
                        const gain = Math.max(-12,Math.min(12,Math.round(n)))
                        if (gain !== band.gain) deck.eq.setBand(band.index,gain)
                    }
                    onPressed: mouse => adjust((58-mouse.y)/4.25)
                    onPositionChanged: mouse => { if (pressed) adjust((58-mouse.y)/4.25) }
                    onWheel: wheel => adjust(band.gain+Math.sign(wheel.angleDelta.y))
                }
            }
        }
    }
    Grid {
        y: 389; width: parent.width; columns: 4; spacing: 6
        Repeater {
            model: Object.keys(deck.eq.presetValues)
            delegate: Key {
                required property string modelData
                width: (deck.width-18)/4; height: 34
                caption: modelData; hint: ""; chosen: deck.eq.presetName === modelData
                onClicked: deck.eq.applyPreset(modelData)
            }
        }
    }
    Row {
        y: 479
        spacing: 6
        LabelLine { width: 100; y: 7; text: "Reverb"; color: deck.ink; font.bold: true }
        Repeater {
            model: deck.eq.rooms
            delegate: Key {
                required property int index
                required property string modelData
                width: 95
                radius: 16
                caption: modelData
                chosen: deck.eq.space === index
                hint: ["Dry signal", "Short • 0.55 s", "Warm • 1.35 s", "Spacious • 2.6 s"][index]
                onClicked: deck.eq.setSpace(index)
            }
        }
    }
}
